(in-package #:cl-text-similarity-kit)

(defun precision-at-k (labels k)
  (let ((selected (subseq labels 0 (min k (length labels)))))
    (if selected (/ (count :d selected) (length selected)) 0)))

(defun wilson-interval (successes count)
  (if (zerop count) (values nil nil)
      (let* ((z 1.96d0) (p (/ (float successes 1d0) count))
             (d (+ 1d0 (/ (* z z) count)))
             (center (/ (+ p (/ (* z z) (* 2 count))) d))
             (half (/ (* z (sqrt (+ (/ (* p (- 1 p)) count)
                                      (/ (* z z) (* 4 count count))))) d)))
        (values (max 0d0 (- center half)) (min 1d0 (+ center half))))))

(defun average-precision (labels total-d &optional (k (length labels)))
  (if (zerop total-d) 0
      (/ (loop with hits = 0 for label in labels for rank from 1 to k
               when (eq label :d) sum (/ (incf hits) rank)) total-d)))

(defun mcnemar-p-value (b c)
  (let ((n (+ b c)))
    (if (zerop n) 1
        (min 1 (/ (* 2 (loop for i from 0 to (min b c)
                             for coefficient = 1 then (/ (* coefficient (- n (1- i))) i)
                             sum coefficient)) (expt 2 n))))))

(defun holm-correction (p-values)
  (let* ((sorted (sort (loop for p in p-values for i from 0 collect (cons p i)) #'< :key #'car))
         (result (make-array (length p-values))) (previous 0))
    (loop for (p . i) in sorted for remaining downfrom (length sorted)
          do (setf previous (max previous (min 1 (* remaining p)))
                   (aref result i) previous))
    (coerce result 'list)))

(defun cohen-kappa (first second)
  (unless (= (length first) (length second)) (error "Label lists have different lengths"))
  (if (null first) nil
      (let* ((n (length first))
             (labels (remove-duplicates (append first second)))
             (observed (/ (count t (mapcar #'eql first second)) n))
             (expected (loop for label in labels sum (* (/ (count label first) n)
                                                         (/ (count label second) n)))))
        (unless (= expected 1) (/ (- observed expected) (- 1 expected))))))
