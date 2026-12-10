/**
 * Các câu lệnh SQL giữ nguyên từ database/sql/*.sql và database/tests/*.sql
 * (chỉ thay giá trị hằng mẫu bằng tham số @... để truyền động từ API).
 */

// ============================================================================
// TỪ database/sql/04_queries.sql — PHẦN 1.3 TRUY VẤN DỮ LIỆU
// ============================================================================

// CÂU TRUY VẤN 1 (04_queries.sql, dòng 5-22):
// Liệt kê các thức uống đang mở bán tại một chi nhánh
export const SQL_QUERY_1_DO_UONG_CHI_NHANH = `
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
WHERE cnb.MaChiNhanh = @MaChiNhanh AND cnb.TrangThai = 'ConMon'
ORDER BY sp.MaSanPham, du.DungTich;
`;

// CÂU TRUY VẤN 2 (04_queries.sql, dòng 26-43):
// Tra cứu danh sách Voucher khả dụng trong ví của khách hàng
export const SQL_QUERY_2_VOUCHER_KHA_DUNG_VI = `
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
WHERE vcn.MaNguoiSoHuu = @MaKH AND vcn.TrangThai = 'ChuaSuDung' AND vcn.HanSuDung >= CAST(GETDATE() AS DATE)
ORDER BY vcn.HanSuDung, v.DieuKienApDung;
`;

// CÂU TRUY VẤN 3 (04_queries.sql, dòng 47-61):
// Thống kê số lượng phiên bản sản phẩm và khoảng giá theo danh mục
export const SQL_QUERY_3_THONG_KE_DANH_MUC = `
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
WHERE lg.NgayCoHieuLuc >= @TuNgay AND lg.NgayCoHieuLuc < @DenNgay
GROUP BY dm.MaDanhMuc, dm.TenDanhMuc
ORDER BY SoPhienBanSP DESC, GiaTrungBinh DESC;
`;

// CÂU TRUY VẤN 4 (04_queries.sql, dòng 65-78):
// Tổng hợp số lượng món và tổng tiền hàng của các đơn đã thanh toán
export const SQL_QUERY_4_TONG_HOP_DON_DA_THANH_TOAN = `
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
`;

// CÂU TRUY VẤN 5 (04_queries.sql, dòng 82-109):
// Xác định hạng hội viên hiện tại và mốc điểm lên hạng kế tiếp
export const SQL_QUERY_5_HANG_HOI_VIEN = `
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
`;

// ============================================================================
// TỪ database/tests/test_1_2.sql — TRUY VẤN TẬN DỤNG 3 CHỈ MỤC (03_create_index.sql)
// ============================================================================

// Chỉ mục 1: IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
export const SQL_INDEX_1_VI_VOUCHER = `
SELECT MaVoucher, ID, NgayNhan, HanSuDung, MaDonHang, SoTienThucGiam
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = @MaKH AND TrangThai = 'ChuaSuDung' AND HanSuDung >= CAST(GETDATE() AS DATE)
ORDER BY HanSuDung ASC;
`;

// Chỉ mục 3: IX_DonHang_MaKH_ThoiGianDat
export const SQL_INDEX_3_LICH_SU_DON_KH = `
SELECT TOP (20) MaDonHang, ThoiGianDat, MaChiNhanh, TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc
FROM DonHang
WHERE MaKH = @MaKH AND MaKH IS NOT NULL
ORDER BY ThoiGianDat DESC;
`;

// ============================================================================
// TỪ database/sql/05_procedures.sql — PHẦN 2.1 (THỦ TỤC CRUD SanPham)
// ============================================================================

export const SQL_EXEC_INSERT_SAN_PHAM = `
EXEC dbo.sp_InsertSanPham
    @MaSanPham    = @MaSanPham,
    @size         = @size,
    @TenSanPham   = @TenSanPham,
    @MoTa         = @MoTa,
    @GiaGiamThem  = @GiaGiamThem,
    @Nhan         = @Nhan,
    @MaDanhMuc    = @MaDanhMuc,
    @MucGiaApDung = @MucGiaApDung,
    @LoaiSP       = @LoaiSP,
    @DungTich     = @DungTich,
    @DinhLuong    = @DinhLuong,
    @NgayNhap     = @NgayNhap,
    @HanSuDung    = @HanSuDung,
    @CachBaoQuan  = @CachBaoQuan,
    @TrongLuong   = @TrongLuong;
`;

export const SQL_EXEC_UPDATE_SAN_PHAM = `
EXEC dbo.sp_UpdateSanPham
    @MaSanPham    = @MaSanPham,
    @size         = @size,
    @TenSanPham   = @TenSanPham,
    @MoTa         = @MoTa,
    @GiaGiamThem  = @GiaGiamThem,
    @Nhan         = @Nhan,
    @MaDanhMuc    = @MaDanhMuc,
    @MucGiaApDung = @MucGiaApDung;
`;

export const SQL_EXEC_DELETE_SAN_PHAM = `
EXEC dbo.sp_DeleteSanPham
    @MaSanPham = @MaSanPham,
    @size      = @size;
`;

// ============================================================================
// TỪ database/tests/test_2_2.sql — PHẦN 2.2.b (DML KÍCH HOẠT trg_DongDonHang_CapNhatTongTien)
// ============================================================================

export const SQL_INSERT_DON_HANG = `
INSERT INTO dbo.DonHang (MaDonHang, KenhDatHang, PTThanhToan, TrangThaiDon, TrangThaiThanhToan, DiaChiNhan, MaKH, MaNV, MaChiNhanh)
VALUES (@MaDonHang, @KenhDatHang, @PTThanhToan, 'DangChon', 'ChuaThanhToan', @DiaChiNhan, @MaKH, @MaNV, @MaChiNhanh);
`;

export const SQL_INSERT_DONG_DON_HANG = `
INSERT INTO dbo.DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
VALUES (@MaDonHang, @STTDong, @SoLuong, @DonGia, @GhiChu, @MaSanPham, @size);
`;

export const SQL_UPDATE_DONG_DON_HANG = `
UPDATE dbo.DongDonHang
SET SoLuong = @SoLuong,
    GhiChu  = @GhiChu
WHERE MaDonHang = @MaDonHang AND STTDong = @STTDong;
`;

export const SQL_DELETE_DONG_DON_HANG = `
DELETE FROM dbo.DongDonHang
WHERE MaDonHang = @MaDonHang AND STTDong = @STTDong;
`;

// ============================================================================
// TỪ database/sql/07_procedures.sql — PHẦN 2.3 (THỦ TỤC CÓ ĐIỀU KIỆN & VÒNG LẶP)
// ============================================================================

export const SQL_EXEC_DOI_DIEM_LAY_VOUCHER = `
EXEC dbo.sp_DoiDiemLayVoucher
    @MaKH          = @MaKH,
    @MaVoucher     = @MaVoucher,
    @SoLuongDoi    = @SoLuongDoi,
    @SoNgayHieuLuc = @SoNgayHieuLuc;
`;

export const SQL_EXEC_BAO_CAO_HOAT_DONG_HOI_VIEN = `
EXEC dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH    = @MaKH,
    @TuNgay  = @TuNgay,
    @DenNgay = @DenNgay;
`;

// ============================================================================
// TỪ database/sql/08_functions.sql — PHẦN 2.4 (HÀM CÓ ĐIỀU KIỆN & VÒNG LẶP)
// ============================================================================

export const SQL_FUNC_TINH_TONG_GIAM_GIA = `
SELECT dbo.fn_TinhTongGiamGiaDonHang(@MaKH, @TongTien, @DanhSachVoucher) AS TongTienGiam;
`;

export const SQL_FUNC_LAY_VOUCHER_KHA_DUNG = `
SELECT * FROM dbo.fn_LayVoucherKhaDungChoDonHang(@MaDonHang);
`;
