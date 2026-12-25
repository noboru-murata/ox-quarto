;;; ox-quarto-ext-src.el --- chunk options & fence kind for src blocks  -*- lexical-binding: t; -*-

;; ox-quarto の `org-quarto-src-block' は言語名とコード本体しか見ないため、
;; 次の 2 つの問題がある。
;;
;;   1. Org のヘッダ引数が qmd に渡らないので、Quarto のチャンクオプション
;;      (#| echo: true など) を書けない
;;   2. 言語を問わず必ず ```{lang} という実行チャンクで出力するので、
;;      #+begin_src yaml のような表示目的のブロックでも knitr が実行しようと
;;      して警告が出る
;;
;;        Warning message:
;;        In get_engine(options$engine) :
;;          Unknown language engine 'yaml' (must be registered via knit_engines$set()).
;;
;; ■ チャンクオプション
;;
;;     #+name: fig-scatter
;;     #+ATTR_QUARTO: :echo true :eval false :fig-cap "散布図" :fig-height 5
;;     #+begin_src R
;;     plot(x, y)
;;     #+end_src
;;
;;   ->  ```{r}
;;       #| label: fig-scatter
;;       #| echo: true
;;       #| eval: false
;;       #| fig-cap: "散布図"
;;       #| fig-height: 5
;;       plot(x, y)
;;       ```
;;
;;   * `#+name:' は `#| label:' になる（`:label' を明示すればそちらが優先）
;;   * 値はそのまま YAML として流れるので、空白を含む文字列は
;;     `:fig-cap "散布図"' のように引用符ごと渡す
;;   * コード本体に直接書いた `#|' 行も従来どおり通る
;;
;; ■ 実行チャンク / 表示のみ の振り分け
;;
;;   `ox-quarto-ext-executable-languages' に入っている言語だけが ```{lang}
;;   になり、それ以外は ```lang（ハイライト付きの表示専用ブロック）になる。
;;   yaml, elisp, json, latex などはこちら。
;;
;;     #+ATTR_QUARTO: :exec yes :echo false     ; 強制的に実行チャンク
;;     #+ATTR_QUARTO: :exec no                  ; 強制的に表示のみ
;;
;;   :exec 自体は #| には出力されない。
;;
;;   文書ごとの既定は #+QUARTO_EXEC: で替える (2026-12-25)。ブロックの :exec が優先。
;;
;;     #+QUARTO_EXEC: no                        ; どの言語も実行しない (表示のみ)
;;     #+QUARTO_EXEC: python ojs                ; 並べた言語だけを実行する
;;     #+QUARTO_EXEC: yes                       ; `ox-quarto-ext-executable-languages' のとおり (既定)
;;
;;   #+SETUPFILE: で読む設定にも書ける。2 つあれば後の方が効く。
;;
;; ■ 表示のみのブロックの属性 (2026-10-17)
;;
;;   表示のみのブロックには #| が使えないので，ATTR_QUARTO の :class と :id と，そのほかのキーを
;;   pandoc の属性として書き出す。
;;
;;     #+ATTR_QUARTO: :exec no :class "code-lines-none"
;;     #+begin_src python
;;
;;   ->  ```{.python .code-lines-none}
;;
;;   :class は空白で区切って複数書ける。:id は #id，そのほかは key="value"
;;   (revealjs の code-line-numbers="1|3" など)。属性が無ければ従来どおり ```lang。

;;; Code:

(require 'cl-lib)
(require 'ox)
(require 'ox-quarto-ext-core)

(defcustom ox-quarto-ext-executable-languages
  '("r" "python" "julia" "ojs" "mermaid" "dot")
  "実行チャンク (```{lang}) として書き出す言語。
ここに無い言語は ```lang となり、knitr が評価しようとしない。
ブロック単位の上書きは `#+ATTR_QUARTO: :exec yes' / `:exec no'。"
  :type '(repeat string)
  :group 'ox-quarto-ext)

(defconst ox-quarto-ext-src--truthy '("yes" "t" "true" "on"))
(defconst ox-quarto-ext-src--falsy  '("no" "nil" "false" "off"))

(defun ox-quarto-ext-src--display-attrs (lang attrs)
  "表示のみのブロックの属性 {.LANG .class #id key=\"value\"} を作る．"
  (let ((classes (list (concat "." lang))) id kvs)
    (cl-loop for (key val) on attrs by #'cddr
             do (let ((v (ox-quarto-ext-unquote (format "%s" val))))
                  (pcase key
                    (:class (dolist (c (split-string v "[ \t]+" t))
                              (push (concat "." c) classes)))
                    (:id (setq id (concat "#" v)))
                    (_ (push (format "%s=\"%s\"" (ox-quarto-ext-keyword-name key)
                                     (replace-regexp-in-string "\"" "\\\\\"" v))
                             kvs)))))
    (concat "{" (mapconcat #'identity
                           (append (nreverse classes) (and id (list id)) (nreverse kvs))
                           " ")
            "}")))

(defun ox-quarto-ext-src--executable-p (lang info)
  "言語 LANG のブロックを実行チャンクにするか (ブロックごとの :exec が無いとき)。
#+QUARTO_EXEC: no / yes / 言語の並び (python ojs) があればそれに従い，無ければ
`ox-quarto-ext-executable-languages' に入っているかで決める。"
  (let ((words (split-string (downcase (or (plist-get info :quarto-exec) "")) "[ \t,]+" t)))
    (cond ((and words (member (car words) ox-quarto-ext-src--falsy)) nil)
          ((or (null words) (member (car words) ox-quarto-ext-src--truthy))
           (member lang ox-quarto-ext-executable-languages))
          (t (member lang words)))))

(defun ox-quarto-ext-src-block (src-block _contents info)
  "Transcode SRC-BLOCK, honouring #+ATTR_QUARTO: options and :exec."
  (let* ((lang  (downcase (org-element-property :language src-block)))
         (attrs (org-export-read-attribute :attr_quarto src-block))
         (exec  (plist-get attrs :exec))
         (name  (org-element-property :name src-block))
         (execp (cond ((member exec ox-quarto-ext-src--truthy) t)
                      ((member exec ox-quarto-ext-src--falsy)  nil)
                      (t (ox-quarto-ext-src--executable-p lang info))))
         (opts  '()))
    ;; :exec は自前の指定なので出力しない
    (setq attrs (ox-quarto-ext-plist-remove attrs :exec))
    ;; #| は実行チャンクの中でしか意味を持たない
    (when execp
      (when (and name (org-string-nw-p name) (not (plist-get attrs :label)))
        (push (format "#| label: %s" name) opts))
      (cl-loop for (key val) on attrs by #'cddr
               do (push (format "#| %s: %s"
                                (ox-quarto-ext-keyword-name key) val)
                        opts)))
    (concat "```" (cond (execp (concat "{" lang "}"))
                        (attrs (ox-quarto-ext-src--display-attrs lang attrs))
                        (t lang))
            "\n"
            (when opts
              (concat (mapconcat #'identity (nreverse opts) "\n") "\n"))
            (org-export-format-code-default src-block info)
            "```")))

(with-eval-after-load 'ox-quarto
  ;; 後に書いた方が勝つ (t)：#+SETUPFILE で読む既定を，文書の側で上書きできる
  (when-let* ((backend (org-export-get-backend 'quarto)))
    (unless (assq :quarto-exec (org-export-backend-options backend))
      (push '(:quarto-exec "QUARTO_EXEC" nil nil t) (org-export-backend-options backend))))
  (ox-quarto-ext-set-transcoder 'src-block #'ox-quarto-ext-src-block))

(provide 'ox-quarto-ext-src)
;;; ox-quarto-ext-src.el ends here
