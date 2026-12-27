;;; ox-quarto-ext-block.el --- #+begin_... blocks for ox-quarto  -*- lexical-binding: t; -*-

;; `#+begin_...' で書くブロックの面倒を見る。
;;
;; ■ 特殊ブロック (::: {.class}) の :title
;;
;;   ox-quarto 本体の `org-quarto-special-block' は、どの特殊ブロックでも
;;   :title を div の中の「## 見出し」にし、div の属性からは外す。callout
;;   ではそれが見出しになるので正しいが、title を属性として読むブロック
;;   (iframe.lua の iframe の title など) には届かず、div の中に余計な
;;   見出しが入る。そこで特殊ブロックのトランスコーダを差し替え、
;;
;;     callout / callout-*   →  ## 見出し (従来どおり)
;;     それ以外               →  属性 title="…"
;;
;;     #+begin_callout-note :title "定義"      →  ::: {.callout-note}
;;                                                 ## 定義
;;     #+begin_iframe :src "x.html" :title "デモ"  →  ::: {.iframe src="x.html" title="デモ"}
;;
;;   属性の値の \ と " は \\ と \" にして、見出し行が壊れないようにする
;;   (Pandoc の属性の構文で読める)。
;;
;; ■ 名前の無い脚注 (2026-11-03)
;;
;;   [fn:: 中身] を ^[中身] にする (本体は [^nil] とし、2 つあると名前がぶつかる)。
;;   [fn:名前] と [fn:名前: 中身] は本体のまま。
;;
;; ■ abstract (2026-11-03)
;;
;;   #+begin_abstract … #+end_abstract は本文に出さず、front matter の
;;   abstract: | に移す (Quarto が html の表題の下、LaTeX の abstract 環境、
;;   typst の概要に出す)。中身は普通に書き出したもの (強調・数式・引用)。
;;   ブロックが複数あれば段落としてつなぐ。front matter の yaml にもとから
;;   abstract: があれば外す (org の方を使う)。テンプレートのトランスコーダを
;;   `ox-quarto-ext-block--abstract-template' に差し替えて入れる。
;;
;; ■ callout の :title と icon
;;
;;   空でない :title を付けた callout は、:icon を書かなければ icon="false"
;;   (アイコンなし) にする。題を付けた callout ではアイコンを消すことが
;;   ほとんどなので、毎回 :icon false と書かなくてよいように。形式 (revealjs /
;;   html / pdf / typst) によらず同じ。アイコンを残すなら :icon true と書く。
;;   無効にするには `ox-quarto-ext-callout-title-icon' を t にする。
;;
;;   題の無い (無い・空・空白だけ) 種類付きの callout (callout-note など) は、
;;   :appearance を書かなければ appearance="minimal" にする。帯もアイコンも無く、
;;   左の線と地の色だけが種類の色になる (種類なしの callout と同じ形)。Quarto の
;;   既定 (帯に既定の題「ノート」などとアイコン) を使うなら :icon true と書く。
;;   無効にするには `ox-quarto-ext-callout-untitled-minimal' を nil にする。
;;   種類なしの callout はもともと帯なしなので何もしない。
;;
;;     #+begin_callout-note :title "定義"            →  ::: {.callout-note icon="false"}
;;     #+begin_callout-note :title "注意" :icon true →  ::: {.callout-note icon="true"}
;;     #+begin_callout-note                          →  ::: {.callout-note appearance="minimal"}
;;     #+begin_callout-note :icon true               →  ::: {.callout-note icon="true"}  (帯に「ノート」)
;;     #+begin_callout                               →  ::: {.callout}
;;
;; ■ 特殊ブロック (::: {.class}) の引用符
;;
;;   ox-quarto の特殊ブロックは属性を 2 通りの書き方で受け取る。
;;
;;     #+begin_scroll :class "fig-tall extra"      ← インラインパラメータ
;;     #+ATTR_QUARTO: :class "fig-tall extra"      ← ATTR_QUARTO
;;
;;   インライン側は `org-quarto--parse-parameters' が引用符を外すが、
;;   ATTR_QUARTO 側は `org-export-read-attribute' が値をそのまま渡すので
;;   引用符が残って壊れる。
;;
;;     ::: {.scroll ."fig-tall .extra"}
;;     ::: {.scroll style=""color: red""}
;;
;;   div ヘッダを組み立てる直前に引用符を落として、どちらの書き方でも
;;   正しく展開されるようにする (上のトランスコーダの中で行う)。
;;
;; ■ #+begin_export latex
;;
;;   ox-quarto は export block のうち MARKDOWN と HTML しか通さず、
;;
;;     #+begin_export latex
;;     \figfitboth
;;     #+end_export
;;
;;   は何も出力せずに消える（`org-md-export-block' が markdown 以外を
;;   ox-html に回し、ox-html は HTML 以外で nil を返すため）。
;;   これを Quarto の raw block に変換する。
;;
;;     ```{=latex}
;;     \figfitboth
;;     ```
;;
;;   pdf 出力ではそのまま LaTeX として展開され、revealjs や html では
;;   pandoc が無視するので、同じ org ファイルを両方に使える。
;;   MARKDOWN / HTML の export block は従来どおり ox-md に渡す。
;;
;; ■ @@latex:…@@ (2026-12-25)
;;
;;   行内の @@latex:…@@ (@@tex:…@@) も本体では捨てられる (ox-md 由来)。`…`{=latex} にする。
;;   PDF でだけ効く (索引の \index{…} など)。@@html:…@@ は従来どおり。
;;   @@quarto:…@@ (@@markdown:…@@，@@md:…@@) は中身をそのまま qmd に書く (2026-12-27)。
;;
;; ■ #+begin_center
;;
;;   ox-quarto 本体は center ブロックを持たず、ox-md はそれを丸ごと ox-html で
;;   書き出す (`org-md--convert-to-html')。そのため中の脚注が HTML の
;;   <sup><a class="footref"> になって本文と結びつかず、PDF では raw HTML として
;;   中身ごと消える。これを markdown の div にする。
;;
;;     #+begin_center        →  ::: {.text-center}
;;     本文[fn:x]                本文[^x]
;;     #+end_center              :::
;;
;;   中央寄せにするのは _quarto/lib/text-center.lua (html / revealjs は
;;   text-align、LaTeX は center 環境、typst は align)。
;;
;; ■ 解答と講義ごとの違い (2026-12-05)
;;
;;   #+begin_answer … #+end_answer は，front matter に answers: true があるときだけ出す
;;   (Quarto の条件付きの内容．組むときに落とすので html にも PDF にも残らない)．
;;     #+begin_answer        →  ::: {.content-visible when-meta="answers"}
;;     解答例                     ::: {.answer}
;;     #+end_answer               解答例
;;                                :::
;;                                :::
;;   見出しごと (頁ごと) なら見出しに :answer: のタグ (ox-quarto-ext-headline.el)．
;;   answers: true は教室版で _quarto/yaml/live.yaml が足す (_quarto/mk/live.mk)．いつも出すなら org に #+QUARTO_OPTIONS: answers:true．
;;
;;   #+begin_course :only "mva" … #+end_course は，その講義の名前 (タグ) が #+EXCLUDE_TAGS に
;;   入っていれば中身ごと落とし，入っていなければ中身だけを出す (div にしない)．
;;   講義のフォルダごとの course.org (#+EXCLUDE_TAGS: utokyo noexport) を #+SETUPFILE で読む使い方を想定．
;;   :only に名前を並べたら，どれか 1 つでも落とされていなければ出す．見出しごとなら見出しにタグを付ける (Org の標準)．

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'ox-md)
(require 'ox-quarto-ext-core)

(declare-function org-quarto--build-div-header "ox-quarto" (type id classes attrs))

;;; 特殊ブロック: :title の扱いと属性の引用符

(declare-function org-quarto--parse-parameters "ox-quarto" (params-str))

(defun ox-quarto-ext-block--callout-p (block-type)
  "BLOCK-TYPE が callout (callout または callout-note など) なら non-nil。"
  (string-match-p "\\`callout\\(-\\|\\'\\)" block-type))

(defun ox-quarto-ext-block--plain-value (v)
  "属性の値 V から文字列そのものを取り出す。
#+ATTR_QUARTO: の値は \"…\" のまま渡ってくるので外側の引用符を外し、
中の \\\" や \\\\ (org での書き方) を \" と \\ に戻す。"
  (let ((raw (format "%s" v)))
    (if (string-match "\\`\"\\(.*\\)\"\\'" raw)
        (replace-regexp-in-string "\\\\\\([\"\\]\\)" "\\1" (match-string 1 raw))
      raw)))

(defun ox-quarto-ext-block--attr-value (v)
  "属性の値 V を Pandoc の \"…\" の中に書ける形にする (\\ と \" をエスケープ)。"
  (replace-regexp-in-string
   "\"" "\\\""
   (replace-regexp-in-string "\\\\" "\\\\"
                             (ox-quarto-ext-block--plain-value v) t t)
   t t))

(defun ox-quarto-ext-block--div-header (block-type id classes attrs skip)
  "Quarto の div の見出し行 ::: {#ID .BLOCK-TYPE .CLASSES key=\"value\"} を作る。
ATTRS のうち :id :class と SKIP に挙げたキーは属性にしない。"
  (let ((parts '())
        (id (ox-quarto-ext-unquote id))
        (classes (ox-quarto-ext-unquote classes)))
    (when (org-string-nw-p id) (push (concat "#" id) parts))
    (push (concat "." block-type) parts)
    (when (org-string-nw-p classes)
      (dolist (cls (split-string classes "[ \t]+" t))
        (push (concat "." cls) parts)))
    (cl-loop for (k v) on attrs by #'cddr
             unless (memq k (append '(:id :class) skip))
             do (push (format "%s=\"%s\"" (ox-quarto-ext-keyword-name k)
                              (ox-quarto-ext-block--attr-value v))
                      parts))
    (concat "::: {" (mapconcat #'identity (nreverse parts) " ") "}")))

(defcustom ox-quarto-ext-callout-title-icon nil
  "空でない :title を付けた callout で、:icon を書かないときにアイコンを出すか。
nil (既定) なら icon=\"false\" を足してアイコンを消す。t なら Quarto の既定 (アイコンあり) のまま。"
  :type 'boolean
  :group 'ox-quarto-ext)

(defcustom ox-quarto-ext-callout-untitled-minimal t
  "題の無い種類付きの callout (callout-note など) を appearance=\"minimal\" にするか。
t (既定) なら :appearance と :icon true を書かないときに minimal (帯もアイコンもなし) にする。
nil なら Quarto の既定 (帯に既定の題とアイコン) のまま。"
  :type 'boolean
  :group 'ox-quarto-ext)

(defun ox-quarto-ext-special-block (special-block contents info)
  "SPECIAL-BLOCK を Quarto の div にする (`org-quarto-special-block' の置き換え)。
属性は #+ATTR_QUARTO: と #+begin_ 行のパラメータから取る (後者が優先)。
:title は callout では div の中の ## 見出しに、それ以外では属性 title にする。
abstract のブロックは本文に出さず、front matter の abstract: に回す
\(`ox-quarto-ext-block--abstract-template')。"
  (pcase (org-element-property :type special-block)
    ("answer" (ox-quarto-ext-block--answer contents))
    ("course" (ox-quarto-ext-block--course special-block contents info))
    (_ (ox-quarto-ext-block--special special-block contents info))))

(defun ox-quarto-ext-block--fix-heading-escape (contents)
  "div の中の見出しが効くよう，見出しの形 (行頭の \\# の後に # と空白) の \\# だけを # に戻す．"
  (replace-regexp-in-string "^\\\\#\\(#*[ \t]\\)" "#\\1" (or contents "")))

(defconst ox-quarto-ext-answer-open
  "::: {.content-visible when-meta=\"answers\"}\n"
  "解答を囲む div の頭 (front matter の answers: が真のときだけ Quarto が出す)．")

(defun ox-quarto-ext-block--answer (contents)
  "#+begin_answer の中身を，answers: のときだけ出る div にする．"
  (concat ox-quarto-ext-answer-open
          "::: {.answer}\n"
          (ox-quarto-ext-block--fix-heading-escape contents)
          ":::\n:::\n"))

(defun ox-quarto-ext-block--course (special-block contents info)
  "#+begin_course :only \"名前 …\" の中身を，その講義が #+EXCLUDE_TAGS で落とされていなければ出す．"
  (let* ((attrs (ox-quarto-ext-block--attrs special-block))
         (only (split-string (ox-quarto-ext-block--plain-value (or (plist-get attrs :only) "")) "[ \t,]+" t))
         (excluded (plist-get info :exclude-tags)))
    (if (and only (seq-every-p (lambda (c) (member c excluded)) only))
        ""
      (ox-quarto-ext-block--fix-heading-escape contents))))

(defun ox-quarto-ext-block--special (special-block contents info)
  "abstract とそれ以外の特殊ブロック (`ox-quarto-ext-special-block' から)．"
  (if (equal (org-element-property :type special-block) "abstract")
      (progn
        (plist-put info :ox-quarto-ext-abstract
                   (concat (or (plist-get info :ox-quarto-ext-abstract) "")
                           (and (plist-get info :ox-quarto-ext-abstract) "\n")
                           (string-trim (or contents ""))))
        "")
    (ox-quarto-ext-block--div special-block contents)))

(defun ox-quarto-ext-block--attrs (special-block)
  "SPECIAL-BLOCK の属性 (#+ATTR_QUARTO: と #+begin_ 行のパラメータ．後者が優先)。"
  (let ((merged (copy-sequence (org-export-read-attribute :attr_quarto special-block)))
        (inline (org-quarto--parse-parameters
                 (org-element-property :parameters special-block))))
    (cl-loop for (k v) on inline by #'cddr
             do (setq merged (plist-put merged k v)))
    merged))

;;; 列に並べた callout: どの列も callout 1 つだけなら columns に .callout-row (2026-11-18)
;;
;;   #+begin_columns          ->  ::: {.columns .callout-row}
;;   #+begin_column           どの列 (flow-arrow の列は除く) も中身が callout 1 つだけ
;;   #+begin_callout-note …   (#+begin_text-90 などで 1 段包んでもよい) のとき．
;;   …                        parts.scss が .callout-row の callout の下端をそろえる．
;;                            図や本文の列と並んだ callout は中身の高さのまま．

(defun ox-quarto-ext-block--kids (el)
  "EL の中身のうち，注釈 (# の行) を除いた要素。"
  (seq-remove (lambda (k) (memq (org-element-type k) '(comment comment-block)))
              (org-element-contents el)))

(defun ox-quarto-ext-block--special-p (el &optional type)
  (and (eq (org-element-type el) 'special-block)
       (or (null type) (equal (org-element-property :type el) type))))

(defun ox-quarto-ext-block--callout-only-p (column)
  "COLUMN (#+begin_column) の中身が callout 1 つだけ (1 段の包みは可) なら non-nil。"
  (let ((kids (ox-quarto-ext-block--kids column)))
    (and (= (length kids) 1)
         (let ((k (car kids)))
           (and (ox-quarto-ext-block--special-p k)
                (or (ox-quarto-ext-block--callout-p (org-element-property :type k))
                    (let ((in (ox-quarto-ext-block--kids k)))
                      (and (= (length in) 1)
                           (ox-quarto-ext-block--special-p (car in))
                           (ox-quarto-ext-block--callout-p
                            (org-element-property :type (car in)))))))))))

(defun ox-quarto-ext-block--callout-row-p (columns)
  "COLUMNS (#+begin_columns) のどの列 (flow-arrow の列は除く) も callout 1 つだけで，そういう列が 2 つ以上なら non-nil。"
  (let* ((cols (seq-filter (lambda (k) (ox-quarto-ext-block--special-p k "column"))
                           (ox-quarto-ext-block--kids columns)))
         (cols (seq-remove
                (lambda (c)
                  (string-match-p "\\_<flow-arrow\\_>"
                                  (ox-quarto-ext-block--plain-value
                                   (or (plist-get (ox-quarto-ext-block--attrs c) :class) ""))))
                cols)))
    (and (>= (length cols) 2)
         (seq-every-p #'ox-quarto-ext-block--callout-only-p cols))))

;;; 定理の類: :title を Quarto の name 属性に (2026-11-24)
;;
;;   #+begin_theorem :id "thm-pythagoras" :title "ピタゴラスの定理"   ->  ::: {#thm-pythagoras .theorem name="ピタゴラスの定理"}
;;   #+begin_proof :title "定理 1 の証明"                            ->  ::: {.proof name="定理 1 の証明"}
;;
;; Quarto は id の頭 (thm- lem- cor- prp- cnj- def- exm- exr- sol- rem- alg-) で定理の類と見なし，番号を付けて @thm-… で参照できる．
;; 題は name 属性か中の「## 題」で，title 属性は読まない (PDF で \begin{theorem}[] と空になる)．
;; 番号の無い proof / remark / solution の div も name を読む．
;; 名前の中の数式は \(…\) でも $…$ でもよく，\ を重ねたり [ ] を避けたりしなくてよい (2026-12-25．`ox-quarto-ext-block--theorem-name')．
;;   #+ATTR_QUARTO: :id exm-c :name "関数空間 $C[0,1]$"            ->  name="関数空間 ${C[0,1]}$"

(defconst ox-quarto-ext-block--theorem-id-re
  "\\`\\(thm\\|lem\\|cor\\|prp\\|cnj\\|def\\|exm\\|exr\\|sol\\|rem\\|alg\\)-"
  "Quarto が定理の類と見なす id の頭。")

(defun ox-quarto-ext-block--theorem-p (block-type attrs)
  "BLOCK-TYPE と ATTRS (:id) が Quarto の定理の類 (と proof / remark / solution) なら non-nil。"
  (or (member block-type '("proof" "remark" "solution"))
      (let ((id (plist-get attrs :id)))
        (and id (string-match-p ox-quarto-ext-block--theorem-id-re
                                (ox-quarto-ext-block--plain-value id))))))

(defun ox-quarto-ext-block--theorem-name (v)
  "定理の類の名前 V の中の数式を，Quarto と LaTeX で壊れない形にする。
\\(…\\) は $…$ に (属性の中では \\( が数式にならない)。Quarto は LaTeX で \\begin{theorem}[名前] と
書くので，[ ] を含む数式は ${…}$ と括る ({ } の中の ] は，[名前] の終わりと読まれない)。"
  (let ((s (ox-quarto-ext-block--plain-value v)))
    (setq s (replace-regexp-in-string "\\\\(\\(.*?\\)\\\\)" "$\\1$" s))
    (replace-regexp-in-string
     "\\$\\([^$]*[][][^$]*\\)\\$" "${\\1}$" s)))

(defun ox-quarto-ext-block--div (special-block contents)
  "SPECIAL-BLOCK を div にする (`ox-quarto-ext-special-block' の本体)。"
  (let* ((block-type (org-element-property :type special-block))
         (attrs (ox-quarto-ext-block--attrs special-block))
         (attrs (if (and (equal block-type "columns")
                         (ox-quarto-ext-block--callout-row-p special-block))
                    (plist-put (copy-sequence attrs) :class
                               (string-trim
                                (concat (ox-quarto-ext-block--plain-value
                                         (or (plist-get attrs :class) ""))
                                        " callout-row")))
                  attrs))
         (callout (ox-quarto-ext-block--callout-p block-type))
         (attrs (if (and (not callout) (plist-member attrs :title)
                         (ox-quarto-ext-block--theorem-p block-type attrs))
                    (let ((a (copy-sequence attrs)))
                      (setq a (plist-put a :name (plist-get a :title)))
                      (cl-loop for (k v) on a by #'cddr unless (eq k :title) append (list k v)))
                  attrs))
         (attrs (if (and (plist-get attrs :name)
                         (ox-quarto-ext-block--theorem-p block-type attrs))
                    (plist-put (copy-sequence attrs) :name
                               (ox-quarto-ext-block--theorem-name (plist-get attrs :name)))
                  attrs))
         (title (and callout (plist-get attrs :title)))
         (attrs (if (and callout (not ox-quarto-ext-callout-title-icon)
                         (org-string-nw-p
                          (string-trim (ox-quarto-ext-block--plain-value (or title ""))))
                         (not (plist-member attrs :icon)))
                    (plist-put (copy-sequence attrs) :icon "false")
                  attrs))
         (attrs (if (and callout ox-quarto-ext-callout-untitled-minimal
                         (string-prefix-p "callout-" block-type)
                         (not (org-string-nw-p
                               (string-trim (ox-quarto-ext-block--plain-value (or title "")))))
                         (not (plist-member attrs :appearance))
                         (not (equal (ox-quarto-ext-block--plain-value
                                      (or (plist-get attrs :icon) ""))
                                     "true")))
                    (plist-put (copy-sequence attrs) :appearance "minimal")
                  attrs))
         (header (ox-quarto-ext-block--div-header
                  block-type (plist-get attrs :id) (plist-get attrs :class)
                  attrs (and callout '(:title)))))
    (concat header "\n"
            (when (org-string-nw-p title)
              (concat "## " (ox-quarto-ext-block--plain-value title) "\n"))
            ;; div の中の見出しが効くよう，見出しの形 (行頭の \# の後に # と空白) の \# だけを # に戻す．
            ;; 本体は div の中の \# をすべて戻すので，ノートの数式の \# (個数の記号) まで # になり，
            ;; LaTeX が止まった (2026-11-07)．エスケープされるのは行頭の # だけ (`org-md-plain-text')．
            (replace-regexp-in-string "^\\\\#\\(#*[ \t]\\)" "#\\1" (or contents ""))
            ":::\n")))

;;; abstract: #+begin_abstract … #+end_abstract を front matter の abstract: に

(defun ox-quarto-ext-block--drop-yaml-key (yaml key)
  "YAML (文字列) から最上位の KEY: とその続きの行 (字下げした行・空行) を除く。"
  (let ((lines (split-string yaml "\n")) out skip)
    (dolist (l lines)
      (cond ((string-match-p (format "\\`%s:" (regexp-quote key)) l) (setq skip t))
            ((and skip (string-match-p "\\`\\([ \t]\\|\\'\\)" l)))
            (t (setq skip nil) (push l out))))
    (string-join (nreverse out) "\n")))

(defun ox-quarto-ext-block--abstract-template (contents info)
  "`org-quarto-template' の置き換え。abstract のブロックがあれば front matter に
abstract: | として入れる (front matter の yaml にもとからある abstract: は外す)。"
  (let ((fm (org-quarto-yaml-frontmatter info))
        (abs (plist-get info :ox-quarto-ext-abstract)))
    (setq org-quarto--pending-inline-fn-defs nil)
    (when (and (org-string-nw-p abs) (string-match "---\n+\\'" fm))
      (let ((head (ox-quarto-ext-block--drop-yaml-key (substring fm 0 (match-beginning 0)) "abstract"))
            (tail (substring fm (match-beginning 0))))
        (setq fm (concat (string-trim-right head "\n+") "\n"
                         "abstract: |\n"
                         (mapconcat (lambda (l) (if (string-empty-p l) "" (concat "  " l)))
                                    (split-string abs "\n") "\n")
                         "\n" tail))))
    (concat fm contents)))

;;; 名前の無い脚注: [fn:: …] を ^[…] に

(defun ox-quarto-ext-footnote-reference (footnote-reference contents info)
  "名前の無い脚注 [fn:: …] を Pandoc の ^[…] にする。ほかは本体のまま。
本体は [fn:: …] を名前付きの脚注と同じに扱い、[^nil] と書き出す
\(2 つあると同じ名前になり、どちらも最初の中身になる)。"
  (if (and (eq (org-element-property :type footnote-reference) 'inline)
           (null (org-element-property :label footnote-reference)))
      (format "^[%s]" (org-trim (or contents "")))
    (org-quarto-footnote-reference footnote-reference contents info)))

;;; export block: latex を ```{=latex} にする

(defcustom ox-quarto-ext-raw-types '("LATEX" "TEX")
  "Quarto の raw block に変換する export block の種類。"
  :type '(repeat string)
  :group 'ox-quarto-ext)

(defun ox-quarto-ext-export-block (export-block contents info)
  "Turn a LaTeX EXPORT-BLOCK into a Quarto ```{=latex} raw block."
  (if (member (org-element-property :type export-block)
              ox-quarto-ext-raw-types)
      (concat "```{=latex}\n"
              (org-remove-indentation (org-element-property :value export-block))
              "```")
    (org-md-export-block export-block contents info)))

;;; export snippet: @@latex:…@@ を `…`{=latex} に

(defun ox-quarto-ext-export-snippet (snippet contents info)
  "@@latex:…@@ (@@tex:…@@) を行内の raw `…`{=latex} に，@@quarto:…@@ (@@markdown:…@@，@@md:…@@) はそのまま。
ほかは ox-md のまま。空の @@latex:@@ (強調の区切りに使う) は何も出さない。"
  (let ((backend (org-export-snippet-backend snippet))
        (v (or (org-element-property :value snippet) "")))
    (cond
     ((memq backend '(quarto markdown md)) v)
     ((not (member (upcase (symbol-name backend)) ox-quarto-ext-raw-types))
      (org-export-with-backend 'md snippet contents info))
     ((string-empty-p v) "")
     (t (let ((n 0) (i 0))
          (while (string-match "`+" v i)
            (setq n (max n (- (match-end 0) (match-beginning 0))) i (match-end 0)))
          (let ((f (make-string (1+ n) ?`)) (sp (if (> n 0) " " "")))
            (concat f sp v sp f "{=latex}")))))))

(defun ox-quarto-ext-center-block (_center-block contents _info)
  "Turn a CENTER-BLOCK into a markdown div `::: {.text-center}'."
  (concat "::: {.text-center}\n" (or contents "") ":::\n"))

(with-eval-after-load 'ox-quarto
  ;; 以前の版は org-quarto--build-div-header に advice で引用符を外していた．
  ;; 特殊ブロックは下のトランスコーダが組み立てるので，残っていれば外す
  (when (fboundp 'ox-quarto-ext-block--unquote-args)
    (advice-remove 'org-quarto--build-div-header #'ox-quarto-ext-block--unquote-args))
  (ox-quarto-ext-set-transcoder 'special-block #'ox-quarto-ext-special-block)
  (ox-quarto-ext-set-transcoder 'export-block #'ox-quarto-ext-export-block)
  (ox-quarto-ext-set-transcoder 'export-snippet #'ox-quarto-ext-export-snippet)
  (ox-quarto-ext-set-transcoder 'center-block #'ox-quarto-ext-center-block)
  (ox-quarto-ext-set-transcoder 'template #'ox-quarto-ext-block--abstract-template)
  (ox-quarto-ext-set-transcoder 'footnote-reference #'ox-quarto-ext-footnote-reference))

(provide 'ox-quarto-ext-block)
;;; ox-quarto-ext-block.el ends here
