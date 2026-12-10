
USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

PRINT N'====================================================================';
PRINT N'=== [2.2.a] KIỂM THỬ trg_PhanCongCa_KiemTraLichTruc              ===';
PRINT N'====================================================================';

SELECT * FROM dbo.PhanCongCa ORDER BY NgayTruc, MaNV, KhungGio;

INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES
    ('NV01', '2026-12-10', 'Sang',  'CN01', 'DaPhanCong', N'Ca sáng CN01',  N'Quản lý ca'),
    ('NV01', '2026-12-10', 'Chieu', 'CN01', 'DaPhanCong', N'Ca chiều CN01', N'Quản lý ca');

SELECT * FROM dbo.PhanCongCa WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10';

-- [LỖI 50032] Phân công ca thứ 3 trong cùng ngày cho NV01.
BEGIN TRY
    INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
    VALUES ('NV01', '2026-12-10', 'Toi', 'CN01', 'DaPhanCong', N'Quá 2 ca/ngày', N'Thu ngân');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES ('NV01', '2026-12-10', 'Toi', 'CN01', 'DaHuy', N'Báo hủy trước giờ vào ca', N'Thu ngân');

-- [LỖI 50032] Kích hoạt ca thứ 3 trong cùng ngày của NV01.
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET TrangThai = 'DaPhanCong'
    WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Toi';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50033] Chuyển ca của NV01 sang chi nhánh thứ hai trong cùng ngày.
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET MaChiNhanh = 'CN02'
    WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Chieu';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50031] Cập nhật ca đã hoàn thành.
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET GhiChu = N'Thử sửa dữ liệu ca đã hoàn thành'
    WHERE MaNV = 'NV02' AND NgayTruc = '2026-12-09' AND KhungGio = 'Sang';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50031] Xóa ca đã hoàn thành.
BEGIN TRY
    DELETE FROM dbo.PhanCongCa
    WHERE MaNV = 'NV02' AND NgayTruc = '2026-12-09' AND KhungGio = 'Sang';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

UPDATE dbo.PhanCongCa
SET GhiChu = N'Đã xác nhận lịch trực'
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Sang';

DELETE FROM dbo.PhanCongCa
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10';

SELECT * FROM dbo.PhanCongCa ORDER BY NgayTruc, MaNV, KhungGio;
GO

PRINT N'====================================================================';
PRINT N'=== [2.2.b] KIỂM THỬ trg_DongDonHang_CapNhatTongTien             ===';
PRINT N'====================================================================';

-- [LỖI 50041] Thêm dòng vào đơn hàng đã hoàn thành DH001.
BEGIN TRY
    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
    VALUES ('DH001', 99, 1, 35000, N'Thử chèn vào đơn đã chốt', 'SP01', 'M');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50041] Cập nhật dòng trong đơn hàng đã hoàn thành DH001.
BEGIN TRY
    UPDATE dbo.DongDonHang
    SET SoLuong = 5
    WHERE MaDonHang = 'DH001' AND STTDong = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50041] Xóa dòng trong đơn hàng đã hoàn thành DH001.
BEGIN TRY
    DELETE FROM dbo.DongDonHang
    WHERE MaDonHang = 'DH001' AND STTDong = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

DELETE FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, MaKH, MaNV, MaChiNhanh)
VALUES ('DH_TEST', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 'KH01', 'NV01', 'CN01');

SELECT MaDonHang, TrangThaiDon, TongTien FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES
    ('DH_TEST', 1, 2, 35000, N'Ít đá',   'SP01', 'M'),
    ('DH_TEST', 2, 1, 44000, N'Ít ngọt', 'SP02', 'M');

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauINSERT FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';
SELECT * FROM dbo.DongDonHang WHERE MaDonHang = 'DH_TEST';

UPDATE dbo.DongDonHang
SET SoLuong = 3
WHERE MaDonHang = 'DH_TEST' AND STTDong = 1;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauUPDATE FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

DELETE FROM dbo.DongDonHang
WHERE MaDonHang = 'DH_TEST' AND STTDong = 2;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauDELETE_1Dong FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

DELETE FROM dbo.DongDonHang
WHERE MaDonHang = 'DH_TEST' AND STTDong = 1;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauDELETE_Het FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

