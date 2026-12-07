#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["pyyaml>=6"]
# ///
"""oxq-book-meta.py — 講義ノートの本 (quarto book) の公開側の meta.yml を作る (2026-12-07．book-publish.mk が呼ぶ)．

    oxq-book-meta.py book-meta.yaml --id probability --pdf probability.pdf [--publish publish.yml] -o meta.yml

book-meta.yaml (quarto の book: の title・subtitle・author) と，あれば publish.yml (公開の情報) から作る．
publish.yml に書けるもの: figures_cleared (true にしないと検査で止まる)，license (既定 CC-BY-NC-4.0)，order (一覧の並び．小さい順)，
abstract (一覧に出す紹介)，color，color_text，title・subtitle (本の題と変えるとき)．
items は web 版 (index.html) と PDF の 2 つ (lectures の講義の一覧と，講義の meta.yml の books からリンクする)．
"""
import argparse
import datetime
import sys

import yaml


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("book_meta")
    ap.add_argument("--id", required=True)
    ap.add_argument("--pdf", required=True)
    ap.add_argument("--publish")
    ap.add_argument("-o", "--out", required=True)
    a = ap.parse_args()

    with open(a.book_meta, encoding="utf-8") as f:
        bm = (yaml.safe_load(f) or {}).get("book") or {}
    pub = {}
    if a.publish:
        with open(a.publish, encoding="utf-8") as f:
            pub = yaml.safe_load(f) or {}
    author = bm.get("author")
    authors = [{"name": n} for n in (author if isinstance(author, list) else [author] if author else [])]
    title = pub.get("title") or bm.get("title")
    if not title:
        print(f"oxq-book-meta: {a.book_meta} に book.title が無い", file=sys.stderr)
        return 1
    m = {"id": a.id, "title": title}
    if pub.get("subtitle") or bm.get("subtitle"):
        m["subtitle"] = pub.get("subtitle") or bm.get("subtitle")
    m["kind"] = "book"
    m["lang"] = "ja"
    if authors:
        m["authors"] = authors
    for k in ("abstract", "order", "color", "color_text"):
        if k in pub:
            m[k] = pub[k]
    m["license"] = pub.get("license", "CC-BY-NC-4.0")
    m["publish"] = {"notes": False, "figures_cleared": pub.get("figures_cleared") is True}
    m["items"] = [
        {"kind": "web", "path": "index.html", "label": "web 版"},
        {"kind": "book-pdf", "path": a.pdf, "label": "PDF"},
    ]
    m["updated"] = datetime.date.today().isoformat()
    with open(a.out, "w", encoding="utf-8") as f:
        yaml.safe_dump(m, f, allow_unicode=True, sort_keys=False)
    return 0


if __name__ == "__main__":
    sys.exit(main())
