# frozen_string_literal: true
# encoding: utf-8
# キーワード一覧（content/keywords.json）の次の1件から、現場コラムを1本書いて
# content/articles/<slug>.md に保存する。デザイン（色・絵柄）も記事の中身に合わせて AI が選ぶ。
#   ANTHROPIC_API_KEY=... ruby scripts/generate_article.rb            # 1本書いて公開状態で保存
#   PUBLISH_MODE=review ruby scripts/generate_article.rb             # 下書き（status: draft）で保存
#   ruby scripts/generate_article.rb --dry-run                        # APIを呼ばず、送るプロンプトだけ表示
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require "json"
require "time"
$LOAD_PATH << __dir__
require "md"

ROOT = File.expand_path("..", __dir__)
CFG = JSON.parse(File.read(File.join(ROOT, "config.json")))
KW_PATH = File.join(ROOT, "content/keywords.json")
ARTICLES_DIR = File.join(ROOT, "content/articles")
MODEL = ENV.fetch("CLAUDE_MODEL", "claude-opus-5-5")
DRY_RUN = ARGV.include?("--dry-run")

CATEGORIES = %w[仕事を知る 現場あるある はたらき方 現場の知識 仙台・宮城 発注者さまへ].freeze
THEMES = %w[steel copper blueprint paper summer winter night safety].freeze
MOTIFS = %w[grid studs tools blueprint steps snow sun helmet chat map document people].freeze

keywords = JSON.parse(File.read(KW_PATH))
item = keywords["queue"].find { |k| !k["done"] }
abort "キーワードがすべて記事になりました。content/keywords.json に追加してください。" unless item

def front(path)
  src = File.read(path)
  fm = src[/\A---\n(.*?)\n---/m, 1].to_s
  fm.lines.each_with_object({}) { |l, h| k, v = l.split(":", 2); h[k.strip] = v.to_s.strip if v }
end

existing = Dir[File.join(ARTICLES_DIR, "*.md")].reject { |f| File.basename(f).start_with?("_") }.map { |f| front(f) }
existing_list = existing.map { |a| "- 「#{a['title']}」 /articles/#{a['slug']}/ （#{a['category']}）" }.join("\n")
sample = File.read(File.join(ARTICLES_DIR, "keiten-kitsui.md")) rescue ""

SYSTEM = <<~TXT
  あなたは、宮城県仙台市の内装仕上工事会社「#{CFG['site_name']}」の会社ホームページにある「現場コラム」の編集者です。
  サイトは採用専用ではなく、採用情報が載っている会社のホームページです。コラムの目的は、内装・軽天に関わる幅広い人（求職者、異業種からの転職希望者、進路を考える高校生と保護者、現場で働く職人、発注者）に検索やSNSから読んでもらい、会社を知ってもらうこと。そして求職者には採用ページ（/recruit/）、発注者にはお問い合わせ（/contact/）へ自然につなげることです。

  会社について確かな事実（これ以外の会社の事実は書かない）:
  - 社名: #{CFG['site_name']}／所在地: #{CFG['address']}
  - 設立: 1976年11月29日（2026年に創業50年）
  - 事業: 内装仕上工事業。軽鉄天井下地・間仕切下地の設計・施工・販売
  - 建設業許可: #{CFG['license']}
  - 未経験者を歓迎し、現場見学や「話を聞くだけ」の申し込みも受け付けている

  守ること:
  1. 会社の給与・休日・人数・施工実績・取引先・社員の声など、上にない事実は作らない。「職人の声」は一般的な職人の気持ちとして書き、特定の社員の発言のように書かない。
  2. 統計・年収・金額・割合などの数字は、出典が明確で広く知られたもの以外は書かない。法令・規格・施工の数値は「一般的な目安」とし、「図面・仕様書を優先」と添える。
  3. 専門用語にはひとことで説明を添える。です・ます調。誇張や他社を下げる表現はしない。
  4. 検索キーワードの意図にまっすぐ答える。最初の段落（リード）で記事で分かることを示す。
  5. 「あるある」系は共感されて人に教えたくなる具体さで。知識系は表や手順で分かりやすく。
  6. 本文中に既存記事への内部リンクを2〜4個入れる（下の一覧のURLだけを使う）。最後は求職者向けなら /recruit/、発注者向けなら /contact/ へつなげる。
  7. 本文は合計2,500〜4,000字程度。H2見出しは4〜7個。最後に「## よくある質問」を置き、Q./A. を2〜3組。

  書式（このサイト独自のMarkdown。これ以外の記法は使わない）:
  - 先頭に --- で囲んだ front matter: slug, title, description, category, theme, motif, kicker
  - category: #{CATEGORIES.join(' / ')}
  - theme（記事の色。中身に合うもの）: #{THEMES.join(' / ')}  例: 夏=summer, 冬=winter, 安全=safety, 技術=blueprint, 発注者=paper か night
  - motif（表紙の絵柄）: #{MOTIFS.join(' / ')}
  - kicker: 記事の上に出る短い英字（例: HONEST TALK）
  - 本文: ## 見出し、### 小見出し、- 箇条書き、1. 番号、| 表 |、**太字**、[文字](/articles/xxx/)
  - > 一文 … 大きく見せたい一文（1記事に1つ）
  - :::point タイトル … ::: 囲み。種類は point / aruaru / caution / voice / client / memo
  - :::steps の中に「- 手順名 | 説明」（説明の中に | を使わない）… :::
TXT

USER = <<~TXT
  検索キーワード: 「#{item['keyword']}」（読者の種類: #{item['intent']}）

  既存の記事（内部リンク先の候補。同じ内容の記事は書かない）:
  #{existing_list.empty? ? '（なし）' : existing_list}

  書式の見本（この記事と同じ形で、別の内容を書く）:
  #{sample}

  Markdown ファイルの中身だけを返してください（前後に説明文やコードフェンスを付けない）。
  published_at / updated_at / status / keyword は書かなくてよい（こちらで付けます）。
TXT

if DRY_RUN
  puts "=== model: #{MODEL} / keyword: #{item['keyword']} ===", SYSTEM, "---", USER
  exit 0
end

require "anthropic"
client = Anthropic::Client.new # ANTHROPIC_API_KEY を読む

message = client.messages.create(
  model: MODEL.to_sym,
  max_tokens: 16_000,
  output_config: { effort: "high" },
  system: SYSTEM,
  messages: [{ role: "user", content: USER }]
)

if message.stop_reason == :refusal
  warn "記事の生成が断られました。このキーワードを飛ばします。"
  item["done"] = true
  item["skipped"] = "refusal"
  File.write(KW_PATH, JSON.pretty_generate(keywords) + "\n")
  exit 0
end
abort "出力が途中で切れました（max_tokens）。もう一度実行してください。" if message.stop_reason == :max_tokens

text = message.content.select { |b| b.type == :text }.map(&:text).join.strip
text = text.sub(/\A```\w*\n/, "").sub(/\n```\s*\z/, "")
fm_src = text[/\A---\n(.*?)\n---\n/m, 1] or abort "front matter が見つかりませんでした:\n#{text[0, 400]}"
fm = fm_src.lines.each_with_object({}) { |l, h| k, v = l.split(":", 2); h[k.strip] = v.to_s.strip if v }
body = text.sub(/\A---\n.*?\n---\n/m, "")

# ---- 品質チェック（落ちたら公開しない） ----
errors = []
%w[slug title description category theme motif].each { |k| errors << "#{k} がない" if fm[k].to_s.empty? }
errors << "slug の形が不正" unless fm["slug"].to_s.match?(/\A[a-z0-9]+(-[a-z0-9]+)*\z/)
errors << "category が不正（#{fm['category']}）" unless CATEGORIES.include?(fm["category"])
fm["theme"] = "steel" unless THEMES.include?(fm["theme"])
fm["motif"] = "grid" unless MOTIFS.include?(fm["motif"])
parsed = MD.parse("---\n#{fm_src}\n---\n#{body}", "")
errors << "本文が短すぎる（#{parsed['plain_length']}字）" if parsed["plain_length"].to_i < 1800
errors << "見出しが少ない" if parsed["sections"].to_a.size < 3
errors << "採用ページかお問い合わせへのリンクがない" unless body.match?(%r{\]\(/(recruit|contact)/\)})
errors << "禁止タグを含む" if body.match?(/<(script|style|iframe|img)/i)
known = existing.map { |a| a["slug"] }
body.scan(%r{\]\(/articles/([a-z0-9-]+)/\)}).flatten.each { |s| errors << "存在しない記事へのリンク: #{s}" unless known.include?(s) }
abort "品質チェックで止めました: #{errors.join(' / ')}" unless errors.empty?

slug = fm["slug"]
slug = "#{slug}-#{Time.now.strftime('%y%m%d')}" if known.include?(slug)
now = Time.now.getlocal("+09:00").iso8601
status = ENV["PUBLISH_MODE"] == "review" ? "draft" : "published"

out = <<~MD
  ---
  slug: #{slug}
  title: #{fm['title']}
  description: #{fm['description']}
  keyword: #{item['keyword']}
  category: #{fm['category']}
  theme: #{fm['theme']}
  motif: #{fm['motif']}
  kicker: #{fm['kicker'].to_s.empty? ? 'GENBA COLUMN' : fm['kicker']}
  published_at: #{now}
  updated_at: #{now}
  status: #{status}
  generated_by: #{MODEL}
  ---
MD
File.write(File.join(ARTICLES_DIR, "#{slug}.md"), out + body.sub(/\A\n+/, ""))
item["done"] = true
item["slug"] = slug
File.write(KW_PATH, JSON.pretty_generate(keywords) + "\n")
puts "書きました: #{fm['title']} (/articles/#{slug}/) status=#{status}"
