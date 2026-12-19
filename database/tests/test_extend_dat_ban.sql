-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN MỞ RỘNG: ĐẶT BÀN THEO THỜI GIAN & XỬ LÝ TRUY CẬP ĐỒNG THỜI
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 10_extend_dat_ban.sql.
-- Lưu ý: Phần A..D tự dọn dữ liệu thử nghiệm để giữ nguyên dữ liệu mẫu ban đầu.
--        Phần E hướng dẫn chạy kiểm thử tranh chấp đồng thời trên 2 tab SSMS.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ HÀM TÌM BÀN PHÙ HỢP (dbo.fn_TimBanPhuHop)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [EXT-A] KIỂM THỬ dbo.fn_TimBanPhuHop                           ===';
PRINT N'====================================================================';

-- 1. Trường hợp biên/không hợp lệ: chi nhánh TamNgung (CN04), ngoài giờ mở cửa (23:30), số người <= 0 -> đều trả 0 dòng
SELECT N'CN04 TamNgung' AS CaseTest, * FROM dbo.fn_TimBanPhuHop('CN04', 2, '2026-12-20 10:00:00', '2026-12-20 12:00:00')
UNION ALL
SELECT N'Ngoài giờ (CN01 đóng 22:30)', * FROM dbo.fn_TimBanPhuHop('CN01', 2, '2026-12-20 21:00:00', '2026-12-20 23:00:00')
UNION ALL
SELECT N'Số người <= 0', * FROM dbo.fn_TimBanPhuHop('CN01', 0, '2026-12-20 10:00:00', '2026-12-20 12:00:00');

-- 2. Tìm bàn tại CN01 cho 2 người khung 18:30 - 20:30 ngày 2026-12-20
--    Kỳ vọng:
--      - B01 (2 chỗ): HỢP LỆ (đơn DB003 đã DaHuy nên không chiếm chỗ) -> ưu tiên đầu (SoChoDu = 0)
--      - B02 (4 chỗ): BỊ LOẠI vì đã có DB001 (18:00-20:00, DaXacNhan) chồng lấn
--      - B03 (6 chỗ): HỢP LỆ (đơn DB002 mới ở ChoXacNhan chưa chiếm chỗ)
--      - B04 (4 chỗ): BỊ LOẠI vì đang BaoTri
SELECT N'Tìm CN01 (2 người, 18:30-20:30)' AS CaseTest, *
FROM dbo.fn_TimBanPhuHop('CN01', 2, '2026-12-20 18:30:00', '2026-12-20 20:30:00')
ORDER BY SoChoNgoi ASC, MaBan ASC;

-- 3. Tìm bàn tại CN01 cho 3 người khung sát giờ 20:00 - 22:00 (liền sau DB001 18:00-20:00)
--    Kỳ vọng: B02 (4 chỗ) HỢP LỆ vì 20:00 không chồng lấn với 18:00-20:00!
SELECT N'Tìm CN01 sát giờ (3 người, 20:00-22:00)' AS CaseTest, *
FROM dbo.fn_TimBanPhuHop('CN01', 3, '2026-12-20 20:00:00', '2026-12-20 22:00:00')
ORDER BY SoChoNgoi ASC, MaBan ASC;
GO

-- ============================================================================
-- PHẦN B: KIỂM THỬ BÁO LỖI & NGHIỆP VỤ XÁC NHẬN ĐẶT BÀN
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [EXT-B] KIỂM THỬ sp_TaoYeuCauDatBan & sp_XacNhanDatBan        ===';
PRINT N'====================================================================';

-- [LỖI 50092] Khách hàng không tồn tại (không hỗ trợ khách vãng lai)
BEGIN TRY
    EXEC dbo.sp_TaoYeuCauDatBan
        @MaDatBan = 'DB_ERR1', @MaBan = 'B01', @MaKH = 'KH999',
        @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 10:00:00', @ThoiGianKetThuc = '2026-12-21 12:00:00';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50093] Bàn đang bảo trì (B04)
BEGIN TRY
    EXEC dbo.sp_XacNhanDatBan
        @MaDatBan = 'DB_ERR2', @MaBan = 'B04', @MaKH = 'KH01',
        @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 10:00:00', @ThoiGianKetThuc = '2026-12-21 12:00:00';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50094] Số người vượt quá sức chứa bàn (B01 có 2 chỗ nhưng đặt 4 người)
BEGIN TRY
    EXEC dbo.sp_XacNhanDatBan
        @MaDatBan = 'DB_ERR3', @MaBan = 'B01', @MaKH = 'KH01',
        @SoNguoi = 4, @ThoiGianBatDau = '2026-12-21 10:00:00', @ThoiGianKetThuc = '2026-12-21 12:00:00';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50095] Đặt ngoài giờ đóng cửa CN01 (22:30)
BEGIN TRY
    EXEC dbo.sp_XacNhanDatBan
        @MaDatBan = 'DB_ERR4', @MaBan = 'B01', @MaKH = 'KH01',
        @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 21:00:00', @ThoiGianKetThuc = '2026-12-21 23:00:00';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50096] Đặt trùng / chồng lấn khung giờ với DB001 (B02, 18:00-20:00, DaXacNhan)
BEGIN TRY
    EXEC dbo.sp_XacNhanDatBan
        @MaDatBan = 'DB_ERR5', @MaBan = 'B02', @MaKH = 'KH02',
        @SoNguoi = 2, @ThoiGianBatDau = '2026-12-20 19:00:00', @ThoiGianKetThuc = '2026-12-20 21:00:00';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG 1] Tạo 2 yêu cầu chờ trùng giờ trên B01 -> đơn thứ nhất xác nhận thành công,
--          đơn thứ hai xác nhận bị chặn lỗi 50096
EXEC dbo.sp_TaoYeuCauDatBan
    @MaDatBan = 'DB_TEST_1', @MaBan = 'B01', @MaKH = 'KH01',
    @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 18:00:00', @ThoiGianKetThuc = '2026-12-21 20:00:00';

EXEC dbo.sp_TaoYeuCauDatBan
    @MaDatBan = 'DB_TEST_2', @MaBan = 'B01', @MaKH = 'KH04',
    @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 19:00:00', @ThoiGianKetThuc = '2026-12-21 21:00:00';

-- Xác nhận DB_TEST_1 -> THÀNH CÔNG
EXEC dbo.sp_XacNhanDatBan @MaDatBan = 'DB_TEST_1';

-- Xác nhận DB_TEST_2 (trùng 19:00-20:00 với DB_TEST_1) -> BỊ CHẶN LỖI 50096
BEGIN TRY
    EXEC dbo.sp_XacNhanDatBan @MaDatBan = 'DB_TEST_2';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi xác nhận trùng ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG 2] Đặt sát giờ nối tiếp (20:00-22:00 ngay sau DB_TEST_1 18:00-20:00) -> THÀNH CÔNG
EXEC dbo.sp_XacNhanDatBan
    @MaDatBan = 'DB_TEST_3', @MaBan = 'B01', @MaKH = 'KH02',
    @SoNguoi = 2, @ThoiGianBatDau = '2026-12-21 20:00:00', @ThoiGianKetThuc = '2026-12-21 22:00:00';

SELECT MaDatBan, MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai
FROM dbo.DonDatBan
WHERE MaDatBan LIKE 'DB[_]TEST[_]%'
ORDER BY ThoiGianBatDau ASC;

-- ============================================================================
-- PHẦN C: KIỂM THỬ TRIGGER PHÒNG THỦ KHI CHÈN/SỬA TRỰC TIẾP TRÊN SSMS
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [EXT-C] KIỂM THỬ trg_DonDatBan_KiemTraHopLeVaChongTrung       ===';
PRINT N'====================================================================';

-- [LỖI 50103] Thử INSERT trực tiếp 1 dòng DaXacNhan trùng giờ với DB_TEST_1 -> Trigger chặn
BEGIN TRY
    INSERT INTO dbo.DonDatBan (MaDatBan, MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
    VALUES ('DB_TRG_ERR', 'B01', 'KH03', 2, '2026-12-21 18:30:00', '2026-12-21 19:30:00', 'DaXacNhan');
END TRY
BEGIN CATCH
    PRINT N'PASS (Trigger chặn lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- Dọn sạch dữ liệu thử nghiệm
DELETE FROM dbo.DonDatBan WHERE MaDatBan LIKE 'DB[_]TEST[_]%';
GO

-- ============================================================================
-- PHẦN D: HƯỚNG DẪN DEMO XỬ LÝ TRUY CẬP ĐỒNG THỜI (CHẠY TRÊN 2 TAB SSMS SONG SONG)
-- ============================================================================
/*
-- BƯỚC 1: Mở TAB QUERY 1 trên SSMS, dán và chạy (giữ khóa 8 giây để mô phỏng giao tác đồng thời):
USE AssignmentDB;
EXEC dbo.sp_XacNhanDatBan
    @MaDatBan        = 'DB_CONCUR_1',
    @MaBan           = 'B05',
    @MaKH            = 'KH01',
    @SoNguoi         = 2,
    @ThoiGianBatDau  = '2026-12-22 18:00:00',
    @ThoiGianKetThuc = '2026-12-22 20:00:00',
    @DelaySeconds    = 8;

-- BƯỚC 2: Trong vòng 8 giây khi TAB 1 đang chạy, mở TAB QUERY 2 và chạy ngay:
USE AssignmentDB;
EXEC dbo.sp_XacNhanDatBan
    @MaDatBan        = 'DB_CONCUR_2',
    @MaBan           = 'B05',
    @MaKH            = 'KH02',
    @SoNguoi         = 2,
    @ThoiGianBatDau  = '2026-12-22 19:00:00',
    @ThoiGianKetThuc = '2026-12-22 21:00:00',
    @DelaySeconds    = 0;

-- KẾT QUẢ QUAN SÁT:
--   - TAB 2 bị chặn chờ khóa U-Lock trên B05 cho đến khi TAB 1 COMMIT xong.
--   - TAB 1 hoàn tất xác nhận DB_CONCUR_1.
--   - Ngay lập tức TAB 2 báo lỗi 50096 ("Bàn đã được xác nhận cho lượt khách khác có thời gian chồng lấn.")
--     và tự rollback, không có chuyện 2 lượt trùng giờ cùng được xác nhận!

-- BƯỚC 3: Dọn dữ liệu sau khi demo xong:
DELETE FROM dbo.DonDatBan WHERE MaDatBan IN ('DB_CONCUR_1', 'DB_CONCUR_2');
*/
GO
