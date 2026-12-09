USE AssignmentDB;
GO

-- CÂU TRUY VẤN 1
SELECT
    cn.TenChiNhanh,
    sp.MaSanPham,
    sp.TenSanPham,
    sp.size,
    du.DungTich,
    sp.GiaGiamThem,
    sp.Nhan,
    cnb.TrangThai
FROM ChiNhanhBaoGomSP AS cnb
    JOIN ChiNhanh AS cn
        ON cnb.MaChiNhanh = cn.MaChiNhanh
    JOIN SanPham AS sp
        ON cnb.MaSanPham = sp.MaSanPham AND cnb.size = sp.size
    JOIN DoUong AS du
        ON sp.MaSanPham = du.MaSanPham AND sp.size = du.size
WHERE cnb.MaChiNhanh = 'CN01' AND cnb.TrangThai = 'ConMon'
ORDER BY sp.MaSanPham, du.DungTich;
GO

-- CÂU TRUY VẤN 2
SELECT
    vcn.MaVoucher,
    vcn.ID,
    v.TenVoucher,
    v.LoaiVoucher,
    v.LoaiUuDai,
    v.GiaTriUuDai,
    v.DieuKienApDung,
    vcn.NgayNhan,
    vcn.HanSuDung,
    ISNULL(cd.TenKM, N'Ưu đãi phổ thông') AS TenChienDich
FROM VoucherCaNhan AS vcn
    JOIN Voucher AS v
        ON vcn.MaVoucher = v.MaVoucher
    LEFT JOIN ChienDichKhuyenMai AS cd
        ON v.MaKM = cd.MaKM
WHERE vcn.MaNguoiSoHuu = 'KH01' AND vcn.TrangThai = 'ChuaSuDung' AND vcn.HanSuDung >= CAST(GETDATE() AS DATE)
ORDER BY vcn.HanSuDung, v.DieuKienApDung;
GO

-- CÂU TRUY VẤN 3
SELECT
    dm.MaDanhMuc,
    dm.TenDanhMuc,
    COUNT(*)                                     AS SoPhienBanSP,
    MIN(lg.MucGiaApDung)                         AS GiaThapNhat,
    MAX(lg.MucGiaApDung)                         AS GiaCaoNhat,
    CAST(AVG(lg.MucGiaApDung) AS DECIMAL(18, 2)) AS GiaTrungBinh
FROM DanhMuc AS dm
    JOIN SanPham AS sp
        ON dm.MaDanhMuc = sp.MaDanhMuc
    JOIN LichSuGia AS lg
        ON sp.MaSanPham = lg.MaSanPham AND sp.size = lg.size
WHERE lg.NgayCoHieuLuc >= '2026-01-01' AND lg.NgayCoHieuLuc <  '2027-01-01'
GROUP BY dm.MaDanhMuc, dm.TenDanhMuc
ORDER BY SoPhienBanSP DESC, GiaTrungBinh DESC;
GO

-- CÂU TRUY VẤN 4
SELECT
    dh.MaDonHang,
    dh.MaKH,
    dh.MaChiNhanh,
    dh.ThoiGianDat,
    COUNT(ddh.STTDong)            AS SoDongMon,
    SUM(ddh.SoLuong)              AS TongSoLuongMon,
    SUM(ddh.SoLuong * ddh.DonGia) AS TongTienHang
FROM DonHang AS dh
    JOIN DongDonHang AS ddh
        ON dh.MaDonHang = ddh.MaDonHang
WHERE dh.MaKH IS NOT NULL AND dh.TrangThaiThanhToan = 'DaThanhToan'
GROUP BY dh.MaDonHang, dh.MaKH, dh.MaChiNhanh, dh.ThoiGianDat
ORDER BY TongTienHang DESC, dh.ThoiGianDat DESC;
GO

-- CÂU TRUY VẤN 5
SELECT
    kh.MaKH,
    nd.Ho + N' ' + nd.Ten AS HoTen,
    kh.Email,
    kh.DiemThuong,
    kh.DiemTichLuy,
    hhv.TenHang           AS HangHienTai,
    hhv.TiLeChietKhau,
    (
        SELECT MIN(h2.DiemTichLuyToiThieu)
        FROM HangHoiVien AS h2
        WHERE h2.DiemTichLuyToiThieu > hhv.DiemTichLuyToiThieu
    ) AS MocDiemHangKeTiep
FROM KhachHang AS kh
    JOIN NguoiDung AS nd
        ON kh.MaKH = nd.MaNguoiDung
    JOIN ThuocHang AS th
        ON kh.MaKH = th.MaKH
    JOIN HangHoiVien AS hhv
        ON th.MaHang = hhv.MaHang
WHERE hhv.DiemTichLuyToiThieu = (
    SELECT MAX(h1.DiemTichLuyToiThieu)
    FROM ThuocHang AS th1
    JOIN HangHoiVien AS h1
        ON th1.MaHang = h1.MaHang
    WHERE th1.MaKH = kh.MaKH
)
ORDER BY kh.DiemTichLuy DESC;
GO

-- ============================================================================
-- PHỤ LỤC HỖ TRỢ CHỤP ẢNH BẢNG DỮ LIỆU MẪU LIÊN QUAN CHO BÁO CÁO
-- ============================================================================
/*
-- Dữ liệu mẫu Câu 1:
SELECT * FROM ChiNhanh;
SELECT * FROM ChiNhanhBaoGomSP WHERE MaChiNhanh = 'CN01';
SELECT MaSanPham, size, TenSanPham, GiaGiamThem, Nhan FROM SanPham;
SELECT * FROM DoUong;

-- Dữ liệu mẫu Câu 2:
SELECT * FROM VoucherCaNhan;
SELECT MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, DieuKienApDung, MaKM FROM Voucher;
SELECT * FROM ChienDichKhuyenMai;

-- Dữ liệu mẫu Câu 3:
SELECT * FROM DanhMuc;
SELECT MaSanPham, size, TenSanPham, MaDanhMuc FROM SanPham;
SELECT * FROM LichSuGia;

-- Dữ liệu mẫu Câu 4:
SELECT MaDonHang, ThoiGianDat, TrangThaiDon, TrangThaiThanhToan, TongTien, MaKH, MaChiNhanh FROM DonHang;
SELECT * FROM DongDonHang;

-- Dữ liệu mẫu Câu 5:
SELECT MaNguoiDung, Ho, Ten FROM NguoiDung WHERE MaNguoiDung LIKE 'KH%';
SELECT * FROM KhachHang;
SELECT * FROM ThuocHang;
SELECT * FROM HangHoiVien;
*/
