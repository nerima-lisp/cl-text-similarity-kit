(in-package #:cl-text-similarity-kit/test)

(defun reference-runs (units minimum)
  (let ((results nil) (vector (coerce units 'vector)))
    (loop for i below (length vector) for a = (aref vector i)
          do (loop for j from (1+ i) below (length vector) for b = (aref vector j)
                   unless (equal (unit-group a) (unit-group b))
                     do (let ((x (coerce (unit-tokens a) 'vector)) (y (coerce (unit-tokens b) 'vector)))
                          (loop for p below (length x)
                                do (loop for q below (length y)
                                         when (and (stringp (aref x p)) (equal (aref x p) (aref y q))
                                                   (or (zerop p) (zerop q) (not (stringp (aref x (1- p))))
                                                       (not (equal (aref x (1- p)) (aref y (1- q))))))
                                           do (let ((n 0))
                                                (loop while (and (< (+ p n) (length x)) (< (+ q n) (length y))
                                                                 (stringp (aref x (+ p n)))
                                                                 (equal (aref x (+ p n)) (aref y (+ q n))))
                                                      do (incf n))
                                                (when (>= n minimum)
                                                  (push (list (unit-location a) (unit-location b)
                                                              (coerce (subseq x p (+ p n)) 'list)) results))))))))
    (nreverse results)))

(defun bounded-token-sequences (depth)
  (if (zerop depth) (list nil)
      (append (list nil)
              (loop for prefix in (bounded-token-sequences (1- depth))
                    append (loop for word in '("a" "b" :break) collect (cons word prefix))))))

(describe "regressions"
  (it "keeps Wilson bounds in range for 400 boundary cases"
    (loop for n from 1 to 200 do
      (dolist (successes (list 0 n))
        (multiple-value-bind (lower upper) (wilson-interval successes n)
          (expect (<= 0 lower upper 1) :to-equal t)))))
  (it "exports exactly 116 distinct stopwords"
    (expect (length (remove-duplicates cl-text-similarity-kit:*stopwords* :test #'equal)) :to-equal 116))
  (it "signals when BM25 has no corpus"
    (let ((a (unit-for 1 "cat")))
      (cl-weave:signals error (measure a a :bm25))))
  (it "preserves old run order for bounded token sequences"
    (let ((sequences (remove-duplicates (bounded-token-sequences 3) :test #'equal)) (cases 0))
      (dolist (left sequences)
        (dolist (right sequences)
          (loop for minimum from 1 to 3
                for units = (list (unit-for 1 "left" left) (unit-for 2 "right" right))
                for actual = (mapcar (lambda (run) (list (shared-run-first-location run)
                                                         (shared-run-second-location run)
                                                         (shared-run-tokens run)))
                                     (shared-runs units minimum))
                do (incf cases)
                   (expect actual :to-equal (reference-runs units minimum)))))
      (expect cases :to-equal 4800))))
