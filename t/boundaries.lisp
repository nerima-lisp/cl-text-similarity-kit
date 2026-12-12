(in-package #:cl-text-similarity-kit/test)

(describe "boundaries"
  (it "uses corpus frequencies in BM25"
    (let* ((a (unit-for 1 "cat dog")) (b (unit-for 2 "cat bird"))
           (expected (/ (log 1.2d0) (+ (log 1.2d0) (log 2d0))))
           (pair (first (search-pairs (list a b) :measure :bm25))))
      (expect (< (abs (- expected (pair-score pair))) 1d-12) :to-equal t)))
  (it "omits units without content words and pairs without shared features"
    (let ((units (list (unit-for 1 "the and") (unit-for 2 "dog") (unit-for 3 "cat"))))
      (expect (search-pairs units :measure :char5) :to-equal nil)
      (expect (search-pairs units :measure :content) :to-equal nil)))
  (it "returns nil for kappa when agreement is certain"
    (expect (cohen-kappa '(:d :d) '(:d :d)) :to-equal nil)))
