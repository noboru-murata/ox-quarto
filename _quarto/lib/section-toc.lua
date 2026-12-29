-- section-toc.lua : 節の一覧 (梗概と節扉) を自動で作る
--
-- 第 1 階層の見出し (# / org の *) を節とみなし，
--   * {.overview} の付いた見出しのスライドには，全節の題と summary 属性を箇条書きで並べる (梗概)
--   * 各節の見出しのスライド (節扉) には，今の節とその前後の節の題を並べる．形は front matter の section-toc (下)
-- 色と大きさは _quarto/scss/section-toc.scss．org での書き方:
--   * 講演の流れ                     * フィジカルAI
--   :PROPERTIES:                     :PROPERTIES:
--   :QUARTO_ATTR: {.overview}        :QUARTO_ATTR: {summary="現実世界で動く AI と…"}
--   :END:                            :END:
-- 節扉に一覧を出したくない節は {.no-toc}．一覧から外したい節は {.toc-skip}．
-- 節扉の形 (2026-12-29．スライドだけ)．文書全体で選ぶ: front matter の section-toc: 名前 (org は #+QUARTO_OPTIONS: section-toc:split)
--   near   (既定) 今の節の題を頁の中央に大きく，前後の節を離れるほど小さく薄く (前後 5 節まで)．下に進み具合の線
--   split  左に全部の節の小さな一覧，右に今の節の番号・題・summary
--   list   全部の節を同じ大きさで並べ，今の節だけ濃く (2026-12-29 までの形)．節が多いと文字が自動で縮む
--          ($toc-fit-items 節を超えたら比例して．$toc-min-font-size まで)
-- 梗概と節扉は見出しを {.notitle} で隠し一覧だけを出す (見出しはメニュー等のために残る)．
-- 節扉で見出しも出したいときは {.show-title}．
-- 節扉の背景は theme の --oer-section-bg (oer-revealjs では表紙の色を少し明るくした暗色)．地色のままにするなら {.light}．

local function is_html()
  return quarto.doc.is_format("revealjs") or quarto.doc.is_format("html")
end

local STYLES = { near = true, split = true, list = true }
local NEAR = 5                      -- near で出すのは前後いくつまでか (薄さと大きさは section-toc.scss の .toc-d1 … .toc-d5)

local function span(inlines, class) return pandoc.Span(inlines, pandoc.Attr("", { class })) end
local function div(blocks, ...) return pandoc.Div(blocks, pandoc.Attr("", { ... })) end

-- near: 上 (前の節)・中 (今の節)・下 (次の節) の 3 段．上下の段が同じ高さを取るので，今の節は行数によらず頁の中央に来る
local function toc_near(secs, k)
  local function side(from, to)
    local items = {}
    for i = math.max(from, 1), math.min(to, #secs) do
      table.insert(items, { pandoc.Plain({ span(secs[i].title, "toc-d" .. math.abs(i - k)) }) })
    end
    return #items > 0 and { pandoc.BulletList(items) } or {}
  end
  local out = {
    div(side(k - NEAR, k - 1), "toc-before"),
    div({ pandoc.Plain({ span(secs[k].title, "toc-current") }) }, "toc-now"),
    div(side(k + 1, k + NEAR), "toc-after"),
  }
  if #secs > 1 then
    local bar = {}
    for i = 1, #secs do bar[i] = i < k and '<i class="done"></i>' or i == k and '<i class="now"></i>' or '<i></i>' end
    table.insert(out, pandoc.RawBlock("html", '<div class="toc-bar" aria-hidden="true">' .. table.concat(bar) .. '</div>'))
  end
  return div(out, "section-toc", "toc-near")
end

-- split: 左に全部の節の一覧，右に今の節
local function toc_split(secs, k)
  local items = {}
  for i, s in ipairs(secs) do
    table.insert(items, { pandoc.Plain({ span(s.title, i == k and "toc-current" or "toc-other") }) })
  end
  local right = {
    div({ pandoc.Plain({ pandoc.Str(k .. " / " .. #secs) }) }, "toc-count"),
    div({ pandoc.Plain({ span(secs[k].title, "toc-current") }) }, "toc-title"),
  }
  if secs[k].summary and secs[k].summary ~= "" then
    table.insert(right, div({ pandoc.Plain({ pandoc.Str(secs[k].summary) }) }, "toc-summary"))
  end
  local d = div({ div({ pandoc.BulletList(items) }, "toc-side"), div(right, "toc-main") }, "section-toc", "toc-split")
  d.attributes.style = "--toc-n: " .. #secs
  return d
end

function Pandoc(doc)
  if not is_html() then return nil end
  local style = "list"
  if quarto.doc.is_format("revealjs") then
    style = doc.meta["section-toc"] and pandoc.utils.stringify(doc.meta["section-toc"]) or "near"
    if not STYLES[style] then
      quarto.log.warning("section-toc: " .. style .. " という形は無い (near / split / list)．near にする")
      style = "near"
    end
  end
  local secs = {}
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" and b.level == 1 and not b.classes:includes("overview")
       and not b.classes:includes("toc-skip") then
      table.insert(secs, { id = b.identifier, title = b.content, summary = b.attributes["summary"] })
    end
  end
  if #secs == 0 then return nil end

  local function toc(current)
    if style ~= "list" then
      for k, s in ipairs(secs) do
        if s.id == current then return (style == "near" and toc_near or toc_split)(secs, k) end
      end
    end
    local items = {}
    for _, s in ipairs(secs) do
      local cls = (s.id == current) and "toc-current" or "toc-other"
      table.insert(items, { pandoc.Plain({ pandoc.Span(s.title, pandoc.Attr("", { cls })) }) })
    end
    -- 節の数を --toc-n に渡す: 多いときは section-toc.scss が文字を縮め (節が $toc-fit-items を超えたら)，
    -- それでも収まらなければ縦のスクロールの箱 (.scroll-y) になる (2026-12-22)
    return pandoc.Div({ pandoc.BulletList(items) },
      pandoc.Attr("", { "section-toc", "toc-list", "scroll-y" }, { style = "--toc-n: " .. #items }))
  end

  local function overview()
    local items = {}
    for _, s in ipairs(secs) do
      local inl = { pandoc.Strong(s.title) }
      if s.summary and s.summary ~= "" then
        table.insert(inl, pandoc.LineBreak())
        table.insert(inl, pandoc.Span({ pandoc.Str(s.summary) }, pandoc.Attr("", { "toc-summary" })))
      end
      table.insert(items, { pandoc.Plain(inl) })
    end
    -- 長い梗概は頁に収まるよう縦のスクロールの箱 (.scroll-y) にする．高さの頭打ちは section-toc.scss の $overview-max-height (2026-12-10)
    return pandoc.Div({ pandoc.BulletList(items) }, pandoc.Attr("", { "section-overview", "scroll-y" }))
  end

  local out = {}
  for _, b in ipairs(doc.blocks) do
    table.insert(out, b)
    if b.t == "Header" and b.level == 1 then
      b.attributes["summary"] = nil
      if b.classes:includes("overview") then
        if not b.classes:includes("notitle") then b.classes:insert("notitle") end
        table.insert(out, overview())
      elseif not b.classes:includes("no-toc") and not b.classes:includes("toc-skip") then
        if not b.classes:includes("show-title") and not b.classes:includes("notitle") then
          b.classes:insert("notitle")
        end
        table.insert(out, toc(b.identifier))
        -- 節扉の背景 (色は theme の --oer-section-bg．未定義なら通常の地色のまま)
        if not b.attributes["background-color"] and not b.classes:includes("light") then
          b.attributes["background-color"] = "var(--oer-section-bg)"
        end
      end
    end
  end
  doc.blocks = out
  return doc
end
