# Đào sâu một chức năng, module hoặc business flow

Vẫn theo các quy tắc trong `SKILL.md`. Không cần đã làm phần tổng quan; có `.feature-work/onboard.md` thì đọc để lấy ngữ cảnh.

Đầu ra: `.feature-work/onboard-<tên>.md`. File đã có thì làm tiếp.

## Bước 1. Khoanh vùng

Tìm điểm vào bằng chữ hiện trên giao diện, tên route, tên bảng hoặc tên module. Đưa người dùng 5-10 dòng: mục này là gì, gồm những file nào, điểm vào ở đâu, cái gì nằm ngoài phạm vi. Tên khớp nhiều chỗ thì hỏi.

**DỪNG**, chờ người dùng xác nhận đúng thứ họ muốn.

## Bước 2. Phân tích theo loại

**Chức năng** (một việc người dùng làm được, ví dụ "xóa việc"):

- Đi từ giao diện hoặc API → kiểm tra quyền → validate → xử lý → đọc ghi dữ liệu → việc kéo theo (thông báo, việc chạy nền).
- Các nhánh lỗi, bị từ chối, gửi trùng, làm đồng thời.
- Sơ đồ: `sequenceDiagram` cho luồng, cây quyết định cho các điều kiện.

**Module** (một thư mục hoặc gói code):

- Nó chịu trách nhiệm gì, và không chịu gì.
- Ai gọi vào (cổng công khai), nó gọi ra đâu, dữ liệu nào do nó quản.
- Điều luôn phải đúng mà code đang giữ. Sửa ở đây thì vỡ ở đâu.
- Sơ đồ: `flowchart` nơi gọi vào → module → phụ thuộc.

**Business flow** (quy trình qua nhiều bước, nhiều người, ví dụ "giao việc đến lúc trả thưởng"):

- Kể bằng lời nghiệp vụ trước, chỉ vào code sau.
- Bảng: bước, ai làm, điều kiện, dữ liệu đổi gì, vị trí code.
- Trạng thái nào chuyển sang đâu; hủy, trả lại, làm lại, lỗi giữa chừng thì sao.
- Sơ đồ: `stateDiagram-v2` cho trạng thái, `sequenceDiagram` nếu nhiều hệ thống trao đổi.

Code chỉ cho biết hệ thống **đang làm gì**, không cho biết nghiệp vụ **muốn gì**. Chỗ nào nhìn lạ thì ghi thành câu hỏi cho team, đừng tự đoán ý đồ.

## Bước 3. Kết lại

Cuối file ghi ba mục:

- **Đọc từng dòng:** vị trí, theo thứ tự nên đọc, mỗi chỗ một câu.
- **Chỗ đáng lo:** kèm hậu quả; không chắc thì ghi là cần xác minh.
- **Câu hỏi cho team.**

Test đang có cho mục này cũng là tài liệu: nêu test nào mô tả quy tắc nào, quy tắc nào chưa có test.

**DỪNG** cho người dùng hỏi tiếp.
