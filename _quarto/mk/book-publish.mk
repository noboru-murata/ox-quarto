# book-publish.mk — 講義ノートの本 (quarto book の web 版と PDF) を lectures の static/books/<BOOK_ID>/ に公開する (2026-12-07)
#
# 本の Makefile (または本の共通の規則) で，OXQ を決めた後に:
#   include $(OXQ)/_quarto/mk/book-publish.mk
#
#   make publish    _build/_book/ (先に make で web 版と PDF を作っておく) を _publish/<BOOK_ID>/ に写し，meta.yml を作って
#                   検査し，通れば lectures/static/books/<BOOK_ID>/ に写して hugo で docs/ を組み直す．lectures の commit と push は手で．
#
# 公開の情報は本のフォルダの publish.yml (oxq-book-meta.py の説明．figures_cleared: true が要る)．題・副題・著者は book-meta.yaml から．
# 本の頁は作らない．lectures の講義の一覧の下 (講義ノート) と，講義の meta.yml の books: [<BOOK_ID> ...] からリンクする．
# 変数:
#   BOOK_ID     公開 ID (既定 フォルダ名の _ を - に．multivariate_analysis → multivariate-analysis)
#   BOOK_SRC    _build/_book        BOOK_PDF  <フォルダ名>.pdf
#   BOOK_META   book-meta.yaml      BOOK_PUBLISH  publish.yml
#   BOOK_STAGE  _publish/<BOOK_ID>  (検査の場所．git の対象外にする)
#   PUB_ROOT    $(OXQ)/../lectures  HUGO hugo  UV uv
# macOS 同梱の make (3.81) で動くように書いている．

OXQ_BIN      ?= $(OXQ)/_quarto/bin
BOOK_DIRNAME := $(notdir $(CURDIR))
BOOK_ID      ?= $(subst _,-,$(BOOK_DIRNAME))
BOOK_SRC     ?= _build/_book
BOOK_PDF     ?= $(BOOK_DIRNAME).pdf
BOOK_META    ?= book-meta.yaml
BOOK_PUBLISH ?= publish.yml
BOOK_STAGE   ?= _publish/$(BOOK_ID)
PUB_ROOT     ?= $(OXQ)/../lectures
UV           ?= uv
HUGO         ?= hugo
PUB_RUN       = $(UV) run --quiet --script
PUB_CHECK    ?= $(firstword $(wildcard $(PUB_ROOT)/tools/check.py) $(OXQ)/../talks/tools/check.py)
PUB_CHECK_OPTS ?= $(if $(wildcard $(PUB_ROOT)/check.yml),--config $(PUB_ROOT)/check.yml)
BOOK_DEST     = $(PUB_ROOT)/static/books/$(BOOK_ID)

.PHONY: publish

publish:
	@test -f $(PUB_ROOT)/hugo.toml || { echo "book-publish: PUB_ROOT ($(PUB_ROOT)) に hugo.toml が無い (lectures を指す)"; exit 1; }
	@test -f $(BOOK_SRC)/index.html -a -f $(BOOK_SRC)/$(BOOK_PDF) || { echo "book-publish: $(BOOK_SRC)/index.html か $(BOOK_SRC)/$(BOOK_PDF) が無い．先に make (web 版と PDF を一度に)"; exit 1; }
	rm -rf $(BOOK_STAGE)
	mkdir -p $(BOOK_STAGE)
	rsync -a --exclude='.*' $(BOOK_SRC)/ $(BOOK_STAGE)/
	@$(PUB_RUN) $(OXQ_BIN)/oxq-book-meta.py $(BOOK_META) --id $(BOOK_ID) --pdf $(BOOK_PDF) \
	  $(if $(wildcard $(BOOK_PUBLISH)),--publish $(BOOK_PUBLISH)) -o $(BOOK_STAGE)/meta.yml
	@$(PUB_RUN) $(PUB_CHECK) $(PUB_CHECK_OPTS) $(BOOK_STAGE)
	mkdir -p $(BOOK_DEST)
	rsync -a --delete $(BOOK_STAGE)/ $(BOOK_DEST)/
	cd $(PUB_ROOT) && $(HUGO) --quiet
	@echo "book-publish: $(BOOK_DEST) に写した．lectures で git status と git diff を見て commit (push は手で)"
