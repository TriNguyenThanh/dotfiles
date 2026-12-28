---
name: jupyter-notebook
description: Tạo, đọc, sửa, chạy, kiểm tra và chuyển đổi Jupyter notebook (.ipynb). Dùng skill này bất cứ khi nào người dùng nhắc đến notebook, .ipynb, Jupyter, JupyterLab, Colab, "chạy lại notebook", "dọn notebook", "chuyển notebook sang py/html/pdf/md", "làm tutorial/thí nghiệm bằng notebook", hoặc đính kèm file .ipynb — kể cả khi họ không nói rõ tên "Jupyter". Cũng dùng khi cần debug cell lỗi, xoá output trước khi commit, hoặc biến script phân tích dữ liệu thành notebook.
---

# Jupyter Notebook

File `.ipynb` là JSON có cấu trúc chặt (cell, metadata, output, id). Sửa tay bằng cách thay chuỗi trên JSON rất dễ làm hỏng file hoặc làm mất output/ID, nên skill này đi qua `nbformat` và script `scripts/nb.py` thay vì chỉnh JSON trực tiếp.

## Cài đặt (một lần, khi thiếu)

```bash
uv venv /tmp/codex-jupyter-notebook
uv pip install --python /tmp/codex-jupyter-notebook/bin/python nbformat nbclient nbconvert ipykernel
```

Chuyển sang PDF cần thêm LaTeX/pandoc; nếu thiếu thì convert sang HTML rồi in PDF bằng công cụ khác.

## Công cụ: `scripts/nb.py`

Gọi `/tmp/codex-jupyter-notebook/bin/python <skill-dir>/scripts/nb.py <lệnh> ...`; nếu các thư viện đã được cài trong `.venv` của dự án, dùng `.venv/bin/python` hoặc `uv run python`.

| Lệnh | Dùng để |
|---|---|
| `inspect nb.ipynb` | Xem nhanh cấu trúc, kernel, cell nào lỗi/đã chạy. **Luôn chạy đầu tiên** với notebook có sẵn |
| `show nb.ipynb -c 0,3-5 -o` | In nội dung cell (và output với `-o`) |
| `grep "pattern" nb.ipynb` | Tìm trong cell, trả về chỉ số cell |
| `validate nb.ipynb` | Kiểm tra schema, id trùng, secret hard-code, đường dẫn cá nhân, output lỗi |
| `execute nb.ipynb -i` | Chạy từ trên xuống dưới, ghi output vào chính file (`-o out.ipynb` để ghi file khác) |
| `convert nb.ipynb --to py\|html\|md\|pdf` | Xuất sang định dạng khác |
| `clear nb.ipynb` | Xoá output + execution_count (hợp để commit) |
| `fix-ids nb.ipynb` | Bổ sung/sửa cell id |
| `new --kind experiment\|tutorial\|blank --title "..." --out path.ipynb` | Tạo notebook mới từ template |

## Quy trình

**Tạo notebook mới**
1. Xác định loại: *thí nghiệm/khám phá dữ liệu* hay *tutorial/giảng dạy* (đọc `references/patterns.md` để chọn cấu trúc).
2. `nb.py new` để có khung đúng chuẩn, rồi điền nội dung. Với cell code dài, dùng `NotebookEdit` (insert/replace theo `cell_id`) hoặc viết bằng `nbformat` trong một script ngắn.
3. Chạy `execute` để kiểm chứng, rồi `validate`.

**Sửa notebook có sẵn**
1. `inspect` → `show` các cell liên quan. Hiểu ý đồ trước khi sửa; coi việc sửa như refactor, không đảo thứ tự cell nếu không cần.
2. Sửa từng cell bằng `NotebookEdit` (cần `Read` file trước và dùng `cell_id`). Sửa mục tiêu, không viết lại cả notebook — người dùng thường có output và ghi chú họ muốn giữ.
3. Làm việc trên bản sao nếu file là bản gốc người dùng tải lên; trả lại bản đã sửa với tên rõ ràng.
4. `execute` để chắc chắn notebook vẫn chạy được, `validate`.

**Debug cell lỗi**
1. `inspect` (tìm cell `!ERR`) → `show -c N -o` xem traceback.
2. Chạy lại toàn bộ từ đầu (`execute`) trước khi kết luận: lỗi "NameError" thường do thứ tự chạy lộn xộn, không phải do code sai.
3. Sửa nguyên nhân gốc, chạy lại cả notebook.

**Dọn / chuẩn bị chia sẻ**: `validate` → sửa cảnh báo → `execute -i` (restart & run all) → hoặc `clear` nếu muốn commit sạch.

## Nguyên tắc chất lượng notebook

- **Chạy được từ đầu đến cuối** sau khi restart kernel. Đây là tiêu chuẩn quan trọng nhất; notebook chỉ chạy được khi chạy cell theo thứ tự lộn xộn là notebook hỏng.
- Cell đầu là markdown: tiêu đề, mục tiêu, yêu cầu. Mỗi nhóm cell code có một đoạn markdown dẫn dắt.
- Import và tham số (seed, đường dẫn, siêu tham số) đặt ở đầu, đường dẫn **tương đối**.
- Cố định seed khi có ngẫu nhiên. Không hard-code API key/mật khẩu — đọc từ biến môi trường.
- Mỗi cell làm một việc; tránh cell vài trăm dòng. Hàm lặp lại thì tách thành hàm.
- Biểu đồ có tiêu đề, nhãn trục, đơn vị. Bảng in vừa đủ (`head()`), không dump cả DataFrame.
- Kết thúc bằng cell kết luận: quan sát, hạn chế, bước tiếp theo.

## Lưu ý khi làm việc trong sandbox

- Kernel mặc định `python3`; nếu notebook yêu cầu kernel khác (R, Julia) thì kiểm tra `jupyter kernelspec list` trước khi chạy.
- Mạng bị giới hạn: cell tải dữ liệu từ URL ngoài có thể lỗi. Nói rõ với người dùng và đề nghị họ đính kèm dữ liệu thay vì giả lập số liệu.
- Nếu không chạy được notebook (thiếu dữ liệu, GPU, kernel), nói rõ điều đó và hướng dẫn cách người dùng tự chạy; đừng khẳng định "đã kiểm tra".
- Notebook lớn: `show` từng đoạn cell, đừng `cat` cả file (output ảnh base64 rất nặng).

## Tham khảo

- `references/patterns.md` — cấu trúc cho notebook thí nghiệm và tutorial, checklist cuối.
- `references/nbformat-cheatsheet.md` — cần thao tác JSON/`nbformat` trực tiếp (tạo cell, tags, metadata, output) hoặc xử lý lỗi file hỏng.
