---
name: my-fe-style
description: Phong cách frontend riêng của người dùng (React + CSS thuần), rút từ Dezon Pro, gồm bốn style chọn được - bang-tinh (kiểu tab QS), cong-viec (giao việc / duyệt việc), thoang (trang cài đặt), tong-quan (dashboard). Dùng mỗi khi dựng mới, sửa hoặc rà giao diện web cho người dùng này - trang, tab, bảng, kanban, form, hộp thoại, ngăn chi tiết, dashboard, trang cài đặt / hồ sơ / cấu hình - kể cả khi họ chỉ nói "làm cái UI", "thêm màn hình", "cho đẹp", "đổi style", "giống QS", "giống Marketing", "giống Cài đặt", "theo style của tôi", "my fe style".
argument-hint: "[bang-tinh | cong-viec | thoang | tong-quan] <việc cần làm>"
---

# My FE style

Giao diện làm việc nội bộ: phẳng, chỉ dùng biến màu, mọi trạng thái đều nói rõ, không bao giờ làm mất chữ người dùng đang gõ.

**Hình thức có nhiều style để chọn. Hành vi thì style nào cũng như nhau.**

## Chọn style

| Style | Trông thế nào | Hợp với | Công thức |
| --- | --- | --- | --- |
| `bang-tinh` | Dày, nút 24-28, đầu bảng navy, băng navy, thanh công cụ (tab QS) | Bảng tính, bóc tách, danh sách nhiều cột | `references/styles/bang-tinh.md` |
| `cong-viec` | Vừa, nút 36, mỗi nhóm một thẻ, kanban, hộp chi tiết lớn (Nhiệm vụ Marketing) | Giao việc, yêu cầu, đơn, duyệt | `references/styles/cong-viec.md` |
| `thoang` | Rộng rãi, menu trái, thẻ không thanh đầu, công tắc, đầu bảng nhạt, màu theo người dùng (Cài đặt) | Cài đặt, hồ sơ, cấu hình, biểu mẫu | `references/styles/thoang.md` |
| `tong-quan` | Thẻ bo 16 bóng nhẹ, số lớn, biểu đồ (Bảng điều khiển) | Dashboard, báo cáo, trang tóm tắt | `references/styles/tong-quan.md` |

Xem bốn style cạnh nhau: mở `references/xem-style.html` bằng trình duyệt.

Cách chọn, theo thứ tự:

1. Người dùng **nêu tên** (đối số của `/my-fe-style`, hoặc "giống Cài đặt", "kiểu thoáng"…): dùng style đó.
2. **Sửa màn đã có** mà không nêu: giữ style màn đang dùng.
3. **Màn mới hoặc làm lại hẳn** mà không nêu: hỏi một lần bằng `AskUserQuestion`, mỗi lựa chọn kèm `preview` vẽ khung bằng chữ,
   style hợp loại màn nhất đứng đầu có "(Recommended)". Không hỏi được thì lấy style hợp nhất và nói rõ đã chọn gì.
4. Chỉ đọc file công thức của style đã chọn.

Một màn một style. Trang ghép từ nhiều nguồn (Cài đặt nhúng mục QS) thì mỗi khối nhúng giữ style của nó.

### Trộn thêm

Người dùng muốn đổi riêng một thứ thì lấy style nền rồi đổi đúng trục đó, ví dụ "`thoang` nhưng đầu bảng navy".

| Trục | Lựa chọn |
| --- | --- |
| Màu nhấn | navy cố định `--dash-accent` · theo màu người dùng chọn `--primary` |
| Đầu bảng | navy chữ trắng · nhạt chữ muted |
| Tiêu đề thẻ | thanh đầu có ô icon · nằm trong thẻ không thanh · thanh mảnh cao 34 |
| Mật độ | dày (nút 24-28) · vừa (36) · thoáng (đệm thẻ 22x24) |
| Điều hướng | tab ở header · menu trái |
| Bo góc khối | 12 · 14 · 16 |

`references/tokens.css` có sẵn biến `--st-*` cho từng trục: đặt class `st-<tên>` trên lớp gốc trang, đổi một trục thì ghi đè một biến.

## Theo quy tắc của repo

Repo có quy tắc giao diện riêng (`.claude/rules/design/`, token, component sẵn có) thì dùng component và giá trị token của repo.
Style được chọn mà trái quy tắc repo (ví dụ `dezon-pro` quy định tab QS là chuẩn mọi trang): nói rõ trái quy tắc nào và hỏi một lần, người dùng đồng ý thì làm.
Trong `dezon-pro`: dùng `qsc-*` / `mk-*` / `cd-*` sẵn có, vùng QS có `zoom: .75`.

## Cách làm

1. Tìm màn gần giống nhất **cùng style**, chép bố cục và class của nó. Không tạo họ nút / bảng / hộp thoại thứ hai.
2. Với từng phần sắp vẽ, mở CSS và JSX của đúng phần đó trong mã mẫu (file công thức ghi đường dẫn) rồi mới viết, không vẽ theo trí nhớ.
3. Vẽ đủ trạng thái trước khi làm đẹp: đang tải, lỗi + Thử lại, rỗng, lọc không ra, dữ liệu cũ, không có quyền.
4. Viết CSS bằng biến màu, kiểm cả sáng lẫn tối.
5. Đối chiếu danh sách kiểm ở cuối.

## Luật chung cho mọi style

### Bố cục và hình khối

- Từ trên xuống: header → (thanh ngữ cảnh) → hàng lọc / công cụ → nội dung. Header cao 64.
- Nội dung nền `--bg`, khối là thẻ `--surface` viền 1px `--border`. Trang không cuộn ngang; bảng và kanban cuộn trong khung của nó.
- **Tiêu đề khối nằm trong thẻ.** Không đặt `<h2>` lơ lửng trên nền trang phía ngoài thẻ.
- Hai thẻ cạnh nhau có phần đầu cao bằng nhau.
- Font Montserrat (400 / 500 / 700); số căn phải, `tabular-nums`; không font đơn cách cho số liệu.
- Nút, ô nhập bo 8 · thẻ con 10 · hộp thoại 16 · chip 999. Khoảng cách theo bội 2, hay dùng 6 · 8 · 10 · 12 · 14 · 16.
- Viền đứt = chỗ thêm mới, thả file hoặc thông báo cho quản trị. Icon SVG 24x24, nét 2, `currentColor`; không emoji, không thư viện icon.
- Bóng chỉ cho lớp nổi (riêng `tong-quan` có bóng nhẹ trên thẻ).

### Màu

- Chỉ dùng biến. Màu nhấn cho: nút chính, mục đang mở, focus, ô đang chọn, đồng hồ đang chạy.
- Ngữ nghĩa, luôn nền `-tint` + chữ `-text` cùng tông: xám = chưa làm · nhấn = đang làm · `--finance` = chờ duyệt / cảnh báo · `--danger` = trả lại, trễ hạn, xoá · `--attendance` = đã duyệt · `--success` = xong, lãi.
- Ngữ nghĩa chỉ cho nhãn trạng thái, số và thanh tiến độ. Đầu cột, đầu bảng không tô theo trạng thái. Một màn chỉ một kiểu đầu bảng.
- **Chữ đạt tương phản 4,5:1.** Nút đặc chữ trắng dùng biến `-solid`; chữ trên nền `-tint` dùng biến `-text`.
- Chế độ tối qua `html[data-theme="dark"]`, không viết màu riêng trong component.

### Chữ

Tiếng Việt có dấu, câu ngắn, nói thẳng việc gì xảy ra và làm gì tiếp: "Không tải được danh sách việc: …" + nút Thử lại. Nút là động từ ("Tạo", "Trả lại sửa", "Hoàn tác"); khi đang gửi đổi thành "Đang tạo…". Không emoji, không thuật ngữ lập trình.

### Hành vi bắt buộc

- **Không mất chữ.** Gửi lỗi thì giữ nguyên chữ; đóng lúc đang gõ dở thì hỏi lại ngay trong hộp ("Bỏ nội dung đang nhập?" · Nhập tiếp · Bỏ và đóng), không chồng thêm hộp thoại.
- **Không gửi hai lần.** Chặn bằng `useRef` (state cập nhật trễ), kèm state để khoá nút.
- **Chưa biết khác với rỗng.** Đang tải hoặc lỗi thì không hiện 0 hay "Chưa có".
- **Tải ngầm lỗi giữ dữ liệu cũ** và báo là dữ liệu cũ; tải lại ngầm khi quay về cửa sổ; bỏ kết quả về trễ (`AbortController`, số thứ tự lượt).
- **Phản hồi ngay** khi kéo thẻ / sửa dòng, lỗi thì trả về chỗ cũ và nói lý do.
- **Lưu:** tuỳ chọn đơn lưu ngay khi đổi; biểu mẫu nhiều ô đi cùng nhau có nút Lưu khoá đến khi có thay đổi.
- **Xoá** nêu tên đối tượng và hậu quả, có Hoàn tác khi làm được. Không `window.confirm / alert / prompt`.
- **Không giả vờ thành công:** phần chưa lưu được thì bấm vào phải báo rõ.
- **Quyền:** không được làm thì ẩn nút, trường thành chỉ xem. Máy chủ vẫn là nơi quyết định.
- **Bàn phím:** thứ bấm được là `button` / `input` thật; dòng, thẻ mở bằng Enter; Esc đóng lớp trên cùng; focus thấy rõ; nút chỉ có icon có `aria-label` nêu đối tượng.

### Viết code

- JavaScript + JSX, component hàm; không thư viện giao diện, không framework CSS, không store ngoài.
- Không chấm phẩy, nháy đơn, lùi 2 dấu cách; theo kiểu của file đang sửa.
- Mỗi file một việc: `components/` vẽ, `lib/use*.js` tải và thao tác, `lib/*Model.js` hàm thuần, `api.js` gọi máy chủ.
- Đầu file một chú thích tiếng Việt: file làm gì, ý nghĩa các prop không hiển nhiên. Chú thích trong thân chỉ giải thích *vì sao*.
- CSS thuần cạnh component, mỗi trang một tiền tố class; biến khai trên lớp gốc `.xx-page`. Inline style chỉ cho giá trị tính động.
- Ô ngày dùng component DatePicker chung nếu dự án có.

## Kiểm trước khi báo xong

- [ ] Đã nói đang dùng style nào; cả màn đúng một style (trừ khối nhúng).
- [ ] Tiêu đề khối nằm trong thẻ; đã mở mã mẫu của style để đối chiếu.
- [ ] Sáng và tối đều đọc được; 1920 và 1366; trang có bản di động thì thêm 375px.
- [ ] Đủ trạng thái: tải, lỗi + Thử lại, rỗng, dữ liệu cũ, không quyền.
- [ ] Mỗi vùng đúng một nút chính; bấm đúp không tạo hai bản ghi.
- [ ] Đóng lúc đang gõ dở có hỏi; lỗi máy chủ không làm mất chữ.
- [ ] Không màu cứng, không `window.confirm / alert / prompt`, không `div` bấm được.
- [ ] Đã mở thật bằng trình duyệt; chưa mở được thì nói rõ là chưa.
