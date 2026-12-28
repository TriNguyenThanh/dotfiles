#!/usr/bin/env bash
# Biến review.md (có sơ đồ Mermaid) thành review.html mở bằng trình duyệt.
#
#   view-map.sh .feature-work/<tên>/review.md [--open] [--editor vscode|cursor|...]
#
# Kiểm tra mọi vị trí dạng đường/dẫn/file.ext:dòng có thật trong repo, kể cả trong
# file sơ đồ dạng chữ (svg, html...) mà review.md nhúng hoặc trỏ tới.
# Trang cần mạng để tải thư viện vẽ. Không có mạng thì hiện nội dung dạng chữ.
set -u

die() { echo "Lỗi: $*" >&2; exit 2; }
SRC=""; OPEN=0; EDITOR_NAME=vscode
while [ $# -gt 0 ]; do
  case "$1" in
    --open) OPEN=1; shift ;;
    --editor) [ -n "${2:-}" ] || die "--editor cần tên"; EDITOR_NAME="$2"; shift 2 ;;
    -*) die "không hiểu $1" ;;
    *) SRC="$1"; shift ;;
  esac
done
[ -f "$SRC" ] || die "không tìm thấy file: ${SRC:-<chưa đưa file>}"
case "$EDITOR_NAME" in *[!a-z-]*) die "tên editor không hợp lệ" ;; esac
SRC="$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
ROOT="$(git -C "$(dirname "$SRC")" rev-parse --show-toplevel 2>/dev/null)" || ROOT="$PWD"
OUT="${SRC%.md}.html"

# File sơ đồ nằm cạnh review.md
FILES=("$SRC")
while IFS= read -r link; do
  [ -n "$link" ] || continue
  f="$(dirname "$SRC")/$link"
  if [ ! -f "$f" ]; then echo "  - thiếu file sơ đồ: $link"; MISSING=1; else FILES+=("$f"); fi
done < <(grep -oE '\]\([^):#]+\.(svg|png|jpe?g|webp|html|mmd|excalidraw|drawio|puml|d2)\)' "$SRC" | sed -e 's/^](//' -e 's/)$//' | sort -u)

bad="${MISSING:-0}"; total=0
while IFS= read -r ref; do
  [ -n "$ref" ] || continue
  total=$((total + 1))
  file="${ref%:*}"; line="${ref##*:}"
  if [ ! -f "$ROOT/$file" ]; then
    echo "  - không có file: $ref"; bad=$((bad + 1))
  elif [ "$line" -gt "$(awk 'END { print NR }' "$ROOT/$file")" ]; then
    echo "  - file không dài tới dòng này: $ref"; bad=$((bad + 1))
  fi
done < <(grep -ohIE '[][A-Za-z0-9_@()./-]*[A-Za-z0-9_)-]\.[A-Za-z][A-Za-z0-9]*:[0-9]+' "${FILES[@]}" | sed 's/^["(]*//' | sort -u)

esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }
{
  cat <<'EOF'
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Bản đồ review</title>
<style>
  :root { color-scheme: light; }
  body { margin: 0; background: #fff; color: #1f2328; font: 16px/1.6 system-ui, sans-serif; }
  main { max-width: 1000px; margin: 0 auto; padding: 24px 20px 80px; }
  h1 { font-size: 26px; line-height: 1.3; } h2 { font-size: 20px; margin-top: 36px; }
  code { background: #f1f3f5; padding: 2px 5px; border-radius: 4px; font-size: 14px; overflow-wrap: anywhere; }
  pre { background: #f6f8fa; padding: 14px; border-radius: 6px; overflow-x: auto; }
  pre code { background: none; padding: 0; }
  a { color: #0b57d0; } a code { color: inherit; }
  .scroll { overflow-x: auto; }
  table { border-collapse: collapse; width: 100%; } th, td { border: 1px solid #d0d7de; padding: 8px 10px; text-align: left; vertical-align: top; }
  th { background: #f6f8fa; }
  .so-do { overflow: auto; border: 1px solid #d0d7de; border-radius: 6px; padding: 12px; text-align: center; }
  .chu-thich[hidden] { display: none; }
  main img { display: block; max-width: 100%; height: auto; margin: 0 auto; }
  .chu-thich { display: flex; flex-wrap: wrap; gap: 8px 18px; font-size: 14px; margin: 16px 0; }
  .chu-thich i { display: inline-block; width: 16px; height: 16px; margin-right: 6px; vertical-align: -3px; border: 1px solid #868e96; border-radius: 3px; }
  #nguon { white-space: pre-wrap; background: none; }
</style>
</head>
<body>
<main>
<div class="chu-thich" hidden>
  <span><i style="background:#ffe3e3;border:3px solid #c92a2a;width:12px;height:12px"></i>Phải đọc từng dòng</span>
  <span><i style="background:#d3f9d8;border-color:#2b8a3e"></i>Mới</span>
  <span><i style="background:#fff3bf;border-color:#e67700"></i>Bị sửa</span>
  <span><i style="background:#f1f3f5"></i>Không đổi</span>
</div>
<div id="noi-dung"></div>
EOF
  printf '<pre id="nguon" data-root="%s" data-editor="%s">' "$(printf '%s' "$ROOT" | esc)" "$EDITOR_NAME"
  esc < "$SRC"
  cat <<'EOF'
</pre>
</main>
<script type="module">
const nguon = document.getElementById('nguon');
const { root, editor } = nguon.dataset;
const REF = /^(.+\.[A-Za-z][A-Za-z0-9]*):(\d+)(?:-\d+)?$/;
const MAU = `
classDef ky fill:#ffe3e3,stroke:#c92a2a,stroke-width:3px,color:#1f2328
classDef moi fill:#d3f9d8,stroke:#2b8a3e,color:#1f2328
classDef sua fill:#fff3bf,stroke:#e67700,color:#1f2328
classDef cu fill:#f1f3f5,stroke:#868e96,color:#1f2328`;
try {
  const { marked } = await import('https://cdn.jsdelivr.net/npm/marked@18.4.4/lib/marked.esm.js');
  const chu = s => s.replace(/[&<>]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
  marked.use({ renderer: { html: t => chu(t.text) } });
  const khung = document.getElementById('noi-dung');
  khung.innerHTML = marked.parse(nguon.textContent);
  nguon.hidden = true;
  for (const c of khung.querySelectorAll('code')) {
    const m = c.parentElement.tagName !== 'PRE' && c.textContent.match(REF);
    if (!m) continue;
    const a = document.createElement('a');
    a.href = `${editor}://file${encodeURI((root.startsWith('/') ? '' : '/') + root + '/' + m[1])}:${m[2]}`;
    c.replaceWith(a); a.append(c);
  }
  for (const t of khung.querySelectorAll('table')) {
    const d = document.createElement('div'); d.className = 'scroll'; t.replaceWith(d); d.append(t);
  }
  const { default: mermaid } = await import('https://cdn.jsdelivr.net/npm/mermaid@13.0.0/dist/mermaid.esm.min.mjs');
  mermaid.initialize({ startOnLoad: false, theme: 'neutral', flowchart: { useMaxWidth: true } });
  let i = 0;
  for (const c of khung.querySelectorAll('code.language-mermaid')) {
    let ma = c.textContent;
    if (/^\s*(flowchart|graph)\b/.test(ma) && !/\bclassDef\b/.test(ma)) {
      ma += MAU;
      document.querySelector('.chu-thich').hidden = false;
    }
    try {
      const { svg } = await mermaid.render('sd' + i++, ma);
      const d = document.createElement('div'); d.className = 'so-do'; d.innerHTML = svg;
      c.parentElement.replaceWith(d);
    } catch (e) {
      const p = document.createElement('p'); p.textContent = 'Sơ đồ này viết sai cú pháp: ' + e.message;
      c.parentElement.before(p);
    }
  }
} catch (e) {
  const p = document.createElement('p');
  p.textContent = 'Không tải được thư viện vẽ (cần mạng), đang hiện dạng chữ.';
  nguon.before(p);
}
document.body.dataset.xong = '1';
</script>
</body>
</html>
EOF
} > "$OUT"

echo "Trang xem: $OUT"
echo "Đã kiểm tra $total vị trí, sai $bad"
if [ "$OPEN" = 1 ]; then
  if command -v xdg-open >/dev/null 2>&1; then xdg-open "$OUT" >/dev/null 2>&1 &
  elif command -v open >/dev/null 2>&1; then open "$OUT"
  elif command -v cygpath >/dev/null 2>&1; then start "" "$(cygpath -w "$OUT")"
  else echo "Không tự mở được, hãy mở file trên bằng trình duyệt"; fi
fi
[ "$bad" = 0 ]
