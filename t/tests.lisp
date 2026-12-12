(defpackage #:cl-text-similarity-kit/test
  (:use #:cl #:cl-text-similarity-kit)
  (:shadowing-import-from #:cl-weave #:describe)
  (:import-from #:cl-weave #:it #:expect #:run-all)
  (:export #:run-tests))
(in-package #:cl-text-similarity-kit/test)

(defun unit-for (group text &optional (tokens (words text)))
  (make-unit :group group :location group :text text :tokens tokens))

(describe "text"
  (it "splits words and stems content words"
    (expect (content-words (words "The cats crossed running")) :to-equal '("cat" "cross" "runn")))
  (it "splits sentences with abbreviations"
    (expect (sentences "Use e.g. this. Then stop!") :to-equal (list "then stop!" "use e.g. this.")))
  (it "returns sentence starts for abbreviations"
    (expect (sentences-with-positions "Use e.g. this. Then stop!")
            :to-equal '(("then stop!" . 15) ("use e.g. this." . 0))))
  (it "skips opening quotes and parentheses and ends after closing marks"
    (expect (sentences-with-positions "(\"Hello.\") Next?")
            :to-equal '(("next?" . 11) ("hello." . 2))))
  (it "excludes segments containing only whitespace and opening marks"
    (expect (sentences-with-positions "  \"\"  ") :to-equal nil))
  (it "keeps the original sentence order and normalized text"
    (let ((block "  *First one.* \"Second two!\""))
      (expect (sentences-with-positions block)
              :to-equal '(("second two!" . 16) ("first one." . 3)))
      (expect (sentences block) :to-equal '("second two!" "first one.")))))

(describe "similarity"
  (it "computes exact content Jaccard"
    (expect (multiple-value-list (measure (unit-for 1 "cat dog") (unit-for 2 "cat rat") :content))
            :to-equal '(1/3 1 3)))
  (it "computes word and character n-grams"
    (expect (measure (unit-for 1 "alpha beta gamma delta") (unit-for 2 "alpha beta gamma") :trigram)
            :to-equal 1/2)
    (expect (measure (unit-for 1 "abcde") (unit-for 2 "abcdef") :char5) :to-equal 1/2))
  (it "normalizes identical BM25 documents"
    (let* ((a (unit-for 1 "cat dog")) (b (unit-for 2 "cat dog")))
      (expect (measure a b :bm25 (list a b)) :to-equal 1d0)))
  (it "orders candidates and applies scope and cap"
    (let* ((units (list (unit-for 1 "cat dog") (unit-for 2 "cat rat") (unit-for 1 "cat bird")))
           (pairs (search-pairs units :scope :across)))
      (expect (mapcar (function pair-first) pairs) :to-equal (quote (0 1)))
      (expect (mapcar (function pair-second) pairs) :to-equal (quote (1 2)))
      (expect (multiple-value-list (search-pairs units :candidate-cap 1)) :to-equal (quote (nil 1))))
    (loop for n from 2 to 5
          for fixture = (loop for i below n collect (unit-for i (format nil "cat ~D" i) (quote ("cat" "dog"))))
          for count = (/ (* n (1- n)) 2)
          do (expect (multiple-value-list (search-pairs fixture :candidate-cap (1- count)))
                     :to-equal (list nil (1- count)))
             (multiple-value-bind (result cap) (search-pairs fixture :candidate-cap count)
               (expect (length result) :to-equal count)
               (expect cap :to-equal nil)))
    (let ((units (loop for i below 5000 collect (unit-for i (write-to-string i) (quote ("cat"))))))
      (expect (multiple-value-list (search-pairs units :candidate-cap 10)) :to-equal (quote (nil 10)))))
  (it "does not join runs across breaks"
    (let* ((a (unit-for 1 "a" '("red" :break "blue" "green")))
           (b (unit-for 2 "b" '("red" :break "blue" "green")))
           (runs (shared-runs (list a b) 2)))
      (expect (mapcar #'shared-run-tokens runs) :to-equal '(("blue" "green"))))))

(describe "statistics"
  (it "computes precision, average precision and McNemar"
    (expect (precision-at-k '(:d :r :d) 5) :to-equal 2/3)
    (expect (average-precision '(:d :r :d) 2) :to-equal 5/6)
    (expect (mcnemar-p-value 3 0) :to-equal 1/4))
  (it "computes Holm and kappa"
    (expect (holm-correction '(1/100 1/20 1/50)) :to-equal '(3/100 1/20 1/25))
    (expect (cohen-kappa '(:d :d :r :r) '(:d :r :d :r)) :to-equal 0)
    (expect (cohen-kappa '(:d) '(:d)) :to-equal nil)))

(defun run-tests () (run-all :reporter :spec))
