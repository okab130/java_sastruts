#!/usr/bin/env python3
"""Markdown → HTML 変換スクリプト
docs/*.md を docs/html/*.html へ変換し、index.html を生成する。
"""
import os
import re
import markdown
from pathlib import Path

DOCS_DIR = Path("docs")
HTML_DIR = DOCS_DIR / "html"
HTML_DIR.mkdir(exist_ok=True)

# ページ定義（順序・タイトル）
PAGES = [
    ("../README.md",              "移行ガイド概要"),
    ("01_phase1_investigation.md", "Phase1: 事前調査"),
    ("02_phase2_java_migration.md","Phase2: Java移行"),
    ("03_phase3_oracle_migration.md","Phase3: Oracle移行"),
    ("04_phase4_fw_migration.md",  "Phase4: FW移行"),
    ("05_phase5_testing.md",       "Phase5: テスト"),
    ("06_phase6_cutover.md",       "Phase6: カットオーバー"),
    ("java_conversion_spec.md",    "Java変換仕様書"),
    ("mapping_table.md",           "対応表"),
]

CSS = """\
:root {
  --primary: #0969da;
  --primary-dark: #0550ae;
  --bg: #ffffff;
  --bg-secondary: #f6f8fa;
  --bg-tertiary: #eef1f5;
  --text: #1f2328;
  --text-secondary: #656d76;
  --border: #d0d7de;
  --code-bg: #f0f3f6;
  --accent-green: #1a7f37;
  --accent-red: #cf222e;
  --accent-orange: #bc4c00;
  --shadow: 0 1px 3px rgba(0,0,0,.08), 0 1px 2px rgba(0,0,0,.06);
  --shadow-md: 0 4px 6px rgba(0,0,0,.07), 0 2px 4px rgba(0,0,0,.06);
}

* { box-sizing: border-box; margin: 0; padding: 0; }

body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Noto Sans JP', Helvetica, Arial, sans-serif;
  color: var(--text);
  background: var(--bg-secondary);
  line-height: 1.7;
  font-size: 15px;
}

/* ── サイドバー ── */
.layout { display: flex; min-height: 100vh; }

.sidebar {
  width: 280px;
  min-width: 280px;
  background: var(--bg);
  border-right: 1px solid var(--border);
  padding: 24px 0;
  position: sticky;
  top: 0;
  height: 100vh;
  overflow-y: auto;
  z-index: 10;
}

.sidebar-header {
  padding: 0 20px 20px;
  border-bottom: 1px solid var(--border);
  margin-bottom: 12px;
}

.sidebar-header h2 {
  font-size: 16px;
  color: var(--primary);
  display: flex;
  align-items: center;
  gap: 8px;
}

.sidebar-header h2::before {
  content: '🔄';
  font-size: 20px;
}

.sidebar-header p {
  font-size: 12px;
  color: var(--text-secondary);
  margin-top: 4px;
}

.sidebar nav a {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 10px 20px;
  text-decoration: none;
  color: var(--text);
  font-size: 13.5px;
  border-left: 3px solid transparent;
  transition: all .15s;
}

.sidebar nav a:hover {
  background: var(--bg-secondary);
  color: var(--primary);
}

.sidebar nav a.active {
  background: #ddf4ff;
  color: var(--primary);
  border-left-color: var(--primary);
  font-weight: 600;
}

.sidebar nav a .badge {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 28px;
  height: 24px;
  border-radius: 6px;
  font-size: 11px;
  font-weight: 700;
  color: #fff;
  flex-shrink: 0;
}

.badge-overview { background: #6e7781; }
.badge-phase1  { background: #0969da; }
.badge-phase2  { background: #8250df; }
.badge-phase3  { background: #bf3989; }
.badge-phase4  { background: #bc4c00; }
.badge-phase5  { background: #1a7f37; }
.badge-phase6  { background: #cf222e; }
.badge-spec    { background: #0550ae; }
.badge-table   { background: #6e7781; }

/* ── メインコンテンツ ── */
.main {
  flex: 1;
  padding: 40px 48px;
  max-width: 960px;
  margin: 0 auto;
}

.content-card {
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 48px 56px;
  box-shadow: var(--shadow);
}

/* ── 見出し ── */
.content-card h1 {
  font-size: 28px;
  padding-bottom: 12px;
  border-bottom: 2px solid var(--primary);
  margin-bottom: 28px;
  color: var(--text);
}

.content-card h2 {
  font-size: 22px;
  margin-top: 40px;
  margin-bottom: 16px;
  padding-bottom: 8px;
  border-bottom: 1px solid var(--border);
  color: var(--text);
}

.content-card h3 {
  font-size: 18px;
  margin-top: 28px;
  margin-bottom: 12px;
  color: var(--primary-dark);
}

.content-card h4 {
  font-size: 15px;
  margin-top: 20px;
  margin-bottom: 8px;
  color: var(--text);
}

/* ── テーブル ── */
.content-card table {
  width: 100%;
  border-collapse: collapse;
  margin: 16px 0 24px;
  font-size: 14px;
}

.content-card thead th {
  background: var(--bg-tertiary);
  padding: 10px 14px;
  text-align: left;
  font-weight: 600;
  border: 1px solid var(--border);
  white-space: nowrap;
}

.content-card tbody td {
  padding: 9px 14px;
  border: 1px solid var(--border);
  vertical-align: top;
}

.content-card tbody tr:nth-child(even) {
  background: var(--bg-secondary);
}

.content-card tbody tr:hover {
  background: #ddf4ff;
}

/* ── コードブロック ── */
.content-card pre {
  background: #1b1f23;
  color: #e6edf3;
  border-radius: 8px;
  padding: 18px 22px;
  overflow-x: auto;
  margin: 14px 0 20px;
  font-size: 13px;
  line-height: 1.55;
  box-shadow: var(--shadow);
}

.content-card code {
  font-family: 'SFMono-Regular', Consolas, 'Liberation Mono', Menlo, monospace;
  font-size: 0.9em;
}

.content-card :not(pre) > code {
  background: var(--code-bg);
  padding: 2px 7px;
  border-radius: 5px;
  color: #0550ae;
  border: 1px solid #d0d7de;
}

/* ── リスト ── */
.content-card ul, .content-card ol {
  margin: 8px 0 16px;
  padding-left: 28px;
}

.content-card li {
  margin-bottom: 5px;
}

/* ── 段落 ── */
.content-card p {
  margin-bottom: 14px;
}

/* ── 引用 ── */
.content-card blockquote {
  border-left: 4px solid var(--primary);
  background: #ddf4ff;
  padding: 14px 20px;
  margin: 16px 0;
  border-radius: 0 8px 8px 0;
  color: #24292f;
}

.content-card blockquote p {
  margin-bottom: 4px;
}

/* ── hr ── */
.content-card hr {
  border: none;
  border-top: 1px solid var(--border);
  margin: 32px 0;
}

/* ── リンク ── */
.content-card a {
  color: var(--primary);
  text-decoration: none;
}
.content-card a:hover {
  text-decoration: underline;
}

/* ── ナビゲーション (前へ/次へ) ── */
.page-nav {
  display: flex;
  justify-content: space-between;
  margin-top: 40px;
  gap: 16px;
}

.page-nav a {
  display: flex;
  flex-direction: column;
  padding: 16px 20px;
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 8px;
  text-decoration: none;
  color: var(--text);
  min-width: 200px;
  transition: all .15s;
  box-shadow: var(--shadow);
}

.page-nav a:hover {
  border-color: var(--primary);
  box-shadow: var(--shadow-md);
}

.page-nav a .label {
  font-size: 12px;
  color: var(--text-secondary);
  margin-bottom: 4px;
}

.page-nav a .title {
  font-weight: 600;
  color: var(--primary);
}

.page-nav .next { text-align: right; margin-left: auto; }

/* ── フッター ── */
.footer {
  text-align: center;
  padding: 20px;
  font-size: 12px;
  color: var(--text-secondary);
  margin-top: 40px;
}

/* ── ASCII art / diagram ── */
.content-card pre code {
  color: #e6edf3;
}

/* ── レスポンシブ ── */
@media (max-width: 900px) {
  .sidebar { display: none; }
  .main { padding: 20px 16px; }
  .content-card { padding: 24px 20px; }
}

@media print {
  .sidebar { display: none; }
  .main { padding: 0; max-width: 100%; }
  .content-card { box-shadow: none; border: none; padding: 0; }
  .page-nav { display: none; }
}
"""

BADGE_CLASSES = [
    "badge-overview",
    "badge-phase1",
    "badge-phase2",
    "badge-phase3",
    "badge-phase4",
    "badge-phase5",
    "badge-phase6",
    "badge-spec",
    "badge-table",
]

BADGE_LABELS = [
    "概要", "P1", "P2", "P3", "P4", "P5", "P6", "仕様", "表"
]


def md_to_html_body(md_text: str) -> str:
    """Markdown テキストを HTML に変換"""
    extensions = [
        "tables",
        "fenced_code",
        "codehilite",
        "toc",
        "nl2br",
    ]
    ext_configs = {
        "codehilite": {"css_class": "highlight", "guess_lang": False},
        "toc": {"permalink": False},
    }
    return markdown.markdown(md_text, extensions=extensions, extension_configs=ext_configs)


def build_sidebar(active_idx: int) -> str:
    """サイドバー HTML を生成"""
    links = []
    for i, (md_file, title) in enumerate(PAGES):
        html_file = Path(md_file).stem + ".html"
        if md_file.startswith(".."):
            html_file = "index.html"
        active = ' class="active"' if i == active_idx else ""
        badge_cls = BADGE_CLASSES[i]
        badge_lbl = BADGE_LABELS[i]
        links.append(
            f'<a href="{html_file}"{active}>'
            f'<span class="badge {badge_cls}">{badge_lbl}</span>'
            f'{title}</a>'
        )
    return "\n".join(links)


def build_page_nav(idx: int) -> str:
    """前後ページナビゲーション"""
    parts = []
    parts.append('<div class="page-nav">')
    if idx > 0:
        prev_file, prev_title = PAGES[idx - 1]
        prev_html = Path(prev_file).stem + ".html"
        if prev_file.startswith(".."):
            prev_html = "index.html"
        parts.append(
            f'<a href="{prev_html}">'
            f'<span class="label">← 前へ</span>'
            f'<span class="title">{prev_title}</span></a>'
        )
    if idx < len(PAGES) - 1:
        next_file, next_title = PAGES[idx + 1]
        next_html = Path(next_file).stem + ".html"
        parts.append(
            f'<a href="{next_html}" class="next">'
            f'<span class="label">次へ →</span>'
            f'<span class="title">{next_title}</span></a>'
        )
    parts.append("</div>")
    return "\n".join(parts)


def build_full_html(body_html: str, title: str, sidebar: str, page_nav: str) -> str:
    return f"""\
<!DOCTYPE html>
<html lang="ja">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>{title} - SAStruts移行ガイド</title>
<style>
{CSS}
</style>
</head>
<body>
<div class="layout">
  <aside class="sidebar">
    <div class="sidebar-header">
      <h2>移行ガイド</h2>
      <p>SAStruts → Spring Boot 3.x</p>
    </div>
    <nav>
      {sidebar}
    </nav>
  </aside>
  <div class="main">
    <div class="content-card">
      {body_html}
    </div>
    {page_nav}
    <div class="footer">
      SAStruts / Java 7 / Oracle 11g → Java 21 / Spring Boot 3.x / Oracle 21c 移行ガイド
    </div>
  </div>
</div>
</body>
</html>
"""


def main():
    for idx, (md_file, title) in enumerate(PAGES):
        if md_file.startswith(".."):
            md_path = Path("README.md")
            html_name = "index.html"
        else:
            md_path = DOCS_DIR / md_file
            html_name = Path(md_file).stem + ".html"

        print(f"変換中: {md_path} → {HTML_DIR / html_name}")

        md_text = md_path.read_text(encoding="utf-8")
        # Fix relative links in README to point to HTML versions
        if md_file.startswith(".."):
            md_text = re.sub(
                r'\[([^\]]+)\]\(docs/([^)]+)\.md\)',
                r'[\1](\2.html)',
                md_text,
            )
        else:
            md_text = re.sub(
                r'\[([^\]]+)\]\(([^)]+)\.md\)',
                r'[\1](\2.html)',
                md_text,
            )

        body_html = md_to_html_body(md_text)
        sidebar = build_sidebar(idx)
        page_nav = build_page_nav(idx)
        full_html = build_full_html(body_html, title, sidebar, page_nav)

        (HTML_DIR / html_name).write_text(full_html, encoding="utf-8")

    print(f"\n✅ 完了: {len(PAGES)} ファイルを {HTML_DIR} に出力しました")


if __name__ == "__main__":
    main()
