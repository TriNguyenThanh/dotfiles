# Công thức màn giao việc (từ Nhiệm vụ Marketing)

Áp cho mọi màn "danh sách bản ghi → mở ra làm → chuyển trạng thái": việc, yêu cầu, đơn, duyệt.
Mã mẫu trong dezon-pro: `frontend/src/pages/Marketing/` (`components/MktTasksTab.jsx`, `tasks/TaskList.jsx`, `tasks/tasks.css`, `MktBoard.jsx`, `MktTaskDrawer.jsx`, `MktModals.jsx`, `lib/useMkt*.js`, `lib/useTaskEdit.js`, `mktDemo.css`).

Mục lục: Hàng lọc · Danh sách · Kanban · Chi tiết · Đổi trạng thái · Tạo mới · Xoá · Sản phẩm và trao đổi · Lưu và dữ liệu.

## Hàng lọc

Một hàng, gập được, theo thứ tự: segment danh sách có số đếm ("Việc của tôi 4 · Cả team 12") → ô chọn lọc → ô chọn "Nhóm theo …" → ô tìm (`flex: 1 1 180px`) → segment kiểu xem (Bảng / Danh sách) ở cuối. Mở lần đầu là việc của chính người xem. Lựa chọn được nhớ.

## Danh sách

Mẫu: `components/tasks/TaskList.jsx` + `tasks.css`. Số px dưới đây là px thật (trang không zoom).

- Mỗi nhóm một thẻ bo 12, cách nhau 12. **Tên nhóm nằm trong thanh đầu thẻ**, cả thanh là nút gập: cao 44, đệm 6x12, nền `--dash-soft`, viền dưới (gập thì bỏ).
- Thanh đầu thẻ từ trái: ô icon 24 bo 8 nền `--surface-alt` (icon 14 theo kiểu nhóm: lịch / cờ / danh sách) · tên 14.5/700 · số đếm dạng viên 11/700 chữ accent nền tint · mũi tên gập ở mép phải, gập thì xoay -90°.
- Bảng: đầu navy-2, chữ trắng IN HOA 11/700, vạch ngăn cột; dòng đệm 8x12 chữ 13, rê chuột `--dash-soft`, dòng cuối không viền.
- Cột cố định bằng `colgroup` + `table-layout: fixed` để các nhóm thẳng hàng: Tên (kèm dòng phụ "page · loại") · Trạng thái · Người làm · Hạn · Giờ làm.
- Thao tác nhanh ngay trên dòng: nút tròn 28px (chạy / tạm dừng), `stopPropagation`; dòng không có nút vẫn chừa chỗ trống cùng cỡ để số không lệch. Ô trống "—" màu muted.
- Hạn trễ: đỏ đậm. Người làm: avatar tròn 26px chồng nhau, viền 2px màu thẻ.
- Dưới 600px: ẩn đầu bảng, mỗi dòng thành khối đệm 10x12, nhãn lấy từ `data-l`, canh trái, chữ thường.
- Không có việc nào: một thẻ, câu ở giữa, đệm 32.

## Kanban

Mẫu: `components/MktBoard.jsx` + `components/tasks/tasks.css`.

- Cột theo đúng thứ tự vòng đời, rộng tối thiểu 220, cách 12, cuộn ngang trong khung.
- Cột: nền `--surface-alt`, viền 1px, bo 12, `overflow: hidden`, đệm 0 8 8, thẻ cách 8.
- Đầu cột tràn hết bề ngang: **nền `--dash-navy-2`, chữ trắng 12.5/700, một màu cho mọi cột**, đệm 10x12. Sau tên là số đếm dạng viên (nền `rgba(255,255,255,.16)`, 10.5/600). Không chấm màu, không tô theo trạng thái.
- Thẻ: `--surface`, viền, bo 10, đệm 10, chữ 13 **thường (không in đậm)**. Chỉ có tên, người, hạn; chi tiết để trong ngăn mở ra. Rê chuột viền accent.
- Mỗi cột vẽ tối đa 40 thẻ, còn lại "+N task khác" (12, muted, ở giữa).
- Chỉ người có quyền mới kéo được. Thả xong thẻ nhảy sang cột mới ngay (vị trí tạm trong `moves`), lỗi hoặc huỷ thì về cột cũ.
- Giữ bản ghi lúc bắt đầu kéo trong `ref`, để tải ngầm giữa chừng không làm máy chủ so nhầm phiên bản.

## Chi tiết

Hộp lớn giữa màn hình `min(1240px, 100% - 40px)`, cao tối đa gần hết màn, hiện ngay dữ liệu đã có trong dòng rồi tải thêm phần còn lại (phần đang tải / lỗi báo riêng tại chỗ của nó).

Từ trên xuống:

1. Dòng mã phụ ("Team · T123") · khoảng trống · Xóa · Đóng.
2. Tên 18px, sửa tại chỗ: viền trong suốt, hiện viền khi rê / focus.
3. Thanh bước trạng thái: đã qua = tint, hiện tại = nền accent chữ trắng, bị trả lại = đỏ. Người có quyền bấm được bước; người khác chỉ xem.
4. Hàng hành động theo ngữ cảnh: chỉ những nút hợp trạng thái và quyền lúc này (Bắt đầu / Duyệt + Trả lại sửa / Đã đăng).
5. Hai cột 1.15fr / 1fr (một cột dưới 900px). Trái = làm bài: sản phẩm, trao đổi. Phải = thông tin: lưới nhãn 120px + giá trị, bảng giờ làm, chi phí, lịch sử gập trong `<details>`.

## Đổi trạng thái

Bước nào cần thêm dữ liệu thì hỏi bằng hộp nhỏ **đúng dữ liệu đó** (lý do trả lại, số sao, link bài), tiêu đề "Chuyển sang <trạng thái>" + tên việc. Bước không cần gì thì gửi luôn. Gửi lỗi: hộp vẫn mở, giữ chữ, hiện lỗi; bản ghi đã bị người khác đổi / xoá (409 / 404) thì khoá nút gửi.

## Tạo mới

- Focus sẵn ô tên; điền sẵn mặc định hợp lý (hạn = hôm nay + 2, giờ đăng 19:30, người đầu danh sách).
- Danh mục thiếu mục thì có "+ Thêm … mới…" ngay trong ô chọn, mở hàng nhập tại chỗ, không rời hộp.
- Placeholder là một ví dụ thật. Dưới form một câu nói điều sẽ tự xảy ra ("Người thực hiện nhận thông báo ngay").
- Chân: Hủy · Tạo. Đang dở mà đóng thì chân đổi thành câu hỏi; cho hai hàng `key` khác nhau để nút "Nhập tiếp" không bị React tái dùng thành nút gửi.
- Tạo xong: đóng, chuyển tới đúng danh sách chứa nó, mở chi tiết bản ghi mới.

## Xoá

Hộp nêu tên, liệt kê thứ mất theo, ảnh hưởng tới số liệu, và thời gian hoàn tác. Sau đó toast "Đã xóa … · Hoàn tác"; nhiều lần xoá thì mỗi mục một dòng có nút riêng.

## Sản phẩm và trao đổi

- Nộp bài: kéo thả, chọn file, dán Ctrl+V, dán link. Tải lên lần lượt, mỗi mục có trạng thái và nút Bỏ. Chặn trình duyệt mở file khi thả trượt ra ngoài.
- Các bản nộp xếp mới trước, kèm người, giờ, trạng thái duyệt, lý do trả lại.
- Trao đổi: ô chữ + Gửi; gõ `@` hiện danh sách người, chọn bằng ↑ ↓ Enter Tab, Esc đóng.
- Phần mới có giao diện mà máy chủ chưa lưu: bấm vào thì báo rõ là chưa lưu, giữ chữ. Không giả vờ thành công.

## Lưu và dữ liệu

- Ô chọn lưu ngay khi đổi; ô chữ lưu khi rời ô (Enter = rời ô, bỏ qua khi đang gõ dấu `isComposing`).
- Người khác vừa sửa cùng ô: giữ chữ mình, báo "Người khác vừa sửa ô này. Chữ bạn gõ vẫn còn, bấm Lưu lại để ghi đè".
- Thao tác trên một bản ghi chạy lần lượt (nối promise), mỗi lần gửi kèm `updatedAt` đang thấy để máy chủ trả 409 khi cũ.
- Mất phản hồi khi đổi trạng thái: đọc lại bản ghi trước khi báo lỗi, có thể máy chủ đã ghi.
- Hook tải trả cùng một hình: `{ status: 'loading' | 'ready' | 'error', data, error, stale, reload(quiet) }`.
