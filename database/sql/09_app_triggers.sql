-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 3 (BỔ TRỢ ỨNG DỤNG): TRIGGER TỰ ĐỘNG ĐỒNG BỘ HẠNG HỘI VIÊN
-- Lưu ý: Tách riêng khỏi 06_triggers.sql để giữ nguyên 2 Trigger của Phần 2.2.
-- ============================================================================

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- TRIGGER BỔ TRỢ: dbo.trg_KhachHang_DongBoHang
-- Sự kiện: AFTER UPDATE ON dbo.KhachHang
-- Bảng liên quan: KhachHang -> HangHoiVien, ThuocHang
-- Mục đích:
--   1. Tự động kiểm tra các mốc HangHoiVien.DiemTichLuyToiThieu mỗi khi cột
--      KhachHang.DiemTichLuy thay đổi (ví dụ sau khi cộng điểm thanh toán đơn).
--   2. Chèn toàn bộ các hạng hội viên đủ điều kiện (DiemTichLuyToiThieu <=
--      DiemTichLuy mới) mà khách hàng chưa có trong bảng ThuocHang, tương tự
--      logic đồng bộ ở Bước 10 của dbo.sp_DoiDiemVaNangHang (07_procedures.sql).
--   3. Chỉ kích hoạt trên AFTER UPDATE (và khi DiemTichLuy thực sự thay đổi)
--      để không ảnh hưởng dữ liệu mẫu KH04 trong 02_seed_data.sql & test_2_3.sql.
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_KhachHang_DongBoHang
ON dbo.KhachHang
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) OR NOT UPDATE(DiemTichLuy)
        RETURN;

    INSERT INTO dbo.ThuocHang (MaKH, MaHang, ThoiDiemLenHang)
    SELECT
        i.MaKH,
        h.MaHang,
        GETDATE()
    FROM inserted AS i
    INNER JOIN deleted AS d
        ON i.MaKH = d.MaKH
    INNER JOIN dbo.HangHoiVien AS h
        ON h.DiemTichLuyToiThieu <= i.DiemTichLuy
    WHERE i.DiemTichLuy <> d.DiemTichLuy
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.ThuocHang AS th
          WHERE th.MaKH = i.MaKH
            AND th.MaHang = h.MaHang
      );
END;
GO
