# frozen_string_literal: true
# encoding: utf-8
# サイトを dist/ に書き出す。標準ライブラリだけで動く（Ruby 2.6 以上）。
#   ruby scripts/build.rb
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require "json"
require "erb"
require "fileutils"
require "cgi"
require "time"
require_relative "art"
require_relative "md"

ROOT = File.expand_path("..", __dir__)
DIST = File.join(ROOT, "dist")
CFG = JSON.parse(File.read(File.join(ROOT, "config.json")))
BASE = (ENV["BASE_PATH"] || CFG["base_path"] || "").sub(%r{/\z}, "")
SITE_URL = (ENV["SITE_URL"].to_s.empty? ? CFG["site_url"] : ENV["SITE_URL"]).sub(%r{/\z}, "")
VERSION = Time.now.strftime("%Y%m%d%H%M")
NOW = Time.now

def h(s)
  CGI.escapeHTML(s.to_s)
end

def abs_url(path)
  SITE_URL + BASE + path
end

def tel
  CFG["phone"].delete("-")
end

# ---------- 記事のカテゴリ（トピックのまとまり＝検索のテーマ） ----------
CATEGORIES = [
  { slug: "shigoto", name: "仕事を知る", desc: "軽天・内装下地とはどんな仕事か。材料、道具、工程、一日の流れまで、はじめての人にもわかるように解説します。" },
  { slug: "aruaru", name: "現場あるある", desc: "職人なら思わずうなずく、内装現場のあるある。笑いながら、現場の空気を感じてください。" },
  { slug: "career", name: "はたらき方", desc: "未経験からのスタート、資格、職長、独立。職人としてのキャリアと働き方を考える記事です。" },
  { slug: "gijutsu", name: "現場の知識", desc: "LGS天井下地・間仕切下地の施工手順、安全、改修工事。現場で役立つ知識をまとめています。" },
  { slug: "miyagi", name: "仙台・宮城", desc: "仙台・宮城で職人として働くこと、地元の現場のこと。" },
  { slug: "client", name: "発注者さまへ", desc: "ゼネコン・工務店・施主のみなさまへ。内装下地工事の見積り、工期、業者選びのポイント。" }
].freeze
CAT_BY_NAME = CATEGORIES.map { |c| [c[:name], c] }.to_h

THEME_VARS = {
  "steel" => "--a-tone:#c8702a;--a-soft:#f3e3d1;--a-ac:#c8702a;--a-on:#fff",
  "copper" => "--a-tone:#a3561b;--a-soft:#f3e3d1;--a-ac:#fff;--a-on:#a3561b",
  "blueprint" => "--a-tone:#2c5d8a;--a-soft:#dbe7f2;--a-ac:#e8b04a;--a-on:#121c27",
  "paper" => "--a-tone:#c8702a;--a-soft:#f3e3d1;--a-ac:#121c27;--a-on:#fff",
  "summer" => "--a-tone:#d9822b;--a-soft:#fde3bf;--a-ac:#f0a23a;--a-on:#121c27",
  "winter" => "--a-tone:#3c6a92;--a-soft:#dde8f2;--a-ac:#ffffff;--a-on:#24364a",
  "night" => "--a-tone:#c8702a;--a-soft:#f3e3d1;--a-ac:#d98a42;--a-on:#fff",
  "safety" => "--a-tone:#b38700;--a-soft:#fbefb8;--a-ac:#f2c230;--a-on:#121c27"
}.freeze

# ---------- トップの図版 ----------
def hero_art
  vx = 560; vy = 470
  out = +%(<svg class="art" viewBox="0 0 900 900" aria-hidden="true" fill="none">)
  d = 0.0
  (-8..8).each do |i|
    out << %(<line class="draw" style="--d:#{(d += 0.04).round(2)}s" x1="#{vx}" y1="#{vy}" x2="#{vx + i * 150}" y2="-40" stroke="#8a98a8" stroke-opacity=".5" stroke-width="1.2"/>)
  end
  [10, 24, 46, 80, 132, 210, 330].each_with_index do |dy, i|
    out << %(<line class="draw" style="--d:#{(0.5 + i * 0.12).round(2)}s" x1="-20" y1="#{vy - dy}" x2="920" y2="#{vy - dy}" stroke="#{i.even? ? '#c8702a' : '#121c27'}" stroke-opacity="#{i.even? ? 1 : 0.55}" stroke-width="#{(1.2 + i * 0.55).round(1)}"/>)
  end
  (-6..6).each { |i| out << %(<line class="draw" style="--d:#{(1 + (i + 6) * 0.05).round(2)}s" x1="#{vx}" y1="#{vy + 8}" x2="#{vx + i * 170}" y2="960" stroke="#121c27" stroke-opacity=".16" stroke-width="1"/>) }
  [[300, 0.22], [440, 0.3], [680, 0.3], [820, 0.22]].each_with_index do |(x, op), i|
    out << %(<rect class="pop" style="--d:#{1.6 + i * 0.1}s" x="#{x}" y="#{vy + 40}" width="14" height="420" fill="#121c27" fill-opacity="#{op}"/>)
  end
  out << %(<circle class="pop" style="--d:2.2s" cx="#{vx}" cy="#{vy}" r="6" fill="#c8702a"/><circle class="pop" style="--d:2.3s" cx="#{vx}" cy="#{vy}" r="22" stroke="#c8702a" stroke-width="1.2"/>)
  out << %(<text class="pop" style="--d:2.4s" x="#{vx + 34}" y="#{vy - 14}" fill="#647182" font-family="Barlow Condensed,sans-serif" font-size="14" letter-spacing="3">LEVEL ±0</text></svg>)
  out
end

# 「何もない空間に部屋が立ち上がるまで」の5段階の図
def story_svg
  s = +%(<svg viewBox="0 0 600 600" aria-hidden="true" fill="none">)
  s << %(<g stroke="#8a98a8" stroke-opacity=".35" stroke-width="1.2"><rect x="150" y="150" width="300" height="250"/><line x1="0" y1="0" x2="150" y2="150"/><line x1="600" y1="0" x2="450" y2="150"/><line x1="0" y1="600" x2="150" y2="400"/><line x1="600" y1="600" x2="450" y2="400"/></g>)
  # 1 墨出し
  s << %(<g class="layer on" data-step="0" stroke="#c8702a" stroke-width="2" stroke-dasharray="8 6"><line x1="250" y1="400" x2="110" y2="600"/><line x1="40" y1="520" x2="560" y2="520"/><line x1="380" y1="400" x2="470" y2="600"/></g>)
  # 2 吊りボルト
  bolts = +""
  [[30, 0.2], [80, 0.47], [125, 0.78]].each do |y, k|
    xs = (0..5).map { |i| 300 + (i - 2.5) * (540 - 330 * k) / 5.0 }
    xs.each { |x| bolts << %(<line x1="#{x.round}" y1="#{y - 22}" x2="#{x.round}" y2="#{y + 10}"/><circle cx="#{x.round}" cy="#{y + 10}" r="3" fill="#e9e4da" stroke="none"/>) }
  end
  s << %(<g class="layer" data-step="1" stroke="#e9e4da" stroke-width="2">#{bolts}</g>)
  # 3 野縁受け・野縁
  grid = +""
  [44, 92, 138].each { |y| grid << %(<line x1="#{(y * 1.0).round}" y1="#{y}" x2="#{600 - y}" y2="#{y}" stroke="#c8702a" stroke-width="3"/>) }
  (-4..4).each { |i| grid << %(<line x1="#{300 + i * 20}" y1="150" x2="#{300 + i * 75}" y2="0" stroke="#e9e4da" stroke-width="1.5" stroke-opacity=".8"/>) }
  s << %(<g class="layer" data-step="2">#{grid}</g>)
  # 4 ランナー・スタッド
  studs = +%(<line x1="250" y1="400" x2="110" y2="600" stroke="#e9e4da" stroke-width="5"/><line x1="250" y1="150" x2="110" y2="-20" stroke="#e9e4da" stroke-width="5"/>)
  6.times do |i|
    k = i / 5.0; x = 250 - 140 * k; yb = 400 + 200 * k; yt = 150 - 170 * k
    studs << %(<line x1="#{x.round}" y1="#{yb.round}" x2="#{x.round}" y2="#{yt.round}" stroke="#8a98a8" stroke-width="#{(5 + 5 * k).round}"/>)
  end
  studs << %(<rect x="168" y="250" width="30" height="230" stroke="#c8702a" stroke-width="2" stroke-dasharray="6 5"/>)
  s << %(<g class="layer" data-step="3">#{studs}</g>)
  # 5 完成
  s << %(<g class="layer" data-step="4"><path d="M250 150 L250 400 L110 600 L110 -20 Z" fill="#c8702a" fill-opacity=".28"/><path d="M150 150 L450 150 L600 0 L0 0 Z" fill="#e9e4da" fill-opacity=".12"/><text x="330" y="300" fill="#fff" font-family="Zen Kaku Gothic New,sans-serif" font-weight="900" font-size="44">完成へ</text></g>)
  s << "</svg>"
end

# ---------- 記事 ----------
def load_articles
  Dir[File.join(ROOT, "content/articles/*.md")].reject { |f| File.basename(f).start_with?("_") }.map do |f|
    a = MD.parse(File.read(f), BASE)
    a["slug"] ||= File.basename(f, ".md")
    a["cat"] = CAT_BY_NAME[a["category"]] || CATEGORIES.first
    a["theme"] = THEME_VARS.key?(a["theme"]) ? a["theme"] : "steel"
    a
  end.select { |a| a["status"] != "draft" && Time.parse(a["published_at"]) <= NOW }
    .sort_by { |a| a["published_at"] }.reverse
end

def date_ja(iso)
  Time.parse(iso).strftime("%Y.%m.%d")
end

def read_min(a)
  [(a["plain_length"] / 550.0).ceil, 1].max
end

def cover(a, w: 1200, hh: 630)
  Art.svg(a["motif"] || "grid", a["theme"], a["slug"], w: w, h: hh)
end

def post_card(a)
  <<~HTML
    <a class="post-card reveal" href="#{BASE}/articles/#{a['slug']}/">
      <div class="thumb">#{cover(a)}<span class="cat">#{h(a['category'])}</span></div>
      <div class="body"><h3>#{h(a['title'])}</h3><div class="meta"><time datetime="#{a['published_at'][0, 10]}">#{date_ja(a['published_at'])}</time><span>#{read_min(a)} MIN READ</span></div></div>
    </a>
  HTML
end

def post_cards(list)
  return %(<p style="color:var(--muted)">記事は準備中です。</p>) if list.empty?
  %(<div class="post-list" data-stagger>#{list.map { |a| post_card(a) }.join}</div>)
end

def faq_html(items)
  items.map { |f| %(<details><summary>#{h(f['q'])}</summary><div class="a">#{h(f['a'])}</div></details>) }.join("\n")
end

def recruit_band
  <<~HTML
    <section><div class="wrap"><div class="dual reveal">
      <a href="#{BASE}/contact/"><div><span class="en">For Clients</span><h3>施工のご相談・<br>お見積り</h3><p>軽鉄天井下地・間仕切下地の工事について、お気軽にご相談ください。</p></div><span class="go">→</span></a>
      <a href="#{BASE}/recruit/"><div><span class="en">Recruit</span><h3>一緒に働く仲間を<br>募集しています</h3><p>未経験歓迎。まずは現場見学・話を聞くだけでもOKです。</p></div><span class="go">→</span></a>
    </div></div></section>
  HTML
end

def page_head(en, title, lead, crumbs)
  trail = ([%(<a href="#{BASE}/">ホーム</a>)] + crumbs).join("<i>/</i>")
  %(<div class="page-head"><div class="ghost" aria-hidden="true">#{h(en)}</div><div class="wrap"><p class="crumbs">#{trail}</p><span class="kicker">#{h(en)}</span><h1>#{title}</h1>#{lead ? "<p>#{lead}</p>" : ''}</div></div>)
end

# ---------- 構造化データ ----------
def ld(obj)
  JSON.generate({ "@context" => "https://schema.org" }.merge(obj)).gsub("</", "<\\/")
end

def org_ld
  {
    "@type" => "GeneralContractor", "@id" => abs_url("/#org"), "name" => CFG["site_name"], "url" => abs_url("/"),
    "telephone" => CFG["phone"], "foundingDate" => CFG["founded"],
    "address" => { "@type" => "PostalAddress", "postalCode" => CFG["postal_code"], "addressRegion" => CFG["region"],
                   "addressLocality" => CFG["locality"], "streetAddress" => CFG["street"], "addressCountry" => "JP" },
    "areaServed" => "宮城県", "knowsAbout" => ["軽量鉄骨天井下地", "間仕切下地", "内装仕上工事", "LGS"]
  }
end

def jobposting_ld
  job = JSON.parse(File.read(File.join(ROOT, "content/job.json")))
  return nil unless job["salary_min"]
  {
    "@type" => "JobPosting", "title" => job["title"], "description" => job["description_html"],
    "datePosted" => job["date_posted"], "validThrough" => job["valid_through"], "employmentType" => job["employment_type"],
    "hiringOrganization" => { "@type" => "Organization", "name" => CFG["site_name"], "sameAs" => abs_url("/") },
    "jobLocation" => { "@type" => "Place", "address" => org_ld["address"] },
    "baseSalary" => { "@type" => "MonetaryAmount", "currency" => "JPY",
                      "value" => { "@type" => "QuantitativeValue", "minValue" => job["salary_min"], "maxValue" => job["salary_max"], "unitText" => job["salary_unit"] } },
    "experienceRequirements" => "未経験可", "directApply" => true
  }
end

def faq_ld(items)
  { "@type" => "FAQPage", "mainEntity" => items.map { |f| { "@type" => "Question", "name" => f["q"], "acceptedAnswer" => { "@type" => "Answer", "text" => f["a"] } } } }
end

def breadcrumb_ld(trail)
  { "@type" => "BreadcrumbList", "itemListElement" => trail.each_with_index.map { |(name, path), i| { "@type" => "ListItem", "position" => i + 1, "name" => name, "item" => abs_url(path) } } }
end

def itemlist_ld(list)
  { "@type" => "ItemList", "itemListElement" => list.each_with_index.map { |a, i| { "@type" => "ListItem", "position" => i + 1, "url" => abs_url("/articles/#{a['slug']}/") } } }
end

# ---------- 出力 ----------
LAYOUT = ERB.new(File.read(File.join(ROOT, "src/layout.erb")), trim_mode: "<>")

def render(page)
  cfg = CFG
  b = BASE
  ver = VERSION
  categories = CATEGORIES
  page[:full_title] = page[:title].to_s.empty? ? "#{CFG['site_name']}｜#{CFG['tagline']}" : "#{page[:title]}｜#{CFG['site_name']}"
  page[:url] = abs_url(page[:path])
  page[:jsonld] = page[:jsonld].compact.map { |o| ld(o) }
  LAYOUT.result(binding)
end

# ---- 日本語の見出しを「文節」で改行させる ----
# Safari は word-break:auto-phrase に未対応のため、ビルド時に改行してよい位置へ <wbr> を入れ、
# CSS の word-break:keep-all と組み合わせて、単語の途中で折り返さないようにする。
HIRA = /\p{Hiragana}|ー/
HEAD = /[\p{Han}\p{Katakana}A-Za-z0-9０-９「『（【〈"]/
NOBREAK_PREFIX = %w[お ご].freeze
PARTICLES = %w[の は が を に で と も へ や].freeze
def phrase_text(t)
  chars = t.chars
  out = +""
  seg_len = 0
  chars.each_with_index do |c, i|
    nxt = chars[i + 1]
    out << c
    seg_len += 1
    next unless nxt
    brk = false
    brk = true if "、。，．！？!?」』）】〉・…｜|".include?(c) && !"、。」』）】〉！？!?".include?(nxt)
    if c.match?(HIRA) && nxt.match?(HEAD)
      run = 0
      k = i
      while k >= 0 && chars[k].match?(HIRA)
        run += 1
        k -= 1
      end
      particle = PARTICLES.include?(c)
      start_prefix = seg_len == 1 && NOBREAK_PREFIX.include?(c)
      brk = true if (particle || run >= 2) && !start_prefix
    end
    if brk && seg_len >= 2
      out << "<wbr>"
      seg_len = 0
    end
  end
  out
end

PHRASE_TAGS = /(<(h1|h2|h3|h4|blockquote)\b[^>]*>)(.*?)(<\/\2>)/m
def phrase_html(html)
  html.gsub(PHRASE_TAGS) do
    open, _tag, inner, close = $1, $2, $3, $4
    inner2 = inner.split(/(<[^>]+>)/).map { |part| part.start_with?("<") ? part : phrase_text(part) }.join
    open + inner2 + close
  end
end

def write(path, html)
  out = File.join(DIST, path, "index.html")
  FileUtils.mkdir_p(File.dirname(out))
  head, body = html.split("<body", 2)
  html = body ? head + "<body" + phrase_html(body) : html
  File.write(out, html)
end

FileUtils.rm_rf(DIST)
FileUtils.mkdir_p(DIST)
FileUtils.cp_r(File.join(ROOT, "src/assets"), DIST)

articles = load_articles
recruit_faq = JSON.parse(File.read(File.join(ROOT, "content/recruit_faq.json")))
urls = []

tokens = {
  "{{base}}" => BASE, "{{phone}}" => CFG["phone"], "{{tel}}" => tel, "{{form_endpoint}}" => h(CFG["form_endpoint"]),
  "{{latest_articles}}" => post_cards(articles.first(6)), "{{faq_recruit}}" => faq_html(recruit_faq),
  "{{recruit_band}}" => recruit_band, "{{hero_art}}" => hero_art, "{{story_svg}}" => story_svg
}

Dir[File.join(ROOT, "src/pages/*.html")].each do |file|
  src = File.read(file)
  meta = JSON.parse(src[/<!--meta (.*?) -->/m, 1])
  body = src.sub(/<!--meta .*? -->\n?/m, "")
  body = body.gsub(/\{\{art:(\w+):(\w+):([\w-]+)\}\}/) { Art.svg(Regexp.last_match(1), Regexp.last_match(2), Regexp.last_match(3)) }
  body = body.gsub(/\{\{page_head:(.*?)\}\}/) { en, title, lead = Regexp.last_match(1).split("|"); page_head(en, title, lead, [h(meta["title"].to_s.split("｜").first)]) }
  tokens.each { |k, v| body = body.gsub(k) { v } }
  name = meta["title"].to_s.split("｜").first
  jsonld = meta["jsonld"].map do |key|
    case key
    when "organization" then org_ld
    when "website" then { "@type" => "WebSite", "name" => CFG["site_name"], "url" => abs_url("/") }
    when "jobposting" then jobposting_ld
    when "faq:recruit" then faq_ld(recruit_faq)
    when "breadcrumb" then breadcrumb_ld([["ホーム", "/"], [name, meta["path"]]])
    end
  end
  write(meta["path"], render({ path: meta["path"], title: meta["title"], description: meta["description"], current: meta["current"], body: body, jsonld: jsonld }))
  urls << [meta["path"], nil]
end

# 記事一覧・カテゴリ一覧
def filters_html(current, articles)
  all = %(<a href="#{BASE}/articles/"#{current.nil? ? ' aria-current="page"' : ''}>すべて<small>#{articles.size}</small></a>)
  all + CATEGORIES.map do |c|
    n = articles.count { |a| a["cat"] == c }
    %(<a href="#{BASE}/articles/#{c[:slug]}/"#{current == c ? ' aria-current="page"' : ''}>#{h(c[:name])}<small>#{n}</small></a>)
  end.join
end

PER_PAGE = 6

def page_path(base, n)
  n == 1 ? base : "#{base}page/#{n}/"
end

# 1 … 4 [5] 6 … 9 の形。少ないときは全部出す
def page_window(cur, total)
  return (1..total).to_a if total <= 7
  core = if cur <= 3 then (1..4).to_a elsif cur >= total - 2 then ((total - 3)..total).to_a else [cur - 1, cur, cur + 1] end
  nums = ([1, total] + core).select { |n| n.between?(1, total) }.uniq.sort
  nums.each_with_object([]) { |n, out| out << :gap if out.any? && n - (out.last == :gap ? out[-2] : out.last) > 1; out << n }
end

def pager_html(base, cur, total)
  return "" if total <= 1
  two = ->(n) { format("%02d", n) }
  prev = cur > 1 ? %(<a class="pg-arrow prev" href="#{BASE}#{page_path(base, cur - 1)}" rel="prev" aria-label="前のページ"><span>←</span><b>PREV</b></a>) : %(<span class="pg-arrow prev off" aria-hidden="true"><span>←</span><b>PREV</b></span>)
  nxt = cur < total ? %(<a class="pg-arrow next" href="#{BASE}#{page_path(base, cur + 1)}" rel="next" aria-label="次のページ"><b>NEXT</b><span>→</span></a>) : %(<span class="pg-arrow next off" aria-hidden="true"><b>NEXT</b><span>→</span></span>)
  nums = page_window(cur, total).map do |n|
    next %(<li class="gap" aria-hidden="true">…</li>) if n == :gap
    n == cur ? %(<li><span class="pg-num on" aria-current="page">#{two.(n)}</span></li>) : %(<li><a class="pg-num" href="#{BASE}#{page_path(base, n)}" aria-label="#{n}ページ目">#{two.(n)}</a></li>)
  end.join
  %(<nav class="pager reveal" aria-label="ページ送り" style="--pg:#{(cur.to_f / total).round(3)}"><div class="pg-meta"><span>PAGE</span><b>#{two.(cur)}</b><i>/</i><span>#{two.(total)}</span></div><div class="pg-bar"><i></i></div><div class="pg-row">#{prev}<ol>#{nums}</ol>#{nxt}</div></nav>)
end

def paged_list(list, cur)
  return %(<p style="color:var(--muted)">記事は準備中です。</p>) if list.empty?
  cls = cur == 1 && list.size >= 4 ? "post-list lead" : "post-list"
  %(<div class="#{cls}" data-stagger>#{list.map { |a| post_card(a) }.join}</div>)
end

# base: "/articles/" または "/articles/<cat>/"
def write_paged(base, list, head_html, filters, title, desc, crumbs_ld, urls)
  total = [(list.size.to_f / PER_PAGE).ceil, 1].max
  (1..total).each do |n|
    items = list.slice((n - 1) * PER_PAGE, PER_PAGE) || []
    path = page_path(base, n)
    body = head_html + %(<section style="padding-top:24px"><div class="wrap"><nav class="filters" aria-label="カテゴリ">#{filters}</nav>#{paged_list(items, n)}#{pager_html(base, n, total)}</div></section>#{recruit_band})
    t = n == 1 ? title : "#{title}（#{n}ページ目）"
    ld = crumbs_ld + (n == 1 ? [] : [[ "#{n}ページ目", path ]])
    write(path, render({ path: path, title: t, description: desc, current: "articles", body: body, jsonld: [breadcrumb_ld(ld), itemlist_ld(items)] }))
    urls << [path, items.first&.dig("updated_at")]
  end
end

index_head = page_head("Column", "現場コラム", "内装の仕事、軽天職人の働き方、現場のあるある、発注者さま向けの知識まで。仙台の内装会社が、建物の内側のことをお届けします。", ["現場コラム"])
write_paged("/articles/", articles, index_head, filters_html(nil, articles), "現場コラム｜内装・軽天の仕事と現場のこと",
            "軽天（軽量鉄骨下地）を中心に、内装工事の仕事内容、職人の働き方、現場あるある、発注者向けの知識を仙台の内装会社・玉井建工が発信するコラムです。",
            [["ホーム", "/"], ["現場コラム", "/articles/"]], urls)

CATEGORIES.each do |c|
  list = articles.select { |a| a["cat"] == c }
  head = page_head("Column / #{c[:slug]}", h(c[:name]), h(c[:desc]), [%(<a href="#{BASE}/articles/">現場コラム</a>), h(c[:name])])
  base = "/articles/#{c[:slug]}/"
  write_paged(base, list, head, filters_html(c, articles), "#{c[:name]}｜現場コラム", c[:desc],
              [["ホーム", "/"], ["現場コラム", "/articles/"], [c[:name], base]], urls)
end

# 各記事
articles.each_with_index do |a, idx|
  path = "/articles/#{a['slug']}/"
  client = a["cat"][:slug] == "client"
  sections = a["sections"].each_with_index.map { |s, i| %(<h2 id="s#{i + 1}"><span class="no">#{format('%02d', i + 1)}</span><span>#{h(s['heading'])}</span></h2>\n#{s['html']}) }.join("\n")
  toc = a["sections"].each_with_index.map { |s, i| %(<li><a href="#s#{i + 1}">#{h(s['heading'])}</a></li>) }.join
  faq = a["faq"].empty? ? "" : %(<div class="a-faq"><h2 id="faq"><span>よくある質問</span></h2><div class="faq">#{faq_html(a['faq'])}</div></div>)
  same = articles.select { |x| x["cat"] == a["cat"] && x["slug"] != a["slug"] }
  related = (same.first(3) + articles.reject { |x| x["slug"] == a["slug"] || same.include?(x) }.first(3)).first(3)
  newer = idx.positive? ? articles[idx - 1] : nil
  older = articles[idx + 1]
  cta = if client
          %(<div class="a-end client"><div><h2>内装下地工事のご相談はお気軽に</h2><p>仙台・宮城の軽鉄天井下地・間仕切下地工事。図面をお送りいただければお見積りいたします。</p></div><a class="btn btn-light" href="#{BASE}/contact/">お問い合わせ<span class="arrow">→</span></a></div>)
        else
          %(<div class="a-end"><div><h2>軽天の仕事、はじめてみませんか？</h2><p>玉井建工は未経験から職人を目指す仲間を募集中。現場見学・話を聞くだけでもOKです。</p></div><a class="btn btn-accent" href="#{BASE}/recruit/">採用情報を見る<span class="arrow">→</span></a></div>)
        end
  side_cta = if client
               %(<div class="side-cta client"><b>施工のご相談・お見積り</b><p>軽鉄天井下地・間仕切下地の工事を承ります。</p><a class="btn btn-light btn-sm" href="#{BASE}/contact/">お問い合わせ →</a></div>)
             else
               %(<div class="side-cta"><b>未経験から、軽天職人へ。</b><p>玉井建工では一緒に働く仲間を募集中。見学だけでもOK。</p><a class="btn btn-accent btn-sm" href="#{BASE}/recruit/">採用情報を見る →</a></div>)
             end
  share_url = CGI.escape(abs_url(path))
  share_text = CGI.escape(a["title"])
  light = a["theme"] == "paper"
  body = <<~HTML
    <div class="a-hero#{light ? ' light' : ''}">
      <div class="cover">#{cover(a, w: 1600, hh: 840)}</div>
      <div class="wrap">
        <p class="crumbs"><a href="#{BASE}/">ホーム</a><i>/</i><a href="#{BASE}/articles/">現場コラム</a><i>/</i><a href="#{BASE}/articles/#{a['cat'][:slug]}/">#{h(a['category'])}</a></p>
        <span class="kick"><b>#{h(a['category'])}</b>#{h(a['kicker'] || 'COLUMN')}</span>
        <h1>#{h(a['title'])}</h1>
        <div class="meta"><time datetime="#{a['published_at'][0, 10]}">#{date_ja(a['published_at'])}</time><span>#{read_min(a)} MIN READ</span><span>BY TAMAI KENKO</span></div>
      </div>
    </div>
    <div class="wrap a-layout">
      <article class="a-body">
        <p class="lead">#{h(a['lead'])}</p>
        #{sections}
        #{faq}
        #{cta}
        <div class="a-cluster"><b>#{h(a["category"])} の記事をもっと読む</b><ul>#{same.first(6).map { |x| %(<li><a href="#{BASE}/articles/#{x['slug']}/">#{h(x['title'])}</a></li>) }.join}</ul></div>
        <nav class="a-nav" aria-label="前後の記事">#{older ? %(<a href="#{BASE}/articles/#{older['slug']}/"><small>← PREV</small>#{h(older['title'])}</a>) : '<span></span>'}#{newer ? %(<a class="next" href="#{BASE}/articles/#{newer['slug']}/"><small>NEXT →</small>#{h(newer['title'])}</a>) : ''}</nav>
      </article>
      <aside class="a-side">
        <nav class="toc" aria-label="目次"><b>CONTENTS</b><ol>#{toc}</ol></nav>
        #{side_cta}
        <div class="share"><a href="https://x.com/intent/post?url=#{share_url}&amp;text=#{share_text}" target="_blank" rel="noopener">X</a><a href="https://social-plugins.line.me/lineit/share?url=#{share_url}" target="_blank" rel="noopener">LINE</a><a href="https://www.facebook.com/sharer/sharer.php?u=#{share_url}" target="_blank" rel="noopener">Facebook</a></div>
      </aside>
    </div>
    <section class="white"><div class="wrap"><div class="sec-head-row"><div><div class="sec-label"><b>+</b>RELATED</div><h2 class="sec-title">あわせて読みたい</h2></div><a class="link-arrow" href="#{BASE}/articles/">すべての記事 →</a></div>#{post_cards(related)}</div></section>
  HTML
  jsonld = [
    { "@type" => "BlogPosting", "headline" => a["title"], "description" => a["description"], "datePublished" => a["published_at"],
      "dateModified" => a["updated_at"] || a["published_at"], "mainEntityOfPage" => abs_url(path), "articleSection" => a["category"],
      "keywords" => a["keyword"], "inLanguage" => "ja",
      "author" => { "@type" => "Organization", "name" => CFG["site_name"], "url" => abs_url("/") },
      "publisher" => { "@type" => "Organization", "name" => CFG["site_name"], "@id" => abs_url("/#org") } },
    breadcrumb_ld([["ホーム", "/"], ["現場コラム", "/articles/"], [a["category"], "/articles/#{a['cat'][:slug]}/"], [a["title"], path]]),
    a["faq"].empty? ? nil : faq_ld(a["faq"])
  ]
  write(path, render({ path: path, title: a["title"], description: a["description"], current: "articles", body: body, jsonld: jsonld, og_type: "article", progress: true, body_style: THEME_VARS[a["theme"]] }))
  urls << [path, a["updated_at"] || a["published_at"]]
end

# サイトマップ・RSS・robots・favicon
today = NOW.strftime("%Y-%m-%d")
sitemap = %(<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n) +
          urls.map { |p, d| "  <url><loc>#{abs_url(p)}</loc><lastmod>#{(d || today)[0, 10]}</lastmod></url>" }.join("\n") + "\n</urlset>\n"
File.write(File.join(DIST, "sitemap.xml"), sitemap)
rss_items = articles.first(30).map do |a|
  "<item><title>#{h(a['title'])}</title><link>#{abs_url("/articles/#{a['slug']}/")}</link><guid>#{abs_url("/articles/#{a['slug']}/")}</guid><pubDate>#{Time.parse(a['published_at']).rfc2822}</pubDate><category>#{h(a['category'])}</category><description>#{h(a['description'])}</description></item>"
end.join
FileUtils.mkdir_p(File.join(DIST, "articles"))
File.write(File.join(DIST, "articles/feed.xml"), %(<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel><title>現場コラム｜#{h(CFG['site_name'])}</title><link>#{abs_url('/articles/')}</link><description>仙台の内装会社・玉井建工の現場コラム</description><language>ja</language>#{rss_items}</channel></rss>\n))
File.write(File.join(DIST, "robots.txt"), "User-agent: *\nAllow: /\nSitemap: #{abs_url('/sitemap.xml')}\n")
File.write(File.join(DIST, "assets/favicon.svg"), %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><rect width="40" height="40" rx="10" fill="#121c27"/><path d="M9 11h22M20 11v19M13 30h14" stroke="#c8702a" stroke-width="3.4" stroke-linecap="round"/></svg>))
File.write(File.join(DIST, ".nojekyll"), "")
File.write(File.join(DIST, "CNAME"), CFG["custom_domain"]) if CFG["custom_domain"].to_s != ""

puts "built #{urls.size} pages (#{articles.size} articles) -> dist/"

# ---- 内部リンクの切れチェック（dist 内の href を実ファイルと照合） ----
broken = []
Dir[File.join(DIST, "**", "*.html")].each do |f|
  File.read(f).scan(/href="([^"#?]+)/).flatten.uniq.each do |href|
    next if href =~ %r{\A(https?:|mailto:|tel:|//)}
    rel = BASE.empty? ? href : href.sub(/\A#{Regexp.escape(BASE)}/, "")
    next unless rel.start_with?("/")
    target = File.join(DIST, rel)
    target = File.join(target, "index.html") if rel.end_with?("/")
    broken << "#{f.sub(DIST + '/', '')} -> #{href}" unless File.exist?(target)
  end
end
if broken.empty?
  puts "links ok"
else
  warn "BROKEN LINKS (#{broken.size}):"
  broken.uniq.first(50).each { |b| warn "  " + b }
  exit 1 if ENV["STRICT_LINKS"]
end
