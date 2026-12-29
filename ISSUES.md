# ISSUES — 案件の作業中に気づいた ox-quarto と公開の仕組みの不具合・要望

案件 (講演・講義) のチャットが追記し，「ox-quarto の拡張」プロジェクトのチャットで拾って直す．
直したら項目に「済 (日付，commit)」を書き足す．

**このファイルは GitHub で公開される．** 道具の不具合・要望とその直し方だけを書く．
講演の題・会場・日付，案件のフォルダやファイルの名前，原稿の中身，未発表の結果，個人の情報は書かない
(「講演の案件」「講演の org」のようにぼかす)．そうした事情や，チャットの間の依頼・伝言は
~/Desktop/claude/_meta/messages/ (private．push しない) に書き，ここからは「詳しくは _meta」とだけ書く．

## 要望: 表紙 (#title-slide) に QR コード (と URL) を置きたい
- 日付・出所: 2026-10-12，講演の案件
- 何をしたいか: 講演の版の頁 (talks/PUBLISHING.md の「講演で見せる URL・QR コード」) の QR コードを表紙の右下などに置き，
  講演の始めに写真に撮ってもらう．配布用 PDF にも残るよう，小さく URL の文字も添えたい．
- 今のやり方: 表紙は front matter から Quarto が作るので，org から中身を足せない．
  代わりに次の頁 (`{.overview}` の「講演の流れ」) とまとめの頁に，markdown の export で
  `::: {.absolute right=0 bottom=0 width="200"}` の中に `![](figs/qr-edition.svg)` を置いている (講演の org)．
- 案:
  - org のキーワード (例 `#+QUARTO_QR: figs/qr-edition.svg` と `#+QUARTO_QR_CAPTION: ...`) から表紙に画像を足す．
    `#+QUARTO_DECK: logo` のロゴと同じ仕組み (scss の data URI) か，Lua フィルタ・title-slide の partial で．
  - あるいは URL だけを指定して QR コードを書き出しの時に作る (publish.mk の PUB_EDITION から URL が決まるので，
    tools/ に QR コードを作る規則を置く手もある．Python の segno なら依存が軽い)．
  - あわせて，absolute 配置の QR コードを置く書き方を README.org の「よく使う書き方」に載せるか検討．
- 済 (2026-10-12，ox-quarto の拡張): 表紙の右下に QR コードと URL を置けるようにした．
  - org: `#+QUARTO_QR: figs/qr-edition.svg` と `#+QUARTO_QR_CAPTION: https://noboru-murata.github.io/talks/<主題>/<版>/`
    (CAPTION は省略可．URL ならリンク)．talk.yaml / lecture.yaml の filters に `_quarto/lib/title-qr.lua` を足したので，SETUPFILE はそのまま．
  - 画像: `uv run --script ../../ox-quarto/tools/oxq-qr.py URL figs/qr-edition.svg` (talk/ から．依存は segno だけ)．
  - 位置と大きさは parts.scss の `$title-qr-width` (170px) / `$title-qr-right` / `$title-qr-bottom` (40px) / `$title-qr-padding` / `$title-qr-caption-size`．
    白い地に置くので暗い表紙でも読める．配布用 PDF (notes-handout の ?print-pdf) にも同じ位置に出る．
  - 例: samples/org/talk-sample.org．README.org の「よく使う書き方」に absolute 配置の書き方も載せた．
  - 講演側では，次の頁とまとめの頁の手書きの absolute 配置はそのまま使える．表紙に移すなら #+QUARTO_QR の 2 行を足す．
  - 残り (公開の仕組みの Cowork へ): publish.mk の PUB_ID と PUB_EDITION から URL を組んで QR の画像を作る規則 (例 `make qr`) を足すか．
  - 済 (2026-10-12，公開の仕組み): publish.mk に `make publish-qr` を足した．URL は `PUB_URL_BASE/PUB_ID/PUB_EDITION/`，
    画像は `PUB_QR` (既定 `figs/qr-edition.svg`．talk/ から見たパス)．talks と主題が無くても作れる．最後に org に貼る
    `#+QUARTO_QR` と `#+QUARTO_QR_CAPTION` の 2 行を表示する．試験は samples/publish/test.sh (62 項目)．talks/PUBLISHING.md の 6 に 1 行．

## 要望: 表紙 (#title-slide) の題の高さを，行の数によらず揃えたい
- 日付・出所: 2026-10-12，講演の案件
- 何が起きたか: 講演の org に `#+INSTITUTE:` (所属) を足したら，表紙の題がこれまでよりかなり上に見えた．
  表紙は reveal の `center: true` で題・副題・氏名・所属のまとまりを上下の中央に置くので，
  行 (所属，副題の折り返し，日付など) が増えるとその半分だけ題が上にずれる．講演ごとに題の高さが変わる．
  (QR コード #oxq-title-qr は absolute なので高さに関係しない．)
- 望むこと: 表紙だけ中央寄せをやめ，題の上端をスライドの上から一定の位置 (例 700px の高さの 25〜30%) に固定する．
  副題・氏名・所属・日付はその下に積む．行が増えても題は動かず，下に伸びるだけにしたい．
  QR コード (右下) やロゴ (#+QUARTO_DECK: logo / pin) とは重ならないこと．
- 案:
  - parts.scss / oerreveal.scss で `.reveal #title-slide` に `top: 0 !important` と `padding-top: $title-slide-top` を与える
    (reveal が center のときに付ける top の値を打ち消す)．変数 `$title-slide-top` (!default) で調整できるように．
  - または表紙だけ `data-no-center` 相当にする (title-qr.lua と同じく後から属性を足すスクリプト)．
  - 配布用 PDF (notes-handout の ?print-pdf) でも同じ位置になること．
  - title-qr.lua の place() は表紙の section の高さを測って bottom を決めているので，あわせて確かめる．
- 確かめ方: 講演の org で #+INSTITUTE の行の有無を切り替えて，題の高さが変わらないこと．
- 済 (2026-10-12，ox-quarto の拡張): oerreveal.scss の `$title-slide-top` (既定 202px) で，表紙だけ中央寄せをやめ，題の上端を上から一定の位置に固定した．
  - `.reveal .slides section#title-slide.center { top: 0 !important; padding-top: $title-slide-top !important; }`．
    padding の !important は reveal の印刷の CSS (`padding: 0 !important`) に勝つため．`center: false` の yaml には効かない．`null` で従来の中央寄せ．
  - 202px は talk-sample の「題・副題・氏名」で中央寄せのときの題の位置 (279px) に合わせた値．講演ごとに変えるなら palette や local の scss で上書き．
  - ずれの原因は所属の行だけでなく，absolute の QR コードのはみ出しを reveal が高さに数えていたこと (talk-sample で 279px → 188px)．これも直る．
  - talk-sample で所属と QR の有無の 4 通り，画面と ?print-pdf で題の高さが同じことを確かめた．講演の org での確認は講演側で．

## 不具合: #+begin_center の中の脚注の本文が出ない
- 日付・出所: 2026-10-12，講演の案件 (まとめの頁．今は脚注を使わない形に変えたので急がない)
- 何が起きたか: `#+begin_center` … `[…]{.ex}[fn:qr]` … `#+end_center` と書くと，qmd では center の中が ox-html の raw HTML になり，
  脚注の参照が `<sup><a id="fnr.qr" class="footref" href="#fn.qr">10</a></sup>` のまま出る．
  本文 `[^qr]: …` は qmd の末尾にあるが参照が markdown の `[^qr]` でないので結びつかず，番号だけ出て脚注の本文はどこにも出ない．
- 期待: center の中でも脚注が `[^qr]` になる (あるいは center の中の脚注は警告する)．
- 済 (2026-10-12，ox-quarto の拡張): `#+begin_center` を `::: {.text-center}` の markdown の div にした (ox-quarto-ext-block.el)．中の脚注は `[^qr]` になる．
  中央寄せは `_quarto/lib/text-center.lua` (全部の yaml の filters．html / revealjs は text-align，LaTeX は center 環境，typst は align)．
  あわせて，PDF では center の中身が raw HTML として消えていたのも直った．

## 要望: 中央寄せの頁でも absolute の要素をキャンバスの端に固定する (`.pin-top` / `.pin-bottom`)
- 日付・出所: 2026-10-12，講演の案件 (まとめの頁の右上の QR コード)
- 何が起きたか: `center: true` では reveal が頁の section に `top` を与えて中身を上下の中央に置き，section は中身の高さしか無い．
  そのため `::: {.absolute top=0 right=0}` の top=0 は見出しの行 (中身の上端) になり，中身の量で上下に動く．
  bottom=0 も同じく中身の下端になる (まとめの頁では最後の項目の行の高さに出た)．
- 講演側の今のやり方 (仮．講演の org のまとめの頁．make して右上に止まることを確かめた):
  ```org
  #+begin_export markdown
  ::: {.absolute .pin-top right=0 data-pin-top="0"}
  ![](figs/qr-edition.svg){style="width:170px;max-width:none;box-sizing:border-box;padding:10px;background:#fff;border-radius:4px;"}
  :::
  #+end_export
  ```
  と，同じ頁に `#+begin_export html` の `<script>` を置いている．中身は「`.pin-top` の要素ごとに `el.style.top = data-pin-top − section.offsetTop`」を
  Reveal の ready / resize / slidechanged と window の load で行い，さらに **section の style 属性を MutationObserver で見張る**．
  - 見張りが要る理由: reveal は頁を開いた後にも (文字や画像の読み込みの後) section の top を計算し直す．イベントだけだと
    古い offsetTop で合わせたままになる (調べた例: 97px で合わせた後に 118px に変わり，QR が 21px ずれて見出しと一緒に動いて見えた)．
    title-qr.lua の place() も同じ形なので，同じずれが起きないか確かめてほしい．
- 望むこと:
  - ox-quarto の Lua フィルタ (または after-body のスクリプト) で，クラス `.pin-top` / `.pin-bottom` を付けた absolute の要素を
    キャンバスの上端 / 下端に固定する．余白は属性 (例 `pin-top="0"` → data-pin-top) か scss の既定値で．right / left は今の .absolute のまま．
  - 中央寄せでない頁や `center: false` の yaml でもそのまま正しく動く (offsetTop が 0 なら何もしないのと同じ)．
  - 配布用 PDF (notes-handout の ?print-pdf) でも同じ位置に出る．
  - README.org の「よく使う書き方」に載せる (QR コードを右上に置く例．画像の白い地の style もクラスにできると良い．例 `.qr-tile`)．
- 確かめ方: 講演の org のまとめの頁から講演側の `<script>` を消し，`.pin-top` のクラスだけで QR コードがキャンバスの右上 (余白 0) に止まること．
  画面と ?print-pdf の両方で．
- 関連 (急がない): 下端に置く URL は Quarto の頁ごとの `::: footer` で済んだ (講演の標準にした．_meta/handoff-talks.md)．
  ただ footer は暗い地の頁で $oer-muted のままだと読みにくく，講演側でリンクに `style="color:#BFD0C9"` を付けている．
  `.has-dark-background` の頁では footer の文字とリンクを $oer-on-dark-muted にしてほしい (そうなれば講演側の style は消せる)．
- 済 (2026-10-12，ox-quarto の拡張):
  - `_quarto/lib/pin.lua` (talk.yaml / lecture.yaml の filters)．`.pin-top` / `.pin-bottom` の要素を，キャンバスの上端・下端から
    `pin-top="0"` / `pin-bottom="40"` px (または CSS の `--pin-top` / `--pin-bottom`) に固定する．左右は `.absolute` の left / right のまま．
    reveal のイベントと load に加え，section の style の変化 (MutationObserver) と大きさの変化 (ResizeObserver) で測り直す．
    下にはみ出す要素で reveal の中央寄せがずれるのも直す (固定する要素のある頁は，中身の高さで top を置き直す)．?print-pdf でも同じ．
  - `.qr-tile` (parts.scss): `![](figs/qr-edition.svg){.qr-tile}` で白い地の QR コード (幅 `$qr-tile-width` 170px)．
  - title-qr.lua も pin.lua を使うように直した (指摘のずれへの対処)．
  - 暗い地の頁 (`.reveal.has-dark-background`) で footer の文字とリンクを `$oer-on-dark-muted` に (oerreveal.scss)．
  - 例は samples/org/talk-sample.org の「資料の公開」．README.org の「よく使う書き方」に載せた．
  - 講演側で: 講演の org のまとめの頁の `<script>` と，画像の style・footer のリンクの `style="color:#BFD0C9"` を消し，
    `::: {.absolute .pin-top right=0 pin-top="0"}` と `![](figs/qr-edition.svg){.qr-tile}` だけで右上に止まることを確かめる．
    中身の多い頁では上端の QR が見出しと重なることがある (talk-sample のまとめで起きた．logo の deck は題が右寄せ)．

## 確認 (2026-10-12，講演の案件): 368e8a9〜57635a8 の対応
- `.pin-top` / `.qr-tile`: 講演の org のまとめの頁から自前の <script>・画像の style・data-pin-top を消し，
  `::: {.absolute .pin-top right=0 pin-top="0"}` と `![](figs/qr-edition.svg){.qr-tile}` だけにした．
  make した 講演の html をヘッドレスの Chromium で確かめた: 画面ではキャンバスの上端 (差 0.5px 以内)・右端に止まり，
  前後の頁へ行き来しても動かない．?print-pdf でも .pdf-page の上端 (差 0)・キャンバスの右端 (ページの余白 52.5px の内側) に出る．
  中身 5 項目の頁で，QR の下端は見出しの下線のすぐ上に収まった (重ならない)．ユーザーも make して確認済み．
- 暗い頁の footer: リンクの style を消しても rgb(191, 208, 201) = #BFD0C9 で出る．
- 表紙の題の高さ ($title-slide-top): ユーザーが make して確認 (所属と QR があっても題の位置は問題なし)．
- 警告 "The following string was found in the document: :::": 講演の org の発表者ノートの文中の `::: footer` などを
  `~::: footer~` のように org のコードにした (#+QUARTO_QR，.pin-top，.qr-tile，make publish-qr も)．
- #+begin_center: まとめの頁は脚注を使わない形のままなので，講演側の変更はなし．

## 要望: 配布用 PDF (ノートなし) に短い名前 `make handout` を
- 日付・出所: 2026-10-12，講演の案件
- 今: publish.mk にはパターンの規則 `%-handout.pdf` しかないので，`make <名前>-handout.pdf` とファイル名で呼ぶ．
  一方，ノート付きの PDF は講演の Makefile に `talk-notes: <名前>-notes.pdf` の別名があり `make talk-notes` で作れる．呼び方が揃っていない．
- 望むこと: publish.mk に `handout` (.PHONY) を足し，講演の Makefile の変数から対象を決める．
  例: `PUB_HANDOUT ?= $(TALK)-handout.pdf` として `handout: $(PUB_HANDOUT)` (TALK が無い講演では PUB_HANDOUT を指定)．
  あるいは PUB_EDITION_FILES の左側から `*-handout.pdf` を拾う．
  あわせて publish.mk の冒頭の説明と ox-quarto/samples/Makefile の `make help` に載せる．
- 確かめ方: 講演の talk/ で `make handout` が <名前>-handout.pdf を作ること (今の `make <名前>-handout.pdf` もそのまま使えること)．
- 済 (2026-10-12，公開の仕組み): 名前は `make talk-handout` にした (`handout` は samples/Makefile で Tufte 形式の解説文の名前なので避けた．
  ノート付きの `talk-notes` と対)．publish.mk の規則で，対象は `PUB_EDITION_FILES` の左側の `*-handout.pdf` (講演の <名前>-handout.pdf)．
  `PUB_HANDOUT=…` で変えられる．`make <名前>-handout.pdf` もそのまま使える．講演の Makefile に同じ名前の規則があっても上書きしない．
  samples/Makefile は publish.mk を読まないので help には載せず，publish.mk の冒頭の説明と talks/PUBLISHING.md の 6 に載せた．
  試験は samples/publish/test.sh (71 項目)．確かめ方の 講演の案件での確認は講演側で．

## 要望: ノートなしの配布用 PDF (make talk-handout) の並べ方を org から指定したい
- 日付・出所: 2026-10-13，ox-quarto の拡張 (ox-quarto の Cowork から公開の仕組みの Cowork へ)
- 今: 並べ方は notes-handout.py が決め (--no-notes の既定 6 枚，4 枚以上は 2 列)，変えられるのは講演の Makefile の
  PUB_HANDOUT_OPTS := --per-page 4 だけ．列は枚数から自動．org の notes-pdf-per-page はノート付きにだけ効く (分け方は保つ)．
- 望むこと: org から格子を指定 (例 #+QUARTO_OPTIONS: handout-grid:4x2 = 4 段 × 2 列)．キーは notes-pdf-* と分けて handout-*．
  既定は今と同じ (3x2) で yaml には書かない．notes-handout.py に段と列を渡す指定．優先はコマンド行 > org > 既定．
- 済 (2026-10-13，公開の仕組み):
  - org: `#+QUARTO_OPTIONS: handout-grid:4x2` (段x列．x / × / * のどれでも)．oxq-pdf.py が --no-notes のときだけ読む．
    ノート付きの notes-pdf-* は今までどおり --no-notes では渡さない．書かなければ今と同じ 6 枚 (3x2 と同じ配置)．
  - notes-handout.py `--grid RxC` (段 1〜10，列 1〜6．--no-notes のときだけ．--per-page より優先)．1 枚の幅は
    (174mm − 6mm × (列 − 1)) ÷ 列で，段が頁に収まらなければ縮める (縦横比はスライドのまま)．
  - 優先: PUB_HANDOUT_OPTS の `--grid` / `--per-page` (oxq-pdf.py のコマンド行) > org の handout-grid > 既定．
  - talk-sample (16 枚) で組んで確かめた: 4x2 → 2 頁 (8, 8)，3x2 → 3 頁 (6, 6, 4．既定と同じ)，4x3 → 2 頁 (12, 4)，2x1 → 8 頁，
    5x2・6x3 は幅を縮めて 1 頁に収まる．はみ出しなし (詳しくは NOTES.org の「ノートなしの配布用 PDF の格子」)．
  - 説明: oxq-pdf.py / notes-handout.py / publish.mk の冒頭，README.org (配布用の PDF)，NOTES.org，samples/org/talk-sample.org，talks/PUBLISHING.md の 6．
  - 試験: samples/publish/test.sh (84 項目)．
  - 講演側で: 講演の org に `#+QUARTO_OPTIONS: handout-grid:4x2` を足して make talk-handout (既に QUARTO_OPTIONS の行があればそこに足す)．

## 要望: 文献一覧の著者を省略する書式 (3 名までは全員，4 名以上は 2 名 + et al.)
- 日付・出所: 2026-10-13，講演の案件
- 今: _quarto/csl/apa.csl は文献一覧で 20 名まで全員を並べる．スライドの下に出る文献 (cite-aside) が長くなる
  (6 名の文献もある)．
- 講演側で試したこと: apa.csl を写した 講演側で写した csl の <bibliography> を et-al-min="4" et-al-use-first="2" にして
  (本文の (著者 et al., 年) は APA のまま)，講演の org に `#+QUARTO_REVEALJS_OPTIONS: csl:<写した csl>` を書いた．
  → 下の不具合で make が失敗したので外した．top-level の csl は talk.yaml にあり，#+QUARTO_OPTIONS で足すとキーが重なる．
- 望むこと: この版を _quarto/csl/ に置く (例 apa-short.csl) か，スライドの既定にするか．org から csl を差し替える方法も．
  解説文 (report) にも使えるか．
- 済 (2026-10-13，ox-quarto の拡張): `_quarto/csl/apa-short.csl` を足し，スライド (talk.yaml / lecture.yaml) の既定にした．
  apa.csl の文献一覧だけを et-al-min="4" et-al-use-first="2" にしたもの (本文の引用は APA のまま)．解説文 (report / handout) は apa.csl のまま．
  講演側の 講演側で写した csl と #+QUARTO_REVEALJS_OPTIONS の csl はいらなくなった (SETUPFILE のままで短くなる)．

## 不具合: #+QUARTO_REVEALJS_OPTIONS を書くと talk.yaml の format: revealjs: のリストの値が空になる
- 日付・出所: 2026-10-13，講演の案件
- 再現: 講演の org (SETUPFILE talk-jade.org) に `#+QUARTO_REVEALJS_OPTIONS: csl:<写した csl>` を足して make．
  qmd の format: revealjs: が `theme: ` と `include-in-header: ` (値なし) になり，Quarto が
  「Field "theme" has empty value」で止まる．talk.yaml ではどちらもリスト (- 項目)．
- 原因の見当: org-quarto--strip-and-parse-format-block / org-quarto--format-alist-to-yaml がスカラーの key: value しか扱わず，
  リストの値を落とす (ox-quarto.el の org-quarto-yaml-frontmatter)．
- 済 (2026-10-13，ox-quarto の拡張): 見当どおり本体の読み直しがリストとコメントを落としていた．本体は変えず，
  `lisp/ox-quarto-ext/ox-quarto-ext-format.el` が #+QUARTO_<FORMAT>_OPTIONS を yaml の format: の形式の中に直接書き込む
  (同じ key はリストの値ごと置き換え，無ければ足す．リストとコメントは残る)．書き込んだ行は本体の読み直しを通さない．
  講演側で: Emacs を再起動してから，#+QUARTO_REVEALJS_OPTIONS を書いた org で make が通ることを確かめる．
  csl はスライドの既定が apa-short.csl になったので，講演の案件では csl の行はいらない．

## 要望: 題なしの callout-caution (頁のまとめの一文) の色を palette で選びたい
- 日付・出所: 2026-10-15，講演の案件
- 今: 講演の案件では頁の結びの一文を題なしの callout-caution (appearance="minimal") にしている．jade では caution と warning が
  同じ琥珀なので，「落とし穴」(warning) と「まとめ」(caution) の見分けがつかない．
- 講演側で試したこと: 講演の org の <style> で caution だけ上書きした (左の線を図の主色の青 #0072B2，太さ 0.18em，地を #E6F0F8)．
  左の線は既定より細いほうが一文の帯として落ち着く．
- 望むこと: palette の scss に caution の色 (線・地) の変数を置き，jade などでは warning と別の色を既定にする．
  あるいは「まとめの一文」用の class (例 `.takeaway`) を parts.scss に用意する．
- 済 (2026-10-15，ox-quarto の拡張): jade / burgundy / lavender の caution を warning と別の青系にした (jade は講演側と同じ #0072B2 / 地 #E6F0F8)．
  講演の org の <style> の caution の上書きは消せる．左の線は 4px のまま (講演側の 0.18em は約 5.8px でむしろ太い．細くしたいなら別に相談)．

## 要望: 小さな汎用 class を parts.scss に (表の第 1 列を折り返さない，本文中の小さな参照)
- 日付・出所: 2026-10-15，講演の案件
- 講演の org の <style> で次を足して使っている．他の講演でも使いそうなので，部品にしたい．
  - 表の第 1 列を 1 行に (他の列は折り返す): `table td:first-child, th:first-child { white-space: nowrap }`．
    項目名の列が 2 行に割れると表の高さが増えてはみ出しやすい．表ごとに付ける class (例 `.tbl-key`) が扱いやすい．
  - 本文中の小さく灰色の参照 (例 `[(問題3)]{.ex}`): `font-size: 0.78em; color: (muted)`．`.muted` より小さく，行の中で使う．
  - コード片などの下の小さな説明 (`.cap`): `display: block; font-size: 0.6em; color: (muted)`．
- 色は palette の muted に合わせたい (今は講演側で #5f6b66 を直書き)．
- 済 (2026-10-15，ox-quarto の拡張): parts.scss に `.ex` (0.78em)，`.cap` (block，0.6em)，`.tbl-key` (div で包む: `#+begin_tbl-key` … `#+end_tbl-key`，
  または table に付ける)．色は palette の muted (暗い頁では on-dark-muted)．講演の org の <style> の同じ指定は消せる．

## 要望: inline の SVG (export html) をキャンバス全体に広げる書き方
- 日付・出所: 2026-10-15，講演の案件
- 今: `#+begin_export html` に書いた <svg> は，oerreveal.scss の `img, figure, …, svg { max-height: $fig-max-height }`
  で約 460px に頭打ちになる (width:100% を指定しても縦が縮む)．`#+begin_iframe … :fill "canvas"` のように，
  見出しを隠してキャンバス (1050×700) 全体に図を置きたい．
- 講演側で試したこと: 頁に `:QUARTO_ATTR: {.tl-full}` を付け，SVG の中の <style> で
  `section.tl-full { top:0 !important; height:100% }`，`> h2 { visibility:hidden }`，包む div を `position:absolute; inset:0`，
  svg を `width/height:100%; max-width/max-height:none` にした．題は SVG の中に h2 と同じ大きさ・下線で描いた．
  Chromium で 1050×700 いっぱいになることを確かめた (?print-pdf は未確認)．
- 望むこと: iframe.scss の canvas と同じ規則を，図 (img / svg / figure) にも使える頁の class (例 `{.fill-canvas}`) として用意する．
  見出しを隠すか残すか (残すなら見出しの下いっぱい = 図の `fill "tall"` 相当) を選べるとよい．
- 済 (2026-10-15，ox-quarto の拡張): 頁の class `{.fill-canvas}` (oerreveal.scss)．img / svg / figure をキャンバス全体に，見出しは隠す．
  画面と ?print-pdf で 1050×700 いっぱいになることを確かめた．見出しを残すなら `{.fig-tall}` (svg にも効く)．講演の SVG の中の <style> は消せる．

## 要望: README に図と表を横に並べる例 (figpanel / subfig)
- 日付・出所: 2026-10-15，講演の案件
- 解説文 (report) で `#+begin_figpanel :id fig-… :layout "[[55,45]]"` の中に `#+begin_subfig` を 2 つ置き，
  左に図，右に結果の表を並べた．期待どおり動くが，README.org の「よく使う書き方」に例が無く，書き方を探した．
- 望むこと: README.org (または samples) に，図 + 表の横並びと，列の比の指定の例を載せる．
- 済 (2026-10-15，ox-quarto の拡張): README.org の「よく使う書き方」に figpanel / subfig の例 (列の比，説明の一行，参照) を載せた．

## 要望: 発表者ノートは詳しく，ノート付きの PDF (notes-handout.py) には要約だけを載せたい
- 日付・出所: 2026-10-15，講演の案件
- 今: `#+begin_notes` の中身 (<aside class="notes">) は，reveal の発表者画面にもノート付きの PDF (--layout side の右欄) にも
  そのまま出る．PDF の右欄は狭いので，講演の案件ではノートを要点だけに縮め，詳しい元の文は `#+begin_comment` に退避した．
  発表者画面では詳しい文を見たい．
- 案 (どちらか，または両方):
  1. ノートの中の一部に印を付け，PDF では省く．例: `#+begin_notes` の中に `#+begin_detail` … `#+end_detail`
     (→ `::: {.detail}`)，行の中なら `[…]{.detail}`．発表者画面は aside の中身をそのまま出すので何もしなくてよい．
     notes-handout.py の walk() (aside.notes を辿る所) で `.detail` を飛ばす．
  2. 逆に PDF 用の要約に印を付ける: `#+begin_notes :class "brief"` の aside があればそれだけを PDF に，無ければ全部．
     発表者画面からは CSS (`.reveal aside.notes.brief` は speaker view にも出るので) ではなく，
     speaker view のノート欄に出さない工夫が要る (reveal の notes plugin は section の aside.notes を全部つなぐ)．
     1 のほうが単純．
- あれば: notes-handout.py に `--notes-detail` (印の付いた所も含める) の切り替え，org の `#+QUARTO_OPTIONS: notes-pdf-detail:t`．
- 確かめること: reveal の speaker view (?notes / S キー) が .detail の div を普通に出すこと，?print-pdf でも aside は出ないこと．
- 公開の仕組みの Cowork に回した (2026-10-15．notes-handout.py の受け持ち．_meta/messages/to-publishing.org)．
  org の `#+begin_detail` は今でも `::: {.detail}` になる (ox-quarto-ext の特殊ブロック) ので，残りは PDF で省く所．
- 済 (2026-10-15，公開の仕組み): 案 1．notes-handout.py がノートを読むときに `class="detail"` の要素 (div / span) を飛ばす．
  .detail を除いて空になるノートはノートの無いスライドと同じ扱い．含めるときは `--notes-detail` か org の `#+QUARTO_OPTIONS: notes-pdf-detail:t`
  (oxq-pdf.py が渡す．ノートなしの配布用 PDF には関係ない)．発表者画面 (`Reveal.getSlideNotes()`) には .detail の文がそのまま入ることを確かめた．
  説明: notes-handout.py / oxq-pdf.py の冒頭，README.org (配布用の PDF)，NOTES.org，samples/org/talk-sample.org．試験は samples/publish/test.sh (87 項目)．
  講演の案件での確認は講演側で (詳しくは _meta)．

## 要望: iframe の印刷用の札にサムネイル画像を出したい
- 日付・出所: 2026-10-15，講演の案件
- 今: `#+begin_iframe` は ?print-pdf (配布用 PDF，ノート付き PDF) で title・代わりの文・ファイル名の札になる (iframe.lua の .iframe-print)．
  デモの頁は PDF では何が見えていたのか分からない．
- 案:
  - `:poster "figs/demo-thumb.png"` を受け取り，札の中 (または札の代わり) に <img> を出す．iframe.scss の html.print-pdf の所で
    img を札いっぱい (object-fit: contain) に，title とファイル名は小さく下に重ねる．poster が無ければ今の札のまま．
    embed-resources: true なので画像は data URI で埋め込まれる (Quarto が img を埋め込む)．
  - サムネイルを作る道具: tools/ に playwright で iframe の src (# 付き) を 1050×700 (fill canvas) や枠の大きさで開いて
    PNG を撮るもの (例 `tools/oxq-thumb.py demo.html#mode=… -o figs/demo-thumb.png --size 1050x700 --wait 2000`)．
    notes-handout.py が既に playwright を使うので依存は増えない．make で src より古ければ撮り直す規則も．
  - html 表示でも iframe を読み込むまでの間 poster を背景に出せると，遅い環境で空白にならない (任意)．
- 済 (2026-10-15，ox-quarto の拡張): `#+begin_iframe … :poster "figs/demo-thumb.png"` で札の地にその画像 (縦横比のまま)，title とファイル名は下に小さく．
  サムネイルは `tools/oxq-thumb.py "../demo/demo.html#…" -o figs/demo-thumb.png [--size 1050x700 --wait 2000]`．make の規則は講演の Makefile で
  (例 `figs/demo-thumb.png: ../demo/demo.html` に `uv run --script $(OXQ)/tools/oxq-thumb.py "$<#…" -o $@`)．html 表示で poster を出すのはしていない．

## 要望: callout の種類を役割で使う前提で，配色の色を見直したい (tip を「問題」に，caution の強調)
- 日付・出所: 2026-10-17，講演の案件 (講義でも同じ規則を使う予定)
- 決めた使い方 (環境は増やさず Quarto の 5 種類に役割を割り当てる):
  note = 説明の箱，important = 要 (定義・定式化・原則)，**tip = 問題 (例題・練習問題)**，warning = 注意・限界，
  caution (題なし) = 頁の結論の一文，種類なし = 範囲の外．定義と問題を同じ色にしないため (beamer でも定義と例は色が違う)．
- 望むこと:
  1. 各 palette で，主色 (= note)，tip，important，warning，caution が色相で見分けられること．今気づいた所:
     - jade: tip (#18794e) が note (#0B7558) とほぼ同じ緑．講演側では仮に紫 (線 #6B4E9B，地 #F6F3FA，題の帯 #E9E3F1) にしている．
     - indigo: caution (#92400e) が warning (#b45309) とほぼ同じ茶．他の palette と同じく warning と別の色相に．
     - burgundy: note (主色の濃い赤) と important (赤) が近い (note を主色にする方針なら仕方ないが，確認を)．
  2. 題なしの caution (結論の一文) の中の強調 (strong) を，枠の色にする (今は本文の strong の色 = 主色)．講演側は `<style>` で
     `.reveal .callout.callout-caution strong{color:<caution の色>}` を書いている．
  3. README.org (callout の項) に，上の役割の対応を書く (tip と caution は Quarto の本来の意味と違う使い方であることも)．
- 規則の全文は private の側 (_meta) にある．詳しくは _meta．
- 済 (2026-10-17，ox-quarto の拡張): 役割ごとに色相の定位置を決め (important = 赤，warning = 琥珀，caution = 青，tip = 紫，note = 主色)，
  主色とぶつかる palette だけ代わりの色にした．jade: tip #6B4E9B，caution #006CA8 (#0072B2 は地の上で 4.5:1 にわずかに届かない)．
  indigo: caution #0E7490 (青緑)，warning #9A6700．lavender: tip #2F7D5B (緑)．burgundy: important #6B3FA0 (紫)．
  dracula: caution #bd93f9，important #ff6e6e．どの palette でも 5 つの色相 (OKLCH) が 40° 以上離れ，地の上で 4.5:1 以上
  (`tools/oxq-palette-check.py` で調べる)．箱の中の太字は caution に限らずどの箱でもその箱の色にした．
  README.org に「callout の役割」の節 (tip と caution が Quarto の本来の意味と違うことも)．講演の org の <style> の tip の色と
  caution の太字の指定は消せる．暗い頁と ?print-pdf での見え方は講演側で確かめてほしい．

## 要望: 番号つきの式と例を org の素直な書き方で出したい (LaTeX 由来の原稿を org に載せる案件)
- 日付・出所: 2026-10-17，本の案件 (LaTeX の原稿を org に移し，org → quarto → html / tex / pdf で作る)
- 今:
  - 番号つきの式は，org の latex 環境 (`\begin{align}` など) に `{#eq-…}` を付けられないので，`#+begin_export markdown` の中に
    `$$ … $$ {#eq-…}` と書いている (NOTES.org にもある)．LaTeX の `\label` の代わりに 1 式ごとに export ブロックを書くことになり，
    数百の式をもつ原稿では org が読みにくくなる．
  - 例 (`exm-`) は org の `#+begin_example` が verbatim ブロックなので special block にできず，`::: {#exm-…  .example}` を
    export markdown で直接書いている．定理類 (`thm-` `lem-` `cor-` `def-`) は `#+ATTR_QUARTO: :id` つきの special block でよい．
  - 行内数式の直後に数字が続く (`\(x\)2`) と，qmd の `$x$2` を pandoc が数式と認めない．後処理で空の HTML コメントをはさんでいる
    (`tools/oxq-qmd-mathfix.py`)．
- 望むこと (どれも「できるなら」):
  1. `#+NAME: eq-…` (または `#+ATTR_QUARTO: :id eq-…`) を付けた latex 環境 / `\[ … \]` を，`$$ … $$ {#eq-…}` として書き出す．
  2. `#+ATTR_QUARTO: :id exm-…` を付けた例のブロック (special block の `example`) を `::: {#exm-… .example}` に書き出す．
  3. 行内数式の直後が数字のとき，書き出しの段階で `<!---->` をはさむ (上の後処理を ox-quarto 側に取り込む)．
- 確かめ方: 上の 3 つを含む小さな org を書き出し，quarto の html と tex で式番号・例の番号と相互参照 (`[cite:@eq-…]`) が出ること．
- 済 (2026-10-17，ox-quarto の拡張): 新しい ox-quarto-ext-math.el．
  1. 名前 (`#+NAME:` か `#+ATTR_QUARTO: :id`) が `eq-` で始まる latex 環境を `$$ … $$ {#eq-…}` に書き出す．環境の中の `\label{eq-…}` も名前に使う
     (LaTeX の原稿をそのまま貼れる)．`$$` の中に align などは置けないので，equation は中身だけ，align / flalign / eqnarray → aligned，
     alignat{n} → alignedat{n}，gather / multline → gathered にし，`\label` と `\nonumber` / `\notag` は消す．番号はかたまり 1 つに 1 つ
     (行ごとに番号が要るときは式を分ける)．名前が `eq-` の段落で中身が `\[ … \]` だけのものも同じ．
     番号は名前を付けた式だけに付く (html も PDF も)．PDF は mathtools の showonlyrefs に加え，式の後に `\noeqref{eq-…}` を書き出して
     Quarto の `\ref` の参照でも番号が消えないようにした (report / handout の yaml にも showonlyrefs)．equation と equation* は書き分けなくてよい．
  2. 例は `#+ATTR_QUARTO: :id exm-…` を付けた `#+begin_exm` (special block)．`::: {#exm-… .exm}` になり，Quarto は id の `exm-` で例と見る
     (もとから書き出せていた)．report / handout の yaml に定理・補題・系・命題・定義・例の日本語の名前 (`crossref-*-title` / `-prefix`) を足した．
  3. 行内数式の直後が数字なら書き出しで `<!---->` をはさむ (`\(x\)2` → `$x$<!---->2`．tools/oxq-qmd-mathfix.py は要らなくなる)．
  - report-sample.org の式を `#+NAME: eq-model` に書き換え，例 (`exm-faithful`) を足した．README.org の「よく使う書き方」，NOTES.org．
  - クラウドで org → qmd → html / tex を通し，式・例の番号と `@eq-…` / `[cite:@eq-…]` の参照を確かめた．

## 不具合 (小): 表示だけの src ブロック (:exec no) では #+ATTR_QUARTO の :class などが落ちる
- 日付・出所: 2026-10-17，講演の案件
- 今: `ox-quarto-ext-src-block` は，実行しないブロックを属性なしの ```` ```python ```` として書き出し，ATTR_QUARTO の :class を使わない
  (実行するブロックでは #| の行になる)．そのため `#+attr_quarto: :exec no :class "code-lines-none"` が効かず，
  12 行を超えるコードがスクロールになる．
- 講演側の回避: `#+begin_code-lines-none` … `#+end_code-lines-none` で src ブロックを囲む (`div.code-lines-none pre` が効く)．
- 望むこと: 表示だけのブロックで :class (と :id) を ```` ```{.python .code-lines-none} ```` の形で書き出す．
  README の「よく使う書き方」に code-lines-N / code-lines-none の書き方 (org での指定) を載せる．
- 済 (2026-10-17，ox-quarto の拡張): 表示だけのブロックで ATTR_QUARTO の `:class` (空白で複数)・`:id`・そのほかのキーを
  ```` ```{.python .code-lines-none #id key="v"} ```` の形で書き出す (ox-quarto-ext-src.el)．Quarto は class を `<pre>` に付けるので
  `pre.code-lines-N` が効く．README.org の「よく使う書き方」に「コードの行数 (スライド)」の行．講演側の `#+begin_code-lines-none` の囲みは外せる．

## 不具合 (小): oxq-mathjax-check.py は qmd の名前の無い latex 環境 (`\begin{align*}` など) を検査しない
- 日付・出所: 2026-10-17，LaTeX 由来の原稿を org に載せる案件
- 何が起きたか: 番号の無い式を org の latex 環境 (`\begin{equation*}`，`\begin{align*}` など) で書くと，ox-md がそのまま qmd に出す
  (`$$` で囲まない．pandoc は数式の環境として読み，html は MathJax，tex はそのまま LaTeX が組む)．
  `oxq-mathjax-check.py FILE.qmd` は qmd では `$$ … $$` と `$ … $` だけを拾うので，これらの環境の中の誤り
  (例: MathJax に無い `\lefteqn`) を見逃し「errors 0」になる．同じ原稿を `oxq-mathjax-check.py FILE.org` にかけると見つかる．
  名前 (`eq-`) を付けた環境は ox-quarto-ext-math.el が `$$ … $$ {#eq-…}` にするので qmd でも検査される．
- 案件側の回避: org を検査する (COMMENT の節とコメント行は空行に置き換えてから渡す．org のまま渡すとコメントの中の数式も拾ってしまう)．
- 望むこと:
  1. qmd / md でも，行頭から始まる数式の環境 (align / alignat / equation / gather / multline / flalign / eqnarray と `*` 付き) を検査する
     (org の場合と同じ正規表現で足りる)．
  2. org の検査で，`* COMMENT` の節，`# ` で始まるコメント行，`#+begin_comment` / `example` / `src` の中を対象から外す (行番号は保つ)．
- 確かめ方: `\begin{align*} \lefteqn{a} \\ &= b \end{align*}` を含む qmd と，同じ式を `# ` のコメント行にした org で，
  前者がエラー 1，後者がエラー 0 になること．
- 済 (2026-10-17，ox-quarto の拡張): 1，2 とも．qmd / md でも数式の環境 (`*` 付きも) を検査し，コードブロック (``` / ~~~) の中は外す．
  org では `* COMMENT` の節 (子の節も)，`# ` のコメント行，`#+begin_comment` / `example` / `src` の中を空白に置き換えてから拾う (行番号は保つ)．
  確かめ方の 2 つで qmd がエラー 1，org がエラー 0 (comment 行・src・COMMENT の節の中の \lefteqn は数えず，本文の環境の 1 つだけ) になった．

## 要望: publish.mk の短い名前 talk-handout を，講演の型の名前 (slide-handout) と合わせたい
- 日付・出所: 2026-10-17，講演の案件
- 今: publish.mk は配布用 PDF の短い名前として `make talk-handout` を持つ．講演の側ではファイルの名前を一般名にし
  (slide.org → slide.html，slide-notes.pdf，slide-handout.pdf，解説文は companion)，Makefile のターゲットもファイルの名前にそろえた
  (`make slide` / `slide-notes` / `slide-handout` / `companion`)．`make talk-handout` で slide-handout.pdf ができるのは紛らわしい．
- 講演側の回避: 講演の Makefile に `slide-handout: $(TALK)-handout.pdf` を書いた (talk-handout も残っている)．
- 望むこと: publish.mk に `slide-handout` を (talk-handout と並べて，または置き換えて) 用意する．あるいは短い名前を
  PUB_HANDOUT の basename から作る (`$(basename $(PUB_HANDOUT))` をターゲットにする) と，どの名前の講演でも合う．
  samples/publish や README の例 (talk-notes / talk-handout) も，型を変えるなら合わせて．
- 済 (2026-10-17，公開の仕組み): publish.mk が配布用 PDF の短い名前を PUB_HANDOUT の basename から作る (slide-handout.pdf なら
  `make slide-handout`)．前からの `make talk-handout` も残した (どちらも前提だけの規則なので，講演の Makefile の同じ名前の規則と重なっても上書きしない)．
  あわせて PUB_ROOT の既定を publish.mk の 2 段上の talks にした (講演のフォルダの深さによらない)．samples/publish の作り物の講演の元の名前を
  型に合わせ (talk/slide.html，talk/companion.html)，talks/PUBLISHING.md の 6 の例も型の名前に．試験は samples/publish/test.sh (92 項目．hugo があれば 101)．
  講演側の Makefile の `slide-handout: $(TALK)-handout.pdf` の行は消してよい (残しても害はない)．

## 要望: 空行なしで隣り合う文と数式の環境を，qmd でも 1 つの段落にしたい
- 日付・出所: 2026-10-17，LaTeX 由来の原稿を org に載せる案件
- 何が起きたか: org で
  ```
  文の前半
  \begin{equation*} … \end{equation*}
  文の後半
  ```
  と空行なしで書いても，ox-md は要素の間に必ず空行を入れる (`org-md-separate-elements` が :post-blank を 1 にする) ので，
  qmd では数式の前後で段落が切れる．tex では「文の後半」が新しい段落として字下げされ，LaTeX の原稿 (数式の前後に空行が無い) と組みが変わる．
  名前 (`eq-`) を付けた式 (`$$ … $$ {#eq-…}`) も同じ．Quarto は段落の途中の `$$ … $$ {#eq-…}` を段落を切らずに組むので
  (`\begin{equation}…\label{…}\end{equation}` が段落の中に入る)，qmd で空行が無ければ字下げの問題は起きない．
  org のコメント行 (`# …`．LaTeX の原稿の `%` 行を移したもの) をはさんだ 2 つの段落も，同じ理由で切れる．
- 案件側の回避 (案件の中の小さな elisp と qmd の後処理．詳しくは _meta):
  書き出しの前に parse tree の filter で，原稿 (バッファ) の上で空行なしに隣り合う「段落 / latex 環境」の組
  (間にコメント行だけがあってもよい．`#+NAME` / `#+CAPTION` などの付いた段落 = 図は除く) を見つけ，後ろの要素の頭に印 `<!--jb-->` を付け
  (`org-export-data` への advice)，後処理で印と直前の空行を消す．:post-blank は ox-md の filter で書き換わるので，空行の有無は
  要素の :contents-end (latex 環境は :post-affiliated + 値の長さ) から次の要素の :begin までの文字列で判定している．
  箇条書きの中では空行が字下げの空白だけの行になるので，後処理の正規表現はそれも消す．
- 望むこと: ox-quarto-ext で同じことをする (例えば ox-quarto-ext-math.el に，空行なしで隣り合う段落と latex 環境の間に空行を入れない処理)．
  コメント行をはさむ段落をつなぐかどうかは選べるとよい (変数など．LaTeX 由来の原稿ではつなぎたい)．
- 確かめ方: 上の 3 行の org と，`#+NAME: eq-x` を付けた equation，箇条書きの中の式，間にコメント行をはさんだ 2 つの段落，
  空行で区切った式を含む org を書き出し，qmd で空行が無い所だけがつながり，tex で後ろの文が字下げされないこと．
- 済 (2026-10-17，ox-quarto の拡張): ox-quarto-ext-math.el．quarto バックエンドの parse tree の filter を
  `org-md-separate-elements` の後にもう 1 つ足し，元の org で空行なしに隣り合う段落・latex 環境の組の間は空行を入れない
  (`ox-quarto-ext-math-join`，既定 t)．間にコメント行だけがある組 (段落と段落も) は `ox-quarto-ext-math-join-comments` が t のとき (既定 nil)．
  名前・題の付いた段落 (図) は除き，名前が `eq-` の式は含む．印と後処理は使わない．
  確かめ方の org で，空行の無い所だけがつながり (箇条書きの中も．字下げだけの行も残らない)，tex で後ろの文が同じ段落に入ることを確かめた．
  samples では slide-sample の箇条書きの中の式と report-sample の式の前後だけが変わった．
  本の側は book-join.el と qmd_post.py の <!--jb--> の処理を外し，init (または Makefile で読む elisp) で
  `(setq ox-quarto-ext-math-join-comments t)` にすれば同じになるはず．

## 不具合: スライドが flex の箱になると `#+begin_iframe` の幅が 300px に縮む

- 日付・出所: 2026-10-17，講演の案件 (詳しくは _meta/messages/to-ox-quarto.org)
- 何が起きたか: `#+QUARTO_DECK: pin` の講演の org で `#+begin_iframe :src "…" :fill "tall"` と書くと，iframe が幅 300px (iframe の既定の幅) ×
  高さ 600px の縦長になり，中のデモが真ん中に小さく出る．表示中のスライドが flex (column) の箱になり (oerreveal.scss の slide-flex)，
  `.iframe-wrap` の `margin: 0 auto` (iframe.scss) のため横に伸びず中身の幅に縮む．中の iframe は `width="100%"` なので，縮んだ箱の 100% になり，
  結局 iframe の既定の 300px になる．`:fill "tall"` に限らず，幅を % で指定した iframe は同じはず．
- 案件側の回避: `:width "1000px"` のように幅を px で書く (箱がその幅に縮むので正しく出る)．
- 望むこと: `.iframe-wrap` に `width: 100%` (または `align-self: stretch`) を付けるなどして，flex のスライドでも横いっぱいになるようにする．
- 確かめ方: pin の講演で `:fill "tall"`，`:height "500px"`，指定なしの iframe を置き，どれも横幅いっぱいに出ること (playwright で iframe の clientWidth を見る)．
- 済 (2026-10-17，ox-quarto の拡張): `.iframe-wrap` の左右の margin を 0 にし，flex の中では `align-self: stretch` で横いっぱいにした
  (`width: 100%` は列の中で margin の分はみ出すので使わない)．幅を px などで書いた iframe は iframe.lua が `iframe-fixed-width` を付け，
  箱を iframe の幅に縮めて中央に置く (印刷の札も iframe の幅)．pin の講演で `:fill "tall"` / `:height "500px"` / 指定なしが
  どれも幅 1050px (キャンバスいっぱい)，`:width "600px"` は 600px で中央，?print-pdf の札も同じ幅になった．iframe-sample は変わらない．
  講演側の `:width "1000px"` は外してよい．

## 要望: 引用している文献だけを library.bib から抜き出す道具を tools/ に
- 日付・出所: 2026-10-19，講演の案件 (講演・講義・本のどれでも使える)
- 今: 講演の案件の talk/ に，org で引いている文献だけを文献の正本 (Zotero / Better BibTeX が書き出す library.bib．読むだけ) から
  抜き出して講演の bib を作る小さな python の道具を置き，Makefile の `make bib` から呼んでいる．講演に共通の型
  (_meta の引き継ぎ) がこの道具を前提にしたが，道具は一つの講演の中にしかない．
- 今の道具がしていること (標準の部品だけ，約 130 行):
  - 引用は org の `[cite:@a;@b]` / `[cite/t:@a]` から拾う (COMMENT の見出しの下も含め，`#` の行は除く)．読む org は複数．
  - library.bib のエントリから abstract / file / keywords / urldate / annotation などを除き，引用の初出順に並べる．
  - Better BibTeX の書き出しの癖を直す (@report の eid → number)．
  - library.bib に無いキーは今の出力から引き継いで表示する (どちらにも無ければ警告)．`-n` で書き込まずに過不足だけ表示．
  - 中身が変わらなければ書かない (make の作り直しを起こさない)．
- 望むこと: `tools/oxq-bib.py` のような共通の道具にする．引数で 読む org (複数)，library.bib の場所，出力，除く欄 を渡せるように
  (例 `python3 $(OXQ)/tools/oxq-bib.py slide.org companion.org ../report/companion-long.org --library $(LIBRARY) -o refs.bib`)．
  library.bib の既定は ox-quarto の隣の biblio/bib/library.bib (publish.mk の PUB_ROOT と同じ考え)．
  README に Makefile の `bib` の規則の例を載せる．
- 今の道具の中身は private の側にある．詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-10-19，ox-quarto の拡張): `tools/oxq-bib.py`．今の道具の処理はそのままに，読む org (並べて渡す)・`--library`・`-o`・`--drop` を引数にした．
  正本の既定は `--library`，環境変数 `OXQ_BIB_LIBRARY` (`LIBRARY_BIB` も読む)，ox-quarto の隣の `biblio/bib/library.bib` の順．
  出力の頭の注は一般的な文に (正本の場所は相対パス)．README.org に「文献」の節と Makefile の規則の例．
  講演の 3 つの org と今の refs.bib を正本の代わりにして書き出し，エントリが今の refs.bib と同じになること，2 度目は「変更なし」になることを確かめた．

## 要望: oxq-bib.py に，正本に無い文献の書誌を手で書いた bib から読む指定を

- 日付・出所: 2026-10-19，講演の案件 (詳しくは _meta/messages/to-ox-quarto.org)
- 今: 正本 (library.bib) に無いキーは今の出力 (refs.bib) から引き継ぐ．Zotero に登録する前の文献 (仮のラベル) を引用するには，
  その書誌を生成物の refs.bib に手で入れるしかなく，refs.bib を消したり別の場所で作り直したりすると失われる．
- 望むこと: 手で書いた bib (例 `research/pending.bib`) を追加で読む指定 (例 `--extra FILE`，複数可)．探す順は 正本 → 追加の bib → 今の出力．
  追加の bib から写したキーは「登録待ち」と表示し，同じキーが正本にあれば「正本に登録済み (追加の bib から消してよい)」と知らせる．
- 確かめ方: 正本に無いキーを追加の bib にだけ書き，refs.bib を消してから作ると入ること．同じキーを正本にも置くと正本の方が使われ，知らせが出ること．
- 済 (2026-10-19，ox-quarto の拡張): `--extra BIB` (複数可)．探す順は 正本 → `--extra` (書いた順) → 今の出力．
  `--extra` から写したキーは「登録待ち (pending.bib から)」，正本にもあるキーは正本の方を使って「正本に登録済み (pending.bib から消してよい)」と表示．
  出力の頭の注にも `--extra` の bib を書く．確かめ方の 2 つを小さな bib で確かめた (refs.bib が無くても登録待ちの文献が入る)．README.org の「文献」にも．
  Makefile では `--extra ../research/pending.bib` を足し，依存にも pending.bib を入れる．

## 不具合 (小): oxq-bib.py が改行をまたぐ引用を拾わず，verbatim やブロックの中の引用を拾う
- 日付・出所: 2026-10-19，講演の案件 (詳しくは _meta/messages/to-ox-quarto.org)
- 何が起きたか: 引用を行ごとに拾っていたので，org の fill で `[cite:@a;` と `@b]` が 2 行に分かれると a も b も拾わなかった．
  逆に `=…=` や `#+begin_src` / `#+begin_example` の中の `[cite:@…]` (書式の例) を拾い，「どこにも無い」で止まった．
- 望むこと: 段落や文書を単位に拾う．verbatim とブロックの中を除く．キーは正本のキーの形の文字に限る．
- 済 (2026-10-19，ox-quarto の拡張): 文書全体を単位に拾うようにした (`[cite:…]` の中は改行をまたいでよい)．
  `#` のコメント行，`~code~` と `=verbatim=` の中 (前後の文字の決まりは org と同じ程度．`a = b` のような式の `=` は外さない)，
  `#+begin_src` / `example` / `comment` の中を除く．キーは英数字と `_ : . + / -` だけ (`@…` は拾わない．末尾の `.` `:` は落とす)．
  折れた引用・式の中の引用・verbatim / code / src / example / コメント行の例・`@…`・地の文の `@key`・COMMENT の節の引用を含む org で
  確かめた (COMMENT の節の引用は今まで通り拾う)．講演の org 3 つでは結果が変わらない．

## 不具合 (小): 列の中の単独の画像の右寄せ (float) の脇に，下の説明文が縦 1 文字ずつ回り込む
- 日付・出所: 2026-10-21，講演の案件
- 何が起きたか: 3 列の column の中で `#+begin_center` に画像 (`#+attr_quarto: :width "100%"` の svg) と，その下に `#+begin_text-80` の説明文を置くと，
  説明文の最初の数文字が画像の左の狭い隙間に縦に 1 文字ずつ並び，残りが画像の下に出る．
  原因は oerreveal の `.reveal img { float: right; }` と `max-width: 90%` (画像が列の幅の 90% までに縮み，左に隙間が残る)．
  talk-base で文字が小さくなって隙間に文字が入るようになり，目立った (Chrome で確認．以前からある振る舞い)．
- 講演側の回避: 画像に `:fig-align "center"` を付けると Quarto が figure で包み，float が外れる．
- 望むこと: 単独の画像の後の要素が回り込まないようにする (例: 画像だけの段落の後を `clear: both` にする，または center の中の画像は float しない)．
- 確かめ方: 3 列の column で，center の中に画像と説明文を置き，説明文が画像の下にまとまって出ること．
- 済 (2026-10-21，ox-quarto の拡張): oerreveal.scss で中央寄せの div (`#+begin_center` → `.text-center`) の中の画像は float しない
  (`.text-center img { float: none; }`)．画像は列の中央に置かれ，後の説明文は画像の下に出る．
  center の外の単独の画像は今まで通り右に float する (oer の回り込み．後の文が脇に並ぶのを使う書き方があるので，clear は足さない)．
  3 列の column で text-60 / text-80 の説明文で確かめた (直す前は text-60 で縦 1 文字ずつの回り込みが出た)．`:fig-align "center"` の回避は外してよい．

## 不具合: 版が未定の講演では `make slide-handout` が無い (配布用 PDF の短い名前が PUB_EDITION_FILES に依る)
- 日付・出所: 2026-10-27，講演の案件 (詳しくは _meta)
- 今: publish.mk の短い名前 (`slide-handout` など) は `PUB_HANDOUT ?= $(filter %-handout.pdf,$(PUB_E_SRCS))` から作る．
  版 (講演の日) が未定で PUB_EDITION_FILES をコメントにしている講演では PUB_HANDOUT が空になり，`make slide-handout` が
  「No rule to make target」で止まる (`make talk-handout` は guard の文言で止まる)．講演の型 (handoff) では `make slide-handout` が使える前提．
- 講演側の回避: 講演の Makefile の include の前に `PUB_HANDOUT := $(TALK)-handout.pdf` を書く．
- 望むこと:
  - PUB_HANDOUT が空のとき，講演の Makefile の `TALK` があれば `$(TALK)-handout.pdf` を既定にする (無ければ今の guard)．
  - あわせて，講演の talk/Makefile の雛形 (ターゲットが slide / slide-notes / slide-handout / companion / bib の型) を ox-quarto に置く
    (samples/publish の Makefile は作り物の講演用で，そのまま写せない．今は既にある講演の Makefile を写していて，古い名前 (talk / talk-notes) が広がる)．
  - 確かめ方: PUB_EDITION_FILES をコメントにした講演で `make -n slide-handout` が `oxq-pdf.py slide.qmd --html slide.html --no-notes -o slide-handout.pdf` になること．
- 済 (2026-10-27，公開の仕組み，ox-quarto 70fcb5d): 
  - publish.mk: PUB_HANDOUT の既定は PUB_EDITION_FILES の左側の `*-handout.pdf`，無ければ `$(TALK)-handout.pdf`．講演の Makefile の
    `PUB_HANDOUT := $(TALK)-handout.pdf` の回避は消してよい．版が未定の講演で `make -n slide-handout` が上の形になることを確かめた．
  - 雛形: `samples/talk/Makefile` (写して `<topic-id>` などを直す)．規則は新しい `tools/talk.mk` にまとめた
    (slide / slide-notes / slide-handout / companion / alts / bib / snapshot / snapshot-full / open-* / clean / help．最後に publish.mk を読む)．
    講演の Makefile には変数と講演に固有の規則だけを書く．前からの名前 talk / talk-notes / talk-handout も同じものを作る．
    LIBRARY (文献の正本) が無い所では refs.bib をそのまま使う (今までは「No rule to make target …library.bib」で止まった)．
    議論用のスナップショットは `tools/oxq-snapshot.sh` (講演の型のものを共通にした)．
  - samples/publish/test.sh に 17 項目 (全部で 145)．

## 不具合: oxq-bib.py が ASCII でない文字を含むキー (漢字，発音記号付きの名前) の引用を拾わない
- 日付・出所: 2026-10-31，講演の案件 (詳しくは _meta)
- 今: `KEY_RE = re.compile(r'@([A-Za-z0-9_][A-Za-z0-9_:.+/-]*)')` が ASCII だけなので，library.bib のキーが
  漢字で始まるもの (`[cite:@松田_2025_…]`) や発音記号で始まるもの (`@Čencov_2000_…`) は引用として拾われず，refs.bib に入らない (警告も出ない)．
  途中に入るもの (`@Csiszár_Tusnády_1984_…`) は `Csisz` で切れて「どこにも無い: Csisz」と警告して止まる．
  library.bib (Better BibTeX) は和文の文献のキーを漢字に，発音記号付きの名前をそのまま書き出す方針になった (biblio の整理，2026-10-28〜29) ので，講演で当たり始めた．
- 望むこと: キーの文字を Unicode の文字・数字と `_:.+/-` にする (例 `@([^\W][\w:.+/-]*)` を re.UNICODE で．`\w` は Python 3 では Unicode)．
  書誌の側の読み取り (bib の項目のキー) も同じ文字を受けること．
- 確かめ方: `[cite:@松田_2025_最適輸送と情報幾何]`，`[cite:@Čencov_2000_StatisticalDecisionRules]`，`[cite:@Csiszár_Tusnády_1984_InformationGeometryAlternating]` を書いた org で
  `oxq-bib.py -n` が 3 件とも「正本」から拾うこと．
- 済 (2026-10-31，ox-quarto の拡張): キーの文字を `\w` (Unicode の文字・数字と `_`) と `:.+/-` にした (`@(\w[\w:.+/-]*)`)．
  `@…` (仮の書き方) は今まで通り拾わない．org と bib のキーはどちらも NFC に揃えてから比べる (Mac で打った Č が C + 結合文字でも同じキー)．
  bib の項目のキーの読み取り (`@type{key,`) はもとから ASCII に限らない．上の 3 つと ASCII のキーを並べた org と，NFD の Čencov の org で
  `-n` が 4 件とも「正本」から拾うこと，refs.bib にそのキーで書き出すことを確かめた．physics-informed_ml の slide.org / companion.org では直す前と同じ結果．

## 不具合: #+QUARTO_PDF_OPTIONS を書くと report-latex.yaml の format: pdf: のリストの値が空になる (2026-10-13 の revealjs と同じ形)
- 日付・出所: 2026-11-03，講演の案件 (詳しくは _meta)
- 再現: 解説文の org (SETUPFILE report-latex.org) に `#+QUARTO_PDF_OPTIONS: toc:false fontsize:11pt` を足して make (html と pdf)．
  qmd の front matter の先頭に ox-quarto-ext-format の注記「QUARTO_<FORMAT>_OPTIONS を format: に書き込み: pdf (toc fontsize)」は出て，
  toc と fontsize は書き換わっているが，format: pdf: の `geometry:` と `include-in-header:` が値なし (リストの - 項目が落ちる) になり，
  Quarto が「Field "include-in-header" has empty value」「Field "geometry" has empty value」で止まる．
- 見当: ext が yaml に書き込んだ後も，本体の format: の読み直し (`org-quarto--strip-and-parse-format-block`) が通っている
  (書き込んだキーワードを parse tree から外すだけでは，本体が options の段で読んだ値が残る？)．revealjs (talk.yaml) では直ったが pdf (report) では起きる．
- 講演側の回避: report-latex.yaml を講演の talk/ に写して toc と fontsize を直し，org を SETUPFILE でなく #+QUARTO_FRONTMATTER でその写しにした．
- 確かめ方: report-latex.org を SETUPFILE にした org に `#+QUARTO_PDF_OPTIONS: toc:false fontsize:11pt` を書き，qmd の pdf: に geometry と include-in-header のリストが残り，
  `quarto render X.qmd --to html` と `--to pdf` が通ること．
- 済 (2026-11-03，ox-quarto の拡張): 原因は pdf ではなく読み込みの順．ox-quarto-ext-math.el (2026-10-17) が parse-tree フィルタの一覧を
  `(org-md-separate-elements ox-quarto-ext-math-join-filter)` で丸ごと置き換えていて，先に ox-quarto-ext-format.el が足した
  「書き込んだ #+QUARTO_<FORMAT>_OPTIONS を木から外す」フィルタが消えていた．そのため本体の読み直しが通り，リストが落ちた
  (revealjs でも同じだった．10-13 の確認は math.el より前)．math.el を，今の一覧に足す形にした．
  report-latex.org + `toc:false fontsize:11pt` で pdf: の geometry と include-in-header のリストが残り，`--to html` と
  `--to latex` が通る (tex に 11pt，geometry，luatexja-preset があり目次なし) こと，talk.org + revealjs / html の OPTIONS で theme のリストが残ることを確かめた．
  samples の 5 つの org の qmd は直す前と同じ．

## 要望: 番号式 (AMS 風) の csl を _quarto/csl に置きたい
- 日付・出所: 2026-11-03，講演の案件 (詳しくは _meta)
- 今: _quarto/csl は apa.csl と apa-short.csl (著者・年) だけ．数学系の紀要 (番号 [1]…，著者のアルファベット順，
  「L. Ambrosio, N. Gigli, and G. Savaré, 題 (斜体), 雑誌 巻 (太字) (年), 頁.」) に合わせる解説文がある．
  講演の側で CSL の american-mathematical-society-numeric.csl (CC BY-SA 3.0) を写し，bibliography に著者・年・題の <sort> を足し，
  名前を `<name initialize-with=". " delimiter=", " and="text" delimiter-precedes-last="contextual"/>` にしたものを使っている (複数の講演で使う)．
- 望むこと: これを _quarto/csl に置き (名前は任せる)，`#+QUARTO_PDF_OPTIONS: csl:…` / `#+QUARTO_HTML_OPTIONS: csl:…` で選べるようにする．
  README の csl の説明にも一行．元の csl の出どころとライセンスと直した所は csl の先頭のコメントに書いてある．
- 確かめ方: report-latex.org の解説文でこの csl を指定し，html と pdf の文献一覧が番号・著者順・名前の頭文字の形になること．和文の著者 (漢字) と発音記号付きの名前が崩れないこと．
- 済 (2026-11-03，ox-quarto の拡張): `_quarto/csl/ams-numeric.csl` に置いた (先頭のコメントに出どころ・ライセンス・直した所．id は ox-quarto のもの)．
  `#+QUARTO_PDF_OPTIONS: csl:_quarto/csl/ams-numeric.csl` (html は `#+QUARTO_HTML_OPTIONS`)．README の書き方の表に「番号式の文献」．
  講演の文献 5 件 (Čencov を含む) で，html の一覧が [1]〜[5]・著者順・「S. Amari and H. Nagaoka」の形になることを確かめた．
  typst は csl のパスの `_` を扱えない (前からの制限) ので使えない．

## 要望: 解説文 (report) の表題に，和文の所属と氏名・英文の氏名と所属・連絡先の脚注を出したい (紀要の書式)
- 日付・出所: 2026-11-03，講演の案件 (詳しくは _meta)
- 今: report-latex / report の表題には AUTHOR (氏名) だけが出る．#+INSTITUTE は front matter の institute: に入るが表題に出ない．#+EMAIL は出ない．
- 望むこと: 数学系の紀要によくある次の表題の形 (LaTeX と html．typst もできれば)．
  #+begin_example
                         題
        和文の所属 (複数行可)　氏名*
               英文の氏名 (姓は大文字)
               英文の所属
  ----
  *連絡先 (メール) の脚注
  #+end_example
  org の書き方 (keyword の名前) は任せる．例えば #+AUTHOR，#+INSTITUTE，#+EMAIL は今のままで，英文は #+AUTHOR_EN / #+INSTITUTE_EN のようなもの．
  何も書かなければ今の表題のまま．概要 (#+begin_abstract) はこの表題の下に出る．
- 確かめ方: report-latex.org の解説文で，PDF と html の表題が上の形になり，脚注の印が氏名に付くこと．
- 済 (2026-11-03，ox-quarto の拡張): keyword は `#+AUTHOR` (氏名)，`#+INSTITUTE` (和文の所属．行を重ねてよい)，`#+EMAIL` (脚注 *)，
  `#+AUTHOR_EN` (英文の氏名．姓の大文字はそのまま書く)，`#+INSTITUTE_EN` (英文の所属)．ox-quarto-ext-theme.el が front matter の
  `oxq-email` / `oxq-author-en` / `oxq-institute-en` に書き出し，`_quarto/lib/title-block.lua` (report-latex / report-typst の filters) が表題を組む．
  INSTITUTE / EMAIL / AUTHOR_EN / INSTITUTE_EN のどれも無ければ今まで通り．LaTeX は `\author{…\thanks{…}}` (印 *)，
  html は表題の下に中央寄せの 3 行 (メールは脚注．印は番号) と，その下に概要，typst は `#align(center)` と `#footnote(numbering: "*")`．
  html と typst の PDF で上の形になることを確かめた．LaTeX は英文の scrartcl で \author と \thanks の形を確かめた (クラウドでは和文の PDF を組めない．Mac で make を)．

## 不具合: ams-numeric.csl で和文の著者名に「.」と「and」が付く
- 日付・出所: 2026-11-03，講演の案件 (詳しくは _meta)
- 再現: 和文の著者の項目 (author = {園田, 翔 and 村田, 昇}) を ams-numeric.csl で文献一覧にすると
  「[2] 園田翔. and 村田昇., 深層学習の…, 数理解析研究所講究録 2001 (2016) 64–73.」になる (pandoc 3.1.3 と 3.6.1 で同じ)．
  `initialize-with=". "` の「.」が漢字の名の後にも付き，`and="text"` の「and」が入る．和文の書式の例は「甘利俊一, 長岡浩司, 情報幾何の方法, …」(区切りは「, 」，and なし)．
- 試したこと: bibliography に `<layout locale="ja">` を足す CSL 1.0.2 の書き方は，pandoc の citeproc が「Multiple layout elements present in bibliography」で受け付けない．
- 望むこと: 和文 (漢字・仮名) の名だけ「.」を付けず，和文の著者どうしは「, 」でつなぐ (and を入れない)．csl でできなければ，文献一覧の後処理の Lua フィルタ (report の filters に) でもよい．
  あわせて，並べ替えで和文の著者が欧文の後ろにまとまる (Unicode 順) のは今は許す (例の紀要は読みの順だが，読みの欄が無いので)．
- 確かめ方: 上の項目と欧文の項目を並べた文献一覧が「園田翔, 村田昇, 題, …」と「S. Sonoda and N. Murata, 題, …」になること．
- 済 (2026-11-03，ox-quarto の拡張): csl では書き分けられず (文字の種類の条件が無い．item の language は Zotero の項目に無い)，
  Quarto は citeproc を全部の filter の後に回すので，citeproc の前に文献のデータを直す `_quarto/lib/cjk-names.lua` を report の filters に足した．
  著者 (編者・訳者) が全員和文なら全員を 1 つの literal の名「園田翔, 村田昇」に (頭文字の「.」も and も付かない)，欧文と混じるなら和文の名だけ literal に (and は残る)．
  効くのは csl が ams-numeric.csl のとき (front matter の `oxq-cjk-names: true` でも)．`bibliography:` は `references:` に置き換わる．
  和文 3 件 (著者 1・2・3 名) と欧文 2 件で，html と tex の一覧が「園田翔, 村田昇, 深層学習の積分表現, 数理解析研究所講究録 2001 (2016) 64–73.」
  「甘利俊一, 長岡浩司, 村田昇, …」「S. Sonoda and N. Murata, …」「L. Ambrosio, N. Gigli, and G. Savaré, …」になることを確かめた．並べ替えは和文が欧文の後ろ．

## 要望: 解説文 (report) の紀要の形の表題で，共著者ごとに所属を付けたい
- 日付・出所: 2026-11-03，講演の案件 (詳しくは _meta)
- 今: `_quarto/lib/title-block.lua` は著者が 1 人の形で，`#+AUTHOR` の氏名をまとめて 1 つにし，`#+INSTITUTE` の最後の行の後ろに置く
  (「所属　氏名1，氏名2*」)．共著で所属が違うと書き分けられない (今は氏名と所属に ¹² の印を手で付けて回避)．
- 望むこと: 共著の紀要によくある次の形 (LaTeX と html．typst もできれば)．
  #+begin_example
                         題
        所属 A　　　　　氏名 1*
        所属 A，所属 B　氏名 2
          英文の氏名 1 and 英文の氏名 2
          英文の所属 (著者ごと，または ¹² の印付きで)
  ----
  *連絡先 (メール) の脚注 (連絡を受ける著者だけ)
  #+end_example
  org の書き方は任せる．例えば `#+AUTHOR` を著者ごとに複数行書き，`#+INSTITUTE` も同じ順に複数行 (1 人の所属が複数なら「，」でつなぐ)，
  `#+EMAIL` はどの著者に付けるかを書けるようにする，など．1 人のときは今の形のまま．
- 確かめ方: report-latex.org の解説文で 2 人・所属が 1 つと 2 つの例を組み，PDF と html の表題が上の形になること．
- 済 (2026-11-03，ox-quarto の拡張): 書き方は `#+AUTHOR: 村田 昇 \and 赤塚 育海` (org の LaTeX と同じ．org は #+AUTHOR を何行書いても 1 つにつなぐため)，
  `#+INSTITUTE:` を著者の順に 1 行ずつ (1 人の所属が複数なら「，」でつなぐ)，`#+EMAIL: メール` (1 人目に．`2:メール` なら 2 人目)，
  `#+AUTHOR_EN:` を著者ごとに 1 行ずつ (and でつなぐ)，`#+INSTITUTE_EN:` は行ごと．著者が 2 人以上なら所属 (右寄せ) と氏名 (左寄せ) の表
  (LaTeX は \author の中の tabular，typst は grid，html は 1 人 1 行の grid)．1 人のときは今までの形．
  html のメールは脚注をやめて，氏名に * を付け表題の欄の最後に「* メール」の行にした (余白の脚注だと Quarto の段組みで行が崩れた．1 人のときも同じ)．
  依頼の例 (2 人，所属 1 つと 2 つ) で html と typst の PDF が上の形になること，LaTeX は英文の scrartcl で tabular と \thanks の形を確かめた (和文の PDF は Mac で)．

## 要望: oxq-bib.py が既定で pubstate を外すので，番号式の文献一覧に「投稿中」などが出ない
- 日付・出所: 2026-11-05，講演の案件 (詳しくは _meta)
- 今: `tools/oxq-bib.py` の既定の --drop に `pubstate` が入っている．`_quarto/csl/ams-numeric.csl` は書誌の最後に `status`
  (biblatex の pubstate) を出すが，refs.bib に入らないので出ない．note は ams-numeric では出ない．
  投稿中の論文 (`@unpublished`，`pubstate = {投稿中}`) が「著者, 題, 2026.」で終わり，投稿中かどうかが読めない．
- 望むこと: 既定の --drop から `pubstate` を外す (あるいは talk.mk から --drop を渡せる変数を用意する)．
  Zotero / Better BibTeX の書き出しの pubstate (forthcoming，submitted など) が入る項目にも効く．
- 確かめ方: `pubstate = {投稿中}` の項目を引いた report で，番号式の一覧が「…, 2026, 投稿中.」になること．
- 済 (2026-11-05，ox-quarto の拡張): 既定の --drop から pubstate を外した (今の既定: abstract file keywords urldate annotation bibsource timestamp)．
  外したいときは今まで通り `--drop` で指定する．@unpublished に `pubstate = {投稿中}` の項目で，refs.bib に pubstate が残り，
  ams-numeric.csl の一覧が「[1] I. Akatsuka and N. Murata, The geometry of foundation models, 2026, 投稿中.」になることを確かめた．
  APA (apa.csl) では本文の引用は (Akatsuka & Murata, 2026) のまま．正本に pubstate のある項目は，make bib をやり直すと refs.bib に pubstate が入る．

## 不具合: 発表者ノートの数式の中の `\#` が，ノート付きの PDF で `#` になり lualatex が止まる
- 日付・出所: 2026-11-07，講演の案件
- 何が起きたか: 講演の org の `#+begin_notes` の中に `\(\frac1n\#\{i:\dots\}\)` (個数の記号として `\#`) と書いたら，
  `make slide-notes` (tools/oxq-pdf.py) が作る中間の tex で `\(\frac1n#\{i:\dots\}\)` とバックスラッシュが落ち，
  lualatex が `You can't use 'macro parameter character #' in math mode.` で止まった (PDF ができない)．
  同じ式は数式の中なので，LaTeX としては `\#` のままでよいはず．
- 回避: 講演の org では `\bigl|\{i:\dots\}\bigr|` に書き換えた．
- 確かめてほしいこと: どの段階で落ちるか (org → qmd，qmd のノートの取り出し，pandoc による tex 化)．
  slide.html (MathJax) でも同じ式が崩れるか．`\%`，`\&`，`\$`，`\_` など他のエスケープも同じことが起きるか．
  ノートの中の数式は書いたまま tex に渡るのが望ましい．詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-11-07，ox-quarto の拡張): 落ちていたのは org → qmd の段階．特殊ブロック (::: {.notes}，callout など) の中身から，
  ox-quarto 本体 (と ox-quarto-ext-block.el) が「div の中の見出しを効かせる」ために `\#` をすべて `#` に戻していて，数式の `\#` も消えていた
  (slide.html の MathJax にも `#` が渡っていた)．見出しの形 (行頭の `\#` の後に `#` と空白) だけを戻すようにした．
  `\%`，`\&`，`\$`，`\_` はもともと落ちない (戻すのは `\#` だけだった)．ノートの行内の数式と別行の数式 (行頭の `\#\{i\}` も) と callout の中で，
  qmd と html に `\#` が残ることを確かめた．samples の qmd は同じ．ノート付きの PDF (MathJax が要る) はクラウドで作れないので，講演の make slide-notes で確かめてほしい．

## 要望: 埋め込んだ html (iframe) の段を，スライドの頁送りで進めたい
- 日付・出所: 2026-11-07，講演の案件 (詳しくは _meta)
- 今: `#+begin_iframe` で埋め込んだデモ (場面や段を持つ html) は，中をクリックしてデモのボタンやキーで進めるしかない．
  頁送りのキー (→ ← / PageDown PageUp / スペース．リモコンも) はスライドにしか効かず，デモの段と頁送りが別の操作になる．
- 望むこと: スライドの頁送りで，まず埋め込んだデモの段を進め，デモの端まで来たら次の頁 (前の頁) へ移る．
  前の頁から来たらデモの最初の段，後ろの頁から戻ったら最後の段で開く．デモの中をクリックしたあとも同じ動き．一覧 (o) と印刷 (?print-pdf) では何もしない．
  - org の書き方の案: `#+begin_iframe :src "demo.html" :steps t`，または src に `?embed` を含むものを対象にする．
  - デモの側は小さな約束だけにする: `window.demoSteps = {next(), prev(), start(), end()}` (next / prev は進めたら true)．
    ox-quarto がデモに読み込ませる部品 (例 `_quarto/lib/embed-steps.js`) を用意し，やり取りは postMessage
    (`{channel, type: 'step' | 'enter' | 'ready' | 'ack' | 'edge'}`．step を受けたら ack，端なら edge を返し，親が頁を送る．ack が来なければ親は普通に頁を送る)．
  - デモの側の部品は，埋め込みのときに帯やボタンを隠す (デモごとに CSS で) と，段の題を図の上に出す一行の欄も持てるとよい．
  - 配布用の PDF は今の `:poster` のままでよい．
- 参考: 講演の案件で実装した (スライドの側 1 本，デモの側 1 本．reveal.js 5.1.0 と playwright で → ← の往復を確かめた)．
  同じ考えの既存の例として，段を持つ図を iframe に入れ，親の頁送りで図の段を進める書き出し (slide studio 形式) がある．
- 確かめ方: 段を持つデモを埋め込んだ頁で，→ を押すと段が進み，最後の段の次で次の頁へ，← で戻ると最後の段から逆にたどれること．
- 済 (2026-11-08，ox-quarto の拡張): `#+begin_iframe :src "demo.html?embed" :steps t` (src に `?embed` だけでも同じ)．
  スライドの側は `_quarto/lib/iframe-steps.html` (iframe.lua が対象の iframe があるときだけ読み込む．講演の deck-steps.js と同じやり取り)，
  デモの側は `_quarto/lib/embed-steps.js` (デモに写して `<script src>` で読む．`window.demoSteps = {next, prev, start, end}`，
  `?embed` で `html.embed`，`window.embedCaption(文)` で図の上の題の欄)．帯やボタンを隠す CSS はデモの側で `html.embed …`．
  頁を移ったら前の頁のデモに残ったキーの焦点をスライドに戻すようにした (デモをクリックした後，次の頁でもキーがデモに行っていた)．
  samples の iframe-sample に「頁送りで段を進める」(org/iframe/steps.html)．Quarto の書き出しの上で playwright により，PageDown で段 1→5 → 次の頁，
  PageUp で戻ると段 5 から，デモをクリックした後の → も同じことを確かめた．talk.yaml は navigation-mode: vertical なので節の中の頁の間は ↓ / PageDown / スペース．

## 要望: `#+DATE` に文字 (「〜の講演の拡大版」など) を書くと html で Invalid Date になる
- 日付・出所: 2026-11-07，講演の案件
- 今: ox-quarto は `#+DATE` の値をそのまま `date:` に書き出す．Quarto は `date:` を日付として読むので，
  日付として読めない文字は (引用符で囲んでも) 表紙に Invalid Date と出る．`#+DATE: 2026-01-01` のような日付だけなら出る．
  org の書き出しの不具合ではないが，org の `#+DATE` は自由な文字を書ける欄なので，気づきにくい．
- 今のやり方: 日付だけを `#+DATE` に書き，文字は `date-format` の `[ ]` の中に入れる (dayjs の書式で，`[ ]` の中は文字のまま出る)．
  `#+QUARTO_OPTIONS: date-format:YYYY-MM-DD[の講演の拡大版]` → 表紙は「2026-01-01の講演の拡大版」．
  ただし `#+QUARTO_OPTIONS` の値には空白を書けないので，日付と文字の間に空白を入れられない．
- 案 (どれか):
  - `#+DATE` が日付 (YYYY-MM-DD などと today / last-modified) で始まらなければ，日付の部分を `date:` に，残りを `date-format` の `[ ]` に入れて書き出す．
    日付が無ければ (文字だけなら) `date:` を出さずに，表紙の日付の欄に文字をそのまま出す (title-slide の partial かフィルタで)．
  - あるいは `#+QUARTO_DATE_FORMAT: YYYY-MM-DD [の講演の拡大版]` のように空白を含む書式を書けるキーワードを足す．
  - 少なくとも README.org の「よく使う書き方」に，`#+DATE` には日付だけを書くこと，文字を添えるなら date-format を使うことを載せる．
- 確かめ方: `#+DATE` に文字を含めた org から revealjs・html・pdf を書き出し，表紙に Invalid Date が出ないこと．
- 済 (2026-11-08，ox-quarto の拡張): 案 1 と 2 の両方．ox-quarto-ext-theme.el が #+DATE を分ける:
  先頭が日付 (YYYY-MM-DD，today，now，last-modified) で後ろに文字があれば `date: 2026-01-01` と `date-format: "YYYY-MM-DD[ の講演の拡大版]"`，
  日付が無く文字だけなら `date: today` と `date-format: "[文字]"` (文字だけが出る)．日付の書式は新しい `#+QUARTO_DATE_FORMAT:` (空白を書ける．例 `YYYY年M月D日`)．
  日付だけの #+DATE は今まで通り．README の書き方の表に一行．revealjs・html・LaTeX・typst で「2026-01-01 の講演の拡大版」，
  文字だけ，`#+QUARTO_DATE_FORMAT: YYYY年M月D日` との組み合わせ (「2026年1月1日 (拡大版)」) を確かめた．

## 要望: 調べ物のノート (org) を PDF / html にする共通の規則 (講演の research/ や講義のメモなど)
- 日付・出所: 2026-11-09，講演の案件
- 何をしたいか: 講演の research/ に置いた調べ物のノート (org) を，解説文 (companion) と同じ report-latex の形で PDF と html にしたい．
  ノートは何本も増えるので，`make <名前>.pdf` / `make <名前>.html` / `make` (全部) で作れる形を，どの案件でも同じに使いたい．
- 今のやり方: 講演の research/ に Makefile を手で書いた (talk.mk の org → qmd → PDF の規則を写したもの)．
  - `%.qmd: %.org $(ELISP)` (export-batch.el)，`%.pdf: %.qmd` (`quarto render --to pdf`)，`%.html: %.qmd`．`.PRECIOUS: %.qmd`．
  - 対象は `$(wildcard *.org)` から，ノートでない org (書誌の控えなど) を `NOT_NOTES` で除いたもの．`make clean` は org 以外の生成物 (qmd，pdf，html，tex，log，aux，_files) を消す．
  - research/ に `_quarto` と `_extensions` のリンク (talk/ と同じく ox-quarto を指す) を張り，ノートの頭書きは
    `#+SETUPFILE: _quarto/org/report-latex.org` と `#+QUARTO_PDF_OPTIONS: fontsize:11pt`．`#+OPTIONS: toc:2` を書くと org が目次を本文に書き込み，report-latex の目次と二重になる．
- 案:
  - ox-quarto の tools/ に共通の部品 (例 `notes.mk`) を置き，案件のフォルダの Makefile は `OXQ ?= …` と `include $(OXQ)/tools/notes.mk` (と必要なら NOT_NOTES) だけにする．talk.mk と同じ考え．
  - 雛形 (samples/ に research/Makefile とノートの頭書きの例) と，`_quarto` / `_extensions` のリンクの張り方を README.org に．
    ノートの頭書きの雛形の SETUPFILE (例 `_quarto/org/note.org` を report-latex の別名にする) があると，あとで書式を分けたくなったときに楽．
  - 文献を引くノート用に，`refs.bib` があれば使う (oxq-bib.py で LIBRARY から抜き出す規則を選べる) と便利．
  - 表の中の数式に `|` (絶対値) を書くと org が列の区切りと読んで LaTeX が止まる．README の注意に一行あるとよい (`\lvert … \rvert` で書く)．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-11-10，ox-quarto の拡張): `tools/notes.mk` と雛形 `samples/notes/` (Makefile，example.org，_quarto と _extensions のリンク)．
  案件の Makefile は `OXQ ?= …`，`NOT_NOTES := …`，`include $(OXQ)/tools/notes.mk` だけ．`make` (PDF) / `make html` / `make <名前>.pdf` / `make qmd` /
  `make clean` / `make links` (リンクを張る) / `make bib` (`NOTES_BIB := refs.bib` を書いたとき．`pending.bib` があれば読む)．
  ノートの頭書きは `#+SETUPFILE: _quarto/org/note.org` (新しい `_quarto/yaml/note.yaml`)．ユーザーの希望で Tufte 形式 (脚注・文献の書誌・図の見出し・
  補足の図 `#+begin_column-margin` を右の余白に．handout-latex.yaml をもとに本文 11pt，節の番号，目次 (html は左))．
  `#+QUARTO_PDF_OPTIONS: fontsize:11pt` は要らなくなった．文献の末尾の一覧は出ない (引いた所の横に書誌)．
  README.org に「研究ノート」の節 (目次の二重と表の中の `|` の注意も)．雛形で html を，余白の配置は英文に替えた PDF (pdflatex) で確かめた．和文の PDF は Mac で．

## 不具合: 列に callout を 1 つだけ置いたとき，包みが無いと高さがそろわない (2026-11-18)
- revealjs の html では，列に置いた callout は div で包まれず `.column > .callout` になる．parts.scss の「a column holding only one callout」の選択子は
  `> div:only-child > .callout` と `> div:only-child > div:only-child > .callout` だけなので，`.text-NN` で包んだときしか効かない．
- 案: `.columns:has(> .column > .callout:only-child)` と `.column:has(> .callout:only-child)` (と `> .callout` に flex: 1) を加える．
- 回避: `#+begin_callouts :ncol 2` ならそろう．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-11-18): parts.scss の選択子に `.column > .callout:only-child` (包み無し) を加えた．包み 0・1・2 段のどれでも，列の中身が callout 1 つだけならそろう．
  列に本文と callout が混ざるときは今まで通り．`#+begin_callouts` の中にじかに置いた callout にも備えた．cloud で 4 通りの書き方を render して高さを測った．

## 不具合: `#+begin_callouts :ncol N` の N が効かず，いつも 2 列になる
- 日付・出所: 2026-11-18，講演の案件
- 今: org の `#+begin_callouts :ncol 3` は qmd で `::: {.callouts ncol="3"}` になるが，pandoc の html の書き出しは
  知らない属性に data- を付けるので，html では `<div class="callouts" data-ncol="3">` になる．
  parts.scss の選択子は `.reveal .callouts[ncol="3"]` なので一致せず，既定の 2 列のまま (:ncol 1 も :ncol 3 も 2 列)．
  3 つの callout を :ncol 3 で並べると 2 段になり，頁からはみ出した．
- 案: parts.scss の `@for` の選択子を `&[data-ncol="#{$n}"]` にする (念のため `&[ncol="#{$n}"]` と両方でもよい)．
  見本 (samples/org/talk-sample.org) に :ncol 3 か :ncol 1 の例を足すと気づける．
- 確かめ方: :ncol 1 / 3 の callouts を書き出し，html で 1 列 / 3 列に並ぶこと．
- 済 (2026-11-18): parts.scss の選択子を `[data-ncol="N"]` と `[ncol="N"]` の両方に．cloud で :ncol 1 / 3 が 1 列 / 3 列に並ぶことを確かめた．
  samples/org/talk-sample.org に「3 つを 1 行に (:ncol 3)」の頁を足した．

## 要望: 列の callout を伸ばすのは，隣の列も callout のときだけにしたい
- 日付・出所: 2026-11-18，講演の案件
- 今: 76097b7 / d1f2fc2 から，callout が 1 つだけの列は行の高さまで伸びる．隣の列が図 (R の図など) のときも伸びるので，
  図の高さに合わせて callout が縦に長くなり，下に空いた箱が残る．講演の org の頁では，左の列の callout は本来 339px，右の図の列が 561px で，
  callout が 561px に伸びた (見た目が悪いうえに，頁の下端に近くなる)．
- 望むこと: そろえたいのは「callout を横に並べたとき」なので，同じ columns のすべての列が callout だけのときに限って伸ばす．
  図・コード・本文の列と並んだ callout は今まで通り中身の高さ．
  - 例: `.reveal .columns:not(:has(> .column:not(:has(<callout だけ>))))` のように「callout だけでない列」が無い columns に限る．
  - あるいは逆に，伸ばさない印 (例 `#+attr_quarto: :class "no-stretch"` を columns か column に) を用意する．前者の方が書き手の手間がない．
- 確かめ方: 左に callout，右に図の columns で callout が中身の高さのままであること．左右とも callout なら下端がそろうこと．
- 済 (2026-11-18): 前者の形で．CSS は :has を入れ子にできないので，ox-quarto-ext (block.el) が書き出すときに判定し，
  どの列 (flow-arrow の列は除く) も callout 1 つだけ (#+begin_text-90 などの 1 段の包みと # の注釈は可) なら `::: {.columns .callout-row}` にする．
  parts.scss は `.columns.callout-row` の callout だけを伸ばす．cloud で callout と図の列 (callout は中身の 101px のまま)，3 列とも callout，矢印をはさむ 2 つの callout を確かめた．
  書き出し直しが要る (talk.mk は lisp に依存するので make で書き出される)．

## 不具合: 主題の部分が空 (PUB_FILES が空) だと make publish が止まる (2026-11-19)
- 初めての公開で主題の部分に置くものが無い (PUB_FILES が空，原本の items: []) と，publish-stage が `oxq-publish.py topic` をファイル無しで呼び，
  argparse (`files` の nargs="+") で止まる．主題が無いと publish-edition も止まるので，版だけを公開できない．
- 案: topic の `files` を nargs="*" にして，meta.yml だけの主題を作れるようにする (talks の check.py は主題の空の items を許している)．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-11-19，公開の仕組み): 案のとおり oxq-publish.py の topic の `files` を nargs="*" にした (publish.mk はそのままで通る)．
  主題は meta.yml と頁だけになり，`make publish-all` で版も出る．空の主題を写し直しても版のフォルダは消えない．
  samples/publish/test.sh に「主題が空」の 7 項目 (全部で 152)．直す前の oxq-publish.py では止まることも確かめた．

## 要望: Tufte 形式の解説文でも紀要の形の表題を使いたい (2026-11-23)
- 日付・出所: 2026-11-23，講演の案件
- 今: 紀要の形の表題 (`#+INSTITUTE` / `#+EMAIL` / `#+AUTHOR_EN` / `#+INSTITUTE_EN`，共著の `\and`) は _quarto/lib/title-block.lua が組むが，
  これを読むのは report-latex.yaml (と report-typst) だけで，handout-latex.yaml / handout-typst.yaml の filters には無い．
- 望むこと: handout-latex / handout-typst でも title-block.lua を読む (右の余白の広い版面に合う組み方で)．和文の著者名の表記 (cjk-names.lua は番号式の csl 用) も APA の handout で確かめる．
- 確かめ方: handout-sample.org に共著・所属・英文の氏名を書いて，PDF と html の表題が report-latex と同じ形になること．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-11-23): handout-latex.yaml / handout-typst.yaml の filters に cjk-names.lua と title-block.lua を足した (note.yaml は前から)．
  handout-sample.org に共著の表題の書き方 (注釈) を足した．cloud で共著・所属 2 行・メール・英文の氏名と所属の例を PDF (LaTeX)・html・PDF (typst) にして確かめた．
  - LaTeX: 表題は本文の幅 (115mm) の中央．メールはページの下の脚注 *．
  - typst: 脚注が余白の注になり印 * が番号に替わって本文の注の番号もずれたので，handout-typst.yaml の `oxq-title-mail: line` で html と同じ「* メール」の行にした．
  - 同時に見つけた不具合を直した: LaTeX で書誌を余白に出すとき (handout-latex / note)，漢字を含む文献のキー (山田_2025_… の形) は余白にキーがそのまま出て
    `_` で LaTeX が止まり，本文の引用も (?) になっていた (pandoc の LaTeX が書誌のラベルを ASCII に直すので Quarto が書誌を見つけられない)．
    直し方は _quarto/lib/cite-key-escape.lua (別のチャットが同じ日に作った．yaml の filters に at: post-finalize で読み，Quarto が置いた
    `{?quarto-cite:KEY}` の KEY を pandoc と同じ規則で ASCII にする)．一度 cjk-names.lua で文献のキーを替える形で直したが，ユーザーの判断でこちらにまとめた．
  - Tufte 形式の文献 (2026-11-23，ユーザーと相談): 本文の引用 (一覧へのリンク) と最後の参考文献の一覧は Quarto (citation-location: document)，
    余白は _quarto/lib/cite-margin.lua が短い書誌「著者 (年). 題. 誌名.」を置く．
  - APA の和文の著者名: 一覧の「山田太郎., & 鈴木花子. (2025).」の . は残る (本文 (山田 & 鈴木, 2025) と一覧を pandoc が 1 回で作るので，
    本文と一覧で別の形にできない．ユーザーの判断で APA のまま)．余白は「山田・鈴木 (2025)」．typst の一覧 (内蔵の APA) は「山田太郎, & 鈴木花子.」．


## 要望: 左に図 (画像または iframe の動画)・右に説明を置く頁の型をテーマで用意したい (2026-12-03)
- 日付・出所: 2026-12-03，講演の案件
- 今: 列 (`#+begin_columns`) の左に画像，右に説明を置くと，画像はテーマで `float: right` になり列の右端に寄る．
  iframe は `.iframe-wrap` で中央に置かれ，上下の余白も違う (画像は段落の余白で 17px ほど下がる)．
  そのため画像の頁と iframe の頁を続けて見せると，同じ大きさに指定しても図の位置が左右・上下にずれる．
  また列は上端でそろうので，右の説明が長いと左の図が上に貼り付く．講演の側は頁の中の `<style>` で回避している．
- 望むこと: 「左に図・右に説明」の型をテーマで扱えるようにしたい．例えば
  - 左の列の画像と iframe を同じ規則で置く (float なし，中央，余白なし)．大きさ (幅と縦横比) を 1 か所で決められる．
  - 左右の列を上下中央にそろえる．右の説明はスクロールの箱 (縦だけ．文は折り返す) と文字・数式の大きさ (85% など) を既定にできる．
  - 2 つの図を上下に並べた比べる図 ({.fig-tall}) でも同じ型が使える．
- 確かめ方: 画像の頁と iframe の頁を続けて置き，図の左上の位置と大きさが同じになること．右の説明が長くても左の図が上下中央にあること．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-12-03): ユーザーと相談して 2 つ (A＋C)．
  - A (既定の規則．oer-revealjs.scss): 列の中身が図だけ (画像・iframe・見出し付きの図) なら，画像の右寄せ (float) と段落の余白をやめて列の中央に置き，
    その列のある columns の列を上下中央にそろえる．画像の頁と iframe の頁で図の位置 (34, 77)・大きさ (508×427) が同じになった (1050×700)．
  - C (新しい型): `#+begin_fig-text` の中に図と説明を続けて書くと，`_quarto/lib/fig-text.lua` が左右の列に組む．左は図 (画像も iframe も同じ幅
    `:width`．既定は列の 90%．iframe の高さは `:ratio`)，右は縦だけのスクロールの箱 (`.scroll-y`) と文字・数式 85% (`:text`)．左右は上下中央．
    `:split "55%"`．画像の頁・iframe の頁・説明が長い頁で図の位置と大きさが同じことを確かめた．samples/org/talk-sample.org に例．

## 要望: 埋め込んだデモから，マウスが外へ出たらキーボードの入力先をスライドに戻したい (2026-12-03)
- 日付・出所: 2026-12-03，講演の案件
- 今: iframe のデモの中をクリックする (再生のボタンなど) と，キーボードの入力先がデモに移る．embed-steps.js は入力先がデモにあるときの
  space・→ をデモの段送りとして扱うので，段送りの無い iframe (`:steps` なし) では space で頁がめくれなくなる．段送りのある iframe でも，
  マウスを外へ出しても入力先はデモに残る．
- 望むこと: マウスがデモの外へ出たら，デモの焦点を外して入力先を親 (スライド) に戻す．embed-steps.js に入れれば，写して使うデモすべてで効く．
- 案 (講演の側で使っている小さなスクリプト):
  ```js
  if (window.parent && window.parent !== window) {
    document.documentElement.addEventListener('mouseleave', function () {
      try { document.activeElement && document.activeElement.blur && document.activeElement.blur(); } catch (e) {}
      try { window.blur(); } catch (e) {}
      try { window.parent.focus(); } catch (e) {}
    });
  }
  ```
- 確かめ方: 親の頁に iframe でデモを置き，デモの中をクリックして space (デモが受け取る)，マウスを外へ出して space (親が受け取る)．
  講演の側では Playwright でこの順に押して確かめた (デモの中: 親のキー 0 回，外へ出した後: 1 回)．
- 詳しくは _meta (to-ox-quarto.org)．
- 済 (2026-12-03，ox-quarto の拡張): `_quarto/lib/embed-steps.js` に入れた (`:steps` の有無によらず効く)．文字を打つ欄 (text の input・textarea など) に
  焦点があるときは戻さない．デモに写した embed-steps.js を新しいものに替えれば，講演の側の embed-focus.js は外せる．

## 要望: 図と説明の頁 (#+begin_fig-text) の右の列で，幅を超える数式が黙って切れないようにしたい (2026-12-05)
- 日付・出所: 2026-12-05，講演の案件 (聴き手からの指摘)
- 今: 右の列 (縦のスクロールの箱，数式 85%) に列の幅を超える別行の数式 (equation・align) を置くと，右端がそのまま切れる．
  横には動かせないので，括弧や式の末尾が見えなくなる．書いた環境では収まっていても，閲覧する側の字形で幅が数 % 変わると切れる
  (1050×700 の書き出しで幅 417px の列に対し，式の幅が 99% のものが別の環境で切れた)．
- 望むこと: 幅を超える別行の数式は，その式だけ列の幅に縮める (または横にスクロールできるようにする)．少なくとも，切れていることが分かるようにしたい．
  oxq-mathjax-check か書き出しの後の確かめで，列の幅に近い式を知らせてもらえると，原稿の側で直しやすい．
- 講演の側の回避: 式を短くした (説明の \text{...} を外して箇条書きへ，長い差を記号で置く，雑音の分布を式の外へ)．
- 済 (2026-12-05，ox-quarto の拡張): `_quarto/lib/math-fit.html` (talk / lecture の include-in-header) が，箱の幅を超える別行の数式だけ文字を縮めて収める
  (60% まで．足りなければその式だけ横スクロール．番号付きも)．fig-text に限らずスライドのどこでも効き，収まっている式は変えない．
  縮めた式はブラウザのコンソールに「oxq math-fit: 頁 N の式を 72% に」と出るので，原稿で直す目安になる．`.no-math-fit` で止める．

## 要望: 図と説明の頁 (#+begin_fig-text) の右の箱を，上下 2 枚の図の頁 ({.fig-tall}) と同じくらいの高さにしたい (2026-12-05)
- 日付・出所: 2026-12-05，講演の案件
- 今: 右の列の縦のスクロールの箱 (.scroll-y) は $scroll-max-height (27.5ex，1050×700 で約 406px) で頭打ち．左の図 (510×428) とほぼ同じ高さで，
  頁の下にはまだ空きがあるのに，説明が少し長いだけでスクロールになる．講演の案件では fig-text の頁 42 枚のうち 10 枚がスクロールしていた．
- 望むこと: fig-text の右の箱の頭打ちを $scroll-max-height-tall (35ex，約 517px．{.fig-tall} の図の頭打ち $fig-full-height と同じ) にする．
  既定を変えるか，ブロックの指定 (たとえば :height "tall") か．35ex にすると，上の 10 枚のうち 8 枚はスクロールが要らなくなる (測った値．残りは箱の中身が 520px と 750px)．
- 案 (parts.scss)．左右の列は上下中央なので，図は箱の高さの中央に来る:
  ```scss
  .reveal .slides section .columns.fig-text-row > .fig-text-body > .scroll-y { max-height: $scroll-max-height-tall; }
  ```
- 済 (2026-12-05，ox-quarto の拡張): 既定を変えた (右の箱の頭打ちを `$scroll-max-height-tall`．1050×700 で 517px)．
  `#+begin_fig-text :height "normal"` で前の 27.5ex，`:height "30ex"` のような長さも書ける (fig-text.lua，parts.scss)．

## 要望: 節が多い講演で節扉の一覧が頁からはみ出す (2026-12-10)
- 日付・出所: 2026-12-10，講演の案件
- 今: 節扉の一覧 (section-toc．`$toc-font-size` 1.25em) は 1 節あたり約 72px (1050×700)．節が 10 個あると最後の項目の下端が約 720px で，
  頁の下の操作の帯にかかる．12 個 (参考文献・付録を含む) では 886px．梗概 (overview) はスクロールの箱になった (2026-12-10) が，節扉は固定の大きさのまま．
- 望むこと: 節の数に応じて節扉の一覧の文字を縮める (例えば 9 節を超えたら自動で縮む) か，講演の側で選べる指定 (deck の指定や org の行) がほしい．
  測った値: 10 節で 1.1em にすると下端 633px．
- 講演の側の回避: 参考文献と付録を {.toc-skip} にし，slide.org の先頭の `#+begin_export html` の `<style>` で `.section-toc { font-size: 1.1em; }` とした (当座)．
- 詳しくは _meta (to-ox-quarto.org に書くほどの事情は無い)．
- 済 (2026-12-22，ox-quarto の拡張): 節が `$toc-fit-items` (8) を超えたら一覧の文字を節の数に比例して縮める (下限 `$toc-min-font-size` 0.8em)．
  それでも収まらなければ縦にスクロール (`$toc-max-height` 600px)．12 節で下端 591px．講演の側の `<style>` は外せる．

## 要望: 見出しの下に文があるとき，:fill "tall" の iframe が頁からはみ出す (2026-12-10)
- 日付・出所: 2026-12-10，講演の案件
- 今: `#+begin_iframe … :fill "tall"` の高さは `$fig-full-height` (約 600px) で固定．見出しと iframe の間に箇条書きが 2〜6 行あると，
  その分だけ iframe の下端が頁の外に出る (測った値: 847px，960px，972px)．
- 望むこと: 見出しと前の要素を除いた残りの高さいっぱいに広げる指定 (例えば `:fill "rest"`) か，tall のときに頁に収まらなければ縮める．
  少なくとも，書き出しの後に頁の高さを超えたことが分かると直しやすい．
- 講演の側の回避: 説明の頁とデモの頁に分けた．1 頁は 2 列 (左に説明 35%，右に iframe `:height "560px"`) にした．
- 済 (2026-12-22，ox-quarto の拡張): `#+begin_iframe … :fill "rest"` を足した．見出しと前の文の下の残りの高さいっぱいに広がり，
  右下の頁番号と矢印の帯の分 (`$iframe-rest-gap` 3.2em) は空ける．iframe は頁の直下に書く (div や列の中は不可)．`:fill "tall"` は今のまま．

## 不具合: make publish-draft がスライドの html で必ず止まる (oxq-draft.py が JavaScript の中の文字列を参照と読む) (2026-12-24)
- 日付・出所: 2026-12-24，講演の案件
- 何が起きるか: 配付版のスライド (embed-resources) を含む写しを `make publish-draft` に掛けると，次のように止まる．
  ```
  oxq-draft: 止めた:
    talk/slide.html: 写しに無いファイルを参照している (${s})
    talk/slide.html: 写しに無いファイルを参照している ('+t+')
  ```
  手元の配付版 4 つを調べると，どれも同じ文字列を含む．解説文の html だけなら通る．
- 原因: `collect` の `REF_RE` が html の全文を見るので，埋め込まれた reveal.js やプラグインの JavaScript のテンプレート文字列
  (``<a href="${s}">``，`<img src="${t}"` など) も参照に数える．
- 直し方の案 (クラウドの複製で試した): 参照を調べる前に `<script>` の中身だけを落とす (タグ自身の `src` は残す)．
  ```python
  SCRIPT_RE = re.compile(r"(<script\b[^>]*>).*?</script\s*>", re.S | re.I)
  # collect の for ref in REF_RE.findall(text): の前に
  text = SCRIPT_RE.sub(r"\1</script>", text)
  ```
  手元のパスの検査 (LOCAL_RE) は全文のまま．これで配付版のスライドと解説文が通り，合言葉で開けて全頁が出た．
  `<script src="x.js">` と `<img src="secret.png">` を含む悪い例は，今までどおり止まった．
- 済 (2026-12-24，ox-quarto の拡張): 案のとおり `oxq-draft.py` の `collect` で，参照を調べる前に `<script>` の中身を落とした (`SCRIPT_RE`．タグの `src` は残す．手元のパスの検査は全文のまま)．
  配付版のスライドで `${s}` などの誤りが出ず，デモの参照 (`../demo/…`) は今までどおり調べることを確かめた．

## 不具合: embed-steps.js を中に写したデモの html で make publish が止まる (oxq-publish.py が注釈の中の例を参照と読む) (2026-12-24)
- 日付・出所: 2026-12-24，講演の案件
- 何が起きるか: `_quarto/bin/oxq-demo-sync.py` で共通の部品を中に写したデモを公開に入れると，次のように止まる．
  `oxq-publish: <デモ>.html: embed-steps.js を参照しているが，公開するファイルに入っていない`
- 原因: `_quarto/lib/embed-steps.js` の先頭の注釈に使い方の例 `<script src="embed-steps.js"><\/script>` があり，`REF_ATTR` が html の全文を見るので参照に数える．
- 直し方の案: 注釈の例の書き方を変える (引用符を付けないなど) か，上の publish-draft の項と同じく，参照を調べる前に `<script>` の中身を落とす (タグ自身の `src` は残す)．
- 案件の側の回避: `demo/embed-steps.js` の写しを置いて `PUB_FILES` に足した．
- 済 (2026-12-24，ox-quarto の拡張): `embed-steps.js` の注釈の例を引用符なし (`<script src=embed-steps.js></script>`) にした．
  `oxq-publish.py` は変えていない (JavaScript で組む参照も拾って写すため，`<script>` の中身は落とさない)．デモは `oxq-demo-sync.py` で写し直せば通る．

## 要望: 頁の最後の一文 (callout-caution) に右下の矢印と頁番号が重なる (2026-12-24)
- 日付・出所: 2026-12-24，講演の案件 (handoff の「題と頁の構成」に合わせた講演の org)
- 今: 「題と頁の構成」の型では，頁の最後に幅いっぱいの callout-caution (最後の一文) を置く．頁の中身が下端近くまであると，
  その箱の右端に右下の頁送りの矢印 (と頁番号) が重なる．1050×700・size-90 の講演で 53 頁のうち 13 頁 (矢印のボタンの範囲と本文の要素の重なりで数えた)．
  多くは上向きの矢印が箱の角に触れる程度だが，箱が 2 行のときは文字のすぐ横まで矢印が来る．矢印の上端は下端から約 110px．
- 望むこと (ユーザーの選択): デモの頁 (:fill "demo") で入れたのと同じく，ふつうの頁でも右下の矢印と頁番号を小さく薄くする (指を載せると元の濃さ) か，
  最後の一文の箱 (頁の最後の callout-caution) の右端を矢印の分だけ空ける．ほかの講演でも同じ型を使うので，道具の側で手当てしてほしい．
- 確かめ方: 中身が 650px を超える頁の最後に 2 行の callout-caution を置き，右下の矢印と箱の重なりを見る．
- 講演の側の回避: していない (要望が入ったら書き出し直す)．
- 済 (2026-12-24，ox-quarto の拡張): ユーザーに聞いて「全頁で小さく薄く」にした．講演 (talk-base.scss) では右下の矢印と頁番号をいつも 0.7 倍・不透明度 0.35 にする
  (指を載せると元の濃さ．`$talk-controls-quiet: false` で元に戻す．`$talk-controls-scale`，`$talk-controls-opacity`)．講義は今のまま．箱の右端は空けていない．

## 不具合 (小): 濃い地の頁で番号付きの一覧の番号が沈む (2026-12-25)
- 日付・出所: 2026-12-25，講演の案件
- 今: `{background-color="#2E273A"}` (lavender の濃い地) の頁に番号付きの一覧を置くと，番号が主色 (#8241A2) のままで読みにくい．jade でも同じ．
  `talk-base.scss` の「暗い頁」の規則は `ul > li::before` の目印だけを明るくしていて，`ol > li::marker` が抜けている．
- 案: 同じ所に `ol > li::marker { color: $dark-bg-strong-color; }` (か `$oer-on-dark-muted`) を足す．
- 案件の側の回避: org の先頭の `<style>` に `.reveal .slides section.has-dark-background ol > li::marker{color:#E6BDF0}` を書いた．
- 確かめ方: 濃い地の頁に番号付きの一覧を置き，番号が本文と同じくらい読めること．
- 済 (2026-12-25，ox-quarto の拡張): talk-base.scss の暗い頁の規則に `ol > li::marker { color: $dark-bg-strong-color; }` を足した (太字と同じ明るい色)．`<style>` の回避は外せる．

## 不具合: LaTeX の PDF で \boldsymbol が太字にならない (2026-12-25)
- 日付・出所: 2026-12-25，講演の案件 (Tufte 形式の解説文)
- 今: `handout-latex` の PDF では，`\boldsymbol{\theta}` や `\boldsymbol{z}` が普通の太さの斜体で出る (html の MathJax では太字)．
  ベクトルと成分の区別が PDF で付かない．エラーも警告も出ない．
- 原因: lualatex では unicode-math が読まれ，amsmath の `\boldsymbol` は太字の数式フォント (mathversion bold) に切り替えようとするが，
  Latin Modern Math には太字の版が無い．unicode-math では文字の側の `\symbf` / `\symbfit` を使うことになっている．
- 案: `_quarto/tex/ja-latex.tex` に次を足す (クラウドで Quarto 1.6.42・TeX Live 2023 で書き出し，ギリシャ文字とラテン文字が太字の斜体になることを見た)．
  `\AtBeginDocument{\renewcommand{\boldsymbol}[1]{\symbfit{#1}}}`
  数字 (`\boldsymbol{0}`，`\boldsymbol{1}`) は斜体の太字が無く細いまま出るので，数字は `\mathbf{0}` と書く．`report-latex` も同じはず (確かめていない)．
- 案件の側の回避: していない (数字だけ `\mathbf` に替えた)．
- 済 (2026-12-25，ox-quarto の拡張): `_quarto/tex/ja-latex.tex` (lecture / report-latex / handout-latex / note) で，unicode-math があれば `\boldsymbol` を 1 文字ずつ
  unicode-math の太字に置き換える: ラテン文字と小文字のギリシャ文字は `\symbfit` (太字の斜体)，数字と大文字のギリシャ文字は `\symbf` (太字の立体．MathJax と同じ形)．
  `\boldsymbol{x_i}` の添字も太字．数字を `\mathbf` に替える回避は要らない．クラウドの lualatex (unicode-math) で確かめた．

## 不具合: 図の見出しに \boldsymbol があると LaTeX の PDF が止まる (a0f2531 の \boldsymbol の直しの続き) (2026-12-25)
- 日付・出所: 2026-12-25，講演の案件 (Tufte 形式の解説文)
- 何が起きるか: 図の見出し (`#+caption:`) に `\(\boldsymbol{x}\)` がある解説文を `quarto render X.qmd --to pdf` すると止まる．
  `! Illegal parameter number in definition of \reserved@a.` → `Fatal error occurred, no output PDF file produced!`
  本文にだけ `\boldsymbol` がある文書は通る．a0f2531 の前は (太字にならないだけで) 通っていた．
- 原因: 見出しは動く引数 (`\sidecaption` など) なので，書き出しのときに `\oxq@bsym` が途中まで展開されて壊れる．
- 直し方: `_quarto/tex/ja-latex.tex` の入口の定義を `\protected` にする (1 語)．
  `\def\oxq@bsym#1{…}` → `\protected\def\oxq@bsym#1{…}`
  クラウド (Quarto 1.6.42，TeX Live 2023，lualatex) で，これで和文の解説文 (26 頁，見出しに \boldsymbol あり) が PDF になり，本文も見出しも太字になることを確かめた．
- 確かめ方: 図の見出しに `\(\boldsymbol{x}\)` を書いた handout-latex の org を PDF にする．
- 済 (2026-12-25，ox-quarto の拡張): 案のとおり `\oxq@bsym` を `\protected\def` にした．見出し・節の題・目次に `\boldsymbol` がある文書で，
  前は同じ誤り (`Illegal parameter number in definition of \reserved@a`) で止まり，直した後は通ることをクラウドの lualatex で確かめた．

## 要望: デモの共通の部品に，重い計算を裏で行う worker.js (仮) を足したい (2026-12-25)
- 日付・出所: 2026-12-25，講演の案件
- 今: 計算に数秒かかるデモは，画面の側で計算すると，その間と次の段の先読みの間に画面が止まる．
  講演のデモ 1 つで Web Worker に移して解消したが (先読みの間の止まりが 1.4〜4.0 秒 → 約 0.03 秒．結果は同じ)，どのデモでも同じ中身になる部分を講演ごとに写すと，
  少しずつ違うものが増え，直すときに全部を回ることになる．
- 望むこと: `_quarto/demo/worker.js` を足し，oxq-demo-sync.py の SOURCES に加える．`/* @common worker.js begin */` の印を置いたデモにだけ写す (軽いデモは今のまま)．
  - 形の案: `const pool = oxqWorkers(source, {workers: 2})`．`source` は計算の部分の文字列 (`'(' + CORE + ')()'`) で，評価すると `job(q, store)` を持つもの．
    - `pool.submit(key, q)`: 計算を頼む (Promise)．同じ鍵の計算が動いていれば，それを待つ．
    - `pool.keepOnly(keys)`: 並べた鍵のほかの計算をやめて Worker を空ける (設定や段が変わったとき)．
    - `pool.usable`: 偽なら画面の側で計算している (そのときは先読みしない)．
  - 部品に入れるもの: Blob からの起動 (別ファイルの Worker は `file://` で読めないため)，複数の Worker と待ち行列，やめるときの terminate と起こし直し，
    Worker を起こせないときに画面の側で計算する代わりの道，計算の誤りを reject で返すこと．
  - 部品に入れないもの: 計算そのもの，図の描き方，どの段を先読みするか (デモごとに違う)．
  - `_quarto/demo/README.md` に心得を足す: 計算は document を使わない 1 つの関数に包む．計算中は前の図を薄くして残し，そろったら画面の状態ごと一度に替える．
    札は少し遅らせて出し，操作は止めない．反復の途中の配置は間引いて控え，再生は描くだけにする．内側のループは Float64Array．
- 確かめ方: Worker あり，`delete window.Worker`，Worker の生成が例外を投げる，の 3 通りで同じ図になる．`file://` と http の両方で開く．
  頁を続けて送ると最後の段だけが出る．`setTimeout(f, 10)` を繰り返した間隔の最大値で，止まりを測る．
- 詳しくは _meta (to-ox-quarto.org)．急がない．
- 済 (2026-12-25，ox-quarto の拡張): `_quarto/demo/worker.js` を足した．形は案のとおり (`oxqWorkers(source, {workers})` と `submit`・`keepOnly`・`usable`)．
  元のコードとの違い: `keepOnly` の後に待ち行列の残りを始める (元は，残した計算が待ちにあると始まらなかった)．やめた計算の Promise は `AbortError` で終わる．
  心得は `_quarto/demo/README.md` の「重い計算」，雛形は `samples/org/iframe/demo-worker.html`．
  確かめ方の 3 通り (と，起こした後に誤りが出る場合) を `file://` と http で試し，同じ図になる (Chromium．Safari では試していない)．

## 不具合: handout-latex の PDF で，頁の先頭に送られた図と表 (longtable) が同じ頁にあると，本文が紙の外に消える
- 日付・出所: 2026-12-25，講演の案件 (解説文)
- 症状: 図 (浮動) が次の頁の先頭に送られ，同じ頁に見出し付きの表があると，その頁が切られず，続きの本文が紙の下にはみ出して見えなくなる．
  書き出しはエラーにならない．log に `Overfull \vbox (… too high) has occurred while \output is active` が出るだけ．
- 原因の見当: longtable の頁の処理と浮動の図の組み合わせ．余白の注 (marginpar) も同じ頁にあったので，その影響かもしれない (切り分けていない)．
- 今のやり方: 表の前にある図に `#+attr_quarto: :fig-pos "H"` を付けて固定すると直る．
- 案: handout-latex / note の yaml で `fig-pos: "H"` を既定にするか，書き出しの後で log のこの警告を見つけて知らせる．
- 済 (2026-12-25，ox-quarto の拡張): `_quarto/tex/ja-latex.tex` で直した (handout-latex・note・report-latex と，これを読む本の PDF に効く)．`:fig-pos "H"` は要らなくなった (付けたままでもよい)．
  - 原因: longtable が表の始めに，その頁で本文に使える高さ (`\@colroom`) を頁いっぱいに戻し，終わっても元に戻さない．先頭に図のある頁で，表の後ろに余白の注や図があると，
    頁が図の高さだけ長くなる．見当どおり余白の注が関わっていた (注が無ければ起きなかった)．LaTeX の開発版の longtable (2026-10) にも同じ所がある．
  - `fig-pos: "H"` を既定にする案は，図の前に大きな空きができるので採らなかった．警告が log に出ないまま行が消える場合もあるので，log を見る案も採らなかった．
  - 確かめ: handout-latex と note の型で，前は 5〜6 段落が消え，直した後は全部残る．図・表・余白の注を乱数で並べた 8 つの文書でも行は消えない (前は 5 つで消えた)．

## 要望: 本編と付録を結ぶリンクを org で短く書きたい (マクロと見た目を共通の設定に) (2026-12-27)
- 日付・出所: 2026-12-27，講演の案件
- 何をしたいか: 本編の「付録 A」の文字から付録の頁へ飛び，付録の頁の題の右上の小さな「本編へ戻る」で元の頁に帰る．質疑で付録を開いて，すぐ戻るため．講義の資料に共通の書き方にする．
- 今のやり方 (0e32a98 で動く): 頁に `:QUARTO_ATTR: {#app-recursion}`，`{#main-annealing}` で名前を付け，org の先頭に次の 2 行を置く．
  ```
  #+MACRO: app @@html:<a href="#/app-$1">付録 $2</a>@@
  #+MACRO: back @@html:<a href="#/main-$1" style="position:absolute;top:0.4em;right:0;font-size:0.6em">本編へ戻る</a>@@
  ```
  本編では `{{{app(recursion,A)}}}`，付録では題のすぐ下に `{{{back(annealing)}}}`．Chromium で 10 本とも行き来できた．
- 困っている所:
  1. 2 行を案件ごとに写している．見た目も style に直に書いている．
  2. `{{{back(…)}}}` の行が空の段落として残り，頁の中身が 1〜16px 下がる．題の下のサブタイトルの前後の間隔も変わる．
  3. org のふつうのリンクでは書けない．`:CUSTOM_ID:` と `[[#…]]` は目印が 1 つ前の頁に付く．`:QUARTO_ATTR:` で名前を付けて `[[#…]]` で指すと，リンクが書き出されない．
     `@@markdown:…@@`，`@@md:…@@`，`@@quarto:…@@` の中のリンクも書き出されない．
- 望むこと: 2 つのマクロを `_quarto/org/talk.org` に入れ，「本編へ戻る」の見た目を scss のクラスにする (文字の大きさと位置は変数で)．戻るリンクだけの段落は高さを取らず，次の段落がサブタイトルとして扱われるようにする．
  マクロの名前と使い方は README.org の「よく使う書き方」に載せる．3 が直れば，なおよい (急がない)．
- 確かめ方: サブタイトルのある頁と無い頁に戻るリンクを置き，置く前と中身の位置が同じこと．題が長いときの重なり．配布用 PDF では文字だけが残ること．
- 済 (2026-12-27，ox-quarto の拡張): マクロ `app` と `back` を `_quarto/org/talk.org` (と `lecture.org`) に入れた．書き方は同じで，slide.org の先頭の 2 行は消してよい (残っていても共通の方が使われる)．
  - 「本編へ戻る」は `parts.scss` の `.back-link` (`$back-link-font-size`，`$back-link-top`，`$back-link-right`，`$back-link-space`)．その段落は流れから外れるので，置く前と中身の位置は変わらない．
    題の右端に空きを取り，長い題は重ならずに折り返す．
  - 3 も直した: `[[#名前][文字]]` が `:QUARTO_ATTR: {#名前}` と `:CUSTOM_ID:` のどちらでも正しい頁へ飛ぶ．`@@quarto:…@@`，`@@markdown:…@@`，`@@md:…@@` も書き出される．
    リンクの先の名前が無いときは，書き出しのときに知らせる．強調 (`*…*`) の中のマクロも効く．
  - 確かめ: サブタイトルのある頁と無い頁，callout，デモ，長い題の 6 頁で中身の位置が置く前と同じ．`?print-pdf` では題の右上に文字が残る (配布用 PDF そのものは作っていない)．

## 要望: pin の頁で，中身が多くても見出しの線と本文の間に最低限の隙間を残したい (2026-12-28)
- 日付・出所: 2026-12-28，講演の案件
- 症状: deck が pin の頁の先頭に，callout を 2 つ並べた columns を置く．頁の中身が多いと，箱の上端が見出しの下線にくっつく (Mac で見えた)．
- 原因: 見出しの下の隙間は `deck-pin.scss` の `margin-bottom: auto` だけで，余りの高さを上下に分けたもの．余りが無くなると 0 になる．
  callout を直に置けば上の余白 (約 16px) が残るが，`.columns` (`.callout-row`) には上の余白が無い．
  Chromium (1280×720) では，書誌の脚注欄 (cite-aside) のある頁で 20px まで縮み，脚注欄を外すと 44px に戻った．Mac では字幅と行の高さの違いでさらに詰まるらしい (Mac では測っていない)．
- 今のやり方: 中身を減らす．その頁では，箱の中と同じ書誌が脚注欄にも出ていたので `{.no-cite-aside}` で外した．
- 案 (試していない): 見出しのすぐ後が `.columns` のときに callout と同じくらいの上の余白 (16px ほど．変数で) を付ける．または pin の頁の見出しの下に最低限の隙間を決める．
- 気を付けること: サブタイトルとデモ (iframe の `:fill "demo"`) の頁は，わざと線のすぐ下に詰めているので変えない．隙間を足して下にはみ出す頁が無いか．
- 確かめ方: 先頭が columns (callout 2 つ)，callout 1 つ，定理，箇条書きの頁を，中身が少ないときと多いときで比べる．Mac でも見る．
- 詳しくは _meta (to-ox-quarto.org)．急がない．
- 済 (2026-12-29，ox-quarto の拡張): `deck-pin.scss` で，見出しのすぐ下が並べた callout (`.callout-row`) のとき，上に `$pin-box-gap` (0.6em，約 16px．1 つだけの callout と同じ) を残すようにした．
  サブタイトルの下，デモの頁，`{.v-top}`，callout 1 つ・定理・箇条書き・文・表で始まる頁の位置は変わらない (箇条書きは文字の上に行の余白があるので足していない)．
  組み上がった 8 つの講演の該当する 17 頁では，中身が 6〜9px 下がるだけで，はみ出す頁は無かった (Chromium．Mac の Safari では見ていない)．
  ついでに，「本編へ戻る」のある頁で中身が columns で始まるとき，位置が 11〜22px ずれていたのも直した．
