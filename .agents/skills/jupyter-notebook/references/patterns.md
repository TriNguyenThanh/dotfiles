# Mẫu cấu trúc notebook

## 1. Notebook thí nghiệm / khám phá dữ liệu

Người đọc là chính bạn trong tương lai hoặc đồng nghiệp cần tái lập kết quả.

1. **Tiêu đề + mục tiêu**: câu hỏi cần trả lời, giả thuyết, cách đánh giá.
2. **Cấu hình**: seed, đường dẫn, siêu tham số trong một cell.
3. **Import** và cố định seed.
4. **Dữ liệu**: nguồn, kích thước, kiểm tra thiếu/ngoại lai.
5. **Phương pháp**: từng bước nhỏ, mỗi bước một cell + một câu giải thích.
6. **Kết quả**: bảng/biểu đồ có nhãn; so sánh với baseline.
7. **Kết luận**: điều quan sát, hạn chế, bước tiếp theo.

Heuristic: nếu phải so nhiều biến thể, viết một hàm chạy thí nghiệm và gọi nhiều lần thay vì sao chép cell.

## 2. Notebook tutorial / giảng dạy

Người đọc là người học, chạy từng cell theo thứ tự.

1. **Bạn sẽ học được gì** (2-4 gạch đầu dòng) và yêu cầu trước.
2. Mỗi khái niệm: giải thích ngắn → ví dụ nhỏ nhất chạy được → ví dụ mở rộng.
3. Giữ output của ví dụ ngắn gọn, dễ đọc.
4. **Bài tập** có gợi ý (có thể kèm cell đáp án ẩn ở cuối).
5. **Tóm tắt** và tài liệu đọc thêm.

Heuristic: một cell code không nên dạy quá một ý. Đặt tên biến có nghĩa, tránh mẹo ngắn gọn khó hiểu.

## Checklist cuối cùng

- [ ] Restart kernel + Run All chạy hết không lỗi (`nb.py execute -i`)
- [ ] `nb.py validate` sạch
- [ ] Không có secret, đường dẫn cá nhân, dữ liệu nhạy cảm trong source hoặc output
- [ ] Cell đầu là markdown giới thiệu; cuối có kết luận/tóm tắt
- [ ] Biểu đồ có tiêu đề + nhãn trục; bảng không quá dài
- [ ] Thư viện cần thiết được liệt kê (cell cài đặt hoặc `requirements.txt`)
- [ ] Tên file mô tả nội dung (vd. `so-sanh-mo-hinh-nhan-dang.ipynb`)
