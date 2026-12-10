USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1.3 (MỞ RỘNG): TRUY VẤN THỐNG KÊ CHI NHÁNH VƯỢT DOANH THU TRUNG BÌNH CHUỖI
SELECT
    cn.MaChiNhanh,
    cn.TenChiNhanh,
    nd.Ho + N' ' + nd.Ten                                       AS TenQuanLy,
    COUNT(dh.MaDonHang)                                         AS SoDonDaThanhToan,
    SUM(dh.TongTien)                                            AS TongDoanhThu,
    CAST(AVG(CAST(dh.SoSao AS DECIMAL(4, 2))) AS DECIMAL(4, 2)) AS DiemDanhGiaTB,
    (
        SELECT COUNT(*)
        FROM dbo.DonHang AS dh5
        WHERE dh5.MaChiNhanh = cn.MaChiNhanh
          AND dh5.TrangThaiThanhToan = 'DaThanhToan'
          AND dh5.SoSao = 5
    )                                                           AS SoDonDat5Sao
FROM dbo.ChiNhanh AS cn
    INNER JOIN dbo.NhanVien AS nv  ON cn.MaQuanLy = nv.MaNV
    INNER JOIN dbo.NguoiDung AS nd ON nv.MaNV = nd.MaNguoiDung
    INNER JOIN dbo.DonHang AS dh   ON cn.MaChiNhanh = dh.MaChiNhanh
WHERE dh.TrangThaiThanhToan = 'DaThanhToan'
GROUP BY cn.MaChiNhanh, cn.TenChiNhanh, nd.Ho, nd.Ten
HAVING SUM(dh.TongTien) >= (
    SELECT AVG(dt.DoanhThuCN)
    FROM (
        SELECT SUM(dh2.TongTien) AS DoanhThuCN
        FROM dbo.DonHang AS dh2
        WHERE dh2.TrangThaiThanhToan = 'DaThanhToan'
        GROUP BY dh2.MaChiNhanh
    ) AS dt
)
ORDER BY TongDoanhThu DESC, DiemDanhGiaTB DESC;
GO

-- 2.1 (MỞ RỘNG): THỦ TỤC DELETE CHIẾN DỊCH KHUYẾN MÃI
CREATE OR ALTER PROCEDURE dbo.sp_DeleteChienDichKhuyenMai
    @MaKM VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaKM = UPPER(LTRIM(RTRIM(@MaKM)));

    DECLARE @TGBatDau DATETIME2(0), @TGKetThuc DATETIME2(0);
    SELECT @TGBatDau = ThoiGianBatDau, @TGKetThuc = ThoiGianKetThuc
    FROM dbo.ChienDichKhuyenMai
    WHERE MaKM = @MaKM;

    -- 1. Kiểm tra chiến dịch tồn tại
    IF @TGBatDau IS NULL
        THROW 50071, N'Lỗi (50071): Không tìm thấy mã chiến dịch khuyến mãi cần xóa.', 1;

    -- 2. Không cho xóa chiến dịch đang trong thời gian diễn ra
    IF GETDATE() BETWEEN @TGBatDau AND @TGKetThuc
        THROW 50072, N'Lỗi (50072): Không thể xóa chiến dịch khuyến mãi đang trong thời gian diễn ra.', 1;

    -- 3. Không cho xóa chiến dịch đã có Voucher phát hành gắn với nó
    IF EXISTS (SELECT 1 FROM dbo.Voucher WHERE MaKM = @MaKM)
        THROW 50073, N'Lỗi (50073): Không thể xóa chiến dịch khuyến mãi vì đã có Voucher liên kết.', 1;

    -- 4. Xóa phạm vi áp dụng hạng hội viên rồi xóa chiến dịch trong cùng giao tác
    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dbo.KhuyenMai_HoiVien WHERE MaKM = @MaKM;
        DELETE FROM dbo.ChienDichKhuyenMai WHERE MaKM = @MaKM;

        COMMIT TRANSACTION;

        SELECT @MaKM AS MaKMDaXoa, N'Xóa chiến dịch khuyến mãi thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 2.2 (MỞ RỘNG): TRIGGER KIỂM TRA BỔ NHIỆM QUẢN LÝ CHI NHÁNH
CREATE OR ALTER TRIGGER dbo.trg_ChiNhanh_KiemTraQuanLy
ON dbo.ChiNhanh
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted WHERE MaQuanLy IS NOT NULL)
        RETURN;

    -- 1. Nhân viên được bổ nhiệm làm quản lý phải đang ở trạng thái DangLam
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NhanVien AS nv ON i.MaQuanLy = nv.MaNV
        WHERE i.MaQuanLy IS NOT NULL AND nv.TrangThai <> 'DangLam'
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50081, N'Lỗi (50081): Nhân viên được bổ nhiệm làm quản lý phải đang ở trạng thái DangLam.', 1;
    END

    -- 2. Quản lý phải là nhân viên trực thuộc đúng chi nhánh đó
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NhanVien AS nv ON i.MaQuanLy = nv.MaNV
        WHERE i.MaQuanLy IS NOT NULL AND nv.MaChiNhanh <> i.MaChiNhanh
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50082, N'Lỗi (50082): Quản lý được bổ nhiệm phải trực thuộc đúng chi nhánh tương ứng.', 1;
    END

    -- 3. Ngày bổ nhiệm không được sớm hơn ngày vào làm của nhân viên
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.NhanVien AS nv ON i.MaQuanLy = nv.MaNV
        WHERE i.MaQuanLy IS NOT NULL AND i.NgayBoNhiem < nv.NgayVaoLam
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50083, N'Lỗi (50083): Ngày bổ nhiệm quản lý không được nhỏ hơn ngày vào làm của nhân viên.', 1;
    END
END;
GO