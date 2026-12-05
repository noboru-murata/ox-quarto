-- fig-text.lua — スライドの「左に図・右に説明」の型 (#+begin_fig-text．2026-12-03)
--
-- org:
--   #+begin_fig-text :split "55%" :ratio "510/428"
--   [[file:figs/x.png]]                  ← 最初のブロックが左の図 (画像，#+begin_iframe，図のチャンク，比べる図の箱など)
--   - 説明 …                             ← 残りが右の説明
--   #+end_fig-text
--
-- revealjs では ::: {.columns .fig-text-row} に組み直す:
--   左の列 (.fig-text-fig，幅 split．既定 55%): 図を列の中央に，float なし・余白なし．画像も iframe も同じ幅
--     (width．既定は列の 90%．例 "510px") にする．大きさはこのブロックの :width と :ratio で決める
--     (画像の #+attr_quarto: :width は効かない)．iframe の高さは縦横比 ratio (既定 4/3) から
--     (#+begin_iframe に :height を書けばそちら)．
--   右の列 (.fig-text-body，残りの幅): 説明を縦だけのスクロールの箱 (.scroll-y．文は折り返す) に入れ，
--     文字と数式を text (既定 "text-85 math-85") の大きさに．scroll "false" で箱にしない．
--     箱の高さの頭打ちは height (既定 "tall" = $scroll-max-height-tall．{.fig-tall} の図と同じ 35ex．2026-12-05)．
--     "normal" で前の 27.5ex ($scroll-max-height)，"30ex" のような長さでも書ける．
--     列の幅を超える別行の数式は lib/math-fit.html がその式だけ縮める．
--   左右の列は上下中央にそろえる (parts.scss)．見出しに {.fig-tall} を付けると図の高さの頭打ちが大きくなる．
-- PDF・html では型を外し，図と説明を縦に並べる．

local function opt(el, key, default)
  local v = el.attributes[key]
  if v == nil or v == '' then return default end
  return v
end

local function pct(s)
  local n = tostring(s):match('^%s*([%d%.]+)%s*%%%s*$')
  return n and tonumber(n) or nil
end

function Div(el)
  if not el.classes:includes('fig-text') then return nil end
  if not quarto.doc.is_format('revealjs') then return el.content end

  local blocks = pandoc.Blocks({})
  for _, b in ipairs(el.content) do blocks:insert(b) end
  if #blocks == 0 then return pandoc.Blocks({}) end
  local fig = blocks:remove(1)

  local split = opt(el, 'split', '55%')
  local left_pct = pct(split) or 55
  local right = string.format('%g%%', 100 - left_pct)

  local vars = {}
  local w = opt(el, 'width', nil)
  if w then table.insert(vars, '--fig-text-width: ' .. w) end
  local r = opt(el, 'ratio', nil)
  if r then table.insert(vars, '--fig-text-ratio: ' .. r:gsub('/', ' / ')) end

  local h = opt(el, 'height', 'tall')
  local short = (h == 'normal')
  if h ~= 'tall' and h ~= 'normal' then table.insert(vars, '--fig-text-height: ' .. h) end

  local text_classes = {}
  if opt(el, 'scroll', 'true') ~= 'false' then table.insert(text_classes, 'scroll-y') end
  for c in tostring(opt(el, 'text', 'text-85 math-85')):gmatch('%S+') do table.insert(text_classes, c) end

  local left = pandoc.Div({ fig }, pandoc.Attr('', { 'column', 'fig-text-fig' }, { width = string.format('%g%%', left_pct) }))
  local body = (#text_classes > 0) and pandoc.Blocks({ pandoc.Div(blocks, pandoc.Attr('', text_classes)) }) or blocks
  local rclasses = { 'column', 'fig-text-body' }
  if short then table.insert(rclasses, 'fig-text-short') end
  local rightcol = pandoc.Div(body, pandoc.Attr('', rclasses, { width = right }))

  local classes = { 'columns', 'fig-text-row' }
  for _, c in ipairs(el.classes) do
    if c ~= 'fig-text' then table.insert(classes, c) end
  end
  local attrs = {}
  if #vars > 0 then attrs.style = table.concat(vars, '; ') end
  return pandoc.Div({ left, rightcol }, pandoc.Attr(el.identifier, classes, attrs))
end
