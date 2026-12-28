---
name: feature-spec
disable-model-invocation: true
description: Làm rõ yêu cầu còn mơ hồ, viết spec ngắn và tách feature thành các task nhỏ, mỗi task không quá khoảng 400 dòng code. Chỉ dùng khi người dùng gọi rõ tên skill này, trước khi code một feature lớn hoặc rủi ro.
---

# Spec và tách task

Đầu vào: tên feature dạng `chu-thuong-gach-ngang` và yêu cầu gốc. Thiếu thì hỏi.
Đầu ra: `.feature-work/<tên>/spec.md` và `.feature-work/<tên>/tasks.md`. Không viết code ứng dụng.

`.feature-work/` là thư mục làm việc cá nhân, Git bỏ qua nên công cụ tìm kiếm có thể không thấy: mở file theo đúng đường dẫn. Đọc `.feature-work/project.md` nếu có.

Việc nhỏ (sửa bug, đổi một chỗ) thì nói người dùng không cần skill này. Việc vừa một task và đã rõ yêu cầu thì đề nghị dùng thẳng `feature-build`.

## 1. Tìm chỗ phải đoán

Đọc code liên quan rồi đi thử từng bước như thể sắp triển khai. Mỗi chỗ phải tự đoán là một lỗ hổng của yêu cầu. Code trả lời được thì tự trả lời.

- **Đoán sai phải sửa nhiều** (cấu trúc dữ liệu, phân quyền, luồng chính, tích hợp ngoài): phải hỏi. Tối đa 7 câu, quan trọng nhất trước, câu nào cũng kèm phương án đề xuất.
- **Đoán sai sửa ít**: tự chọn và ghi thành giả định.

Câu hỏi cần người giao việc trả lời thì soạn sẵn một tin nhắn không dùng thuật ngữ kỹ thuật để người dùng gửi.

**DỪNG, chờ câu trả lời.** Không có câu nào phải hỏi thì nói vậy và đi tiếp.

## 2. Viết spec

Dùng mẫu [assets/spec.md](assets/spec.md), khoảng một trang. Tiêu chí nghiệm thu phải kiểm tra được đúng/sai.

**DỪNG, chờ người dùng duyệt spec.**

## 3. Tách task

Dùng mẫu [assets/tasks.md](assets/tasks.md).

- Mỗi task là một việc người dùng (hoặc hệ thống gọi đến) làm được và demo được. Không tách theo tầng kiểu "làm hết database rồi làm hết API".
- **Trần mỗi task: khoảng 400 dòng code thêm mới**, không tính test, tài liệu, lockfile và file tự sinh. Ước số dòng dựa trên code tương tự trong repo và ghi vào bảng.
- Task vượt trần thì thu hẹp hành vi, ví dụ: xem danh sách, rồi tạo, rồi sửa, rồi xóa, rồi lọc. Mỗi phần là một task.
- Task rủi ro hoặc mơ hồ nhất lên đầu. AC nào cũng phải thuộc ít nhất một task.

Kết thúc bằng danh sách task và lệnh để bắt đầu task 1.
