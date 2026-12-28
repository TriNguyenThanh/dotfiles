---
name: repo-onboard
disable-model-invocation: true
description: Review một hệ thống có sẵn bằng cách đọc code để người mới hiểu nhanh - tổng quát cả hệ thống, hoặc đào sâu một chức năng, module hay business flow - kèm sơ đồ. Không chạy repo trừ khi được yêu cầu. Chỉ dùng khi người dùng gọi rõ tên skill này.
---

# Review hệ thống có sẵn

Mục tiêu là **người dùng hiểu hệ thống**, không phải viết ra thật nhiều tài liệu. Đi từng chặng, hết chặng thì dừng để người dùng hỏi và chọn hướng đào tiếp.

## Chọn chế độ

- Người dùng nêu **một chức năng, module hoặc business flow** (ví dụ "tính lương", "module phân quyền", "luồng duyệt việc"): làm theo [assets/dao-sau.md](assets/dao-sau.md), không chạy 4 chặng dưới.
- Không nêu gì: review tổng quát theo 4 chặng.

Đầu ra của review tổng quát: `.feature-work/onboard.md`, ghi chú để người dùng đọc lại, khoảng hai trang. File đã có thì làm tiếp từ chặng chưa xong.

## Quy tắc

- **Chỉ đọc code. Không cài đặt, không chạy app, test, build hay migration** trừ khi người dùng yêu cầu (xem "Khi được yêu cầu chạy").
- Không sửa file của dự án. Nếu `git check-ignore -q .feature-work/onboard.md` thất bại thì thêm `.feature-work/` vào `.git/info/exclude` (chỉ có hiệu lực trên máy này) và báo người dùng.
- Không đọc hoặc in nội dung `.env` và file chứa secret.
- Không đọc cả repo. Mở đúng file cần cho chặng đang làm.
- Mỗi khẳng định về code kèm `đường/dẫn:dòng`. Suy đoán thì ghi rõ là suy đoán. Vì không chạy, hành vi lúc chạy là suy ra từ code.
- Tin code hơn tài liệu. Chỗ hai bên lệch nhau thì ghi lại.
- Trả lời trong chat ngắn, chi tiết để trong `onboard.md`.

## Chặng 1. Tổng quan

Đọc README, file hướng dẫn, manifest (`package.json`, `go.mod`, ...) và cây thư mục cấp một, hai. Xem file hay bị sửa:

```bash
git log --since='6 months ago' --format= --name-only | grep . | sort | uniq -c | sort -rn | head -20
```

Ghi: hệ thống làm gì, ai dùng, gồm những phần nào và nối nhau ra sao (một sơ đồ `flowchart`), điểm vào ở đâu, chỗ nào hay bị sửa.

**DỪNG.** Hỏi người dùng muốn đào phần nào.

## Chặng 2. Dữ liệu

Đọc schema hoặc migration. Vẽ `erDiagram`, mỗi bảng một câu nó lưu gì. Quá 12 bảng thì chia tầng (xem "Sơ đồ").

**DỪNG** cho người dùng hỏi.

## Chặng 3. Luồng chính

Đề xuất 3 thao tác tiêu biểu để người dùng chọn. Lần theo thao tác được chọn: giao diện → API → kiểm tra quyền → xử lý → database. Vẽ `sequenceDiagram`, đánh dấu chỗ kiểm tra quyền.

**DỪNG** cho người dùng hỏi hoặc chọn thêm luồng.

## Chặng 4. Phân quyền và chỗ đáng lo

- Ai được làm gì, kiểm tra ở đâu (bảng vai trò × thao tác).
- Tích hợp bên ngoài và việc chạy nền.
- Chỗ đáng lo, xếp nặng nhất trước: đường đọc ghi không thấy kiểm tra quyền, phần không có test, code lặp hoặc bỏ dở, tài liệu lệch code. Mỗi mục kèm vị trí và hậu quả. Chỉ ghi thứ đã mở code xem; không chắc thì ghi là cần xác minh.

Kết thúc bằng danh sách nên đọc từng dòng, theo thứ tự.

## Sơ đồ

Mỗi sơ đồ tối đa khoảng 12 ô, chữ bằng lời thường, vẽ theo code thật. Dưới sơ đồ liệt kê vị trí trong dấu backtick.

### Khi dự án lớn

12 ô là giới hạn của **một** sơ đồ, không phải của cả hệ thống. Vượt thì chia tầng, không nhồi và không lặng lẽ bỏ bớt:

- **Tầng 1, bản đồ:** mỗi ô là một nhóm (module hoặc miền nghiệp vụ), chỉ vẽ quan hệ giữa các nhóm. Với dữ liệu, mỗi ô là một nhóm bảng, dùng `flowchart`.
- **Tầng 2, phóng to:** một sơ đồ cho một nhóm. Chỉ vẽ nhóm người dùng chọn hoặc nhóm liên quan việc sắp làm, không vẽ trước tất cả.
- Nhóm nào còn quá 12 ô thì tách tiếp theo thao tác hoặc theo nhóm con.
- Dưới mỗi sơ đồ ghi `Chưa vẽ: ...` nêu phần bị gom hoặc để ngoài. Đã xem hết thì ghi `Chưa vẽ: không`.

Khi đó `onboard.md` chỉ giữ bản đồ tầng 1 và mục lục, mỗi nhóm đã phóng to nằm trong file `onboard-<nhóm>.md` riêng. Repo gồm nhiều ứng dụng thì hỏi người dùng bắt đầu từ ứng dụng nào.

Chỉ ghi file markdown. **Không tạo file HTML** trừ khi người dùng yêu cầu; khi đó dùng script `view-map.sh` (trong `scripts` của skill `feature-build`, cạnh thư mục của skill này):

```bash
bash <thư mục skill feature-build>/scripts/view-map.sh .feature-work/onboard.md
```

Có công cụ tra quan hệ code (ví dụ GitNexus đã index repo) thì dùng nó để tìm nơi gọi và luồng, rồi mở code để kiểm tra lại. Không tự index khi chưa hỏi, vì việc index có thể ghi thêm file vào repo.

## Khi được yêu cầu chạy

Đây là code người dùng mới nhận: đọc script trước khi chạy, kể cả script chạy tự động lúc cài. Nói rõ lệnh sẽ làm gì. Không chạy lệnh nối tới database hoặc dịch vụ thật.

Ghi lệnh nào chạy được, lệnh nào không và vì sao vào `.feature-work/project.md` (dưới 30 dòng, `feature-build` đọc lại file này).
