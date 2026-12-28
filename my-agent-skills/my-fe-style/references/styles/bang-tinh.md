# Style `bang-tinh` (tab QS)

Dày thông tin, phẳng, navy. Mã mẫu trong dezon-pro: `frontend/src/pages/QS/`. Số px là giá trị CSS trong vùng QS (`zoom: .75`, khung hiện x 0,75);
trang không zoom thì khung x 0,75 làm tròn, cỡ chữ giữ nguyên.

## Khung
- Header: ô icon nền tint, tên trang 14.5/700, vạch dọc, tab 13/600; tab mở = nền `--dash-accent-tint` chữ `--dash-accent`, bo 8, không gạch chân.
- Băng navy khi có ngữ cảnh cần thấy liên tục, tối đa một: `linear-gradient(90deg, var(--dash-navy), var(--dash-navy-2))`, chữ trắng, đối tượng đang chọn + số tổng.
- Thanh công cụ nền `--dash-soft`, nút icon 28-30 bo 7, vạch ngăn 1x20.
- Khối bo 12, cách 12, không bóng. Cột trái (danh mục, bộ lọc) là khối riêng.

## Đầu thẻ
| Khối | Mẫu | Đầu thẻ |
| --- | --- | --- |
| Thẻ chứa bảng / biểu mẫu | `.qsa-card-h` (`components/admin/UsersCard.jsx`) | nền `--dash-soft`, viền dưới, đệm 12x16; ô icon 32 bo 9 nền `--surface-alt`; tiêu đề 14.5/700; nút ở mép phải |
| Hộp hẹp ở cột bên | `.qs-po-box-head` (`components/PurchaseTab.jsx`) | cao 34, viền dưới; icon 15 + chữ đậm 13.5 + số đếm |

Bảng dính ngay dưới đầu thẻ; chú thích là chân thẻ (nền `--dash-soft`, viền trên, 12 muted).

## Bảng
- Đầu nền `--dash-navy-2`, chữ trắng IN HOA 700, dính khi cuộn, vạch ngăn cột `rgba(255,255,255,.16)` chừa 8px trên dưới.
- Ô 11.5-13, đệm sát; rê chuột `--dash-soft`; dòng chọn tint; không zebra.
- Dòng nhóm nền `--surface-alt` đậm; dòng tổng nền tint, viền trên 2px navy-2.

## Điều khiển
Nút cao 32 (thanh công cụ 24-28), 13/600, bo 8; mỗi vùng một nút chính. Chip lọc trên thanh công cụ đang bật = nền navy chữ trắng.
