(defpackage #:cl-text-similarity-kit
  (:use #:cl)
  (:export #:normalized #:sentences #:sentences-with-positions #:*abbreviations* #:word-char-p #:words #:*stopwords*
           #:content-words #:unit #:make-unit #:unit-group #:unit-location #:unit-text #:unit-tokens
           #:pair #:pair-first #:pair-second #:pair-score #:pair-shared #:pair-union
           #:shared-run #:shared-run-first-location #:shared-run-second-location #:shared-run-tokens
           #:shared-run-first-start #:shared-run-second-start
           #:measure #:search-pairs #:shared-runs #:precision-at-k #:wilson-interval
           #:average-precision #:mcnemar-p-value #:holm-correction #:cohen-kappa))
