# Sơ đồ hỗ trợ đọc code

Chỉ vẽ cho task rủi ro, hoặc khi người dùng yêu cầu. Lưu vào `.feature-work/<tên>/task-<số>-so-do.md`, chỉ dùng Mermaid.

## Ba loại sơ đồ

Bỏ loại nào không có gì để vẽ, ví dụ task không rẽ nhánh thì không cần sơ đồ logic.

| Sơ đồ | Trả lời câu hỏi | Vẽ lúc nào |
|---|---|---|
| Logic | Ai được làm gì, nhánh nào bị từ chối, trạng thái nào đổi sang đâu | Ở bước plan; code xong thì sửa theo code thật |
| Luồng | Một thao tác đi từ giao diện qua đâu, dữ liệu ghi ở đâu | Trước khi dừng cho người dùng đọc |
| Code | Function nào gọi function nào, cái gì mới, cái gì bị sửa | Trước khi dừng cho người dùng đọc |

## Quy tắc

- Sơ đồ luồng và sơ đồ code **vẽ theo code thật**, không theo plan.
- Sơ đồ logic vẽ đủ nhánh lỗi và nhánh bị từ chối quyền. Nhánh đáng lẽ phải có mà code chưa có thì không vẽ như đã có: ghi vào "Đọc từng dòng". Code khác sơ đồ lúc plan thì nói rõ khác chỗ nào.
- Tối đa khoảng 12 ô mỗi sơ đồ, nhiều hơn thì tách theo thao tác. Mỗi ô là một bước có ý nghĩa bằng lời thường.
- Vị trí trong ô viết `đường/dẫn/file:dòng`, tính từ gốc repo. Dưới mỗi sơ đồ liệt kê lại các vị trí trong dấu backtick để bấm được. Lúc plan, code chưa có thì chỉ ghi tên file hoặc function, không ghi số dòng.
- Ô của `flowchart` gắn một loại: `ky` (phải đọc từng dòng), `moi`, `sua`, `cu` (không đổi). Không tự khai báo `classDef`. Chữ trong ô luôn đặt trong dấu ngoặc kép.

## Mẫu

Logic:

```mermaid
flowchart TD
    A["Yêu cầu sửa lương"]:::cu --> B{"Là Head của công ty này?"}:::ky
    B -- không --> C["Trả 403"]:::ky
    B -- có --> D{"Tháng đã chốt?"}:::moi
    D -- rồi --> E["Trả 409"]:::moi
    D -- chưa --> F["Ghi lương"]:::ky
```

Trạng thái đổi qua lại thì dùng `stateDiagram-v2` thay cho cây quyết định.

Luồng:

```mermaid
sequenceDiagram
    participant UI as Giao diện
    participant API
    participant DB
    UI->>API: Lưu lương
    API->>API: Kiểm tra quyền
    API->>DB: Ghi bảng lương
    API-->>UI: Lương mới
```

Code:

```mermaid
flowchart LR
    A["updateSalary<br/>api/salary.go:42"]:::moi --> B["requireHead<br/>access/service.go:90"]:::cu
    A --> C["saveSalary<br/>salary/store.go:18"]:::ky
```

## Tạo trang xem

```bash
bash <thư mục skill>/scripts/view-map.sh .feature-work/<tên>/task-<số>-so-do.md
```

Script báo vị trí không tồn tại thì sửa rồi chạy lại. Đưa người dùng đường dẫn file `.html`. Trang cần mạng để vẽ. Script chỉ kiểm tra vị trí có thật, không kiểm tra sơ đồ đúng logic.
