--[[ iframe.lua ------------------------------------------------------------
     ::: {.iframe src="..." } を <iframe> に変換する Quarto filter

     org 側の書き方:
       #+begin_iframe :src "demo.html" :height "420px"
       （PDF 用の代替テキスト。html では表示されません）
       #+end_iframe

     対応する属性:
       src        必須。相対パスまたは URL
       width      既定 "100%"
       height     既定 "500px" (図と同じ $fig-max-height で頭打ち)．
                  明示したときは頭打ちにせず，その高さで出す
       fill       領域いっぱいに広げる (width / height より優先)
                    "canvas"  スライドのキャンバス全体 (1050×700) を覆う．見出しは隠す
                              (DOM には残るのでメニューには出る)．中のページは
                              1050×700 の窓として描かれ，スライドと一緒に拡大縮小される
                    "tall"    見出しの下に $fig-full-height (35ex，約 600px) の高さで
                    "rest"    見出しと前の文 (箇条書きなど) の下の，頁の残りの高さいっぱい (2026-12-22)．
                              その頁だけ上端に揃えて縦の flex にする (iframe.scss)．div などに入れず頁の直下に書く
                    "demo"    デモの頁 (2026-12-24): 題とサブタイトル (題の直後の 1 段落) の下から頁の下端近くまで，
                              縦横比 ratio (既定 "16/9") を保って本文の幅いっぱいまで広げる．サブタイトルの前後を詰め，
                              その頁だけ右下の矢印と頁番号を小さく薄くして iframe に重ねる．頁の直下に書く
       ratio      fill="demo" の縦横比 (既定 "16/9"．例 "4/3")
       title      iframe の title (アクセシビリティ用)。省略時は "embedded page"
                  org の :title はこの属性になる (callout 以外の特殊ブロックでは
                  :title は見出しではなく属性．ox-quarto-ext-block.el)
       sandbox    値をそのまま sandbox 属性へ（例 "allow-scripts"）
       allow      例 "fullscreen; clipboard-write"
       scrolling  "no" など
       border     "true" を指定すると .iframe-wrap に枠線クラスを付与
       steps      "t" (org の :steps t) で，スライドの頁送りで中のデモの段を進める (2026-11-07)．
                  → でまずデモの段を進め，最後の段の次で次の頁へ．← で戻ると最後の段から逆にたどる．
                  前の頁から来たら最初の段で開く．一覧 (o) と印刷では何もしない．
                  スライドの側は iframe-steps.html (ここで 1 度だけ読み込む)，デモの側は embed-steps.js
                  (デモに写して <script src> で読み，window.demoSteps = {next, prev, start, end} を用意する)．
                  src に ?embed / &embed を含む iframe も同じ扱い (印の無い前からの書き方)．

     html/revealjs 以外（PDF など）では、div の中身＋URL へのリンクに置換。

     ■ 印刷 (?print-pdf) のときの代わりの札
       iframe の中身はその頁を開いたときに読む (下の data-iframe-src) ので，
       ?print-pdf で頁を画像にする配布用の PDF (_quarto/bin/notes-handout.py) や
       reveal の PDF では空の枠になる．そこで iframe と同じ大きさの札を重ねておき，
       印刷のときだけ出す (scss/iframe.scss の html.print-pdf)．札の中身は
         title (無ければ「埋め込みのページ」)，div の中身 (PDF 用の代替テキスト．
         無ければ $iframe-print-note の文)，取り込むファイルの名前 (# と ? より前)．
       URL を絶対のパスにしないのは，手元の場所 (/Users/…) を PDF に残さないため
       (talks の check.py が止める)．
       poster="figs/demo-thumb.png" (org の :poster) があれば，札の地にその画像を
       いっぱいに出し (縦横比のまま)，title とファイル名は下に小さく重ねる．
       画像は普通の <img> なので embed-resources で埋め込まれる．画面では出ない．
       画像は _quarto/bin/oxq-thumb.py で iframe の src (# 付き) を開いて撮れる．

     例: キャンバス全体に html を取り込む (:title は iframe の title 属性になる)
       ** デモ
       #+begin_iframe :src "demo.html" :fill "canvas" :title "デモ: 曲線の設計"
       （PDF 用の代替テキスト）
       #+end_iframe

     ■ background-iframe との違い
       reveal の {background-iframe="…"} は窓全体 (余白の帯も含む) に敷く背景で，
       操作するには background-interactive も要る．fill="canvas" はスライドの
       キャンバスの中に置くので，余白・拡大縮小・頁番号の位置がほかのスライドと揃い，
       そのまま操作 (クリック・スクロール) できる．iframe の中をクリックすると
       キー入力はそちらに渡るので，頁送りはキャンバスの外をクリックしてから．

     ■ embed-resources: true への対応
       pandoc の self-contained 処理は <iframe src="..."> の中身を
       data: URI としてインライン展開してしまい、埋め込み先が壊れる。
       そこで src は書かず data-iframe-src に入れておき、ブラウザ側の
       スクリプトで src を復元する（reveal.js ではスライド表示時に遅延
       ロードする）。この方式なら embed-resources の有無を問わず動く。
-----------------------------------------------------------------------------]]

local script_added = false
local steps_added = false

local function truthy(v)
  return v ~= nil and ({ t = true, ["true"] = true, yes = true, ["1"] = true })[tostring(v):lower()] == true
end

local loader = [[
<script>
(function () {
  function load(f) {
    if (f.dataset.iframeSrc && !f.src) { f.src = f.dataset.iframeSrc; }
  }
  function loadIn(root) {
    (root || document).querySelectorAll('iframe[data-iframe-src]').forEach(load);
  }
  if (window.Reveal && typeof Reveal.on === 'function') {
    // 表示されたスライドの中だけ読み込む（遅延ロード）
    Reveal.on('ready',      function (e) { loadIn(e.currentSlide); });
    Reveal.on('slidechanged', function (e) { loadIn(e.currentSlide); });
  } else {
    if (document.readyState === 'loading') {
      document.addEventListener('DOMContentLoaded', function () { loadIn(); });
    } else {
      loadIn();
    }
  }
})();
</script>
]]

local function attr(el, k, default)
  local v = el.attributes[k]
  if v == nil or v == "" then return default end
  return v
end

-- 属性の値を html の "…" の中に書ける形にする (title に " などが入っても壊れないように)
local function esc(v)
  return (tostring(v):gsub("&", "&amp;"):gsub('"', "&quot;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function opt(name, value)
  if value == nil then return "" end
  return string.format(' %s="%s"', name, esc(value))
end

function Div(el)
  if not el.classes:includes("iframe") then return nil end
  local src = attr(el, "src")
  if not src then return nil end

  if quarto.doc.is_format("html:js") or quarto.doc.is_format("revealjs") then
    if not script_added then
      quarto.doc.include_text("after-body", loader)
      script_added = true
    end
    local steps = truthy(attr(el, "steps")) or src:match("[?&]embed[=&]?") ~= nil
    if steps and not steps_added then
      quarto.doc.include_file("after-body", quarto.utils.resolve_path("iframe-steps.html"))
      steps_added = true
    end

    local wrap = "iframe-wrap"
    if attr(el, "border") == "true" then wrap = wrap .. " iframe-bordered" end

    local fill = attr(el, "fill")
    local width, height = attr(el, "width", "100%"), attr(el, "height")
    if fill == "canvas" then
      wrap, width, height = wrap .. " iframe-canvas", "100%", "100%"
    elseif fill == "tall" then
      wrap, width, height = wrap .. " iframe-tall", "100%", nil  -- 高さは CSS
    elseif fill == "rest" then
      wrap, width, height = wrap .. " iframe-rest", "100%", nil  -- 高さは CSS (頁の残り)
    elseif fill == "demo" then
      wrap, width, height = wrap .. " iframe-demo", nil, nil      -- 大きさは CSS (頁の残りに縦横比を保って)
    elseif fill then
      io.stderr:write("iframe.lua: unknown fill \"" .. fill .. "\" (canvas | tall | rest | demo)\n")
    elseif height then
      wrap = wrap .. " iframe-sized"                -- 明示した高さは頭打ちにしない
    else
      height = "500px"
    end
    -- 幅を px などで書いた iframe は，箱をその幅に縮めて中央に置く (印刷の札も iframe の幅になる)．
    -- % の幅 (既定 100%) の箱は横いっぱい (iframe.scss)
    if not fill and not tostring(width):match("%%%s*$") then
      wrap = wrap .. " iframe-fixed-width"
    end

    -- 印刷のときの代わりの札 (iframe.scss)．中身は代替テキスト (notes の div は除く)
    local alt = pandoc.Blocks{}
    for _, b in ipairs(el.content) do
      if not (b.t == "Div" and b.classes:includes("notes")) then alt:insert(b) end
    end
    local alt_html = ""
    if #alt > 0 then
      alt_html = pandoc.write(pandoc.Pandoc(alt), "html")
    end
    local file = src:gsub("[?#].*$", ""):match("([^/]+)$") or src
    local title = attr(el, "title")
    local poster = attr(el, "poster")
    local card = table.concat({
      '<div class="iframe-print', (poster and ' iframe-print-has-poster' or ''), '" aria-hidden="true">',
      (poster and ('<img class="iframe-print-poster" src="' .. esc(poster) .. '" alt="">') or ''),
      '<div class="iframe-print-title">', esc(title or "埋め込みのページ"), '</div>',
      (alt_html ~= "" and ('<div class="iframe-print-alt">' .. alt_html .. '</div>')
                       or '<div class="iframe-print-alt iframe-print-default"></div>'),
      '<div class="iframe-print-file">', esc(file), '</div>',
      '</div>'
    })

    -- fill="demo": 箱 (.iframe-wrap) は頁の残りいっぱいの入れ物にし，その中の .iframe-demo-box を縦横比を保って
    -- 入れ物に収まる最大の大きさにする (iframe.scss．札もこの箱に重なる)．縦横比は --ar-w / --ar-h
    local open_box, close_box, wrap_style = "", "", ""
    if fill == "demo" then
      local rw, rh = tostring(attr(el, "ratio", "16/9")):match("^%s*([%d%.]+)%s*[/:]%s*([%d%.]+)%s*$")
      if not rw then
        io.stderr:write("iframe.lua: ratio は \"16/9\" の形で\n"); rw, rh = "16", "9"
      end
      wrap_style = ' style="--ar-w: ' .. rw .. '; --ar-h: ' .. rh .. ';"'
      open_box, close_box = '<div class="iframe-demo-box">', '</div>'
    end

    local html = table.concat({
      '<div class="', wrap, '"', wrap_style, '>',
      open_box,
      '<iframe data-iframe-src="', esc(src), '"',   -- src= と書かないのが要点
      opt("width",     width),
      opt("height",    height),
      opt("title",     attr(el, "title",  "embedded page")),
      opt("sandbox",   attr(el, "sandbox")),
      opt("allow",     attr(el, "allow")),
      opt("scrolling", attr(el, "scrolling")),
      (truthy(attr(el, "steps")) and ' data-oxq-steps' or ''),
      ' allowfullscreen></iframe>',
      card,
      close_box,
      '</div>'
    })
    return pandoc.RawBlock("html", html)
  else
    -- PDF などでは中身（代替テキスト）＋リンクを残す
    local out = el.content
    table.insert(out, pandoc.Para{
      pandoc.Str("→ "), pandoc.Link(pandoc.Str(src), src)})
    return out
  end
end
