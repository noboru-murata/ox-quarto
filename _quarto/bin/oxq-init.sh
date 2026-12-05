#!/bin/sh
# oxq-init.sh — 講演・講義・ノートのフォルダに _quarto と _extensions のリンクを張る (2026-12-05)
#
# 使い方 (作業するフォルダで):
#     sh <ox-quarto>/_quarto/bin/oxq-init.sh            ← この道具のある ox-quarto を指す
#     sh <ox-quarto>/_quarto/bin/oxq-init.sh <OXQ>      ← 別の ox-quarto を指す
# リンクは ox-quarto への相対パスで張る (ユーザー名を含む絶対パスにしない)．既にあるものは触らない．
# 張ったあと，Makefile は 1 行で道具を読める:
#     include _quarto/mk/talk.mk      (講演．雛形は samples/talk/Makefile)
#     include _quarto/mk/notes.mk     (研究ノート．雛形は samples/notes/Makefile)
# notes.mk の make links もこれを呼ぶ．

set -eu
here=$(cd "$(dirname "$0")" && pwd -P)
oxq=${1:-$here/../..}
oxq=$(cd "$oxq" && pwd -P)
[ -d "$oxq/_quarto" ] && [ -d "$oxq/_extensions" ] || { echo "oxq-init: $oxq に _quarto と _extensions が無い" >&2; exit 1; }
cwd=$(pwd -P)
rel=$(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$oxq" "$cwd")
for d in _quarto _extensions; do
  if [ -e "$d" ] || [ -L "$d" ]; then
    echo "$d はある"
  else
    ln -s "$rel/$d" "$d" && echo "$d -> $rel/$d"
  fi
done
