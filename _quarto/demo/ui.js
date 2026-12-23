// デモの共通の部品 (ui): 上の帯・キー・版面・頁送りの段．原本は ox-quarto の _quarto/demo/ui.js (写すのは _quarto/bin/oxq-demo-sync.py)．決まりは _quarto/demo/README.md
// デモの側は，この前に const DEMO = { … } を用意する:
//   scenes [{id, name}]   上の帯の左の並び (場面・問題)        current()  今の場面の id        set(id)  場面を選ぶ (最初の状態にする)
//   step()  1 歩進めて描く    reset()  今の場面を最初から       advance(dt)  dt 秒 (速さを掛けた後) だけ進める．終わったら stop() を呼ぶ
//   finished()  終わりまで進んだか      finish()  終わりまで一気に進める      draw()  描き直す
//   省いてよいもの: unit 1 歩の呼び名 [和, 英]   note キーの欄に足す文   recolor()  明暗を替えたときに描く前にすること
//                   onresize()  大きさが変わったときに描く前にすること   init(id)  最初の場面を選ぶとき set の代わりに呼ぶ
function stop() { playing = false; $("play").textContent = tr("▶ 再生", "▶ play"); }
function start() { if (playing) return; if (DEMO.finished()) DEMO.reset(); playing = true; last = performance.now(); $("play").textContent = tr("❚❚ 停止", "❚❚ pause"); requestAnimationFrame(loop); }
function loop(now) { if (!playing) return; const dt = Math.min(0.05, (now - last) / 1000) * parseFloat($("speed").value); last = now;
  DEMO.advance(dt); DEMO.draw(); if (playing) requestAnimationFrame(loop); }
function resize() {              // 1280×720 の版面を窓に合わせて拡大・縮小する
  const k = Math.min(innerWidth / 1280, innerHeight / 720);
  $("app").style.transform = `translate(${(innerWidth - 1280 * k) / 2}px, ${(innerHeight - 720 * k) / 2}px) scale(${k})`;
  SC = (window.devicePixelRatio || 1) * k;
  for (const c of document.querySelectorAll("#panes canvas")) { c.width = Math.max(1, c.offsetWidth * SC); c.height = Math.max(1, c.offsetHeight * SC); }
  if (DEMO.onresize) DEMO.onresize(); DEMO.draw();
}
const pick = id => { stop(); DEMO.set(id); markScene(); };
function markScene() { document.querySelectorAll("#scenes button").forEach(b => b.classList.toggle("on", b.dataset.id === DEMO.current())); }
const oneStep = () => { stop(); DEMO.step(); }, restart = () => { stop(); DEMO.reset(); };
DEMO.scenes.forEach((s, i) => { const b = document.createElement("button"); b.textContent = (i + 1) + " " + s.name; b.dataset.id = s.id; b.onclick = () => pick(s.id); $("scenes").appendChild(b); });
const UNIT = (DEMO.unit || ["歩", "step"])[LANG === "en" ? 1 : 0];
$("stepb").textContent = tr("1 " + UNIT, UNIT); $("reset").textContent = tr("最初から", "reset"); $("lSpeed").textContent = tr("速さ", "speed"); $("themeBtn").textContent = tr("明暗", "light/dark");
$("play").onclick = () => playing ? stop() : start(); $("stepb").onclick = oneStep; $("reset").onclick = restart;
$("themeBtn").onclick = () => { document.documentElement.dataset.theme = isDark() ? "light" : "dark"; if (DEMO.recolor) DEMO.recolor(); DEMO.draw(); };
$("keys").textContent = tr(`空白: 再生・停止，→: 1 ${UNIT}，r: 最初から，1–${DEMO.scenes.length}: 場面．`, `space: play/pause, →: ${UNIT}, r: reset, 1–${DEMO.scenes.length}: scenes. `) + (DEMO.note || "");
window.addEventListener("keydown", e => {
  if (e.metaKey || e.ctrlKey || e.altKey) return;
  if (e.key === " ") { e.preventDefault(); playing ? stop() : start(); }
  else if (e.key === "ArrowRight") { e.preventDefault(); oneStep(); }
  else if (e.key === "r") restart();
  else if (/^[1-9]$/.test(e.key) && DEMO.scenes[+e.key - 1]) pick(DEMO.scenes[+e.key - 1].id);
});
window.addEventListener("resize", resize);
window.addEventListener("hashchange", () => location.reload());
// 頁送りの段 (スライドの :steps t．embed-steps.js が window.demoSteps を使う)
// 段 2k: 場面 k を最初の状態で出す，段 2k+1: 場面 k を再生する．戻るときは前の場面を終わりの状態で出す．場面の並びは scenes=a,b (無ければ mode)
const STAGES = (HASH.get("scenes") || HASH.get("mode") || "").split(",").filter(id => DEMO.scenes.some(s => s.id === id));
if (!STAGES.length) STAGES.push(DEMO.scenes[0].id);
let stage = 0;
function gotoStage(k, done) {
  stop(); const id = STAGES[Math.floor(k / 2)]; stage = k;
  if (DEMO.current() !== id) DEMO.set(id); else DEMO.reset();
  markScene();
  if (k % 2 === 1) { if (done) DEMO.finish(); else start(); }
  DEMO.draw();
}
window.demoSteps = {
  next() { if (stage + 1 >= 2 * STAGES.length) return false; gotoStage(stage + 1); return true; },
  prev() { if (stage <= 0) return false; gotoStage(stage - 1, (stage - 1) % 2 === 1); return true; },
  start() { gotoStage(0); }, end() { gotoStage(2 * STAGES.length - 1, true); },
};
(DEMO.init || DEMO.set)(STAGES[0]); markScene(); stop(); requestAnimationFrame(resize);
if (HASH.has("autoplay")) { stage = 1; start(); }
