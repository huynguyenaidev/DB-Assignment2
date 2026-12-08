USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- CHỈ MỤC 1: Tra cứu ví Voucher cá nhân và lọc Voucher khả dụng của khách hàng
CREATE NONCLUSTERED INDEX IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
ON VoucherCaNhan (MaNguoiSoHuu, TrangThai, HanSuDung)
INCLUDE (NgayNhan, MaDonHang, SoTienThucGiam);
GO

-- CHỈ MỤC 2: Kiểm tra lịch sử bán hàng khi xóa sản phẩm và thống kê doanh số theo món
CREATE NONCLUSTERED INDEX IX_DongDonHang_SanPham
ON DongDonHang (MaSanPham, size)
INCLUDE (SoLuong, DonGia);
GO

-- CHỈ MỤC 3: Tra cứu lịch sử đơn hàng gần nhất và theo dõi tiến độ đơn của khách hàng
CREATE NONCLUSTERED INDEX IX_DonHang_MaKH_ThoiGianDat
ON DonHang (MaKH, ThoiGianDat DESC)
INCLUDE (MaChiNhanh, TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc)
WHERE MaKH IS NOT NULL;
GO
