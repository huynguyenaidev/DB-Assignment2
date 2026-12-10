-- Chạy trên dữ liệu mẫu sau khi tạo thủ tục trong 07_procedures.sql.

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Phần A. Đổi điểm lấy voucher.
PRINT N'====================================================================';
PRINT N'=== [2.3.a] KIỂM THỬ sp_DoiDiemLayVoucher                        ===';
PRINT N'====================================================================';

-- 50051: số lượng đổi bằng 0.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_GIAM20K', @SoLuongDoi = 0;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50052: sai mã khách.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH999', @MaVoucher = 'VC_GIAM20K', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50053: sai mã voucher.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_KHONG_TON_TAI', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50054: phiếu tặng không đổi bằng điểm.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_TANG_KM01', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50055: hạng H01 chưa đủ điều kiện của KM01.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH03', @MaVoucher = 'VC_GIAM25PCT', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50056: chỉ còn một suất nhưng khách đổi hai phiếu.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH01', @MaVoucher = 'VC_GIOIHAN', @SoLuongDoi = 2;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50057: KH03 có 90 điểm, cần 120 điểm.
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher @MaKH = 'KH03', @MaVoucher = 'VC_GIAM50K', @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- Số dư và ví của KH04 trước khi đổi.
SELECT * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

-- Hai phiếu tốn 100 điểm. KH04 còn 100 điểm sau khi đổi.
EXEC dbo.sp_DoiDiemLayVoucher
    @MaKH          = 'KH04',
    @MaVoucher     = 'VC_GIAM20K',
    @SoLuongDoi    = 2,
    @SoNgayHieuLuc = 30;

SELECT * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

-- Khôi phục dữ liệu mẫu của KH04 trước lần chạy tiếp theo.
DELETE FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04' AND MaVoucher = 'VC_GIAM20K';
UPDATE dbo.KhachHang          SET DiemThuong = 200 WHERE MaKH = 'KH04';
GO

-- Phần B. Báo cáo hoạt động hội viên.
PRINT N'====================================================================';
PRINT N'=== [2.3.b] KIỂM THỬ sp_BaoCaoHoatDongHoiVien                    ===';
PRINT N'====================================================================';

-- 50061: sai mã khách.
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH = 'KH999', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- 50062: ngày bắt đầu sau ngày kết thúc.
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH = 'KH01', @TuNgay = '2026-12-31', @DenNgay = '2026-01-01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- KH02 có hai đơn, tổng thực trả 2.235.100đ.
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH02', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- DH001 còn 64.550đ sau chiết khấu Bạc và voucher.
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH01', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- KH04 có một đơn 272.000đ.
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH04', @TuNgay = '2026-01-01', @DenNgay = '2026-12-31';

-- KH03 không có đơn trong năm 2025.
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH = 'KH03', @TuNgay = '2025-01-01', @DenNgay = '2025-12-31';
-- DH008 có trước lần lên hạng đầu tiên của KH01, thực trả 64.000đ.
EXEC dbo.sp_BaoCaoHoatDongHoiVien @MaKH = 'KH01', @TuNgay = '2025-01-01', @DenNgay = '2025-12-31';
GO
