(in-package #:cl-text-similarity-kit)

(defparameter *abbreviations* '("e.g." "i.e." "vs." "etc." "cf."))

(defun normalized (text)
  (string-trim " "
               (with-output-to-string (out)
                 (let ((space nil))
                   (loop for char across text
                         do (if (member char '(#\Space #\Tab #\Newline #\Return))
                                (setf space t)
                                (progn (when space (write-char #\Space out))
                                       (setf space nil)
                                       (write-char (char-downcase char) out))))))))

(defun abbreviation-before-p (block end)
  (some (lambda (abbreviation)
          (let ((start (- end (length abbreviation))))
            (and (>= start 0)
                 (string-equal abbreviation block :start2 start :end2 end)
                 (or (zerop start) (not (alpha-char-p (char block (1- start))))))))
        *abbreviations*))

(defun sentences-with-positions (block)
  "Return (sentence . start) pairs in the same order as SENTENCES.
START is the character index of the first character after leading quotes, parentheses, asterisks, and spaces."
  (let ((start 0) (result '()) (length (length block)))
    (labels ((add-sentence (end)
               (let* ((raw (subseq block start end))
                      (sentence (string-trim "\"'()“”‘’* " (normalized raw)))
                      (first (position-if-not (lambda (char) (find char "\"'()“”‘’* ")) raw)))
                 (unless (string= sentence "")
                   (push (cons sentence (+ start first)) result)))))
      (loop for position from 0 below length
            when (find (char block position) ".?!")
              do (let ((end (or (position-if-not (lambda (char) (find char "\"')”’*`")) block
                                                 :start (1+ position))
                                length)))
                   (when (and (not (abbreviation-before-p block (1+ position)))
                              (or (= end length)
                                  (and (char= (char block end) #\Space)
                                       (< (1+ end) length)
                                       (let ((next (char block (1+ end))))
                                         (or (upper-case-p next) (find next "\"'(`*[“‘"))))))
                     (add-sentence end)
                     (setf start end))))
      (when (< start length) (add-sentence length)))
    result))
(defun sentences (block)
  (mapcar (function car) (sentences-with-positions block)))

(defun word-char-p (char)
  (or (alphanumericp char) (char= char #\_)))

(defun words (text)
  (loop with start = nil
        for i from 0 to (length text)
        for valid = (and (< i (length text)) (word-char-p (char text i)))
        when (and valid (null start)) do (setf start i)
        when (and (not valid) start)
          collect (string-downcase (subseq text start i))
          and do (setf start nil)))

(defparameter *stopwords*
  '("a" "an" "the" "and" "or" "but" "if" "then" "else" "when" "while" "of" "to" "in" "on" "at" "by" "for" "with" "from" "as" "into" "onto" "over" "under" "than" "that" "this" "these" "those" "it" "its" "is" "are" "was" "were" "be" "been" "being" "do" "does" "did" "not" "no" "nor" "so" "such" "each" "every" "any" "all" "both" "either" "neither" "one" "two" "their" "them" "they" "you" "your" "yours" "we" "our" "us" "he" "she" "his" "her" "i" "me" "my" "can" "could" "may" "might" "must" "shall" "should" "will" "would" "has" "have" "had" "having" "there" "here" "which" "who" "whom" "whose" "what" "where" "why" "how" "also" "only" "just" "more" "most" "other" "another" "same" "own" "up" "out" "about" "after" "before" "again" "further" "once" "very" "too" "s" "t"))

(defun suffix-p (suffix word)
  (let ((n (- (length word) (length suffix))))
    (and (>= n 0) (string= suffix word :start2 n))))

(defun stem (word)
  (let ((n (length word)))
    (cond ((and (> n 5) (suffix-p "ing" word)) (subseq word 0 (- n 3)))
          ((and (> n 4) (or (suffix-p "ed" word) (suffix-p "es" word))) (subseq word 0 (- n 2)))
          ((and (> n 3) (suffix-p "s" word) (not (suffix-p "ss" word))) (subseq word 0 (1- n)))
          (t word))))

(defun content-words (tokens)
  (loop for token in tokens
        when (and (stringp token) (not (member token *stopwords* :test #'string=)))
          collect (stem token)))
