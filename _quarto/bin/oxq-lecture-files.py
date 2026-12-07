#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["pyyaml>=6"]
# ///
"""oxq-lecture-files.py — 講義の publish/meta.yml から，make publish で写すファイルの組 (元=公開側) を作る (2026-12-07)．

講義 (lectures) では，公開する資料の並びは meta.yml の items と sessions[].items に書いてある．それぞれの公開側のパス
(slides/lecture01.html など) の元を，次の順に探す:
  1. publish/files/<公開側のパス>      (講義の作業が作らない資料．講義ノートの PDF，スクリプトの zip など)
  2. --map の置き場所 (公開側の先頭のフォルダごと．例 slides=_dist  code=.:../code)
下書き (status: draft) の回の資料は写さない．--org を付けると，各回の org (と preamble.R) を org/ に足す (頁からはリンクしない)．

    PUB_FILES = $(shell $(UV) run --quiet --script $(OXQ_BIN)/oxq-lecture-files.py ../publish/meta.yml --files ../publish/files \
                  --map slides=_dist --map pdfs=. --map code=.:../code --org .)

出力は「元=公開側」を空白で区切った並び (publish.mk の PUB_FILES)．見つからない元は publish/files/ のパスで出し
(make が「No rule to make target」で止まる)，標準エラーに知らせる．標準のライブラリと PyYAML だけ (PEP 723 の依存に書いてあるので uv run --script で動かす．Mac の python3 には PyYAML が無い)．
"""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

import yaml


def main() -> int:
    ap = argparse.ArgumentParser(description="講義の meta.yml から PUB_FILES を作る")
    ap.add_argument("meta", type=Path)
    ap.add_argument("--files", type=Path, default=None, help="講義全体の資料の置き場 (既定 meta.yml の隣の files/)")
    ap.add_argument("--map", action="append", default=[], help="公開側の先頭のフォルダ=元の置き場所 (: で複数．例 code=.:../code)")
    ap.add_argument("--org", metavar="DIR", help="各回の <名前>.org を探す所 (org/ に写す．preamble.R があれば一緒に)")
    a = ap.parse_args()

    m = yaml.safe_load(a.meta.read_text(encoding="utf-8")) or {}
    files = a.files if a.files is not None else a.meta.parent / "files"
    maps: dict[str, list[str]] = {}
    for spec in a.map:
        k, _, v = spec.partition("=")
        maps.setdefault(k.strip("/"), []).extend(x for x in v.split(":") if x)

    paths: list[str] = []
    for it in m.get("items") or []:
        paths.append(str((it or {}).get("path", "")))
    sessions = []
    for i, s in enumerate(m.get("sessions") or []):
        s = s or {}
        if s.get("status") == "draft":
            continue
        n = int(s.get("n", i + 1))
        sessions.append(str(s.get("name") or f"lecture{n:02d}"))
        for it in s.get("items") or []:
            paths.append(str((it or {}).get("path", "")))

    pairs: list[str] = []
    seen: set[str] = set()
    missing: list[str] = []

    def add(src: str, dest: str) -> None:
        if dest in seen:
            return
        seen.add(dest)
        pairs.append(f"{src}={dest}")

    for p in paths:
        dest = p.split("?", 1)[0].split("#", 1)[0]
        if not dest or dest in seen:
            continue
        cands = [files / dest]
        top, _, rest = dest.partition("/")
        for d in maps.get(top, []):
            cands.append(Path(d) / (rest or top))
        src = next((c for c in cands if c.is_file()), None)
        if src is None:
            missing.append(dest)
            src = cands[0]
        add(os.path.normpath(src.as_posix()), dest)

    if a.org:
        od = Path(a.org)
        for name in sessions:
            f = od / f"{name}.org"
            if f.is_file():
                add(os.path.normpath(f.as_posix()), f"org/{name}.org")
        if (od / "preamble.R").is_file():
            add(os.path.normpath((od / "preamble.R").as_posix()), "org/preamble.R")

    for d in missing:
        print(f"oxq-lecture-files: {d} の元が見つからない (publish/files/ か --map の置き場所に置く)", file=sys.stderr)
    print(" ".join(pairs))
    return 0


if __name__ == "__main__":
    sys.exit(main())
