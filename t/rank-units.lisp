(load "src/package.lisp")
(load "src/text.lisp")
(load "src/similarity.lisp")
(let ((units nil))
  (with-open-file (input (first (last sb-ext:*posix-argv*)))
    (loop for line = (read-line input nil) while line
          for tab = (position #\Tab line)
          for text = (subseq line (1+ tab))
          do (push (cl-text-similarity-kit:make-unit
                    :group (subseq line 0 tab) :text text
                    :tokens (cl-text-similarity-kit:words text)) units)))
  (let ((pairs (cl-text-similarity-kit:search-pairs (nreverse units) :measure (intern (string-upcase (or (sb-ext:posix-getenv "SIMILARITY_MEASURE") "content")) :keyword) :limit 40)))
    (unless (= (length pairs) 40) (error "Expected 40 pairs, got ~D" (length pairs)))
    (dolist (pair pairs)
      (format t "~D ~D ~F~%" (cl-text-similarity-kit:pair-first pair)
              (cl-text-similarity-kit:pair-second pair)
              (float (cl-text-similarity-kit:pair-score pair) 1d0)))))
