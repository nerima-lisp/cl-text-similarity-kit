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

(describe "bilingual contract"
    (it "handles empty inputs and identical mixed-script features"
      (let ((empty (unit-for 0 "" nil))
            (a (unit-for 0 "サーバー restart" (words "サーバー restart")))
            (b (unit-for 1 "サーバー restart!" (words "サーバー restart"))))
        (expect (multiple-value-list (measure empty empty :bilingual)) :to-equal (quote (0 0 0)))
        (multiple-value-bind (score shared union) (measure a b :bilingual)
          (expect (= score 1) :to-equal t)
          (expect (and (> shared 0) (= shared union)) :to-equal t)
          (expect (length (search-pairs (list a b) :measure :bilingual :threshold 1)) :to-equal 1))))
    (it "compares the exact fractional threshold inclusively"
      (let* ((a (unit-for 0 "設定を変更 server" (words "設定を変更 server")))
             (b (unit-for 1 "設定を保存 server" (words "設定を保存 server")))
             (score (measure a b :bilingual)))
        (expect (< 0 score 1) :to-equal t)
        (expect (length (search-pairs (list a b) :measure :bilingual :threshold score)) :to-equal 1)
        (expect (search-pairs (list a b) :measure :bilingual :threshold (/ (+ score 1) 2))
                :to-equal nil)))
    (it "applies the supplied rational or floating-point threshold"
      (let ((units (list (unit-for 0 "一二三" '("一二三"))
                         (unit-for 1 "一二三四五六七" '("一二三四五六七")))))
        (expect (measure (first units) (second units) :bilingual) :to-equal 3/5)
        (expect (length (search-pairs units :measure :bilingual :threshold 3/5)) :to-equal 1)
        (expect (length (search-pairs units :measure :bilingual :threshold 0.6f0)) :to-equal 0)
        (expect (length (search-pairs units :measure :bilingual :threshold 0.6d0)) :to-equal 1)))
    (it "handles short Japanese and English stems across script boundaries"
      (let ((short (unit-for 0 "漢"))
            (mixed (unit-for 1 "server漢"))
            (english-a (unit-for 0 "restart cats"))
            (english-b (unit-for 1 "restart cat"))
            (empty (unit-for 2 "the and" '("" "the" :break "and"))))
        (expect (> (measure short mixed :bilingual) 0) :to-equal t)
        (expect (= (measure english-a english-b :bilingual) 1) :to-equal t)
        (expect (multiple-value-list (measure empty empty :bilingual)) :to-equal '(0 0 0))
        (expect (measure short english-a :bilingual) :to-equal 0)
        (expect (search-pairs (list short english-a) :measure :bilingual :threshold 0)
                :to-equal nil)))
    (it "recognizes Japanese scripts within mixed tokens"
      (dolist (code '(#x3042 #x30a2 #x31f0 #x3400 #x4e00 #xff66 #x1aff0 #x1b000
                      #x20000 #x2a700 #x30000))
        (let* ((letter (string (code-char code)))
               (combined (concatenate 'string "server" letter))
               (a (unit-for 0 letter (list letter)))
               (b (unit-for 1 combined (list combined))))
          (expect (> (measure a b :bilingual) 0) :to-equal t))))
    (it "recognizes every Japanese range boundary and its neighbors"
      (dolist (range '((#x3040 #x30ff nil nil)
                       (#x31f0 #x31ff nil nil)
                       (#x3400 #x4dbf nil nil)
                       (#x4e00 #x9fff nil nil)
                       (#xff66 #xff9f nil nil)
                       (#x1aff0 #x1afff nil t)
                       (#x1b000 #x1b16f t nil)
                       (#x20000 #x2a6df nil nil)
                       (#x2a700 #x2ee5f nil nil)
                       (#x30000 #x3347f nil nil)))
        (destructuring-bind (low high before after) range
          (dolist (case (list (list (1- low) before) (list low t)
                              (list high t) (list (1+ high) after)))
            (expect (cl-text-similarity-kit::japanese-character-p (code-char (first case)))
                    :to-equal (second case))))))
    (it "compares a Japanese character near the upper ideograph boundary"
      (let ((a (unit-for 0 "龝" '("龝")))
            (b (unit-for 1 "server龝" '("server龝"))))
        (expect (multiple-value-list (measure a b :bilingual)) :to-equal '(2/3 2 3))
        (expect (length (search-pairs (list a b) :measure :bilingual :threshold 0)) :to-equal 1)))
    (it "retains short Japanese segments in candidate feature widths"
      (expect (length (cl-text-similarity-kit::bilingual-features
                       (unit-for 0 "漢" '("漢")) 2))
              :to-equal 1)
      (expect (length (cl-text-similarity-kit::bilingual-features
                       (unit-for 0 "漢字語" '("漢字語")) 2))
              :to-equal 2))
    (it "reports exact Dice and Jaccard ratios"
      (let ((japanese-a (unit-for 0 "漢字" '("漢字")))
            (japanese-b (unit-for 1 "漢語" '("漢語")))
            (english-a (unit-for 0 "cat dog"))
            (english-b (unit-for 1 "cat rat")))
        (expect (multiple-value-list (measure japanese-a japanese-b :bilingual))
                :to-equal '(1/2 2 4))
        (expect (multiple-value-list (measure english-a english-b :bilingual))
                :to-equal '(1/3 1 3))
        (expect (multiple-value-list (measure (unit-for 0 "server漢") (unit-for 1 "server")
                                             :bilingual))
                :to-equal '(2/3 2 3))
        (expect (multiple-value-list (measure (unit-for 0 "server") (unit-for 1 "server漢")
                                             :bilingual))
                :to-equal '(2/3 2 3))
        (expect (= (measure (unit-for 0 "the漢") (unit-for 1 "漢") :bilingual) 1)
                :to-equal t)
        (expect (= (measure (unit-for 0 "漢漢") (unit-for 1 "漢") :bilingual) 1)
                :to-equal t)))
    (it "preserves scope, order, duplicate exclusion, and cap"
      (let* ((a (unit-for 0 "同じ server" (words "同じ server")))
             (b (unit-for 1 "同じ server!" (words "同じ server")))
             (c (unit-for 0 "同じ server?" (words "同じ server")))
             (d (unit-for 1 "同じ server" (words "同じ server")))
             (units (list a b c d))
             (pairs (search-pairs units :measure :bilingual :scope :across :threshold 1)))
        (expect (mapcar (lambda (p) (list (pair-first p) (pair-second p))) pairs)
                :to-equal (quote ((0 1) (1 2) (2 3))))
        (expect (mapcar (lambda (p) (list (pair-first p) (pair-second p)))
                        (search-pairs units :measure :bilingual :scope :within :threshold 1))
                :to-equal '((0 2) (1 3)))
        (expect (mapcar (lambda (p) (list (pair-first p) (pair-second p)))
                        (search-pairs units :measure :bilingual :threshold 1 :limit 2))
                :to-equal '((0 1) (0 2)))
        (expect (multiple-value-list (search-pairs units :measure :bilingual :candidate-cap 1))
                :to-equal (quote (nil 1))))))
(defun run-tests () (run-all :reporter :spec))
