-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 2.3:
--   - 2.3.a: sp_DoiDiemLayVoucher (/hoi-vien)
--   - 2.3.b: sp_BaoCaoHoatDongHoiVien (/hoi-vien)
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 07_procedures_2_3.sql.
-- Lưu ý: Cuối phần 2.3.a có khối khôi phục lại trạng thái điểm/ví ban đầu
--        của KH04 để không làm biến đổi dữ liệu mẫu gốc của 02_seed_data.sql.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ THỦ TỤC 1 - sp_DoiDiemLayVoucher
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.3.a] KIỂM THỬ sp_DoiDiemLayVoucher                        ===';
PRINT N'====================================================================';

-- [LỖI 50051] Số lượng đổi <= 0
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_GIAM20K', @SoLuongDoi = 0;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50052] Khách hàng không tồn tại
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH999', @MaVoucher = 'VC_GIAM20K', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50053] Voucher không tồn tại
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_KHONG_TON_TAI', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50054] Voucher tặng sự kiện (SoDiemCanDoi = 0: VC_TANG_KM01) không đổi bằng điểm
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_TANG_KM01', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50055] Hạng hội viên của KH03 (chỉ có H01) không thuộc chiến dịch KM01 (H02..H04)
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH03', @MaVoucher = 'VC_GIAM25PCT', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50056] Vượt hạn mức phát hành (VC_GIOIHAN chỉ cho tối đa 2 suất, đã phát 1 -> đổi 2 sẽ bị chặn)
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_GIOIHAN', @SoLuongDoi = 2;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50057] Không đủ điểm thưởng (KH03 chỉ có 90 điểm, đổi VC_GIAM50K cần 120 điểm)
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH03', @MaVoucher = 'VC_GIAM50K', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG] Dữ liệu trước khi đổi điểm cho KH04 (DiemThuong = 200, DiemTichLuy = 220, mới có hạng H01)
SELECT * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

-- Thực thi đổi 2 voucher VC_GIAM20K (tốn 2 x 50 = 100 điểm) cho KH04
-- Kỳ vọng: Vòng lặp WHILE cấp 2 voucher (ID 4 và ID 5), trừ 100 điểm (còn 100).
--          (Phần đồng bộ nâng hạng tự động khi DiemTichLuy thay đổi nằm ở
--           trigger dbo.trg_KhachHang_DongBoHang trong 09_app_triggers.sql).
EXEC dbo.sp_DoiDiemLayVoucher
    @MaKH          = 'KH04',
    @MaVoucher     = 'VC_GIAM20K',
    @SoLuongDoi    = 2,
    @SoNgayHieuLuc = 30;

-- Kiểm tra dữ liệu sau khi thực thi
SELECT * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

-- Khôi phục lại dữ liệu mẫu ban đầu của KH04 để DB sạch như 02_seed_data.sql
DELETE FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04' AND MaVoucher = 'VC_GIAM20K';
UPDATE dbo.KhachHang          SET DiemThuong = 200 WHERE MaKH = 'KH04';
GO

-- ============================================================================
-- PHẦN B: KIỂM THỬ THỦ TỤC 2 - sp_BaoCaoHoatDongHoiVien
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.3.b] KIỂM THỬ sp_BaoCaoHoatDongHoiVien                    ===';
PRINT N'====================================================================';

-- [LỖI 50061] Khách hàng không tồn tại
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH = 'KH999', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50062] Khoảng thời gian không hợp lệ (TuNgay > DenNgay)
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH = 'KH01', @TuNgay = '2026-12-31', @DenNgay = '2026-01-01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG - CASE 1] Báo cáo năm 2026 của KH02 (2 đơn giá trị cao DH002 & DH003, thực trả 2.235.100đ trên tổng tiền hàng 2.539.000đ -> Khách hàng VIP)
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH02', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- [ĐÚNG - CASE 2] Báo cáo năm 2026 của KH01 (chỉ tính DH001 = 89.000đ, giảm hạng 4.450đ và voucher 20.000đ, còn 64.550đ; tự loại DH007 chưa thanh toán và DH008 năm 2025)
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH01', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- [ĐÚNG - CASE 3] Báo cáo năm 2026 của KH04 (DH005 = 272.000đ -> Đơn trung bình, Khách hàng tiềm năng)
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH04', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- [ĐÚNG - CASE 4] Báo cáo giai đoạn không có đơn (2025) của KH03 -> 'Chưa phát sinh giao dịch'
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH03', @TuNgay = '2025-01-01', @DenNgay = '2025-12-31';
-- DH008: 64.000đ, đặt trước lần lên hạng đầu tiên của KH01.
EXEC dbo.sp_BaoCaoHoatDongHoiVien @MaKH = 'KH01', @TuNgay = '2025-01-01', @DenNgay = '2025-12-31';
GO
