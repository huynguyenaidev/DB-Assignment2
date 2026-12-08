-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 2.2:
--   - 2.2.a: trg_PhanCongCa_KiemTraLichTruc (1 bảng: PhanCongCa)
--   - 2.2.b: trg_DongDonHang_CapNhatTongTien (>1 bảng: DongDonHang -> DonHang)
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 06_triggers_2_2.sql.
-- Lưu ý: Cuối mỗi phần đều dọn sạch dữ liệu thử nghiệm để giữ nguyên dữ liệu
--        mẫu gốc của 02_seed_data.sql.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ TRIGGER 1 (1 BẢNG) - trg_PhanCongCa_KiemTraLichTruc
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.2.a] KIỂM THỬ trg_PhanCongCa_KiemTraLichTruc              ===';
PRINT N'====================================================================';

-- Dữ liệu mẫu PhanCongCa trước khi test
SELECT * FROM dbo.PhanCongCa ORDER BY NgayTruc, MaNV, KhungGio;

-- 1. [INSERT - ĐÚNG] Phân công NV01 trực 2 ca (Sáng + Chiều) ngày 2026-12-10 cùng chi nhánh CN01
INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES
    ('NV01', '2026-12-10', 'Sang',  'CN01', 'DaPhanCong', N'Ca sáng CN01',  N'Quản lý ca'),
    ('NV01', '2026-12-10', 'Chieu', 'CN01', 'DaPhanCong', N'Ca chiều CN01', N'Quản lý ca');

SELECT * FROM dbo.PhanCongCa WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10';

-- 2. [INSERT - LỖI 50032] Phân công thêm ca thứ 3 (Tối) cùng ngày 2026-12-10 cho NV01 -> BỊ CHẶN
BEGIN TRY
    INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
    VALUES ('NV01', '2026-12-10', 'Toi', 'CN01', 'DaPhanCong', N'Quá 2 ca/ngày', N'Thu ngân');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 3. [INSERT - ĐÚNG] Chèn ca Tối với trạng thái 'DaHuy' vẫn hợp lệ (không tính vào giới hạn 2 ca hoạt động)
INSERT INTO dbo.PhanCongCa (MaNV, NgayTruc, KhungGio, MaChiNhanh, TrangThai, GhiChu, VaiTroTrongCa)
VALUES ('NV01', '2026-12-10', 'Toi', 'CN01', 'DaHuy', N'Báo hủy trước giờ vào ca', N'Thu ngân');

-- 4. [UPDATE - LỖI 50032] Kích hoạt lại ca Tối từ 'DaHuy' -> 'DaPhanCong' (sẽ thành 3 ca hoạt động) -> BỊ CHẶN
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET TrangThai = 'DaPhanCong'
    WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Toi';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 5. [UPDATE - LỖI 50033] Đổi chi nhánh ca Chiều của NV01 ngày 2026-12-10 sang CN02 (2 chi nhánh khác nhau/ngày) -> BỊ CHẶN
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET MaChiNhanh = 'CN02'
    WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Chieu';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 6. [UPDATE - LỖI 50031] Sửa ca đã hoàn thành (NV02, 2026-12-09, Sang - 'DaHoanThanh') -> BỊ CHẶN
BEGIN TRY
    UPDATE dbo.PhanCongCa
    SET GhiChu = N'Thử sửa dữ liệu ca đã hoàn thành'
    WHERE MaNV = 'NV02' AND NgayTruc = '2026-12-09' AND KhungGio = 'Sang';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 7. [DELETE - LỖI 50031] Xóa ca đã hoàn thành (NV02, 2026-12-09, Sang) -> BỊ CHẶN
BEGIN TRY
    DELETE FROM dbo.PhanCongCa
    WHERE MaNV = 'NV02' AND NgayTruc = '2026-12-09' AND KhungGio = 'Sang';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 8. [UPDATE & DELETE - ĐÚNG] Cập nhật ghi chú ca chưa hoàn thành rồi xóa sạch dữ liệu thử nghiệm của NV01
UPDATE dbo.PhanCongCa
SET GhiChu = N'Đã xác nhận lịch trực'
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10' AND KhungGio = 'Sang';

DELETE FROM dbo.PhanCongCa
WHERE MaNV = 'NV01' AND NgayTruc = '2026-12-10';

SELECT * FROM dbo.PhanCongCa ORDER BY NgayTruc, MaNV, KhungGio;
GO

-- ============================================================================
-- PHẦN B: KIỂM THỬ TRIGGER 2 (> 1 BẢNG) - trg_DongDonHang_CapNhatTongTien
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.2.b] KIỂM THỬ trg_DongDonHang_CapNhatTongTien             ===';
PRINT N'====================================================================';

-- 1. [INSERT - LỖI 50041] Thêm dòng vào đơn hàng đã hoàn thành / đã thanh toán (DH001) -> BỊ CHẶN
BEGIN TRY
    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
    VALUES ('DH001', 99, 1, 35000, N'Thử chèn vào đơn đã chốt', 'SP01', 'M');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 2. [UPDATE - LỖI 50041] Sửa số lượng dòng trong đơn đã hoàn thành (DH001) -> BỊ CHẶN
BEGIN TRY
    UPDATE dbo.DongDonHang
    SET SoLuong = 5
    WHERE MaDonHang = 'DH001' AND STTDong = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 3. [DELETE - LỖI 50041] Xóa dòng trong đơn đã hoàn thành (DH001) -> BỊ CHẶN
BEGIN TRY
    DELETE FROM dbo.DongDonHang
    WHERE MaDonHang = 'DH001' AND STTDong = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 4. [ĐÚNG - INSERT / UPDATE / DELETE] Tạo đơn thử nghiệm DH_TEST ở trạng thái DangChon
DELETE FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, MaKH, MaNV, MaChiNhanh)
VALUES ('DH_TEST', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 'KH01', 'NV01', 'CN01');

-- Trước khi thêm món: TongTien = 0
SELECT MaDonHang, TrangThaiDon, TongTien FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

-- 4a. [INSERT nhiều dòng] Thêm 2 dòng món: (2 x 35.000) + (1 x 44.000) = 114.000đ
INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES
    ('DH_TEST', 1, 2, 35000, N'Ít đá',   'SP01', 'M'),
    ('DH_TEST', 2, 1, 44000, N'Ít ngọt', 'SP02', 'M');

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauINSERT FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';
SELECT * FROM dbo.DongDonHang WHERE MaDonHang = 'DH_TEST';

-- 4b. [UPDATE] Tăng dòng 1 lên SoLuong = 3 -> (3 x 35.000) + (1 x 44.000) = 149.000đ
UPDATE dbo.DongDonHang
SET SoLuong = 3
WHERE MaDonHang = 'DH_TEST' AND STTDong = 1;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauUPDATE FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

-- 4c. [DELETE 1 dòng] Xóa dòng 2 -> còn (3 x 35.000) = 105.000đ
DELETE FROM dbo.DongDonHang
WHERE MaDonHang = 'DH_TEST' AND STTDong = 2;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauDELETE_1Dong FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

-- 4d. [DELETE hết dòng] Xóa dòng cuối cùng -> TongTien tự về 0
DELETE FROM dbo.DongDonHang
WHERE MaDonHang = 'DH_TEST' AND STTDong = 1;

SELECT MaDonHang, TrangThaiDon, TongTien AS TongTien_SauDELETE_Het FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';

-- Dọn sạch đơn thử nghiệm DH_TEST
DELETE FROM dbo.DonHang WHERE MaDonHang = 'DH_TEST';
GO
