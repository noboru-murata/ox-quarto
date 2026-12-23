# talk.mk — 講演の talk/Makefile の共通の部品 (org → qmd → revealjs / PDF，解説文，文献，議論用のスナップショット)
#
# 講演の型 (_meta/handoff-talks.md) の名前: slide.org → slide.html，companion.org → companion.html / .pdf．
# 講演の talk/Makefile は変数を数行書いて include するだけにする (雛形は samples/talk/Makefile)．
# talk.mk は最後に publish.mk も読む (公開と議論用の写しの drafts)．
#
# スライドは 2 つ (2026-12-06．live.mk):
#   教室版  slide.html と slide_files/   talk/ に置いたまま講演で使う．chalkboard とペン (C / B)，解答あり
#   配付版  _dist/slide.html            1 本の html．make publish / publish-edition，配布用 PDF，スナップショットはこちらを使う
#
#   PUB_ID := my-topic
#   include _quarto/mk/talk.mk        (_quarto は ox-quarto/_quarto へのリンク．OXQ は書かなくてよい)
#
# ターゲット (make help でも出る):
#   make                  slide と companion (TALK_ALL で変えられる)
#   make slide            スライド (revealjs．教室版)              → slide.html と slide_files/
#   make dist             配付版 (1 本の html)                     → _dist/slide.html (別案も)
#   make slide-notes      スライドとノートを並べた PDF (手元用)      → slide-notes.pdf
#   make slide-handout    配布用 PDF (ノートなし．配付版から．publish.mk の規則)  → slide-handout.pdf
#   make companion        解説文を LaTeX の PDF と html で            → companion.pdf，companion.html
#   make alts             比較用の別案のスライド (ALTS)．別案のノート付きは make <名前>-notes.pdf
#   make qmd / bib        org → qmd だけ / refs.bib を LIBRARY から作り直す (oxq-bib.py)
#   make snapshot         議論用のスナップショット (軽い版: SNAP_LIGHT) を ../snapshots/<SNAP>/ に (oxq-snapshot.sh)
#   make snapshot-full    同じく重い版 (SNAP_FULL: PDF も)
#   make open-slide / open-notes / open-handout / open-companion   できたものを開く
#   make serve            講演のフォルダ (talk/ の 1 つ上) で小さなサーバを立て，教室版を http://localhost で開く (止めるのは Ctrl-C)
#   make clean            生成物を消す
#   make ext-init         拡張版 (研究紹介) の作業場 ../ext/ を作る (Makefile・リンク・../publish/meta-ext.yml の雛形．talks/PUBLISHING.md の 11)．
#                         主題の id は EXT_ID (既定 $(PUB_ID)-ext)．ext/ では slide.org・companion.org を講演と同じ名前で書き，make / make publish
#   (公開は publish.mk: make publish / publish-edition / publish-all / publish-qr / publish-draft …)
#   (前からの名前 talk / talk-notes / talk-handout も同じものを作る)
#
# 変えられる変数 (既定):
#   TALK     slide           スライドの org の名前
#   REPORT   companion       解説文の org の名前 (空にすると解説文を扱わない．companion.org がまだ無いときなど)
#   TALK_ALL slide companion make だけで作るもの (REPORT が空なら slide)
#   ALTS     (空)            比較用の別案のスライドの名前 (例 slide-space slide-history)
#   TALK_DEPS ../demo/*.html スライドが読むもの (iframe のデモなど)．変わると slide.html を作り直す
#   ASSETS   *.R refs.bib figs/* ../data/*   スライドと解説文の両方が使うもの
#   BIB_ORGS (TALK と REPORT と ALTS の org)  引用を拾う org (長い版の解説文などを足す)
#   LIBRARY  $(OXQ)/../biblio/bib/library.bib   文献の正本 (読むだけ．無ければ refs.bib はそのまま使う)
#   PENDING  ../research/pending.bib  登録待ちの文献 (あれば oxq-bib.py --extra で読む)
#   SNAP     (今日)          スナップショットの名前 YYYY-MM-DD[-b]
#   SNAP_LIGHT / SNAP_FULL   スナップショットに入れるもの
#   EMACS emacs / QUARTO quarto / PYTHON python3 / OPEN open
#
# 講演に固有の規則 (文献ガイドなど) は include の後に書けばよい (既定のターゲットは all のまま)．
# org → qmd の規則と OXQ / OXQ_BIN / EMACS / QUARTO / PYTHON / LIBRARY は export.mk (notes.mk と共通．2026-11-18)．
# 置き場所は ox-quarto/_quarto/mk/ (2026-12-05 に tools/ から移した．tools/talk.mk はリンクで残る)．
# macOS 同梱の make (3.81) で動くように書いている．並列 (-j) では動かさない．

TALK_MK := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
PENDING ?= ../research/pending.bib

# OXQ OXQ_BIN EMACS QUARTO PYTHON LIBRARY EXPORT_CMD ELISP OXQ_BIB_* と規則 %.qmd (notes.mk と共通)
include $(TALK_MK)export.mk
# DIST_DIR OXQ_LIVE OXQ_LIVE_YAML と規則 $(DIST_DIR)/%.html (教室版と配付版．講義と共通)
include $(TALK_MK)live.mk

OPEN   ?= open
# make serve: file:// で開くと Safari などは ../demo/ の iframe を読まないことがあるので，http で開く (2026-12-22)
SERVE_PORT ?= 8000
SERVE_ROOT ?= ..
SERVE_FILE ?= $(TALK).html
SERVE_URL   = http://localhost:$(SERVE_PORT)/$(notdir $(CURDIR))/$(SERVE_FILE)

TALK      ?= slide
REPORT    ?= companion
ALTS      ?=
TALK_ALL  ?= slide $(if $(REPORT),companion)
TALK_DEPS ?= $(wildcard ../demo/*.html)
ASSETS    ?= $(wildcard *.R refs.bib figs/* ../data/*)
BIB_ORGS  ?= $(TALK).org $(if $(REPORT),$(REPORT).org) $(addsuffix .org,$(ALTS))
# _quarto/mk と _quarto/bin (道具．__pycache__ など)，_quarto/demo (デモの部品) はスライドの見た目に関わらないので外す
THEME     := $(filter-out $(OXQ)/_quarto/mk/% $(OXQ)/_quarto/bin/% $(OXQ)/_quarto/demo/%,$(wildcard $(OXQ)/_quarto/*/* $(OXQ)/_extensions/*/*/*))
PDF_TOOLS := $(OXQ_BIN)/oxq-pdf.py $(OXQ_BIN)/notes-handout.py $(wildcard $(OXQ)/_quarto/lib/slide-notes.lua)
DECKS     := $(TALK) $(ALTS)
DIST_HTML := $(addprefix $(DIST_DIR)/,$(addsuffix .html,$(DECKS)))
# publish.mk: *_FILES の左側のこれらの html は $(PUB_DIST_DIR)/ の配付版から取る．配布用 PDF も配付版から
PUB_DIST     := $(addsuffix .html,$(DECKS))
PUB_DIST_DIR := $(DIST_DIR)

.PHONY: ext-init
.PHONY: all help qmd slide slide-notes companion alts bib talk talk-notes \
        open-slide open-notes open-handout open-companion snapshot snapshot-full clean dist serve
.DELETE_ON_ERROR:
.DEFAULT_GOAL := all

## 主なターゲット ----------------------------------------------------------

all: $(TALK_ALL)

help:
	@echo "make                $(TALK_ALL)"
	@echo "make slide          スライド (教室版．chalkboard・解答あり)  → $(TALK).html と $(TALK)_files/"
	@echo "make dist           配付版 (1 本の html．公開・配布用)      → $(DIST_DIR)/$(TALK).html"
	@echo "make slide-notes    スライドとノートを並べた PDF (手元用)    → $(TALK)-notes.pdf"
	@echo "make slide-handout  配布用 PDF (ノートなし)                 → $(TALK)-handout.pdf"
	@$(if $(REPORT),echo "make companion      解説文を LaTeX の PDF と html で       → $(REPORT).pdf，$(REPORT).html")
	@$(if $(ALTS),echo "make alts           比較用の別案 ($(ALTS))．ノート付きは make <名前>-notes.pdf")
	@echo "make qmd            org → qmd だけ"
	@echo "make bib            refs.bib を作り直す (引用している文献だけ．$(LIBRARY))"
	@echo "make snapshot       議論用のスナップショット (軽い版) → ../snapshots/$(SNAP)/  (重い版は snapshot-full．名前は SNAP=…)"
	@echo "make open-slide / open-notes / open-handout / open-companion   できたものを開く"
	@echo "make serve          教室版を http://localhost:$(SERVE_PORT)/ で開く (デモの iframe も読める．Ctrl-C で止める．SERVE_FILE=… で別のファイル)"
	@echo "make clean          生成物を消す"
	@echo "make publish-qr     版の頁の QR コード ($(PUB_QR))"
	@echo "make publish / publish-edition / publish-all   talks への公開 (主題 $(PUB_ID)．版 $(PUB_EDITION))．talks の commit / push は手で"
	@echo "make publish-draft DRAFT=<名前>   議論用の写しを暗号化して drafts に (合言葉は make draft-pass)"
	@echo "make ext-init       拡張版 (研究紹介 $(EXT_ID)) の作業場 $(EXT_DIR)/ を作る (talks/PUBLISHING.md の 11)"
	@echo "変数: EMACS=$(EMACS) QUARTO=$(QUARTO) OXQ=$(OXQ)"

qmd: $(addsuffix .qmd,$(DECKS)) $(if $(REPORT),$(REPORT).qmd)
slide talk: $(TALK).html
dist: $(DIST_HTML)
slide-notes talk-notes: $(TALK)-notes.pdf
# slide-handout (と talk-handout) は publish.mk が配布用 PDF の名前から作る (規則 %-handout.pdf も publish.mk)
alts: $(addsuffix .html,$(ALTS))
ifneq ($(strip $(REPORT)),)
companion: $(REPORT).pdf $(REPORT).html
else
companion:
	@echo "talk.mk: REPORT が空なので解説文は作らない" >&2; exit 1
endif

# 講演のフォルダ (SERVE_ROOT．talk/ と demo/ が並ぶ所) を python の http.server で出し，ブラウザで開く．
# 自分の機械からだけ (127.0.0.1)．ポートが使われていれば SERVE_PORT=8001 などで．
serve: $(SERVE_FILE)
	@echo "== $(SERVE_URL) を開く (サーバは $(abspath $(SERVE_ROOT))．止めるには Ctrl-C)"
	@( sleep 1; $(OPEN) "$(SERVE_URL)" ) &
	cd $(SERVE_ROOT) && $(PYTHON) -m http.server $(SERVE_PORT) --bind 127.0.0.1

open-slide: $(TALK).html
	$(OPEN) $<
open-notes: $(TALK)-notes.pdf
	$(OPEN) $<
open-handout: $(TALK)-handout.pdf
	$(OPEN) $<
open-companion: $(REPORT).pdf
	$(OPEN) $<

## 規則 --------------------------------------------------------------------

# 文献: org で引いている文献だけを LIBRARY から抜き出す (中身が同じなら書かない)．
# LIBRARY が無い所 (biblio を置いていない Mac など) では，git に入れた refs.bib をそのまま使う
ifneq ($(wildcard $(LIBRARY)),)
bib: refs.bib
refs.bib: $(BIB_ORGS) $(wildcard $(PENDING)) $(LIBRARY) $(OXQ_BIN)/oxq-bib.py
	$(OXQ_BIB_CMD) $(BIB_ORGS) $(OXQ_BIB_OPTS) -o $@
else
bib:
	@echo "talk.mk: $(LIBRARY) が無いので refs.bib は作り直さない (LIBRARY=… で指す)" >&2; exit 1
endif

# org → qmd は export.mk の規則

# スライド (revealjs) と別案: 教室版 (live.yaml で chalkboard と解答) と配付版 ($(DIST_DIR)/．規則は live.mk)
$(addsuffix .html,$(DECKS)): %.html: %.qmd $(THEME) $(ASSETS) $(TALK_DEPS)
	$(QUARTO) render $< --to revealjs $(OXQ_LIVE)
$(DIST_HTML): $(THEME) $(ASSETS) $(TALK_DEPS)

# スライドとノートを並べた PDF (ox-quarto の _quarto/bin/oxq-pdf.py．並べ方は org の #+QUARTO_OPTIONS: notes-pdf-*)
# 前提: uv と Chromium (一度だけ: uv run --with playwright playwright install chromium)
$(addsuffix -notes.pdf,$(DECKS)): %-notes.pdf: %.qmd %.html $(PDF_TOOLS)
	$(PYTHON) $(OXQ_BIN)/oxq-pdf.py $*.qmd --html $*.html -o $@

# 解説文 (LaTeX の PDF と html)
ifneq ($(strip $(REPORT)),)
$(REPORT).pdf: $(REPORT).qmd $(THEME) $(ASSETS)
	$(QUARTO) render $< --to pdf
$(REPORT).html: $(REPORT).qmd $(THEME) $(ASSETS)
	$(QUARTO) render $< --to html
endif

## 議論用のスナップショット (talks には出さない．_meta/handoff-talks.md) -------
# 足りないものは make が作る．Web で見せるときは続けて make publish-draft DRAFT=<名前> (publish.mk)
SNAP       ?= $(shell date +%Y-%m-%d)
# スライドは配付版 (1 本の html．解答なし) を写す (写しの中では talk/slide.html)
SNAP_LIGHT ?= $(DIST_DIR)/$(TALK).html $(if $(REPORT),$(REPORT).html)
SNAP_FULL  ?= $(DIST_DIR)/$(TALK).html $(TALK)-notes.pdf $(TALK)-handout.pdf $(if $(REPORT),$(REPORT).html $(REPORT).pdf)
snapshot: $(SNAP_LIGHT)
	OXQ=$(OXQ) SNAP_KIND=light sh $(OXQ_BIN)/oxq-snapshot.sh $(SNAP) $(SNAP_LIGHT)
snapshot-full: $(SNAP_FULL)
	OXQ=$(OXQ) SNAP_KIND=full sh $(OXQ_BIN)/oxq-snapshot.sh $(SNAP) $(SNAP_FULL)

## 後始末 ------------------------------------------------------------------

TALK_CLEAN = $(foreach d,$(DECKS),$(d).qmd $(d).html $(d)-notes.pdf $(d)-handout.pdf) \
             $(if $(REPORT),$(REPORT).qmd $(REPORT).html $(REPORT).pdf $(REPORT).tex)
clean:
	rm -f  $(TALK_CLEAN) Rplots.pdf
	rm -rf $(foreach d,$(DECKS) $(REPORT),$(d)_files) .quarto _publish $(DIST_DIR)

## 公開 (talks / drafts) ----------------------------------------------------
include $(TALK_MK)publish.mk

## 拡張版 (研究紹介) の作業場 (2026-12-08．talks/PUBLISHING.md の 11) -----------
# 講演のフォルダの talk/ と並べて ext/ を作る．ext/ では講演と同じ名前 (slide.org，companion.org) で書き，
# PUB_ID が EXT_ID，公開の情報が ../publish/meta-ext.yml の別の主題 (kind: intro，related: 講演の PUB_ID)．版は無い．
# talk/ と同じ深さなので ../demo/ などの参照はそのまま使える．figs は talk/figs を共有 (リンク)．
EXT_DIR ?= ../ext
EXT_ID  ?= $(PUB_ID)-ext
ext-init:
	@test -n "$(PUB_ID)" || { echo "talk.mk: PUB_ID が空 (講演の talk/ で実行する)" >&2; exit 1; }
	@echo "$(EXT_ID)" | grep -Eq '^[a-z0-9][a-z0-9-]*$$' || { echo "talk.mk: EXT_ID ('$(EXT_ID)') は英小文字・数字・ハイフン" >&2; exit 1; }
	@test ! -e "$(EXT_DIR)/Makefile" || { echo "talk.mk: $(EXT_DIR)/Makefile が既にある (作り直さない)" >&2; exit 1; }
	@test "$(notdir $(CURDIR))" != "$(notdir $(EXT_DIR))" || { echo "talk.mk: ext/ の中では使わない (講演の talk/ で実行する)" >&2; exit 1; }
	mkdir -p $(EXT_DIR)
	@for l in _quarto _extensions; do \
	  if [ -L "$$l" ] && [ ! -e "$(EXT_DIR)/$$l" ]; then ln -s "$$(readlink $$l)" "$(EXT_DIR)/$$l"; echo "  $(EXT_DIR)/$$l -> $$(readlink $$l)"; fi; done
	@if [ -d figs ] && [ ! -e "$(EXT_DIR)/figs" ]; then ln -s ../$(notdir $(CURDIR))/figs "$(EXT_DIR)/figs"; echo "  $(EXT_DIR)/figs -> ../$(notdir $(CURDIR))/figs (講演と共有)"; fi
	@{ \
	  echo "# ext/Makefile — 拡張版 (研究紹介 $(EXT_ID)) の書き出しと公開 (talks/PUBLISHING.md の 11．talk.mk の make ext-init が作った)"; \
	  echo "#"; \
	  echo "# 講演 ($(PUB_ID)) の後の加筆はここ．../$(notdir $(CURDIR))/ は当日の版の原本なので触らない．"; \
	  echo "# 名前は講演と同じ: slide.org (スライド)，companion.org (解説．Tufte なら #+SETUPFILE: _quarto/org/handout-latex.org)．"; \
	  echo "#   make / make slide-handout / make companion / make bib / make snapshot   講演と同じ"; \
	  echo "#   make publish   talks の static/$(EXT_ID)/ に写す (版は無い．公開の情報は ../publish/meta-ext.yml)"; \
	  echo "TALK      := slide"; \
	  echo "REPORT    := \$$(if \$$(wildcard companion.org),companion,)"; \
	  echo "PUB_ID    := $(EXT_ID)"; \
	  echo "PUB_META  := ../publish/meta-ext.yml"; \
	  echo "# スライドの配付版・配布用 PDF・解説．デモを使うなら ../demo/x.html=demo/x.html を足す (講演と同じ並び)"; \
	  echo "PUB_FILES := \$$(TALK).html=talk/\$$(PUB_ID).html \\"; \
	  echo "             \$$(TALK)-handout.pdf=talk/\$$(PUB_ID)-handout.pdf \\"; \
	  echo "             \$$(if \$$(REPORT),\$$(REPORT).html=report/\$$(PUB_ID)-companion.html \$$(REPORT).pdf=report/\$$(PUB_ID)-companion.pdf)"; \
	  echo "include _quarto/mk/talk.mk"; \
	} > $(EXT_DIR)/Makefile
	@echo "  $(EXT_DIR)/Makefile"
	@if [ ! -e "$(dir $(PUB_META))meta-ext.yml" ]; then { \
	  echo "# 研究紹介 (拡張版) の公開の情報 (talks/PUBLISHING.md の 11)．ext/ の make publish が読む"; \
	  echo "title: (拡張版の題)"; \
	  echo "subtitle: (副題)"; \
	  echo "kind: intro"; \
	  echo "related: $(PUB_ID)"; \
	  echo "lang: ja"; \
	  echo "authors:"; \
	  echo "  - name: 村田 昇"; \
	  echo "abstract: >"; \
	  echo "  (一覧と頁に出す 2〜3 行の紹介)"; \
	  echo "license: CC-BY-NC-4.0"; \
	  echo "publish:"; \
	  echo "  notes: false"; \
	  echo "  figures_cleared: false   # 他人の図の引用を確かめてから true"; \
	  echo "items:"; \
	  echo "  - {kind: slides,     path: talk/$(EXT_ID).html,           label: スライド}"; \
	  echo "  - {kind: handout,    path: talk/$(EXT_ID)-handout.pdf,    label: 配布用 PDF}"; \
	  echo "  - {kind: report,     path: report/$(EXT_ID)-companion.html, label: 解説}"; \
	  echo "  - {kind: report-pdf, path: report/$(EXT_ID)-companion.pdf,  label: 解説 (PDF)}"; \
	} > "$(dir $(PUB_META))meta-ext.yml"; echo "  $(dir $(PUB_META))meta-ext.yml (雛形)"; fi
	@if [ -f ../.gitignore ] && ! grep -q '^ext/' ../.gitignore; then \
	  { echo "# 拡張版 (ext/．talk.mk の make ext-init が足した)"; grep '^$(notdir $(CURDIR))/' ../.gitignore | sed 's|^$(notdir $(CURDIR))/|ext/|'; } >> ../.gitignore; \
	  echo "  ../.gitignore に ext/ の生成物を足した"; fi
	@echo "== $(EXT_DIR)/ を作った．slide.org (と companion.org) を書き，make → make publish．talk/ の当日の原本は触らない"
