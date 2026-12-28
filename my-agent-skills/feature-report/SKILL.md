---
name: feature-report
disable-model-invocation: true
description: Viết mô tả PR cho cả feature khi các task đã xong. Chỉ dùng khi người dùng gọi rõ tên skill này.
---

# Mô tả PR

Đầu vào: tên feature. Thiếu thì hỏi.

1. Đọc `.feature-work/<tên>/spec.md` và `tasks.md` (mở theo đúng đường dẫn, Git bỏ qua thư mục này). Còn task chưa xong thì báo trước.
2. Chạy test, lint, typecheck một lần theo lệnh của dự án.
3. Xem `git log` và `git diff --stat` so với nhánh gốc. Chỉ đọc file khi cần để viết đúng.
4. Viết mô tả PR ngay trong câu trả lời để người dùng dán:
   - Tóm tắt cho người không rành kỹ thuật.
   - Thay đổi chính.
   - Cách kiểm tra.
   - Rủi ro và việc còn lại.

Việc chưa làm hoặc chưa kiểm chứng phải ghi rõ là chưa. Không trỏ tới file trong `.feature-work/`. Tìm thấy lỗi thì báo, không tự sửa. Không push, không tạo PR.
