# frozen_string_literal: true
# 記事用の小さなMarkdown。書き方は content/articles/_書き方.md を参照。
require "cgi"

module MD
  BOX_LABELS = {
    "point" => "POINT", "aruaru" => "現場あるある", "caution" => "注意", "voice" => "職人の声",
    "client" => "発注者さまへ", "memo" => "MEMO"
  }.freeze

  module_function

  def esc(s)
    CGI.escapeHTML(s.to_s)
  end

  def inline(s, base = "")
    out = esc(s)
    out = out.gsub(/\*\*(.+?)\*\*/) { "<strong>#{Regexp.last_match(1)}</strong>" }
    out.gsub(/\[([^\]]+)\]\(([^)\s]+)\)/) do
      text, href = Regexp.last_match(1), CGI.unescapeHTML(Regexp.last_match(2))
      href = "#" unless href.start_with?("/", "#", "https://")
      href = base + href if href.start_with?("/")
      ext = href.start_with?("https://") ? ' target="_blank" rel="noopener"' : ""
      %(<a href="#{esc(href)}"#{ext}>#{text}</a>)
    end
  end

  # 本文（行の配列）→ HTML
  def blocks(lines, base)
    html = +""
    i = 0
    while i < lines.size
      l = lines[i]
      if l.strip.empty?
        i += 1
      elsif l.start_with?(":::")
        kind, title = l[3..].strip.split(/\s+/, 2)
        inner = []
        i += 1
        while i < lines.size && lines[i].strip != ":::"
          inner << lines[i]
          i += 1
        end
        i += 1
        if kind == "steps"
          items = inner.select { |x| x.start_with?("- ") }.map do |x|
            t, d = x[2..].split(/\s*\|\s*/, 2)
            "<li><b>#{inline(t, base)}</b><span>#{inline(d.to_s, base)}</span></li>"
          end
          html << %(<ol class="steps">#{items.join}</ol>\n)
        else
          label = BOX_LABELS[kind] || kind.to_s.upcase
          head = title ? %(<p class="box-title"><span>#{esc(label)}</span>#{inline(title, base)}</p>) : %(<p class="box-title"><span>#{esc(label)}</span></p>)
          html << %(<aside class="box box-#{esc(kind)}">#{head}#{blocks(inner, base)}</aside>\n)
        end
      elsif l.start_with?("### ")
        html << "<h3>#{inline(l[4..], base)}</h3>\n"
        i += 1
      elsif l.start_with?("> ")
        q = []
        while i < lines.size && lines[i].start_with?("> ")
          q << lines[i][2..]
          i += 1
        end
        html << %(<blockquote class="pull"><p>#{q.map { |x| inline(x, base) }.join('<br>')}</p></blockquote>\n)
      elsif l.start_with?("|")
        rows = []
        while i < lines.size && lines[i].start_with?("|")
          rows << lines[i]
          i += 1
        end
        cells = rows.reject { |r| r =~ /\A\|[\s:\-|]+\|\s*\z/ }.map { |r| r.strip.sub(/\A\|/, "").sub(/\|\z/, "").split("|").map(&:strip) }
        head, *rest = cells
        html << %(<div class="table-wrap"><table><thead><tr>#{head.map { |c| "<th>#{inline(c, base)}</th>" }.join}</tr></thead><tbody>)
        rest.each { |r| html << "<tr>#{r.map { |c| "<td>#{inline(c, base)}</td>" }.join}</tr>" }
        html << "</tbody></table></div>\n"
      elsif l =~ /\A- /
        items = []
        while i < lines.size && lines[i] =~ /\A- /
          items << lines[i][2..]
          i += 1
        end
        html << "<ul>#{items.map { |x| "<li>#{inline(x, base)}</li>" }.join}</ul>\n"
      elsif l =~ /\A\d+\. /
        items = []
        while i < lines.size && lines[i] =~ /\A\d+\. /
          items << lines[i].sub(/\A\d+\. /, "")
          i += 1
        end
        html << "<ol>#{items.map { |x| "<li>#{inline(x, base)}</li>" }.join}</ol>\n"
      else
        para = []
        while i < lines.size && !lines[i].strip.empty? && lines[i] !~ /\A(### |> |\||- |\d+\. |:::)/
          para << lines[i]
          i += 1
        end
        html << "<p>#{para.map { |x| inline(x, base) }.join('<br>')}</p>\n"
      end
    end
    html
  end

  # ファイル全体 → 記事のハッシュ
  def parse(src, base = "")
    src = src.gsub("\r\n", "\n")
    fm, body = src.match(/\A---\n(.*?)\n---\n(.*)\z/m)&.captures || raise("front matter がありません")
    meta = {}
    fm.each_line { |l| k, v = l.chomp.split(/:\s*/, 2); meta[k.strip] = v.to_s.strip if k && !k.strip.empty? }
    parts = body.split(/^## /)
    lead = parts.shift.to_s.strip
    sections = []
    faq = []
    parts.each do |part|
      heading, rest = part.split("\n", 2)
      if heading.strip == "よくある質問"
        q = nil
        rest.to_s.each_line do |l|
          l = l.strip
          if l.start_with?("Q.") then q = l[2..].strip
          elsif l.start_with?("A.") && q then faq << { "q" => q, "a" => l[2..].strip }; q = nil
          end
        end
      else
        sections << { "heading" => heading.strip, "html" => blocks(rest.to_s.split("\n"), base) }
      end
    end
    meta.merge("lead" => lead.gsub(/\s*\n\s*/, ""), "sections" => sections, "faq" => faq,
               "plain_length" => body.gsub(/[#>*|\-:\[\]()]/, "").gsub(/\s/, "").size)
  end
end
