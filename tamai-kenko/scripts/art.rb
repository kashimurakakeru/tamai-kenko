# frozen_string_literal: true
# 記事ごとのカバー図版（SVG）。写真が無くても記事の中身が伝わるよう、テーマ（色）とモチーフ（絵柄）を組み合わせて描く。
require "digest"

module Art
  THEMES = {
    "steel"     => { bg: "#14202e", fg: "#8a98a8", ac: "#c8702a", hi: "#e9e4da" },
    "copper"    => { bg: "#b4612a", fg: "#f3d9c0", ac: "#14202e", hi: "#fff3e6" },
    "blueprint" => { bg: "#0f2a44", fg: "#6fa3c9", ac: "#e8b04a", hi: "#d9ecfa" },
    "paper"     => { bg: "#ece7dc", fg: "#9a9184", ac: "#c8702a", hi: "#14202e" },
    "summer"    => { bg: "#1d2430", fg: "#8a98a8", ac: "#f0a23a", hi: "#ffd27a" },
    "winter"    => { bg: "#24364a", fg: "#9db4c8", ac: "#c8702a", hi: "#ffffff" },
    "night"     => { bg: "#0c1118", fg: "#4c5a6a", ac: "#d98a42", hi: "#e9e4da" },
    "safety"    => { bg: "#1a1d22", fg: "#6c7580", ac: "#f2c230", hi: "#ffffff" }
  }.freeze
  MOTIFS = %w[grid studs tools blueprint steps snow sun helmet chat map document people].freeze

  module_function

  def theme(name)
    THEMES[name] || THEMES["steel"]
  end

  def rng(seed)
    Random.new(Digest::MD5.hexdigest(seed.to_s)[0, 8].to_i(16))
  end

  def svg(motif, theme_name, seed, w: 1200, h: 630)
    t = theme(theme_name)
    r = rng(seed)
    body = send("m_#{MOTIFS.include?(motif) ? motif : 'grid'}", t, r, w, h)
    gid = "g" + Digest::MD5.hexdigest(seed.to_s)[0, 6]
    %(<svg viewBox="0 0 #{w} #{h}" preserveAspectRatio="xMidYMid slice" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">) +
      %(<defs><radialGradient id="#{gid}" cx="72%" cy="30%" r="75%"><stop offset="0" stop-color="#{t[:ac]}" stop-opacity=".28"/><stop offset="1" stop-color="#{t[:bg]}" stop-opacity="0"/></radialGradient>) +
      %(<pattern id="#{gid}d" width="24" height="24" patternUnits="userSpaceOnUse"><circle cx="1" cy="1" r="1" fill="#{t[:fg]}" fill-opacity=".18"/></pattern></defs>) +
      %(<rect width="#{w}" height="#{h}" fill="#{t[:bg]}"/><rect width="#{w}" height="#{h}" fill="url(##{gid}d)"/><rect width="#{w}" height="#{h}" fill="url(##{gid})"/>#{body}</svg>)
  end

  def line(x1, y1, x2, y2, c, sw = 2, op = 1, extra = "")
    %(<line x1="#{x1.round(1)}" y1="#{y1.round(1)}" x2="#{x2.round(1)}" y2="#{y2.round(1)}" stroke="#{c}" stroke-width="#{sw}" stroke-opacity="#{op}" stroke-linecap="round"#{extra}/>)
  end

  # 天井下地の透視図
  def m_grid(t, r, w, h)
    vx = w * (0.55 + r.rand * 0.2); vy = h * (0.42 + r.rand * 0.1)
    out = +""
    (-9..9).each { |i| out << line(vx, vy, vx + i * w / 6.0, -h * 0.2, t[:fg], 1.4, 0.45) }
    [6, 14, 28, 52, 92, 160, 270].each_with_index { |d, i| out << line(0, vy - d, w, vy - d, i.even? ? t[:ac] : t[:fg], 1.5 + i * 0.7, i.even? ? 0.95 : 0.5) }
    (-7..7).each { |i| out << line(vx, vy + 6, vx + i * w / 4.5, h * 1.3, t[:fg], 1, 0.22) }
    out
  end

  # 壁のスタッド（立面）
  def m_studs(t, r, w, h)
    out = +""
    top = h * 0.16; bot = h * 0.88
    out << line(w * 0.06, top, w * 0.94, top, t[:hi], 10, 0.9) << line(w * 0.06, bot, w * 0.94, bot, t[:hi], 10, 0.9)
    n = 9
    n.times do |i|
      x = w * 0.08 + i * (w * 0.84 / (n - 1))
      out << %(<rect x="#{(x - 9).round}" y="#{top.round}" width="18" height="#{(bot - top).round}" fill="#{t[:fg]}" fill-opacity=".55"/>)
    end
    y = top + (bot - top) * (0.45 + r.rand * 0.1)
    out << line(w * 0.06, y, w * 0.94, y, t[:ac], 6, 1)
    ox = w * (0.4 + r.rand * 0.2)
    out << %(<rect x="#{ox.round}" y="#{(top + 40).round}" width="#{(w * 0.16).round}" height="#{(bot - top - 40).round}" fill="none" stroke="#{t[:ac]}" stroke-width="5" stroke-dasharray="14 10"/>)
    out
  end

  # 道具（水平器・ドライバー・メジャー）
  def m_tools(t, r, w, h)
    out = +""
    out << %(<g transform="rotate(-12 #{w / 2} #{h / 2})">)
    out << %(<rect x="#{w * 0.18}" y="#{h * 0.36}" width="#{w * 0.62}" height="70" rx="10" fill="#{t[:ac]}"/>)
    out << %(<rect x="#{w * 0.47}" y="#{h * 0.36 + 18}" width="90" height="34" rx="17" fill="#{t[:bg]}" fill-opacity=".55"/><circle cx="#{w * 0.47 + 45 + (r.rand * 20 - 10)}" cy="#{h * 0.36 + 35}" r="11" fill="#{t[:hi]}"/>)
    out << "</g>"
    cx = w * 0.72; cy = h * 0.72
    out << %(<circle cx="#{cx}" cy="#{cy}" r="88" fill="none" stroke="#{t[:hi]}" stroke-width="22" stroke-opacity=".85"/><circle cx="#{cx}" cy="#{cy}" r="30" fill="#{t[:fg]}"/>)
    out << %(<path d="M#{cx + 88} #{cy} h #{w * 0.2}" stroke="#{t[:hi]}" stroke-width="30" stroke-opacity=".85"/>)
    (0..20).each { |i| out << line(cx + 100 + i * 12, cy - 15, cx + 100 + i * 12, cy - (i % 5 == 0 ? 2 : 8), t[:bg], 2, 0.9) }
    out << line(w * 0.12, h * 0.8, w * 0.38, h * 0.62, t[:fg], 16, 0.8) << line(w * 0.38, h * 0.62, w * 0.46, h * 0.56, t[:hi], 6, 0.9)
    out
  end

  # 図面（平面図と寸法線）
  def m_blueprint(t, r, w, h)
    out = +""
    (0..w).step(40) { |x| out << line(x, 0, x, h, t[:fg], 1, 0.12) }
    (0..h).step(40) { |y| out << line(0, y, w, y, t[:fg], 1, 0.12) }
    x0 = w * 0.18; y0 = h * 0.2; x1 = w * 0.84; y1 = h * 0.82
    out << %(<rect x="#{x0}" y="#{y0}" width="#{x1 - x0}" height="#{y1 - y0}" fill="none" stroke="#{t[:hi]}" stroke-width="8"/>)
    mx = x0 + (x1 - x0) * (0.4 + r.rand * 0.2)
    out << line(mx, y0, mx, y1, t[:hi], 6) << line(x0, y0 + (y1 - y0) * 0.55, mx, y0 + (y1 - y0) * 0.55, t[:hi], 6)
    out << %(<path d="M#{mx} #{y1 - 90} a 70 70 0 0 1 70 70" fill="none" stroke="#{t[:ac]}" stroke-width="3"/>)
    out << line(x0, y0 - 36, x1, y0 - 36, t[:ac], 2) << line(x0, y0 - 50, x0, y0 - 22, t[:ac], 2) << line(x1, y0 - 50, x1, y0 - 22, t[:ac], 2)
    out << %(<text x="#{(x0 + x1) / 2}" y="#{y0 - 46}" fill="#{t[:ac]}" font-family="monospace" font-size="22" text-anchor="middle">#{(r.rand * 9000 + 3000).round(-1)}</text>)
    out
  end

  # 成長のステップ
  def m_steps(t, r, w, h)
    out = +""
    5.times do |i|
      bw = w * 0.14; x = w * 0.1 + i * (bw + w * 0.035); bh = h * (0.16 + i * 0.13)
      out << %(<rect x="#{x}" y="#{h * 0.86 - bh}" width="#{bw}" height="#{bh}" fill="#{i == 4 ? t[:ac] : t[:fg]}" fill-opacity="#{i == 4 ? 1 : 0.25 + i * 0.12}"/>)
      out << %(<text x="#{x + 14}" y="#{h * 0.86 - bh + 46}" fill="#{t[:hi]}" font-family="Barlow Condensed, sans-serif" font-size="40">0#{i + 1}</text>)
    end
    out << %(<path d="M#{w * 0.12} #{h * 0.62} Q #{w * 0.5} #{h * 0.5 + r.rand * 40} #{w * 0.86} #{h * 0.12}" fill="none" stroke="#{t[:hi]}" stroke-width="4" stroke-dasharray="2 14" stroke-linecap="round"/>)
    out
  end

  def m_snow(t, r, w, h)
    out = m_grid(t, r, w, h)
    70.times { out << %(<circle cx="#{(r.rand * w).round}" cy="#{(r.rand * h).round}" r="#{(1.5 + r.rand * 5).round(1)}" fill="#{t[:hi]}" fill-opacity="#{(0.35 + r.rand * 0.6).round(2)}"/>) }
    out
  end

  def m_sun(t, r, w, h)
    cx = w * 0.74; cy = h * 0.34
    out = +""
    24.times { |i| a = i * Math::PI / 12; out << line(cx + Math.cos(a) * 130, cy + Math.sin(a) * 130, cx + Math.cos(a) * (190 + (i.even? ? 40 : 0)), cy + Math.sin(a) * (190 + (i.even? ? 40 : 0)), t[:ac], 6, 0.8) }
    out << %(<circle cx="#{cx}" cy="#{cy}" r="100" fill="#{t[:hi]}"/>)
    (0..6).each { |i| y = h * 0.62 + i * 26; out << %(<path d="M0 #{y} Q #{w * 0.25} #{y - 18} #{w * 0.5} #{y} T #{w} #{y}" fill="none" stroke="#{t[:fg]}" stroke-width="3" stroke-opacity="#{0.2 + i * 0.1}"/>) }
    out
  end

  def m_helmet(t, r, w, h)
    cx = w * 0.56; cy = h * 0.62
    out = +""
    out << %(<path d="M#{cx - 230} #{cy} A 230 210 0 0 1 #{cx + 230} #{cy} Z" fill="#{t[:hi]}"/>)
    out << %(<rect x="#{cx - 290}" y="#{cy - 6}" width="580" height="40" rx="20" fill="#{t[:hi]}"/>)
    out << %(<path d="M#{cx - 40} #{cy - 205} h 80 v 200 h -80 Z" fill="#{t[:ac]}"/>)
    stripe = (0..14).map { |i| %(<path d="M#{i * 90 - 60} #{h} l 60 0 l 100 -80 l -60 0 Z" fill="#{t[:ac]}"/>) }.join
    out << %(<g opacity=".9">#{stripe}</g>)
    out
  end

  def m_chat(t, r, w, h)
    out = +""
    [[0.12, 0.16, 0.42, t[:hi], t[:bg]], [0.46, 0.38, 0.4, t[:ac], t[:hi]], [0.2, 0.62, 0.34, t[:fg], t[:bg]]].each do |px, py, pw, fill, txt|
      x = w * px; y = h * py; bw = w * pw; bh = 120
      out << %(<rect x="#{x}" y="#{y}" width="#{bw}" height="#{bh}" rx="40" fill="#{fill}"/><path d="M#{x + 60} #{y + bh - 2} l 10 40 l 40 -40 z" fill="#{fill}"/>)
      3.times { |i| out << %(<rect x="#{x + 40}" y="#{y + 30 + i * 26}" width="#{(bw - 80) * (0.5 + r.rand * 0.5)}" height="10" rx="5" fill="#{txt}" fill-opacity=".45"/>) }
    end
    out << %(<text x="#{w * 0.82}" y="#{h * 0.9}" fill="#{t[:ac]}" font-family="Zen Kaku Gothic New, sans-serif" font-weight="900" font-size="120">!?</text>)
    out
  end

  def m_map(t, r, w, h)
    out = +""
    18.times { |i| out << line(0, i * 40 + r.rand * 10, w, i * 40 - 120 + r.rand * 10, t[:fg], 1.2, 0.3) }
    24.times { |i| out << line(i * 60, 0, i * 60 + 80, h, t[:fg], 1.2, 0.3) }
    out << %(<path d="M-20 #{h * 0.7} C #{w * 0.25} #{h * 0.5}, #{w * 0.45} #{h * 0.95}, #{w * 0.7} #{h * 0.72} S #{w * 0.95} #{h * 0.5}, #{w + 20} #{h * 0.58}" fill="none" stroke="#{t[:fg]}" stroke-width="26" stroke-opacity=".55"/>)
    px = w * 0.56; py = h * 0.4
    out << %(<path d="M#{px} #{py + 90} C #{px - 70} #{py + 10}, #{px - 60} #{py - 70}, #{px} #{py - 70} S #{px + 70} #{py + 10}, #{px} #{py + 90} Z" fill="#{t[:ac]}"/><circle cx="#{px}" cy="#{py - 12}" r="22" fill="#{t[:bg]}"/>)
    out << %(<circle cx="#{px}" cy="#{py + 100}" r="60" fill="none" stroke="#{t[:ac]}" stroke-width="3" stroke-opacity=".6"/>)
    out
  end

  def m_document(t, r, w, h)
    x = w * 0.3; y = h * 0.1; dw = w * 0.4; dh = h * 0.95
    out = +%(<rect x="#{x + 24}" y="#{y + 24}" width="#{dw}" height="#{dh}" fill="#{t[:fg]}" fill-opacity=".35"/><rect x="#{x}" y="#{y}" width="#{dw}" height="#{dh}" fill="#{t[:hi]}"/>)
    out << %(<rect x="#{x + 40}" y="#{y + 40}" width="#{dw * 0.45}" height="18" fill="#{t[:bg]}"/>)
    9.times do |i|
      yy = y + 100 + i * 46
      out << line(x + 40, yy, x + dw - 40, yy, t[:fg], 2, 0.6)
      out << %(<rect x="#{x + 40}" y="#{yy - 26}" width="#{dw * (0.2 + r.rand * 0.3)}" height="10" fill="#{t[:bg]}" fill-opacity=".4"/><rect x="#{x + dw - 40 - 90}" y="#{yy - 26}" width="90" height="10" fill="#{t[:bg]}" fill-opacity=".6"/>)
    end
    out << %(<circle cx="#{x + dw - 30}" cy="#{y + dh - 120}" r="70" fill="none" stroke="#{t[:ac]}" stroke-width="10"/>)
    out << line(x + dw - 70, y + dh - 120, x + dw - 40, y + dh - 90, t[:ac], 10) << line(x + dw - 40, y + dh - 90, x + dw + 10, y + dh - 160, t[:ac], 10)
    out
  end

  def m_people(t, r, w, h)
    out = +""
    [[0.3, t[:hi], 1.0], [0.5, t[:ac], 1.15], [0.7, t[:fg], 0.95]].each do |px, c, s|
      cx = w * px; base = h * 0.98
      out << %(<circle cx="#{cx}" cy="#{base - 330 * s}" r="#{58 * s}" fill="#{c}"/>)
      out << %(<path d="M#{cx - 120 * s} #{base} Q #{cx - 120 * s} #{base - 230 * s} #{cx} #{base - 240 * s} Q #{cx + 120 * s} #{base - 230 * s} #{cx + 120 * s} #{base} Z" fill="#{c}"/>)
      out << %(<path d="M#{cx - 70 * s} #{base - 360 * s} A #{70 * s} #{62 * s} 0 0 1 #{cx + 70 * s} #{base - 360 * s} Z" fill="#{t[:ac] == c ? t[:hi] : t[:ac]}"/>)
    end
    out
  end
end
