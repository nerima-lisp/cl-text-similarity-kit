(in-package #:cl-text-similarity-kit/test)

(defun fixture-path (name)
  (asdf:system-relative-pathname "cl-text-similarity-kit" (concatenate 'string "t/fixtures/" name)))

(defun fixture-units ()
  (with-open-file (in (fixture-path "units.tsv"))
    (loop for line = (read-line in nil) while line
          for tab = (position #\Tab line)
          for text = (subseq line (1+ tab))
          collect (make-unit :group (subseq line 0 tab) :text text :tokens (words text)))))

(defun fixture-labels ()
  (let ((table (make-hash-table :test #'equal)))
    (with-open-file (in (fixture-path "qrels.tsv"))
      (loop for line = (read-line in nil) while line
            do (with-input-from-string (stream line)
                 (let ((a (read stream)) (b (read stream)) (label (read stream)))
                   (setf (gethash (cons a b) table) (intern (symbol-name label) :keyword))))))
    table))

(defun fixture-ranking (units labels kind)
  (let ((pairs (search-pairs units :measure kind :limit 40)))
    (values (mapcar (lambda (pair) (gethash (cons (pair-first pair) (pair-second pair)) labels)) pairs)
            (loop for pair in pairs
                  for key = (cons (pair-first pair) (pair-second pair))
                  when (eq (gethash key labels) :d) collect key))))

(defun near-hundredth-p (actual expected)
  (< (abs (- (float actual 1d0) expected)) 0.00501d0))

(describe "reference corpus"
  (it "reproduces 24 content scores on corpus units"
    (let ((units (fixture-units)) (count 0) (seen (make-hash-table :test #'equal)))
      (dolist (unit units) (setf (gethash (unit-text unit) seen) unit))
      (expect (length units) :to-equal 1103)
      (with-open-file (in (fixture-path "consensus-D.txt"))
        (loop for header = (read-line in nil) while header
              for first = (gethash (subseq (read-line in) 5) seen)
              for second = (gethash (subseq (read-line in) 5) seen)
              do (expect (not (null (and first second))) :to-equal t)
                 (expect (near-hundredth-p (measure first second :content) (read-from-string (subseq header 0 4))) :to-equal t)
                 (incf count)))
      (expect count :to-equal 24)))
  (it "reproduces precision, AP, intervals and McNemar pairs"
    (let* ((units (fixture-units)) (labels (fixture-labels))
           (total (loop for value being the hash-values of labels count (eq value :d)))
           (reference nil))
      (expect (hash-table-count labels) :to-equal 141)
      (expect total :to-equal 24)
      (dolist (case '((:content 0.47d0 0.42d0 0.33d0 0.63d0 nil nil)
                      (:trigram 0.28d0 0.19d0 0.16d0 0.43d0 10 2)
                      (:char5 0.35d0 0.31d0 0.22d0 0.50d0 7 2)
                      (:bm25 0.33d0 0.25d0 0.20d0 0.48d0 6 0)))
        (destructuring-bind (kind precision ap low high b c) case
          (multiple-value-bind (ranked found) (fixture-ranking units labels kind)
            (expect (length ranked) :to-equal 40)
            (expect (near-hundredth-p (precision-at-k ranked 40) precision) :to-equal t)
            (expect (near-hundredth-p (average-precision ranked total) ap) :to-equal t)
            (multiple-value-bind (lower upper) (wilson-interval (count :d ranked) 40)
              (expect (near-hundredth-p lower low) :to-equal t)
              (expect (near-hundredth-p upper high) :to-equal t))
            (if (eq kind :content) (setf reference found)
                (progn (expect (length (set-difference reference found :test #'equal)) :to-equal b)
                       (expect (length (set-difference found reference :test #'equal)) :to-equal c)))))))))
