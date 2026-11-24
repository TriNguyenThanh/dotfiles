# nbformat cheatsheet

Dùng khi cần thao tác notebook bằng Python thay vì `NotebookEdit`.

## Đọc / ghi

```python
import nbformat
nb = nbformat.read("a.ipynb", as_version=4)
# ... sửa nb ...
nbformat.validate(nb)          # bắt lỗi trước khi ghi
nbformat.write(nb, "a.ipynb")
```

## Tạo cell

```python
from nbformat.v4 import new_notebook, new_markdown_cell, new_code_cell
nb = new_notebook()
nb.cells = [new_markdown_cell("# Tiêu đề"), new_code_cell("print('hi')")]
nb.metadata["kernelspec"] = {"display_name": "Python 3", "language": "python", "name": "python3"}
```

## Chèn / xoá / đổi chỗ

```python
nb.cells.insert(2, new_code_cell("x = 1"))
del nb.cells[5]
nb.cells[1], nb.cells[2] = nb.cells[2], nb.cells[1]
```

## Cấu trúc một code cell

```json
{
  "cell_type": "code",
  "id": "a1b2c3d4",
  "metadata": {"tags": ["parameters"]},
  "execution_count": 3,
  "source": "print(1)",
  "outputs": [{"output_type": "stream", "name": "stdout", "text": "1\n"}]
}
```

- `source` có thể là chuỗi hoặc list dòng; `nbformat` chuẩn hoá khi đọc.
- Loại output: `stream`, `display_data`, `execute_result`, `error`.
- Ảnh nằm trong `data["image/png"]` dạng base64 — rất nặng, đừng in ra.

## Tags hay dùng

`parameters` (papermill), `hide-input`, `hide-output`, `remove-cell` (nbconvert/jupyter-book), `skip-execution`.

## Lỗi thường gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
|---|---|
| `NotJSONError` | File bị cắt hoặc có conflict marker git; mở bằng text editor, sửa JSON |
| `Additional properties are not allowed ('id' ...)` | `nbformat_minor < 5` mà có `id`; đặt `nb.nbformat_minor = 5` hoặc xoá id |
| `NoSuchKernel` | Kernel trong metadata chưa cài; `jupyter kernelspec list`, hoặc truyền `--kernel python3` |
| `CellTimeoutError` | Tăng `--timeout`, hoặc cell thật sự treo/đợi input |
| Diff git quá to | `nb.py clear` trước khi commit |
