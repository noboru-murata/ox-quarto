#!/usr/bin/env python3
"""oxq-demo-sync.py — デモの共通の部品 (_quarto/demo/ と _quarto/lib/embed-steps.js) を，デモの html の中に写す (2026-12-23)

デモは 1 つの html のまま (公開・暗号化・file:// で困らない) にして，共通の部品は html の中の印の間に写して持つ:

    <style>
    /* @common demo.css begin */
    /* @common demo.css end */
    /* このデモだけの指定 */
    </style>
    …
    <script>
    /* @common head.js begin */
    /* @common head.js end */
    …  const DEMO = { … };
    /* @common ui.js begin */
    /* @common ui.js end */
    /* @common embed-steps.js begin */
    /* @common embed-steps.js end */
    </script>

印の間は手で直さない (この道具が原本で置き換える)．原本:
    demo.css  head.js  ui.js   ox-quarto/_quarto/demo/
    worker.js                  ox-quarto/_quarto/demo/ (重い計算を裏で行うデモだけ．印を置いたデモにだけ写る)
    embed-steps.js             ox-quarto/_quarto/lib/  (スライドの頁送りで段を進める．:steps t)

使い方 (講演のフォルダで．_quarto は ox-quarto/_quarto へのリンク):
    python3 talk/_quarto/bin/oxq-demo-sync.py demo            # demo/*.html に写す
    python3 talk/_quarto/bin/oxq-demo-sync.py demo --check    # 写しが原本と同じかだけを見る (違えば終了コード 1)
    python3 …/oxq-demo-sync.py demo/a.html demo/b.html         # ファイルを並べてもよい
決まりと DEMO の書き方は _quarto/demo/README.md，新しいデモの雛形は samples/org/iframe/demo-example.html (重い計算のあるデモは demo-worker.html)．
"""
import argparse
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent          # ox-quarto/_quarto/bin (リンク越しでも resolve で解く)
SOURCES = {
    'demo.css': HERE.parent / 'demo' / 'demo.css',
    'head.js': HERE.parent / 'demo' / 'head.js',
    'ui.js': HERE.parent / 'demo' / 'ui.js',
    'worker.js': HERE.parent / 'demo' / 'worker.js',
    'embed-steps.js': HERE.parent / 'lib' / 'embed-steps.js',
}
MARK = re.compile(r"/\* @common (\S+) begin[^\n]*\*/\n.*?/\* @common \1 end \*/", re.S)


def body(name):
    src = SOURCES.get(name)
    if src is None:
        return None
    return src.read_text(encoding='utf-8').rstrip('\n').replace('</script>', '<\\/script>')


def main():
    ap = argparse.ArgumentParser(description='デモの共通の部品を html の印の間に写す')
    ap.add_argument('paths', nargs='+', help='デモのフォルダ (中の *.html) か html のファイル')
    ap.add_argument('--check', action='store_true', help='写さずに，原本と違う html を知らせる (違えば終了コード 1)')
    a = ap.parse_args()
    files = []
    for p in map(pathlib.Path, a.paths):
        files += sorted(p.glob('*.html')) if p.is_dir() else [p]
    bad = unknown = 0
    for p in files:
        s = p.read_text(encoding='utf-8')
        names = []

        def put(m):
            nonlocal unknown
            b = body(m[1])
            if b is None:
                unknown += 1
                print(f'知らない部品 {m[1]}  ({p})', file=sys.stderr)
                return m[0]
            names.append(m[1])
            return f'/* @common {m[1]} begin (原本は ox-quarto の {SOURCES[m[1]].parent.name}/{m[1]}．ここは直さない) */\n{b}\n/* @common {m[1]} end */'

        n = MARK.sub(put, s)
        if not names:
            print(f'印なし  {p}')
            continue
        if n == s:
            print(f'同じ    {p}  ({", ".join(names)})')
            continue
        bad += 1
        if a.check:
            print(f'違う    {p}  ({", ".join(names)})')
        else:
            p.write_text(n, encoding='utf-8')
            print(f'写した  {p}  ({", ".join(names)})')
    return 1 if (a.check and bad) or unknown else 0


if __name__ == '__main__':
    sys.exit(main())
