#!/usr/bin/env python3
"""oxq-chalk.py — 講義の qmd から教室用の revealjs (chalkboard とペン付き) を作る (2026-12-04)

配布する html (lecture.yaml の embed-resources: true で 1 本の html) はそのままにして，
同じ qmd から教室で映す版を別の名前で作る:

    python3 _quarto/bin/oxq-chalk.py slide01.qmd            → slide01-chalk.html と slide01-chalk_files/

Quarto の chalkboard (reveal.js の chalkboard) は embed-resources: true と一緒に使えない
(Quarto が「not compatible with self-contained output」で止まる)．そこで qmd の写し
(slide01-chalk.qmd) の front matter の format: の revealjs: で embed-resources: false と
chalkboard: を書き，演習の解答 (#+begin_answer と :answer: の見出し) を出す answers: true を書いて，quarto render --to revealjs で組む．写しの qmd は組んだら消す (--keep で残す)．
html は slide01-chalk_files/ (reveal.js や図) と一緒に置いて開く (html だけを動かすと開けない)．

教室で (Quarto の chalkboard のキー):
    C  スライドの上にペンで書く (もう一度 C で書くのをやめる．書いたものは頁ごとに残る)
    B  黒板 (白板) を開く・閉じる
    X / Y  ペンの色を替える    Delete  いまの頁の書き込みを消す    Backspace  全部消す
    D  書いたものを json に保存 (--src で次に組むときに読み込める)
  左下の鉛筆と黒板のボタンでもよい．肉球の pointer (q) とはぶつからない．

使い方:
    oxq-chalk.py QMD [QMD ...] [--suffix -chalk] [--theme chalkboard|whiteboard]
                 [--src 保存した.json] [--no-buttons] [--no-answers] [--keep] [--no-render] [--quarto quarto]
  --theme       黒板の見た目 (既定 whiteboard: 白地にペン．chalkboard は黒板にチョーク)
  --src         D で保存した json を読み込んで，書いた状態から始める (qmd からの相対のパス)
  --no-buttons  左下のボタンを出さない (キーだけで使う)
  --no-answers  解答を出さない (既定は出す．配布用の slide01.html には解答が出ない)
  --no-render   写しの qmd を作るだけ (--keep と同じく qmd を残す)
毎回 org に書いておくなら，代わりに #+QUARTO_REVEALJS_OPTIONS: chalkboard:true embed-resources:false
(配布用の html も 1 本でなくなる)．
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

KEYS = ('embed-resources', 'self-contained', 'chalkboard')


def split_frontmatter(text):
    lines = text.split('\n')
    if not lines or lines[0].strip() != '---':
        return None, lines
    for i in range(1, len(lines)):
        if lines[i].strip() in ('---', '...'):
            return lines[1:i], lines[i:]
    return None, lines


def indent(line):
    return len(line) - len(line.lstrip(' '))


def block_end(fm, start, min_indent):
    """fm[start] の後で，字下げが min_indent 以上 (か空行・コメント) の行の続く終わり．"""
    j = start + 1
    while j < len(fm):
        s = fm[j]
        if s.strip() == '' or s.lstrip().startswith('#') or indent(s) >= min_indent:
            j += 1
        else:
            break
    # 末尾の空行・コメントは外へ
    while j > start + 1 and (fm[j - 1].strip() == '' or fm[j - 1].lstrip().startswith('#')):
        j -= 1
    return j


def chalk_lines(theme, src, buttons):
    opts = []
    if theme:
        opts.append(f'      theme: {theme}')
    if src:
        opts.append(f'      src: "{src}"')
    if not buttons:
        opts.append('      buttons: false')
    head = ['    embed-resources: false     # oxq-chalk: chalkboard は 1 本の html にできない']
    if opts:
        return head + ['    chalkboard:'] + opts
    return head + ['    chalkboard: true']


def rewrite(fm, theme, src, buttons):
    fm = list(fm)
    f = next((i for i, s in enumerate(fm) if re.match(r'^format:\s*(#.*)?$', s)), None)
    if f is None:
        fm += ['format:']
        f = len(fm) - 1
    fend = block_end(fm, f, 1)
    g = next((i for i in range(f + 1, fend) if re.match(r'^  revealjs:\s*(#.*)?$', fm[i])), None)
    if g is None:
        fm[fend:fend] = ['  revealjs:']
        g = fend
    gend = block_end(fm, g, 3)
    body = fm[g + 1:gend]
    # 既にある embed-resources / self-contained / chalkboard を (続きの行ごと) 外す
    out, k = [], 0
    while k < len(body):
        s = body[k]
        m = re.match(r'^    ([A-Za-z0-9_-]+):', s)
        if m and m.group(1) in KEYS:
            k += 1
            while k < len(body) and (indent(body[k]) >= 5 or body[k].startswith('    - ')) and body[k].strip():
                k += 1
            continue
        out.append(s)
        k += 1
    fm[g + 1:gend] = chalk_lines(theme, src, buttons) + out
    return fm


def set_answers(fm, on):
    """front matter の頭の answers: を置き換える (無ければ足す)．"""
    fm = [s for s in fm if not re.match(r'^answers:', s)]
    if on:
        fm.append('answers: true                # oxq-chalk: 演習の解答を出す')
    return fm


def main():
    ap = argparse.ArgumentParser(description='講義の qmd から教室用の chalkboard 付き revealjs を作る')
    ap.add_argument('qmd', nargs='+')
    ap.add_argument('--suffix', default='-chalk')
    ap.add_argument('--theme', choices=['chalkboard', 'whiteboard'], default='whiteboard')
    ap.add_argument('--src', help='D で保存した json (qmd からの相対のパス)')
    ap.add_argument('--no-buttons', action='store_true')
    ap.add_argument('--no-answers', action='store_true', help='解答を出さない')
    ap.add_argument('--keep', action='store_true', help='写しの qmd を残す')
    ap.add_argument('--no-render', action='store_true')
    ap.add_argument('--quarto', default='quarto')
    a = ap.parse_args()
    rc = 0
    for q in a.qmd:
        src = Path(q)
        if src.suffix != '.qmd' or not src.is_file():
            print(f'oxq-chalk: {q} は qmd ではない', file=sys.stderr)
            rc = 1
            continue
        if src.stem.endswith(a.suffix):
            print(f'oxq-chalk: {q} は写しなので飛ばす', file=sys.stderr)
            continue
        fm, rest = split_frontmatter(src.read_text(encoding='utf-8'))
        if fm is None:
            print(f'oxq-chalk: {q} に front matter が無い', file=sys.stderr)
            rc = 1
            continue
        fm = set_answers(rewrite(fm, a.theme, a.src, not a.no_buttons), not a.no_answers)
        dst = src.with_name(src.stem + a.suffix + '.qmd')
        dst.write_text('\n'.join(['---'] + fm + rest), encoding='utf-8')
        if a.no_render:
            print(f'oxq-chalk: {dst}')
            continue
        r = subprocess.run([a.quarto, 'render', dst.name, '--to', 'revealjs'], cwd=dst.parent or None)
        if not a.keep:
            dst.unlink(missing_ok=True)
        if r.returncode != 0:
            rc = r.returncode
        else:
            print(f'oxq-chalk: {dst.with_suffix(".html")}')
    return rc


if __name__ == '__main__':
    sys.exit(main())
