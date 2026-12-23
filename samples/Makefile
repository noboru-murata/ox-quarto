# samples/Makefile — org → qmd (ox-quarto) → revealjs / html / pdf (quarto)
#
# 使い方は `make help`．作業は org/ の中で行い，できたものを次に置く．
#   quarto/  書き出した qmd の写し
#   html/    revealjs (と講義の html 版)．iframe-sample が取り込む html は html/iframe/ に写す
#   pdf/     講義と解説文の PDF
# qmd は org を，html / pdf は qmd・テーマ (_quarto)・R・図・文献を更新したときだけ作り直す．
# macOS 同梱の make (3.81) で動くように書いている．

EMACS  ?= emacs
QUARTO ?= quarto
PYTHON ?= python3
OPEN   ?= open

ORG      := org
QMD_DIR  := quarto
HTML_DIR := html
PDF_DIR  := pdf
EXPORT   := ../_quarto/bin/export-batch.el

TALK     := talk-sample
SLIDE    := slide-sample
IFRAME   := iframe-sample
DECKS    := $(TALK) $(SLIDE) $(IFRAME)
REPORT   := report-sample
HANDOUT  := handout-sample
DOCS     := $(REPORT) $(HANDOUT)
PALETTES := jade indigo lavender mint amethyst garnet dracula logo
LECTURE_PALETTES := indigo jade lavender mint amethyst garnet dracula

# 作り直しの判断に使うファイル
ELISP  := $(EXPORT) $(wildcard ../lisp/ox-quarto/*.el ../lisp/ox-quarto-ext/*.el ../_quarto/org/*.org ../_quarto/yaml/*.yaml)
# _quarto/mk と _quarto/bin (道具) は見た目に関わらないので外す
THEME  := $(filter-out ../_quarto/mk/% ../_quarto/bin/% ../_quarto/demo/%,$(wildcard ../_quarto/*/* ../_extensions/*/*/*))
ASSETS := $(wildcard $(ORG)/*.R $(ORG)/*.bib $(ORG)/data/* $(ORG)/figs/*)

EXPORT_CMD = $(EMACS) --batch -Q -l $(CURDIR)/$(EXPORT)

QMD          := $(DECKS:%=$(QMD_DIR)/%.qmd) $(DOCS:%=$(QMD_DIR)/%.qmd)
DOC_PDF      := $(DOCS:%=$(PDF_DIR)/%.pdf)
DOC_HTML     := $(DOCS:%=$(HTML_DIR)/%.html)
REVEAL       := $(DECKS:%=$(HTML_DIR)/%.html)
PALETTE_HTML := $(PALETTES:%=$(HTML_DIR)/$(TALK)-%.html)
SLIDE_PALETTE_HTML := $(LECTURE_PALETTES:%=$(HTML_DIR)/$(SLIDE)-%.html)
# iframe-sample が相対パスで読む html (org/iframe/ → html/iframe/)
IFRAME_PAGES := $(patsubst $(ORG)/%,$(HTML_DIR)/%,$(wildcard $(ORG)/iframe/*.html $(ORG)/iframe/*.js))

.PHONY: all help qmd talk talk-notes slide iframe slide-doc slide-pdf slide-all palettes slide-palettes full \
        slide-live report report-typst handout handout-typst docs \
        open-talk open-slide open-iframe clean distclean
.DELETE_ON_ERROR:

## 主なターゲット ----------------------------------------------------------

all: qmd talk slide iframe            ## qmd と revealjs をすべて (既定)

help:                                 ## この一覧
	@echo "make            qmd と revealjs をすべて (= make all)"
	@echo "make qmd        org → qmd だけ (quarto/ に写す)"
	@echo "make talk       講演 $(TALK) の revealjs  → $(HTML_DIR)/$(TALK).html"
	@echo "make talk-notes 講演の配布用 PDF (oxq-pdf．既定はスライドとノートを並べる) → $(PDF_DIR)/$(TALK)-notes.pdf"
	@echo "make slide      講義 $(SLIDE) の revealjs → $(HTML_DIR)/$(SLIDE).html"
	@echo "make iframe     iframe の例 $(IFRAME)    → $(HTML_DIR)/$(IFRAME).html (と $(HTML_DIR)/iframe/)"
	@echo "make slide-doc  講義の html 版           → $(HTML_DIR)/$(SLIDE)-doc.html"
	@echo "make slide-pdf  講義の PDF (oxq-pdf．既定は lualatex の文書でノートは枠) → $(PDF_DIR)/$(SLIDE).pdf"
	@echo "make slide-all  講義を revealjs・html・pdf のすべて"
	@echo "make slide-live  講義の教室版 (chalkboard とペン，解答あり．_quarto/yaml/live.yaml) → $(HTML_DIR)/live/$(SLIDE).html と $(SLIDE)_files/"
	@echo "make palettes   講演を全 palette で      → $(HTML_DIR)/$(TALK)-<palette>.html"
	@echo "make palette-P  講演を palette P で (P: $(PALETTES))"
	@echo "make slide-palettes  講義を全 palette で (revealjs) → $(HTML_DIR)/$(SLIDE)-<palette>.html"
	@echo "make slide-palette-P 講義を palette P で (P: $(LECTURE_PALETTES))"
	@echo "make report     解説文 $(REPORT) を LaTeX の PDF と html で → $(PDF_DIR)/$(REPORT).pdf，$(HTML_DIR)/$(REPORT).html"
	@echo "make report-typst   同じ解説文を typst の PDF で → $(PDF_DIR)/$(REPORT)-typst.pdf"
	@echo "make handout    Tufte 形式 $(HANDOUT) を LaTeX の PDF と html で → $(PDF_DIR)/$(HANDOUT).pdf，$(HTML_DIR)/$(HANDOUT).html"
	@echo "make handout-typst  同じものを typst の PDF で → $(PDF_DIR)/$(HANDOUT)-typst.pdf"
	@echo "make docs       report・report-typst・handout・handout-typst のすべて"
	@echo "make full       上のすべて"
	@echo "make open-talk / open-slide / open-iframe   できた revealjs をブラウザで開く"
	@echo "make clean      org/ の中の生成物を消す   make distclean  quarto/ html/ pdf/ も消す"
	@echo "変数: EMACS=$(EMACS) QUARTO=$(QUARTO)  (例: make talk QUARTO=/path/to/quarto)"

qmd: $(QMD)
talk: $(HTML_DIR)/$(TALK).html
talk-notes: $(PDF_DIR)/$(TALK)-notes.pdf
slide: $(HTML_DIR)/$(SLIDE).html
iframe: $(HTML_DIR)/$(IFRAME).html $(IFRAME_PAGES)
slide-doc: $(HTML_DIR)/$(SLIDE)-doc.html
slide-pdf: $(PDF_DIR)/$(SLIDE).pdf
slide-all: slide slide-doc slide-pdf
slide-live: $(HTML_DIR)/live/$(SLIDE).html
palettes: $(PALETTE_HTML)
palette-%: $(HTML_DIR)/$(TALK)-%.html ;
slide-palettes: $(SLIDE_PALETTE_HTML)
slide-palette-%: $(HTML_DIR)/$(SLIDE)-%.html ;
report: $(PDF_DIR)/$(REPORT).pdf $(HTML_DIR)/$(REPORT).html
report-typst: $(PDF_DIR)/$(REPORT)-typst.pdf
handout: $(PDF_DIR)/$(HANDOUT).pdf $(HTML_DIR)/$(HANDOUT).html
handout-typst: $(PDF_DIR)/$(HANDOUT)-typst.pdf
docs: report report-typst handout handout-typst
full: all slide-doc slide-pdf palettes slide-palettes docs

open-talk: $(HTML_DIR)/$(TALK).html
	$(OPEN) $<
open-slide: $(HTML_DIR)/$(SLIDE).html
	$(OPEN) $<
open-iframe: iframe
	$(OPEN) $(HTML_DIR)/$(IFRAME).html

## 規則 --------------------------------------------------------------------

$(QMD_DIR) $(HTML_DIR) $(PDF_DIR):
	mkdir -p $@

# org → qmd (org/ の中に作る．render はそこで行う)
# talk-sample.org は謝辞の頁を #+INCLUDE で読み込む
$(ORG)/$(TALK).qmd: $(ORG)/acknowledgements.org

$(ORG)/%.qmd: $(ORG)/%.org $(ELISP)
	cd $(ORG) && $(EXPORT_CMD) $*.org

$(QMD): $(QMD_DIR)/%.qmd: $(ORG)/%.qmd | $(QMD_DIR)
	cp $< $@

# revealjs
$(REVEAL): $(HTML_DIR)/%.html: $(ORG)/%.qmd $(THEME) $(ASSETS) | $(HTML_DIR)
	cd $(ORG) && $(QUARTO) render $*.qmd --to revealjs
	mv -f $(ORG)/$*.html $@

# 配布用の PDF は _quarto/bin/oxq-pdf.py が front matter の notes-pdf で方式を選んで作る:
#   slides   (talk の既定) スライドの画像と発表者ノートを並べる (_quarto/bin/notes-handout.py．書き出し済みの revealjs を使う)
#   document (lecture の既定) Quarto の pdf 形式．ノートは slide-notes (lecture は枠で囲む)
# slides の前提: uv (brew install uv．oxq-pdf.py は uv があれば notes-handout.py を uv run で動かし，playwright は uv が用意する)
#   と Chromium (一度だけ: uv run --with playwright playwright install chromium)
OXQ_PDF = cd $(ORG) && $(PYTHON) ../../_quarto/bin/oxq-pdf.py
PDF_TOOLS := ../_quarto/bin/oxq-pdf.py ../_quarto/bin/notes-handout.py ../_quarto/lib/slide-notes.lua
$(PDF_DIR)/$(TALK)-notes.pdf: $(ORG)/$(TALK).qmd $(HTML_DIR)/$(TALK).html $(PDF_TOOLS) | $(PDF_DIR)
	$(OXQ_PDF) $(TALK).qmd --html ../$(HTML_DIR)/$(TALK).html -o ../$@

# iframe-sample が取り込む html を写す (書き出した html から相対パスで読むため)
$(IFRAME_PAGES): $(HTML_DIR)/iframe/%: $(ORG)/iframe/%
	@mkdir -p $(@D)
	cp -L $< $@

# 解説文 (report-sample) と Tufte 形式 (handout-sample) の PDF (LaTeX) と html
$(DOC_PDF): $(PDF_DIR)/%.pdf: $(ORG)/%.qmd $(THEME) $(ASSETS) | $(PDF_DIR)
	cd $(ORG) && $(QUARTO) render $*.qmd --to pdf
	mv -f $(ORG)/$*.pdf $@

$(DOC_HTML): $(HTML_DIR)/%.html: $(ORG)/%.qmd $(THEME) $(ASSETS) | $(HTML_DIR)
	cd $(ORG) && $(QUARTO) render $*.qmd --to html
	mv -f $(ORG)/$*.html $@

# typst の PDF: SETUPFILE の <kind>(-latex).org を <kind>-typst.org に入れ替えた一時的な org で書き出す
# (report-sample は report，handout-sample は handout)
TYPST_PDF := $(PDF_DIR)/$(REPORT)-typst.pdf $(PDF_DIR)/$(HANDOUT)-typst.pdf
$(TYPST_PDF): $(PDF_DIR)/%-sample-typst.pdf: $(ORG)/%-sample.org $(ELISP) $(THEME) $(ASSETS) | $(PDF_DIR)
	sed -E 's|^#\+SETUPFILE: _quarto/org/$*(-[a-z]+)?\.org|#+SETUPFILE: _quarto/org/$*-typst.org|' $< > $(ORG)/$*-sample-typst.org
	@grep -q '^#+SETUPFILE: _quarto/org/$*-typst\.org' $(ORG)/$*-sample-typst.org || \
	  { echo "$< に $* の SETUPFILE の行がない"; rm -f $(ORG)/$*-sample-typst.org; exit 1; }
	cd $(ORG) && $(EXPORT_CMD) $*-sample-typst.org && $(QUARTO) render $*-sample-typst.qmd --to typst
	mv -f $(ORG)/$*-sample-typst.pdf $@
	rm -rf $(ORG)/$*-sample-typst.org $(ORG)/$*-sample-typst.qmd $(ORG)/$*-sample-typst_files

# 講義の教室版 (chalkboard とペン，解答あり．_quarto/mk/live.mk と同じ指定)．1 本の html にならないので，_files/ も html/live/ へ移す
# (ほかの html/ のものは配付版と同じ 1 本の html．講演・講義のフォルダでは教室版が slide.html，配付版が _dist/slide.html)
$(HTML_DIR)/live/$(SLIDE).html: $(ORG)/$(SLIDE).qmd $(THEME) $(ASSETS)
	@mkdir -p $(HTML_DIR)/live
	cd $(ORG) && $(QUARTO) render $(SLIDE).qmd --to revealjs --metadata-file ../../_quarto/yaml/live.yaml
	rm -rf $(HTML_DIR)/live/$(SLIDE)_files
	mv -f $(ORG)/$(SLIDE)_files $(HTML_DIR)/live/
	mv -f $(ORG)/$(SLIDE).html $@

# 講義の html 版と PDF (lecture.yaml が持つ形式)
$(HTML_DIR)/$(SLIDE)-doc.html: $(ORG)/$(SLIDE).qmd $(THEME) $(ASSETS) | $(HTML_DIR)
	cd $(ORG) && $(QUARTO) render $(SLIDE).qmd --to html --output $(SLIDE)-doc.html
	mv -f $(ORG)/$(SLIDE)-doc.html $@

$(PDF_DIR)/$(SLIDE).pdf: $(ORG)/$(SLIDE).qmd $(HTML_DIR)/$(SLIDE).html $(THEME) $(ASSETS) $(PDF_TOOLS) | $(PDF_DIR)
	$(OXQ_PDF) $(SLIDE).qmd --html ../$(HTML_DIR)/$(SLIDE).html -o ../$@

# 講演を palette ごとに: talk.org の SETUPFILE の下に #+QUARTO_PALETTE: <palette> を置いた一時的な org を作って書き出す
# (元の #+QUARTO_PALETTE / #+QUARTO_DECK の行は外す)．logo は garnet に #+QUARTO_DECK: logo (ロゴの deck の見本)．
# 2026-11-18 までは _quarto/org/talk-<palette>.org (talk.org＋#+QUARTO_PALETTE) を SETUPFILE にしていた．
palette_of = $(if $(filter logo,$(1)),garnet,$(1))
$(PALETTE_HTML): $(HTML_DIR)/$(TALK)-%.html: $(ORG)/$(TALK).org $(ELISP) $(THEME) $(ASSETS) | $(HTML_DIR)
	@test -f ../_quarto/scss/$(call palette_of,$*)-palette.scss || { echo "palette '$*' の _quarto/scss/$(call palette_of,$*)-palette.scss がない"; exit 1; }
	awk '/^#[+]QUARTO_(PALETTE|DECK):/ { next } \
	     /^#[+]SETUPFILE: _quarto\/org\/talk(-[a-z]+)?\.org/ { print "#+SETUPFILE: _quarto/org/talk.org"; \
	       print "#+QUARTO_PALETTE: $(call palette_of,$*)"; $(if $(filter logo,$*),print "#+QUARTO_DECK: logo";) found = 1; next } \
	     { print } END { if (!found) exit 1 }' $< > $(ORG)/$(TALK)-$*.org || \
	  { echo "$< に talk の SETUPFILE の行がない"; rm -f $(ORG)/$(TALK)-$*.org; exit 1; }
	cd $(ORG) && $(EXPORT_CMD) $(TALK)-$*.org && $(QUARTO) render $(TALK)-$*.qmd --to revealjs
	mv -f $(ORG)/$(TALK)-$*.html $@
	rm -rf $(ORG)/$(TALK)-$*.org $(ORG)/$(TALK)-$*.qmd $(ORG)/$(TALK)-$*_files

# 講義を palette ごとに (revealjs だけ．pdf と html は配色によらない):
# lecture.org の SETUPFILE の下に #+QUARTO_PALETTE: <palette> を置いた一時的な org で書き出す
$(SLIDE_PALETTE_HTML): $(HTML_DIR)/$(SLIDE)-%.html: $(ORG)/$(SLIDE).org $(ELISP) $(THEME) $(ASSETS) | $(HTML_DIR)
	@test -f ../_quarto/scss/palette-$*.scss || { echo "palette '$*' の _quarto/scss/palette-$*.scss がない"; exit 1; }
	awk '/^#[+]QUARTO_PALETTE:/ { next } \
	     /^#[+]SETUPFILE: _quarto\/org\/lecture(-[a-z]+)?\.org/ { print "#+SETUPFILE: _quarto/org/lecture.org"; \
	       print "#+QUARTO_PALETTE: $*"; found = 1; next } \
	     { print } END { if (!found) exit 1 }' $< > $(ORG)/$(SLIDE)-$*.org || \
	  { echo "$< に lecture の SETUPFILE の行がない"; rm -f $(ORG)/$(SLIDE)-$*.org; exit 1; }
	cd $(ORG) && $(EXPORT_CMD) $(SLIDE)-$*.org && $(QUARTO) render $(SLIDE)-$*.qmd --to revealjs
	mv -f $(ORG)/$(SLIDE)-$*.html $@
	rm -rf $(ORG)/$(SLIDE)-$*.org $(ORG)/$(SLIDE)-$*.qmd $(ORG)/$(SLIDE)-$*_files

## 後始末 ------------------------------------------------------------------

clean:
	rm -f  $(ORG)/*.qmd $(ORG)/*.html $(ORG)/*.tex $(ORG)/*.typ $(ORG)/*.pdf $(ORG)/*.log
	rm -f  $(PALETTES:%=$(ORG)/$(TALK)-%.org) $(LECTURE_PALETTES:%=$(ORG)/$(SLIDE)-%.org) $(ORG)/$(REPORT)-typst.org $(ORG)/$(HANDOUT)-typst.org
	rm -rf $(ORG)/*_files $(ORG)/.quarto

distclean: clean
	rm -rf $(QMD_DIR) $(HTML_DIR) $(PDF_DIR)
