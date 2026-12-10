# Hướng dẫn Thực thi, Kiểm thử & Chụp ảnh Báo cáo trên SSMS (Phần 1.1 → 2.4)

Tài liệu này hướng dẫn từng bước để bạn tự chạy lại toàn bộ CSDL từ đầu trên **SQL Server Management Studio (SSMS)**, đối chiếu kết quả kiểm thử từng mục theo [Requirement.pdf](./Requirement.pdf) và chụp đầy đủ ảnh minh họa để ghép vào báo cáo cuối.

> **Trạng thái xác minh:** Các script phần 1.1 → 2.4 bản gốc đã được chạy kiểm thử trên **Microsoft SQL Server 2022 (`btl_mssql`)**; sau khi bổ sung [`09_app_triggers.sql`](../database/sql/09_app_triggers.sql) và cập nhật [`07_procedures.sql`](../database/sql/07_procedures.sql), [`08_functions.sql`](../database/sql/08_functions.sql), [`test_2_3.sql`](../database/tests/test_2_3.sql), [`test_2_4.sql`](../database/tests/test_2_4.sql), [`test_app_triggers.sql`](../database/tests/test_app_triggers.sql), cần chạy lại trên SSMS để xác nhận và chụp ảnh mới cho mục 2.3 / 2.4.

---

## 0. Chuẩn bị & Kết nối SSMS vào SQL Server

### Bước 0.1 — Khởi động SQL Server trong Docker
Tại thư mục gốc dự án (`DB-Assignment2/`):
```bash
docker compose up -d mssql
docker ps --filter name=btl_mssql
```
Đảm bảo trạng thái container `btl_mssql` là **`Up ... (healthy)`**.

### Bước 0.2 — Mở SSMS và đăng nhập
Trong hộp thoại **Connect to Server** của SSMS:
- **Server type:** `Database Engine`
- **Server name:** `127.0.0.1,1435` *(dùng dấu phẩy `,` để chỉ định cổng `1435` trong SSMS)*
- **Authentication:** `SQL Server Authentication`
- **Login:** `sa`
- **Password:** giá trị `SA_PASSWORD` trong file `.env` của bạn
- **Encryption / Trust server certificate:** tick chọn **`Trust server certificate`** (bắt buộc trên SSMS 20+)

### Bước 0.3 — Kiểm tra nhanh ngày hệ thống (quan trọng cho Câu 2 & Phần 2.3/2.4)
Mở **New Query** và chạy:
```sql
SELECT GETDATE() AS NgayGioServer;
```
> Các kịch bản quá hạn voucher (`VC_TANG_KM01#1`, `HanSuDung = 2026-11-15`) và voucher còn hạn (`2027-06-30`) được thiết kế theo lịch học kỳ `HK261` (tháng 12/2026). Nếu `NgayGioServer` nằm trong khoảng **`2026-11-16` → `2027-06-30`** thì kết quả khớp 100% bảng kết quả trong các file báo cáo `reports/*.md`.

### Quy tắc chụp ảnh báo cáo theo [Requirement.pdf](./Requirement.pdf) (trang 9 & 12)
1. **Câu lệnh SQL trong báo cáo phải là dạng TEXT** (copy trực tiếp từ các file `reports/*.md` hoặc `database/sql/*.sql`, KHÔNG chụp ảnh code thay cho text).
2. **Mỗi nội dung có ảnh chụp màn hình phải có ít nhất 1 ảnh chụp bao quát toàn màn hình SSMS** (thấy rõ cây *Object Explorer* bên trái, khung *Query* và khung *Results / Messages*).
3. **Mọi ảnh đều phải kèm chú thích / diễn giải** ngay bên dưới ảnh.
4. *(Tùy chọn nếu muốn chạy lại sạch từ con số 0 trước khi chụp)* Chạy lệnh sau ở DB `master` để xóa DB cũ:
   ```sql
   USE master;
   GO
   IF DB_ID(N'AssignmentDB') IS NOT NULL
   BEGIN
       ALTER DATABASE AssignmentDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
       DROP DATABASE AssignmentDB;
   END
   GO
   ```

---

## 1. Mục 1.1 — Tạo bảng, Ràng buộc `CHECK` & Dữ liệu mẫu (3.5đ)

### Thứ tự mở và chạy file trong SSMS
1. Mở [`database/sql/01_create_table.sql`](../database/sql/01_create_table.sql) → nhấn **`F5`** (Execute).
   - Kết quả: `Commands completed successfully.` (tạo `AssignmentDB`, 31 bảng và 28 ràng buộc `CHECK`).
   - Nhấn chuột phải vào `Databases` ở *Object Explorer* → **Refresh**, mở rộng `AssignmentDB → Tables` để thấy danh sách 31 bảng.
2. Mở [`database/sql/02_seed_data.sql`](../database/sql/02_seed_data.sql) → nhấn **`F5`**.
   - Kết quả: Nạp dữ liệu mẫu chuẩn cho đầy đủ 31/31 bảng, không báo lỗi ràng buộc nào.
3. Mở [`database/tests/test_1_1.sql`](../database/tests/test_1_1.sql) → nhấn **`F5`**.
   - **Tab Results:** Hiển thị `TongSoBang = 31`, danh sách 31 bảng, `TongSoRangBuocCheck = 28` và định nghĩa 28 ràng buộc `CK_*`.
   - **Tab Messages:** Hiển thị đủ 10 dòng `PASS (Bắt lỗi 547 - CK_...): The INSERT/UPDATE statement conflicted with the CHECK constraint ...`.

### Ảnh cần chụp cho Mục 1.1
- [ ] **Ảnh 1.1a (Bao quát SSMS):** Thực thi `01_create_table.sql` thành công + cây *Object Explorer* bung rộng `AssignmentDB → Tables` (31 bảng).
- [ ] **Ảnh 1.1b:** Kết quả từ Phần 1 của `test_1_1.sql` (`sys.check_constraints` đủ 28 ràng buộc `CK_*`).
- [ ] **Ảnh 1.1c (`1.1.Demo`):** Tab **Messages** của Phần 2 trong `test_1_1.sql` cho thấy đủ **28/28** trường hợp vi phạm `CHECK` bị SQL Server chặn bằng lỗi `547` (`PASS = 28 / 28 | FAIL = 0`). *(Mẹo: Nếu muốn thấy dòng báo lỗi màu đỏ gốc của SSMS cho 1–2 ràng buộc tiêu biểu, bôi đen riêng câu `INSERT`/`UPDATE` bên trong `BEGIN TRY` rồi nhấn `F5`).*

---

## 2. Mục 1.2 — Tạo Chỉ mục & Minh họa hiệu quả Trước / Sau (1.5đ)

> **Khuyến nghị thứ tự:** Nên chạy `test_1_2.sql` ở bước này (**trước khi tạo Trigger 2.2**) để quá trình sinh và dọn 344.000 dòng benchmark diễn ra rất nhanh (chỉ vài giây). Dù vậy, file `test_1_2.sql` cũng đã được xử lý tương thích để vẫn chạy an toàn kể cả sau khi đã tạo Trigger 2.2.

### Thao tác từng bước trong SSMS
1. Mở [`database/tests/test_1_2.sql`](../database/tests/test_1_2.sql).
2. Bật chế độ xem kế hoạch thực thi thực tế: nhấn **`Ctrl + M`** (hoặc bấm biểu tượng **Include Actual Execution Plan** trên thanh công cụ SSMS).
3. Bôi đen và chạy lần lượt từng bước trong file:
   - **Chạy Bước 1** (dòng 41 → 241): Sinh 344.000 dòng dữ liệu benchmark (`BM_*`).
     - Kiểm tra kết quả cuối Bước 1: `VoucherCaNhan = 100.008`, `DongDonHang = 160.017`, `DonHang = 80.008`.
   - **Chạy Bước 2** (dòng 246 → 313): Đo hiệu năng **TRƯỚC khi đánh chỉ mục**.
     - Mở **Tab Execution Plan**: Quan sát cả 3 bài test đều dùng **`Clustered Index Scan`** (+ `Sort` ở Test 1 và Test 3).
     - Mở **Tab Messages**: Ghi lại giá trị **`logical reads`**, **`CPU time`**, **`elapsed time`** cho:
       - `TEST 1` (`VoucherCaNhan`)
       - `TEST 2A` & `TEST 2B` (`DongDonHang`)
       - `TEST 3` (`DonHang`)
   - **Chạy Bước 3** (dòng 318 → 332): Tạo 3 chỉ mục Nonclustered (tương đương [`database/sql/03_create_index.sql`](../database/sql/03_create_index.sql)).
   - **Chạy Bước 4** (dòng 337 → 394): Đo hiệu năng **SAU khi đánh chỉ mục**.
     - Mở **Tab Execution Plan**: Quan sát cả 3 bài test chuyển hoàn toàn sang **`Index Seek (NonClustered)`**, không còn `Sort` và không có `Key Lookup`.
     - Mở **Tab Messages**: Ghi lại **`logical reads`** (giảm xuống ~3–4 trang, tức giảm > 99%), **`CPU time`**, **`elapsed time`**.
   - **Chạy Bước 5** (dòng 400 → 420): Dọn sạch dữ liệu benchmark `BM_*`, khôi phục dữ liệu gọn của `02_seed_data.sql` (`VoucherCaNhan = 8`, `DongDonHang = 17`, `DonHang = 8`) và **giữ nguyên 3 chỉ mục**.
4. Mở [`database/sql/03_create_index.sql`](../database/sql/03_create_index.sql) bôi đen khối `SELECT ... FROM sys.indexes` cuối file (dòng 76 → 88) và nhấn `F5` để chụp danh sách 3 chỉ mục đang có trong `AssignmentDB`.

### Ảnh cần chụp & Việc cần điền cho Mục 1.2 (vào [1.2.md](./1.2.md))
- [ ] Điền số liệu thực tế (`logical reads`, `CPU time`, `elapsed time`) vào 3 bảng so sánh trong [1.2.md](./1.2.md).
- [ ] **Ảnh 1.2.1a (Bao quát SSMS):** Tạo thành công 3 chỉ mục + kết quả kiểm tra `sys.indexes`.
- [ ] **Ảnh 1.2.1b & 1.2.1c:** Execution Plan + tab Messages **TRƯỚC** và **SAU** của `TEST 1` (`VoucherCaNhan`).
- [ ] **Ảnh 1.2.2a & 1.2.2b:** Execution Plan + tab Messages **TRƯỚC** và **SAU** của `TEST 2A` & `TEST 2B` (`DongDonHang`).
- [ ] **Ảnh 1.2.3a & 1.2.3b:** Execution Plan + tab Messages **TRƯỚC** và **SAU** của `TEST 3` (`DonHang`).

*(Tắt `Ctrl + M` sau khi xong Mục 1.2 để các bước sau chạy gọn.)*

---

## 3. Mục 1.3 — 5 Câu Truy vấn Dữ liệu (5đ)

### Thao tác trong SSMS
1. Mở [`database/sql/04_queries.sql`](../database/sql/04_queries.sql).
2. Bôi đen và chạy riêng từng **Câu truy vấn 1 → 5**, đối chiếu kết quả với các bảng kỳ vọng trong [1.3.md](./1.3.md):
   - **Câu 1** (`ChiNhanh`, `ChiNhanhBaoGomSP`, `SanPham`, `DoUong`): trả về **4 dòng** (`SP01 S/M/L`, `SP02 M` tại `CN01`, `ConMon`).
   - **Câu 2** (`VoucherCaNhan`, `Voucher`, `ChienDichKhuyenMai`): trả về **2 dòng** của `KH01` (`VC_GIAM25PCT#2`, `VC_GIAM20K#1`; loại voucher quá hạn `VC_TANG_KM01#1`, đã dùng và hết hạn).
   - **Câu 3** (`DanhMuc`, `SanPham`, `LichSuGia`): trả về **6 danh mục** (`DM06`, `DM01`, `DM02`, `DM04`, `DM05`, `DM03`) theo bảng giá năm 2026.
   - **Câu 4** (`DonHang`, `DongDonHang`): trả về **6 đơn hàng** (`DH004`, `DH003`, `DH002`, `DH005`, `DH001`, `DH008`; loại đơn vãng lai `DH006` và đơn chưa thanh toán `DH007`).
   - **Câu 5** (`NguoiDung`, `KhachHang`, `ThuocHang`, `HangHoiVien`): trả về **4 hội viên** (`KH02` Vàng → 1000, `KH01` Bạc → 500, `KH04` Thành viên → 200, `KH03` Thành viên → 200).
3. Để chụp bảng dữ liệu mẫu liên quan cho từng câu, mở khối comment **PHỤ LỤC** ở cuối [`database/sql/04_queries.sql`](../database/sql/04_queries.sql) (dòng 178 → 204), bôi đen nhóm `SELECT` của từng câu và nhấn `F5`.

### Ảnh cần chụp cho Mục 1.3 (chèn vào [1.3.md](./1.3.md))
- [ ] **Câu 1 → Câu 5:** Mỗi câu gồm **1 ảnh dữ liệu mẫu các bảng liên quan** và **1 ảnh kết quả thực thi truy vấn** (đảm bảo ít nhất 1 ảnh bao quát toàn màn hình SSMS).

---

## 4. Mục 2.1 — Thủ tục INSERT / UPDATE / DELETE bảng `SanPham` (2đ)

### Thao tác trong SSMS
1. Mở [`database/sql/05_procedures.sql`](../database/sql/05_procedures.sql) → nhấn **`F5`** để tạo 3 thủ tục (`sp_InsertSanPham`, `sp_UpdateSanPham`, `sp_DeleteSanPham`).
   - Mở rộng *Object Explorer* → `AssignmentDB → Programmability → Stored Procedures` → **Refresh** để thấy đủ 3 thủ tục.
2. Mở [`database/tests/test_2_1.sql`](../database/tests/test_2_1.sql):
   - Bạn có thể nhấn **`F5` chạy trọn file** (tự test đủ 16 lỗi + Thêm/Sửa/Xóa sạch `SP99`), **HOẶC** bôi đen chạy từng phần để chụp ảnh rõ ràng:
     - **Phần A (`sp_InsertSanPham`):** Chụp tab **Messages** bắt lỗi `50001–50006`; sau đó chạy lệnh thêm `SP99 (M)` và 3 lệnh `SELECT` kiểm tra bảng `SanPham`, `LichSuGia`, `DoUong`.
     - **Phần B (`sp_UpdateSanPham`):** Chụp tab **Messages** bắt lỗi `50011–50015`; sau đó chạy lệnh cập nhật `SP99 (M)` lên `45.000đ` và 2 lệnh `SELECT` kiểm tra `SanPham`, `LichSuGia`.
     - **Phần C (`sp_DeleteSanPham`):** Chụp tab **Messages** bắt lỗi `50021`, `50022` (`SP01/M`), `50024` (`SP08/M`), `50025` (`SP07/Standard`), `50026` (`SP06/Standard`); sau đó chạy lệnh xóa `SP99 (M)` và 3 lệnh `SELECT COUNT(*)` đều về `0`.

### Ảnh cần chụp cho Mục 2.1 (chèn vào [2.1.md](./2.1.md))
- [ ] **2.1.a:** Ảnh tạo `sp_InsertSanPham` (bao quát SSMS) + ảnh báo lỗi `50001–50006` + ảnh thêm đúng `SP99` kèm 3 bảng `SanPham`, `LichSuGia`, `DoUong`.
- [ ] **2.1.b:** Ảnh tạo `sp_UpdateSanPham` + ảnh báo lỗi `50011–50015` + ảnh cập nhật đúng `SP99` kèm `SanPham`, `LichSuGia`.
- [ ] **2.1.c:** Ảnh tạo `sp_DeleteSanPham` + ảnh báo lỗi `50021–50026` + ảnh xóa đúng `SP99` và xác nhận `COUNT(*) = 0`.

---

## 5. Mục 2.2 — Trigger trên 1 bảng & Trigger trên > 1 bảng (3đ)

### Thao tác trong SSMS
1. Mở [`database/sql/06_triggers.sql`](../database/sql/06_triggers.sql) → nhấn **`F5`** để tạo:
   - `dbo.trg_PhanCongCa_KiemTraLichTruc` (trên `PhanCongCa`)
   - `dbo.trg_DongDonHang_CapNhatTongTien` (trên `DongDonHang`)
   - Kiểm tra trong *Object Explorer*: `Tables → dbo.PhanCongCa → Triggers` và `Tables → dbo.DongDonHang → Triggers`.
2. Mở [`database/tests/test_2_2.sql`](../database/tests/test_2_2.sql):
   - **Phần A (`2.2.a` — `PhanCongCa`):** Bôi đen chạy từng bước hoặc chạy cả Phần A để xác minh:
     - `INSERT` đúng 2 ca (`Sang`, `Chieu`) cho `NV01` ngày `2026-12-10` tại `CN01`.
     - `INSERT` lỗi `50032` (ca thứ 3 `Toi`).
     - `INSERT` đúng ca `Toi` với trạng thái `'DaHuy'`.
     - `UPDATE` lỗi `50032` (`DaHuy → DaPhanCong`), lỗi `50033` (đổi `MaChiNhanh` sang `CN02`), lỗi `50031` (sửa ca `DaHoanThanh` của `NV02`).
     - `DELETE` lỗi `50031` (xóa ca `DaHoanThanh` của `NV02`).
     - `UPDATE` & `DELETE` đúng trên các ca chưa hoàn thành của `NV01` (dọn sạch về dữ liệu ban đầu).
   - **Phần B (`2.2.b` — `DongDonHang → DonHang`):** Bôi đen chạy từng bước hoặc chạy cả Phần B để xác minh:
     - `INSERT` / `UPDATE` / `DELETE` vào đơn đã chốt `DH001` → cả 3 đều bị chặn với lỗi **`50041`**.
     - Trên đơn mới `DH_TEST` (`DangChon`), quan sát `DonHang.TongTien` tự động đồng bộ đúng:
       `0.00` → sau `INSERT` 2 dòng: **`114,000.00`** → sau `UPDATE`: **`149,000.00`** → sau `DELETE` 1 dòng: **`105,000.00`** → sau `DELETE` hết: **`0.00`** → xóa sạch `DH_TEST`.

### Ảnh cần chụp cho Mục 2.2 (chèn vào [2.2.md](./2.2.md))
- [ ] **2.2.a:** Ảnh tạo `trg_PhanCongCa_KiemTraLichTruc` (bao quát SSMS) + ảnh dữ liệu `PhanCongCa` trước/sau + ảnh các lỗi `50031`, `50032`, `50033` và các thao tác `INSERT/UPDATE/DELETE` thành công.
- [ ] **2.2.b:** Ảnh tạo `trg_DongDonHang_CapNhatTongTien` + ảnh lỗi `50041` (đủ 3 thao tác `INSERT/UPDATE/DELETE`) + ảnh bảng `DonHang` & `DongDonHang` cho thấy `TongTien` tự nhảy `0 → 114.000 → 149.000 → 105.000 → 0`.

---

## 6. Mục 2.3 — 2 Thủ tục có điều kiện & vòng lặp (2.5đ)

### Thao tác trong SSMS
1. Mở [`database/sql/07_procedures.sql`](../database/sql/07_procedures.sql) → nhấn **`F5`** để tạo `sp_DoiDiemLayVoucher` và `sp_BaoCaoHoatDongHoiVien`.
2. Mở [`database/tests/test_2_3.sql`](../database/tests/test_2_3.sql):
   - **Phần A (`sp_DoiDiemLayVoucher`):**
     - Kiểm tra 7 mã lỗi `50051–50057` trên tab **Messages**.
     - Chạy trường hợp đúng cho `KH04` đổi `2` voucher `VC_GIAM20K`: xác nhận kết quả trước (`DiemThuong = 200`, mới có hạng `H01`, chưa có voucher) và sau (`DiemThuong = 100`, `SoHangMoiDuocNang = 0`, sinh 2 voucher `ID = 4, 5`; phần đồng bộ hạng tự động đã tách sang trigger `trg_KhachHang_DongBoHang` trong [`09_app_triggers.sql`](../database/sql/09_app_triggers.sql)).
     - Chạy tiếp 2 lệnh cuối Phần A để khôi phục lại trạng thái gốc của `KH04`.
   - **Phần B (`sp_BaoCaoHoatDongHoiVien`):**
     - Kiểm tra 2 mã lỗi `50061` (`KH999`) và `50062` (`TuNgay > DenNgay`).
     - Chạy 5 trường hợp đúng và đối chiếu với bảng kết quả trong [2.3.md](./2.3.md):
       - `KH02` (2026): 2 đơn (`DH003`, `DH002`), tổng `2.539.000đ`, giảm hạng 253.900đ, voucher 50.000đ, còn 2.235.100đ, *Khách hàng VIP*.
       - `KH01` (2026): 1 đơn (`DH001`), tổng `89.000đ`, giảm hạng 4.450đ, voucher 20.000đ, còn 64.550đ, *Khách hàng tiềm năng* (đã lọc bỏ `DH007` chưa thanh toán và `DH008` năm 2025).
       - `KH04` (2026): 1 đơn (`DH005`), tổng `272.000đ`, *Đơn trung bình*.
       - `KH01` (2025): DH008 có trước lần lên hạng đầu tiên, thực trả 64.000đ.
       - `KH03` (2025): 0 đơn, *Chưa phát sinh giao dịch*.

### Ảnh cần chụp cho Mục 2.3 (chèn vào [2.3.md](./2.3.md))
- [ ] **2.3.a:** Ảnh tạo `sp_DoiDiemLayVoucher` (bao quát SSMS) + ảnh báo lỗi `50051–50057` + ảnh chạy đúng `KH04` kèm bảng `KhachHang`, `ThuocHang`, `VoucherCaNhan` trước & sau.
- [ ] **2.3.b:** Ảnh tạo `sp_BaoCaoHoatDongHoiVien` + ảnh báo lỗi `50061–50062` + ảnh chạy đúng các trường hợp `KH02`, `KH01`, `KH04`, `KH03`.

---

## 7. Mục 2.4 — 2 Hàm có điều kiện & vòng lặp (2.5đ)

### Thao tác trong SSMS
1. Mở [`database/sql/08_functions.sql`](../database/sql/08_functions.sql) → nhấn **`F5`** để tạo `dbo.fn_TinhTongGiamGiaDonHang` (Scalar) và `dbo.fn_LayVoucherKhaDungChoDonHang` (Table-Valued).
   - Kiểm tra trong *Object Explorer*: `AssignmentDB → Programmability → Functions → Scalar-valued Functions` và `Table-valued Functions`.
2. Mở [`database/tests/test_2_4.sql`](../database/tests/test_2_4.sql) → nhấn **`F5`** (hoặc chạy riêng Phần A và Phần B):
   - **Phần A (`fn_TinhTongGiamGiaDonHang`):** Kiểm tra cặp `KhachVangLai = 0` và `ChuVoucher = 25000`, sau đó đối chiếu 8 dòng kết quả (`0`, `0`, `5.000`, `2.000`, `5.000`, `50.000`, `25.000`, `55.000`) khớp [2.4.md](./2.4.md).
   - **Phần B (`fn_LayVoucherKhaDungChoDonHang`):** Đối chiếu các case biên/lỗi trả bảng rỗng (`NULL`, `DH999`, `DH006`, `DH001`), đơn mẫu `DH007` (3 dòng `CoTheApDung = 0` kèm lý do) và 2 kịch bản trong `BEGIN TRAN ... ROLLBACK` (`DH_TEST_KH01` kiểm tra sản phẩm/hết hạn, `DH_TEST_KH02` kiểm tra chi nhánh `CN03`).

### Ảnh cần chụp cho Mục 2.4 (chèn vào [2.4.md](./2.4.md))
- [ ] **2.4.a:** Ảnh tạo `fn_TinhTongGiamGiaDonHang` (bao quát SSMS) + ảnh dữ liệu mẫu + ảnh kết quả 8 trường hợp kiểm thử.
- [ ] **2.4.b:** Ảnh tạo `fn_LayVoucherKhaDungChoDonHang` + ảnh kết quả trường hợp không hợp lệ và bảng kết quả của `DH007`, `DH_TEST_KH01`, `DH_TEST_KH02`.

---

### Đối chiếu ảnh SSMS của 2.3.b và 2.4.a

Các ảnh nằm trong `report/Graphics/`. Chạy lại phần định nghĩa đối tượng trước khi chụp kết quả.

| Ảnh | Nội dung cần thấy |
| --- | --- |
| `part2-3-create_procedures_2.png` | Tạo lại `sp_BaoCaoHoatDongHoiVien` từ `07_procedures.sql`. |
| `part2-3-procedure2-correct.png` | Năm lệnh EXEC cuối phần B của `test_2_3.sql`. Đối chiếu KH02 năm 2026 (2.235.100đ), KH01 năm 2026 (64.550đ) và KH01 năm 2025 (64.000đ). |
| `part2-4-function1-create.png` | Tạo lại `fn_TinhTongGiamGiaDonHang` từ `08_functions.sql`. |
| `part2-4-function1-error.png` | Chạy phần dữ liệu mẫu, câu SELECT so sánh chủ ví và khách vãng lai, và các ca 1–5 của `test_2_4.sql`. Để thấy rõ dòng đối chứng 0đ / 25.000đ. |

Giữ ảnh lỗi 50061–50062 của 2.3.b, ảnh các ca 6–8 của 2.4.a và toàn bộ ảnh của 2.3.a, 2.4.b.

## 7.1. Trigger bổ trợ Phần 3 — Tự động đồng bộ hạng hội viên (`09_app_triggers.sql`)

1. Mở [`database/sql/09_app_triggers.sql`](../database/sql/09_app_triggers.sql) → nhấn **`F5`** để tạo `dbo.trg_KhachHang_DongBoHang` trên bảng `KhachHang` (chỉ kích hoạt khi `UPDATE` cột `DiemTichLuy`).
2. Mở [`database/tests/test_app_triggers.sql`](../database/tests/test_app_triggers.sql) → nhấn **`F5`** để kiểm tra 5 case (không kích hoạt khi chỉ trừ `DiemThuong` hoặc giữ nguyên `DiemTichLuy`, lên 1 hạng, nhảy nhiều hạng, và `UPDATE` nhiều dòng cùng lúc).

---

## 8. Kiểm tra tổng thể trạng thái DB trước buổi báo cáo

Theo lưu ý trang 12 của [Requirement.pdf](./Requirement.pdf), **tại buổi báo cáo phải tạo sẵn toàn bộ bảng, dữ liệu mẫu, chỉ mục, trigger, thủ tục và hàm** (không đợi lên chấm mới chạy lệnh `CREATE`). Chạy nhanh câu kiểm tra sau trong SSMS để xác nhận mọi thứ đã sẵn sàng và sạch sẽ:

```sql
USE AssignmentDB;
GO

SELECT 'Tables (ky vong 31)'              AS HangMuc, COUNT(*) AS SoLuong FROM sys.tables
UNION ALL
SELECT 'CHECK Constraints (ky vong 28)',             COUNT(*)            FROM sys.check_constraints
UNION ALL
SELECT 'Custom Indexes 1.2 (ky vong 3)',             COUNT(*)            FROM sys.indexes WHERE OBJECTPROPERTY(object_id, 'IsUserTable') = 1 AND name LIKE 'IX[_]%'
UNION ALL
SELECT 'Stored Procedures 2.1+2.3 (ky vong 5)',      COUNT(*)            FROM sys.procedures WHERE name LIKE 'sp[_]%'
UNION ALL
SELECT 'Triggers 2.2 + bo tro (ky vong 3)',          COUNT(*)            FROM sys.triggers WHERE name LIKE 'trg[_]%'
UNION ALL
SELECT 'Functions 2.4 FN+TF (ky vong 2)',            COUNT(*)            FROM sys.objects WHERE type IN ('FN', 'TF') AND name LIKE 'fn[_]%'
UNION ALL
SELECT 'DonHang mau (ky vong 8)',                    COUNT(*)            FROM dbo.DonHang
UNION ALL
SELECT 'DongDonHang mau (ky vong 17)',               COUNT(*)            FROM dbo.DongDonHang
UNION ALL
SELECT 'VoucherCaNhan mau (ky vong 8)',              COUNT(*)            FROM dbo.VoucherCaNhan;
GO
```

---

## 9. Checklist các việc còn lại để hoàn thiện toàn bộ BTL2
- [ ] Chụp đủ ảnh màn hình theo từng mục ở trên và chèn vào các file báo cáo ([1.2.md](./1.2.md), [1.3.md](./1.3.md), [2.1.md](./2.1.md), [2.2.md](./2.2.md), [2.3.md](./2.3.md), [2.4.md](./2.4.md)) và tạo thêm phần văn bản 1.1 khi ghép báo cáo tổng.
- [ ] Điền số đo `logical reads` / `CPU time` / `elapsed time` thực tế vào 3 bảng trong [1.2.md](./1.2.md).
- [ ] Hoàn thiện **Phần 3 (Hiện thực ứng dụng)**: thay `mockDb.ts` / `DbContext.tsx` bằng API kết nối thật từ Next.js (`app/`) tới `btl_mssql` gọi trực tiếp `2.1` (`/quan-ly-san-pham`), `2.2.b` + `2.4.a` + `2.4.b` (`fn_LayVoucherKhaDungChoDonHang`) + cộng điểm kích hoạt `trg_KhachHang_DongBoHang` (`/dat-hang`), và `2.3.a` + `2.3.b` (`/hoi-vien`).
- [ ] Điền **Bảng kê nhiệm vụ** (trang 9–10 của [Requirement.pdf](./Requirement.pdf), mỗi dòng chỉ 1 sinh viên), **Bảng đánh giá % đóng góp** (trang 11) và **Phụ lục ERD + Bảng ghi chú thay đổi so với BTL1** (trang 12: thêm cột `DonHang.TongTien`, sửa FK `ComboBaoGomSP → Combo`, và cho phép `ChiNhanh.MaQuanLy NULL` kèm Filtered Unique Index 1-1).
