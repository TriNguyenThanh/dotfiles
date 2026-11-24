#!/usr/bin/env python3
"""nb.py - công cụ dòng lệnh để làm việc với Jupyter notebook (.ipynb).

Lệnh:
  new       Tạo notebook mới từ template (experiment | tutorial | blank)
  inspect   Tóm tắt cấu trúc: số cell, kernel, cell nào có lỗi/output
  show      In nội dung cell (có thể chọn cell, kèm output)
  grep      Tìm chuỗi/regex trong cell
  validate  Kiểm tra schema nbformat và các lỗi thường gặp
  execute   Chạy notebook từ trên xuống dưới (nbclient)
  convert   Chuyển sang py | html | md | pdf | script (nbconvert)
  clear     Xoá output và execution_count
  fix-ids   Thêm/sửa cell id (nbformat >= 4.5) để diff và NotebookEdit hoạt động ổn định

Phụ thuộc: pip install nbformat nbclient nbconvert ipykernel
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

try:
    import nbformat
except ImportError:  # pragma: no cover
    sys.exit("Thiếu thư viện. Chạy: pip install --break-system-packages nbformat nbclient nbconvert ipykernel")


# ---------------------------------------------------------------- helpers
def load(path: str):
    p = Path(path)
    if not p.exists():
        sys.exit(f"Không tìm thấy file: {path}")
    return nbformat.read(p, as_version=4)


def save(nb, path: str):
    nbformat.validate(nb)
    nbformat.write(nb, path)


def parse_cells(spec: str | None, n: int) -> list[int]:
    """'0,2-4' -> [0,2,3,4]. None -> tất cả."""
    if not spec:
        return list(range(n))
    out: list[int] = []
    for part in spec.split(","):
        part = part.strip()
        if "-" in part:
            a, b = part.split("-", 1)
            out.extend(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    bad = [i for i in out if i < 0 or i >= n]
    if bad:
        sys.exit(f"Chỉ số cell ngoài phạm vi (0..{n - 1}): {bad}")
    return out


def has_error(cell) -> bool:
    return any(o.get("output_type") == "error" for o in cell.get("outputs", []))


def render_outputs(cell, limit: int = 1500) -> str:
    chunks = []
    for o in cell.get("outputs", []):
        t = o.get("output_type")
        if t == "stream":
            chunks.append(f"[{o.get('name', 'stream')}] {o.get('text', '')}")
        elif t in ("execute_result", "display_data"):
            data = o.get("data", {})
            if "text/plain" in data:
                chunks.append(f"[{t}] {data['text/plain']}")
            kinds = [k for k in data if k != "text/plain"]
            if kinds:
                chunks.append(f"[mime: {', '.join(kinds)}]")
        elif t == "error":
            chunks.append(f"[ERROR] {o.get('ename')}: {o.get('evalue')}")
    text = "\n".join(chunks)
    return text if len(text) <= limit else text[:limit] + f"\n... (cắt, tổng {len(text)} ký tự)"


# ---------------------------------------------------------------- commands
def cmd_inspect(a):
    nb = load(a.notebook)
    cells = nb.cells
    md = sum(c.cell_type == "markdown" for c in cells)
    code = sum(c.cell_type == "code" for c in cells)
    raw = sum(c.cell_type == "raw" for c in cells)
    ks = nb.metadata.get("kernelspec", {})
    print(f"File     : {a.notebook}")
    print(f"nbformat : {nb.nbformat}.{nb.nbformat_minor}")
    print(f"Kernel   : {ks.get('name', '?')} ({ks.get('display_name', '?')})")
    print(f"Cells    : {len(cells)} (code {code}, markdown {md}, raw {raw})")
    executed = [c.execution_count for c in cells if c.cell_type == "code" and c.execution_count]
    print(f"Đã chạy  : {len(executed)}/{code} code cell")
    if executed and executed != sorted(executed):
        print("Cảnh báo : thứ tự execution_count không tăng dần -> notebook có thể phụ thuộc trạng thái ẩn")
    errs = [i for i, c in enumerate(cells) if c.cell_type == "code" and has_error(c)]
    if errs:
        print(f"Có lỗi   : cell {errs}")
    print()
    for i, c in enumerate(cells):
        first = (c.source.strip().splitlines() or [""])[0][:80]
        flag = " !ERR" if c.cell_type == "code" and has_error(c) else ""
        ec = f"[{c.execution_count}]" if c.cell_type == "code" and c.execution_count else "[ ]" if c.cell_type == "code" else "   "
        print(f"{i:>3} {c.cell_type[:4]:<4} {ec:<6} {first}{flag}")


def cmd_show(a):
    nb = load(a.notebook)
    for i in parse_cells(a.cells, len(nb.cells)):
        c = nb.cells[i]
        print(f"━━━ cell {i} ({c.cell_type}) id={c.get('id', '-')} ━━━")
        if not a.output_only:
            print(c.source)
        if (a.outputs or a.output_only) and c.cell_type == "code":
            out = render_outputs(c)
            if out:
                print("── output ──")
                print(out)
        print()


def cmd_grep(a):
    nb = load(a.notebook)
    flags = re.IGNORECASE if a.ignore_case else 0
    rx = re.compile(a.pattern, flags)
    hits = []
    for i, c in enumerate(nb.cells):
        for ln, line in enumerate(c.source.splitlines(), 1):
            if rx.search(line):
                hits.append((i, ln, c.cell_type, line))
    if a.cells_only:
        print(",".join(str(i) for i in sorted({h[0] for h in hits})))
        return
    for i, ln, ct, line in hits:
        print(f"cell {i} ({ct}) dòng {ln}: {line.strip()}")
    if not hits:
        print("Không tìm thấy.")


def cmd_validate(a):
    nb = load(a.notebook)
    problems: list[str] = []
    try:
        nbformat.validate(nb)
    except Exception as e:  # noqa: BLE001
        problems.append(f"Schema không hợp lệ: {str(e).splitlines()[0]}")
    ids = [c.get("id") for c in nb.cells]
    if any(i is None for i in ids) and nb.nbformat_minor >= 5:
        problems.append("Có cell thiếu id (dùng: nb.py fix-ids)")
    if len(set(ids)) != len(ids):
        problems.append("Có cell id bị trùng (dùng: nb.py fix-ids)")
    if not nb.metadata.get("kernelspec"):
        problems.append("Thiếu metadata.kernelspec -> execute/convert có thể không chọn được kernel")
    if nb.cells and nb.cells[0].cell_type != "markdown":
        problems.append("Cell đầu không phải markdown (nên có tiêu đề và mục tiêu)")
    for i, c in enumerate(nb.cells):
        if c.cell_type == "code":
            if not c.source.strip():
                problems.append(f"cell {i}: code cell rỗng")
            if has_error(c):
                problems.append(f"cell {i}: đang lưu output lỗi")
            if re.search(r"(api[_-]?key|secret|password|token)\s*=\s*['\"][^'\"]{8,}", c.source, re.I):
                problems.append(f"cell {i}: có vẻ chứa secret hard-code")
            if re.search(r"/Users/|/home/\w+/|C:\\\\Users", c.source):
                problems.append(f"cell {i}: đường dẫn tuyệt đối theo máy cá nhân")
    if problems:
        print("Vấn đề:")
        for p in problems:
            print(f"  - {p}")
        sys.exit(1)
    print("OK: notebook hợp lệ.")


def cmd_execute(a):
    from nbclient import NotebookClient
    from nbclient.exceptions import CellExecutionError

    nb = load(a.notebook)
    if a.cells:
        # Chỉ chạy cell được chọn: các cell khác giữ nguyên, nhưng cell phụ thuộc sẽ cần
        # các cell trước đó -> cảnh báo.
        sel = set(parse_cells(a.cells, len(nb.cells)))
        print("Lưu ý: chạy một phần; các cell dùng biến từ cell chưa chạy sẽ lỗi.", file=sys.stderr)
        for i, c in enumerate(nb.cells):
            if i not in sel and c.cell_type == "code":
                c.metadata["tags"] = list(set(c.metadata.get("tags", []) + ["__skip__"]))
                c.metadata["__orig_source"] = c.source
                c.source = ""
    kernel = a.kernel or nb.metadata.get("kernelspec", {}).get("name") or "python3"
    client = NotebookClient(
        nb,
        timeout=a.timeout,
        kernel_name=kernel,
        allow_errors=a.allow_errors,
        resources={"metadata": {"path": str(Path(a.notebook).resolve().parent)}},
    )
    failed = None
    try:
        client.execute()
    except CellExecutionError as e:
        failed = e
    if a.cells:  # khôi phục source
        for c in nb.cells:
            if "__orig_source" in c.metadata:
                c.source = c.metadata.pop("__orig_source")
                c.metadata["tags"] = [t for t in c.metadata.get("tags", []) if t != "__skip__"]
                if not c.metadata["tags"]:
                    c.metadata.pop("tags")
    if a.inplace:
        out = a.notebook
    elif a.output:
        out = a.output
    else:
        out = None
    if out:
        save(nb, out)
        print(f"Đã lưu notebook đã chạy: {out}")
    errs = [i for i, c in enumerate(nb.cells) if c.cell_type == "code" and has_error(c)]
    if failed:
        msg = re.sub(r"\x1b\[[0-9;]*m", "", str(failed))
        print(f"LỖI khi chạy: {msg.strip().splitlines()[-1] if msg.strip() else failed}", file=sys.stderr)
        print(f"Cell lỗi: {errs}", file=sys.stderr)
        sys.exit(1)
    print(f"Chạy xong {sum(c.cell_type == 'code' for c in nb.cells)} code cell, không có lỗi." if not errs
          else f"Chạy xong nhưng cell {errs} có lỗi (--allow-errors).")


def cmd_convert(a):
    import nbconvert

    nb = load(a.notebook)
    fmt = a.to
    stem = Path(a.output) if a.output else Path(a.notebook).with_suffix("")
    exporters = {
        "py": ("script", ".py"),
        "script": ("script", None),
        "html": ("html", ".html"),
        "md": ("markdown", ".md"),
        "pdf": ("pdf", ".pdf"),
    }
    if fmt not in exporters:
        sys.exit(f"Định dạng không hỗ trợ: {fmt}")
    name, ext = exporters[fmt]
    exporter = nbconvert.get_exporter(name)()
    body, res = exporter.from_notebook_node(nb)
    out_ext = ext or res.get("output_extension", ".py")
    out = stem if stem.suffix == out_ext else stem.with_suffix(out_ext)
    mode = "wb" if isinstance(body, bytes) else "w"
    with open(out, mode, **({} if mode == "wb" else {"encoding": "utf-8"})) as f:
        f.write(body)
    print(f"Đã ghi: {out}")


def cmd_clear(a):
    nb = load(a.notebook)
    for c in nb.cells:
        if c.cell_type == "code":
            c.outputs = []
            c.execution_count = None
    out = a.output or a.notebook
    save(nb, out)
    print(f"Đã xoá output: {out}")


def cmd_fix_ids(a):
    nb = load(a.notebook)
    if nb.nbformat_minor < 5:
        nb.nbformat_minor = 5
    seen: set[str] = set()
    changed = 0
    for c in nb.cells:
        cid = c.get("id")
        if not cid or cid in seen:
            cid = nbformat.v4.new_code_cell().id
            c["id"] = cid
            changed += 1
        seen.add(cid)
    save(nb, a.output or a.notebook)
    print(f"Đã sửa {changed} cell id.")


# ---------------------------------------------------------------- templates
def _md(s):
    return nbformat.v4.new_markdown_cell(s.strip("\n"))


def _code(s):
    return nbformat.v4.new_code_cell(s.strip("\n"))


def build_template(kind: str, title: str):
    nb = nbformat.v4.new_notebook()
    if kind == "experiment":
        nb.cells = [
            _md(f"# {title}\n\n**Mục tiêu:** (một câu: câu hỏi cần trả lời)\n\n**Giả thuyết:** \n\n**Cách đánh giá:** "),
            _code("# Cấu hình & tham số thí nghiệm (đặt hết ở đây để chạy lại dễ)\nSEED = 42\nDATA_PATH = \"data/input.csv\"  # đường dẫn tương đối"),
            _code("import random\n\nimport numpy as np\nimport pandas as pd\nimport matplotlib.pyplot as plt\n\nrandom.seed(SEED)\nnp.random.seed(SEED)"),
            _md("## Dữ liệu\nNguồn, kích thước, những điều cần kiểm tra."),
            _code("# df = pd.read_csv(DATA_PATH)\n# df.head()"),
            _md("## Phương pháp"),
            _code("# Cài đặt thí nghiệm"),
            _md("## Kết quả"),
            _code("# Bảng/biểu đồ kết quả, có nhãn trục và tiêu đề"),
            _md("## Kết luận\n- Điều quan sát được:\n- Hạn chế:\n- Bước tiếp theo:"),
        ]
    elif kind == "tutorial":
        nb.cells = [
            _md(f"# {title}\n\n**Bạn sẽ học được:**\n- \n- \n\n**Yêu cầu trước:** "),
            _code("# Cài đặt/nhập thư viện cần dùng\nimport numpy as np"),
            _md("## Bước 1: Khái niệm\nGiải thích ngắn trước khi viết code."),
            _code("# Ví dụ nhỏ nhất chạy được"),
            _md("## Bước 2: Mở rộng"),
            _code("# Ví dụ nâng cao hơn"),
            _md("## Bài tập\n1. \n2. "),
            _md("## Tóm tắt\n- \n\n**Đọc thêm:** "),
        ]
    else:
        nb.cells = [_md(f"# {title}"), _code("")]
    nb.metadata["kernelspec"] = {"display_name": "Python 3", "language": "python", "name": "python3"}
    nb.metadata["language_info"] = {"name": "python"}
    return nb


def cmd_new(a):
    nb = build_template(a.kind, a.title)
    out = Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    if out.exists() and not a.force:
        sys.exit(f"{out} đã tồn tại (dùng --force để ghi đè)")
    save(nb, str(out))
    print(f"Đã tạo: {out}")


# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description="Công cụ làm việc với Jupyter notebook")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("new"); p.add_argument("--kind", choices=["experiment", "tutorial", "blank"], default="blank")
    p.add_argument("--title", required=True); p.add_argument("--out", required=True); p.add_argument("--force", action="store_true")
    p.set_defaults(fn=cmd_new)

    p = sub.add_parser("inspect"); p.add_argument("notebook"); p.set_defaults(fn=cmd_inspect)

    p = sub.add_parser("show"); p.add_argument("notebook"); p.add_argument("-c", "--cells")
    p.add_argument("-o", "--outputs", action="store_true"); p.add_argument("--output-only", action="store_true")
    p.set_defaults(fn=cmd_show)

    p = sub.add_parser("grep"); p.add_argument("pattern"); p.add_argument("notebook")
    p.add_argument("-i", "--ignore-case", action="store_true"); p.add_argument("--cells-only", action="store_true")
    p.set_defaults(fn=cmd_grep)

    p = sub.add_parser("validate"); p.add_argument("notebook"); p.set_defaults(fn=cmd_validate)

    p = sub.add_parser("execute"); p.add_argument("notebook"); p.add_argument("-i", "--inplace", action="store_true")
    p.add_argument("-o", "--output"); p.add_argument("-c", "--cells"); p.add_argument("--kernel")
    p.add_argument("--timeout", type=int, default=600); p.add_argument("--allow-errors", action="store_true")
    p.set_defaults(fn=cmd_execute)

    p = sub.add_parser("convert"); p.add_argument("notebook"); p.add_argument("--to", required=True, choices=["py", "script", "html", "md", "pdf"])
    p.add_argument("-o", "--output"); p.set_defaults(fn=cmd_convert)

    p = sub.add_parser("clear"); p.add_argument("notebook"); p.add_argument("-o", "--output"); p.set_defaults(fn=cmd_clear)

    p = sub.add_parser("fix-ids"); p.add_argument("notebook"); p.add_argument("-o", "--output"); p.set_defaults(fn=cmd_fix_ids)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
