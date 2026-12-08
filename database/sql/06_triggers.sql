-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 2.2: TRIGGER (1 TRIGGER TRÊN 1 BẢNG & 1 TRIGGER ẢNH HƯỞNG > 1 BẢNG)
-- Quy ước mã lỗi THROW:
--   - 50031..50033: trg_PhanCongCa_KiemTraLichTruc (1 bảng: PhanCongCa)
--   - 50041       : trg_DongDonHang_CapNhatTongTien (>1 bảng: DongDonHang -> DonHang)
-- Màn hình ứng dụng (Phần 3 - Yêu cầu 2): /dat-hang (gắn Trigger 2.2.b)
-- ============================================================================

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- 2.2.a TRIGGER 1 (TRÊN 1 BẢNG DỮ LIỆU: PhanCongCa)
-- Tên: trg_PhanCongCa_KiemTraLichTruc
-- Sự kiện: AFTER INSERT, UPDATE, DELETE ON dbo.PhanCongCa
-- Mục đích:
--   1. Bảo toàn dữ liệu chấm công: cấm sửa hoặc xóa các lượt phân công ca đã
--      hoàn thành (TrangThai = 'DaHoanThanh').
--   2. Kiểm soát lịch trực liên dòng (cross-row) của từng nhân viên trong cùng
--      1 ngày (chỉ tính các ca chưa hủy TrangThai <> 'DaHuy'):
--        - Mỗi nhân viên chỉ được trực tối đa 2 ca hoạt động / ngày.
--        - Trong cùng 1 ngày, một nhân viên không được phân công làm việc tại
--          2 chi nhánh khác nhau.
-- Ghi chú: Các quy tắc trên phụ thuộc nhiều dòng hoặc so sánh trạng thái cũ/mới
--          (deleted vs inserted) nên KHÔNG thể định nghĩa bằng CHECK constraint.
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_PhanCongCa_KiemTraLichTruc
ON dbo.PhanCongCa
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Bỏ qua nếu thao tác DML không tác động tới dòng nào
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- 1. Kiểm tra UPDATE / DELETE: không cho sửa hoặc xóa ca đã hoàn thành
    IF EXISTS (
        SELECT 1
        FROM deleted
        WHERE TrangThai = 'DaHoanThanh'
    )
    BEGIN
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW 50031, N'Lỗi (50031): Không được phép cập nhật hoặc xóa phân công ca đã ở trạng thái hoàn thành (DaHoanThanh).', 1;
    END

    -- 2. Kiểm tra INSERT / UPDATE: quy tắc liên dòng trên bảng PhanCongCa
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        -- 2a. Mỗi nhân viên chỉ được trực tối đa 2 ca hoạt động (TrangThai <> 'DaHuy') trong cùng 1 ngày
        IF EXISTS (
            SELECT p.MaNV, p.NgayTruc
            FROM dbo.PhanCongCa AS p
            INNER JOIN (
                SELECT DISTINCT MaNV, NgayTruc
                FROM inserted
            ) AS i
                ON p.MaNV = i.MaNV
               AND p.NgayTruc = i.NgayTruc
            WHERE p.TrangThai <> 'DaHuy'
            GROUP BY p.MaNV, p.NgayTruc
            HAVING COUNT(*) > 2
        )
        BEGIN
            IF @@TRANCOUNT > 0
                ROLLBACK TRANSACTION;
            THROW 50032, N'Lỗi (50032): Mỗi nhân viên chỉ được phân công tối đa 2 ca hoạt động (không tính ca DaHuy) trong cùng một ngày.', 1;
        END

        -- 2b. Trong cùng 1 ngày, một nhân viên không được phân công tại > 1 chi nhánh khác nhau
        IF EXISTS (
            SELECT p.MaNV, p.NgayTruc
            FROM dbo.PhanCongCa AS p
            INNER JOIN (
                SELECT DISTINCT MaNV, NgayTruc
                FROM inserted
            ) AS i
                ON p.MaNV = i.MaNV
               AND p.NgayTruc = i.NgayTruc
            WHERE p.TrangThai <> 'DaHuy'
            GROUP BY p.MaNV, p.NgayTruc
            HAVING COUNT(DISTINCT p.MaChiNhanh) > 1
        )
        BEGIN
            IF @@TRANCOUNT > 0
                ROLLBACK TRANSACTION;
            THROW 50033, N'Lỗi (50033): Trong cùng một ngày trực, nhân viên không thể được phân công làm việc tại nhiều chi nhánh khác nhau.', 1;
        END
    END
END;
GO

-- ============================================================================
-- 2.2.b TRIGGER 2 (ẢNH HƯỞNG TỚI > 1 BẢNG DỮ LIỆU: DongDonHang -> DonHang)
-- Tên: trg_DongDonHang_CapNhatTongTien
-- Sự kiện: AFTER INSERT, UPDATE, DELETE ON dbo.DongDonHang
-- Màn hình ứng dụng (Phần 3 - Yêu cầu 2): /dat-hang (Giỏ hàng & Đặt hàng)
-- Mục đích:
--   1. Kiểm tra chéo sang bảng DonHang: chặn mọi thao tác thêm, sửa, xóa dòng
--      chi tiết trên đơn hàng đã hoàn thành (TrangThaiDon = 'HoanThanh') hoặc
--      đã thanh toán (TrangThaiThanhToan = 'DaThanhToan').
--   2. Tự động tính lại và đồng bộ cột dẫn xuất DonHang.TongTien từ tổng
--      SUM(SoLuong * DonGia) của các dòng thuộc đơn hàng bị tác động (hỗ trợ
--      đầy đủ cả DML nhiều dòng / xóa sạch dòng trong đơn -> TongTien = 0).
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_DongDonHang_CapNhatTongTien
ON dbo.DongDonHang
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Bỏ qua nếu thao tác DML không tác động tới dòng nào
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- Gom toàn bộ mã đơn hàng bị ảnh hưởng (bao gồm cả trường hợp UPDATE đổi MaDonHang)
    DECLARE @AffectedOrders TABLE (
        MaDonHang VARCHAR(20) PRIMARY KEY
    );

    INSERT INTO @AffectedOrders (MaDonHang)
    SELECT MaDonHang FROM inserted
    UNION
    SELECT MaDonHang FROM deleted;

    -- 1. Chặn thay đổi chi tiết trên đơn hàng đã hoàn thành hoặc đã thanh toán
    IF EXISTS (
        SELECT 1
        FROM dbo.DonHang AS dh
        INNER JOIN @AffectedOrders AS a
            ON dh.MaDonHang = a.MaDonHang
        WHERE dh.TrangThaiDon = 'HoanThanh'
           OR dh.TrangThaiThanhToan = 'DaThanhToan'
    )
    BEGIN
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW 50041, N'Lỗi (50041): Không thể thêm, sửa hoặc xóa dòng chi tiết của đơn hàng đã hoàn thành hoặc đã thanh toán.', 1;
    END

    -- 2. Tự động đồng bộ lại DonHang.TongTien cho các đơn hàng bị tác động
    UPDATE dh
    SET dh.TongTien = ISNULL(calc.TongTienMoi, 0)
    FROM dbo.DonHang AS dh
    INNER JOIN @AffectedOrders AS a
        ON dh.MaDonHang = a.MaDonHang
    OUTER APPLY (
        SELECT SUM(CAST(ddh.SoLuong AS DECIMAL(18, 2)) * ddh.DonGia) AS TongTienMoi
        FROM dbo.DongDonHang AS ddh
        WHERE ddh.MaDonHang = dh.MaDonHang
    ) AS calc;
END;
GO
