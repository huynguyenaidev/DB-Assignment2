-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 2.4:
--   - 2.4.a: dbo.fn_TinhTongGiamGiaDonHang (/dat-hang)
--   - 2.4.b: dbo.fn_LayVoucherKhaDungChoDonHang (/dat-hang)
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 08_functions.sql.
-- Lưu ý: Các case thử nghiệm đơn tạm được bọc trong TRANSACTION + ROLLBACK nên
--        không làm thay đổi dữ liệu mẫu gốc.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN A: KIỂM THỬ HÀM 1 - dbo.fn_TinhTongGiamGiaDonHang
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.4.a] KIỂM THỬ dbo.fn_TinhTongGiamGiaDonHang               ===';
PRINT N'====================================================================';

-- Xem dữ liệu mẫu liên quan (Hạng hội viên & Ví Voucher của KH01, KH02)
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

-- Cùng đơn 100.000đ, cùng voucher của KH01: khách vãng lai giảm 0đ, chủ ví giảm 25.000đ.
SELECT dbo.fn_TinhTongGiamGiaDonHang(NULL, 100000, N'VC_GIAM20K:1') AS KhachVangLai,
       dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1') AS ChuVoucher;

-- Các trường hợp BIÊN / KHÔNG HỢP LỆ (trả về 0 hoặc tự bỏ qua voucher lỗi)
SELECT
    N'1. Tổng tiền <= 0 (trả về 0)'                                                  AS TruongHop,
    dbo.fn_TinhTongGiamGiaDonHang('KH01', -50000, N'VC_GIAM20K:1')                   AS TongTienGiam
UNION ALL
SELECT
    N'2. Khách vãng lai (MaKH NULL), không voucher (trả về 0)',
    dbo.fn_TinhTongGiamGiaDonHang(NULL, 100000, NULL)
UNION ALL
SELECT
    N'3. KH01 (Bạc 5%) + voucher quá hạn VC_TANG_KM01:1 & đã dùng VC_GIAM20K:3 (chỉ tính hạng 5.000đ)',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_TANG_KM01:1,VC_GIAM20K:3')
UNION ALL
SELECT
    N'4. KH01 (Bạc 5%) đơn 40.000đ < điều kiện tối thiểu 60K của VC_GIAM20K:1 (chỉ tính hạng 2.000đ)',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 40000, N'VC_GIAM20K:1')
UNION ALL
SELECT
    N'5. KH01 dùng nhầm voucher của KH02 (VC_GIAM25PCT:1) -> bị loại, chỉ tính hạng 5.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM25PCT:1')
UNION ALL
-- Các trường hợp ĐÚNG
SELECT
    N'6. KH01 (Bạc 5% = 5K) + cộng dồn 2 voucher hợp lệ VC_GIAM20K:1 (20K) & VC_GIAM25PCT:2 (25K) = 50.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1,VC_GIAM25PCT:2')
UNION ALL
SELECT
    N'7. KH01 truyền trùng VC_GIAM20K:1 hai lần -> chống trùng, vẫn chỉ giảm 5K + 20K = 25.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1,VC_GIAM20K:1')
UNION ALL
SELECT
    N'8. KH02 (Vàng 10% = 20K) + VC_GIAM25PCT:1 (25% của 200K = 50K, cắt trần 35K) = 55.000đ',
    dbo.fn_TinhTongGiamGiaDonHang('KH02', 200000, N'VC_GIAM25PCT:1');
GO

-- ============================================================================
-- PHẦN B: KIỂM THỬ HÀM 2 - dbo.fn_LayVoucherKhaDungChoDonHang
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.4.b] KIỂM THỬ dbo.fn_LayVoucherKhaDungChoDonHang           ===';
PRINT N'====================================================================';

-- 1. Trường hợp KHÔNG HỢP LỆ / BIÊN (trả về bảng rỗng 0 dòng):
--    NULL, đơn không tồn tại (DH999), đơn khách vãng lai (DH006), đơn đã hoàn thành (DH001)
SELECT N'NULL'  AS TruongHop, * FROM dbo.fn_LayVoucherKhaDungChoDonHang(NULL)
UNION ALL
SELECT N'DH999', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH999')
UNION ALL
SELECT N'DH006', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH006')
UNION ALL
SELECT N'DH001', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH001');

-- 2. Trường hợp ĐÚNG trên dữ liệu mẫu có sẵn: DH007 (KH01, CN01, TongTien = 35.000đ, mua SP01/M)
--    Kỳ vọng trả 3 voucher của KH01, cả 3 đều CoTheApDung = 0 kèm lý do chi tiết:
--      - VC_TANG_KM01#1 : Voucher đã hết hạn sử dụng
--      - VC_GIAM20K#1   : Cần đơn tối thiểu 60,000đ
--      - VC_GIAM25PCT#2 : Đơn hàng chưa có sản phẩm thuộc phạm vi áp dụng voucher
SELECT * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH007');

-- 3. Trường hợp ĐÚNG với đơn đủ điều kiện (chạy trong TRANSACTION rồi ROLLBACK):
BEGIN TRAN;
    -- 3a. KH01 đặt tại CN01, mua 2x SP01 (M) -> TongTien = 70.000đ
    --     Kỳ vọng: VC_GIAM20K#1 hợp lệ (CoTheApDung = 1, MucGiamDuKien = 20.000đ)
    --              VC_GIAM25PCT#2 không hợp lệ do thiếu sản phẩm áp dụng
    --              VC_TANG_KM01#1 không hợp lệ do quá hạn
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH01', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 70000, 'KH01', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH01', 1, 2, 35000, 'SP01', 'M');

    UPDATE dbo.DonHang SET TongTien = 70000 WHERE MaDonHang = 'DH_TEST_KH01';

    SELECT N'Case 3a - DH_TEST_KH01 (CN01, 70K, SP01/M)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH01');

    -- 3b. KH02 đặt tại CN03, mua 2x SP01 (L) -> TongTien = 90.000đ
    --     Kỳ vọng: VC_GIAM25PCT#1 không hợp lệ do CN03 không nằm trong ChiNhanhApDungDuocVoucher
    --              VC_GIOIHAN#1 hợp lệ (CoTheApDung = 1, MucGiamDuKien = 30.000đ)
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH02', 'TaiQuay', 'TienMat', 'DangChon', 'ChuaThanhToan', 90000, 'KH02', 'NV03', 'CN03');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH02', 1, 2, 45000, 'SP01', 'L');

    UPDATE dbo.DonHang SET TongTien = 90000 WHERE MaDonHang = 'DH_TEST_KH02';

    SELECT N'Case 3b - DH_TEST_KH02 (CN03, 90K, SP01/L)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH02');
ROLLBACK TRAN;
GO
