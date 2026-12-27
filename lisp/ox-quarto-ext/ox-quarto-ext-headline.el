;;; ox-quarto-ext-headline.el --- heading attributes & :notitle:  -*- lexical-binding: t; -*-

;; ox-quarto は `headline' のトランスコーダを持たず ox-md のものを使うため、
;; 見出しは素の `## タイトル' になり、Quarto の見出し属性を書く手段がない。
;; このファイルは 2 つを補う。
;;
;; (1) :QUARTO_ATTR: プロパティを見出し行の末尾に付ける
;;
;;     * まとめ
;;     :PROPERTIES:
;;     :QUARTO_ATTR: {background-color="#fff3bf"}
;;     :END:
;;
;;   ->  # まとめ {background-color="#fff3bf"}
;;
;;   .class / #id / background-image / background-iframe など、Quarto が
;;   見出しに受け付ける属性はそのまま書ける。
;;
;; (2) :notitle: タグの付いた見出しはタイトル文字列を空にする
;;
;;     *** 図だけのスライド                                        :notitle:
;;     [[file:images/scatter.png]]
;;
;;   ->  ### {.unnumbered .unlisted}
;;
;;   org 上には見出し文字列が残るので折りたたみ・検索・agenda では従来どおり
;;   扱えるが、スライドには出ない。`:ignore:' と違ってスライドの分割は
;;   そのまま行われる（親に吸収されない）。
;;   revealjs では空の h3 が出るが、oer-revealjs.scss の
;;   `h3:empty { display: none; }' で高さ 0 になる。
;;   付加する既定の属性は `ox-quarto-ext-notitle-attr' で変える。
;;   :QUARTO_ATTR: を併記した場合はそちらが優先される。

;;; Code:

(require 'ox-md)
(require 'subr-x)
(require 'ox-quarto-ext-core)

(defcustom ox-quarto-ext-notitle-tag "notitle"
  "見出し文字列を空にする org タグ。"
  :type 'string
  :group 'ox-quarto-ext)

(defcustom ox-quarto-ext-notitle-attr "{.unnumbered .unlisted}"
  "`ox-quarto-ext-notitle-tag' の付いた見出しに既定で付与する Quarto 属性。
目次・スライドメニューに空項目が並ぶのを防ぐ。不要なら nil にする。"
  :type '(choice string (const nil))
  :group 'ox-quarto-ext)

;; (2b) [[#名前][…]] や [[*見出し][…]] で指した見出しには，その名前を {#名前} で付ける (2026-12-27)．
;;     名前は :CUSTOM_ID:，または :QUARTO_ATTR: の {#名前}．ox-md は見出しの前に <a id> の行を置くので，
;;     スライドではリンクが 1 つ前の頁へ飛んでいた．

;; (3) :answer: タグの付いた見出しは，その節 (頁) ごと解答にする (2026-12-05)．
;;     front matter に answers: true があるときだけ出る (Quarto の条件付きの内容．
;;     #+begin_answer と同じ．ox-quarto-ext-block.el)．
(defcustom ox-quarto-ext-answer-tag "answer"
  "見出しを節ごと解答にする (answers: のときだけ出す) org タグ。"
  :type 'string
  :group 'ox-quarto-ext)

(defun ox-quarto-ext-headline--append (line attr)
  "LINE の末尾に ATTR を足す。既に同じ属性で終わっていれば何もしない。
古い設定が残っていて属性が二重に付くのを防ぐための保険。"
  (if (and attr
           (org-string-nw-p attr)
           (not (string-suffix-p attr (string-trim-right line))))
      (concat line " " attr)
    line))

(defun ox-quarto-ext-headline (headline contents info)
  "Transcode HEADLINE; 見出しに :answer: のタグがあれば節ごと解答の div で囲む．"
  (let ((out (ox-quarto-ext-headline--1 headline contents info)))
    (if (and (member ox-quarto-ext-answer-tag (org-export-get-tags headline info))
             (org-string-nw-p out))
        (concat "\n::: {.content-visible when-meta=\"answers\"}\n"
                (string-trim out "\n+" "\n+") "\n\n:::\n\n")
      out)))

(defun ox-quarto-ext-headline--strip-tags (out)
  "OUT の最初の見出しの行の末尾のタグ (`org-md-headline' が「題     :tag:」と足す) を外す (2026-12-05)．
講義の切り替え (:mva: など) や :answer: のタグがスライドの見出しに出ないように．"
  (if (string-match "^#+ .*$" out)
      (let* ((b (match-beginning 0)) (e (match-end 0))
             (line (substring out b e)))
        (if (string-match "[ \t]+:[[:alnum:]_@#%:]+:[ \t]*\\'" line)
            (concat (substring out 0 b) (substring line 0 (match-beginning 0)) (substring out e))
          out))
    out))

(defun ox-quarto-ext-headline--anchor-to-attr (out attr)
  "OUT の見出しの前の <a id=\"名前\"></a> を外し，(OUT . ATTR) を返す。ATTR には #名前 を足す。
ox-md は参照された見出しの前に行を置いて目印にするが，スライドではその行が 1 つ前の頁の終わりに入り，
リンクが前の頁へ飛ぶ。ATTR にもとから id があれば足さない (リンクの側がその id を使う。ox-quarto-ext-link.el)。"
  (if (not (string-match "\\`\n*<a id=\"\\([^\"]+\\)\"></a>\n\n" out))
      (cons out attr)
    (let ((id (match-string 1 out))
          (rest (concat "\n" (substring out (match-end 0)))))
      (cons rest
            (cond ((not (org-string-nw-p attr)) (format "{#%s}" id))
                  ((string-match "\\`[ \t]*{" attr)
                   (concat "{#" id " " (string-trim-left (substring attr (match-end 0)))))
                  (t attr))))))

(defun ox-quarto-ext-headline--1 (headline contents info)
  "Transcode HEADLINE, honouring :QUARTO_ATTR: and the notitle tag.
`org-md-headline' の戻り値は改行で始まることがあるため、先頭一致ではなく
最初の `#' 始まりの行を探して処理する。"
  (let* ((out     (ox-quarto-ext-headline--strip-tags
                   (org-md-headline headline contents info)))
         (attr    (org-element-property :QUARTO_ATTR headline))
         (notitle (member ox-quarto-ext-notitle-tag
                          (org-export-get-tags headline info)))
         (moved   (ox-quarto-ext-headline--anchor-to-attr
                   out (or attr (and notitle ox-quarto-ext-notitle-attr)))))
    (setq out (car moved))
    (unless (ox-quarto-ext-headline-attr-id headline)
      (setq attr (cdr moved)))
    (cond
     ;; タイトルを空にする（属性は :QUARTO_ATTR: 優先、無ければ既定値）
     ((and notitle (string-match "^\\(#+\\) .*$" out))
      (replace-match
       (string-trim-right
        (concat (match-string 1 out) " "
                (or attr ox-quarto-ext-notitle-attr "")))
       t t out 0))
     ;; 属性だけを付け足す
     ((and attr (string-match "^\\(#+ .*\\)$" out))
      (replace-match (ox-quarto-ext-headline--append (match-string 1 out) attr)
                     t t out 1))
     (t out))))

(with-eval-after-load 'ox-quarto
  (ox-quarto-ext-set-transcoder 'headline #'ox-quarto-ext-headline))

(provide 'ox-quarto-ext-headline)
;;; ox-quarto-ext-headline.el ends here
