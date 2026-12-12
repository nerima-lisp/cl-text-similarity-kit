(asdf:defsystem "cl-text-similarity-kit"
  :description "Text similarity measures and evaluation"
  :license "MIT"
  :version "0.1.0"
  :pathname "src"
  :serial t
  :components ((:file "package") (:file "text") (:file "similarity") (:file "statistics"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-text-similarity-kit/test"))) )

(asdf:defsystem "cl-text-similarity-kit/test"
  :depends-on ("cl-text-similarity-kit" "cl-weave")
  :pathname "t"
  :serial t
  :components ((:file "tests") (:file "boundaries") (:file "regressions") (:file "reference-statistics") (:file "fixture-tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (unless (funcall (find-symbol "RUN-TESTS" "CL-TEXT-SIMILARITY-KIT/TEST"))
               (error "Tests failed"))))
