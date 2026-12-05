# live.mk — 教室版と配付版 (revealjs) の共通の部品 (2026-12-06)
#
# 同じ qmd から 2 つを作る．名前は同じで，置き場所で分ける:
#   教室版  slide.html と slide_files/       作業のフォルダ (talk/ や講義のフォルダ) に置いたまま，講演・講義で映す．
#                                            chalkboard とペン，演習の解答 (:answer:) あり (_quarto/yaml/live.yaml)
#   配付版  $(DIST_DIR)/slide.html            1 本の html (embed-resources)．chalkboard なし，解答なし．公開・配布・議論用の写しに使う
#
# 読み方:
#   include _quarto/mk/live.mk            (talk.mk は自分で読む．講義の Makefile はこの 1 行を足す)
#   教室版の規則で  $(QUARTO) render $< --to revealjs $(OXQ_LIVE)
#   配付版は        make $(DIST_DIR)/slide.html  (下の型の規則)
#
# 決めるもの (既定):
#   DIST_DIR       _dist                          配付版の置き場所
#   OXQ_LIVE_YAML  $(OXQ)/_quarto/yaml/live.yaml  教室版の上書き
#   OXQ_LIVE       --metadata-file $(OXQ_LIVE_YAML)   教室版を組むときに quarto render に足す指定
#   OXQ / QUARTO   export.mk と同じ既定 (先に読んでいればそちら)
#
# 配付版を作業のフォルダで同じ名前のまま組むと，教室版の slide.html と slide_files/ を上書きして消すので，
# qmd を <名前>--dist.qmd に写して組み，できた html を $(DIST_DIR)/<名前>.html に移す (写しと付属のフォルダは消す)．
# $(DIST_DIR)/slide.html を手元で開くと ../demo/ などの相対パスが 1 段ずれる (公開の先では talk/ と demo/ が並ぶので合う)．
# 二重に読まれても 1 度だけ効く．macOS 同梱の make (3.81) で動くように書いている．

ifndef OXQ_LIVE_MK
OXQ_LIVE_MK := $(realpath $(lastword $(MAKEFILE_LIST)))

OXQ           ?= $(realpath $(dir $(OXQ_LIVE_MK))../..)
QUARTO        ?= quarto
DIST_DIR      ?= _dist
OXQ_LIVE_YAML ?= $(OXQ)/_quarto/yaml/live.yaml
OXQ_LIVE       = --metadata-file $(OXQ_LIVE_YAML)

# 配付版 (revealjs．1 本の html)
$(DIST_DIR)/%.html: %.qmd
	@mkdir -p $(DIST_DIR)
	rm -rf $*--dist.qmd $*--dist.html $*--dist_files
	cp $< $*--dist.qmd
	$(QUARTO) render $*--dist.qmd --to revealjs || { rm -rf $*--dist.qmd $*--dist.html $*--dist_files; exit 1; }
	mv -f $*--dist.html $@
	rm -rf $*--dist.qmd $*--dist_files
endif
