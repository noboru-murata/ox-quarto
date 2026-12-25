// デモの共通の部品 (worker): 重い計算を裏 (Web Worker) で行い，画面を止めない．原本は ox-quarto の _quarto/demo/worker.js (写すのは _quarto/bin/oxq-demo-sync.py)．
// 計算に 0.1 秒より長くかかるデモにだけ写す．head.js・ui.js には依らない．書き方の心得は _quarto/demo/README.md の「重い計算」
//   const CORE = function () { …; return { job(q, store) { …; return 結果; } }; };     計算の全部を包む関数 (document も外の変数も使わない)
//   const pool = oxqWorkers("(" + CORE + ")()", { workers: 2 });
//   source  計算の部分の文字列．評価すると job(q, store) を持つものになる．q と結果は postMessage で渡せるもの (数・配列・Float64Array など．関数は不可)
//           store は計算の側に残る Map (同じデータの距離の表など，使い回すものの控え．Worker ごとに別で，やめた Worker の分は消える)
//   pool.submit(key, q)   計算を頼む (Promise)．同じ鍵の計算が待ちか動いている間は，その Promise を返す．済んだ結果は控えない (控えるのはデモの側)
//   pool.keepOnly(keys)   並べた鍵のほかの計算をやめて Worker を空ける．やめた計算の Promise は name が "AbortError" の誤りで終わる
//   pool.usable           偽なら画面の側で計算している (画面が止まるので先読みしない)．Worker を起こしてみて使えないと分かり，後から偽になることもある
function oxqWorkers(source, { workers = 2 } = {}) {
  const queue = [], pending = new Map(), slots = Array(workers).fill(null);      // pending: 鍵 → 仕事．slots: { w: Worker, job: 今の仕事 }
  let url = null, usable = typeof Worker !== "undefined", core = null, store = null, busy = false;
  if (usable) try {                                                              // file:// では別のファイルの Worker を読めないので，文字列から起こす
    url = URL.createObjectURL(new Blob(["const core = " + source + ";\nconst store = new Map();\n" +
      "onmessage = e => { try { postMessage({ value: core.job(e.data, store) }); } catch (x) { postMessage({ error: String(x && x.message || x) }); } };"], { type: "text/javascript" }));
  } catch (e) { usable = false; }
  function finish(job, a) { pending.delete(job.key); if ("error" in a) job.reject(new Error(a.error)); else job.resolve(a.value); }
  function cancel(job) { pending.delete(job.key); const e = new Error("cancelled: " + job.key); e.name = "AbortError"; job.reject(e); }
  function giveUp() {                                                            // Worker を起こせない: 動いていた分も含めて，残りを画面の側で
    usable = false;
    const back = slots.filter(s => s && s.job).map(s => s.job);
    slots.forEach((s, i) => { if (s) { s.w.terminate(); slots[i] = null; } });
    queue.unshift(...back); pump();
  }
  function spawn(i) {
    const s = { w: new Worker(url), job: null };
    s.w.onmessage = e => { if (slots[i] !== s || !s.job) return; const job = s.job; s.job = null; finish(job, e.data); pump(); };
    s.w.onerror = e => { e.preventDefault(); if (slots[i] === s) giveUp(); };
    return slots[i] = s;
  }
  function local() {                                                             // 画面の側で 1 つずつ (間に描く暇を入れる)
    if (busy || !queue.length) return;
    busy = true;
    setTimeout(() => {
      const job = queue.shift(); busy = false;
      if (!job) return;
      let a;
      try { if (!core) { core = new Function("return " + source)(); store = new Map(); } a = { value: core.job(job.q, store) }; }
      catch (x) { a = { error: String(x && x.message || x) }; }
      finish(job, a); local();
    }, 30);
  }
  function pump() {
    for (let i = 0; usable && i < slots.length && queue.length; i++) {
      let s = slots[i];
      if (s && s.job) continue;
      try { s = s || spawn(i); } catch (e) { giveUp(); return; }
      const job = s.job = queue.shift();
      try { s.w.postMessage(job.q); } catch (x) { s.job = null; finish(job, { error: String(x && x.message || x) }); i--; }      // q を渡せない (関数が入っているなど)
    }
    if (!usable) local();
  }
  return {
    get usable() { return usable; },
    submit(key, q) {
      let job = pending.get(key);
      if (!job) {
        job = { key, q };
        job.promise = new Promise((resolve, reject) => { job.resolve = resolve; job.reject = reject; });
        job.promise.catch(() => {});                                             // 先読みをやめたときに「受け手のない誤り」を出さない
        pending.set(key, job); queue.push(job); pump();
      }
      return job.promise;
    },
    keepOnly(keys) {
      const keep = new Set(keys);
      for (const job of queue.splice(0)) if (keep.has(job.key)) queue.push(job); else cancel(job);
      slots.forEach((s, i) => { if (s && s.job && !keep.has(s.job.key)) { s.w.terminate(); slots[i] = null; cancel(s.job); } });
      pump();                                                                    // 空いた Worker で，残した計算を始める
    },
  };
}
