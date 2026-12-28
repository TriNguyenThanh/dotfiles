# Style `tong-quan` (Bảng điều khiển)

Ít chữ, số lớn, đọc lướt được. Mã mẫu trong dezon-pro: `frontend/src/pages/QS/components/dashboard/` (`DashSummary.jsx`, `.qs-sm-h`). Số px là giá trị trong vùng QS (`zoom: .75`).

## Thẻ
- `--surface`, viền, **bo 16**, bóng `0 1px 2px rgba(15,23,42,.04), 0 8px 24px -12px rgba(15,23,42,.12)`, cách 12.
- Đầu thẻ không nền, không viền: đệm 16x18 0, tiêu đề 15/700, chú thích nhỏ bên cạnh.
- Lưới thẻ tự xuống hàng (`repeat(auto-fit, minmax(280px, 1fr))`).

## Số và biểu đồ
- Số KPI 22-26/600-700, `tabular-nums`; nhãn 11-12.5 muted đặt trên số; dòng so sánh nhỏ đặt dưới.
- Cột, thanh: `--dash-bar` / `--dash-bar-2`. Lãi, tăng: `--dash-profit`; lỗ: `--danger`; biên thấp: `--finance`.
- Ô chưa có nguồn số liệu: "—" mờ kèm "chưa có số liệu", không hiện 0.
- Danh sách trong thẻ: đầu cột nền `--surface-alt` chữ muted; rê chuột `--dash-soft`.

## Điều khiển
Chọn kỳ bằng segment (mục chọn nền tint); tối đa một nút chính trên trang. Bấm số hoặc cột để đi tới danh sách tạo ra nó.
