-- ============================================================================
-- KIỂM THỬ PHẦN 2.4 (08_functions.sql):
--   - 2.4.a: dbo.fn_TinhTongGiamGiaDonHang (Scalar Function)
--   - 2.4.b: dbo.fn_LayVoucherKhaDungChoDonHang (Table-Valued Function)
-- Yêu cầu: Đã chạy 01_create_table.sql, 02_seed_data.sql, 08_functions.sql.
-- Lưu ý: Mỗi kịch bản tạo dữ liệu tạm chạy trong BEGIN TRAN ... ROLLBACK TRAN
--        độc lập để không ảnh hưởng lẫn nhau và giữ nguyên dữ liệu mẫu gốc.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ dbo.fn_TinhTongGiamGiaDonHang (2.4.a)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.4.a] KIỂM THỬ dbo.fn_TinhTongGiamGiaDonHang               ===';
PRINT N'====================================================================';

-- Dữ liệu nền để đối chiếu hạng và danh sách voucher hiện có
SELECT kh.MaKH, kh.DiemTichLuy, h.TenHang, h.TiLeChietKhau
FROM dbo.KhachHang AS kh
INNER JOIN dbo.ThuocHang AS th ON kh.MaKH = th.MaKH
INNER JOIN dbo.HangHoiVien AS h ON th.MaHang = h.MaHang
ORDER BY kh.MaKH, h.DiemTichLuyToiThieu DESC;

SELECT vcn.MaVoucher, vcn.ID, vcn.MaNguoiSoHuu, vcn.TrangThai, vcn.HanSuDung,
       v.LoaiUuDai, v.GiaTriUuDai, v.SoTienGiamToiDa, v.DieuKienApDung, v.MaKM
FROM dbo.VoucherCaNhan AS vcn
INNER JOIN dbo.Voucher AS v ON vcn.MaVoucher = v.MaVoucher
ORDER BY vcn.MaNguoiSoHuu, vcn.MaVoucher, vcn.ID;

-- [Nhóm 1: Các ca tĩnh đối chiếu trực tiếp trên dữ liệu mẫu]
-- Mỗi dòng hiển thị KetQuaThucTe bên cạnh KyVong để dễ đối soát 1-1.
SELECT
    N'A01. Tổng tiền âm (-50.000đ) -> trả về 0' AS TruongHop,
    dbo.fn_TinhTongGiamGiaDonHang('KH01', -50000, N'VC_GIAM20K:1') AS KetQuaThucTe,
    CAST(0 AS DECIMAL(18, 2)) AS KyVong
UNION ALL
SELECT
    N'A02. Khách vãng lai (MaKH NULL) truyền voucher của KH01 -> bị loại, trả 0',
    dbo.fn_TinhTongGiamGiaDonHang(NULL, 100000, N'VC_GIAM20K:1'),
    0
UNION ALL
SELECT
    N'A03a. MaKH chuỗi rỗng '''' -> chuẩn hóa thành NULL, trả 0',
    dbo.fn_TinhTongGiamGiaDonHang('', 100000, N'VC_GIAM20K:1'),
    0
UNION ALL
SELECT
    N'A03b. MaKH không tồn tại (KH999) -> trả 0',
    dbo.fn_TinhTongGiamGiaDonHang('KH999', 100000, N'VC_GIAM20K:1'),
    0
UNION ALL
SELECT
    N'A04. KH03 hạng Thành viên (0%), không voucher -> trả 0',
    dbo.fn_TinhTongGiamGiaDonHang('KH03', 100000, NULL),
    0
UNION ALL
SELECT
    N'A05a. KH01 (Bạc 5%) + voucher quá hạn VC_TANG_KM01:1 -> loại voucher, chỉ giảm hạng 5.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_TANG_KM01:1'),
    5000
UNION ALL
SELECT
    N'A05b. KH01 (Bạc 5%) + voucher đã dùng VC_GIAM20K:3 -> loại voucher, chỉ giảm hạng 5.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:3'),
    5000
UNION ALL
SELECT
    N'A06. KH01 (Bạc 5%) đơn 40K < tối thiểu 60K của VC_GIAM20K:1 -> chỉ giảm hạng 2.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 40000, N'VC_GIAM20K:1'),
    2000
UNION ALL
SELECT
    N'A07. KH01 dùng nhầm voucher của KH02 (VC_GIAM25PCT:1) -> loại voucher, chỉ giảm hạng 5.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM25PCT:1'),
    5000
UNION ALL
SELECT
    N'A08. KH01 (5% = 5K) + cộng dồn 2 voucher VC_GIAM20K:1 (20K) & VC_GIAM25PCT:2 (25K)',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1,VC_GIAM25PCT:2'),
    50000
UNION ALL
SELECT
    N'A09. KH01 truyền trùng VC_GIAM20K:1 hai lần -> chống trùng (@DaXet), chỉ tính 1 lần',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1,VC_GIAM20K:1'),
    25000
UNION ALL
SELECT
    N'A10. Chuỗi lẫn token sai định dạng/không tồn tại + chữ thường/khoảng trắng',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K,VC_GIAM20K:abc,VC_KHONG_CO:1,  vc_giam20k:1  '),
    25000
UNION ALL
SELECT
    N'A11. KH02 (Vàng 10% = 20K) + VC_GIAM25PCT:1 (25% của 200K = 50K, cắt trần 35K)',
    dbo.fn_TinhTongGiamGiaDonHang('KH02', 200000, N'VC_GIAM25PCT:1'),
    55000;

-- [Nhóm 2: Các ca biên động chạy độc lập trong ROLLBACK TRAN]

-- [Case A12] Biên ngày sử dụng: HanSuDung = đúng ngày hôm nay (CAST(GETDATE() AS DATE))
-- Kỳ vọng: Điều kiện HanSuDung >= @Today đúng -> vẫn giảm 5.000 + 20.000 = 25.000đ.
PRINT N'--- [A12] Biên HanSuDung = hôm nay (còn hợp lệ) ---';
BEGIN TRAN;
    DECLARE @IdA12 INT = (SELECT ISNULL(MAX(ID), 0) + 1 FROM dbo.VoucherCaNhan WHERE MaVoucher = 'VC_GIAM20K');
    DECLARE @ListA12 NVARCHAR(100) = N'VC_GIAM20K:' + CAST(@IdA12 AS NVARCHAR(20));

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_GIAM20K', @IdA12, CAST(GETDATE() AS DATE), CAST(GETDATE() AS DATE), 'ChuaSuDung', 'KH01', NULL, 0);

    SELECT
        N'A12. Biên HanSuDung = hôm nay (còn hiệu lực)' AS TruongHop,
        dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, @ListA12) AS KetQuaThucTe,
        CAST(25000 AS DECIMAL(18, 2)) AS KyVong;
ROLLBACK TRAN;

-- [Case A13] Phiếu còn HanSuDung nhưng chiến dịch khuyến mãi (KM02) đã kết thúc
-- Kỳ vọng: Hạng Bạc (H02) thuộc KM02: giảm 5.000đ theo hạng và 15.000đ từ phiếu.
PRINT N'--- [A13] Phiếu còn hạn nhưng chiến dịch KM02 đã kết thúc ---';
BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
    VALUES ('VC_KM02_TEST', N'Voucher KM02 hết hạn chiến dịch', 'ChienDich', 'TienCoDinh', 15000, 30, 10, 15000, 50000, 'KM02');

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_KM02_TEST', 1, CAST(GETDATE() AS DATE), DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), 'ChuaSuDung', 'KH01', NULL, 0);

    SELECT
        N'A13. KH01 đúng hạng, phiếu còn hạn dù KM02 đã kết thúc' AS TruongHop,
        dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_KM02_TEST:1') AS KetQuaThucTe,
        CAST(20000 AS DECIMAL(18, 2)) AS KyVong;
ROLLBACK TRAN;

-- [Case A14] Kẹp tổng tiền giảm không vượt quá TongTien (@MucGiam > @ConLai)
-- Đầu vào: Đơn 100.000đ, KH01 giảm hạng 5.000đ (còn 95.000đ) + VC_CAP_TEST (80.000đ) + VC_GIAM20K:1 (20.000đ).
-- Kỳ vọng: Tổng giảm lý thuyết 105.000đ -> bị kẹp đúng bằng 100.000đ.
PRINT N'--- [A14] Kẹp tổng giảm vượt TongTien về đúng 100.000đ ---';
BEGIN TRAN;
    DECLARE @IdA14 INT = (SELECT ISNULL(MAX(ID), 0) + 1 FROM dbo.VoucherCaNhan WHERE MaVoucher = 'VC_GIAM20K');
    DECLARE @ListA14 NVARCHAR(200) = N'VC_CAP_TEST:1,VC_GIAM20K:' + CAST(@IdA14 AS NVARCHAR(20));

    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
    VALUES ('VC_CAP_TEST', N'Voucher test kẹp trần TongTien', 'PhoThong', 'TienCoDinh', 80000, 50, 10, 80000, 50000, NULL);

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES
        ('VC_CAP_TEST', 1,      CAST(GETDATE() AS DATE), DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), 'ChuaSuDung', 'KH01', NULL, 0),
        ('VC_GIAM20K',  @IdA14, CAST(GETDATE() AS DATE), DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), 'ChuaSuDung', 'KH01', NULL, 0);

    SELECT
        N'A14. Tổng giảm (5K + 80K + 20K = 105K) -> kẹp đúng 100.000đ' AS TruongHop,
        dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, @ListA14) AS KetQuaThucTe,
        CAST(100000 AS DECIMAL(18, 2)) AS KyVong;
ROLLBACK TRAN;
GO


-- ============================================================================
-- PHẦN B: KIỂM THỬ dbo.fn_LayVoucherKhaDungChoDonHang (2.4.b)
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.4.b] KIỂM THỬ dbo.fn_LayVoucherKhaDungChoDonHang           ===';
PRINT N'====================================================================';

-- [Case B01–B04] Các đầu vào thoát sớm trên dữ liệu mẫu (trả về bảng rỗng)
--   B01: @MaDonHang = NULL
--   B02: DH999 không tồn tại
--   B03: DH006 là đơn khách vãng lai (MaKH IS NULL)
--   B04: DH001 đã hoàn thành & đã thanh toán
PRINT N'--- [B01–B04] Đầu vào NULL / không tồn tại / khách vãng lai / đã thanh toán (rỗng) ---';
SELECT N'B01. NULL'  AS TruongHop, * FROM dbo.fn_LayVoucherKhaDungChoDonHang(NULL)
UNION ALL
SELECT N'B02. DH999 (không tồn tại)', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH999')
UNION ALL
SELECT N'B03. DH006 (khách vãng lai)', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH006')
UNION ALL
SELECT N'B04. DH001 (đã thanh toán)', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH001');

-- [Case B05] Đầu vào thoát sớm bổ sung: đơn giỏ rỗng (TongTien = 0) & đơn HoanThanh chưa thanh toán
-- Kỳ vọng: Cả 2 đều trả về bảng rỗng.
PRINT N'--- [B05] Đơn giỏ rỗng (TongTien = 0) và đơn HoanThanh chưa thanh toán (rỗng) ---';
BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES
        ('DH_TEST_EMPTY', 'UngDung', 'ChuyenKhoan', 'DangChon',  'ChuaThanhToan', 0,     'KH01', 'NV01', 'CN01'),
        ('DH_TEST_DONE',  'TaiQuay', 'TienMat',     'HoanThanh', 'ChuaThanhToan', 70000, 'KH01', 'NV01', 'CN01');

    SELECT N'B05a. DH_TEST_EMPTY (TongTien = 0 -> rỗng)' AS TruongHop, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_EMPTY')
    UNION ALL
    SELECT N'B05b. DH_TEST_DONE (HoanThanh -> rỗng)', *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_DONE');
ROLLBACK TRAN;

-- [Case B06] Đơn DH007 sẵn có (KH01, CN01, SP01/M, TongTien = 35.000đ)
-- Kỳ vọng:
--   - VC_TANG_KM01:1 -> CoTheApDung = 0 (Nhánh 1: hết hạn sử dụng)
--   - VC_GIAM20K:1   -> CoTheApDung = 0 (Nhánh 6: cần đơn tối thiểu 60,000đ)
--   - VC_GIAM25PCT:2 -> CoTheApDung = 0 (Nhánh 5: chưa có SP thuộc phạm vi áp dụng)
PRINT N'--- [B06] DH007 (35.000đ, SP01/M): 3 phiếu đều chưa đủ điều kiện ---';
SELECT N'B06. DH007' AS KichBan, * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH007');

-- [Case B07] Đơn hợp lệ dùng VC_GIAM20K:1 (CN01, 70.000đ, SP01/M)
-- Kỳ vọng: VC_GIAM20K:1 có CoTheApDung = 1, MucGiamDuKien = 20000.
PRINT N'--- [B07] DH_TEST_KH01 (CN01, 70.000đ, SP01/M): VC_GIAM20K:1 hợp lệ ---';
BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH01', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 0, 'KH01', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH01', 1, 2, 35000, 'SP01', 'M');

    UPDATE dbo.DonHang SET TongTien = 70000 WHERE MaDonHang = 'DH_TEST_KH01';

    SELECT N'B07. DH_TEST_KH01 (CN01, 70K, SP01/M)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH01');
ROLLBACK TRAN;

-- [Case B08] Nhánh 4 (sai chi nhánh): KH02 tại CN03 mua SP01/L (90.000đ)
-- Kỳ vọng:
--   - VC_GIAM25PCT:1 -> CoTheApDung = 0 (Nhánh 4: chỉ áp dụng CN01, CN02; không áp dụng CN03)
--   - VC_GIOIHAN:1   -> CoTheApDung = 1, MucGiamDuKien = 30000 (không giới hạn CN/SP, 90K >= 80K)
PRINT N'--- [B08] DH_TEST_KH02 (CN03, 90.000đ, SP01/L): Nhánh 4 loại CN03 ---';
BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH02', 'TaiQuay', 'TienMat', 'DangChon', 'ChuaThanhToan', 0, 'KH02', 'NV03', 'CN03');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH02', 1, 2, 45000, 'SP01', 'L');

    UPDATE dbo.DonHang SET TongTien = 90000 WHERE MaDonHang = 'DH_TEST_KH02';

    SELECT N'B08. DH_TEST_KH02 (CN03, 90K, SP01/L)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH02');
ROLLBACK TRAN;

-- [Case B09] Nhánh 5 (sai sản phẩm): KH01 tại CN01 chỉ mua SP05/Standard (100.000đ)
-- Kỳ vọng: Cả VC_GIAM20K:1 và VC_GIAM25PCT:2 đều qua bước chi nhánh nhưng bị loại ở Nhánh 5
--          ("Đơn hàng chưa có sản phẩm thuộc phạm vi áp dụng voucher").
PRINT N'--- [B09] DH_TEST_SP (CN01, 100.000đ, SP05/Standard): Nhánh 5 lỗi phạm vi SP ---';
BEGIN TRAN;
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_SP', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 0, 'KH01', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_SP', 1, 10, 10000, 'SP05', 'Standard');

    UPDATE dbo.DonHang SET TongTien = 100000 WHERE MaDonHang = 'DH_TEST_SP';

    SELECT N'B09. DH_TEST_SP (CN01, 100K, SP05/Standard)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_SP');
ROLLBACK TRAN;

-- [Case B10] Voucher còn hạn, chiến dịch KM02 đã kết thúc nhưng KH03 đúng hạng H01
-- Kỳ vọng: VC_KM02_TEST:1 có CoTheApDung = 1, MucGiamDuKien = 15.000đ, LyDo = NULL.
PRINT N'--- [B10] DH_TEST_KM02: Phiếu còn hạn, bỏ qua thời gian chiến dịch ---';
BEGIN TRAN;
    INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, SoDiemCanDoi, TongSoLuongPhatHanh, SoTienGiamToiDa, DieuKienApDung, MaKM)
    VALUES ('VC_KM02_TEST', N'Voucher KM02 hết hạn chiến dịch', 'ChienDich', 'TienCoDinh', 15000, 30, 10, 15000, 50000, 'KM02');

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_KM02_TEST', 1, CAST(GETDATE() AS DATE), DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), 'ChuaSuDung', 'KH03', NULL, 0);

    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KM02', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 0, 'KH03', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KM02', 1, 2, 35000, 'SP01', 'M');

    UPDATE dbo.DonHang SET TongTien = 70000 WHERE MaDonHang = 'DH_TEST_KM02';

    SELECT N'B10. DH_TEST_KM02 (phiếu còn hạn, đúng hạng)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KM02');
ROLLBACK TRAN;

-- [Case B11] Nhánh 3 (hạng hội viên không thuộc phạm vi chiến dịch)
-- Đầu vào: KH03 (hạng H01) giữ VC_GIAM25PCT (thuộc KM01 chỉ áp dụng H02..H04).
-- Kỳ vọng: VC_GIAM25PCT:3 có CoTheApDung = 0, LyDo = N'Hạng hội viên hiện tại không thuộc phạm vi chiến dịch'.
PRINT N'--- [B11] DH_TEST_HANG: Nhánh 3 hạng H01 của KH03 không thuộc KM01 ---';
BEGIN TRAN;
    DECLARE @IdB11 INT = (SELECT ISNULL(MAX(ID), 0) + 1 FROM dbo.VoucherCaNhan WHERE MaVoucher = 'VC_GIAM25PCT');

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_GIAM25PCT', @IdB11, CAST(GETDATE() AS DATE), DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), 'ChuaSuDung', 'KH03', NULL, 0);

    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_HANG', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 0, 'KH03', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_HANG', 1, 2, 45000, 'SP01', 'L');

    UPDATE dbo.DonHang SET TongTien = 90000 WHERE MaDonHang = 'DH_TEST_HANG';

    SELECT N'B11. DH_TEST_HANG (Nhánh 3 - H01 không thuộc KM01)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_HANG');
ROLLBACK TRAN;

-- [Case B12] Biên ngày hết hạn: HanSuDung = đúng ngày hôm nay (CAST(GETDATE() AS DATE))
-- Kỳ vọng: VC_GIAM20K mới tạo vẫn đạt CoTheApDung = 1, MucGiamDuKien = 20000.
PRINT N'--- [B12] DH_TEST_BIEN_NGAY: Biên HanSuDung = hôm nay vẫn dùng được ---';
BEGIN TRAN;
    DECLARE @IdB12 INT = (SELECT ISNULL(MAX(ID), 0) + 1 FROM dbo.VoucherCaNhan WHERE MaVoucher = 'VC_GIAM20K');

    INSERT INTO dbo.VoucherCaNhan (MaVoucher, ID, NgayNhan, HanSuDung, TrangThai, MaNguoiSoHuu, MaDonHang, SoTienThucGiam)
    VALUES ('VC_GIAM20K', @IdB12, CAST(GETDATE() AS DATE), CAST(GETDATE() AS DATE), 'ChuaSuDung', 'KH03', NULL, 0);

    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_BIEN', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 0, 'KH03', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_BIEN', 1, 2, 35000, 'SP01', 'M');

    UPDATE dbo.DonHang SET TongTien = 70000 WHERE MaDonHang = 'DH_TEST_BIEN';

    SELECT N'B12. DH_TEST_BIEN (HanSuDung = hôm nay -> CoTheApDung = 1)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_BIEN');
ROLLBACK TRAN;
GO
