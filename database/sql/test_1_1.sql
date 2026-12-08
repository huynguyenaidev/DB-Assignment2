-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 1.1 (1.1.Demo): KIỂM TRA 31 BẢNG & MINH HỌA RÀNG BUỘC CHECK
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy create_table.sql và seed_data.sql.
-- Mục đích:
--   1. Liệt kê đủ 31 bảng và 28 ràng buộc CHECK trong AssignmentDB để chụp ảnh.
--   2. Thử thực thi các lệnh INSERT/UPDATE vi phạm đại diện 10 ràng buộc CHECK
--      để chứng minh DBMS thực sự kiểm soát dữ liệu (không làm thay đổi DB).
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN 1: KIỂM TRA DANH SÁCH 31 BẢNG & 28 RÀNG BUỘC CHECK ĐÃ TẠO
-- ============================================================================
SELECT COUNT(*) AS TongSoBang FROM sys.tables;

SELECT
    ROW_NUMBER() OVER (ORDER BY name) AS STT,
    name                              AS TenBang
FROM sys.tables
ORDER BY name;

SELECT COUNT(*) AS TongSoRangBuocCheck FROM sys.check_constraints;

SELECT
    ROW_NUMBER() OVER (ORDER BY OBJECT_NAME(parent_object_id), name) AS STT,
    OBJECT_NAME(parent_object_id)                                    AS TenBang,
    name                                                             AS TenRangBuocCheck,
    definition                                                       AS DinhNghia
FROM sys.check_constraints
ORDER BY TenBang, TenRangBuocCheck;
GO

-- ============================================================================
-- PHẦN 2: KIỂM THỬ VI PHẠM ĐẠI DIỆN 10 RÀNG BUỘC CHECK (MINH HỌA 1.1.Demo)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [1.1.Demo] KIỂM THỬ VI PHẠM 10 RÀNG BUỘC CHECK TIÊU BIỂU     ===';
PRINT N'====================================================================';

-- 1. CK_ChiNhanh_GioHoatDong: Giờ đóng cửa <= giờ mở cửa
BEGIN TRY
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua)
    VALUES ('CN_ERR', N'CN Lỗi Giờ', N'TP.HCM', 'DangMoBan', '22:00:00', '07:00:00');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_GioHoatDong): ' + ERROR_MESSAGE();
END CATCH;

-- 2. CK_ChiNhanh_TrangThai: Trạng thái chi nhánh không hợp lệ
BEGIN TRY
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua)
    VALUES ('CN_ERR', N'CN Lỗi Trạng Thái', N'TP.HCM', 'KhongHopLe', '07:00:00', '22:00:00');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChiNhanh_TrangThai): ' + ERROR_MESSAGE();
END CATCH;

-- 3. CK_NhanVien_CCCD: CCCD không đủ 12 chữ số hoặc chứa chữ cái
BEGIN TRY
    UPDATE dbo.NhanVien SET CCCD = '12345ABC' WHERE MaNV = 'NV01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_CCCD): ' + ERROR_MESSAGE();
END CATCH;

-- 4. CK_NhanVien_GiamSat: Nhân viên tự giám sát chính mình
BEGIN TRY
    UPDATE dbo.NhanVien SET MaNguoiGiamSat = 'NV01' WHERE MaNV = 'NV01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_NhanVien_GiamSat): ' + ERROR_MESSAGE();
END CATCH;

-- 5. CK_KhachHang_Diem: Điểm thưởng âm
BEGIN TRY
    UPDATE dbo.KhachHang SET DiemThuong = -10 WHERE MaKH = 'KH01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_KhachHang_Diem): ' + ERROR_MESSAGE();
END CATCH;

-- 6. CK_ChienDichKM_ThoiGian: Thời gian kết thúc <= thời gian bắt đầu
BEGIN TRY
    INSERT INTO dbo.ChienDichKhuyenMai (MaKM, TenKM, ThoiGianBatDau, ThoiGianKetThuc)
    VALUES ('KM_ERR', N'KM Lỗi Ngày', '2026-12-31', '2026-12-01');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_ChienDichKM_ThoiGian): ' + ERROR_MESSAGE();
END CATCH;

-- 7. CK_Voucher_GiaTri: Voucher giảm phần trăm > 100%
BEGIN TRY
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai)
    VALUES ('VC_ERR', N'Giảm 150%', 'PhoThong', 'PhanTram', 150);
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_Voucher_GiaTri): ' + ERROR_MESSAGE();
END CATCH;

-- 8. CK_SanPham_Size_GiaGiam: Size không thuộc S / M / L / Standard
BEGIN TRY
    INSERT INTO dbo.SanPham (MaSanPham, size, TenSanPham, MaDanhMuc)
    VALUES ('SP_ERR', 'XXL', N'Sản phẩm lỗi size', 'DM01');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_SanPham_Size_GiaGiam): ' + ERROR_MESSAGE();
END CATCH;

-- 9. CK_DonHang_DanhGia_Diem_Tien: Chấm số sao ngoài khoảng 1..5
BEGIN TRY
    UPDATE dbo.DonHang SET SoSao = 6 WHERE MaDonHang = 'DH001';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DonHang_DanhGia_Diem_Tien): ' + ERROR_MESSAGE();
END CATCH;

-- 10. CK_DongDonHang_HopLe: Số lượng dòng đơn hàng <= 0
BEGIN TRY
    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH007', 99, 0, 35000, 'SP01', 'M');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N' - CK_DongDonHang_HopLe): ' + ERROR_MESSAGE();
END CATCH;
GO
