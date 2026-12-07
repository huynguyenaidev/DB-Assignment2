-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 1.2: CÂU LỆNH TẠO CHỈ MỤC (3 CHỈ MỤC NONCLUSTERED)
-- Chủ đề: Hệ thống phần mềm quản lý đặt đồ ăn thức uống cho quán cafe
-- ============================================================================

USE AssignmentDB;
GO

-- Đảm bảo các tùy chọn SET chuẩn cho Filtered Index trên SQL Server
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ----------------------------------------------------------------------------
-- CHỈ MỤC 1: IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
-- Bảng: VoucherCaNhan (PK hiện tại: MaVoucher, ID)
-- Mục đích: Tối ưu truy vấn hiển thị "Ví Voucher của tôi" theo trạng thái
--           (Màn hình Hội viên & Đổi Voucher - BTL1 Mục 3.1.4) và lọc voucher
--           chưa sử dụng, còn hạn sử dụng khi áp dụng trong Giỏ hàng
--           (Màn hình Thực đơn, Giỏ hàng & Đặt hàng - BTL1 Mục 3.1.3).
-- Kỹ thuật: Composite Covering Index (cột '=' trước, cột phạm vi/ORDER BY sau,
--           INCLUDE các cột hiển thị để triệt tiêu Key Lookup và Sort).
-- ----------------------------------------------------------------------------
DROP INDEX IF EXISTS IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD ON VoucherCaNhan;
GO

CREATE NONCLUSTERED INDEX IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
ON VoucherCaNhan (MaNguoiSoHuu, TrangThai, HanSuDung)
INCLUDE (NgayNhan, MaDonHang, SoTienThucGiam);
GO

-- ----------------------------------------------------------------------------
-- CHỈ MỤC 2: IX_DongDonHang_SanPham
-- Bảng: DongDonHang (PK hiện tại: MaDonHang, STTDong)
-- Mục đích: Tối ưu kiểm tra sản phẩm đã từng phát sinh trong đơn hàng trước
--           khi Xóa sản phẩm trong sp_DeleteSanPham (Màn hình Quản lý Danh mục
--           & Sản phẩm - BTL1 Mục 3.2.2), tối ưu kiểm tra khóa ngoại
--           FK_DongDonHang_SanPham, và tăng tốc thống kê sản lượng/doanh thu
--           theo từng sản phẩm.
-- Kỹ thuật: Foreign Key Covering Index trên cặp (MaSanPham, size) kèm INCLUDE
--           (SoLuong, DonGia) giúp tính SUM(SoLuong), SUM(SoLuong * DonGia)
--           trực tiếp trên tầng lá chỉ mục.
-- ----------------------------------------------------------------------------
DROP INDEX IF EXISTS IX_DongDonHang_SanPham ON DongDonHang;
GO

CREATE NONCLUSTERED INDEX IX_DongDonHang_SanPham
ON DongDonHang (MaSanPham, size)
INCLUDE (SoLuong, DonGia);
GO

-- ----------------------------------------------------------------------------
-- CHỈ MỤC 3: IX_DonHang_MaKH_ThoiGianDat
-- Bảng: DonHang (PK hiện tại: MaDonHang)
-- Mục đích: Tối ưu tra cứu đơn hàng đang chọn / lịch sử đơn hàng & theo dõi
--           tiến độ đơn hàng gần nhất của một khách hàng theo thứ tự mới nhất
--           (Màn hình Giỏ hàng, Thanh toán & Theo dõi tiến độ đơn hàng -
--           BTL1 Mục 3.1.3; và theo dõi lịch sử tích điểm - BTL1 Mục 3.1.4).
-- Kỹ thuật: Filtered Covering Index (WHERE MaKH IS NOT NULL) nhằm bỏ qua các
--           đơn của khách vãng lai tại quầy, giảm kích thước chỉ mục và sắp
--           sẵn ThoiGianDat DESC để loại bỏ toán tử Sort.
-- ----------------------------------------------------------------------------
DROP INDEX IF EXISTS IX_DonHang_MaKH_ThoiGianDat ON DonHang;
GO

CREATE NONCLUSTERED INDEX IX_DonHang_MaKH_ThoiGianDat
ON DonHang (MaKH, ThoiGianDat DESC)
INCLUDE (MaChiNhanh, TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc)
WHERE MaKH IS NOT NULL;
GO

-- ----------------------------------------------------------------------------
-- KIỂM TRA DANH SÁCH 3 CHỈ MỤC ĐÃ TẠO THÀNH CÔNG TRONG AssignmentDB
-- ----------------------------------------------------------------------------
SELECT
    OBJECT_NAME(i.object_id) AS TenBang,
    i.name                   AS TenChiMuc,
    i.type_desc              AS LoaiChiMuc,
    i.has_filter             AS CoBoLoc,
    i.filter_definition      AS DieuKienLoc
FROM sys.indexes AS i
WHERE i.name IN (
    'IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD',
    'IX_DongDonHang_SanPham',
    'IX_DonHang_MaKH_ThoiGianDat'
)
ORDER BY TenBang, TenChiMuc;
GO
