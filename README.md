# Hệ thống quản lý đặt đồ ăn thức uống cho quán cafe (BTL2 - Hệ Cơ Sở Dữ Liệu)

Dự án Bài tập lớn môn **Hệ Cơ Sở Dữ Liệu (HK261 - Nhóm 2)**: ứng dụng web Next.js kết hợp cơ sở dữ liệu Microsoft SQL Server 2022 chạy trên Docker.

---

## 1. Cấu trúc thư mục

```text
.
├── app/                         # Mã nguồn Web App (Next.js 16 + React 19 + Tailwind CSS v4 + mssql)
│   ├── app/                     # App Router pages, API Route Handlers (api/), components và lib/
│   ├── Dockerfile               # Image chạy Next.js dev server
│   └── package.json
├── database/
│   ├── sql/
│   │   ├── 01_create_table.sql     # Tạo DB AssignmentDB, 31 bảng và 28 CHECK constraints
│   │   ├── 02_seed_data.sql        # Dữ liệu mẫu cho 31 bảng
│   │   ├── 03_create_index.sql     # 3 chỉ mục Nonclustered tối ưu truy vấn
│   │   ├── 04_queries.sql          # 5 câu truy vấn Phần 1.3
│   │   ├── 05_procedures.sql       # 3 thủ tục CRUD SanPham (Phần 2.1)
│   │   ├── 06_triggers.sql         # 2 trigger Phần 2.2 (PhanCongCa, DongDonHang -> DonHang)
│   │   ├── 07_procedures.sql       # 2 thủ tục Phần 2.3 (sp_DoiDiemLayVoucher, sp_BaoCaoHoatDongHoiVien)
│   │   ├── 08_functions.sql        # 2 hàm Phần 2.4 (fn_TinhTongGiamGiaDonHang, fn_LayVoucherKhaDungChoDonHang)
│   │   ├── 09_app_triggers.sql     # Trigger bổ trợ Phần 3 & 4.1 (trg_KhachHang_DongBoHang)
│   │   ├── demo_nearest_shop/      # SQL bổ sung để demo tìm chi nhánh gần nhất
│   │   │   ├── 01_add_spatial_column.sql
│   │   │   ├── 02_seed_spatial_locations.sql
│   │   │   ├── 03_create_spatial_index.sql
│   │   │   ├── 04_nearest_shop_procedure.sql
│   │   │   ├── 05_sync_spatial_trigger.sql
│   │   │   └── 06_benchmark_spatial_vs_haversine.sql
│   │   └── Huy_extend.sql          # Truy vấn, thủ tục và trigger mở rộng Phần 4.2–4.4
│   └── tests/                      # Bộ script kiểm thử (test_1_1..test_2_4, test_nearest_shop, ...)
├── docs/
│   ├── 1.2.md .. 2.4.md            # Tài liệu chi tiết từng phần & hướng dẫn guide.md
│   ├── BTL1_Nhom2.pdf              # Báo cáo BTL1 (EERD, Mapping 31 bảng)
│   └── Requirement.pdf             # Đề bài & hướng dẫn BTL2
├── docker-compose.yaml             # Cấu hình chạy SQL Server (btl_mssql) và Web App (btl_app)
└── .env.sample                     # File biến môi trường mẫu
```

---

## 2. Yêu cầu chuẩn bị

- **Docker** và **Docker Compose** (Docker Desktop trên Windows/macOS hoặc Docker Engine + Compose plugin trên Linux).
- _(Tùy chọn)_ Công cụ quản trị SQL Server để xem dữ liệu và chạy truy vấn: **Azure Data Studio**, **SSMS**, **DBeaver**, hoặc extension **SQL Server (mssql)** trên VS Code.
- _(Lưu ý cho Windows)_ Nên clone repo và chạy bên trong filesystem của **WSL2** (ví dụ `~/code/...`) để hot-reload của Next.js hoạt động ổn định và nhanh hơn.

---

## 3. Hướng dẫn chạy bằng Docker

### Bước 1: Tạo file `.env`

Tại thư mục gốc của dự án, sao chép file `.env.sample` thành `.env`:

```bash
cp .env.sample .env
```

Kiểm tra nội dung file `.env` (có thể đổi mật khẩu nếu muốn, nhưng **bắt buộc** thỏa độ phức tạp của SQL Server: tối thiểu 8 ký tự, gồm chữ hoa, chữ thường, chữ số và ký tự đặc biệt):

```env
SA_PASSWORD=superSecretPasswork@123
DB_NAME=AssignmentDB
```

---

### Bước 2: Build và khởi động các container

Chạy lệnh sau tại thư mục gốc (chứa `docker-compose.yaml`):

```bash
docker compose up --build -d
```

- Container **`btl_mssql`** (SQL Server 2022) sẽ khởi động trước và kiểm tra trạng thái qua healthcheck (`sqlcmd`).
- Sau khi `btl_mssql` đạt trạng thái `healthy`, container **`btl_app`** (Next.js dev server) sẽ tự động chạy.

Kiểm tra trạng thái các container:

```bash
docker compose ps
```

Xem log realtime nếu cần kiểm tra quá trình khởi động:

```bash
docker compose logs -f
```

---

### Bước 3: Khởi tạo Database, dữ liệu mẫu và các đối tượng SQL

SQL Server trong container chỉ mount thư mục `./database` vào `/scripts` chứ **không tự động chạy script SQL** khi khởi động lần đầu. Để ứng dụng Web hoạt động đầy đủ (bảng, dữ liệu mẫu, chỉ mục, thủ tục, trigger, hàm), hãy chạy lần lượt các file SQL theo đúng thứ tự bằng 1 trong 2 cách sau:

#### Cách 1: Chạy trực tiếp qua `sqlcmd` trong container (khuyên dùng)

Thay `<SA_PASSWORD>` bằng giá trị `SA_PASSWORD` trong file `.env` của bạn (mặc định là `superSecretPasswork@123`):

```bash
for f in \
  01_create_table.sql \
  02_seed_data.sql \
  03_create_index.sql \
  05_procedures.sql \
  06_triggers.sql \
  07_procedures.sql \
  08_functions.sql \
  09_app_triggers.sql \
  Huy_extend.sql
do
  docker exec -i btl_mssql /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P "<SA_PASSWORD>" \
    -C -b -i "/scripts/sql/$f"
done
```

_(File `04_queries.sql` chứa 5 câu `SELECT` minh họa Phần 1.3 và các file trong `database/tests/` dùng để kiểm thử từng phần.)_

Kiểm tra lại danh sách bảng đã tạo trong `AssignmentDB`:

```bash
docker exec -it btl_mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "<SA_PASSWORD>" \
  -C -d AssignmentDB -Q "SELECT name FROM sys.tables ORDER BY name;"
```

#### Cách 2: Chạy bằng GUI (SSMS / Azure Data Studio / DBeaver / VS Code)

Kết nối vào SQL Server theo thông số:

- **Server / Host:** `127.0.0.1` (hoặc `localhost`)
- **Port:** `1435` _(map từ port `1433` trong container để tránh đụng SQL Server trên máy host; bên trong mạng Docker thì `app` vẫn kết nối tới `mssql:1433`)_
- **Authentication:** SQL Login
- **Username:** `sa`
- **Password:** giá trị `SA_PASSWORD` trong `.env`
- **Trust Server Certificate:** `True` (bật nếu công cụ yêu cầu)

Sau khi kết nối, mở và nhấn **Run / Execute** lần lượt các file trong `database/sql/`: `01_create_table.sql` → `02_seed_data.sql` → `03_create_index.sql` → `05_procedures.sql` → `06_triggers.sql` → `07_procedures.sql` → `08_functions.sql` → `09_app_triggers.sql` (và `Huy_extend.sql` cho Phần 4.2–4.4).

#### Demo tìm chi nhánh gần nhất (phần mở rộng)

Sau khi khởi tạo schema và dữ liệu mẫu chính, chạy lần lượt các script trong `database/sql/demo_nearest_shop/`: `01_add_spatial_column.sql` → `02_seed_spatial_locations.sql` → `03_create_spatial_index.sql` → `04_nearest_shop_procedure.sql` → `05_sync_spatial_trigger.sql`. Các script này bổ sung riêng phần spatial (`ChiNhanh.ViTri`, `SIX_ChiNhanh_ViTri`, `dbo.sp_TimChiNhanhGanNhat`, trigger đồng bộ `dbo.trg_ChiNhanh_SyncViTri`) và mở rộng thêm 4 chi nhánh demo (`CN05`–`CN08`, `MaQuanLy = NULL`, kèm SĐT, thực đơn và `ViTri`) để khớp hoàn toàn dữ liệu mẫu trên bản đồ, không thay đổi ba script khởi tạo chính ở trên. Script `06_benchmark_spatial_vs_haversine.sql` tạo bảng riêng `dbo.ChiNhanhBenchmark` (200.000 điểm giả lập) để đo kiểm Haversine vs Spatial Index. Kiểm thử thủ tục và trigger bằng `database/tests/test_nearest_shop.sql`.

API `/api/chi-nhanh/gan-nhat` mặc định gọi trực tiếp SQL Server (`USE_MOCK_SPATIAL = false` trong `app/app/api/chi-nhanh/gan-nhat/route.ts`), nên cần chạy 5 script `01`–`05` trên trước khi mở trang `/tim-chi-nhanh` (có thể đổi `USE_MOCK_SPATIAL = true` nếu muốn chạy thuần mock).

---

### Bước 4: Truy cập ứng dụng Web

Mở trình duyệt và truy cập:

- **Web App:** <http://localhost:3000>
- **Kiểm tra kết nối DB (Health Check):** <http://localhost:3000/api/health>

Ứng dụng kết nối trực tiếp tới SQL Server (`AssignmentDB`) thông qua Next.js Route Handlers (`app/app/api/**`) và driver `mssql` (`app/app/lib/db.ts`), gồm 3 màn hình nghiệp vụ chính:

- `/quan-ly-san-pham`: Quản lý Danh mục & Sản phẩm (sử dụng 3 thủ tục CRUD Phần 2.1).
- `/dat-hang`: Thực đơn, Giỏ hàng & Đặt hàng (kích hoạt Trigger Phần 2.2.b, Trigger đồng bộ hạng Phần 4.1 và gọi 2 Hàm Phần 2.4).
- `/hoi-vien`: Thông tin Hội viên, Ví Voucher, Đổi điểm & Báo cáo hoạt động (sử dụng 2 Thủ tục Phần 2.3).

---

## 4. Các thao tác Docker thường dùng & Lưu ý

### Dừng hệ thống (giữ lại dữ liệu DB)

```bash
docker compose down
```

### ⚠️ Lưu ý khi cài thêm thư viện npm cho `app/`

Container `btl_app` đã được cấu hình tự kiểm tra hash của `app/package-lock.json` khi khởi động và tự chạy `npm ci` nếu có thay đổi dependency.

- Nếu bạn cài thêm package mới, chạy `docker compose exec app npm install <ten-package>` hoặc `docker compose up -d --force-recreate app` sau khi `git pull`.
- **KHÔNG** dùng `docker compose down -v` vì cờ `-v` sẽ xóa luôn volume `mssql_volume` làm mất toàn bộ dữ liệu SQL Server.

### Reset toàn bộ dữ liệu DB để chạy lại từ đầu

```bash
docker compose down
docker volume rm db-assignment2_mssql_volume
docker compose up -d
```

_(Tên volume có thể khác tùy tên thư mục gốc; kiểm tra bằng `docker volume ls`.)_

---

## 5. Chạy Next.js trực tiếp trên máy (chỉ dùng Docker cho SQL Server)

Nếu bạn chỉ muốn chạy SQL Server bằng Docker và chạy `app/` trực tiếp bằng Node.js trên máy host:

```bash
# 1. Chỉ bật SQL Server trong Docker
docker compose up -d mssql

# 2. Cài dependencies và chạy Next.js trên máy host
cd app
npm ci
npm run dev
```

Ứng dụng sẽ chạy tại <http://localhost:3000> và tự động đọc `SA_PASSWORD`, `DB_NAME` từ file `.env` ở thư mục gốc để kết nối tới SQL Server tại `127.0.0.1:1435`.
