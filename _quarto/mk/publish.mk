# publish.mk — 講演の生成物を公開用リポジトリ (talks/) に写す共通の部品
#
# 公開側は「主題のフォルダの中に講演の版を並べる」形 (talks/PUBLISHING.md):
#   talks/<主題>/          主題の部分: 解説・デモなど加筆していくもの (常に最新)       ← make publish
#   talks/<主題>/<版>/     講演の版: その日のスライド・配布物 (翌日から固定)         ← make publish-edition
#
# 講演の Makefile (例 talk/Makefile) の最後で include する (ふつうは _quarto/mk/talk.mk が読む．雛形は samples/talk/Makefile):
#
#   PUB_ID            := my-topic                        # 主題 (英小文字・数字・ハイフン)
#   PUB_FILES         := review.html=report/my-topic-review.html \
#                        ../demo/demo.html=demo/demo.html
#   PUB_EDITION       := 2030-01-15                      # いま作っている版 (YYYY-MM-DD[-b])
#   PUB_EDITION_FILES := slide.html=talk/my-topic.html \
#                        slide-handout.pdf=talk/my-topic-handout.pdf \
#                        ../demo/demo.html=demo/demo.html
#   include _quarto/mk/publish.mk
#
#   *_FILES は「元のパス (この Makefile から)=公開側のパス (主題 / 版のフォルダから)」の並び．
#   スライドの html は配付版を写す (2026-12-06): 左側が PUB_DIST に並ぶ名前 (talk.mk では slide.html と別案) なら，
#   $(PUB_DIST_DIR)/ (既定 _dist/．live.mk の配付版) の同じ名前のものを使う．書き方は slide.html=… のまま．
#   talk/ の slide.html は教室版 (chalkboard と解答) なので公開しない．配布用 PDF (%-handout.pdf) も配付版から作る．
#
# 変えられる変数 (既定):
#   PUB_ROOT   $(OXQ)/../talks       公開用リポジトリ (PUBLISHING.md があること)．ox-quarto と talks が同じ階層なら
#              講演のフォルダの深さによらず決まる (2026-12-05 から OXQ からの相対．前は publish.mk の 2 段上)
#   PUB_META   ../publish/meta.yml   講演の原本の meta.yml (主題の情報と editions．talks/PUBLISHING.md)
#   PUB_FORBID _quarto/local         公開しない画像の置き場 (埋め込まれていないか照合する)
#   PUB_STAGE  _publish              仮置き場 (git の対象外にする)
#   PUB_DIST   (空．talk.mk では $(TALK).html と別案)   配付版から取る html の名前
#   PUB_DIST_DIR _dist               配付版の置き場所 (live.mk の DIST_DIR)
#   PUB_FIX    (空)                  固定された版を訂正するときの理由 (例 PUB_FIX="図 3 の出典を追記")
#   PUB_HANDOUT_OPTS (空)            ノートなしの配布用 PDF を作るときの oxq-pdf.py の追加の指定
#                                    (例 --grid 4x2 や --per-page 4．org の #+QUARTO_OPTIONS: handout-grid:4x2 より優先)
#   PUB_URL_BASE https://noboru-murata.github.io/talks   公開の URL の根 (talks/PUBLISHING.md の「URL の約束」)
#   PUB_QR     figs/qr-edition.svg  make publish-qr が書く版の頁の QR コード (.svg か .png)
#   PUB_HANDOUT (PUB_EDITION_FILES の左側の *-handout.pdf．無ければ $(TALK)-handout.pdf)  短い名前で作る配布用 PDF
#   DRAFT_ROOT $(OXQ)/../drafts        議論用の写しの置き場 (talks と別のリポジトリ．頁は公開されるので中身はすべて暗号化)
#   DRAFT_ID   (PUB_ID)              drafts の中の講演の名前 (URL に出る．題を明かしたくなければ別の名前に)
#   DRAFT_SRC  ../snapshots          写しの並ぶフォルダ (講演の make snapshot が作る <名前>/talk/, demo/ …)
#   DRAFT_PASS ~/.config/oxq/drafts/<DRAFT_ID>.pass   合言葉のファイル (リポジトリにも原本にも置かない)
#   UV uv / PYTHON python3
#
# ターゲット:
#   make publish               主題の部分を talks/<主題>/ に写す (版のフォルダには触れない)
#   make publish-edition       版を talks/<主題>/<版>/ に写す (講演の日まで上書きでき，翌日から固定)
#   make publish-all           上の 2 つを続けて (初めての公開と講演の当日に)
#   make publish-diff / publish-edition-diff   調べたうえで変わる所を表示するだけ
#   make publish-check / publish-edition-check 集めて調べるだけ
#   make <名前>-handout.pdf    ノートなしの配布用 PDF (oxq-pdf.py --no-notes)
#   make slide-handout         同じものを短い名前で．名前は PUB_HANDOUT の basename (slide-handout.pdf なら slide-handout)
#   make talk-handout          同じ (前からの名前．PUB_HANDOUT の名前によらない)
#   make publish-qr            版の頁の URL の QR コードを PUB_QR に作る (表紙の #+QUARTO_QR 用．公開の前に使える)
#   make publish-draft DRAFT=<名前>  議論用 (非公開) の写し DRAFT_SRC/<名前>/ を合言葉で暗号化して drafts/<DRAFT_ID>/<名前>/ に置く
#                              (oxq-draft.py．talks には触れない．drafts の commit と push は手で)
#   make draft-pass            講演の合言葉のファイル DRAFT_PASS を作って表示する (初めの一度．既にあれば表示だけ)
#   make publish-ext           同じ講演のフォルダから研究紹介 (拡張版．kind: intro) を別の主題 PUB_EXT_ID として出す (talks/PUBLISHING.md の 11)．
#                              PUB_EXT_META (既定 ../publish/meta-ext.yml) と PUB_EXT_FILES (PUB_FILES と同じ書き方)．版は無い．
#                              publish-ext-check / publish-ext-diff も．中身は make publish PUB_ID=$(PUB_EXT_ID) … と同じ
#   どれも最後に公開側の頁を作り直す (Hugo のサイトは hugo で docs/，旧形式は build-index.py)．talks の commit と push は手で．
#   並列 (-j) では動かさない．
#
# Hugo のサイト (2026-12-07): PUB_ROOT に hugo.toml があれば Hugo のサイトとして扱う (PUB_SITE=hugo．talks と lectures)．
#   主題 (講演・講義) と版を static/<PUB_ID>/ (と static/<PUB_ID>/<版>/) に写し，最後に hugo で docs/ を組む (build-index.py の代わり)．
#   講義 (lectures) は PUB_CONTENT (既定 ../publish/content) の記事 (md) も content/<PUB_ID>/ に写す．
#   hugo.toml に editions = false のサイト (lectures) には版は無い (make publish だけ)．検査は PUB_CHECK (公開側の tools/check.py，無ければ talks のもの) に公開側の check.yml を渡す．
#   PUB_FILES は meta.yml から作れる (講義の course/Makefile で．export.mk の後．oxq-lecture-files.py は PyYAML を使うので uv で動かす):
#     PUB_ID    := statistical-data-analysis1
#     PUB_ROOT  := $(OXQ)/../lectures
#     PUB_FILES := $(shell $(UV) run --quiet --script $(OXQ_BIN)/oxq-lecture-files.py ../publish/meta.yml --map slides=_dist --map pdfs=. --map code=.:../code --org .)
#     include _quarto/mk/publish.mk
#   HUGO hugo (Hugo の実行ファイル)．
# 元のファイル (*_FILES の左側) は，講演の Makefile の規則があればそれで作り直される．
# macOS 同梱の make (3.81) で動くように書いている．

# 置き場所は ox-quarto/_quarto/mk/ (2026-12-05 に tools/ から移した．tools/publish.mk はリンクで残る)．
# 自分の場所は realpath で (リンク越しに読まれても ox-quarto を指す)．OXQ / OXQ_BIN は export.mk を先に読んでいればそちら．
PUB_MK     := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
OXQ        ?= $(realpath $(PUB_MK)../..)
OXQ_BIN    ?= $(OXQ)/_quarto/bin
# python の道具の場所 (前からの名前．$(PUB_TOOLS)oxq-publish.py のように使う)
PUB_TOOLS  := $(OXQ_BIN)/
# ox-quarto と同じ階層の talks (講演のフォルダの深さによらない)
PUB_ROOT   ?= $(OXQ)/../talks
PUB_META   ?= ../publish/meta.yml
PUB_FORBID ?= _quarto/local
PUB_STAGE  ?= _publish
PUB_FIX    ?=
UV         ?= uv
PYTHON     ?= python3
PUB_HANDOUT_OPTS ?=
PUB_URL_BASE ?= https://noboru-murata.github.io/talks
PUB_QR     ?= figs/qr-edition.svg

PUB_RUN     = $(UV) run --quiet --script

PUB_T_DIR   = $(PUB_STAGE)/topic/$(PUB_ID)
PUB_T_NOTES = $(PUB_STAGE)/topic/$(PUB_ID).notes.txt
# 公開側の形: hugo.toml があれば Hugo のサイト (talks・lectures．static/<ID>/ に写して hugo で頁を組む)，無ければ旧形式 (build-index.py)．2026-12-07
PUB_SITE   ?= $(if $(wildcard $(PUB_ROOT)/hugo.toml),hugo,index)
PUB_SDIR    = $(PUB_ROOT)/$(if $(filter hugo,$(PUB_SITE)),static/)
PUB_T_DEST  = $(PUB_SDIR)$(PUB_ID)
# 版の無いサイト (lectures): hugo.toml の [params] に editions = false
PUB_NO_EDITIONS ?= $(if $(filter hugo,$(PUB_SITE)),$(shell grep -Eqs '^[[:space:]]*editions[[:space:]]*=[[:space:]]*false' $(PUB_ROOT)/hugo.toml && echo yes))
# 検査: 公開側の tools/check.py (無ければ talks のもの．lectures は今は talks の check.py を使う)．公開側に check.yml があれば --config で渡す
PUB_CHECK      ?= $(firstword $(wildcard $(PUB_ROOT)/tools/check.py) $(OXQ)/../talks/tools/check.py)
PUB_CHECK_OPTS ?= $(if $(wildcard $(PUB_ROOT)/check.yml),--config $(PUB_ROOT)/check.yml)
HUGO        ?= hugo
# Hugo のサイトへ写す講義ごとの記事 (ox-hugo の md)．あれば content/<ID>/ に写す
PUB_CONTENT ?= ../publish/content
PUB_INDEX   = $(if $(filter hugo,$(PUB_SITE)),cd $(PUB_ROOT) && $(HUGO) --quiet,$(PUB_RUN) $(PUB_ROOT)/tools/build-index.py $(PUB_ROOT))
# 左側が PUB_DIST の名前なら $(PUB_DIST_DIR)/ の配付版にする
PUB_DIST     ?=
PUB_DIST_DIR ?= _dist
pub_dist     = $(foreach p,$(1),$(if $(filter $(PUB_DIST),$(word 1,$(subst =, ,$(p)))),$(PUB_DIST_DIR)/$(p),$(p)))
PUB_T_PAIRS = $(call pub_dist,$(PUB_FILES))
PUB_E_PAIRS = $(call pub_dist,$(PUB_EDITION_FILES))
PUB_T_SRCS  = $(foreach p,$(PUB_T_PAIRS),$(word 1,$(subst =, ,$(p))))

PUB_E_DIR   = $(PUB_STAGE)/edition/$(PUB_ID)/$(PUB_EDITION)
PUB_E_NOTES = $(PUB_STAGE)/edition/$(PUB_ID)/$(PUB_EDITION).notes.txt
PUB_E_DEST  = $(PUB_SDIR)$(PUB_ID)/$(PUB_EDITION)
PUB_E_SRCS  = $(foreach p,$(PUB_E_PAIRS),$(word 1,$(subst =, ,$(p))))

# rsync: 主題の部分では版のフォルダと作られる頁を消さない．版では作られる頁だけを残す
PUB_RSYNC          = rsync -rlpt --checksum --delete --exclude=/index.html
PUB_RSYNC_KEEP_EDS = --exclude='/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*'

# ノートなしの配布用 PDF (公開用)．*_FILES に <名前>-handout.pdf=… と書けば，ここで作る
# (講演の Makefile に同じ名前の規則があればそちらが優先)．並べ方は PUB_HANDOUT_OPTS (例 --per-page 4)
# PUB_DIST があれば (talk.mk) 配付版の html から作る (教室版の解答を載せない)
PUB_HANDOUT_HTML = $(if $(strip $(PUB_DIST)),$(PUB_DIST_DIR)/)
# oxq-publish.py には配付版の置き場所を渡す (そこの html は 1 段上で組んだものなので，../demo/ などの参照は 1 段上から確かめる)
PUB_DIST_OPT = --dist-dir $(PUB_DIST_DIR)
%-handout.pdf: %.qmd $(PUB_HANDOUT_HTML)%.html $(PUB_TOOLS)oxq-pdf.py $(PUB_TOOLS)notes-handout.py
	$(PYTHON) $(PUB_TOOLS)oxq-pdf.py $*.qmd --html $(PUB_HANDOUT_HTML)$*.html --no-notes $(PUB_HANDOUT_OPTS) -o $@

# 短い名前: 版で公開する配布用 PDF を作る．対象は PUB_EDITION_FILES の左側の *-handout.pdf (無ければ PUB_HANDOUT=… で指定)．
# 名前はファイルの basename (slide-handout.pdf なら make slide-handout．講演の型の名前と同じ．2026-10-17) と，前からの talk-handout．
# (handout だけの名前は ox-quarto の samples で Tufte 形式の解説文の名前なので使わない)
# 講演の Makefile に同じ名前の規則があっても上書きしないよう，ここでは前提だけを並べる (処理は書かない)
# 版が未定 (PUB_EDITION_FILES が空) でも，講演の Makefile に TALK があれば $(TALK)-handout.pdf (2026-10-27)
PUB_HANDOUT ?= $(or $(filter %-handout.pdf,$(PUB_E_SRCS)),$(if $(TALK),$(TALK)-handout.pdf))
PUB_HANDOUT_NAMES = $(basename $(notdir $(PUB_HANDOUT)))
talk-handout: publish-handout-guard $(PUB_HANDOUT)
$(foreach h,$(PUB_HANDOUT),$(eval $(basename $(notdir $(h))): publish-handout-guard $(h)))
publish-handout-guard:
	@test -n "$(strip $(PUB_HANDOUT))" || { echo "publish.mk: 配布用 PDF が決まらない．PUB_EDITION_FILES の左側に <名前>-handout.pdf を書くか，PUB_HANDOUT=… を指定" >&2; exit 1; }

.PHONY: publish publish-stage publish-check publish-diff \
        publish-edition publish-edition-stage publish-edition-check publish-edition-diff \
        publish-all publish-guard publish-edition-guard publish-qr \
        talk-handout publish-handout-guard $(PUB_HANDOUT_NAMES) \
        publish-draft draft-pass draft-guard publish-ext publish-ext-check publish-ext-diff

## 確認 (rsync --delete の前に必ず通す) ------------------------------------
publish-guard:
	@case "$(PUB_ID)" in \
	  ""|*/*|*..*|.*) echo "publish.mk: PUB_ID ('$(PUB_ID)') が空か，/ や .. を含む" >&2; exit 1;; \
	esac
	@echo "$(PUB_ID)" | grep -Eq '^[a-z0-9][a-z0-9-]*$$' || { echo "publish.mk: PUB_ID は英小文字・数字・ハイフンだけ" >&2; exit 1; }
	@test -f "$(PUB_ROOT)/PUBLISHING.md" || { echo "publish.mk: $(PUB_ROOT) に PUBLISHING.md が無い (PUB_ROOT を確かめる)" >&2; exit 1; }
	@test -f "$(PUB_META)" || { echo "publish.mk: $(PUB_META) が無い (書き方は $(PUB_ROOT)/PUBLISHING.md)" >&2; exit 1; }

publish-edition-guard: publish-guard
	@test -z "$(PUB_NO_EDITIONS)" || { echo "publish.mk: $(PUB_ROOT) は版の無いサイト (講義．いつも最新で版は無い．hugo.toml の editions = false)．make publish だけを使う" >&2; exit 1; }
	@echo "$(PUB_EDITION)" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}(-[a-z])?$$' || { echo "publish.mk: PUB_EDITION ('$(PUB_EDITION)') は YYYY-MM-DD か YYYY-MM-DD-b" >&2; exit 1; }
	@test -n "$(strip $(PUB_EDITION_FILES))" || { echo "publish.mk: PUB_EDITION_FILES が空" >&2; exit 1; }
	@test -f "$(PUB_T_DEST)/meta.yml" || { echo "publish.mk: $(PUB_T_DEST)/ に主題がまだ無い．先に make publish (または make publish-all)" >&2; exit 1; }

## 主題の部分 --------------------------------------------------------------
publish-stage: publish-guard $(PUB_T_SRCS)
	@echo "== 主題 $(PUB_ID): 仮置き場 $(PUB_T_DIR)/"
	@$(PUB_RUN) $(PUB_TOOLS)oxq-publish.py topic --id $(PUB_ID) --meta $(PUB_META) \
	  --out $(PUB_T_DIR) --notes-out $(PUB_T_NOTES) $(PUB_DIST_OPT) $(PUB_T_PAIRS)

publish-check: publish-stage
	@echo "== 検査 ($(PUB_CHECK))"
	@$(PUB_RUN) $(PUB_CHECK) $(PUB_CHECK_OPTS) $(PUB_T_DIR) \
	  --forbid-assets $(PUB_FORBID) --notes-snippets $(PUB_T_NOTES)

publish-diff: publish-check
	@echo "== $(PUB_T_DEST)/ との違い (版のフォルダは対象外．何も書いていない)"
	@$(PUB_RSYNC) $(PUB_RSYNC_KEEP_EDS) -n -i $(PUB_T_DIR)/ $(PUB_T_DEST)/

publish: publish-check
	@mkdir -p $(PUB_T_DEST)
	$(PUB_RSYNC) $(PUB_RSYNC_KEEP_EDS) $(PUB_T_DIR)/ $(PUB_T_DEST)/
	@if [ "$(PUB_SITE)" = hugo ] && [ -d "$(PUB_CONTENT)" ]; then \
	  mkdir -p "$(PUB_ROOT)/content/$(PUB_ID)" && \
	  rsync -rt --delete --include='*/' --include='*.md' --exclude='*' "$(PUB_CONTENT)/" "$(PUB_ROOT)/content/$(PUB_ID)/" && \
	  echo "== 記事 $(PUB_CONTENT)/ → $(PUB_ROOT)/content/$(PUB_ID)/"; fi
	@$(PUB_INDEX)
	@echo "== 主題を写した．$(PUB_ROOT) で git diff を見て commit / push"

## 講演の版 ----------------------------------------------------------------
publish-edition-stage: publish-edition-guard $(PUB_E_SRCS)
	@echo "== 版 $(PUB_ID)/$(PUB_EDITION): 仮置き場 $(PUB_E_DIR)/"
	@$(PUB_RUN) $(PUB_TOOLS)oxq-publish.py edition --id $(PUB_ID) --edition $(PUB_EDITION) \
	  --meta $(PUB_META) --out $(PUB_E_DIR) --dest $(PUB_E_DEST) --fix "$(PUB_FIX)" \
	  --notes-out $(PUB_E_NOTES) $(PUB_DIST_OPT) $(PUB_E_PAIRS)

publish-edition-check: publish-edition-stage
	@echo "== 検査 ($(PUB_CHECK))"
	@$(PUB_RUN) $(PUB_CHECK) $(PUB_CHECK_OPTS) $(PUB_E_DIR) \
	  --forbid-assets $(PUB_FORBID) --notes-snippets $(PUB_E_NOTES)

publish-edition-diff: publish-edition-check
	@echo "== $(PUB_E_DEST)/ との違い (何も書いていない)"
	@if [ -d $(PUB_E_DEST) ]; then $(PUB_RSYNC) -n -i $(PUB_E_DIR)/ $(PUB_E_DEST)/; \
	 else echo "(新しい版．$(PUB_E_DEST)/ を作る)"; fi

publish-edition: publish-edition-check
	@mkdir -p $(PUB_E_DEST)
	$(PUB_RSYNC) $(PUB_E_DIR)/ $(PUB_E_DEST)/
	@$(PUB_INDEX)
	@echo "== 版を写した．$(PUB_ROOT) で git diff を見て commit / push．講演が終わったら git tag $(PUB_ID)/$(PUB_EDITION)"

publish-all: publish publish-edition

## 版の頁の QR コード ------------------------------------------------------
# 表紙の #+QUARTO_QR (ox-quarto の title-qr.lua) に使う．URL は PUB_ID と PUB_EDITION から組む．
# 公開の前に作れるよう，talks と主題があるかは確かめない．版を変えても古い画像が残らないよう毎回作る
# (同じ URL なら同じ画像になるので差分は出ない)．
PUB_EDITION_URL = $(PUB_URL_BASE)/$(PUB_ID)/$(PUB_EDITION)/

publish-qr:
	@echo "$(PUB_ID)" | grep -Eq '^[a-z0-9][a-z0-9-]*$$' || { echo "publish.mk: PUB_ID ('$(PUB_ID)') は英小文字・数字・ハイフンだけ" >&2; exit 1; }
	@echo "$(PUB_EDITION)" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}(-[a-z])?$$' || { echo "publish.mk: PUB_EDITION ('$(PUB_EDITION)') は YYYY-MM-DD か YYYY-MM-DD-b" >&2; exit 1; }
	@case "$(PUB_QR)" in *.svg|*.png) ;; *) echo "publish.mk: PUB_QR ('$(PUB_QR)') は .svg か .png" >&2; exit 1;; esac
	@if [ -f "$(PUB_META)" ] && ! grep -Eq '^[[:space:]]*"?$(PUB_EDITION)"?[[:space:]]*:' "$(PUB_META)"; then \
	  echo "publish.mk: 注意: $(PUB_META) の editions に $(PUB_EDITION) が見当たらない" >&2; fi
	@$(PUB_RUN) $(PUB_TOOLS)oxq-qr.py "$(PUB_EDITION_URL)" "$(PUB_QR)"
	@echo "== $(PUB_QR): $(PUB_EDITION_URL)"
	@echo "   org の先頭に (ox-quarto の表紙の QR コード):"
	@echo "#+QUARTO_QR: $(PUB_QR)"
	@echo "#+QUARTO_QR_CAPTION: $(PUB_EDITION_URL)"

## 議論用 (非公開) の写し --------------------------------------------------
# 未発表の結果を含む写しを共同研究者に見せる．drafts の頁は GitHub Pages で誰でも開ける (リポジトリが private でも) ので，html は StatiCrypt，PDF は qpdf で
# 合言葉を掛けて置く (oxq-draft.py)．合言葉は講演ごとに別．写しは固定しない (同じ名前で出し直すと置き換わる)．
DRAFT_ROOT ?= $(OXQ)/../drafts
DRAFT_ID   ?= $(PUB_ID)
DRAFT_SRC  ?= ../snapshots
DRAFT_PASS ?= $(HOME)/.config/oxq/drafts/$(DRAFT_ID).pass
DRAFT      ?=

draft-guard:
	@echo "$(DRAFT_ID)" | grep -Eq '^[a-z0-9][a-z0-9-]*$$' || { echo "publish.mk: DRAFT_ID ('$(DRAFT_ID)') は英小文字・数字・ハイフン (既定は PUB_ID)" >&2; exit 1; }

publish-draft: draft-guard
	@echo "$(DRAFT)" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}(-[a-z])?$$' || { echo "publish.mk: DRAFT ('$(DRAFT)') は写しの名前 YYYY-MM-DD か YYYY-MM-DD-b (例 make publish-draft DRAFT=2030-01-15)" >&2; exit 1; }
	$(PYTHON) $(PUB_TOOLS)oxq-draft.py --id "$(DRAFT_ID)" --name "$(DRAFT)" --src "$(DRAFT_SRC)/$(DRAFT)" \
	  --root "$(DRAFT_ROOT)" --pass-file "$(DRAFT_PASS)"

draft-pass: draft-guard
	@if [ ! -f "$(DRAFT_PASS)" ]; then \
	  mkdir -p "$(dir $(DRAFT_PASS))" && chmod 700 "$(dir $(DRAFT_PASS))" && \
	  ( umask 077; $(PYTHON) -c 'import secrets; print(secrets.token_urlsafe(15))' > "$(DRAFT_PASS)" ) && \
	  echo "== $(DRAFT_PASS) を作った"; \
	else echo "== $(DRAFT_PASS) は既にある (変えるときは消してから．変えたら写しを出し直す)"; fi
	@echo "   合言葉: $$(head -1 "$(DRAFT_PASS)")   (URL とは別の経路で共同研究者に伝える)"

# 研究紹介 (拡張版) を同じ講演のフォルダから別の主題として出す (2026-12-07．talks/PUBLISHING.md の 11)．
# 講演の版とは別の主題 (kind: intro，related: <この講演の PUB_ID>)．いつも最新で版は無い．
PUB_EXT_ID    ?=
PUB_EXT_META  ?= ../publish/meta-ext.yml
PUB_EXT_FILES ?=
publish-ext publish-ext-check publish-ext-diff:
	@test -n "$(PUB_EXT_ID)" || { echo "publish.mk: PUB_EXT_ID (研究紹介の主題の id．例 $(PUB_ID)-ext) が空" >&2; exit 1; }
	@test "$(PUB_EXT_ID)" != "$(PUB_ID)" || { echo "publish.mk: PUB_EXT_ID は講演の PUB_ID と別の名前にする" >&2; exit 1; }
	@test -n "$(strip $(PUB_EXT_FILES))" || { echo "publish.mk: PUB_EXT_FILES が空" >&2; exit 1; }
	@$(MAKE) --no-print-directory $(subst publish-ext,publish,$@) PUB_ID=$(PUB_EXT_ID) PUB_META=$(PUB_EXT_META) \
	  PUB_FILES="$(PUB_EXT_FILES)" PUB_DIST="$(PUB_DIST)" PUB_EDITION= PUB_EDITION_FILES=
