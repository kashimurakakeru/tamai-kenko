# 玉井建工株式会社 ホームページ

採用にも効く会社ホームページと、現場コラム（SEO記事）を自動で書いて公開する仕組みです。
採用専用サイトではなく、会社の顔として事業・会社概要を伝えながら、採用情報へ自然につなぐ設計です。

## 構成

```
config.json                 会社情報・ドメイン・フォーム送信先・下書き表示の切り替え
src/layout.erb              全ページ共通のヘッダー・フッター
src/pages/*.html            各ページ（トップ／事業内容／会社概要／採用情報／お問い合わせ／プライバシー）
src/assets/                 CSS・JS（動き：ローダー、見出しの立ち上がり、施工ストーリー、数字カウンター など）
content/articles/*.md       現場コラム（1記事＝1ファイル。書き方は content/articles/_書き方.md）
content/keywords.json       これから書く記事のキーワード一覧（上から順に消化）
content/recruit_faq.json    採用ページのよくある質問
content/job.json            募集要項（給与を入れると Google しごと検索向けデータが出る）
scripts/build.rb            dist/ にサイトを書き出す（内部リンク切れも検査）
scripts/md.rb               記事Markdownの読み込み（囲み・手順・あるある等の独自記法）
scripts/art.rb              記事ごとの表紙イラスト（色テーマ × 絵柄）
scripts/generate_article.rb Claude APIで記事を1本書く
.github/workflows/publish.yml  月・木の朝9時に記事を書いて公開する
```

## 手元で見る

```bash
ruby scripts/build.rb && ruby -run -e httpd dist -p 4173
```

ブラウザで http://localhost:4173 を開く。

## 公開までの手順（GitHub Pages の場合）

1. GitHub に新しいリポジトリを作り、このフォルダを push する（ブランチ名は `main`）。
2. リポジトリの Settings → Pages → Source を「GitHub Actions」にする。
3. Settings → Secrets and variables → Actions に `ANTHROPIC_API_KEY` を登録する（Claude Console で発行）。
4. 独自ドメインを使う場合は、`config.json` の `site_url` を書き換え、`"custom_domain": "tamai-kenko.co.jp"` のように追加して、DNSを GitHub Pages に向ける。
5. `config.json` の `draft` を `false` にする（黄色マーカーと検索除外の noindex が消える）。
6. 公開後、Google Search Console にサイトを登録し、`/sitemap.xml` を送信する。

## 現場コラム

- 6カテゴリ：仕事を知る／現場あるある／はたらき方／現場の知識／仙台・宮城／発注者さまへ。
- 記事ごとに色（theme）と表紙の絵柄（motif）を選べる。本文の囲み（POINT・現場あるある・注意・職人の声・発注者さまへ・MEMO）や手順の見た目も記事に合わせて変わる。
- カテゴリ一覧ページ、RSS（/articles/feed.xml）、サイトマップ、構造化データ（記事・パンくず・よくある質問）は自動で作られる。
- 公開日が未来の記事は、その日時を過ぎてから次のビルドで公開される（予約投稿）。`status: draft` は公開されない。

### 記事の自動投稿

- 毎週 月・木 の朝9時に、`content/keywords.json` の次のキーワードで1本書いて公開する。
- 手動で1本書きたいときは Actions → 「サイト公開と記事の自動投稿」→ Run workflow。
- 公開前に人が確認したい場合は、Settings → Variables に `PUBLISH_MODE=review` を入れる。記事は `status: draft` で保存されるので、確認後に `published` に変えて push する。
- 会社の事実（給与・人数・実績など）は書かないよう指示し、本文の短さ・採用ページ／お問い合わせへのリンク・存在しない記事へのリンク・危険なタグを自動でチェックしてから保存する。
- 記事の色と絵柄も、本文に合わせてAIが選ぶ。

## 公開前に確認・差し替えが必要なもの（黄色マーカー）

| ページ | 項目 |
|---|---|
| 採用 | 雇用形態・給与・勤務時間・休日・福利厚生・応募資格（免許） |
| 採用 | 1日の流れの時間、昇給の仕組み、資格取得支援の有無 |
| 採用 | 代表メッセージの文面（写真は使わない想定のデザイン） |
| 採用 | よくある質問の答え（`content/recruit_faq.json`） |
| 会社概要 | 従業員数、主な取引先 |
| 事業内容 | 取扱メーカー・品目、施工実績の写真 |
| 全体 | フォーム送信先（`config.json` の `form_endpoint`）、ドメイン |
| 全体 | プライバシーポリシーの文面 |

写真（現場・職人）が入ると、応募率がいちばん上がります。今の線画は写真が届くまでの仮の図版です。
