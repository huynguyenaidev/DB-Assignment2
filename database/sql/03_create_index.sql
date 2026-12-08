USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- CHỈ MỤC 1: IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
CREATE NONCLUSTERED INDEX IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
ON VoucherCaNhan (MaNguoiSoHuu, TrangThai, HanSuDung)
INCLUDE (NgayNhan, MaDonHang, SoTienThucGiam);
GO

-- CHỈ MỤC 2: IX_DongDonHang_SanPham
CREATE NONCLUSTERED INDEX IX_DongDonHang_SanPham
ON DongDonHang (MaSanPham, size)
INCLUDE (SoLuong, DonGia);
GO

-- CHỈ MỤC 3: IX_DonHang_MaKH_ThoiGianDat
CREATE NONCLUSTERED INDEX IX_DonHang_MaKH_ThoiGianDat
ON DonHang (MaKH, ThoiGianDat DESC)
INCLUDE (MaChiNhanh, TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc)
WHERE MaKH IS NOT NULL;
GO
