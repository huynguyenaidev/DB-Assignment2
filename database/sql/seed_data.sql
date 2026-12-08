-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- Script dữ liệu mẫu chuẩn hóa đầy đủ cho toàn bộ 31/31 bảng
-- Tương thích 100% với create_table.sql (28 CK_*, UQ_ChiNhanh_MaQuanLy),
-- chạy an toàn cả TRƯỚC và SAU khi tạo Trigger 2.2, phủ đầy đủ các nhánh
-- của 5 câu truy vấn (1.3), 5 thủ tục (2.1, 2.3), 2 trigger (2.2), 2 hàm (2.4)
-- ============================================================================

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ----------------------------------------------------------------------------
-- 1. ChiNhanh (4 chi nhánh: 3 DangMoBan + 1 TamNgung; tạm để MaQuanLy = NULL
--    do tham chiếu vòng với NhanVien) & ChiNhanh_SDT
-- ----------------------------------------------------------------------------
INSERT INTO ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua)
VALUES
    ('CN01', N'CN Lý Thường Kiệt (Q.10)',  N'268 Lý Thường Kiệt, P.14, Q.10, TP.HCM',  'DangMoBan', 106.657891, 10.772109, '07:00:00', '22:30:00'),
    ('CN02', N'CN Nguyễn Huệ (Q.1)',       N'42 Nguyễn Huệ, Bến Nghé, Q.1, TP.HCM',    'DangMoBan', 106.703712, 10.774518, '07:00:00', '23:00:00'),
    ('CN03', N'CN Làng Đại Học (Thủ Đức)', N'Đông Hòa, Dĩ An / TP. Thủ Đức',            'DangMoBan', 106.802450, 10.875620, '06:30:00', '22:00:00'),
    ('CN04', N'CN Phú Nhuận (Q. Phú Nhuận)', N'118 Phan Xích Long, P.2, Q. Phú Nhuận, TP.HCM', 'TamNgung', 106.688920, 10.799510, '07:30:00', '22:00:00');

INSERT INTO ChiNhanh_SDT (MaChiNhanh, SDT)
VALUES
    ('CN01', '02838651111'),
    ('CN01', '02838651112'),
    ('CN02', '02838222222'),
    ('CN03', '02837243333'),
    ('CN04', '02835174444');

-- ----------------------------------------------------------------------------
-- 2. NguoiDung (5 Nhân viên + 4 Khách hàng), NguoiDung_SDT, NhanVien,
--    NhanVien_BangCap, bổ nhiệm Quản lý cho đủ 4 ChiNhanh, CaLamViec, PhanCongCa
-- ----------------------------------------------------------------------------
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
    ('NV01', '0901111001'),
    ('NV02', '0901111002'),
    ('NV03', '0901111003'),
    ('NV04', '0901111004'),
    ('NV05', '0901111005'),
    ('KH01', '0912345001'),
    ('KH01', '0988345001'),
    ('KH02', '0912345002'),
    ('KH03', '0912345003'),
    ('KH04', '0912345004');

INSERT INTO NhanVien (MaNV, CCCD, NgayVaoLam, TrangThai, MaChiNhanh, MaNguoiGiamSat)
VALUES
    ('NV01', '079098001122', '2024-01-10', 'DangLam', 'CN01', NULL),
    ('NV02', '079200003344', '2025-03-01', 'DangLam', 'CN02', 'NV01'),
    ('NV03', '079199005566', '2025-05-15', 'DangLam', 'CN03', 'NV01'),
    ('NV04', '079197007788', '2025-08-01', 'DangLam', 'CN04', 'NV01'),
    ('NV05', '079202009900', '2026-02-01', 'TamNghi', 'CN01', 'NV01');

INSERT INTO NhanVien_BangCap (MaNV, BangCap, TenChungChi, NamCap)
VALUES
    ('NV01', N'Đại học',       N'Cử nhân Quản trị Kinh doanh',        2020),
    ('NV01', N'Chứng chỉ F&B', N'Quản lý Cửa hàng Chuỗi F&B',         2023),
    ('NV02', N'Chứng chỉ nghề', N'Barista Chuyên nghiệp SCA Level 1', 2023),
    ('NV03', N'Cao đẳng',      N'Quản trị Nhà hàng - Khách sạn',      2022),
    ('NV04', N'Chứng chỉ F&B', N'An toàn Vệ sinh Thực phẩm',          2024),
    ('NV05', N'Chứng chỉ nghề', N'Pha chế Đồ uống Cơ bản',            2025);

-- Bổ nhiệm Quản lý 1-1 cho đủ cả 4 chi nhánh (thỏa BTL1 Mục 4.1 & UQ_ChiNhanh_MaQuanLy)
UPDATE ChiNhanh SET MaQuanLy = 'NV01', NgayBoNhiem = '2024-02-01' WHERE MaChiNhanh = 'CN01';
UPDATE ChiNhanh SET MaQuanLy = 'NV02', NgayBoNhiem = '2025-04-01' WHERE MaChiNhanh = 'CN02';
UPDATE ChiNhanh SET MaQuanLy = 'NV03', NgayBoNhiem = '2025-06-01' WHERE MaChiNhanh = 'CN03';
UPDATE ChiNhanh SET MaQuanLy = 'NV04', NgayBoNhiem = '2025-09-01' WHERE MaChiNhanh = 'CN04';

-- Ca làm việc & dữ liệu nền PhanCongCa (để trống ngày 10-11/12 cho NV01 test Trigger 2.2.b)
INSERT INTO CaLamViec (NgayTruc, KhungGio)
VALUES
    ('2026-12-09', 'Sang'),
    ('2026-12-10', 'Sang'),
    ('2026-12-10', 'Chieu'),
    ('2026-12-10', 'Toi'),
    ('2026-12-11', 'Sang');

INSERT INTO PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES
    ('NV02', '2026-12-09', 'Sang',  'CN02', 'DaHoanThanh',  N'Mở ca đúng giờ',         N'Quản lý ca'),
    ('NV03', '2026-12-09', 'Sang',  'CN03', 'DaHuy',        N'Xin nghỉ phép đột xuất', N'Pha chế'),
    ('NV02', '2026-12-10', 'Sang',  'CN02', 'DaPhanCong',   N'Trực quầy sáng',         N'Thu ngân'),
    ('NV04', '2026-12-10', 'Chieu', 'CN04', 'DangThucHien', N'Kiểm tra thiết bị quán', N'Quản lý ca');

-- ----------------------------------------------------------------------------
-- 3. HangHoiVien, KhachHang & ThuocHang
--    (ThuocHang lưu lịch sử nhiều hạng của KH01, KH02 để minh họa Nested Query 1 ở Câu 5;
--     KH04 đã đủ 220 điểm lên hạng Bạc nhưng chưa ghi H02 vào ThuocHang
--     để minh họa tự động đồng bộ nâng hạng trong sp_DoiDiemVaNangHang)
-- ----------------------------------------------------------------------------
INSERT INTO HangHoiVien (MaHang, TenHang, DiemTichLuyToiThieu, TiLeChietKhau)
VALUES
    ('H01', N'Thành viên', 0,    0),
    ('H02', N'Bạc',        200,  5),
    ('H03', N'Vàng',       500,  10),
    ('H04', N'Kim Cương',  1000, 15);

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

-- ----------------------------------------------------------------------------
-- 4. DanhMuc, SanPham (đủ 4 size S/M/L/Standard), 4 bảng con (DoUong, DoAn,
--    Topping, Combo), HinhAnh_SanPham, DoAn_Topping, DoUong_Topping,
--    ComboBaoGomSP, LichSuGia (có mốc quá khứ + hiện tại + tương lai),
--    ChiNhanhBaoGomSP (đủ cho cả 4 chi nhánh)
-- ----------------------------------------------------------------------------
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
    -- 3 sản phẩm chuyên biệt để test đủ các nhánh lỗi 50024, 50025, 50026 của sp_DeleteSanPham:
    ('SP06', 'Standard', N'Sốt Kem Trứng',        N'Topping sốt kem trứng ăn kèm bánh.',    0,    N'Topping',   'DM05'), -- chỉ dính DoAn_Topping (50026)
    ('SP07', 'Standard', N'Bánh Croissant Bơ',    N'Bánh sừng bò nướng bơ Pháp.',           0,    N'Bánh ngọt', 'DM04'), -- chỉ dính SanPhamApDungDuocVoucher (50025)
    ('SP08', 'M',        N'Trà Sen Vàng',         N'Trà ô long hương sen và hạt sen tươi.', 0,    N'Mới',       'DM02'), -- chỉ dính ComboBaoGomSP (50024)
    ('CB01', 'Standard', N'Combo Sáng Tỉnh Táo',  N'1 Cà Phê Sữa Đá (M) + 1 Tiramisu.',     0,    N'Combo',     'DM06'),
    ('CB02', 'Standard', N'Combo Đôi Bạn Thân',   N'1 Combo Sáng Tỉnh Táo + 1 Trà Đào.',    0,    N'Combo',     'DM06'),
    ('CB03', 'Standard', N'Combo Trà Chiều',      N'1 Trà Sen Vàng (M) + 1 Tiramisu.',      0,    N'Combo',     'DM06');

INSERT INTO DoUong (MaSanPham, size, DungTich)
VALUES
    ('SP01', 'S', 250),
    ('SP01', 'M', 350),
    ('SP01', 'L', 500),
    ('SP02', 'M', 450),
    ('SP03', 'M', 450),
    ('SP08', 'M', 450);

INSERT INTO DoAn (MaSanPham, size, DinhLuong, NgayNhap, HanSuDung, CachBaoQuan)
VALUES
    ('SP04', 'Standard', 120.00, '2026-12-01', '2026-12-10', N'Bảo quản lạnh 2-6 độ C'),
    ('SP07', 'Standard', 90.00,  '2026-12-05', '2026-12-12', N'Bảo quản nơi khô ráo, làm nóng trước khi dùng');

INSERT INTO Topping (MaSanPham, size, TrongLuong)
VALUES
    ('SP05', 'Standard', 30.00),
    ('SP06', 'Standard', 25.00);

INSERT INTO HinhAnh_SanPham (MaSanPham, size, HinhAnh)
VALUES
    ('SP01', 'S',        'https://cdn.cafehcmut.vn/img/sp01-s.jpg'),
    ('SP01', 'M',        'https://cdn.cafehcmut.vn/img/sp01-m-main.jpg'),
    ('SP01', 'M',        'https://cdn.cafehcmut.vn/img/sp01-m-detail.jpg'),
    ('SP01', 'L',        'https://cdn.cafehcmut.vn/img/sp01-l.jpg'),
    ('SP02', 'M',        'https://cdn.cafehcmut.vn/img/sp02-m.jpg'),
    ('SP03', 'M',        'https://cdn.cafehcmut.vn/img/sp03-m.jpg'),
    ('SP04', 'Standard', 'https://cdn.cafehcmut.vn/img/sp04-tiramisu.jpg'),
    ('SP05', 'Standard', 'https://cdn.cafehcmut.vn/img/sp05-tranchau.jpg'),
    ('SP06', 'Standard', 'https://cdn.cafehcmut.vn/img/sp06-kemtrung.jpg'),
    ('SP07', 'Standard', 'https://cdn.cafehcmut.vn/img/sp07-croissant.jpg'),
    ('SP08', 'M',        'https://cdn.cafehcmut.vn/img/sp08-trasenvang.jpg'),
    ('CB01', 'Standard', 'https://cdn.cafehcmut.vn/img/cb01-sangtinhtao.jpg'),
    ('CB02', 'Standard', 'https://cdn.cafehcmut.vn/img/cb02-doibanthan.jpg'),
    ('CB03', 'Standard', 'https://cdn.cafehcmut.vn/img/cb03-trachieu.jpg');

INSERT INTO DoUong_Topping (MaDoUong, SizeDoUong, MaTopping, SizeTopping)
VALUES
    ('SP01', 'M', 'SP05', 'Standard'),
    ('SP02', 'M', 'SP05', 'Standard');

INSERT INTO DoAn_Topping (MaDoAn, SizeDoAn, MaTopping, SizeTopping)
VALUES
    ('SP04', 'Standard', 'SP06', 'Standard');

INSERT INTO Combo (MaCombo, size)
VALUES
    ('CB01', 'Standard'),
    ('CB02', 'Standard'),
    ('CB03', 'Standard');

INSERT INTO ComboBaoGomSP (MaCombo, sizeCombo, MaSanPham, sizeSanPham, SoLuong)
VALUES
    ('CB01', 'Standard', 'SP01', 'M',        1),
    ('CB01', 'Standard', 'SP04', 'Standard', 1),
    ('CB02', 'Standard', 'CB01', 'Standard', 1),
    ('CB02', 'Standard', 'SP02', 'M',        1),
    ('CB03', 'Standard', 'SP08', 'M',        1),
    ('CB03', 'Standard', 'SP04', 'Standard', 1);

-- Có đủ 3 mốc giá cho SP01(M): quá khứ (2025-06-01), hiện tại (2026-01-01) và tương lai (2027-06-01)
-- (minh họa lọc bảng giá áp dụng năm 2026 ở Câu 3)
INSERT INTO LichSuGia (MaSanPham, size, NgayCoHieuLuc, MucGiaApDung)
VALUES
    ('SP01', 'S',        '2026-01-01', 29000),
    ('SP01', 'M',        '2025-06-01', 32000),
    ('SP01', 'M',        '2026-01-01', 35000),
    ('SP01', 'M',        '2027-06-01', 38000),
    ('SP01', 'L',        '2026-01-01', 45000),
    ('SP02', 'M',        '2026-01-01', 49000),
    ('SP03', 'M',        '2026-01-01', 55000),
    ('SP04', 'Standard', '2026-01-01', 39000),
    ('SP05', 'Standard', '2026-01-01', 10000),
    ('SP06', 'Standard', '2026-01-01', 12000),
    ('SP07', 'Standard', '2026-01-01', 35000),
    ('SP08', 'M',        '2026-01-01', 45000),
    ('CB01', 'Standard', '2026-01-01', 65000),
    ('CB02', 'Standard', '2026-01-01', 105000),
    ('CB03', 'Standard', '2026-01-01', 75000);

-- Đầy đủ menu cả 4 chi nhánh (thỏa ràng buộc mỗi chi nhánh >= 1 SP; CN01 có SP03/M = TamHet minh họa lọc ở Câu 1)
INSERT INTO ChiNhanhBaoGomSP (MaChiNhanh, MaSanPham, size, TrangThai)
VALUES
    ('CN01', 'SP01', 'S',        'ConMon'), ('CN01', 'SP01', 'M',        'ConMon'),
    ('CN01', 'SP01', 'L',        'ConMon'), ('CN01', 'SP02', 'M',        'ConMon'),
    ('CN01', 'SP03', 'M',        'TamHet'), ('CN01', 'SP04', 'Standard', 'ConMon'),
    ('CN01', 'SP05', 'Standard', 'ConMon'), ('CN01', 'CB01', 'Standard', 'ConMon'),
    ('CN01', 'CB02', 'Standard', 'ConMon'),
    ('CN02', 'SP01', 'M',        'ConMon'), ('CN02', 'SP01', 'L',        'TamHet'),
    ('CN02', 'SP02', 'M',        'ConMon'), ('CN02', 'SP03', 'M',        'ConMon'),
    ('CN02', 'SP04', 'Standard', 'ConMon'),
    ('CN03', 'SP01', 'M',        'ConMon'), ('CN03', 'SP01', 'L',        'ConMon'),
    ('CN03', 'CB01', 'Standard', 'ConMon'),
    ('CN04', 'SP01', 'S',        'ConMon'), ('CN04', 'SP01', 'M',        'ConMon'),
    ('CN04', 'SP04', 'Standard', 'ConMon');

-- ----------------------------------------------------------------------------
-- 5. ChienDichKhuyenMai, KhuyenMai_HoiVien, Voucher, phạm vi áp dụng Voucher
-- ----------------------------------------------------------------------------
INSERT INTO ChienDichKhuyenMai (MaKM, TenKM, ThoiGianBatDau, ThoiGianKetThuc, MoTa)
VALUES
    ('KM01', N'Ưu đãi Cuối Năm',   '2026-11-01', '2027-06-30', N'Giảm giá cho hội viên từ hạng Bạc trở lên'),
    ('KM02', N'Chào Hè Năng Động', '2026-06-01', '2026-08-31', N'Chiến dịch ưu đãi mùa hè đã kết thúc cho toàn bộ hội viên');

INSERT INTO KhuyenMai_HoiVien (MaHang, MaKM)
VALUES
    ('H02', 'KM01'),
    ('H03', 'KM01'),
    ('H04', 'KM01'),
    ('H01', 'KM02'),
    ('H02', 'KM02'),
    ('H03', 'KM02'),
    ('H04', 'KM02');

INSERT INTO Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
VALUES
    ('VC_GIAM20K',   N'Giảm 20.000đ đơn từ 60K',       'PhoThong',  'TienCoDinh', 20000, 50,  100, 20000, 60000,  NULL),
    ('VC_GIAM25PCT', N'Giảm 25% (tối đa 35.000đ)',     'ChienDich', 'PhanTram',   25,    80,  50,  35000, 50000,  'KM01'),
    ('VC_GIAM50K',   N'Giảm 50.000đ đơn từ 120K',      'PhoThong',  'TienCoDinh', 50000, 120, 30,  50000, 120000, NULL),
    ('VC_TANG_KM01', N'Tặng 15.000đ (không đổi điểm)', 'ChienDich', 'TienCoDinh', 15000, 0,   20,  15000, 40000,  'KM01'), -- test lỗi 50054
    ('VC_GIOIHAN',   N'Giảm 30.000đ giới hạn 2 suất',  'PhoThong',  'TienCoDinh', 30000, 50,  2,   30000, 80000,  NULL);   -- test lỗi 50056

INSERT INTO SanPhamApDungDuocVoucher (MaVoucher, MaSanPham, size)
VALUES
    ('VC_GIAM20K',   'SP01', 'M'),
    ('VC_GIAM20K',   'SP02', 'M'),
    ('VC_GIAM20K',   'SP07', 'Standard'), -- SP07 chỉ gắn ở đây để test nhánh 50025
    ('VC_GIAM25PCT', 'SP01', 'L'),
    ('VC_GIAM25PCT', 'SP03', 'M'),
    ('VC_GIAM25PCT', 'SP04', 'Standard');

INSERT INTO ChiNhanhApDungDuocVoucher (MaVoucher, MaChiNhanh)
VALUES
    ('VC_GIAM20K',   'CN01'),
    ('VC_GIAM20K',   'CN02'),
    ('VC_GIAM20K',   'CN03'),
    ('VC_GIAM25PCT', 'CN01'),
    ('VC_GIAM25PCT', 'CN02');

-- ----------------------------------------------------------------------------
-- 6. DonHang, DongDonHang & VoucherCaNhan
--    (Tạo ở trạng thái DangChon -> INSERT DongDonHang -> UPDATE trạng thái cuối
--     để chạy an toàn cả khi đã bật Trigger trg_DongDonHang_CapNhatTongTien)
-- ----------------------------------------------------------------------------
INSERT INTO DonHang (MaDonHang, ThoiGianDat, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, DiaChiNhan, MaKH, MaNV, MaChiNhanh)
VALUES
    ('DH001', '2026-12-02 09:15:00', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       'KH01', 'NV01', 'CN01'),
    ('DH002', '2026-12-03 14:20:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH02', 'NV02', 'CN02'),
    ('DH003', '2026-12-04 16:00:00', 'UngDung', 'ViDienTu',    'DangChon', 'ChuaThanhToan', N'268 Lý Thường Kiệt, Q.10', 'KH02', 'NV01', 'CN01'),
    ('DH004', '2026-12-05 10:30:00', 'TaiQuay', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       'KH03', 'NV01', 'CN01'),
    ('DH005', '2026-12-06 11:10:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH04', 'NV04', 'CN04'),
    -- Khách vãng lai (MaKH IS NULL, đặt tại quầy) để minh họa nghiệp vụ BTL1 & lọc MaKH IS NOT NULL ở Câu 4
    ('DH006', '2026-12-06 15:00:00', 'TaiQuay', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', NULL,                       NULL,   'NV01', 'CN01'),
    -- Đơn đang pha chế & chưa thanh toán để minh họa lọc TrangThaiThanhToan = 'DaThanhToan' ở Câu 4
    ('DH007', '2026-12-07 08:30:00', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', N'01 Tô Hiến Thành, Q.10',  'KH01', 'NV01', 'CN01'),
    -- Đơn năm 2025 (minh họa đơn giá lịch sử 32.000đ & lọc khoảng thời gian năm 2026 ở sp_ThongKeDoanhThuChiNhanh)
    ('DH008', '2025-12-20 10:00:00', 'TaiQuay', 'TienMat',     'DangChon', 'ChuaThanhToan', NULL,                       'KH01', 'NV02', 'CN02');

INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES
    -- DH001 (KH01, CN01) = 89.000đ (3 dòng, 3 món; gồm đồ uống và Topping DM05)
    ('DH001', 1, 1,  35000, N'Ít đá, ít ngọt',  'SP01', 'M'),
    ('DH001', 2, 1,  44000, N'Thêm đào',        'SP02', 'M'),
    ('DH001', 3, 1,  10000, N'Để riêng',        'SP05', 'Standard'),
    -- DH002 (KH02, CN02) = 1.144.000đ (CN02 đạt mức 'Đạt chỉ tiêu')
    ('DH002', 1, 20, 55000, N'Đơn văn phòng',   'SP03', 'M'),
    ('DH002', 2, 1,  44000, N'Ít đường',        'SP02', 'M'),
    -- DH003 (KH02, CN01) = 1.395.000đ (3 dòng, 31 món; gồm đồ uống, bánh và Combo CB02)
    ('DH003', 1, 20, 45000, N'Ít đá',           'SP01', 'L'),
    ('DH003', 2, 10, 39000, N'Giao lạnh',       'SP04', 'Standard'),
    ('DH003', 3, 1,  105000, N'Gói mang đi',    'CB02', 'Standard'),
    -- DH004 (KH03 - hạng Thành viên 0%, CN01) = 1.480.000đ (3 dòng, 34 món)
    ('DH004', 1, 20, 45000, N'Đơn sự kiện CLB', 'SP01', 'L'),
    ('DH004', 2, 10, 44000, N'Ít ngọt',         'SP02', 'M'),
    ('DH004', 3, 4,  35000, N'Bình thường',     'SP01', 'M'),
    -- DH005 (KH04, CN04) = 272.000đ (CN04 đạt mức 'Cần thúc đẩy doanh số')
    ('DH005', 1, 5,  35000, N'Ít đá',           'SP01', 'M'),
    ('DH005', 2, 2,  29000, N'Không đường',     'SP01', 'S'),
    ('DH005', 3, 1,  39000, N'Kèm muỗng',       'SP04', 'Standard'),
    -- DH006 (Khách vãng lai, CN01) = 2.250.000đ (CN01 tổng 2026 = 5.214.000đ -> 'Xuất sắc')
    ('DH006', 1, 50, 45000, N'Đơn hội thảo',    'SP01', 'L'),
    -- DH007 (KH01, CN01 - DangPhaChe / ChuaThanhToan) = 35.000đ
    ('DH007', 1, 1,  35000, N'Ít sữa',          'SP01', 'M'),
    -- DH008 (KH01, CN02 - năm 2025, đúng đơn giá lịch sử 32.000đ) = 64.000đ
    ('DH008', 1, 2,  32000, N'Uống tại quán',   'SP01', 'M');

UPDATE DonHang SET TongTien = 89000,   TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Nước ngon, phục vụ nhanh', ThoiGianDanhGia = '2026-12-02 09:30:00', DiemThuongNhanDuoc = 8,   DiemTichLuyNhanDuoc = 8   WHERE MaDonHang = 'DH001';
UPDATE DonHang SET TongTien = 1144000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 4, NoiDungDanhGia = N'Ổn áp, pha đúng vị',       ThoiGianDanhGia = '2026-12-03 14:45:00', DiemThuongNhanDuoc = 114, DiemTichLuyNhanDuoc = 114 WHERE MaDonHang = 'DH002';
UPDATE DonHang SET TongTien = 1395000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Giao đúng giờ',            ThoiGianDanhGia = '2026-12-04 16:30:00', DiemThuongNhanDuoc = 139, DiemTichLuyNhanDuoc = 139 WHERE MaDonHang = 'DH003';
UPDATE DonHang SET TongTien = 1480000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 4, NoiDungDanhGia = N'Đóng gói cẩn thận, chờ hơi lâu',  ThoiGianDanhGia = '2026-12-05 11:00:00', DiemThuongNhanDuoc = 148, DiemTichLuyNhanDuoc = 148 WHERE MaDonHang = 'DH004';
UPDATE DonHang SET TongTien = 272000,  TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 3, NoiDungDanhGia = N'Quán yên tĩnh nhưng phục vụ chậm', ThoiGianDanhGia = '2026-12-06 11:40:00', DiemThuongNhanDuoc = 27,  DiemTichLuyNhanDuoc = 27  WHERE MaDonHang = 'DH005';
UPDATE DonHang SET TongTien = 2250000, TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',                                                                                                              DiemThuongNhanDuoc = 0,   DiemTichLuyNhanDuoc = 0   WHERE MaDonHang = 'DH006';
UPDATE DonHang SET TongTien = 35000,   TrangThaiDon = 'DangPhaChe', TrangThaiThanhToan = 'ChuaThanhToan'                                                                                                                                             WHERE MaDonHang = 'DH007';
UPDATE DonHang SET TongTien = 64000,   TrangThaiDon = 'HoanThanh',  TrangThaiThanhToan = 'DaThanhToan',   SoSao = 5, NoiDungDanhGia = N'Cà phê thơm',              ThoiGianDanhGia = '2025-12-20 10:20:00', DiemThuongNhanDuoc = 6,   DiemTichLuyNhanDuoc = 6   WHERE MaDonHang = 'DH008';

-- Đủ 3 trạng thái (ChuaSuDung, DaSuDung, HetHan), cả voucher phổ thông (MaKM = NULL) lẫn chiến dịch (KM01),
-- có 1 voucher ChuaSuDung nhưng đã quá hạn (lọc ở Câu 2), và KH01 có 2 voucher hợp lệ để test cộng dồn Hàm 1
INSERT INTO VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
VALUES
    ('VC_GIAM20K',   1, '2026-11-25', '2027-06-30', 'ChuaSuDung', 'KH01', NULL,    0),
    ('VC_GIAM20K',   2, '2026-10-01', '2026-11-01', 'HetHan',     'KH01', NULL,    0),
    ('VC_GIAM20K',   3, '2026-11-10', '2027-06-30', 'DaSuDung',   'KH01', 'DH001', 20000),
    ('VC_GIAM25PCT', 1, '2026-11-20', '2027-06-30', 'ChuaSuDung', 'KH02', NULL,    0),
    ('VC_GIAM25PCT', 2, '2026-11-28', '2027-06-30', 'ChuaSuDung', 'KH01', NULL,    0),
    ('VC_TANG_KM01', 1, '2026-10-15', '2026-11-15', 'ChuaSuDung', 'KH01', NULL,    0), -- ChuaSuDung nhưng quá hạn (lọc ở Câu 2)
    ('VC_GIAM50K',   1, '2026-11-15', '2027-06-30', 'DaSuDung',   'KH02', 'DH003', 50000),
    ('VC_GIOIHAN',   1, '2026-11-20', '2027-06-30', 'ChuaSuDung', 'KH02', NULL,    0); -- 1/2 suất (đổi 2 sẽ lỗi 50056)
GO
