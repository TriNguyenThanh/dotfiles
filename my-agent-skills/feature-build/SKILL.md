---
name: feature-build
disable-model-invocation: true
description: Triển khai một task của feature, khoảng 400 dòng code mỗi chặng - plan, code, kiểm chứng, rồi dừng cho người dùng đọc diff trước khi commit. Chỉ dùng khi người dùng gọi rõ tên skill này.
---

# Triển khai một task

Mục tiêu: người dùng **tự kiểm soát được chất lượng** code trước khi nó vào lịch sử Git.

Đầu vào: tên feature và số task, ví dụ `dat-lai-mat-khau 1`. Thiếu thì hỏi. Mỗi lần gọi chỉ làm một task.

`.feature-work/` là thư mục làm việc cá nhân, Git bỏ qua nên công cụ tìm kiếm có thể không thấy: mở file theo đúng đường dẫn.

## Chuẩn bị

- Đọc hướng dẫn của dự án và `.feature-work/project.md`. Quy ước của dự án luôn được ưu tiên hơn skill này.
- Chưa có `project.md`: tìm lệnh test, lint, typecheck từ repo, ghi lại những lệnh đã chạy thử được và các bẫy đã gặp (dưới 30 dòng, không ghi secret).
- `git check-ignore -q .feature-work/project.md` thất bại nghĩa là Git chưa bỏ qua thư mục này: báo người dùng, không tự sửa `.gitignore`.
- Đọc `spec.md`, `tasks.md` và các file task đã xong. Không có spec thì xin người dùng mô tả, làm như task số 1.
- Xem `git status`. Có thay đổi chưa commit không thuộc task này thì hỏi người dùng trước, để không trộn vào task.
- Feature cũ có file `lat-<số>.md` thì coi đó là file của task cùng số và ghi tiếp vào đó, không tạo file mới.
- File `task-<số>.md` đã có thì làm tiếp từ chỗ dở. Code đã viết mà chưa commit thì kiểm chứng lại rồi sang bước 4.

## 1. Plan

Tạo `.feature-work/<tên>/task-<số>.md` từ [assets/task.md](assets/task.md). Ghi commit đầu task và commit gốc (cả hai là `git rev-parse HEAD` lúc này), hành vi của task (kể cả phân quyền và trường hợp lỗi), file sẽ sửa, code dùng lại, test cho từng AC, và **số dòng code ước tính**.

Ước tính vượt 400 dòng thì không code: đề xuất cách tách thành các task nhỏ hơn. Người dùng đồng ý thì cập nhật `tasks.md`.

Task rủi ro, hoặc người dùng muốn xem sơ đồ: vẽ sơ đồ logic theo [assets/so-do.md](assets/so-do.md) và đưa cùng plan.

**DỪNG, chờ người dùng duyệt plan.** Được duyệt thì ghi `Đã duyệt: <ngày>`. Không tự ghi khi chưa có câu trả lời.

Task rủi ro (đụng phân quyền, tiền, xóa dữ liệu hoặc cấu trúc database) mà có cả server lẫn giao diện thì chia hai chặng: server trước, giao diện sau. Mỗi chặng đi hết bước 2 đến 5.

## 2. Code

- Theo plan và pattern sẵn có. Viết test cùng lúc với code.
- Chỉ viết thứ AC cần. Không thêm tùy chọn, lớp trừu tượng hay tính năng "để sau này". Không refactor ngoài phạm vi. Không thêm thư viện khi chưa hỏi.
- Không đọc hoặc in nội dung `.env` và file chứa secret.
- Viết xong mỗi function xử lý (kèm test của nó) thì đếm số dòng của chặng:

  ```bash
  bash <thư mục skill>/scripts/count-lines.sh <commit gốc>
  ```

### Khi vượt trần 400 dòng

Trần là mốc kiểm tra, không phải lệnh cắt ngang. **Không dừng giữa một function**: viết cho xong function đang làm và test của nó, dù tổng thành 401 hay 500 dòng. Đếm lại, thấy vượt thì không viết function tiếp theo: kiểm chứng phần đã làm (bước 3) rồi dừng và báo cáo (bước 4).

Không nén dòng, bỏ xử lý lỗi hay dời code sang file test để lọt trần.

## 3. Kiểm chứng

Chạy test, lint, typecheck theo lệnh của dự án, rồi chạy thử tính năng thật nếu được. Chỉ in phần output cần thiết. Ghi lệnh và kết quả vào file task.

- Không xóa, bỏ qua hay nới lỏng test để cho qua.
- Cái nào không chạy được thì ghi `Không chạy được: <gì, vì sao>`. Không viết "đã test" khi chưa chạy.

Sau đó đọc lại toàn bộ diff một lượt: AC nào chưa đạt, trường hợp lỗi nào còn thiếu, có sai phân quyền, sai tiền, mất hoặc hỏng dữ liệu, lỗi chạy đồng thời không.

### Review độc lập

Chỉ với task rủi ro (đụng phân quyền, tiền, xóa dữ liệu hoặc cấu trúc database). **Gọi một lần khi cả task đã code xong**, không gọi ở mỗi chặng.

1. Ghi diff của cả task ra file, để subagent chỉ đọc cũng xem được:

   ```bash
   git diff <commit đầu task> > .feature-work/<tên>/task-<số>.diff
   ```

2. Giao cho một subagent mới, chỉ đọc (Claude Code: `feature-reviewer`). Đưa đường dẫn `spec.md`, file task, file diff, danh sách file đã đổi (kể cả file mới chưa được Git theo dõi, vì diff không có chúng) và [assets/review.md](assets/review.md). Không kể lại lập luận của bạn.
3. Sửa lỗi tìm được, chạy lại test. Bản sửa **đụng tới logic** thì gọi vòng hai, chỉ cho phần vừa sửa. Tối đa 2 vòng.
4. Ghi từng lỗi và cách xử lý vào file task. Phần sửa sau vòng cuối chưa được ai xem thì nói rõ ở bước 4.

Công cụ không có subagent thì bỏ qua và ghi là chưa được review độc lập.

## 4. Dừng cho người dùng đọc

Dừng ở đây khi task đã xong, hoặc khi chặng vượt trần dù task còn dở.

Task rủi ro, hoặc người dùng muốn xem sơ đồ: vẽ hoặc cập nhật sơ đồ logic, luồng và code theo [assets/so-do.md](assets/so-do.md), rồi tạo trang xem.

**Chưa commit.** Gửi người dùng đúng mẫu dưới, ngắn gọn. Sơ đồ nằm trong file riêng, không dán vào tin nhắn. Vị trí viết `đường/dẫn/file:dòng`, công cụ hỗ trợ thì viết thành link bấm được.

```
Task <số> (<đã xong / còn dở>). <N> dòng code, <M> file. Test: <kết quả>. Review: <đã review độc lập / chưa, vì sao>.

Sơ đồ: <đường dẫn file .html, bỏ dòng này nếu không vẽ>

Đoạn code này xử lý việc gì
- việc, bằng lời thường -> file:dòng (tên function)

Đọc từng dòng
- file:dòng - đổi gì - sai thì hậu quả gì

Bấm thử
- bước làm -> kết quả đúng trông thế nào

Lướt qua được
- file - một ý cần để ý

Chưa kiểm chứng
- ...

Bước tiếp theo
- còn function / việc gì, ước bao nhiêu dòng; xong task rồi thì nêu task kế
```

"Đọc từng dòng" gồm mọi thứ đụng phân quyền, tiền, xóa dữ liệu, database, API bên khác dùng, và chỗ bạn hoặc reviewer không chắc. Không có thì ghi "không có". Đừng nhét code thường vào đây: danh sách dài thì người dùng sẽ không đọc.

**DỪNG, chờ người dùng đọc diff và đồng ý commit.** Người dùng yêu cầu sửa thì sửa, chạy lại bước 3, rồi dừng ở đây lần nữa.

## 5. Commit

Chỉ khi người dùng đã đồng ý. Commit đúng những file của task theo quy ước của dự án, không dùng `--no-verify`. Không đưa `.feature-work/` vào commit, không nhắc tới nó trong code hay commit message. Không push.

**Task còn dở:** ghi vào file task phần đã xong, bước tiếp theo, và thay `Commit gốc` bằng commit vừa tạo (giữ nguyên `Commit đầu task`) để chặng sau đếm lại từ 0. Người dùng muốn làm tiếp mà chưa commit thì giữ nguyên commit gốc, và dừng lần nữa khi có thêm 400 dòng.

**Task đã xong:** đổi trạng thái trong `tasks.md`, ghi vào file task những điều task sau cần biết. Rồi **DỪNG**, gợi ý người dùng `/clear` trước khi làm task kế, kèm sẵn lệnh.

## Khi gặp chỗ chưa rõ giữa chừng

- Dễ sửa lại: tự chọn phương án hợp lý, ghi vào file task, làm tiếp.
- Tốn kém nếu sai: dừng, hỏi kèm đề xuất.
- Đổi phạm vi: dừng. Người dùng đồng ý rồi mới cập nhật `spec.md` và `tasks.md`.
