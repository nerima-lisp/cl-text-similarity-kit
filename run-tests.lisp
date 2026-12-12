(require :asdf)
(asdf:load-asd (merge-pathnames "cl-text-similarity-kit.asd" *load-truename*))
(asdf:test-system "cl-text-similarity-kit")
