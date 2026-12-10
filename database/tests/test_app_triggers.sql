-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ TRIGGER BỔ TRỢ PHẦN 3: dbo.trg_KhachHang_DongBoHang
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 09_app_triggers.sql.
-- Lưu ý: Mọi ca kiểm thử đều chạy trong TRANSACTION và ROLLBACK cuối mỗi ca
--        nên không làm thay đổi dữ liệu mẫu gốc của 02_seed_data.sql.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

PRINT N'====================================================================';
PRINT N'=== [09_app_triggers] KIỂM THỬ trg_KhachHang_DongBoHang          ===';
PRINT N'====================================================================';

-- 1. [KHÔNG KÍCH HOẠT] Chỉ UPDATE DiemThuong (không sửa DiemTichLuy) trên KH04
--    Kỳ vọng: KH04 vẫn chỉ có H01 (không tự nâng lên H02).
BEGIN TRAN;
    UPDATE dbo.KhachHang
    SET DiemThuong = DiemThuong - 50
    WHERE MaKH = 'KH04';

    SELECT N'Case 1 - Chỉ trừ DiemThuong (KH04)' AS TestCase, th.*
    FROM dbo.ThuocHang AS th
    WHERE th.MaKH = 'KH04';
ROLLBACK TRAN;

-- 2. [KHÔNG KÍCH HOẠT] UPDATE DiemTichLuy nhưng giá trị không đổi (220 -> 220) trên KH04
--    Kỳ vọng: KH04 vẫn chỉ có H01.
BEGIN TRAN;
    UPDATE dbo.KhachHang
    SET DiemTichLuy = 220
    WHERE MaKH = 'KH04';

    SELECT N'Case 2 - DiemTichLuy giữ nguyên (KH04)' AS TestCase, th.*
    FROM dbo.ThuocHang AS th
    WHERE th.MaKH = 'KH04';
ROLLBACK TRAN;

-- 3. [KÍCH HOẠT - LÊN 1 HẠNG] KH03 (150 điểm, H01) tăng +100 -> 250 điểm
--    Kỳ vọng: Tự động thêm H02 (Bạc, mốc 200).
BEGIN TRAN;
    UPDATE dbo.KhachHang
    SET DiemTichLuy = DiemTichLuy + 100
    WHERE MaKH = 'KH03';

    SELECT N'Case 3 - Lên 1 hạng (KH03 -> H02)' AS TestCase, th.MaKH, th.MaHang, h.TenHang, th.ThoiDiemLenHang
    FROM dbo.ThuocHang AS th
    INNER JOIN dbo.HangHoiVien AS h ON th.MaHang = h.MaHang
    WHERE th.MaKH = 'KH03'
    ORDER BY h.DiemTichLuyToiThieu ASC;
ROLLBACK TRAN;

-- 4. [KÍCH HOẠT - NHẢY NHIỀU HẠNG] KH03 (150 điểm, H01) tăng +900 -> 1050 điểm
--    Kỳ vọng: Tự động thêm đủ H02 (200), H03 (500) và H04 (1000).
BEGIN TRAN;
    UPDATE dbo.KhachHang
    SET DiemTichLuy = DiemTichLuy + 900
    WHERE MaKH = 'KH03';

    SELECT N'Case 4 - Nhảy nhiều hạng (KH03 -> H02, H03, H04)' AS TestCase, th.MaKH, th.MaHang, h.TenHang, th.ThoiDiemLenHang
    FROM dbo.ThuocHang AS th
    INNER JOIN dbo.HangHoiVien AS h ON th.MaHang = h.MaHang
    WHERE th.MaKH = 'KH03'
    ORDER BY h.DiemTichLuyToiThieu ASC;
ROLLBACK TRAN;

-- 5. [KÍCH HOẠT - SET-BASED NHIỀU DÒNG] Cộng +200 điểm cho cả KH01 (340->540) và KH03 (150->350)
--    Kỳ vọng: KH01 lên thêm H03 (Vàng), KH03 lên thêm H02 (Bạc).
BEGIN TRAN;
    UPDATE dbo.KhachHang
    SET DiemTichLuy = DiemTichLuy + 200
    WHERE MaKH IN ('KH01', 'KH03');

    SELECT N'Case 5 - Set-based nhiều khách hàng' AS TestCase, th.MaKH, th.MaHang, h.TenHang
    FROM dbo.ThuocHang AS th
    INNER JOIN dbo.HangHoiVien AS h ON th.MaHang = h.MaHang
    WHERE th.MaKH IN ('KH01', 'KH03')
    ORDER BY th.MaKH, h.DiemTichLuyToiThieu ASC;
ROLLBACK TRAN;
GO
