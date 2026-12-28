# Style `thoang` (trang Cài đặt)

Rộng rãi, ít đường kẻ, màu theo người dùng. Cho màn **chỉnh tuỳ chọn và biểu mẫu**. Số px là px thật.
Mã mẫu trong dezon-pro: `frontend/src/pages/CaiDat/` (`CaiDat.jsx`, `CaiDat.css`, `components/shared.jsx`).

Mục lục: Khung trang · Thẻ · Điều khiển · Lưu · Bảng và quản trị · Ràng buộc trong dezon-pro.

## Khung trang
- Header 64: tên trang 14.5/700 + một dòng mô tả 12 muted, nút sáng / tối ở phải. Không tab ngang.
- Hai cột cách 12: **menu trái rộng 250** đứng yên, cột nội dung tự cuộn.
- Menu là thẻ bo 14, đệm 10. Mục: icon 16 + chữ 13/600 muted, đệm 9x14, bo 8; mục mở = nền tint chữ màu nhấn. Đầu mục nhóm 13.5 đậm IN HOA, vạch ngăn phía trên.
- Mục không có quyền thì không có trong menu; mở thẳng được bằng `?tab=<khoá>`; mục đã mở giữ trong cây, ẩn bằng `display` để không mất chữ.
- Màu nhấn `--primary` (đổi theo màu chủ đạo người dùng chọn).

## Thẻ
- `--surface`, viền, bo 14, đệm 22x24, cách nhau 16. **Không thanh đầu**: tiêu đề 14.5/700 trong thẻ; mô tả 12 muted ngay dưới, cách 16 tới nội dung.
- Thẻ danh sách: đệm 6x20x8, hàng đầu là tên 13/700 + nút thêm nhỏ ở phải.
- **Dòng cài đặt**: trái tên 13/600 + mô tả 11.5 muted, phải một điều khiển; đệm 14 0, viền dưới, dòng cuối không viền.
- Cụm lựa chọn: nhãn 13/600, mô tả 11.5, cách cụm trên 18. Mô tả nói hậu quả và phạm vi ("Chỉ ẩn khỏi menu, không đổi quyền").

## Điều khiển
| Nhu cầu | Dùng | Kích thước |
| --- | --- | --- |
| Bật / tắt, hiệu lực ngay | Công tắc bên phải dòng (`button role="switch"`) | 38x22, núm 18 |
| Nhiều mục tick | Ô tick có mô tả; lựa chọn con thụt 25, hiện khi cha bật; đã bao gồm bởi cha thì tick và khoá | ô 16 |
| Một trong vài (chữ) | Radio dọc | |
| Một trong vài (nhìn mới hiểu) | Thẻ chọn có hình xem trước, đang chọn viền màu nhấn + dấu tích; chứa radio thật hoặc là `button aria-pressed` | bo 10-12 |
| Một trong nhiều | Ô chọn nền `--surface-alt` | rộng 320 |
| Ẩn / hiện từng mục | Chip: bật = tint + "✓", tắt = gạch ngang muted; không cho tắt mục cuối | cao 30 |
| Mức liên tục | Thanh trượt, nút − / +, số % | thanh 190, nút 28 |
| Phím tắt | Tên + phím trong `kbd` | 11/700 |

## Lưu
- Công tắc, tick, ô chọn, thẻ chọn: lưu ngay, không nút Lưu.
- Hồ sơ, mật khẩu: nút chính chân thẻ bên phải, khoá (opacity .55) đến khi có thay đổi, đang gửi "Đang lưu…"; kết quả ở hộp nền `-tint` ngay trên nút.
- Ô chỉ admin đổi được: chỉ đọc (nền `--surface`, chữ muted) kèm câu nói ai đổi. Nhãn ô 12/600 muted trên ô, cách 6; các ô cách 14.

## Bảng và quản trị
- Bảng ngắn trong thẻ: hàng tiêu đề IN HOA 10.5 muted, không nền, viền dưới; ma trận quyền nền `--surface-alt`, cột tên và hàng đầu dính.
- Thanh "mặc định toàn hệ thống" (chỉ quản trị cao nhất): viền đứt màu nhấn, nền tint, bo 12, đệm 10x14.

## Ràng buộc trong dezon-pro
- `liquid-glass.css` bắt thẻ và header theo **chuỗi style inline** (`var(--surface)`, `border-radius: 14px`, `height: 64px`): giữ `cardStyle` inline,
  thẻ mới dùng lại `Section`; muốn chuyển sang class thì sửa cùng `liquid-glass.css` và thử hai giao diện kính.
- Dùng lại `Section`, `Group`, `Check`, `Radios`, `Choices`, `Select`, `ToggleSwitch`, `RowText`, `Field`.
- Mã mẫu còn chỗ không nên chép: công tắc, ô ma trận, thẻ chọn là `div` / `span` bấm được; `window.confirm / prompt`; mục dữ liệu mẫu có nút không làm gì.
