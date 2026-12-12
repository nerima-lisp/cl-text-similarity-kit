(in-package #:cl-text-similarity-kit/test)

(describe "reference statistics"
  (it "reproduces McNemar values from the judged pairs"
    (loop for (b c expected) in '((10 2 4) (7 2 18) (6 0 3))
          do (expect (round (* 100 (mcnemar-p-value b c))) :to-equal expected))))
