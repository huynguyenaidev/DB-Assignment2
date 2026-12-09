-- ============================================================================
-- KIỂM THỬ PHẦN 2.3 (07_procedures.sql):
--   - 2.3.a: dbo.sp_DoiDiemLayVoucher
--   - 2.3.b: dbo.sp_BaoCaoHoatDongHoiVien
-- Yêu cầu: Đã chạy 01_create_table.sql, 02_seed_data.sql, 07_procedures.sql.
-- Lưu ý: Mọi ca tạo dữ liệu tạm đều chạy trong TRANSACTION và ROLLBACK sau đó
--        nên không làm thay đổi dữ liệu mẫu gốc.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ dbo.sp_DoiDiemLayVoucher (2.3.a)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.3.a] KIỂM THỬ sp_DoiDiemLayVoucher                        ===';
PRINT N'====================================================================';

-- [Case A01] Lỗi 50051 (nhánh 1): Số lượng đổi <= 0
-- Mục đích: Chặn đổi khi @SoLuongDoi = 0.
-- Kỳ vọng: Bắt lỗi 50051.
PRINT N'--- [A01] Lỗi 50051: @SoLuongDoi = 0 ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH      = 'KH01',
        @MaVoucher = 'VC_GIAM20K',
        @SoLuongDoi = 0;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A02] Lỗi 50051 (nhánh 2): Số ngày hiệu lực <= 0
-- Mục đích: Chặn đổi khi @SoNgayHieuLuc <= 0.
-- Kỳ vọng: Bắt lỗi 50051.
PRINT N'--- [A02] Lỗi 50051: @SoNgayHieuLuc = 0 ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH          = 'KH01',
        @MaVoucher     = 'VC_GIAM20K',
        @SoLuongDoi    = 1,
        @SoNgayHieuLuc = 0;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A03] Lỗi 50052: Khách hàng không tồn tại
-- Mục đích: Chặn đổi khi @MaKH không có trong KhachHang.
-- Kỳ vọng: Bắt lỗi 50052.
PRINT N'--- [A03] Lỗi 50052: @MaKH = KH999 không tồn tại ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH999',
        @MaVoucher  = 'VC_GIAM20K',
        @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A04] Lỗi 50053: Mã voucher không tồn tại
-- Mục đích: Chặn đổi khi @MaVoucher không có trong Voucher.
-- Kỳ vọng: Bắt lỗi 50053.
PRINT N'--- [A04] Lỗi 50053: @MaVoucher = VC_KHONG_TON_TAI ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH01',
        @MaVoucher  = 'VC_KHONG_TON_TAI',
        @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A05] Lỗi 50054: Voucher tặng sự kiện (SoDiemCanDoi = 0)
-- Mục đích: Không cho phép đổi bằng điểm đối với voucher tặng miễn phí.
-- Kỳ vọng: Bắt lỗi 50054.
PRINT N'--- [A05] Lỗi 50054: VC_TANG_KM01 có SoDiemCanDoi = 0 ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH01',
        @MaVoucher  = 'VC_TANG_KM01',
        @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A06] Lỗi 50055 (nhánh hạng hội viên): Khách không đủ hạng của chiến dịch
-- Mục đích: KH03 mới có hạng H01 (Thành viên), còn KM01 chỉ áp dụng H02..H04.
-- Kỳ vọng: Bắt lỗi 50055.
PRINT N'--- [A06] Lỗi 50055: KH03 (hạng H01) không thuộc phạm vi KM01 ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH03',
        @MaVoucher  = 'VC_GIAM25PCT',
        @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A07] Lỗi 50055 (nhánh thời gian chiến dịch): Chiến dịch đã kết thúc (KM02)
-- Mục đích: Tạo tạm voucher thuộc KM02 (2026-06-01 .. 2026-08-31) để kiểm tra chặn chiến dịch hết hạn.
-- Kỳ vọng: Bắt lỗi 50055, sau đó ROLLBACK sạch dữ liệu tạm.
PRINT N'--- [A07] Lỗi 50055: Voucher thuộc chiến dịch KM02 đã kết thúc ---';
BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
    VALUES ('VC_KM02_TEST', N'Voucher KM02 đã hết hạn', 'ChienDich', 'TienCoDinh', 15000, 30, 10, 15000, 50000, 'KM02');

    BEGIN TRY
        EXEC dbo.sp_DoiDiemLayVoucher
            @MaKH       = 'KH01',
            @MaVoucher  = 'VC_KM02_TEST',
            @SoLuongDoi = 1;
    END TRY
    BEGIN CATCH
        PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
    END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;

-- [Case A08] Lỗi 50056: Vượt tổng số lượng phát hành tối đa
-- Mục đích: VC_GIOIHAN giới hạn 2 suất (đã phát hành 1 suất), đổi thêm 2 suất sẽ vượt giới hạn.
-- Kỳ vọng: Bắt lỗi 50056 và rollback bên trong thủ tục.
PRINT N'--- [A08] Lỗi 50056: VC_GIOIHAN chỉ còn 1 suất nhưng đổi 2 phiếu ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH01',
        @MaVoucher  = 'VC_GIOIHAN',
        @SoLuongDoi = 2;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A09] Lỗi 50057: Khách hàng không đủ điểm thưởng
-- Mục đích: KH03 có 90 điểm thưởng, nhưng VC_GIAM50K cần 120 điểm.
-- Kỳ vọng: Bắt lỗi 50057.
PRINT N'--- [A09] Lỗi 50057: KH03 (90đ) đổi VC_GIAM50K (cần 120đ) ---';
BEGIN TRY
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH       = 'KH03',
        @MaVoucher  = 'VC_GIAM50K',
        @SoLuongDoi = 1;
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case A10] Thành công — Đổi nhiều phiếu voucher phổ thông (KH04 đổi 2 phiếu VC_GIAM20K)
-- Mục đích: Kiểm tra đối chiếu trước/sau đổi điểm:
--   - KH04 có 200 DiemThuong, 220 DiemTichLuy, hạng H01.
--   - Đổi 2 phiếu (50đ/phiếu) -> trừ 100 DiemThuong (còn 100), giữ nguyên DiemTichLuy & ThuocHang.
--   - Cấp 2 dòng VoucherCaNhan mới với TrangThai = 'ChuaSuDung'.
PRINT N'--- [A10] Thành công: KH04 đổi 2 phiếu VC_GIAM20K (200đ -> 100đ) ---';
SELECT N'Trước khi đổi' AS ThoiDiem, * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT N'Trước khi đổi' AS ThoiDiem, * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT N'Trước khi đổi' AS ThoiDiem, * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

EXEC dbo.sp_DoiDiemLayVoucher
    @MaKH          = 'KH04',
    @MaVoucher     = 'VC_GIAM20K',
    @SoLuongDoi    = 2,
    @SoNgayHieuLuc = 30;

SELECT N'Sau khi đổi' AS ThoiDiem, * FROM dbo.KhachHang     WHERE MaKH = 'KH04';
SELECT N'Sau khi đổi' AS ThoiDiem, * FROM dbo.ThuocHang     WHERE MaKH = 'KH04';
SELECT N'Sau khi đổi' AS ThoiDiem, * FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04';

-- Khôi phục dữ liệu mẫu gốc của KH04
DELETE FROM dbo.VoucherCaNhan WHERE MaNguoiSoHuu = 'KH04' AND MaVoucher = 'VC_GIAM20K';
UPDATE dbo.KhachHang          SET DiemThuong = 200 WHERE MaKH = 'KH04';

-- [Case A11] Thành công — Đổi voucher chiến dịch (KM01), chuẩn hóa chữ thường/khoảng trắng, @SoNgayHieuLuc = 7
-- Mục đích: Kiểm tra UPPER(LTRIM(RTRIM)), đổi voucher chiến dịch hợp lệ (KH01 hạng H02 thuộc KM01),
--           và tính HanSuDung = NgayNhan + 7 ngày.
-- Kỳ vọng: KH01 còn 200 điểm (280 - 80), 1 phiếu mới có HanSuDung đúng +7 ngày.
PRINT N'--- [A11] Thành công: KH01 đổi VC_GIAM25PCT (KM01) với chuỗi thô & hiệu lực 7 ngày ---';
BEGIN TRAN;
    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH          = '  kh01  ',
        @MaVoucher     = ' vc_giam25pct ',
        @SoLuongDoi    = 1,
        @SoNgayHieuLuc = 7;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;

-- [Case A12] Thành công — Voucher không giới hạn phát hành (TongSoLuongPhatHanh = 0)
-- Mục đích: Kiểm tra nhánh TongSoLuongPhatHanh = 0 bỏ qua kiểm tra trần số lượng.
-- Kỳ vọng: KH04 đổi 2 phiếu (40đ) thành công, còn 160 điểm, HanSuDung = +14 ngày.
PRINT N'--- [A12] Thành công: Voucher không giới hạn phát hành (TongSoLuongPhatHanh = 0) ---';
BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
    VALUES ('VC_UNLIMIT_TEST', N'Voucher không giới hạn phát hành', 'PhoThong', 'TienCoDinh', 10000, 20, 0, 10000, 30000, NULL);

    EXEC dbo.sp_DoiDiemLayVoucher
        @MaKH          = 'KH04',
        @MaVoucher     = 'VC_UNLIMIT_TEST',
        @SoLuongDoi    = 2,
        @SoNgayHieuLuc = 14;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
GO


-- ============================================================================
-- PHẦN B: KIỂM THỬ dbo.sp_BaoCaoHoatDongHoiVien (2.3.b)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.3.b] KIỂM THỬ sp_BaoCaoHoatDongHoiVien                    ===';
PRINT N'====================================================================';

-- [Case B01] Lỗi 50061: Mã khách hàng không tồn tại
-- Kỳ vọng: Bắt lỗi 50061.
PRINT N'--- [B01] Lỗi 50061: @MaKH = KH999 không tồn tại ---';
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH    = 'KH999',
        @TuNgay  = '2026-01-01',
        @DenNgay = '2026-12-31';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case B02] Lỗi 50062 (nhánh 1): TuNgay > DenNgay
-- Kỳ vọng: Bắt lỗi 50062.
PRINT N'--- [B02] Lỗi 50062: TuNgay (2026-12-31) > DenNgay (2026-01-01) ---';
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH    = 'KH01',
        @TuNgay  = '2026-12-31',
        @DenNgay = '2026-01-01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case B03] Lỗi 50062 (nhánh 2): TuNgay hoặc DenNgay bị NULL
-- Kỳ vọng: Bắt lỗi 50062.
PRINT N'--- [B03] Lỗi 50062: @TuNgay = NULL ---';
BEGIN TRY
    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH    = 'KH01',
        @TuNgay  = NULL,
        @DenNgay = '2026-12-31';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [Case B04] Báo cáo Khách hàng VIP — KH02 năm 2026
-- Đầu vào: KH02 có DH002 (1.144.000đ, hạng Vàng 10%) và DH003 (1.395.000đ, hạng Vàng 10%, voucher 50K).
-- Kỳ vọng: 2 đơn, TongTienHang = 2.539.000đ, TongTienThucTra = 2.235.100đ, XepLoai = N'Khách hàng VIP'.
PRINT N'--- [B04] KH02 năm 2026 (Khách hàng VIP, tổng thực trả 2.235.100đ) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH02',
    @TuNgay  = '2026-01-01',
    @DenNgay = '2026-12-31';

-- [Case B05] Báo cáo Đơn nhỏ & Khách hàng tiềm năng — KH01 năm 2026
-- Đầu vào: KH01 có DH001 (89.000đ, hạng Bạc 5% = 4.450đ, voucher 20K); DH007 chưa thanh toán bị loại.
-- Kỳ vọng: 1 đơn, TienThucTra = 64.550đ, PhanLoaiDon = N'Đơn nhỏ', XepLoai = N'Khách hàng tiềm năng'.
PRINT N'--- [B05] KH01 năm 2026 (DH001 còn 64.550đ, bỏ qua DH007 chưa thanh toán) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH01',
    @TuNgay  = '2026-01-01',
    @DenNgay = '2026-12-31';

-- [Case B06] Báo cáo Đơn trung bình — KH04 năm 2026
-- Đầu vào: KH04 có DH005 (272.000đ, hạng Thành viên 0%, không voucher).
-- Kỳ vọng: 1 đơn, TienThucTra = 272.000đ, PhanLoaiDon = N'Đơn trung bình', XepLoai = N'Khách hàng tiềm năng'.
PRINT N'--- [B06] KH04 năm 2026 (DH005 = 272.000đ, Đơn trung bình) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH04',
    @TuNgay  = '2026-01-01',
    @DenNgay = '2026-12-31';

-- [Case B07] Báo cáo Đơn giá trị cao & Khách hàng thân thiết — KH03 năm 2026
-- Đầu vào: KH03 có DH004 (1.480.000đ, hạng Thành viên 0%, không voucher).
-- Kỳ vọng: 1 đơn, TienThucTra = 1.480.000đ, PhanLoaiDon = N'Đơn giá trị cao', XepLoai = N'Khách hàng thân thiết'.
PRINT N'--- [B07] KH03 năm 2026 (DH004 = 1.480.000đ, Khách hàng thân thiết) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH03',
    @TuNgay  = '2026-01-01',
    @DenNgay = '2026-12-31';

-- [Case B08] Chưa phát sinh giao dịch — KH03 năm 2025
-- Kỳ vọng: TongSoDonDaThanhToan = 0, XepLoai = N'Chưa phát sinh giao dịch', bảng chi tiết rỗng.
PRINT N'--- [B08] KH03 năm 2025 (0 đơn -> Chưa phát sinh giao dịch) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH03',
    @TuNgay  = '2025-01-01',
    @DenNgay = '2025-12-31';

-- [Case B09] Tra hạng theo đúng thời điểm đặt đơn — KH01 năm 2025
-- Mục đích: DH008 đặt ngày 2025-12-20 (trước ngày KH01 lên hạng H01 là 2026-01-10).
-- Kỳ vọng: Không áp dụng giảm hạng hiện tại, TienThucTra = đúng 64.000đ.
PRINT N'--- [B09] KH01 năm 2025 (DH008 trước ngày lên hạng đầu tiên -> 64.000đ) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH01',
    @TuNgay  = '2025-01-01',
    @DenNgay = '2025-12-31';

-- [Case B10] Biên khoảng ngày trùng khớp: TuNgay = DenNgay = ngày đặt DH001
-- Kỳ vọng: Bao gồm đúng DH001 (2026-12-02).
PRINT N'--- [B10] Biên ngày trùng khớp (2026-12-02 .. 2026-12-02 cho KH01) ---';
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = 'KH01',
    @TuNgay  = '2026-12-02',
    @DenNgay = '2026-12-02';

-- [Case B11] Kẹp TienThucTra âm về 0 (giảm giá lớn hơn tiền hàng)
-- Mục đích: Đơn tạm DH_TEST_CLAMP 10.000đ, giảm hạng 500đ + voucher 20.000đ -> 10.000 - 500 - 20.000 < 0.
-- Kỳ vọng: TienThucTra = 0 (không âm).
PRINT N'--- [B11] Kẹp TienThucTra < 0 về 0 ---';
BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, ThoiGianDat, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_CLAMP', '2026-12-08 10:00:00', 'TaiQuay', 'TienMat', 'DangChon', 'ChuaThanhToan', 'KH01', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_CLAMP', 1, 1, 10000, 'SP05', 'Standard');

    UPDATE dbo.DonHang
    SET TongTien = 10000, TrangThaiDon = 'HoanThanh', TrangThaiThanhToan = 'DaThanhToan'
    WHERE MaDonHang = 'DH_TEST_CLAMP';

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_GIAM20K', 99, '2026-12-01', '2027-06-30', 'DaSuDung', 'KH01', 'DH_TEST_CLAMP', 20000);

    EXEC dbo.sp_BaoCaoHoatDongHoiVien
        @MaKH    = 'KH01',
        @TuNgay  = '2026-12-08',
        @DenNgay = '2026-12-08';
ROLLBACK TRAN;
GO
