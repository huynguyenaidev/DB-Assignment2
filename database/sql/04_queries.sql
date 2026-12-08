-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 1.3: TRUY VẤN DỮ LIỆU (5 CÂU TRUY VẤN ĐỘC LẬP, GẮN TRỰC TIẾP 3 MÀN HÌNH)
-- Chủ đề: Hệ thống phần mềm quản lý đặt đồ ăn thức uống cho quán cafe
-- ============================================================================
-- Yêu cầu tiên quyết: Đã chạy 01_create_table.sql và 02_seed_data.sql.
-- Phân bố 5 câu truy vấn theo 3 màn hình ứng dụng (app/):
--   - Câu 1 (SELECT-FROM-WHERE-ORDER BY)                  : /dat-hang, /quan-ly-san-pham
--   - Câu 2 (SELECT-FROM-WHERE-ORDER BY)                  : /hoi-vien, /dat-hang
--   - Câu 3 (SELECT-FROM-WHERE-GROUP BY-ORDER BY + AGG)   : /quan-ly-san-pham
--   - Câu 4 (SELECT-FROM-WHERE-GROUP BY-ORDER BY + AGG)   : /dat-hang
--   - Câu 5 (2 Nested Query + AGGREGATE FUNCTION)         : /hoi-vien, /dat-hang
-- ============================================================================

USE AssignmentDB;
GO

-- ============================================================================
-- CÂU TRUY VẤN 1 (SELECT, FROM, WHERE, ORDER BY)
-- Màn hình: /dat-hang (Thực đơn, Giỏ hàng & Đặt hàng - BTL1 Mục 3.1.2)
--           & /quan-ly-san-pham (chế độ lọc theo chi nhánh - BTL1 Mục 3.2.2)
-- Mục đích: Liệt kê các thức uống đang mở bán ('ConMon') tại chi nhánh CN01
--           kèm size, dung tích (ml), nhãn và mức giảm thêm để hiển thị thực
--           đơn và tùy chọn size trong Modal tùy biến món.
-- Bảng liên quan: ChiNhanh, ChiNhanhBaoGomSP, SanPham, DoUong
-- ============================================================================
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
    ON cnb.MaSanPham = sp.MaSanPham
   AND cnb.size = sp.size
JOIN DoUong AS du
    ON sp.MaSanPham = du.MaSanPham
   AND sp.size = du.size
WHERE cnb.MaChiNhanh = 'CN01'
  AND cnb.TrangThai = 'ConMon'
ORDER BY sp.MaSanPham ASC, du.DungTich ASC;
GO

-- ============================================================================
-- CÂU TRUY VẤN 2 (SELECT, FROM, WHERE, ORDER BY)
-- Màn hình: /hoi-vien (Ví Voucher của tôi - BTL1 Mục 3.1.4)
--           & /dat-hang (Áp dụng Voucher từ ví trong Giỏ hàng - BTL1 Mục 3.1.3)
-- Mục đích: Liệt kê các voucher cá nhân chưa sử dụng và còn hạn của khách hàng
--           KH01 kèm thông tin ưu đãi và tên chiến dịch khuyến mãi (nếu có),
--           sắp xếp theo hạn sử dụng gần nhất.
-- Bảng liên quan: VoucherCaNhan, Voucher, ChienDichKhuyenMai
-- ============================================================================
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
WHERE vcn.MaNguoiSoHuu = 'KH01'
  AND vcn.TrangThai = 'ChuaSuDung'
  AND vcn.HanSuDung >= CAST(GETDATE() AS DATE)
ORDER BY vcn.HanSuDung ASC, v.DieuKienApDung ASC;
GO

-- ============================================================================
-- CÂU TRUY VẤN 3 (SELECT, FROM, WHERE, GROUP BY, ORDER BY + AGGREGATE FUNCTION)
-- Màn hình: /quan-ly-san-pham (Quản lý Danh mục & Sản phẩm - BTL1 Mục 3.2.2)
-- Mục đích: Thống kê theo từng danh mục số lượng phiên bản sản phẩm và khoảng
--           giá niêm yết (thấp nhất, cao nhất, trung bình) của bảng giá áp
--           dụng trong năm 2026.
-- Bảng liên quan: DanhMuc, SanPham, LichSuGia
-- ============================================================================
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
    ON sp.MaSanPham = lg.MaSanPham
   AND sp.size = lg.size
WHERE lg.NgayCoHieuLuc >= '2026-01-01'
  AND lg.NgayCoHieuLuc <  '2027-01-01'
GROUP BY dm.MaDanhMuc, dm.TenDanhMuc
ORDER BY SoPhienBanSP DESC, GiaTrungBinh DESC;
GO

-- ============================================================================
-- CÂU TRUY VẤN 4 (SELECT, FROM, WHERE, GROUP BY, ORDER BY + AGGREGATE FUNCTION)
-- Màn hình: /dat-hang (Drawer Giỏ hàng & Thanh toán - BTL1 Mục 3.1.3)
-- Mục đích: Tổng hợp thông tin các đơn hàng đã thanh toán của khách hàng hội
--           viên gồm số dòng món, tổng số lượng sản phẩm và tổng tiền hàng
--           từ chi tiết dòng đơn hàng.
-- Bảng liên quan: DonHang, DongDonHang
-- ============================================================================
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
WHERE dh.MaKH IS NOT NULL
  AND dh.TrangThaiThanhToan = 'DaThanhToan'
GROUP BY dh.MaDonHang, dh.MaKH, dh.MaChiNhanh, dh.ThoiGianDat
ORDER BY TongTienHang DESC, dh.ThoiGianDat DESC;
GO

-- ============================================================================
-- CÂU TRUY VẤN 5 (2 NESTED QUERY + AGGREGATE FUNCTION)
-- Màn hình: /hoi-vien (Thẻ Hội Viên Điện Tử - BTL1 Mục 3.1.4)
--           & /dat-hang (Hiển thị hạng thẻ & chiết khấu trong Giỏ hàng)
-- Mục đích: Xác định hạng hội viên hiện tại cao nhất của từng khách hàng từ
--           lịch sử lên hạng (Nested Query 1 dùng MAX) và tra cứu mốc điểm
--           của hạng kế tiếp gần nhất (Nested Query 2 dùng MIN) để tính thanh
--           tiến độ lên hạng trên giao diện.
-- Bảng liên quan: NguoiDung, KhachHang, ThuocHang, HangHoiVien
-- ============================================================================
SELECT
    kh.MaKH,
    nd.Ho + N' ' + nd.Ten AS HoTen,
    kh.Email,
    kh.DiemThuong,
    kh.DiemTichLuy,
    hhv.TenHang           AS HangHienTai,
    hhv.TiLeChietKhau,
    (
        -- Nested Query 2 (Aggregate MIN): Mốc điểm tối thiểu của hạng kế tiếp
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
    -- Nested Query 1 (Aggregate MAX): Lấy đúng hạng cao nhất đang sở hữu
    SELECT MAX(h1.DiemTichLuyToiThieu)
    FROM ThuocHang AS th1
    JOIN HangHoiVien AS h1
        ON th1.MaHang = h1.MaHang
    WHERE th1.MaKH = kh.MaKH
)
ORDER BY kh.DiemTichLuy DESC;
GO

-- ============================================================================
-- PHỤ LỤC HỖ TRỢ CHỤP ẢNH BẢNG DỮ LIỆU MẪU LIÊN QUAN CHO BÁO CÁO (BÔI ĐEN CHẠY RIÊNG)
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
