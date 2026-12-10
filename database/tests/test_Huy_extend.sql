USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- [1.3 MỞ RỘNG] KIỂM THỬ TRUY VẤN CHI NHÁNH VƯỢT DOANH THU TRUNG BÌNH
PRINT N'=== [1.3 MỞ RỘNG] DỮ LIỆU MẪU & KẾT QUẢ TRUY VẤN ===';

SELECT cn.MaChiNhanh, cn.TenChiNhanh, cn.MaQuanLy, nd.Ho + N' ' + nd.Ten AS TenQuanLy
FROM dbo.ChiNhanh AS cn
LEFT JOIN dbo.NguoiDung AS nd ON cn.MaQuanLy = nd.MaNguoiDung;

SELECT MaDonHang, MaChiNhanh, TrangThaiThanhToan, TongTien, SoSao
FROM dbo.DonHang
ORDER BY MaChiNhanh, MaDonHang;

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

-- [2.1 MỞ RỘNG] KIỂM THỬ dbo.sp_DeleteChienDichKhuyenMai
PRINT N'=== [2.1 MỞ RỘNG] KIỂM THỬ sp_DeleteChienDichKhuyenMai ===';

-- [LỖI 50071] Mã chiến dịch không tồn tại
BEGIN TRY
    EXEC dbo.sp_DeleteChienDichKhuyenMai @MaKM = 'KM999';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50072] Chiến dịch KM01 đang diễn ra (2026-11-01 .. 2027-06-30)
BEGIN TRY
    EXEC dbo.sp_DeleteChienDichKhuyenMai @MaKM = 'KM01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50073] Chiến dịch đã kết thúc (KM02) nhưng đang gắn Voucher thử nghiệm
INSERT INTO dbo.Voucher (MaVoucher, TenVoucher, LoaiVoucher, LoaiUuDai, GiaTriUuDai, MaKM)
VALUES ('VC_TEST_KM02', N'Voucher thử KM02', 'ChienDich', 'TienCoDinh', 10000, 'KM02');

BEGIN TRY
    EXEC dbo.sp_DeleteChienDichKhuyenMai @MaKM = 'KM02';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

DELETE FROM dbo.Voucher WHERE MaVoucher = 'VC_TEST_KM02';

-- [ĐÚNG] Xóa thành công chiến dịch KM02 (đã kết thúc, không gắn Voucher) trong TRANSACTION rồi ROLLBACK
BEGIN TRAN;
    SELECT * FROM dbo.ChienDichKhuyenMai WHERE MaKM = 'KM02';
    SELECT * FROM dbo.KhuyenMai_HoiVien  WHERE MaKM = 'KM02';

    EXEC dbo.sp_DeleteChienDichKhuyenMai @MaKM = 'KM02';

    SELECT COUNT(*) AS ConTrongChienDich FROM dbo.ChienDichKhuyenMai WHERE MaKM = 'KM02';
    SELECT COUNT(*) AS ConTrongKMHoiVien FROM dbo.KhuyenMai_HoiVien  WHERE MaKM = 'KM02';
ROLLBACK TRAN;
GO

-- [2.2 MỞ RỘNG] KIỂM THỬ dbo.trg_ChiNhanh_KiemTraQuanLy
PRINT N'=== [2.2 MỞ RỘNG] KIỂM THỬ trg_ChiNhanh_KiemTraQuanLy ===';

SELECT cn.MaChiNhanh, cn.MaQuanLy, cn.NgayBoNhiem, nv.TrangThai, nv.NgayVaoLam
FROM dbo.ChiNhanh AS cn
LEFT JOIN dbo.NhanVien AS nv ON cn.MaQuanLy = nv.MaNV;

-- [LỖI 50081 - INSERT] Thêm chi nhánh mới gắn quản lý NV05 đang ở trạng thái TamNghi
BEGIN TRY
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua, MaQuanLy, NgayBoNhiem)
    VALUES ('CN99', N'CN Thử Nghiệm', N'TP.HCM', 'DangMoBan', '07:00:00', '22:00:00', 'NV05', '2026-03-01');
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50081 - UPDATE] Bổ nhiệm nhân viên NV05 đang ở trạng thái TamNghi làm quản lý CN01
BEGIN TRY
    UPDATE dbo.ChiNhanh
    SET MaQuanLy = 'NV05', NgayBoNhiem = '2026-03-01'
    WHERE MaChiNhanh = 'CN01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- Tạo nhân viên thử NV99 (DangLam, thuộc CN02, vào làm 2025-01-01) để test 50082 & trường hợp đúng
INSERT INTO dbo.NguoiDung (MaNguoiDung, Username, Password, Ho, Ten)
VALUES ('NV99', 'nv_test_99', 'hashed_pw_99', N'Nguyễn Văn', N'Thử');
INSERT INTO dbo.NhanVien (MaNV, CCCD, NgayVaoLam, TrangThai, MaChiNhanh)
VALUES ('NV99', '079199009999', '2025-01-01', 'DangLam', 'CN02');

-- [LỖI 50082] Bổ nhiệm NV99 (thuộc CN02) làm quản lý cho CN01
BEGIN TRY
    UPDATE dbo.ChiNhanh
    SET MaQuanLy = 'NV99', NgayBoNhiem = '2025-06-01'
    WHERE MaChiNhanh = 'CN01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [LỖI 50083] Ngày bổ nhiệm (2023-01-01) < Ngày vào làm của NV01 (2024-01-10)
BEGIN TRY
    UPDATE dbo.ChiNhanh
    SET NgayBoNhiem = '2023-01-01'
    WHERE MaChiNhanh = 'CN01';
END TRY
BEGIN CATCH
    PRINT N'PASS (Bắt lỗi ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N'): ' + ERROR_MESSAGE();
END CATCH;

-- [ĐÚNG - INSERT] Thêm chi nhánh mới chưa bổ nhiệm quản lý (MaQuanLy = NULL)
INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua)
VALUES ('CN99', N'CN Thử Nghiệm', N'TP.HCM', 'DangMoBan', '07:00:00', '22:00:00');

-- [ĐÚNG - UPDATE] Bổ nhiệm NV99 (DangLam, thuộc CN02, vào làm 2025-01-01) làm quản lý CN02 từ 2025-06-01
UPDATE dbo.ChiNhanh
SET MaQuanLy = 'NV99', NgayBoNhiem = '2025-06-01'
WHERE MaChiNhanh = 'CN02';

SELECT MaChiNhanh, MaQuanLy, NgayBoNhiem FROM dbo.ChiNhanh WHERE MaChiNhanh IN ('CN02', 'CN99');

-- Khôi phục quản lý CN02 về NV02 và dọn dữ liệu thử nghiệm
UPDATE dbo.ChiNhanh SET MaQuanLy = 'NV02', NgayBoNhiem = '2025-04-01' WHERE MaChiNhanh = 'CN02';
DELETE FROM dbo.ChiNhanh  WHERE MaChiNhanh = 'CN99';
DELETE FROM dbo.NhanVien  WHERE MaNV = 'NV99';
DELETE FROM dbo.NguoiDung WHERE MaNguoiDung = 'NV99';
GO