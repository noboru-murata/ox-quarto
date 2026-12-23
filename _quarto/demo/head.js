// デモの共通の部品 (head): URL の指定・明暗・色・字．原本は ox-quarto の _quarto/demo/head.js (写すのは _quarto/bin/oxq-demo-sync.py)．決まりは _quarto/demo/README.md
const HASH = new URLSearchParams([...new URLSearchParams(location.search), ...new URLSearchParams(location.hash.slice(1))]);   // ? でも # でもよい
const LANG = HASH.get("lang") === "en" ? "en" : "ja";
const tr = (ja, en) => LANG === "en" ? en : ja;
const $ = id => document.getElementById(id);
if (HASH.has("embed")) document.body.classList.add("embed");
document.documentElement.dataset.theme = HASH.get("theme") === "dark" ? "dark" : "light";      // 既定は明 (OS のダークモードには従わない．スライドの明るい背景に合わせる)
const hex = s => /^[0-9a-fA-F]{6}$/.test(s || "") ? "#" + s : null;
if (hex(HASH.get("accent"))) document.documentElement.style.setProperty("--accent", hex(HASH.get("accent")));
if (hex(HASH.get("bg"))) document.documentElement.style.setProperty("--bg-light", hex(HASH.get("bg")));
const css = name => getComputedStyle(document.documentElement).getPropertyValue(name).trim();
const isDark = () => document.documentElement.dataset.theme === "dark";
const font = (px, weight) => `${weight ? weight + " " : ""}${Math.round(px)}px -apple-system, BlinkMacSystemFont, "Hiragino Sans", "Noto Sans JP", "Segoe UI", sans-serif`;   // canvas の字
let SC = 1, playing = false, last = 0;      // SC: canvas の画素 / CSS の画素
