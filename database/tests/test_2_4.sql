-- Chạy trên dữ liệu mẫu sau khi tạo hàm trong 08_functions.sql.

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Phần A. Tính tổng tiền giảm.
PRINT N'====================================================================';
PRINT N'=== [2.4.a] KIỂM THỬ dbo.fn_TinhTongGiamGiaDonHang               ===';
PRINT N'====================================================================';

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

-- Cùng một phiếu: khách vãng lai giảm 0đ, chủ ví KH01 giảm 25.000đ.
SELECT dbo.fn_TinhTongGiamGiaDonHang(NULL, 100000, N'VC_GIAM20K:1') AS KhachVangLai,
       dbo.fn_TinhTongGiamGiaDonHang('KH01', 100000, N'VC_GIAM20K:1') AS ChuVoucher;

-- Ca 1–5: đầu vào không hợp lệ hoặc phiếu không dùng được.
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
-- Ca 6–8: cộng dồn, phiếu trùng và mức giảm tối đa.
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

-- Phần B. Xét từng phiếu trong ví theo đơn hàng.
PRINT N'====================================================================';
PRINT N'=== [2.4.b] KIỂM THỬ dbo.fn_LayVoucherKhaDungChoDonHang           ===';
PRINT N'====================================================================';

-- Cả bốn đầu vào đều cho bảng rỗng.
SELECT N'NULL'  AS TruongHop, * FROM dbo.fn_LayVoucherKhaDungChoDonHang(NULL)
UNION ALL
SELECT N'DH999', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH999')
UNION ALL
SELECT N'DH006', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH006')
UNION ALL
SELECT N'DH001', * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH001');

-- DH007 có ba phiếu chưa dùng nhưng cả ba đều không đủ điều kiện.
SELECT * FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH007');

-- Hai đơn thử dưới đây được hoàn tác ở cuối giao dịch.
BEGIN TRAN;
    -- Đơn 70.000đ tại CN01 đủ điều kiện dùng phiếu giảm 20.000đ.
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH01', 'UngDung', 'ChuyenKhoan', 'DangChon', 'ChuaThanhToan', 70000, 'KH01', 'NV01', 'CN01');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH01', 1, 2, 35000, 'SP01', 'M');

    UPDATE dbo.DonHang SET TongTien = 70000 WHERE MaDonHang = 'DH_TEST_KH01';

    SELECT N'Case 3a - DH_TEST_KH01 (CN01, 70K, SP01/M)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH01');

    -- Tại CN03, phiếu giảm 25% bị loại. Phiếu VC_GIOIHAN giảm 30.000đ.
    INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaNV, MaChiNhanh)
    VALUES ('DH_TEST_KH02', 'TaiQuay', 'TienMat', 'DangChon', 'ChuaThanhToan', 90000, 'KH02', 'NV03', 'CN03');

    INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, MaSanPham, size)
    VALUES ('DH_TEST_KH02', 1, 2, 45000, 'SP01', 'L');

    UPDATE dbo.DonHang SET TongTien = 90000 WHERE MaDonHang = 'DH_TEST_KH02';

    SELECT N'Case 3b - DH_TEST_KH02 (CN03, 90K, SP01/L)' AS KichBan, *
    FROM dbo.fn_LayVoucherKhaDungChoDonHang('DH_TEST_KH02');
ROLLBACK TRAN;
GO
