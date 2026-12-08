-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 2.1: sp_InsertSanPham, sp_UpdateSanPham, sp_DeleteSanPham
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 05_procedures_2_1.sql.
-- Lưu ý: Có thể chạy toàn bộ file 1 lần (dữ liệu test SP99 được tạo -> sửa ->
--        xóa sạch cuối script nên không làm bẩn dữ liệu mẫu), hoặc bôi đen từng
--        mục để chụp ảnh minh họa cho báo cáo.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ sp_InsertSanPham (BÁO LỖI + ĐÚNG)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.1.a] KIỂM THỬ sp_InsertSanPham                            ===';
PRINT N'====================================================================';

-- [LỖI 50001] Tên sản phẩm rỗng
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'   ',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 39000, @LoaiSP = 'DoUong';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50002] Size không hợp lệ
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP99', @size = 'XL', @TenSanPham = N'Bạc Xỉu Đá',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 39000, @LoaiSP = 'DoUong';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50003] Giá giảm thêm >= giá niêm yết
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Đá',
        @GiaGiamThem = 40000, @MaDanhMuc = 'DM01', @MucGiaApDung = 39000, @LoaiSP = 'DoUong';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50004] Mã danh mục không tồn tại
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Đá',
        @MaDanhMuc = 'DM99', @MucGiaApDung = 39000, @LoaiSP = 'DoUong';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50005] Trùng khóa chính (SP01, M) đã tồn tại trong 02_seed_data.sql
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP01', @size = 'M', @TenSanPham = N'Cà Phê Sữa Đá Trùng',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 35000, @LoaiSP = 'DoUong';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50006] Loại sản phẩm không hợp lệ
BEGIN TRY
    EXEC dbo.sp_InsertSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Đá',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 39000, @LoaiSP = 'Khac';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG] Dữ liệu trước khi thêm SP99
SELECT MaSanPham, size, TenSanPham, GiaGiamThem, MaDanhMuc FROM dbo.SanPham WHERE MaSanPham = 'SP99';

-- [ĐÚNG] Thêm mới SP99 (size M - DoUong)
EXEC dbo.sp_InsertSanPham
    @MaSanPham    = 'SP99',
    @size         = 'M',
    @TenSanPham   = N'Bạc Xỉu Kem Muối',
    @MoTa         = N'Sữa tươi kết hợp cà phê phin và lớp kem muối mặn.',
    @GiaGiamThem  = 3000,
    @Nhan         = N'Mới',
    @MaDanhMuc    = 'DM01',
    @MucGiaApDung = 42000,
    @LoaiSP       = 'DoUong',
    @DungTich     = 350;

-- Kiểm tra dữ liệu sau khi thêm ở cả 3 bảng: SanPham, LichSuGia, DoUong
SELECT * FROM dbo.SanPham   WHERE MaSanPham = 'SP99';
SELECT * FROM dbo.LichSuGia WHERE MaSanPham = 'SP99';
SELECT * FROM dbo.DoUong    WHERE MaSanPham = 'SP99';
GO

-- ============================================================================
-- PHẦN B: KIỂM THỬ sp_UpdateSanPham (BÁO LỖI + ĐÚNG)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.1.b] KIỂM THỬ sp_UpdateSanPham                            ===';
PRINT N'====================================================================';

-- [LỖI 50011] Không tìm thấy phiên bản sản phẩm
BEGIN TRY
    EXEC dbo.sp_UpdateSanPham
        @MaSanPham = 'SP999', @size = 'M', @TenSanPham = N'Không tồn tại',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 45000;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50012] Tên sản phẩm rỗng
BEGIN TRY
    EXEC dbo.sp_UpdateSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'',
        @MaDanhMuc = 'DM01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50013] Mã danh mục mới không tồn tại
BEGIN TRY
    EXEC dbo.sp_UpdateSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Kem Muối',
        @MaDanhMuc = 'DM99';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50014] Giá niêm yết mới <= 0
BEGIN TRY
    EXEC dbo.sp_UpdateSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Kem Muối',
        @MaDanhMuc = 'DM01', @MucGiaApDung = 0;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50015] Giá giảm thêm >= giá niêm yết hiệu lực (42.000đ)
BEGIN TRY
    EXEC dbo.sp_UpdateSanPham
        @MaSanPham = 'SP99', @size = 'M', @TenSanPham = N'Bạc Xỉu Kem Muối',
        @GiaGiamThem = 45000, @MaDanhMuc = 'DM01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG] Cập nhật tên, mô tả, giảm thêm và điều chỉnh giá niêm yết mới lên 45.000đ
EXEC dbo.sp_UpdateSanPham
    @MaSanPham    = 'SP99',
    @size         = 'M',
    @TenSanPham   = N'Bạc Xỉu Kem Muối (Đặc biệt)',
    @MoTa         = N'Phiên bản nâng cấp thêm lớp kem phô mai muối biển.',
    @GiaGiamThem  = 5000,
    @Nhan         = N'Bán chạy',
    @MaDanhMuc    = 'DM01',
    @MucGiaApDung = 45000;

-- Kiểm tra dữ liệu sau cập nhật ở SanPham & LichSuGia
SELECT * FROM dbo.SanPham   WHERE MaSanPham = 'SP99';
SELECT * FROM dbo.LichSuGia WHERE MaSanPham = 'SP99';
GO

-- ============================================================================
-- PHẦN C: KIỂM THỬ sp_DeleteSanPham (BÁO LỖI + ĐÚNG)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.1.c] KIỂM THỬ sp_DeleteSanPham                            ===';
PRINT N'====================================================================';

-- [LỖI 50021] Không tìm thấy phiên bản sản phẩm
BEGIN TRY
    EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP999', @size = 'M';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50022] Đã phát sinh trong DongDonHang (SP01, M)
BEGIN TRY
    EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP01', @size = 'M';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50024] Đang là thành phần trong ComboBaoGomSP (SP08, M)
BEGIN TRY
    EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP08', @size = 'M';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50025] Đang nằm trong SanPhamApDungDuocVoucher (SP07, Standard)
BEGIN TRY
    EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP07', @size = 'Standard';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50026] Đang có ràng buộc Topping trong DoAn_Topping (SP06, Standard)
BEGIN TRY
    EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP06', @size = 'Standard';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG] Xóa sản phẩm thử nghiệm SP99 (size M) chưa phát sinh giao dịch
EXEC dbo.sp_DeleteSanPham @MaSanPham = 'SP99', @size = 'M';

-- Kiểm tra SP99 đã bị xóa sạch khỏi SanPham, LichSuGia và DoUong
SELECT COUNT(*) AS ConTrongSanPham   FROM dbo.SanPham   WHERE MaSanPham = 'SP99';
SELECT COUNT(*) AS ConTrongLichSuGia FROM dbo.LichSuGia WHERE MaSanPham = 'SP99';
SELECT COUNT(*) AS ConTrongDoUong    FROM dbo.DoUong    WHERE MaSanPham = 'SP99';
GO
