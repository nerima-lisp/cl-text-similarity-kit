(require :asdf)
(let* ((root (uiop:pathname-directory-pathname *load-truename*))
       (temporary (merge-pathnames (format nil "cl-text-similarity-kit-~D-~D/" (sb-unix:unix-getpid) (get-universal-time))
                                   (uiop:temporary-directory))))
  (unwind-protect
       (progn
         (asdf:initialize-output-translations
          `(:output-translations (,(namestring root) ,(namestring temporary)) :inherit-configuration))
         (asdf:load-asd (merge-pathnames "cl-text-similarity-kit.asd" root))
         (asdf:test-system "cl-text-similarity-kit"))
    (uiop:delete-directory-tree temporary :validate t :if-does-not-exist :ignore)))
