-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- KIỂM THỬ PHẦN 2.4:
--   - 2.4.a: dbo.fn_TinhTongGiamGiaDonHang (/dat-hang)
--   - 2.4.b: dbo.fn_TinhTongUuDaiViVoucher (/hoi-vien)
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql, 02_seed_data.sql, 08_functions_2_4.sql.
-- Lưu ý: Hàm chỉ đọc dữ liệu (read-only), không làm thay đổi dữ liệu mẫu.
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
-- PHẦN B: KIỂM THỬ HÀM 2 - dbo.fn_TinhTongUuDaiViVoucher
-- ============================================================================
PRINT N'====================================================================';
PRINT N'=== [2.4.b] KIỂM THỬ dbo.fn_TinhTongUuDaiViVoucher               ===';
PRINT N'====================================================================';

-- Trường hợp KHÔNG HỢP LỆ / BIÊN: khách hàng không tồn tại hoặc NULL -> trả về 0
SELECT
    N'Khách hàng không tồn tại (KH999)' AS TruongHop,
    dbo.fn_TinhTongUuDaiViVoucher('KH999') AS TongUuDaiKhaDung
UNION ALL
SELECT
    N'Tham số NULL',
    dbo.fn_TinhTongUuDaiViVoucher(NULL);

-- Trường hợp ĐÚNG: Gọi hàm trực tiếp trong câu SELECT cho toàn bộ danh sách hội viên
-- Kỳ vọng theo 02_seed_data.sql:
--   - KH01 (Bạc): VC_GIAM20K#1 (20K) + VC_GIAM25PCT#2 (trần 35K) = 55.000đ (tự loại VC_TANG_KM01#1 quá hạn)
--   - KH02 (Vàng): VC_GIAM25PCT#1 (trần 35K) + VC_GIOIHAN#1 (30K) = 65.000đ
--   - KH03 (Thành viên): 0đ
--   - KH04 (Thành viên): 0đ
SELECT
    kh.MaKH,
    nd.Ho + N' ' + nd.Ten                      AS HoTen,
    kh.DiemThuong,
    dbo.fn_TinhTongUuDaiViVoucher(kh.MaKH)     AS TongUuDaiKhaDungTrongVi
FROM dbo.KhachHang AS kh
INNER JOIN dbo.NguoiDung AS nd
    ON kh.MaKH = nd.MaNguoiDung
ORDER BY TongUuDaiKhaDungTrongVi DESC, kh.MaKH ASC;
GO
