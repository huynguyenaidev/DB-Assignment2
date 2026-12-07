# Hướng dẫn chi tiết nội dung cần làm cho BTL 2 — Hệ Cơ Sở Dữ Liệu (Nhóm 2)

> Tài liệu này đối chiếu trực tiếp đề bài trong `reports/Requirement.pdf`, thiết kế 31 bảng từ `reports/BTL1_Nhom2.pdf`, script `database/sql/create_table.sql`, cấu hình `docker-compose.yaml` và 3 màn hình UI đã chọn trong `app/`.

---

## 0. Bức tranh tổng thể & Trạng thái hiện tại

| Thành phần | Hiện trạng | Việc còn lại |
|---|---|---|
| **Tạo 31 bảng & Check constraints (1.1)** | Đã có `database/sql/create_table.sql` (31 bảng, 28 `CK_*` constraints, 1 filtered unique index `UQ_ChiNhanh_MaQuanLy`) | Chạy lên `btl_mssql`, chạy `seed_data.sql`, chụp ảnh minh họa tạo bảng & ràng buộc cho báo cáo |
| **Dữ liệu mẫu (`INSERT`)** | Đã có file [seed_data.sql](file:///run/media/huynguyen/Data/HCMUT/DB/BTL/DB-Assignment2/database/sql/seed_data.sql) phủ đủ 31/31 bảng & đồng bộ với `app/app/lib/mockDb.ts` | Nạp `database/sql/seed_data.sql` vào `AssignmentDB` |
| **Phần 1.2 (Index) & 1.3 (5 câu Query)** | Đã có đủ SQL, script sinh dữ liệu lớn đo Index và mô tả gắn màn hình | Chạy trên SQL Server, ghi lại số liệu `logical reads` / Execution Plan trước & sau Index, chụp ảnh kết quả |
| **Phần 2 (2.1, 2.2, 2.3, 2.4)** | Đã có đủ T-SQL chuẩn SQL Server 2022, Mô tả, Input/Output, Flowchart Mermaid và bộ test ĐÚNG/LỖI | Tạo sẵn toàn bộ đối tượng trên `AssignmentDB`, chạy bộ test ĐÚNG & LỖI, chụp ảnh dữ liệu trước/sau |
| **Phần 3 (Ứng dụng Web nối DB thật)** | Đã có 3 màn hình UI chạy Mock DB (`/quan-ly-san-pham`, `/dat-hang`, `/hoi-vien`) + Sequence Diagram `FE - BE - DB` | Cài `mssql`, thêm API Route Handlers nối 3 màn hình tới SQL Server thật (port `1433` nội bộ Docker / `1435` trên host) |

---

## PHẦN 1. TẠO BẢNG, DỮ LIỆU MẪU VÀ TRUY VẤN DỮ LIỆU (10 điểm)

### 1.1 Các câu lệnh tạo bảng và ràng buộc kiểm tra (3.5đ)
* **Yêu cầu đề bài:** Tạo đầy đủ các bảng theo ánh xạ BTL 1 và tối thiểu **10 ràng buộc `CHECK`**.
* **Thứ tự thực thi chuẩn trên SQL Server (`btl_mssql`):**
  1. Chạy `database/sql/create_table.sql` để tạo CSDL `AssignmentDB` (31 bảng + 28 ràng buộc `CK_*` + filtered unique index `UQ_ChiNhanh_MaQuanLy`).
  2. Chạy `seed_data.sql` bên dưới để nạp dữ liệu mẫu đồng bộ với [mockDb.ts](file:///run/media/huynguyen/Data/HCMUT/DB/BTL/DB-Assignment2/app/app/lib/mockDb.ts) (an toàn dù chạy trước hay sau khi tạo Trigger 2.2 vì đơn hàng được chèn ở trạng thái `DangChon` trước, thêm dòng đơn hàng, rồi mới cập nhật `HoanThanh`).
  3. Chạy các script Index (1.2), Thủ tục (2.1, 2.3), Trigger (2.2), Hàm (2.4).

#### Script dữ liệu mẫu ([database/sql/seed_data.sql](file:///run/media/huynguyen/Data/HCMUT/DB/BTL/DB-Assignment2/database/sql/seed_data.sql))
> Toàn bộ script đã được lưu sẵn thành file [database/sql/seed_data.sql](file:///run/media/huynguyen/Data/HCMUT/DB/BTL/DB-Assignment2/database/sql/seed_data.sql) với dữ liệu đầy đủ cho **31/31 bảng**, thỏa 100% 28 ràng buộc `CK_*`, `UQ_ChiNhanh_MaQuanLy` và phủ hết mọi nhánh điều kiện của 5 câu truy vấn, 5 thủ tục, 2 trigger và 2 hàm bên dưới:
```sql
USE AssignmentDB;
GO

-- 1. ChiNhanh (4 chi nhánh: 3 DangMoBan + 1 TamNgung) & ChiNhanh_SDT
INSERT INTO ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua)
VALUES
    ('CN01', N'CN Lý Thường Kiệt (Q.10)',    N'268 Lý Thường Kiệt, P.14, Q.10, TP.HCM',       'DangMoBan', 106.657891, 10.772109, '07:00:00', '22:30:00'),
    ('CN02', N'CN Nguyễn Huệ (Q.1)',         N'42 Nguyễn Huệ, Bến Nghé, Q.1, TP.HCM',         'DangMoBan', 106.703712, 10.774518, '07:00:00', '23:00:00'),
    ('CN03', N'CN Làng Đại Học (Thủ Đức)',   N'Đông Hòa, Dĩ An / TP. Thủ Đức',                 'DangMoBan', 106.802450, 10.875620, '06:30:00', '22:00:00'),
    ('CN04', N'CN Phú Nhuận (Q. Phú Nhuận)', N'118 Phan Xích Long, P.2, Q. Phú Nhuận, TP.HCM', 'TamNgung',  106.688920, 10.799510, '07:30:00', '22:00:00');

INSERT INTO ChiNhanh_SDT (MaChiNhanh, SDT)
VALUES
    ('CN01', '02838651111'), ('CN01', '02838651112'),
    ('CN02', '02838222222'), ('CN03', '02837243333'), ('CN04', '02835174444');

-- 2. NguoiDung, NguoiDung_SDT, NhanVien, NhanVien_BangCap, bổ nhiệm Quản lý 4 CN, CaLamViec, PhanCongCa
INSERT INTO NguoiDung (MaNguoiDung, Username, Password, Ho, Ten, NgaySinh, GioiTinh, SoNha, TenDuong, PhuongXa, TinhTP)
VALUES
    ('NV01', 'nv_an',    'hashed_pw_1', N'Trần Minh',   N'An',    '1998-05-12', N'Nam',  N'12',   N'Lý Thường Kiệt',  N'P.14',       N'TP.HCM'),
    ('NV02', 'nv_binh',  'hashed_pw_2', N'Lê Thị',      N'Bình',  '2000-08-20', N'Nữ',   N'45',   N'Nguyễn Huệ',      N'Bến Nghé',   N'TP.HCM'),
    ('NV03', 'nv_cuong', 'hashed_pw_3', N'Phạm Quốc',   N'Cường', '1999-11-03', N'Nam',  N'88',   N'Võ Văn Ngân',     N'Linh Chiểu', N'TP.HCM'),
    ('NV04', 'nv_dung',  'hashed_pw_4', N'Đỗ Minh',     N'Dũng',  '1997-04-18', N'Khác', N'24A',  N'Phan Xích Long',  N'P.2',        N'TP.HCM'),
    ('NV05', 'nv_em',    'hashed_pw_5', N'Hoàng Gia',   N'Em',    '2002-09-25', N'Nữ',   N'105',  N'3 Tháng 2',       N'P.11',       N'TP.HCM'),
    ('KH01', 'kh_huy',   'hashed_pw_6', N'Nguyễn Đình', N'Huy',   '2004-01-15', N'Nam',  N'01',   N'Tô Hiến Thành',   N'P.14',       N'TP.HCM'),
    ('KH02', 'kh_khanh', 'hashed_pw_7', N'Võ Văn Gia',  N'Khánh', '2004-03-22', N'Nam',  N'02',   N'Đinh Tiên Hoàng', N'Đa Kao',     N'TP.HCM'),
    ('KH03', 'kh_nhat',  'hashed_pw_8', N'Nguyễn An',   N'Nhật',  '2004-07-10', N'Nam',  N'03',   N'Võ Văn Ngân',     N'Linh Chiểu', N'TP.HCM'),
    ('KH04', 'kh_vy',    'hashed_pw_9', N'Trần Thảo',   N'Vy',    '2003-12-05', N'Nữ',   N'19/2', N'Phan Đăng Lưu',   N'P.3',        N'TP.HCM');

INSERT INTO NguoiDung_SDT (MaNguoiDung, SDT)
VALUES
    ('NV01', '0901111001'), ('NV02', '0901111002'), ('NV03', '0901111003'), ('NV04', '0901111004'), ('NV05', '0901111005'),
    ('KH01', '0912345001'), ('KH01', '0988345001'), ('KH02', '0912345002'), ('KH03', '0912345003'), ('KH04', '0912345004');

INSERT INTO NhanVien (MaNV, CCCD, NgayVaoLam, TrangThai, MaChiNhanh, MaNguoiGiamSat)
VALUES
    ('NV01', '079098001122', '2024-01-10', 'DangLam', 'CN01', NULL),
    ('NV02', '079200003344', '2025-03-01', 'DangLam', 'CN02', 'NV01'),
    ('NV03', '079199005566', '2025-05-15', 'DangLam', 'CN03', 'NV01'),
    ('NV04', '079197007788', '2025-08-01', 'DangLam', 'CN04', 'NV01'),
    ('NV05', '079202009900', '2026-02-01', 'TamNghi', 'CN01', 'NV01');

INSERT INTO NhanVien_BangCap (MaNV, BangCap, TenChungChi, NamCap)
VALUES
    ('NV01', N'Đại học',        N'Cử nhân Quản trị Kinh doanh',       2020),
    ('NV01', N'Chứng chỉ F&B',  N'Quản lý Cửa hàng Chuỗi F&B',        2023),
    ('NV02', N'Chứng chỉ nghề', N'Barista Chuyên nghiệp SCA Level 1', 2023),
    ('NV03', N'Cao đẳng',       N'Quản trị Nhà hàng - Khách sạn',     2022),
    ('NV04', N'Chứng chỉ F&B',  N'An toàn Vệ sinh Thực phẩm',         2024),
    ('NV05', N'Chứng chỉ nghề', N'Pha chế Đồ uống Cơ bản',            2025);

UPDATE ChiNhanh SET MaQuanLy = 'NV01', NgayBoNhiem = '2024-02-01' WHERE MaChiNhanh = 'CN01';
UPDATE ChiNhanh SET MaQuanLy = 'NV02', NgayBoNhiem = '2025-04-01' WHERE MaChiNhanh = 'CN02';
UPDATE ChiNhanh SET MaQuanLy = 'NV03', NgayBoNhiem = '2025-06-01' WHERE MaChiNhanh = 'CN03';
UPDATE ChiNhanh SET MaQuanLy = 'NV04', NgayBoNhiem = '2025-09-01' WHERE MaChiNhanh = 'CN04';

INSERT INTO CaLamViec (NgayTruc, KhungGio)
VALUES ('2026-12-09', 'Sang'), ('2026-12-10', 'Sang'), ('2026-12-10', 'Chieu'), ('2026-12-10', 'Toi'), ('2026-12-11', 'Sang');

INSERT INTO PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES
    ('NV02', '2026-12-09', 'Sang',  'CN02', 'DaHoanThanh',  N'Mở ca đúng giờ',         N'Quản lý ca'),
    ('NV03', '2026-12-09', 'Sang',  'CN03', 'DaHuy',        N'Xin nghỉ phép đột xuất', N'Pha chế'),
    ('NV02', '2026-12-10', 'Sang',  'CN02', 'DaPhanCong',   N'Trực quầy sáng',         N'Thu ngân'),
    ('NV04', '2026-12-10', 'Chieu', 'CN04', 'DangThucHien', N'Kiểm tra thiết bị quán', N'Quản lý ca');

-- 3. HangHoiVien, KhachHang & ThuocHang (KH04 đủ 220 điểm chờ nâng lên H02 khi gọi sp_DoiDiemVaNangHang)
INSERT INTO HangHoiVien (MaHang, TenHang, DiemTichLuyToiThieu, TiLeChietKhau)
VALUES ('H01', N'Thành viên', 0, 0), ('H02', N'Bạc', 200, 5), ('H03', N'Vàng', 500, 10), ('H04', N'Kim Cương', 1000, 15);

INSERT INTO KhachHang (MaKH, Email, DiemThuong, DiemTichLuy)
VALUES
    ('KH01', 'huy.nguyen@hcmut.edu.vn',  280, 340),
    ('KH02', 'khanh.vo@hcmut.edu.vn',    520, 610),
    ('KH03', 'nhat.nguyen@hcmut.edu.vn', 90,  150),
    ('KH04', 'vy.tran@hcmut.edu.vn',     200, 220);

INSERT INTO ThuocHang (MaKH, MaHang, ThoiDiemLenHang)
VALUES
    ('KH01', 'H01', '2026-01-10'), ('KH01', 'H02', '2026-06-15'),
    ('KH02', 'H01', '2026-01-05'), ('KH02', 'H02', '2026-03-20'), ('KH02', 'H03', '2026-08-12'),
    ('KH03', 'H01', '2026-09-01'),
    ('KH04', 'H01', '2026-10-01');

-- 4. DanhMuc, SanPham, 4 bảng con, HinhAnh_SanPham, Topping, Combo, LichSuGia, ChiNhanhBaoGomSP
INSERT INTO DanhMuc (MaDanhMuc, TenDanhMuc, MoTa)
VALUES
    ('DM01', N'Cà Phê',          N'Cà phê phin truyền thống và Espresso'),
    ('DM02', N'Trà Trái Cây',    N'Các dòng trà ủ lạnh kết hợp trái cây tươi'),
    ('DM03', N'Matcha & Đá Xay', N'Thức uống từ bột Matcha Nhật Bản'),
    ('DM04', N'Bánh Ngọt',       N'Bánh mì, bánh kem ăn kèm'),
    ('DM05', N'Topping',         N'Các loại topping ăn kèm hoặc mua riêng'),
    ('DM06', N'Combo Tiết Kiệm', N'Gói combo nước và bánh giá ưu đãi');

INSERT INTO SanPham (MaSanPham, size, TenSanPham, MoTa, GiaGiamThem, Nhan, MaDanhMuc)
VALUES
    ('SP01', 'S',        N'Cà Phê Sữa Đá',        N'Cà phê phin đậm đà (cỡ Nhỏ).',          0,    N'Bán chạy',  'DM01'),
    ('SP01', 'M',        N'Cà Phê Sữa Đá',        N'Cà phê phin đậm đà kết hợp sữa đặc.',   0,    N'Bán chạy',  'DM01'),
    ('SP01', 'L',        N'Cà Phê Sữa Đá',        N'Cà phê phin đậm đà (cỡ Lớn).',          0,    N'Bán chạy',  'DM01'),
    ('SP02', 'M',        N'Trà Đào Cam Sả',       N'Trà đen ủ lạnh cùng đào miếng.',        5000, N'Mới',       'DM02'),
    ('SP03', 'M',        N'Matcha Latte Kem Sữa', N'Matcha Nhật Bản và sữa tươi.',          0,    N'Yêu thích', 'DM03'),
    ('SP04', 'Standard', N'Bánh Tiramisu',        N'Bánh mềm vị cà phê cacao.',             0,    N'Bánh ngọt', 'DM04'),
    ('SP05', 'Standard', N'Trân Châu Trắng',      N'Topping giòn dai 30g.',                 0,    N'Topping',   'DM05'),
    ('SP06', 'Standard', N'Sốt Kem Trứng',        N'Topping sốt kem trứng ăn kèm bánh.',    0,    N'Topping',   'DM05'), -- test 50026
    ('SP07', 'Standard', N'Bánh Croissant Bơ',    N'Bánh sừng bò nướng bơ Pháp.',           0,    N'Bánh ngọt', 'DM04'), -- test 50025
    ('SP08', 'M',        N'Trà Sen Vàng',         N'Trà ô long hương sen và hạt sen tươi.', 0,    N'Mới',       'DM02'), -- test 50024
    ('CB01', 'Standard', N'Combo Sáng Tỉnh Táo',  N'1 Cà Phê Sữa Đá (M) + 1 Tiramisu.',     0,    N'Combo',     'DM06'),
    ('CB02', 'Standard', N'Combo Đôi Bạn Thân',   N'1 Combo Sáng Tỉnh Táo + 1 Trà Đào.',    0,    N'Combo',     'DM06'),
    ('CB03', 'Standard', N'Combo Trà Chiều',      N'1 Trà Sen Vàng (M) + 1 Tiramisu.',      0,    N'Combo',     'DM06');

INSERT INTO DoUong (MaSanPham, size, DungTich)
VALUES ('SP01', 'S', 250), ('SP01', 'M', 350), ('SP01', 'L', 500), ('SP02', 'M', 450), ('SP03', 'M', 450), ('SP08', 'M', 450);

INSERT INTO DoAn (MaSanPham, size, DinhLuong, NgayNhap, HanSuDung, CachBaoQuan)
VALUES
    ('SP04', 'Standard', 120.00, '2026-12-01', '2026-12-10', N'Bảo quản lạnh 2-6 độ C'),
    ('SP07', 'Standard', 90.00,  '2026-12-05', '2026-12-12', N'Bảo quản nơi khô ráo, làm nóng trước khi dùng');

INSERT INTO Topping (MaSanPham, size, TrongLuong)
VALUES ('SP05', 'Standard', 30.00), ('SP06', 'Standard', 25.00);

INSERT INTO HinhAnh_SanPham (MaSanPham, size, HinhAnh)
VALUES
    ('SP01', 'S', 'https://cdn.cafehcmut.vn/img/sp01-s.jpg'),
    ('SP01', 'M', 'https://cdn.cafehcmut.vn/img/sp01-m-main.jpg'),
    ('SP01', 'M', 'https://cdn.cafehcmut.vn/img/sp01-m-detail.jpg'),
    ('SP01', 'L', 'https://cdn.cafehcmut.vn/img/sp01-l.jpg'),
    ('SP02', 'M', 'https://cdn.cafehcmut.vn/img/sp02-m.jpg'),
    ('SP03', 'M', 'https://cdn.cafehcmut.vn/img/sp03-m.jpg'),
    ('SP04', 'Standard', 'https://cdn.cafehcmut.vn/img/sp04-tiramisu.jpg'),
    ('SP05', 'Standard', 'https://cdn.cafehcmut.vn/img/sp05-tranchau.jpg'),
    ('SP06', 'Standard', 'https://cdn.cafehcmut.vn/img/sp06-kemtrung.jpg'),
    ('SP07', 'Standard', 'https://cdn.cafehcmut.vn/img/sp07-croissant.jpg'),
    ('SP08', 'M', 'https://cdn.cafehcmut.vn/img/sp08-trasenvang.jpg'),
    ('CB01', 'Standard', 'https://cdn.cafehcmut.vn/img/cb01-sangtinhtao.jpg'),
    ('CB02', 'Standard', 'https://cdn.cafehcmut.vn/img/cb02-doibanthan.jpg'),
    ('CB03', 'Standard', 'https://cdn.cafehcmut.vn/img/cb03-trachieu.jpg');

INSERT INTO DoUong_Topping (MaDoUong, SizeDoUong, MaTopping, SizeTopping)
VALUES ('SP01', 'M', 'SP05', 'Standard'), ('SP02', 'M', 'SP05', 'Standard');

INSERT INTO DoAn_Topping (MaDoAn, SizeDoAn, MaTopping, SizeTopping)
VALUES ('SP04', 'Standard', 'SP06', 'Standard');

INSERT INTO Combo (MaCombo, size)
VALUES ('CB01', 'Standard'), ('CB02', 'Standard'), ('CB03', 'Standard');

INSERT INTO ComboBaoGomSP (MaCombo, sizeCombo, MaSanPham, sizeSanPham, SoLuong)
VALUES
    ('CB01', 'Standard', 'SP01', 'M', 1), ('CB01', 'Standard', 'SP04', 'Standard', 1),
    ('CB02', 'Standard', 'CB01', 'Standard', 1), ('CB02', 'Standard', 'SP02', 'M', 1),
    ('CB03', 'Standard', 'SP08', 'M', 1), ('CB03', 'Standard', 'SP04', 'Standard', 1);

-- Có đủ mốc giá quá khứ (2025-06-01), hiện tại (2026-01-01) và tương lai (2027-06-01) cho SP01(M)
INSERT INTO LichSuGia (MaSanPham, size, NgayCoHieuLuc, MucGiaApDung)
VALUES
    ('SP01', 'S', '2026-01-01', 29000), ('SP01', 'M', '2025-06-01', 32000),
    ('SP01', 'M', '2026-01-01', 35000), ('SP01', 'M', '2027-06-01', 38000),
    ('SP01', 'L', '2026-01-01', 45000), ('SP02', 'M', '2026-01-01', 49000),
    ('SP03', 'M', '2026-01-01', 55000), ('SP04', 'Standard', '2026-01-01', 39000),
    ('SP05', 'Standard', '2026-01-01', 10000), ('SP06', 'Standard', '2026-01-01', 12000),
    ('SP07', 'Standard', '2026-01-01', 35000), ('SP08', 'M', '2026-01-01', 45000),
    ('CB01', 'Standard', '2026-01-01', 65000), ('CB02', 'Standard', '2026-01-01', 105000),
    ('CB03', 'Standard', '2026-01-01', 75000);

INSERT INTO ChiNhanhBaoGomSP (MaChiNhanh, MaSanPham, size, TrangThai)
VALUES
    ('CN01', 'SP01', 'S', 'ConMon'), ('CN01', 'SP01', 'M', 'ConMon'), ('CN01', 'SP01', 'L', 'ConMon'),
    ('CN01', 'SP02', 'M', 'ConMon'), ('CN01', 'SP03', 'M', 'TamHet'), ('CN01', 'SP04', 'Standard', 'ConMon'),
    ('CN01', 'SP05', 'Standard', 'ConMon'), ('CN01', 'CB01', 'Standard', 'ConMon'), ('CN01', 'CB02', 'Standard', 'ConMon'),
    ('CN02', 'SP01', 'M', 'ConMon'), ('CN02', 'SP01', 'L', 'TamHet'), ('CN02', 'SP02', 'M', 'ConMon'),
    ('CN02', 'SP03', 'M', 'ConMon'), ('CN02', 'SP04', 'Standard', 'ConMon'),
    ('CN03', 'SP01', 'M', 'ConMon'), ('CN03', 'SP01', 'L', 'ConMon'), ('CN03', 'CB01', 'Standard', 'ConMon'),
    ('CN04', 'SP01', 'S', 'ConMon'), ('CN04', 'SP01', 'M', 'ConMon'), ('CN04', 'SP04', 'Standard', 'ConMon');

-- 5. Khuyến mãi, Voucher, phạm vi áp dụng, Đơn hàng & Voucher cá nhân
INSERT INTO ChienDichKhuyenMai (MaKM, TenKM, ThoiGianBatDau, ThoiGianKetThuc, MoTa)
VALUES
    ('KM01', N'Ưu đãi Cuối Năm',   '2026-11-01', '2027-06-30', N'Giảm giá cho hội viên từ hạng Bạc trở lên'),
    ('KM02', N'Chào Hè Năng Động', '2026-06-01', '2026-08-31', N'Chiến dịch ưu đãi mùa hè đã kết thúc cho toàn bộ hội viên');

INSERT INTO KhuyenMai_HoiVien (MaHang, MaKM)
VALUES ('H02', 'KM01'), ('H03', 'KM01'), ('H04', 'KM01'), ('H01', 'KM02'), ('H02', 'KM02'), ('H03', 'KM02'), ('H04', 'KM02');

INSERT INTO Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
VALUES
    ('VC_GIAM20K',   N'Giảm 20.000đ đơn từ 60K',       'PhoThong',  'TienCoDinh', 20000, 50,  100, 20000, 60000,  NULL),
    ('VC_GIAM25PCT', N'Giảm 25% (tối đa 35.000đ)',     'ChienDich', 'PhanTram',   25,    80,  50,  35000, 50000,  'KM01'),
    ('VC_GIAM50K',   N'Giảm 50.000đ đơn từ 120K',      'PhoThong',  'TienCoDinh', 50000, 120, 30,  50000, 120000, NULL),
    ('VC_TANG_KM01', N'Tặng 15.000đ (không đổi điểm)', 'ChienDich', 'TienCoDinh', 15000, 0,   20,  15000, 40000,  'KM01'),
    ('VC_GIOIHAN',   N'Giảm 30.000đ giới hạn 2 suất',  'PhoThong',  'TienCoDinh', 30000, 50,  2,   30000, 80000,  NULL);

INSERT INTO SanPhamApDungDuocVoucher (MaVoucher, MaSanPham, size)
VALUES
    ('VC_GIAM20K', 'SP01', 'M'), ('VC_GIAM20K', 'SP02', 'M'), ('VC_GIAM20K', 'SP07', 'Standard'),
    ('VC_GIAM25PCT', 'SP01', 'L'), ('VC_GIAM25PCT', 'SP03', 'M'), ('VC_GIAM25PCT', 'SP04', 'Standard');

INSERT INTO ChiNhanhApDungDuocVoucher (MaVoucher, MaChiNhanh)
VALUES ('VC_GIAM20K', 'CN01'), ('VC_GIAM20K', 'CN02'), ('VC_GIAM20K', 'CN03'), ('VC_GIAM25PCT', 'CN01'), ('VC_GIAM25PCT', 'CN02');

INSERT INTO DonHang (MaDonHang, ThoiGianDat, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, DiaChiNhan, MaKH, MaNV, MaChiNhanh)
VALUES
    ('DH001', '2026-12-02 09:15:00', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       'KH01', 'NV01', 'CN01'),
    ('DH002', '2026-12-03 14:20:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH02', 'NV02', 'CN02'),
    ('DH003', '2026-12-04 16:00:00', 'UngDung', 'ViDienTu',    'DangChon', 'ChuaThanhToan', N'268 Lý Thường Kiệt, Q.10', 'KH02', 'NV01', 'CN01'),
    ('DH004', '2026-12-05 10:30:00', 'TaiQuay', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       'KH03', 'NV01', 'CN01'),
    ('DH005', '2026-12-06 11:10:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH04', 'NV04', 'CN04'),
    ('DH006', '2026-12-06 15:00:00', 'TaiQuay', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       NULL,   'NV01', 'CN01'),
    ('DH007', '2026-12-07 08:30:00', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', N'01 Tô Hiến Thành, Q.10',  'KH01', 'NV01', 'CN01'),
    ('DH008', '2025-12-20 10:00:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH01', 'NV02', 'CN02');

INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES
    ('DH001', 1, 1,  35000, N'Ít đá, ít ngọt',  'SP01', 'M'),
    ('DH001', 2, 1,  44000, N'Thêm đào',        'SP02', 'M'),
    ('DH001', 3, 1,  10000, N'Để riêng',        'SP05', 'Standard'),
    ('DH002', 1, 20, 55000, N'Đơn văn phòng',   'SP03', 'M'),
    ('DH002', 2, 1,  44000, N'Ít đường',        'SP02', 'M'),
    ('DH003', 1, 20, 45000, N'Ít đá',           'SP01', 'L'),
    ('DH003', 2, 10, 39000, N'Giao lạnh',       'SP04', 'Standard'),
    ('DH003', 3, 1, 105000, N'Gói mang đi',     'CB02', 'Standard'),
    ('DH004', 1, 20, 45000, N'Đơn sự kiện CLB', 'SP01', 'L'),
    ('DH004', 2, 10, 44000, N'Ít ngọt',         'SP02', 'M'),
    ('DH004', 3, 4,  35000, N'Bình thường',     'SP01', 'M'),
    ('DH005', 1, 5,  35000, N'Ít đá',           'SP01', 'M'),
    ('DH005', 2, 2,  29000, N'Không đường',     'SP01', 'S'),
    ('DH005', 3, 1,  39000, N'Kèm muỗng',       'SP04', 'Standard'),
    ('DH006', 1, 50, 45000, N'Đơn hội thảo',    'SP01', 'L'),
    ('DH007', 1, 1,  35000, N'Ít sữa',          'SP01', 'M'),
    ('DH008', 1, 2,  32000, N'Uống tại quán',   'SP01', 'M');

UPDATE DonHang SET TongTien = 89000,   TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Nước ngon, phục vụ nhanh', ThoiGianDanhGia = '2026-12-02 09:30:00', DiemThuongNhanDuoc = 8,   DiemTichLuyNhanDuoc = 8   WHERE MaDonHang = 'DH001';
UPDATE DonHang SET TongTien = 1144000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 4, NoiDungDanhGia = N'Ổn áp, pha đúng vị',       ThoiGianDanhGia = '2026-12-03 14:45:00', DiemThuongNhanDuoc = 114, DiemTichLuyNhanDuoc = 114 WHERE MaDonHang = 'DH002';
UPDATE DonHang SET TongTien = 1395000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Giao đúng giờ',            ThoiGianDanhGia = '2026-12-04 16:30:00', DiemThuongNhanDuoc = 139, DiemTichLuyNhanDuoc = 139 WHERE MaDonHang = 'DH003';
UPDATE DonHang SET TongTien = 1480000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 4, NoiDungDanhGia = N'Đóng gói cẩn thận, chờ hơi lâu',  ThoiGianDanhGia = '2026-12-05 11:00:00', DiemThuongNhanDuoc = 148, DiemTichLuyNhanDuoc = 148 WHERE MaDonHang = 'DH004';
UPDATE DonHang SET TongTien = 272000,  TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 3, NoiDungDanhGia = N'Quán yên tĩnh nhưng phục vụ chậm', ThoiGianDanhGia = '2026-12-06 11:40:00', DiemThuongNhanDuoc = 27,  DiemTichLuyNhanDuoc = 27  WHERE MaDonHang = 'DH005';
UPDATE DonHang SET TongTien = 2250000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',                                                                                                              DiemThuongNhanDuoc = 0,   DiemTichLuyNhanDuoc = 0   WHERE MaDonHang = 'DH006';
UPDATE DonHang SET TongTien = 35000,   TrangThaiDon = 'DangPhaChe', TrangThaiThanhToan = 'ChuaThanhToan'                                                                                                                                             WHERE MaDonHang = 'DH007';
UPDATE DonHang SET TongTien = 64000,   TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Cà phê thơm',              ThoiGianDanhGia = '2025-12-20 10:20:00', DiemThuongNhanDuoc = 6,   DiemTichLuyNhanDuoc = 6   WHERE MaDonHang = 'DH008';

INSERT INTO VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
VALUES
    ('VC_GIAM20K',   1, '2026-11-25', '2027-06-30', 'ChuaSuDung', 'KH01', NULL,    0),
    ('VC_GIAM20K',   2, '2026-10-01', '2026-11-01', 'HetHan',     'KH01', NULL,    0),
    ('VC_GIAM20K',   3, '2026-11-10', '2027-06-30', 'DaSuDung',   'KH01', 'DH001', 20000),
    ('VC_GIAM25PCT', 1, '2026-11-20', '2027-06-30', 'ChuaSuDung', 'KH02', NULL,    0),
    ('VC_GIAM25PCT', 2, '2026-11-28', '2027-06-30', 'ChuaSuDung', 'KH01', NULL,    0),
    ('VC_TANG_KM01', 1, '2026-10-15', '2026-11-15', 'ChuaSuDung', 'KH01', NULL,    0),
    ('VC_GIAM50K',   1, '2026-11-15', '2027-06-30', 'DaSuDung',   'KH02', 'DH003', 50000),
    ('VC_GIOIHAN',   1, '2026-11-20', '2027-06-30', 'ChuaSuDung', 'KH02', NULL,    0);
GO
```

* **Đưa vào báo cáo (Mục 1.1):**
  * Toàn bộ câu lệnh `CREATE TABLE`, `ALTER TABLE ... ADD CONSTRAINT CK_...`, `CREATE UNIQUE INDEX` ở **dạng TEXT** (tuyệt đối không dán ảnh chụp code).
  * Ít nhất 1 ảnh chụp bao quát toàn màn hình DBMS (SSMS / Azure Data Studio / DBeaver) chứng minh câu lệnh tạo bảng thực thi thành công, danh sách 31 bảng và kết quả `SELECT name, OBJECT_NAME(parent_object_id) AS TableName, definition FROM sys.check_constraints;`.

---

### 1.2 Câu lệnh tạo chỉ mục — `CREATE INDEX` (1.5đ)
* **Yêu cầu đề bài:** Tìm **3 nhu cầu cần đánh chỉ mục** trên hệ thống, nêu rõ **lý do cần đánh, xuất phát từ yêu cầu chức năng nào, ở màn hình nào cụ thể**, viết `CREATE INDEX` và minh họa hiệu quả truy vấn trước & sau khi đánh chỉ mục.
* **Chiến lược chọn loại Index trên SQL Server 2022:**
  * Dùng **Nonclustered Covering Index (`INCLUDE`)** và **Filtered Nonclustered Index (`WHERE ...`)** (cấu trúc B+Tree) cho hệ thống OLTP để đọc đủ cột ở tầng lá (**0 Key Lookup**) và giảm kích thước cây.
  * Tránh đánh thừa trên cột đã đứng đầu Clustered PK (`ChiNhanhBaoGomSP(MaChiNhanh, ...)`, `LichSuGia(MaSanPham, size, ...)`), bảng nhỏ (`DanhMuc`, `HangHoiVien`) hay cột chọn lọc thấp đơn lẻ (`GioiTinh`, `PTThanhToan`).

#### 3 Chỉ mục đề xuất

1. **Index 1 — `IX_DonHang_ChiNhanh_ThoiGian` trên bảng `DonHang`**
   * **Yêu cầu chức năng & Màn hình:** Chức năng thống kê doanh thu, số lượng đơn và đánh giá chất lượng phục vụ theo từng chi nhánh trong khoảng thời gian — xuất phát từ **Màn hình Quản trị Khuyến mãi & Giám sát chất lượng phục vụ** (BTL 1 mục 3.2.4) và Câu truy vấn 3 / Thủ tục `sp_ThongKeDoanhThuChiNhanh`.
   * **Lý do cần đánh:** Khóa chính `PK_DonHang(MaDonHang)` tổ chức dữ liệu theo mã đơn. Khi lọc `WHERE MaChiNhanh = ... AND ThoiGianDat >= ...`, DBMS buộc phải **Clustered Index Scan** toàn bộ bảng `DonHang` (tốn $O(N)$ I/O). Đặt `MaChiNhanh` (so sánh `=`) trước `ThoiGianDat DESC` (lọc khoảng & sắp xếp mới nhất) và `INCLUDE (TrangThaiDon, TongTien, SoSao)` giúp chuyển sang **Index Seek** với **0 Key Lookup** và không cần bước `Sort`.
   * **Câu lệnh:**
     ```sql
     CREATE NONCLUSTERED INDEX IX_DonHang_ChiNhanh_ThoiGian
     ON DonHang (MaChiNhanh, ThoiGianDat DESC)
     INCLUDE (TrangThaiDon, TongTien, SoSao);
     ```

2. **Index 2 — `IX_VoucherCaNhan_ChuaSuDung` trên bảng `VoucherCaNhan`**
   * **Yêu cầu chức năng & Màn hình:** Chức năng tải ví voucher khả dụng khi khách hàng mở **Màn hình Thông tin Hội viên & Đổi Voucher (`/hoi-vien`)** và chọn mã giảm giá trong giỏ hàng ở **Màn hình Thực đơn, Giỏ hàng & Đặt hàng (`/dat-hang`)** (BTL 1 mục 3.1.3 & 3.1.4).
   * **Lý do cần đánh:** `PK_VoucherCaNhan` là `(MaVoucher, ID)` nên truy vấn `WHERE MaNguoiSoHuu = @MaKH AND TrangThai = 'ChuaSuDung'` phải Scan toàn bảng. Về lâu dài 80–95% bản ghi có trạng thái `DaSuDung` hoặc `HetHan`. Dùng **Filtered Covering Index** `WHERE TrangThai = 'ChuaSuDung'` thu nhỏ kích thước cây xuống còn ~5–20% số dòng, giảm chi phí cập nhật và đọc nhanh theo `MaNguoiSoHuu` *(các cột PK `MaVoucher`, `ID` đã tự động nằm ở nút lá Nonclustered Index để làm row locator)*.
   * **Câu lệnh:**
     ```sql
     CREATE NONCLUSTERED INDEX IX_VoucherCaNhan_ChuaSuDung
     ON VoucherCaNhan (MaNguoiSoHuu)
     INCLUDE (HanSuDung)
     WHERE TrangThai = 'ChuaSuDung';
     ```

3. **Index 3 — `IX_DongDonHang_SanPham` trên bảng `DongDonHang`**
   * **Yêu cầu chức năng & Màn hình:**
     1. Chức năng **kiểm tra ràng buộc trước khi Xóa sản phẩm** (`IF EXISTS (SELECT 1 FROM DongDonHang WHERE MaSanPham = @MaSanPham AND size = @size)` trong `sp_DeleteSanPham`) tại **Màn hình Quản lý Danh mục & Sản phẩm (`/quan-ly-san-pham`)**.
     2. Chức năng **thống kê số lượng bán & doanh thu theo sản phẩm** (Câu truy vấn 4, BTL 1 mục 3.2.2).
   * **Lý do cần đánh:** `PK_DongDonHang` là `(MaDonHang, STTDong)` nên mọi thao tác kiểm tra sự tồn tại hoặc gom nhóm theo `(MaSanPham, size)` đều phải **Clustered Index Scan** toàn bộ bảng chi tiết đơn hàng vốn tăng trưởng nhanh nhất hệ thống. Index covering `(MaSanPham, size) INCLUDE (SoLuong, DonGia)` chuyển cả hai truy vấn về **Index Seek / Index Scan gọn trên lá** với 0 Key Lookup.
   * **Câu lệnh:**
     ```sql
     CREATE NONCLUSTERED INDEX IX_DongDonHang_SanPham
     ON DongDonHang (MaSanPham, size)
     INCLUDE (SoLuong, DonGia);
     ```

#### Đánh giá chi phí vận hành & Script sinh dữ liệu lớn đo kiểm chứng
* **Tóm tắt lý thuyết (đưa vào phần diễn giải báo cáo):**
  * `SELECT`: Giảm từ $O(N)$ (`Clustered Index Scan` + `Sort`) xuống $O(\log_B N + m_{\text{leaf\_pages}})$ (`Index Seek`, 0 Key Lookup).
  * `INSERT` / `DELETE`: Tốn thêm $O(\log_B N)$ cho mỗi Nonclustered Index trên bảng ($O((1+k)\log_B N)$); riêng Filtered Index có chi phí $= 0$ nếu bản ghi không thỏa điều kiện `WHERE`.
  * `UPDATE`: Sửa cột ngoài index không ảnh hưởng; sửa cột `INCLUDE` tốn cập nhật tại lá; sửa cột khóa index tương đương xóa khóa cũ + chèn khóa mới ($2 \cdot O(\log_B N)$).
* **Script tạo dữ liệu lớn tạm thời (~20.000 đơn hàng, ~40.000 dòng đơn, ~20.000 voucher) để đo hiệu năng TRƯỚC và SAU khi tạo 3 Index:**
  > *(Quan trọng: Nếu chỉ có 4 đơn hàng trong `seed_data.sql`, SQL Server Query Optimizer sẽ chọn Clustered Index Scan vì bảng chỉ có 1 trang 8KB, không thấy rõ sự khác biệt. Chạy khối sinh dữ liệu dưới đây trước khi đo, đo xong thì chạy phần dọn dẹp ở cuối!)*

```sql
USE AssignmentDB;
GO

-- BƯỚC 1: Sinh 20.000 đơn hàng + 20.000 dòng đơn + 20.000 voucher cá nhân (chạy KHI CHƯA có 3 Index và chưa tạo Trigger 2.2)
;WITH Nums AS (
    SELECT TOP (20000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO DonHang (MaDonHang, ThoiGianDat, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, SoSao, TongTien, MaKH, MaNV, MaChiNhanh)
SELECT
    'DH_BM_' + RIGHT('00000' + CAST(n AS VARCHAR(5)), 5),
    DATEADD(MINUTE, -n * 15, '2026-12-06 23:00:00'),
    CASE WHEN n % 2 = 0 THEN 'UngDung' ELSE 'TaiQuay' END,
    'ChuyenKhoan',
    'HoanThanh',
    'DaThanhToan',
    (n % 5) + 1,
    70000,
    CASE n % 3 WHEN 0 THEN 'KH01' WHEN 1 THEN 'KH02' ELSE 'KH03' END,
    'NV01',
    CASE n % 3 WHEN 0 THEN 'CN01' WHEN 1 THEN 'CN02' ELSE 'CN03' END
FROM Nums;

;WITH Nums AS (
    SELECT TOP (20000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
SELECT
    'DH_BM_' + RIGHT('00000' + CAST(n AS VARCHAR(5)), 5),
    1,
    2,
    35000,
    N'Benchmark',
    CASE n % 4 WHEN 0 THEN 'SP01' WHEN 1 THEN 'SP02' WHEN 2 THEN 'SP03' ELSE 'SP04' END,
    CASE n % 4 WHEN 3 THEN 'Standard' ELSE 'M' END
FROM Nums;

;WITH Nums AS (
    SELECT TOP (20000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
SELECT
    'VC_GIAM20K',
    1000 + n,
    '2026-11-01',
    '2026-12-31',
    CASE WHEN n % 10 = 0 THEN 'ChuaSuDung' ELSE 'DaSuDung' END, -- 90% đã dùng, 10% chưa dùng
    CASE n % 3 WHEN 0 THEN 'KH01' WHEN 1 THEN 'KH02' ELSE 'KH03' END,
    CASE WHEN n % 10 = 0 THEN NULL ELSE 'DH_BM_' + RIGHT('00000' + CAST(n AS VARCHAR(5)), 5) END,
    0
FROM Nums;
GO

-- BƯỚC 2: Bật STATISTICS IO/TIME & Actual Execution Plan (Ctrl+M trong SSMS)
-- Chạy lần 1 TRƯỚC KHI CREATE 3 INDEX -> chụp ảnh Messages (logical reads) + Execution Plan
-- Sau đó chạy 3 lệnh CREATE INDEX ở trên -> chạy lại lần 2 -> chụp ảnh so sánh!
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Đo Index 1 (DonHang)
SELECT MaChiNhanh, COUNT(*) AS SoDon, SUM(TongTien) AS DoanhThu, AVG(CAST(SoSao AS FLOAT)) AS SaoTB
FROM DonHang
WHERE MaChiNhanh = 'CN01'
  AND ThoiGianDat >= '2026-11-01' AND ThoiGianDat < '2026-12-01'
GROUP BY MaChiNhanh;

-- Đo Index 2 (VoucherCaNhan - Filtered Covering Index)
SELECT MaVoucher, ID, HanSuDung
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = 'KH01' AND TrangThai = 'ChuaSuDung';

-- Đo Index 3 (DongDonHang - phục vụ sp_DeleteSanPham & thống kê bán chạy)
SELECT MaSanPham, size, SUM(SoLuong) AS TongSL, SUM(SoLuong * DonGia) AS TongTien
FROM DongDonHang
WHERE MaSanPham = 'SP04' AND size = 'Standard'
GROUP BY MaSanPham, size;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- BƯỚC 3 (Sau khi đã chụp ảnh so sánh xong): Xóa dữ liệu benchmark để bảng gọn cho phần test 1.3 & Phần 2
DELETE FROM VoucherCaNhan WHERE ID >= 1000;
DELETE FROM DonHang WHERE MaDonHang LIKE 'DH_BM_%'; -- Cascade xóa luôn DongDonHang benchmark
GO
```

---

### 1.3 Truy vấn dữ liệu (5đ)
* **Yêu cầu đề bài:** 5 câu truy vấn độc lập trên các bảng dữ liệu khác nhau, dữ liệu mẫu thể hiện đủ minh họa. Mỗi câu ghi rõ: *dùng để làm gì, usecase/chức năng nào, ở màn hình nào*.
* *(Ghi chú bảng trọng tâm mỗi câu: Câu 1 tập trung `ChiNhanhBaoGomSP + LichSuGia + SanPham + DanhMuc`; Câu 2 tập trung `VoucherCaNhan + Voucher + ChienDichKhuyenMai`; Câu 3 tập trung `ChiNhanh + DonHang`; Câu 4 tập trung `DongDonHang`; Câu 5 tập trung `KhachHang + NguoiDung + ThuocHang + HangHoiVien`.)*

1. **Câu 1 (`SELECT`, `FROM`, `WHERE`, `ORDER BY`)**
   * **Mô tả:** Lấy danh sách các món đang mở bán (`ConMon`) tại chi nhánh `CN01` kèm tên danh mục và mức giá áp dụng mới nhất tại thời điểm hiện tại, sắp xếp theo tên danh mục và giá bán thực tế tăng dần.
   * **Usecase / Màn hình:** Tra cứu thực đơn theo chi nhánh (BTL 1 mục 2.2.1 & 3.1.2) — hiển thị tại **Màn hình Thực đơn, Giỏ hàng & Đặt hàng (`/dat-hang`)**.
   ```sql
   USE AssignmentDB;
   GO

   SELECT
       dm.TenDanhMuc,
       sp.MaSanPham,
       sp.size,
       sp.TenSanPham,
       sp.Nhan,
       lg.MucGiaApDung,
       sp.GiaGiamThem,
       (lg.MucGiaApDung - sp.GiaGiamThem) AS GiaBanThucTe
   FROM ChiNhanhBaoGomSP cnsp
   JOIN SanPham sp ON cnsp.MaSanPham = sp.MaSanPham AND cnsp.size = sp.size
   JOIN DanhMuc dm ON sp.MaDanhMuc = dm.MaDanhMuc
   JOIN LichSuGia lg ON sp.MaSanPham = lg.MaSanPham AND sp.size = lg.size
   WHERE cnsp.MaChiNhanh = 'CN01'
     AND cnsp.TrangThai = 'ConMon'
     AND lg.NgayCoHieuLuc = (
         SELECT MAX(lg2.NgayCoHieuLuc)
         FROM LichSuGia lg2
         WHERE lg2.MaSanPham = sp.MaSanPham
           AND lg2.size = sp.size
           AND lg2.NgayCoHieuLuc <= CAST(GETDATE() AS DATE)
     )
   ORDER BY dm.TenDanhMuc ASC, GiaBanThucTe ASC;
   ```

2. **Câu 2 (`SELECT`, `FROM`, `WHERE`, `ORDER BY`)**
   * **Mô tả:** Liệt kê các voucher cá nhân còn hiệu lực và chưa sử dụng của khách hàng `KH01` (tự động loại bỏ voucher `DaSuDung` và `HetHan`), kèm điều kiện đơn tối thiểu và tên chiến dịch khuyến mãi (nếu có), sắp xếp theo hạn sử dụng gần nhất.
   * **Usecase / Màn hình:** Xem ví voucher cá nhân & chọn mã giảm giá khi thanh toán (BTL 1 mục 2.2.1, 3.1.3 & 3.1.4) — hiển thị tại **Màn hình Thông tin Hội viên (`/hoi-vien`)** và **Giỏ hàng (`/dat-hang`)**.
   ```sql
   SELECT
       vcn.MaVoucher,
       vcn.ID,
       v.TenVoucher,
       v.LoaiUuDai,
       v.GiaTriUuDai,
       v.SoTienGiamToiDa,
       v.DieuKienApDung,
       vcn.NgayNhan,
       vcn.HanSuDung,
       cd.TenKM
   FROM VoucherCaNhan vcn
   JOIN Voucher v ON vcn.MaVoucher = v.MaVoucher
   LEFT JOIN ChienDichKhuyenMai cd ON v.MaKM = cd.MaKM
   WHERE vcn.MaNguoiSoHuu = 'KH01'
     AND vcn.TrangThai = 'ChuaSuDung'
     AND vcn.HanSuDung >= CAST(GETDATE() AS DATE)
   ORDER BY vcn.HanSuDung ASC, v.DieuKienApDung ASC;
   ```

3. **Câu 3 (`SELECT`, `FROM`, `WHERE`, `GROUP BY`, `ORDER BY`, `AGGREGATE`)**
   * **Mô tả:** Thống kê số lượng đơn hàng đã hoàn thành & thanh toán, tổng doanh thu và điểm đánh giá sao trung bình của từng chi nhánh trong năm 2026, sắp xếp theo doanh thu giảm dần.
   * **Usecase / Màn hình:** Giám sát chất lượng phục vụ và hiệu quả kinh doanh theo chi nhánh (BTL 1 mục 2.2.5) — hiển thị tại **Giao diện Quản trị Khuyến mãi và Giám sát chất lượng phục vụ** (BTL 1 mục 3.2.4).
   ```sql
   SELECT
       cn.MaChiNhanh,
       cn.TenChiNhanh,
       COUNT(dh.MaDonHang) AS SoDonHoanThanh,
       SUM(dh.TongTien) AS TongDoanhThu,
       AVG(CAST(dh.SoSao AS DECIMAL(4, 2))) AS DiemDanhGiaTrungBinh
   FROM ChiNhanh cn
   JOIN DonHang dh ON cn.MaChiNhanh = dh.MaChiNhanh
   WHERE dh.TrangThaiDon = 'HoanThanh'
     AND dh.TrangThaiThanhToan = 'DaThanhToan'
     AND dh.ThoiGianDat >= '2026-01-01'
     AND dh.ThoiGianDat < '2027-01-01'
   GROUP BY cn.MaChiNhanh, cn.TenChiNhanh
   ORDER BY TongDoanhThu DESC, SoDonHoanThanh DESC;
   ```

4. **Câu 4 (`SELECT`, `FROM`, `WHERE`, `GROUP BY`, `ORDER BY`, `AGGREGATE`)**
   * **Mô tả:** Thống kê tổng số lượng đã bán và tổng thành tiền mang lại của từng sản phẩm thuộc nhóm danh mục Đồ uống & Đồ ăn (`DM01`, `DM02`, `DM03`, `DM04`) trong các đơn đã thanh toán, sắp xếp theo số lượng bán giảm dần.
   * **Usecase / Màn hình:** Theo dõi hiệu quả bán hàng theo từng mặt hàng để điều chỉnh thực đơn & giá bán (BTL 1 mục 2.2.3) — phục vụ **Giao diện Quản trị Thực đơn, Sản phẩm và Giá bán** (BTL 1 mục 3.2.2, phân hệ Quản lý).
   ```sql
   SELECT
       dm.TenDanhMuc,
       sp.MaSanPham,
       sp.size,
       sp.TenSanPham,
       SUM(ddh.SoLuong) AS TongSoLuongBan,
       SUM(ddh.SoLuong * ddh.DonGia) AS TongThanhTien
   FROM DongDonHang ddh
   JOIN DonHang dh ON ddh.MaDonHang = dh.MaDonHang
   JOIN SanPham sp ON ddh.MaSanPham = sp.MaSanPham AND ddh.size = sp.size
   JOIN DanhMuc dm ON sp.MaDanhMuc = dm.MaDanhMuc
   WHERE dh.TrangThaiThanhToan = 'DaThanhToan'
     AND dm.MaDanhMuc IN ('DM01', 'DM02', 'DM03', 'DM04')
   GROUP BY dm.TenDanhMuc, sp.MaSanPham, sp.size, sp.TenSanPham
   ORDER BY TongSoLuongBan DESC, TongThanhTien DESC;
   ```

5. **Câu 5 (2 Nested Query + `AGGREGATE FUNCTION`)**
   * **Mô tả:** Tìm các khách hàng đang sở hữu hạng hội viên có hưởng chiết khấu (`TiLeChietKhau > 0` — Nested Query 1) và có tổng chi tiêu các đơn hoàn thành cao hơn mức chi tiêu trung bình của toàn bộ khách hàng (Nested Query 2 + `SUM`, `COUNT`, `AVG`).
     * *(Minh họa trên dữ liệu mẫu: TB chi tiêu 4 khách hàng có tài khoản = 1.111.000đ, tự động loại đơn khách vãng lai `DH006` và đơn chưa hoàn thành `DH007`; `KH01` hạng Bạc 5% nhưng tổng chi 153.000đ ≤ TB → bị loại ở Nested Query 2; `KH03` chi 1.480.000đ > TB nhưng hạng Thành viên 0% → bị loại ở Nested Query 1; `KH04` 272.000đ hạng 0% → bị loại; chỉ `KH02` thỏa cả 2 điều kiện với 2.539.000đ → được trả về.)*
   * **Usecase / Màn hình:** Lọc nhóm khách hàng thân thiết trọng điểm để triển khai chiến dịch ưu đãi (BTL 1 mục 2.2.4) — sử dụng tại **Giao diện Quản trị Khuyến mãi và Giám sát chất lượng phục vụ** (BTL 1 mục 3.2.4).
   ```sql
   SELECT
       kh.MaKH,
       nd.Ho + N' ' + nd.Ten AS HoTen,
       kh.Email,
       COUNT(dh.MaDonHang) AS SoDonHoanThanh,
       SUM(dh.TongTien) AS TongChiTieu
   FROM KhachHang kh
   JOIN NguoiDung nd ON kh.MaKH = nd.MaNguoiDung
   JOIN DonHang dh ON kh.MaKH = dh.MaKH
   WHERE dh.TrangThaiDon = 'HoanThanh'
     AND kh.MaKH IN (
         SELECT th.MaKH
         FROM ThuocHang th
         WHERE th.MaHang IN (
             SELECT hh.MaHang
             FROM HangHoiVien hh
             WHERE hh.TiLeChietKhau > 0
         )
     )
   GROUP BY kh.MaKH, nd.Ho, nd.Ten, kh.Email
   HAVING SUM(dh.TongTien) > (
       SELECT AVG(TongMoiKhach)
       FROM (
           SELECT SUM(dh2.TongTien) AS TongMoiKhach
           FROM DonHang dh2
           WHERE dh2.TrangThaiDon = 'HoanThanh'
             AND dh2.MaKH IS NOT NULL
           GROUP BY dh2.MaKH
       ) AS ThongKeKhachHang
   )
   ORDER BY TongChiTieu DESC;
   ```

* **Trình bày trong báo cáo (Mục 1.3):** Mô tả (usecase & màn hình) → Câu SQL dạng TEXT → Ảnh dữ liệu mẫu các bảng liên quan → Ảnh kết quả thực thi trên DBMS.

---

## PHẦN 2. THỦ TỤC – HÀM – TRIGGER (10 điểm)

> **Quy cách bắt buộc của từng mục trong Phần 2:**
> 1. Bảng dữ liệu chính / phụ liên quan
> 2. Mô tả chi tiết (dùng để làm gì, usecase/chức năng, màn hình nào, thao tác chính, điều kiện fire với trigger)
> 3. **Flowchart** minh họa luồng kiểm tra điều kiện & xử lý
> 4. Input / Output
> 5. Câu lệnh `CREATE OR ALTER ...` dạng **TEXT**
> 6. Ảnh chụp DBMS tạo thành công
> 7. Bộ câu lệnh test **đủ trường hợp LỖI & trường hợp ĐÚNG** + ảnh dữ liệu bảng liên quan **trước và sau thực thi**.

---

### 2.1 Thủ tục INSERT / UPDATE / DELETE dữ liệu vào 1 bảng dữ liệu (2đ)
* **Bảng dữ liệu chính liên quan:** `SanPham`
* **Bảng dữ liệu phụ liên quan (kiểm tra khóa ngoại & toàn vẹn nghiệp vụ):** `DanhMuc`, `DongDonHang`, `ChiNhanhBaoGomSP`, `ComboBaoGomSP`, `SanPhamApDungDuocVoucher`, `DoAn_Topping`, `DoUong_Topping`.
* **Liên kết trực tiếp với UI:** **Màn hình Quản lý Danh mục & Sản phẩm (`/quan-ly-san-pham`)** — BTL 1 mục 3.2.2.
* *Ghi chú đồng bộ với UI:* Ba thủ tục dưới đây chỉ thao tác DML lên đúng **1 bảng `SanPham`** theo đúng yêu cầu 2.1; phần ghi giá bán vào `LichSuGia` hoặc bản ghi bảng con (`DoUong`/`DoAn`/`Topping`/`Combo`) trên UI được tách ở câu lệnh phụ phía Backend API.

#### a. Thủ tục INSERT — `sp_InsertSanPham`
* **Mô tả:** Thêm mới một sản phẩm `(MaSanPham, size)` vào danh mục chung của hệ thống khi Quản lý nhấn **+ Thêm món mới** trên màn hình `/quan-ly-san-pham`. Thủ tục chuẩn hóa mã & tên, kiểm tra rỗng, miền giá trị `size`, `GiaGiamThem >= 0`, sự tồn tại của `MaDanhMuc` và chống trùng khóa chính `(MaSanPham, size)` trước khi `INSERT`.
* **Input:**
  * `@MaSanPham VARCHAR(20)` — Mã sản phẩm (bắt buộc)
  * `@size VARCHAR(20)` — Kích cỡ (`S`, `M`, `L`, `Standard`)
  * `@TenSanPham NVARCHAR(150)` — Tên sản phẩm (bắt buộc)
  * `@MoTa NVARCHAR(500)` (mặc định `NULL`) — Mô tả sản phẩm
  * `@GiaGiamThem DECIMAL(18, 2)` (mặc định `0`) — Mức giảm riêng lẻ (`>= 0`)
  * `@Nhan NVARCHAR(50)` (mặc định `NULL`) — Nhãn nổi bật (`Mới`, `Bán chạy`, ...)
  * `@MaDanhMuc VARCHAR(20)` — Mã danh mục thuộc `DanhMuc`
* **Output:** Không trả về bảng kết quả; nếu hợp lệ thì thêm 1 dòng vào `SanPham`; nếu vi phạm ném ngoại lệ `50001`–`50006`.
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu sp_InsertSanPham"] --> B["Chuẩn hóa @MaSanPham (UPPER/TRIM) và @TenSanPham (TRIM)"]
    B --> C{"@MaSanPham rỗng/NULL?"}
    C -- Đúng --> E1["THROW 50001: Mã SP trống"]
    C -- Sai --> D{"@TenSanPham rỗng/NULL?"}
    D -- Đúng --> E2["THROW 50002: Tên SP trống"]
    D -- Sai --> F{"@size thuộc (S, M, L, Standard)?"}
    F -- Sai --> E3["THROW 50003: Size không hợp lệ"]
    F -- Đúng --> G{"@GiaGiamThem >= 0?"}
    G -- Sai --> E4["THROW 50004: Giá giảm < 0"]
    G -- Đúng --> H{"@MaDanhMuc tồn tại trong DanhMuc?"}
    H -- Sai --> E5["THROW 50005: Không tồn tại DanhMuc"]
    H -- Đúng --> I{"(MaSanPham, size) đã tồn tại trong SanPham?"}
    I -- Đúng --> E6["THROW 50006: Trùng khóa chính"]
    I -- Sai --> J["INSERT INTO SanPham"]
    J --> K["Kết thúc"]
```
* **Câu lệnh tạo thủ tục:**
```sql
USE AssignmentDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_InsertSanPham
    @MaSanPham    VARCHAR(20),
    @size         VARCHAR(20),
    @TenSanPham   NVARCHAR(150),
    @MoTa         NVARCHAR(500) = NULL,
    @GiaGiamThem  DECIMAL(18, 2) = 0,
    @Nhan         NVARCHAR(50) = NULL,
    @MaDanhMuc    VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaSanPham  = UPPER(LTRIM(RTRIM(@MaSanPham)));
    SET @TenSanPham = LTRIM(RTRIM(@TenSanPham));

    IF @MaSanPham IS NULL OR @MaSanPham = ''
        THROW 50001, N'Lỗi: Mã sản phẩm không được để trống.', 1;

    IF @TenSanPham IS NULL OR @TenSanPham = N''
        THROW 50002, N'Lỗi: Tên sản phẩm không được để trống.', 1;

    IF @size IS NULL OR @size NOT IN ('S', 'M', 'L', 'Standard')
        THROW 50003, N'Lỗi: Size chỉ chấp nhận S, M, L hoặc Standard.', 1;

    IF @GiaGiamThem IS NULL OR @GiaGiamThem < 0
        THROW 50004, N'Lỗi: Giá giảm thêm phải >= 0.', 1;

    IF NOT EXISTS (SELECT 1 FROM DanhMuc WHERE MaDanhMuc = @MaDanhMuc)
        THROW 50005, N'Lỗi: Mã danh mục không tồn tại trong hệ thống.', 1;

    IF EXISTS (SELECT 1 FROM SanPham WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50006, N'Lỗi: Sản phẩm với (MaSanPham, size) này đã tồn tại.', 1;

    INSERT INTO SanPham (MaSanPham, size, TenSanPham, MoTa, GiaGiamThem, Nhan, MaDanhMuc)
    VALUES (@MaSanPham, @size, @TenSanPham, @MoTa, @GiaGiamThem, @Nhan, @MaDanhMuc);
END;
GO
```

#### b. Thủ tục UPDATE — `sp_UpdateSanPham`
* **Mô tả:** Cập nhật thông tin mô tả, tên món, mức giảm riêng, nhãn và danh mục của một sản phẩm đã có khi Quản lý nhấn **Sửa** trên màn hình `/quan-ly-san-pham`. Kiểm tra sản phẩm tồn tại, tên không rỗng, `GiaGiamThem >= 0` và `MaDanhMuc` hợp lệ trước khi `UPDATE`.
* **Input:** Giống `sp_InsertSanPham` (`@MaSanPham`, `@size` dùng xác định dòng cần sửa; các tham số còn lại là giá trị mới).
* **Output:** Không trả về bảng kết quả; cập nhật 1 dòng trong `SanPham` nếu hợp lệ; ném ngoại lệ `50011`–`50014` nếu lỗi.
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu sp_UpdateSanPham"] --> B["Chuẩn hóa @MaSanPham và @TenSanPham"]
    B --> C{"(MaSanPham, size) tồn tại trong SanPham?"}
    C -- Sai --> E1["THROW 50011: Không tìm thấy SP"]
    C -- Đúng --> D{"@TenSanPham rỗng/NULL?"}
    D -- Đúng --> E2["THROW 50012: Tên SP trống"]
    D -- Sai --> F{"@GiaGiamThem >= 0?"}
    F -- Sai --> E3["THROW 50013: Giá giảm < 0"]
    F -- Đúng --> G{"@MaDanhMuc tồn tại trong DanhMuc?"}
    G -- Sai --> E4["THROW 50014: Không tồn tại DanhMuc"]
    G -- Đúng --> H["UPDATE SanPham SET ... WHERE MaSanPham & size"]
    H --> I["Kết thúc"]
```
* **Câu lệnh tạo thủ tục:**
```sql
CREATE OR ALTER PROCEDURE dbo.sp_UpdateSanPham
    @MaSanPham    VARCHAR(20),
    @size         VARCHAR(20),
    @TenSanPham   NVARCHAR(150),
    @MoTa         NVARCHAR(500) = NULL,
    @GiaGiamThem  DECIMAL(18, 2) = 0,
    @Nhan         NVARCHAR(50) = NULL,
    @MaDanhMuc    VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaSanPham  = UPPER(LTRIM(RTRIM(@MaSanPham)));
    SET @TenSanPham = LTRIM(RTRIM(@TenSanPham));

    IF NOT EXISTS (SELECT 1 FROM SanPham WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50011, N'Lỗi: Không tìm thấy sản phẩm cần cập nhật.', 1;

    IF @TenSanPham IS NULL OR @TenSanPham = N''
        THROW 50012, N'Lỗi: Tên sản phẩm không được để trống.', 1;

    IF @GiaGiamThem IS NULL OR @GiaGiamThem < 0
        THROW 50013, N'Lỗi: Giá giảm thêm phải >= 0.', 1;

    IF NOT EXISTS (SELECT 1 FROM DanhMuc WHERE MaDanhMuc = @MaDanhMuc)
        THROW 50014, N'Lỗi: Mã danh mục không tồn tại.', 1;

    UPDATE SanPham
    SET TenSanPham  = @TenSanPham,
        MoTa        = @MoTa,
        GiaGiamThem = @GiaGiamThem,
        Nhan        = @Nhan,
        MaDanhMuc   = @MaDanhMuc
    WHERE MaSanPham = @MaSanPham AND size = @size;
END;
GO
```

#### c. Thủ tục DELETE — `sp_DeleteSanPham`
* **Mô tả:** Xóa một sản phẩm khỏi bảng `SanPham` khi Quản lý nhấn **Xóa** trên màn hình `/quan-ly-san-pham`. Để bảo toàn lịch sử đơn hàng và tránh lỗi khóa ngoại không kiểm soát (đặc biệt trên `DoAn_Topping` / `DoUong_Topping` không có `ON DELETE CASCADE`), thủ tục kiểm tra lần lượt sự tồn tại và toàn bộ 6 nhóm bảng liên kết nghiệp vụ trước khi xóa.
* **Input:** `@MaSanPham VARCHAR(20)`, `@size VARCHAR(20)`.
* **Output:** Không trả về bảng kết quả; xóa dòng trong `SanPham` nếu an toàn; ném ngoại lệ `50021`–`50026` nếu sản phẩm đang được tham chiếu.
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu sp_DeleteSanPham"] --> B{"(MaSanPham, size) tồn tại?"}
    B -- Sai --> E1["THROW 50021: Không tìm thấy SP"]
    B -- Đúng --> C{"Có trong DongDonHang?"}
    C -- Đúng --> E2["THROW 50022: Đã phát sinh đơn hàng"]
    C -- Sai --> D{"Có trong ChiNhanhBaoGomSP?"}
    D -- Đúng --> E3["THROW 50023: Đang bán tại chi nhánh"]
    D -- Sai --> F{"Có trong ComboBaoGomSP?"}
    F -- Đúng --> E4["THROW 50024: Đang nằm trong Combo"]
    F -- Sai --> G{"Có trong SanPhamApDungDuocVoucher?"}
    G -- Đúng --> E5["THROW 50025: Đang gắn với Voucher"]
    G -- Sai --> H{"Có trong DoAn_Topping hoặc DoUong_Topping?"}
    H -- Đúng --> E6["THROW 50026: Đang liên kết Topping"]
    H -- Sai --> I["DELETE FROM SanPham"]
    I --> J["Kết thúc"]
```
* **Câu lệnh tạo thủ tục:**
```sql
CREATE OR ALTER PROCEDURE dbo.sp_DeleteSanPham
    @MaSanPham  VARCHAR(20),
    @size       VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaSanPham = UPPER(LTRIM(RTRIM(@MaSanPham)));

    IF NOT EXISTS (SELECT 1 FROM SanPham WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50021, N'Lỗi: Không tìm thấy sản phẩm cần xóa.', 1;

    IF EXISTS (SELECT 1 FROM DongDonHang WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50022, N'Lỗi: Sản phẩm đã phát sinh trong đơn hàng (DongDonHang), không thể xóa.', 1;

    IF EXISTS (SELECT 1 FROM ChiNhanhBaoGomSP WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50023, N'Lỗi: Sản phẩm đang được cấu hình bán tại chi nhánh (ChiNhanhBaoGomSP), không thể xóa.', 1;

    IF EXISTS (
        SELECT 1 FROM ComboBaoGomSP
        WHERE (MaSanPham = @MaSanPham AND sizeSanPham = @size)
           OR (MaCombo = @MaSanPham AND sizeCombo = @size)
    )
        THROW 50024, N'Lỗi: Sản phẩm đang nằm trong cấu hình Combo, không thể xóa.', 1;

    IF EXISTS (SELECT 1 FROM SanPhamApDungDuocVoucher WHERE MaSanPham = @MaSanPham AND size = @size)
        THROW 50025, N'Lỗi: Sản phẩm đang gắn với cấu hình Voucher, không thể xóa.', 1;

    IF EXISTS (
        SELECT 1 FROM DoAn_Topping
        WHERE (MaDoAn = @MaSanPham AND SizeDoAn = @size)
           OR (MaTopping = @MaSanPham AND SizeTopping = @size)
    ) OR EXISTS (
        SELECT 1 FROM DoUong_Topping
        WHERE (MaDoUong = @MaSanPham AND SizeDoUong = @size)
           OR (MaTopping = @MaSanPham AND SizeTopping = @size)
    )
        THROW 50026, N'Lỗi: Sản phẩm đang liên kết cấu hình Topping (DoAn_Topping/DoUong_Topping), không thể xóa.', 1;

    DELETE FROM SanPham
    WHERE MaSanPham = @MaSanPham AND size = @size;
END;
GO
```

#### d. Bộ câu lệnh test 2.1 (đầy đủ trường hợp LỖI & ĐÚNG)
```sql
-- === CÁC TRƯỜNG HỢP BÁO LỖI (chạy từng lệnh để chụp ảnh lỗi) ===
EXEC dbo.sp_InsertSanPham '   ', 'M', N'Trống mã', NULL, 0, NULL, 'DM01';           -- Lỗi 50001: Mã SP trống
EXEC dbo.sp_InsertSanPham 'SP99', 'M', N'   ', NULL, 0, NULL, 'DM01';               -- Lỗi 50002: Tên SP trống
EXEC dbo.sp_InsertSanPham 'SP99', 'XL', N'Sai size', NULL, 0, NULL, 'DM01';         -- Lỗi 50003: Sai size
EXEC dbo.sp_InsertSanPham 'SP99', 'M', N'Giá âm', NULL, -5000, NULL, 'DM01';        -- Lỗi 50004: Giá giảm < 0
EXEC dbo.sp_InsertSanPham 'SP99', 'M', N'Sai DM', NULL, 0, NULL, 'DM99';            -- Lỗi 50005: Danh mục không tồn tại
EXEC dbo.sp_InsertSanPham ' sp01 ', 'M', N'Trùng khóa', NULL, 0, NULL, 'DM01';      -- Lỗi 50006: Trùng PK sau chuẩn hóa

EXEC dbo.sp_UpdateSanPham 'SP999', 'M', N'Không tồn tại', NULL, 0, NULL, 'DM01';    -- Lỗi 50011: Không tìm thấy SP
EXEC dbo.sp_UpdateSanPham 'SP01', 'M', N'', NULL, 0, NULL, 'DM01';                  -- Lỗi 50012: Tên SP trống
EXEC dbo.sp_UpdateSanPham 'SP01', 'M', N'Cà Phê', NULL, -1000, NULL, 'DM01';        -- Lỗi 50013: Giá giảm < 0
EXEC dbo.sp_UpdateSanPham 'SP01', 'M', N'Cà Phê', NULL, 0, NULL, 'DM99';            -- Lỗi 50014: Danh mục không tồn tại

EXEC dbo.sp_DeleteSanPham 'SP999', 'M';                                             -- Lỗi 50021: Không tìm thấy SP
EXEC dbo.sp_DeleteSanPham 'SP01', 'M';                                              -- Lỗi 50022: Đã có trong đơn hàng
EXEC dbo.sp_DeleteSanPham 'CB01', 'Standard';                                       -- Lỗi 50023: Đang bán tại chi nhánh
EXEC dbo.sp_DeleteSanPham 'SP08', 'M';                                              -- Lỗi 50024: Đang nằm trong Combo (CB03)
EXEC dbo.sp_DeleteSanPham 'SP07', 'Standard';                                       -- Lỗi 50025: Đang gắn cấu hình Voucher
EXEC dbo.sp_DeleteSanPham 'SP06', 'Standard';                                       -- Lỗi 50026: Đang liên kết Topping (DoAn_Topping)

-- === CÁC TRƯỜNG HỢP ĐÚNG ===
EXEC dbo.sp_InsertSanPham 'sp99', 'M', N'Bạc Xỉu Test', N'Thử nghiệm', 0, N'Mới', 'DM01';
SELECT * FROM SanPham WHERE MaSanPham = 'SP99';

EXEC dbo.sp_UpdateSanPham 'SP99', 'M', N'Bạc Xỉu Đá (Đã sửa)', N'Cập nhật mô tả', 2000, N'Bán chạy', 'DM01';
SELECT * FROM SanPham WHERE MaSanPham = 'SP99';

EXEC dbo.sp_DeleteSanPham 'SP99', 'M';
SELECT * FROM SanPham WHERE MaSanPham = 'SP99';
```

---

### 2.2 Trigger (3đ)
* **Yêu cầu đề bài:** 2 yêu cầu Trigger (KHÔNG viết ràng buộc làm được bằng `CHECK`/`UNIQUE`/`NOT NULL`): **1 trigger ảnh hưởng hơn 1 bảng** và **1 trigger thuần trên 1 bảng**, xét đủ `INSERT`, `UPDATE`, `DELETE`.

#### a. Trigger 1 (Ảnh hưởng hơn 1 bảng) — `trg_DongDonHang_CapNhatTongTien`
* **Bảng dữ liệu chính liên quan:** `DongDonHang`
* **Bảng dữ liệu phụ bị ảnh hưởng:** `DonHang` (cột dẫn xuất `TongTien`)
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Tự động duy trì tính nhất quán của thuộc tính dẫn xuất `DonHang.TongTien` mỗi khi khách hàng hoặc nhân viên thêm món, tăng/giảm số lượng, hoặc xóa món khỏi giỏ hàng tại **Màn hình Thực đơn, Giỏ hàng & Đặt hàng (`/dat-hang`)** (BTL 1 mục 3.1.3 & 3.2.1); đồng thời khóa không cho chỉnh sửa chi tiết các đơn đã hoàn thành hoặc đã thanh toán.
  * **Thời điểm kích hoạt (fire):** `AFTER INSERT, UPDATE, DELETE` trên bảng `DongDonHang`.
  * **Thao tác chính & điều kiện xử lý:** Gom tất cả `MaDonHang` bị ảnh hưởng từ `inserted` và `deleted` (hỗ trợ DML đa dòng); kiểm tra nếu tồn tại đơn hàng ở trạng thái `HoanThanh` hoặc `DaThanhToan` thì `ROLLBACK TRANSACTION` và `THROW 50031`; ngược lại tính lại `SUM(SoLuong * DonGia)` và cập nhật về `DonHang.TongTien`.
* **Flowchart:**
```mermaid
flowchart TD
    A["Trigger fire: AFTER INSERT / UPDATE / DELETE trên DongDonHang"] --> B["Gom danh sách MaDonHang duy nhất từ inserted UNION deleted"]
    B --> C{"Tồn tại đơn trong DonHang có TrangThaiDon = HoanThanh HOẶC TrangThaiThanhToan = DaThanhToan?"}
    C -- Đúng --> D["ROLLBACK TRANSACTION + THROW 50031"]
    C -- Sai --> E["Tính lại TongTien = ISNULL(SUM(SoLuong * DonGia), 0) cho từng MaDonHang bị ảnh hưởng"]
    E --> F["UPDATE DonHang.TongTien"]
    F --> G["Kết thúc"]
```
* **Câu lệnh tạo Trigger:**
```sql
USE AssignmentDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_DongDonHang_CapNhatTongTien
ON dbo.DongDonHang
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AffectedOrders TABLE (MaDonHang VARCHAR(20) PRIMARY KEY);

    INSERT INTO @AffectedOrders (MaDonHang)
    SELECT MaDonHang FROM inserted
    UNION
    SELECT MaDonHang FROM deleted;

    -- Chặn chỉnh sửa chi tiết nếu đơn đã hoàn thành hoặc đã thanh toán
    -- (Vẫn cho phép khi chính DonHang bị xóa theo ON DELETE CASCADE)
    IF EXISTS (
        SELECT 1
        FROM @AffectedOrders a
        JOIN DonHang dh ON a.MaDonHang = dh.MaDonHang
        WHERE dh.TrangThaiDon = 'HoanThanh'
           OR dh.TrangThaiThanhToan = 'DaThanhToan'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50031, N'Lỗi nghiệp vụ: Không thể thêm, sửa hoặc xóa món của đơn hàng đã hoàn thành/thanh toán.', 1;
    END;

    -- Cập nhật lại TongTien cho tất cả DonHang bị tác động
    UPDATE dh
    SET TongTien = ISNULL((
        SELECT SUM(ddh.SoLuong * ddh.DonGia)
        FROM DongDonHang ddh
        WHERE ddh.MaDonHang = dh.MaDonHang
    ), 0)
    FROM DonHang dh
    JOIN @AffectedOrders a ON dh.MaDonHang = a.MaDonHang;
END;
GO
```
* **Nhóm câu lệnh kiểm tra Trigger 1 (đủ `INSERT`, `UPDATE`, `DELETE` — ĐÚNG & LỖI):**
```sql
-- Tạo 1 đơn nháp mới để test
INSERT INTO DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, MaKH, MaChiNhanh)
VALUES ('DH_TEST', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 'KH01', 'CN01');
SELECT MaDonHang, TongTien FROM DonHang WHERE MaDonHang = 'DH_TEST'; -- Trước: 0

-- 1. ĐÚNG - INSERT nhiều dòng -> TongTien tự tăng thành 119.000đ
INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES
    ('DH_TEST', 1, 2, 35000, N'Ít đá', 'SP01', 'M'),
    ('DH_TEST', 2, 1, 49000, N'',      'SP02', 'M');
SELECT MaDonHang, TongTien FROM DonHang WHERE MaDonHang = 'DH_TEST'; -- Sau: 119000

-- 2. ĐÚNG - UPDATE số lượng -> TongTien tự cập nhật thành 154.000đ
UPDATE DongDonHang SET SoLuong = 3 WHERE MaDonHang = 'DH_TEST' AND STTDong = 1;
SELECT MaDonHang, TongTien FROM DonHang WHERE MaDonHang = 'DH_TEST'; -- Sau: 154000

-- 3. ĐÚNG - DELETE 1 dòng -> TongTien tự giảm còn 105.000đ
DELETE FROM DongDonHang WHERE MaDonHang = 'DH_TEST' AND STTDong = 2;
SELECT MaDonHang, TongTien FROM DonHang WHERE MaDonHang = 'DH_TEST'; -- Sau: 105000

-- 4. LỖI 50031 - Thử INSERT / UPDATE / DELETE trên đơn đã hoàn thành ('DH001')
INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES ('DH001', 99, 1, 35000, N'Test lỗi INSERT', 'SP01', 'M');

UPDATE DongDonHang SET SoLuong = 5 WHERE MaDonHang = 'DH001' AND STTDong = 1;

DELETE FROM DongDonHang WHERE MaDonHang = 'DH001' AND STTDong = 1;

-- Dọn đơn test
DELETE FROM DonHang WHERE MaDonHang = 'DH_TEST';
```

#### b. Trigger 2 (Thuần trên 1 bảng) — `trg_PhanCongCa_KiemTraNghiepVu`
* **Bảng dữ liệu chính liên quan:** `PhanCongCa` *(không có bảng phụ bị sửa đổi)*
* **Vì sao không thể viết bằng `CHECK` constraint:** Phải đếm tổng số dòng (`COUNT(*)`) theo cặp `(MaNV, NgayTruc)` trên toàn bảng `PhanCongCa` và so sánh trạng thái cũ trong bảng `deleted` trước khi cho phép `UPDATE`/`DELETE`.
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Bảo vệ quy định lao động và tính toàn vẹn chấm công trong nghiệp vụ điều phối xếp lịch ca làm việc (BTL 1 mục 2.2.5) tại **Giao diện Quản trị Chi nhánh, Nhân sự và Phân công ca làm việc** (BTL 1 mục 3.2.3).
  * **Thời điểm kích hoạt (fire):** `AFTER INSERT, UPDATE, DELETE` trên bảng `PhanCongCa`.
  * **Thao tác chính & điều kiện xử lý:**
    1. Kiểm tra bảng `deleted`: nếu bất kỳ bản ghi cũ nào đang có `TrangThai = 'DaHoanThanh'` thì chặn sửa/xóa (`ROLLBACK` + `THROW 50041`).
    2. Kiểm tra từ các cặp `(MaNV, NgayTruc)` duy nhất (`SELECT DISTINCT`) trong `inserted`: đếm tổng số ca có `TrangThai <> 'DaHuy'` của nhân viên đó trong cùng ngày; nếu `> 2` thì chặn (`ROLLBACK` + `THROW 50042`).
* **Flowchart:**
```mermaid
flowchart TD
    A["Trigger fire: AFTER INSERT / UPDATE / DELETE trên PhanCongCa"] --> B{"Tồn tại dòng trong deleted có TrangThai = DaHoanThanh?"}
    B -- Đúng --> E1["ROLLBACK TRANSACTION + THROW 50041: Không sửa/xóa ca đã hoàn thành"]
    B -- Sai --> C["Lấy tập (MaNV, NgayTruc) DISTINCT từ inserted"]
    C --> D{"Đếm số ca TrangThai <> DaHuy trong PhanCongCa của (MaNV, NgayTruc) > 2?"}
    D -- Đúng --> E2["ROLLBACK TRANSACTION + THROW 50042: Quá 2 ca/ngày"]
    D -- Sai --> F["Chấp nhận giao tác & Kết thúc"]
```
* **Câu lệnh tạo Trigger:**
```sql
CREATE OR ALTER TRIGGER dbo.trg_PhanCongCa_KiemTraNghiepVu
ON dbo.PhanCongCa
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Không cho sửa hoặc xóa ca đã hoàn thành (xét trên deleted)
    IF EXISTS (
        SELECT 1
        FROM deleted d
        WHERE d.TrangThai = 'DaHoanThanh'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50041, N'Lỗi nghiệp vụ: Không thể chỉnh sửa hoặc xóa phân công ca đã hoàn thành.', 1;
    END;

    -- 2. Mỗi nhân viên chỉ được phân công tối đa 2 ca (không bị hủy) trong cùng 1 ngày
    -- Lưu ý: Dùng SELECT DISTINCT để tránh nhân chéo khi INSERT/UPDATE nhiều dòng cùng (MaNV, NgayTruc)
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT DISTINCT MaNV, NgayTruc FROM inserted
        ) AS affected
        JOIN PhanCongCa p ON p.MaNV = affected.MaNV AND p.NgayTruc = affected.NgayTruc
        WHERE p.TrangThai <> 'DaHuy'
        GROUP BY p.MaNV, p.NgayTruc
        HAVING COUNT(*) > 2
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50042, N'Lỗi nghiệp vụ: Một nhân viên không được phân công quá 2 ca trong cùng một ngày.', 1;
    END;
END;
GO
```
* **Nhóm câu lệnh kiểm tra Trigger 2 (đủ `INSERT`, `UPDATE`, `DELETE` — ĐÚNG & LỖI):**
```sql
-- 1. ĐÚNG - INSERT 2 ca hợp lệ trong cùng ngày '2026-12-10' + 1 ca ngày '2026-12-11'
INSERT INTO PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, VaiTroTrongCa)
VALUES
    ('NV01', '2026-12-10', 'Sang',  'CN01', 'DaPhanCong', N'Pha chế'),
    ('NV01', '2026-12-10', 'Chieu', 'CN01', 'DaPhanCong', N'Thu ngân'),
    ('NV01', '2026-12-11', 'Sang',  'CN01', 'DaPhanCong', N'Phục vụ');
SELECT * FROM PhanCongCa WHERE MaNV = 'NV01';

-- 2. LỖI 50042 (INSERT) - Thêm ca thứ 3 ngày '2026-12-10' -> ROLLBACK
INSERT INTO PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, VaiTroTrongCa)
VALUES ('NV01', '2026-12-10', 'Toi', 'CN01', 'DaPhanCong', N'Phục vụ');

-- 3. LỖI 50042 (UPDATE) - Đổi ca ngày '2026-12-11' sang ca 'Toi' ngày '2026-12-10' (gây thành 3 ca) -> ROLLBACK
UPDATE PhanCongCa
SET NgayTruc = '2026-12-10', KhungGio = 'Toi'
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-11' AND KhungGio = 'Sang';

-- 4. ĐÚNG (UPDATE & DELETE) - Hoàn thành ca Sang, xóa ca Chieu & ca ngày 11
UPDATE PhanCongCa SET TrangThai = 'DaHoanThanh'
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Sang';

DELETE FROM PhanCongCa
WHERE MaNV = 'NV01' AND ((NgayTruc = '2026-12-10' AND KhungGio = 'Chieu') OR NgayTruc = '2026-12-11');
SELECT * FROM PhanCongCa WHERE MaNV = 'NV01';

-- 5. LỖI 50041 (UPDATE & DELETE) - Thử sửa hoặc xóa ca đã 'DaHoanThanh' -> ROLLBACK
UPDATE PhanCongCa SET VaiTroTrongCa = N'Phục vụ'
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Sang';

DELETE FROM PhanCongCa
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Sang';
```

---

### 2.3 Thủ tục có xử lý dữ liệu trả về từ 1 hay nhiều bảng, dùng điều kiện & vòng lặp (2.5đ)

#### a. Thủ tục 1 — `sp_DoiDiemVaNangHang` *(gắn với màn hình `/hoi-vien`)*
* **Bảng liên quan:** `KhachHang`, `NguoiDung`, `Voucher`, `VoucherCaNhan`, `HangHoiVien`, `ThuocHang`.
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Thực hiện nghiệp vụ đổi điểm thưởng lấy `N` voucher cá nhân và đồng bộ hạng hội viên mới nhất cho khách hàng khi bấm **Đổi ngay** tại **Màn hình Thông tin Hội viên & Đổi Voucher (`/hoi-vien`)** (BTL 1 mục 2.2.1 & 3.1.4).
  * **Các thao tác chính:** Kiểm tra điều kiện hợp lệ (số lượng >= 1, khách hàng & voucher tồn tại, voucher cho phép đổi điểm, đủ `DiemThuong`, chưa vượt `TongSoLuongPhatHanh`) → Mở giao dịch (`TRANSACTION`) dùng vòng lặp `WHILE` cấp từng bản ghi `VoucherCaNhan` với `ID` tự tăng và hạn dùng +30 ngày → Trừ `DiemThuong` của `KhachHang` → Đồng bộ các mốc `HangHoiVien` đủ điều kiện vào `ThuocHang` → Trả về thông tin tổng hợp khách hàng, số điểm còn lại và hạng hiện tại từ nhiều bảng.
* **Input:** `@MaKH VARCHAR(20)`, `@MaVoucher VARCHAR(30)`, `@SoLuongDoi INT`.
* **Output:** 1 bảng kết quả (1 dòng) gồm `MaKH`, `HoTen`, `DiemThuongConLai`, `DiemTichLuy`, `HangHienTai`, `SoVoucherVuaDoi`, `TenVoucher`; nếu sai điều kiện ném ngoại lệ `50051`–`50056`.
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu sp_DoiDiemVaNangHang"] --> B{"@SoLuongDoi >= 1, KH & Voucher tồn tại, SoDiemCanDoi > 0?"}
    B -- Sai --> E1["THROW 50051..50054"]
    B -- Đúng --> C{"DiemThuong >= SoDiemCanDoi * @SoLuongDoi?"}
    C -- Sai --> E2["THROW 50055: Không đủ điểm"]
    C -- Đúng --> D{"DaPhatHanh + @SoLuongDoi <= TongSoLuongPhatHanh (nếu > 0)?"}
    D -- Sai --> E3["THROW 50056: Vượt giới hạn phát hành"]
    D -- Đúng --> F["BEGIN TRANSACTION; @i = 1; Lấy @NextID = MAX(ID)"]
    F --> G{"@i <= @SoLuongDoi?"}
    G -- Đúng --> H["@NextID += 1; INSERT VoucherCaNhan; @i += 1"]
    H --> G
    G -- Sai --> I["UPDATE KhachHang trừ DiemThuong"]
    I --> J["Đồng bộ INSERT vào ThuocHang các hạng đủ DiemTichLuy"]
    J --> K["COMMIT TRANSACTION"]
    K --> L["SELECT TOP 1 thông tin KH + NguoiDung + HangHoiVien hiện tại"]
    L --> M["Kết thúc"]
```
* **Câu lệnh tạo thủ tục:**
```sql
USE AssignmentDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DoiDiemVaNangHang
    @MaKH        VARCHAR(20),
    @MaVoucher   VARCHAR(30),
    @SoLuongDoi  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @SoLuongDoi IS NULL OR @SoLuongDoi < 1
        THROW 50051, N'Lỗi: Số lượng voucher cần đổi phải >= 1.', 1;

    IF NOT EXISTS (SELECT 1 FROM KhachHang WHERE MaKH = @MaKH)
        THROW 50052, N'Lỗi: Không tìm thấy khách hàng.', 1;

    DECLARE @SoDiemCanDoi INT, @TongPhatHanh INT, @TenVoucher NVARCHAR(150);
    SELECT
        @SoDiemCanDoi = SoDiemCanDoi,
        @TongPhatHanh = TongSoLuongPhatHanh,
        @TenVoucher   = TenVoucher
    FROM Voucher
    WHERE MaVoucher = @MaVoucher;

    IF @TenVoucher IS NULL
        THROW 50053, N'Lỗi: Không tìm thấy loại voucher.', 1;

    IF @SoDiemCanDoi <= 0
        THROW 50054, N'Lỗi: Loại voucher này không áp dụng hình thức đổi điểm.', 1;

    DECLARE @DiemThuongHienTai INT, @DiemTichLuyHienTai INT;
    SELECT
        @DiemThuongHienTai  = DiemThuong,
        @DiemTichLuyHienTai = DiemTichLuy
    FROM KhachHang
    WHERE MaKH = @MaKH;

    DECLARE @TongDiemCan INT = @SoDiemCanDoi * @SoLuongDoi;
    IF @DiemThuongHienTai < @TongDiemCan
        THROW 50055, N'Lỗi: Khách hàng không đủ điểm thưởng để đổi số lượng voucher này.', 1;

    DECLARE @DaPhatHanh INT = (SELECT COUNT(*) FROM VoucherCaNhan WHERE MaVoucher = @MaVoucher);
    IF @TongPhatHanh > 0 AND (@DaPhatHanh + @SoLuongDoi) > @TongPhatHanh
        THROW 50056, N'Lỗi: Số lượng voucher phát hành đã đạt giới hạn tối đa.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @NextID INT = ISNULL((SELECT MAX(ID) FROM VoucherCaNhan WHERE MaVoucher = @MaVoucher), 0);
        DECLARE @Today DATE = CAST(GETDATE() AS DATE);
        DECLARE @HanSuDung DATE = DATEADD(DAY, 30, @Today);
        DECLARE @i INT = 1;

        WHILE @i <= @SoLuongDoi
        BEGIN
            SET @NextID = @NextID + 1;
            INSERT INTO VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
            VALUES (@MaVoucher, @NextID, @Today, @HanSuDung, 'ChuaSuDung', @MaKH, NULL, 0);
            SET @i = @i + 1;
        END;

        UPDATE KhachHang
        SET DiemThuong = DiemThuong - @TongDiemCan
        WHERE MaKH = @MaKH;

        -- Đồng bộ các hạng hội viên đủ điều kiện từ DiemTichLuy
        INSERT INTO ThuocHang (MaKH, MaHang, ThoiDiemLenHang)
        SELECT @MaKH, hh.MaHang, GETDATE()
        FROM HangHoiVien hh
        WHERE @DiemTichLuyHienTai >= hh.DiemTichLuyToiThieu
          AND NOT EXISTS (
              SELECT 1 FROM ThuocHang th
              WHERE th.MaKH = @MaKH AND th.MaHang = hh.MaHang
          );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    -- Trả về thông tin tổng hợp từ nhiều bảng sau khi đổi điểm
    SELECT TOP 1
        kh.MaKH,
        nd.Ho + N' ' + nd.Ten AS HoTen,
        kh.DiemThuong AS DiemThuongConLai,
        kh.DiemTichLuy,
        hh.TenHang AS HangHienTai,
        @SoLuongDoi AS SoVoucherVuaDoi,
        @TenVoucher AS TenVoucher
    FROM KhachHang kh
    JOIN NguoiDung nd ON kh.MaKH = nd.MaNguoiDung
    LEFT JOIN ThuocHang th ON kh.MaKH = th.MaKH
    LEFT JOIN HangHoiVien hh ON th.MaHang = hh.MaHang
    WHERE kh.MaKH = @MaKH
    ORDER BY hh.DiemTichLuyToiThieu DESC;
END;
GO
```
* **Câu lệnh test Thủ tục 1:**
```sql
-- LỖI 50051: Số lượng <= 0
EXEC dbo.sp_DoiDiemVaNangHang 'KH01', 'VC_GIAM20K', 0;
-- LỖI 50052: Khách hàng không tồn tại
EXEC dbo.sp_DoiDiemVaNangHang 'KH99', 'VC_GIAM20K', 1;
-- LỖI 50053: Voucher không tồn tại
EXEC dbo.sp_DoiDiemVaNangHang 'KH01', 'VC_SAI', 1;
-- LỖI 50054: Voucher tặng không áp dụng đổi điểm (SoDiemCanDoi = 0)
EXEC dbo.sp_DoiDiemVaNangHang 'KH01', 'VC_TANG_KM01', 1;
-- LỖI 50055: KH03 chỉ có 90 điểm, đổi 5 voucher (250 điểm) -> báo lỗi
EXEC dbo.sp_DoiDiemVaNangHang 'KH03', 'VC_GIAM20K', 5;
-- LỖI 50056: VC_GIOIHAN giới hạn 2 suất, đã phát hành 1 -> đổi 2 suất vượt giới hạn
EXEC dbo.sp_DoiDiemVaNangHang 'KH01', 'VC_GIOIHAN', 2;

-- ĐÚNG 1: KH01 (280 điểm) đổi 2 voucher VC_GIAM20K (-100 điểm -> còn 180 điểm)
SELECT MaKH, DiemThuong FROM KhachHang WHERE MaKH = 'KH01';
EXEC dbo.sp_DoiDiemVaNangHang 'KH01', 'VC_GIAM20K', 2;
SELECT * FROM VoucherCaNhan WHERE MaNguoiSoHuu = 'KH01';

-- ĐÚNG 2: KH04 (200 điểm thưởng, 220 điểm tích lũy, mới ghi H01) đổi 1 voucher -> tự động nâng hạng H02 (Bạc)
SELECT * FROM ThuocHang WHERE MaKH = 'KH04';
EXEC dbo.sp_DoiDiemVaNangHang 'KH04', 'VC_GIAM20K', 1;
SELECT * FROM ThuocHang WHERE MaKH = 'KH04';
```

#### b. Thủ tục 2 — `sp_ThongKeDoanhThuChiNhanh` *(báo cáo & xếp loại chi nhánh)*
* **Bảng liên quan:** `ChiNhanh`, `DonHang`, `DongDonHang`, `SanPham`.
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Tổng hợp kết quả kinh doanh định kỳ theo khoảng ngày cho toàn chuỗi cửa hàng (doanh thu, số đơn, điểm sao trung bình, món bán chạy nhất và xếp loại hiệu quả) — phục vụ chức năng báo cáo đánh giá chi nhánh (BTL 1 mục 2.2.5) tại **Giao diện Quản trị Khuyến mãi và Giám sát chất lượng phục vụ** (BTL 1 mục 3.2.4).
  * **Các thao tác chính:** Kiểm tra `@TuNgay <= @DenNgay` → Khởi tạo bảng tạm `#ThongKeCN` → Mở `CURSOR` duyệt từng chi nhánh trong `ChiNhanh` bằng vòng lặp `WHILE @@FETCH_STATUS = 0` → Với mỗi chi nhánh, tính `SoDonHoanThanh`, `DoanhThu`, `SaoTrungBinh` từ `DonHang`, tìm `MonBanChayNhat` từ `DongDonHang JOIN SanPham`, phân nhánh `IF / ELSE IF / ELSE` gán `XepLoai` (`Xuất sắc` / `Đạt chỉ tiêu` / `Cần thúc đẩy doanh số` / `Chưa phát sinh đơn`) → Trả về bảng tổng hợp sắp xếp theo doanh thu giảm dần.
* **Input:** `@TuNgay DATE`, `@DenNgay DATE`.
* **Output:** Bảng tổng hợp các chi nhánh gồm `MaChiNhanh`, `TenChiNhanh`, `SoDonHoanThanh`, `DoanhThu`, `SaoTrungBinh`, `MonBanChayNhat`, `XepLoai`; ném lỗi `50061` nếu khoảng ngày không hợp lệ.
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu sp_ThongKeDoanhThuChiNhanh"] --> B{"@TuNgay và @DenNgay khác NULL và @TuNgay <= @DenNgay?"}
    B -- Sai --> E1["THROW 50061: Khoảng ngày không hợp lệ"]
    B -- Đúng --> C["Tạo bảng tạm #ThongKeCN; Mở CURSOR cur_cn trên ChiNhanh"]
    C --> D["FETCH NEXT chi nhánh tiếp theo"]
    D --> E{"@@FETCH_STATUS = 0?"}
    E -- Đúng --> F["Tính SoDon, DoanhThu, SaoTB từ DonHang (HoanThanh & DaThanhToan)"]
    F --> G["Tìm TOP 1 MonBanChayNhat từ DongDonHang JOIN SanPham"]
    G --> H{"Phân loại XepLoai theo SoDon, DoanhThu, SaoTB"}
    H --> I["INSERT kết quả vào #ThongKeCN"]
    I --> D
    E -- Sai --> J["CLOSE & DEALLOCATE cur_cn"]
    J --> K["SELECT * FROM #ThongKeCN ORDER BY DoanhThu DESC; DROP TABLE #ThongKeCN"]
    K --> L["Kết thúc"]
```
* **Câu lệnh tạo thủ tục:**
```sql
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeDoanhThuChiNhanh
    @TuNgay   DATE,
    @DenNgay  DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        THROW 50061, N'Lỗi: Khoảng thời gian thống kê không hợp lệ (TuNgay <= DenNgay).', 1;

    CREATE TABLE #ThongKeCN (
        MaChiNhanh     VARCHAR(20),
        TenChiNhanh    NVARCHAR(150),
        SoDonHoanThanh INT,
        DoanhThu       DECIMAL(18, 2),
        SaoTrungBinh   DECIMAL(4, 2),
        MonBanChayNhat NVARCHAR(150),
        XepLoai        NVARCHAR(50)
    );

    DECLARE @MaCN VARCHAR(20), @TenCN NVARCHAR(150);
    DECLARE @SoDon INT, @DoanhThu DECIMAL(18, 2), @SaoTB DECIMAL(4, 2);
    DECLARE @MonHot NVARCHAR(150), @XepLoai NVARCHAR(50);

    DECLARE cur_cn CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaChiNhanh, TenChiNhanh FROM ChiNhanh;

    OPEN cur_cn;
    FETCH NEXT FROM cur_cn INTO @MaCN, @TenCN;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @SoDon = 0;
        SET @DoanhThu = 0;
        SET @SaoTB = NULL;
        SET @MonHot = N'Chưa có dữ liệu';

        SELECT
            @SoDon    = COUNT(*),
            @DoanhThu = ISNULL(SUM(TongTien), 0),
            @SaoTB    = AVG(CAST(SoSao AS DECIMAL(4, 2)))
        FROM DonHang
        WHERE MaChiNhanh = @MaCN
          AND TrangThaiDon = 'HoanThanh'
          AND TrangThaiThanhToan = 'DaThanhToan'
          AND CAST(ThoiGianDat AS DATE) BETWEEN @TuNgay AND @DenNgay;

        SELECT TOP 1
            @MonHot = sp.TenSanPham + N' (' + sp.size + N')'
        FROM DongDonHang ddh
        JOIN DonHang dh ON ddh.MaDonHang = dh.MaDonHang
        JOIN SanPham sp ON ddh.MaSanPham = sp.MaSanPham AND ddh.size = sp.size
        WHERE dh.MaChiNhanh = @MaCN
          AND dh.TrangThaiDon = 'HoanThanh'
          AND dh.TrangThaiThanhToan = 'DaThanhToan'
          AND CAST(dh.ThoiGianDat AS DATE) BETWEEN @TuNgay AND @DenNgay
        GROUP BY sp.TenSanPham, sp.size
        ORDER BY SUM(ddh.SoLuong) DESC;

        IF @SoDon = 0
            SET @XepLoai = N'Chưa phát sinh đơn';
        ELSE IF @DoanhThu >= 5000000 AND ISNULL(@SaoTB, 5) >= 4.0
            SET @XepLoai = N'Xuất sắc';
        ELSE IF @DoanhThu >= 1000000
            SET @XepLoai = N'Đạt chỉ tiêu';
        ELSE
            SET @XepLoai = N'Cần thúc đẩy doanh số';

        INSERT INTO #ThongKeCN
        VALUES (@MaCN, @TenCN, @SoDon, @DoanhThu, @SaoTB, @MonHot, @XepLoai);

        FETCH NEXT FROM cur_cn INTO @MaCN, @TenCN;
    END;

    CLOSE cur_cn;
    DEALLOCATE cur_cn;

    SELECT * FROM #ThongKeCN ORDER BY DoanhThu DESC, SoDonHoanThanh DESC;
    DROP TABLE #ThongKeCN;
END;
GO
```
* **Câu lệnh test Thủ tục 2:**
```sql
-- LỖI 50061: Từ ngày > Đến ngày
EXEC dbo.sp_ThongKeDoanhThuChiNhanh '2026-12-31', '2026-01-01';

-- ĐÚNG: Minh họa đủ 4 nhóm xếp loại (CN01: Xuất sắc, CN02: Đạt chỉ tiêu, CN04: Cần thúc đẩy doanh số, CN03: Chưa phát sinh đơn)
EXEC dbo.sp_ThongKeDoanhThuChiNhanh '2026-01-01', '2026-12-31';
```

---

### 2.4 Hàm có xử lý dữ liệu trả về từ 1 hay nhiều bảng, dùng điều kiện & vòng lặp (2.5đ)
> *(Lưu ý quan trọng trên SQL Server: Bên trong `CREATE FUNCTION` **không được** chứa `THROW`, lệnh ghi lên bảng thật, hay hàm side-effecting như `GETDATE()` — nếu dùng `GETDATE()` sẽ gặp lỗi biên dịch `Msg 443`. Do đó ngày áp dụng được truyền tường minh qua tham số `@NgayApDung DATE`.)*

#### a. Hàm 1 — `fn_TinhTongGiamGiaDonHang` *(gắn với màn hình `/dat-hang`)*
* **Bảng liên quan:** `ThuocHang`, `HangHoiVien`, `VoucherCaNhan`, `Voucher`.
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Tính tổng số tiền được giảm giá của một đơn hàng (gồm chiết khấu theo hạng hội viên cao nhất của khách hàng cộng dồn nhiều voucher cá nhân hợp lệ được chọn áp dụng) tại **Màn hình Thực đơn, Giỏ hàng & Đặt hàng (`/dat-hang`)** (BTL 1 mục 2.2.1 & 3.1.3).
  * **Các thao tác chính:** Nếu `@TongTien <= 0` trả về `0` → Nếu có `@MaKH`, truy vấn hạng hội viên cao nhất trong `ThuocHang JOIN HangHoiVien` tính `@GiamHang` → Dùng vòng lặp `WHILE` tách chuỗi `@DanhSachVoucher` (dạng `'MaVoucher:ID,...'`), loại voucher trùng lặp qua bảng biến `@Processed`, kiểm tra chủ sở hữu, trạng thái `ChuaSuDung`, `HanSuDung >= @NgayApDung` và `TongTien >= DieuKienApDung` → Tính giảm theo `PhanTram` hoặc `TienCoDinh`, giới hạn bởi `SoTienGiamToiDa` và phần tiền còn lại `@Remaining` → Trả về tổng tiền giảm (không vượt `@TongTien`).
* **Input:**
  * `@MaKH VARCHAR(20)` — Mã khách hàng (`NULL` nếu khách vãng lai)
  * `@TongTien DECIMAL(18, 2)` — Tổng giá trị đơn trước giảm
  * `@DanhSachVoucher NVARCHAR(MAX)` — Danh sách voucher áp dụng dạng `'MaVoucher:ID,MaVoucher2:ID2'` (hoặc `NULL`)
  * `@NgayApDung DATE` — Ngày kiểm tra hiệu lực voucher (khi gọi truyền `CAST(GETDATE() AS DATE)` hoặc ngày cụ thể)
* **Output:** Giá trị `DECIMAL(18, 2)` — Tổng số tiền được giảm (từ `0` đến `@TongTien`).
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu fn_TinhTongGiamGiaDonHang"] --> B{"@TongTien > 0?"}
    B -- Sai --> R0["RETURN 0"]
    B -- Đúng --> C{"@MaKH IS NOT NULL?"}
    C -- Đúng --> D["Lấy TiLeChietKhau hạng cao nhất (ThuocHang JOIN HangHoiVien) -> Tính @GiamHang"]
    C -- Sai --> E["@GiamHang = 0"]
    D --> F["@Remaining = @TongTien - @GiamHang"]
    E --> F
    F --> G{"Có @MaKH, @DanhSachVoucher, @NgayApDung và @Remaining > 0?"}
    G -- Sai --> Z["RETURN MIN(@TongTien, @GiamHang + @GiamVoucher)"]
    G -- Đúng --> H{"Còn token trong @Work và @Remaining > 0?"}
    H -- Sai --> Z
    H -- Đúng --> I["Tách MaVoucher:ID; Kiểm tra chưa có trong @Processed"]
    I --> J{"Voucher thuộc @MaKH, ChuaSuDung, HanSuDung >= @NgayApDung và @TongTien >= DieuKienApDung?"}
    J -- Sai --> H
    J -- Đúng --> K["Tính @Disc theo PhanTram/TienCoDinh, chặn bởi SoTienGiamToiDa & @Remaining"]
    K --> L["@GiamVoucher += @Disc; @Remaining -= @Disc"]
    L --> H
```
* **Câu lệnh tạo Hàm:**
```sql
USE AssignmentDB;
GO

CREATE OR ALTER FUNCTION dbo.fn_TinhTongGiamGiaDonHang
(
    @MaKH             VARCHAR(20),
    @TongTien         DECIMAL(18, 2),
    @DanhSachVoucher  NVARCHAR(MAX),
    @NgayApDung       DATE
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    IF @TongTien IS NULL OR @TongTien <= 0
        RETURN 0;

    DECLARE @GiamHang DECIMAL(18, 2) = 0;
    DECLARE @TiLeChietKhau DECIMAL(5, 2) = 0;

    IF @MaKH IS NOT NULL
    BEGIN
        SELECT TOP 1 @TiLeChietKhau = hh.TiLeChietKhau
        FROM ThuocHang th
        JOIN HangHoiVien hh ON th.MaHang = hh.MaHang
        WHERE th.MaKH = @MaKH
        ORDER BY hh.DiemTichLuyToiThieu DESC;

        IF @TiLeChietKhau > 0
            SET @GiamHang = ROUND(@TongTien * @TiLeChietKhau / 100.0, 0);
    END;

    IF @GiamHang > @TongTien SET @GiamHang = @TongTien;

    DECLARE @Remaining DECIMAL(18, 2) = @TongTien - @GiamHang;
    DECLARE @GiamVoucher DECIMAL(18, 2) = 0;

    IF @MaKH IS NOT NULL
       AND @NgayApDung IS NOT NULL
       AND @DanhSachVoucher IS NOT NULL
       AND LTRIM(RTRIM(@DanhSachVoucher)) <> ''
       AND @Remaining > 0
    BEGIN
        DECLARE @Work NVARCHAR(MAX) = LTRIM(RTRIM(@DanhSachVoucher)) + ',';
        DECLARE @Pos INT;
        DECLARE @Token NVARCHAR(100);
        DECLARE @Colon INT, @MaVC VARCHAR(30), @VcID INT;
        DECLARE @LoaiUuDai VARCHAR(20), @GiaTriUuDai DECIMAL(18, 2),
                @GiamToiDa DECIMAL(18, 2), @DieuKien DECIMAL(18, 2), @Disc DECIMAL(18, 2);
        DECLARE @Processed TABLE (MaVoucher VARCHAR(30), ID INT, PRIMARY KEY (MaVoucher, ID));

        WHILE LEN(@Work) > 0 AND @Remaining > 0
        BEGIN
            SET @Pos = CHARINDEX(',', @Work);
            SET @Token = LTRIM(RTRIM(LEFT(@Work, @Pos - 1)));
            SET @Work = SUBSTRING(@Work, @Pos + 1, LEN(@Work));

            SET @Colon = CHARINDEX(':', @Token);
            IF @Colon > 1
            BEGIN
                SET @MaVC = LEFT(@Token, @Colon - 1);
                SET @VcID = TRY_CAST(SUBSTRING(@Token, @Colon + 1, LEN(@Token)) AS INT);

                IF @VcID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Processed WHERE MaVoucher = @MaVC AND ID = @VcID)
                BEGIN
                    INSERT INTO @Processed VALUES (@MaVC, @VcID);

                    SET @LoaiUuDai = NULL;
                    SET @GiaTriUuDai = 0;
                    SET @GiamToiDa = 0;
                    SET @DieuKien = 0;

                    SELECT
                        @LoaiUuDai   = v.LoaiUuDai,
                        @GiaTriUuDai = v.GiaTriUuDai,
                        @GiamToiDa   = v.SoTienGiamToiDa,
                        @DieuKien    = v.DieuKienApDung
                    FROM VoucherCaNhan vcn
                    JOIN Voucher v ON vcn.MaVoucher = v.MaVoucher
                    WHERE vcn.MaVoucher = @MaVC
                      AND vcn.ID = @VcID
                      AND vcn.MaNguoiSoHuu = @MaKH
                      AND vcn.TrangThai = 'ChuaSuDung'
                      AND vcn.HanSuDung >= @NgayApDung;

                    IF @LoaiUuDai IS NOT NULL AND @TongTien >= @DieuKien
                    BEGIN
                        IF @LoaiUuDai = 'PhanTram'
                            SET @Disc = ROUND(@TongTien * @GiaTriUuDai / 100.0, 0);
                        ELSE
                            SET @Disc = @GiaTriUuDai;

                        IF @GiamToiDa > 0 AND @Disc > @GiamToiDa
                            SET @Disc = @GiamToiDa;
                        IF @Disc > @Remaining
                            SET @Disc = @Remaining;

                        SET @GiamVoucher = @GiamVoucher + @Disc;
                        SET @Remaining = @Remaining - @Disc;
                    END;
                END;
            END;
        END;
    END;

    DECLARE @TongGiam DECIMAL(18, 2) = @GiamHang + @GiamVoucher;
    IF @TongGiam > @TongTien SET @TongGiam = @TongTien;
    RETURN @TongGiam;
END;
GO
```
* **Câu lệnh test Hàm 1:**
```sql
-- Trường hợp BIÊN / KHÔNG ĐỦ ĐIỀU KIỆN:
-- 1. Đơn <= 0 -> 0đ
SELECT dbo.fn_TinhTongGiamGiaDonHang('KH01', 0, 'VC_GIAM20K:1', '2026-12-07') AS Giam_Don0;
-- 2. Đơn 40.000đ < điều kiện tối thiểu 60.000đ -> chỉ giảm hạng Bạc 5% = 2.000đ
SELECT dbo.fn_TinhTongGiamGiaDonHang('KH01', 40000, 'VC_GIAM20K:1', '2026-12-07') AS Giam_ChuaDu60K;
-- 3. Voucher #2 đã HetHan -> bị bỏ qua, chỉ giảm hạng Bạc 5% = 5.000đ
SELECT dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, 'VC_GIAM20K:2', '2026-12-07') AS Giam_VoucherHetHan;

-- Trường hợp ĐÚNG:
-- 4. Khách vãng lai (MaKH = NULL) -> 0đ
SELECT dbo.fn_TinhTongGiamGiaDonHang(NULL, 100000, 'VC_GIAM20K:1', '2026-12-07') AS Giam_KhachVangLai;
-- 5. KH01 (Hạng Bạc 5% = 5.000đ) + cộng dồn 2 voucher VC_GIAM20K:1 (20.000đ) & VC_GIAM25PCT:2 (25% = 25.000đ) trên đơn 100.000đ -> 50.000đ
SELECT dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, 'VC_GIAM20K:1,VC_GIAM25PCT:2', '2026-12-07') AS Giam_CongDon2Voucher_KH01;
-- 6. KH02 (Hạng Vàng 10% = 20.000đ) + VC_GIAM25PCT:1 (25% = 50.000đ, bị chặn tối đa 35.000đ) trên đơn 200.000đ -> 55.000đ
SELECT dbo.fn_TinhTongGiamGiaDonHang('KH02', 200000, 'VC_GIAM25PCT:1', '2026-12-07') AS Giam_HopLe_KH02;
```

#### b. Hàm 2 — `fn_TinhGiaTriThucTeCombo` *(kiểm tra & định giá Combo lồng nhau)*
* **Bảng liên quan:** `Combo`, `ComboBaoGomSP`, `SanPham`, `LichSuGia`.
* **Mô tả chi tiết:**
  * **Mục đích & Usecase / Màn hình:** Tính tổng giá trị bán lẻ thực tế của toàn bộ các sản phẩm thành phần cấu tạo nên một gói Combo tại một ngày áp dụng (hỗ trợ cả trường hợp Combo chứa Combo con theo mô tả BTL 1 mục 4.4) để Quản lý đối chiếu mức tiết kiệm khi thiết lập giá Combo tại **Giao diện Quản trị Thực đơn, Sản phẩm và Giá bán** (BTL 1 mục 3.2.2).
  * **Các thao tác chính:** Kiểm tra `(MaCombo, sizeCombo)` có tồn tại trong `Combo` (nếu không trả về `0`) → Nạp các thành phần cấp 1 từ `ComboBaoGomSP` vào bảng hàng đợi `@Queue` kèm hệ số số lượng → Dùng vòng lặp `WHILE` (có biến chặn `@LoopGuard < 100` chống vòng lặp vô hạn) duyệt từng phần tử chưa xử lý: nếu là `Combo` con thì đẩy các món bên trong vào `@Queue` với `SoLuong * @CurHeSo`; nếu là món lẻ thì tra giá hiệu lực gần nhất `<= @NgayApDung` trong `LichSuGia`, trừ `GiaGiamThem` trong `SanPham` và cộng dồn vào `@TongGiaTri`.
* **Input:** `@MaCombo VARCHAR(20)`, `@sizeCombo VARCHAR(20)`, `@NgayApDung DATE` (có thể `NULL` để lấy mức giá mới nhất trong lịch sử giá).
* **Output:** `DECIMAL(18, 2)` — Tổng giá trị bán lẻ các món thành phần trong Combo (`0` nếu không phải Combo).
* **Flowchart:**
```mermaid
flowchart TD
    A["Bắt đầu fn_TinhGiaTriThucTeCombo"] --> B{"(MaCombo, sizeCombo) tồn tại trong bảng Combo?"}
    B -- Sai --> R0["RETURN 0"]
    B -- Đúng --> C["Nạp thành phần cấp 1 từ ComboBaoGomSP vào @Queue; @TongGiaTri = 0; @LoopGuard = 0"]
    C --> D{"Còn dòng DaDuyet = 0 trong @Queue và @LoopGuard < 100?"}
    D -- Sai --> Z["RETURN @TongGiaTri"]
    D -- Đúng --> E["Lấy TOP 1 dòng chưa duyệt; Đánh dấu DaDuyet = 1; @LoopGuard += 1"]
    E --> F{"Phần tử này là một Combo con?"}
    F -- Đúng --> G["INSERT thành phần của Combo con vào @Queue với HeSo = SoLuong * @CurHeSo"]
    G --> D
    F -- Sai --> H["Tra MucGiaApDung gần nhất trong LichSuGia và GiaGiamThem trong SanPham"]
    H --> I{"@GiaGoc > @GiamThem?"}
    I -- Đúng --> J["@TongGiaTri += (@GiaGoc - @GiamThem) * @CurHeSo"]
    I -- Sai --> D
    J --> D
```
* **Câu lệnh tạo Hàm:**
```sql
CREATE OR ALTER FUNCTION dbo.fn_TinhGiaTriThucTeCombo
(
    @MaCombo     VARCHAR(20),
    @sizeCombo   VARCHAR(20),
    @NgayApDung  DATE
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Combo WHERE MaCombo = @MaCombo AND size = @sizeCombo)
        RETURN 0;

    DECLARE @TongGiaTri DECIMAL(18, 2) = 0;
    DECLARE @Queue TABLE (
        RowId    INT IDENTITY(1, 1) PRIMARY KEY,
        MaSP     VARCHAR(20),
        Sz       VARCHAR(20),
        HeSo     INT,
        DaDuyet  BIT DEFAULT 0
    );

    INSERT INTO @Queue (MaSP, Sz, HeSo)
    SELECT MaSanPham, sizeSanPham, SoLuong
    FROM ComboBaoGomSP
    WHERE MaCombo = @MaCombo AND sizeCombo = @sizeCombo;

    DECLARE @LoopGuard INT = 0;
    DECLARE @CurRow INT, @CurMa VARCHAR(20), @CurSz VARCHAR(20), @CurHeSo INT;
    DECLARE @GiaGoc DECIMAL(18, 2), @GiamThem DECIMAL(18, 2);

    WHILE EXISTS (SELECT 1 FROM @Queue WHERE DaDuyet = 0) AND @LoopGuard < 100
    BEGIN
        SET @LoopGuard = @LoopGuard + 1;

        SELECT TOP 1
            @CurRow = RowId, @CurMa = MaSP, @CurSz = Sz, @CurHeSo = HeSo
        FROM @Queue
        WHERE DaDuyet = 0
        ORDER BY RowId;

        UPDATE @Queue SET DaDuyet = 1 WHERE RowId = @CurRow;

        IF EXISTS (SELECT 1 FROM Combo WHERE MaCombo = @CurMa AND size = @CurSz)
        BEGIN
            INSERT INTO @Queue (MaSP, Sz, HeSo)
            SELECT MaSanPham, sizeSanPham, SoLuong * @CurHeSo
            FROM ComboBaoGomSP
            WHERE MaCombo = @CurMa AND sizeCombo = @CurSz;
        END
        ELSE
        BEGIN
            SET @GiaGoc = 0;
            SET @GiamThem = 0;

            SELECT TOP 1 @GiaGoc = MucGiaApDung
            FROM LichSuGia
            WHERE MaSanPham = @CurMa
              AND size = @CurSz
              AND (@NgayApDung IS NULL OR NgayCoHieuLuc <= @NgayApDung)
            ORDER BY NgayCoHieuLuc DESC;

            SELECT @GiamThem = GiaGiamThem
            FROM SanPham
            WHERE MaSanPham = @CurMa AND size = @CurSz;

            IF @GiaGoc > @GiamThem
                SET @TongGiaTri = @TongGiaTri + ((@GiaGoc - @GiamThem) * @CurHeSo);
        END;
    END;

    RETURN @TongGiaTri;
END;
GO
```
* **Câu lệnh test Hàm 2:**
```sql
-- Trường hợp LỖI / KHÔNG PHẢI COMBO -> trả về 0
SELECT dbo.fn_TinhGiaTriThucTeCombo('SP01', 'M', '2026-12-07') AS KhongPhaiCombo;

-- Trường hợp ĐÚNG (Combo 1 cấp): CB01 = SP01(M: 35.000) + SP04(39.000) = 74.000đ (giá bán Combo 65.000đ)
SELECT dbo.fn_TinhGiaTriThucTeCombo('CB01', 'Standard', '2026-12-07') AS TongGiaTriGoc_CB01;

-- Trường hợp ĐÚNG (Combo lồng Combo 2 cấp): CB02 = CB01(74.000) + SP02(49.000 - 5.000 = 44.000) = 118.000đ
SELECT dbo.fn_TinhGiaTriThucTeCombo('CB02', 'Standard', '2026-12-07') AS TongGiaTriGoc_CB02;
```

---

## PHẦN 3. HIỆN THỰC ỨNG DỤNG (10 điểm)

### 3.1 Mô tả công nghệ, cấu trúc source, kiến trúc
* **Kiến trúc tổng thể:** 3 tầng `Client (Next.js React UI) ↔ Backend (Next.js App Router API Routes) ↔ Database (Microsoft SQL Server 2022)`.
* **Công nghệ sử dụng:**
  * **Frontend:** Next.js 16 (App Router), React 19, TypeScript, Tailwind CSS v4, `lucide-react` (`app/app/`).
  * **Backend (khi nối DB thật):** Next.js Route Handlers (`app/app/api/.../route.ts`) kết hợp driver **`mssql`** (node-mssql) dùng connection pool chung (`app/app/lib/mssql.ts`), đọc biến môi trường `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` từ `docker-compose.yaml`.
  * **Database:** Microsoft SQL Server 2022 chạy trên Docker (`btl_mssql`), port nội bộ Docker là **`1433`**, port ánh xạ ra máy host là **`1435`** (`127.0.0.1:1435:1433` theo [docker-compose.yaml](file:///run/media/huynguyen/Data/HCMUT/DB/BTL/DB-Assignment2/docker-compose.yaml#L13)).

### 3.2 Chi tiết hiện thực theo 3 Yêu cầu & Sơ đồ tương tác `FE - BE - DB`

> **Đối chiếu quy tắc đề bài (trang 8 `Requirement.pdf`):** Yêu cầu 1 (`/quan-ly-san-pham`) và Yêu cầu 2 (`/dat-hang`) **không trùng màn hình**; Yêu cầu 3 được hiện thực cả trên `/dat-hang` (Hàm 2.4) lẫn `/hoi-vien` (Thủ tục 2.3).

#### A. Màn hình 1 — Quản lý Danh mục & Sản phẩm (`/quan-ly-san-pham`) → Yêu cầu 1 (Phần 2.1)
* **Mô tả chức năng:** Hiển thị danh sách sản phẩm toàn chuỗi (tìm kiếm, lọc danh mục), thêm mới, chỉnh sửa, xóa sản phẩm; chuyển sang chế độ từng chi nhánh để cập nhật trạng thái mở bán (`ConMon`/`TamHet`/`KhongBan`).
* **Sử dụng thủ tục:** `sp_InsertSanPham`, `sp_UpdateSanPham`, `sp_DeleteSanPham` (Phần 2.1).
* **Sử dụng hàm:** Không.
* **Liên quan đến trigger:** Không trực tiếp; thao tác Xóa hưởng lợi từ Index 3 (`IX_DongDonHang_SanPham`).
* **Sequence Diagram (FE - BE - DB):**
```mermaid
sequenceDiagram
    actor QL as Quản lý
    participant FE as Next.js UI (/quan-ly-san-pham)
    participant BE as API Route (/api/san-pham)
    participant DB as SQL Server (AssignmentDB)

    QL->>FE: Mở màn hình Quản lý Sản phẩm
    FE->>BE: GET /api/san-pham
    BE->>DB: SELECT SanPham JOIN DanhMuc, LichSuGia, ChiNhanhBaoGomSP
    DB-->>BE: Danh sách sản phẩm
    BE-->>FE: JSON danh sách sản phẩm

    QL->>FE: Nhấn Thêm / Sửa / Xóa sản phẩm
    FE->>BE: POST / PUT / DELETE /api/san-pham
    BE->>DB: EXEC sp_InsertSanPham / sp_UpdateSanPham / sp_DeleteSanPham
    alt Hợp lệ
        DB-->>BE: Thực thi thành công (+ ghi LichSuGia/bảng con nếu Thêm mới)
        BE-->>FE: HTTP 200 OK
        FE-->>QL: Cập nhật bảng & hiện thông báo xanh
    else Vi phạm điều kiện (50001..50026)
        DB-->>BE: THROW lỗi 50001..50026
        BE-->>FE: HTTP 400 Bad Request + message lỗi từ SQL
        FE-->>QL: Hiện banner đỏ báo lỗi nghiệp vụ
    end
```

#### B. Màn hình 2 — Thực đơn, Giỏ hàng & Đặt hàng (`/dat-hang`) → Yêu cầu 2 (Trigger 2.2) + Yêu cầu 3 (Hàm 2.4)
* **Mô tả chức năng:** Chọn chi nhánh & khách hàng, duyệt thực đơn theo danh mục, tùy biến size/ghi chú, thêm/tăng/giảm/xóa món trong giỏ hàng, chọn voucher từ ví cá nhân để xem số tiền giảm tự động và xác nhận thanh toán.
* **Liên quan đến trigger:** `trg_DongDonHang_CapNhatTongTien` (Phần 2.2.a) — tự động tính lại `DonHang.TongTien` sau mọi `INSERT`/`UPDATE`/`DELETE` trên `DongDonHang`, đồng thời chặn sửa đơn đã hoàn thành.
* **Sử dụng hàm:** `fn_TinhTongGiamGiaDonHang` (Phần 2.4.a) — tính tổng chiết khấu hạng hội viên + các voucher hợp lệ.
* **Sử dụng thủ tục:** Không trực tiếp (ví voucher hưởng lợi từ Index 2 `IX_VoucherCaNhan_ChuaSuDung`).
* **Sequence Diagram (FE - BE - DB):**
```mermaid
sequenceDiagram
    actor KH as Khách hàng
    participant FE as Next.js UI (/dat-hang)
    participant BE as API Route (/api/don-hang)
    participant DB as SQL Server (AssignmentDB)

    KH->>FE: Thêm / Sửa số lượng / Xóa món trong giỏ
    FE->>BE: POST / PATCH / DELETE /api/don-hang/[maDon]/items
    BE->>DB: INSERT / UPDATE / DELETE trên DongDonHang
    Note over DB: Trigger trg_DongDonHang_CapNhatTongTien tự fire - kiểm tra trạng thái đơn và cập nhật DonHang.TongTien
    BE->>DB: SELECT DonHang.TongTien & DongDonHang
    DB-->>BE: Đơn hàng với TongTien mới nhất
    BE-->>FE: JSON giỏ hàng + TongTien
    FE-->>KH: Cập nhật tổng tiền giỏ hàng

    KH->>FE: Chọn voucher áp dụng & Thanh toán
    FE->>BE: POST /api/don-hang/[maDon]/complete
    BE->>DB: SELECT dbo.fn_TinhTongGiamGiaDonHang(@MaKH, @TongTien, @DSVoucher, CAST(GETDATE() AS DATE))
    DB-->>BE: TongGiam
    BE->>DB: TRANSACTION: Cập nhật VoucherCaNhan (DaSuDung), DonHang (HoanThanh), KhachHang (+điểm), ThuocHang
    DB-->>BE: Commit thành công
    BE-->>FE: HTTP 200 OK (Thực trả & điểm thưởng)
    FE-->>KH: Hiển thị xác nhận thanh toán
```

#### C. Màn hình 3 — Thông tin Hội viên & Đổi Voucher (`/hoi-vien`) → Yêu cầu 3 (Thủ tục 2.3)
* **Mô tả chức năng:** Xem thẻ hội viên điện tử (điểm thưởng, điểm tích lũy, hạng hiện tại, thanh tiến độ lên hạng), chọn số lượng voucher muốn đổi bằng điểm thưởng, và xem ví voucher cá nhân phân theo trạng thái (`ChuaSuDung`, `DaSuDung`, `HetHan`).
* **Sử dụng thủ tục:** `sp_DoiDiemVaNangHang` (Phần 2.3.a) — vòng lặp cấp `N` voucher cá nhân, trừ `DiemThuong` và đồng bộ hạng hội viên.
* **Sử dụng hàm / trigger:** Không trực tiếp (truy vấn ví voucher dùng Index 2 `IX_VoucherCaNhan_ChuaSuDung`).
* **Sequence Diagram (FE - BE - DB):**
```mermaid
sequenceDiagram
    actor KH as Khách hàng
    participant FE as Next.js UI (/hoi-vien)
    participant BE as API Route (/api/hoi-vien/redeem)
    participant DB as SQL Server (AssignmentDB)

    KH->>FE: Chọn voucher, số lượng đổi & nhấn Đổi ngay
    FE->>BE: POST /api/hoi-vien/redeem (MaKH, MaVoucher, SoLuongDoi)
    BE->>DB: EXEC dbo.sp_DoiDiemVaNangHang @MaKH, @MaVoucher, @SoLuongDoi
    alt Đủ điểm & hợp lệ
        Note over DB: WHILE (1..SoLuongDoi) INSERT VoucherCaNhan, UPDATE KhachHang trừ DiemThuong, đồng bộ ThuocHang
        DB-->>BE: Result set (DiemThuongConLai, HangHienTai, ...)
        BE-->>FE: HTTP 200 OK + danh sách VoucherCaNhan mới
        FE-->>KH: Cập nhật số điểm & thêm voucher vào Ví
    else Không đủ điểm / sai tham số (50051..50056)
        DB-->>BE: THROW lỗi 50051..50056
        BE-->>FE: HTTP 400 Bad Request + message lỗi
        FE-->>KH: Hiển thị thông báo lỗi trên UI
    end
```

### 3.3 Việc cần làm để chuyển `app/` từ Mock DB sang SQL Server thật
1. **Cài driver `mssql` trong `app/` và tạo pool kết nối dùng chung:**
   * Cài `mssql` + `@types/mssql` trong `app/`.
   * Tạo `app/app/lib/mssql.ts` đọc `process.env.DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` (trong Docker là `mssql:1433`, chạy ngoài host là `127.0.0.1:1435`).
2. **Tạo API Routes & lưu ý đồng bộ dữ liệu giữa UI và SQL:**
   * **`/api/san-pham` (`GET/POST/PUT/DELETE`):**
     * Gọi `sp_InsertSanPham`, `sp_UpdateSanPham`, `sp_DeleteSanPham` và bắt đúng mã lỗi **`50001`–`50026`** trả HTTP 400 hiển thị lên banner đỏ.
     * *Lưu ý quan trọng về bảng con:* Form `/quan-ly-san-pham` hiện có chọn `LoaiSP` (`DoUong`/`DoAn`/`Topping`/`Combo`) và `MucGiaApDung`. Khi gọi `POST /api/san-pham`, sau khi `sp_InsertSanPham` thành công, BE ghi thêm 1 dòng `LichSuGia` và 1 dòng vào bảng con tương ứng; cần bổ sung ô nhập (hoặc giá trị mặc định rõ ràng) cho các cột `NOT NULL` của bảng con (`DoUong.DungTich`, `DoAn.DinhLuong`/`NgayNhap`/`HanSuDung`, `Topping.TrongLuong`).
   * **`/api/don-hang` & `/api/don-hang/[maDon]/items` & `/complete`:**
     * Thao tác `DongDonHang` để SQL Server tự chạy Trigger `trg_DongDonHang_CapNhatTongTien` và trả về `DonHang.TongTien` mới nhất.
     * Gọi `SELECT dbo.fn_TinhTongGiamGiaDonHang(@MaKH, @TongTien, @DanhSachVoucher, CAST(GETDATE() AS DATE))` để lấy tổng giảm giá.
     * *Lưu ý đồng bộ `SoTienThucGiam`:* Vì hàm SQL là scalar function chỉ trả về `TongGiam` (không trả mảng từng voucher như bản mock `DbContext.tsx`), ở bước `POST /api/don-hang/[maDon]/complete`, BE sẽ gọi hàm SQL để xác nhận tổng giảm chính thức, đồng thời tính phần `SoTienThucGiam` tương ứng cho từng bản ghi khi `UPDATE VoucherCaNhan SET TrangThai = 'DaSuDung', MaDonHang = @MaDonHang, SoTienThucGiam = ...`.
   * **`/api/hoi-vien/redeem` (`POST`):** Gọi `EXEC dbo.sp_DoiDiemVaNangHang` và bắt mã lỗi `50051`–`50056`.
3. **Hoàn thiện các chi tiết UI nhỏ phục vụ demo & vấn đáp:**
   * Gắn nút mở popup **SQL Log** trong `app/app/components/Navbar.tsx` (đã có sẵn `showLogs` và khung popup) để hiển thị trực tiếp lệnh SP/Trigger/Function vừa thực thi trên SQL Server.
   * Ở `/dat-hang`, bổ sung chọn `PTThanhToan`, `DiaChiNhan` (Nhận tại quán / Giao hàng) và bảng "Đơn hàng gần đây" hiển thị `MaDonHang`, `TrangThaiDon`, `TongTien` từ DB để giảng viên thấy rõ `TongTien` biến động và có thể thử lỗi Trigger `50031`.
   * Ở `/hoi-vien`, thêm tab **`HetHan`** trong Ví Voucher cho khớp `CK_VoucherCaNhan_HopLe` và BTL 1 mục 3.1.4.
   * Ở `/quan-ly-san-pham`, thêm hộp thoại xác nhận trước khi Xóa.

---

## PHẦN 4 & PHỤ LỤC & QUY CÁCH BÁO CÁO (Trang 8–12 `Requirement.pdf`)

### 1. Bảng ghi chú các thay đổi so với BTL 1 (Phụ lục — Trang 12 `Requirement.pdf`)

| Nội dung thay đổi | Phiên bản cũ (BTL 1) | Phiên bản mới (BTL 2) | Lý do |
|---|---|---|---|
| **Thêm cột dẫn xuất `TongTien` vào bảng `DonHang`** | `TongTien` chỉ là thuộc tính dẫn xuất trên EERD, chưa ghi cột trong Mapping bảng `DonHang` | Thêm cột `TongTien DECIMAL(18, 2) NOT NULL DEFAULT 0` + `CK_DonHang_DanhGia_Diem_Tien` (`TongTien >= 0`) | Lưu tổng giá trị đơn hàng để tăng tốc truy vấn thống kê doanh thu và tự động đồng bộ qua Trigger `trg_DongDonHang_CapNhatTongTien` (Mục 2.2.a) |
| **Cho phép `ChiNhanh.MaQuanLy` nhận `NULL` tạm thời & thêm Filtered Unique Index** | BTL 1 mô tả mỗi chi nhánh bắt buộc có 1 quản lý duy nhất (`MaQuanLy -> NhanVien`) | `MaQuanLy VARCHAR(20) NULL` kết hợp `CREATE UNIQUE INDEX UQ_ChiNhanh_MaQuanLy ON ChiNhanh(MaQuanLy) WHERE MaQuanLy IS NOT NULL` | Tránh vòng khóa ngoại giữa `ChiNhanh` và `NhanVien` khi khởi tạo dữ liệu mới, đồng thời vẫn đảm bảo ràng buộc 1-1 (mỗi nhân viên chỉ quản lý tối đa 1 chi nhánh) |
| **Chuẩn hóa khóa ngoại `ComboBaoGomSP(MaCombo, sizeCombo)`** | Mapping BTL 1 mục 6 ghi tham chiếu tới `SanPham(MaSanPham, size)` | `FK_ComboBaoGomSP_Combo` tham chiếu trực tiếp tới `Combo(MaCombo, size)` | Đảm bảo chặt chẽ ở mức CSDL rằng chỉ sản phẩm thuộc loại `Combo` mới có thể chứa các sản phẩm thành phần |

### 2. Các bảng hành chính & Checklist bắt buộc trước buổi báo cáo
1. **Phần thêm (nếu có):** Ghi rõ Họ tên – MSSV người làm và trình bày đầy đủ như nội dung bắt buộc.
2. **Bảng kê nhiệm vụ (Trang 9–10 `Requirement.pdf`):** Phân chia từng dòng cho 3 thành viên (Nguyễn Đình Huy, Võ Văn Gia Khánh, Nguyễn An Nhật) — **mỗi hàng chỉ 1 sinh viên đánh dấu `x`**, điền rõ bảng liên quan và điểm đề xuất.
3. **Bảng Đánh giá của giáo viên (Trang 11 `Requirement.pdf`):** Điền sẵn họ tên, MSSV và `% Tổng điểm đề xuất` đã đồng thuận; để trống các cột chấm điểm/nhận xét của giảng viên.
4. **Checklist trước khi nộp & đi vấn đáp:**
   * [ ] Toàn bộ câu lệnh SQL trong cuốn báo cáo ở **dạng TEXT** (không dán ảnh chụp code).
   * [ ] Mỗi nội dung có ảnh chụp DBMS đều có **ít nhất 1 ảnh chụp bao quát toàn màn hình DBMS** đang dùng, kèm mô tả diễn giải.
   * [ ] Tạo sẵn toàn bộ 31 bảng, dữ liệu mẫu, 3 index, 2 trigger, 5 thủ tục (2.1 + 2.3), 2 hàm trên `AssignmentDB` **trước buổi báo cáo** (không đợi tới lúc chấm mới chạy tạo).
   * [ ] Chuẩn bị sẵn file script chứa bộ câu lệnh test ĐÚNG & LỖI để demo nhanh khi giảng viên yêu cầu.
   * [ ] Tất cả 3 thành viên đều nắm toàn bộ các phần (giảng viên có thể hỏi chéo phần của thành viên khác).
