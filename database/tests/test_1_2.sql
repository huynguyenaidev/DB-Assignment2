USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- BƯỚC 1: SINH DỮ LIỆU BENCHMARK QUY MÔ LỚN

-- 1.1 Sinh 2.000 NguoiDung & KhachHang
WITH
    E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    Nums(n) AS (SELECT TOP (2000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM E4)
INSERT INTO NguoiDung (MaNguoiDung, Username, Password, Ho, Ten, NgaySinh, GioiTinh)
SELECT
    'BM_KH' + RIGHT('0000' + CAST(n AS VARCHAR(10)), 4),
    'bm_kh_' + RIGHT('0000' + CAST(n AS VARCHAR(10)), 4),
    'bm_hashed_pw',
    N'Khách hàng',
    N'BM ' + CAST(n AS NVARCHAR(10)),
    '2000-01-01',
    CASE WHEN n % 2 = 0 THEN N'Nam' ELSE N'Nữ' END
FROM Nums;

WITH
    E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    Nums(n) AS (SELECT TOP (2000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM E4)
INSERT INTO KhachHang (MaKH, Email, DiemThuong, DiemTichLuy)
SELECT
    'BM_KH' + RIGHT('0000' + CAST(n AS VARCHAR(10)), 4),
    'bm_kh' + RIGHT('0000' + CAST(n AS VARCHAR(10)), 4) + '@benchmark.local',
    100,
    200
FROM Nums;
GO

-- 1.2 Sinh 80.000 DonHang
WITH
    E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    E6(N) AS (SELECT 1 FROM E4 a CROSS JOIN E2 b),
    Nums(n) AS (SELECT TOP (80000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM E6),
    DataGen AS (
        SELECT n, n + (n - 1) / 2000 AS m
        FROM Nums
    )
INSERT INTO DonHang (
    MaDonHang, ThoiGianDat, KenhDatHang, PTThanhToan,
    TrangThaiDon, TrangThaiThanhToan, DiaChiNhan,
    DiemThuongNhanDuoc, DiemTichLuyNhanDuoc, TongTien,
    MaKH, MaNV, MaChiNhanh
)
SELECT
    'BM_DH' + RIGHT('000000' + CAST(n AS VARCHAR(10)), 6),
    DATEADD(MINUTE, -(n * 15), CAST('2026-12-06 23:00:00' AS DATETIME2(0))),
    CASE WHEN m % 5 = 0 THEN 'TaiQuay'
         WHEN m % 2 = 0 THEN 'UngDung'
         ELSE 'TaiQuay' END,
    CASE m % 3 WHEN 0 THEN 'TienMat' WHEN 1 THEN 'ChuyenKhoan' ELSE 'ViDienTu' END,
    'DangChon',
    'ChuaThanhToan',
    NULL,
    CASE WHEN m % 5 = 0 THEN 0 ELSE 7 END,
    CASE WHEN m % 5 = 0 THEN 0 ELSE 7 END,
    70000,
    CASE WHEN m % 5 = 0 THEN NULL
         ELSE 'BM_KH' + RIGHT('0000' + CAST(((n - 1) % 2000) + 1 AS VARCHAR(10)), 4) END,
    'NV01',
    CASE m % 3 WHEN 0 THEN 'CN01' WHEN 1 THEN 'CN02' ELSE 'CN03' END
FROM DataGen;
GO

-- 1.3 Sinh 160.000 DongDonHang
WITH
    E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    E6(N) AS (SELECT 1 FROM E4 a CROSS JOIN E2 b),
    Nums(n) AS (SELECT TOP (80000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM E6)
INSERT INTO DongDonHang (MaDonHang, STTDong, SoLuong, DonGia, GhiChu, MaSanPham, size)
SELECT
    'BM_DH' + RIGHT('000000' + CAST(n AS VARCHAR(10)), 6),
    1,
    1 + (n % 3),
    35000,
    N'Ít đá',
    CASE
        WHEN n <= 50 THEN 'SP08'
        ELSE CASE n % 6
            WHEN 0 THEN 'SP01'
            WHEN 1 THEN 'SP01'
            WHEN 2 THEN 'SP01'
            WHEN 3 THEN 'SP02'
            WHEN 4 THEN 'SP03'
            ELSE 'SP04'
        END
    END,
    CASE
        WHEN n <= 50 THEN 'M'
        ELSE CASE n % 6
            WHEN 0 THEN 'S'
            WHEN 1 THEN 'M'
            WHEN 2 THEN 'L'
            WHEN 3 THEN 'M'
            WHEN 4 THEN 'M'
            ELSE 'Standard'
        END
    END
FROM Nums
UNION ALL
SELECT
    'BM_DH' + RIGHT('000000' + CAST(n AS VARCHAR(10)), 6),
    2,
    1,
    35000,
    N'Bình thường',
    CASE n % 4
        WHEN 0 THEN 'SP05'
        WHEN 1 THEN 'CB01'
        WHEN 2 THEN 'CB02'
        ELSE 'CB03'
    END,
    'Standard'
FROM Nums;
GO

-- Cập nhật trạng thái cuối cho 80.000 DonHang benchmark
UPDATE DonHang
SET
    TrangThaiDon = CASE
        WHEN (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) + (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) - 1) / 2000) % 20 = 0 THEN 'DangPhaChe'
        WHEN (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) + (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) - 1) / 2000) % 40 = 1 THEN 'DangChon'
        ELSE 'HoanThanh'
    END,
    TrangThaiThanhToan = CASE
        WHEN (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) + (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) - 1) / 2000) % 20 = 0
          OR (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) + (TRY_CAST(RIGHT(MaDonHang, 6) AS INT) - 1) / 2000) % 40 = 1 THEN 'ChuaThanhToan'
        ELSE 'DaThanhToan'
    END
WHERE MaDonHang LIKE 'BM[_]DH%';
GO

-- 1.4 Sinh 100.000 VoucherCaNhan
;WITH
    E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    E6(N) AS (SELECT 1 FROM E4 a CROSS JOIN E2 b),
    Nums(n) AS (SELECT TOP (100000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM E6),
    DataGen AS (
        SELECT
            n,
            n + (n - 1) / 2000 AS m,
            DATEADD(DAY, -(((n + (n - 1) / 2000) * 17) % 300), CAST('2026-12-01' AS DATE)) AS NgayNhanVal
        FROM Nums
    )
INSERT INTO VoucherCaNhan (
    MaVoucher, ID, NgayNhan, HanSuDung, TrangThai,
    MaNguoiSoHuu, MaDonHang, SoTienThucGiam
)
SELECT
    CASE m % 4
        WHEN 0 THEN 'VC_GIAM20K'
        WHEN 1 THEN 'VC_GIAM25PCT'
        WHEN 2 THEN 'VC_GIAM50K'
        ELSE 'VC_TANG_KM01'
    END,
    100000 + n,
    NgayNhanVal,
    DATEADD(DAY, 30 + ((m * 29) % 240), NgayNhanVal),
    CASE
        WHEN m % 5 = 0 THEN 'DaSuDung'
        WHEN m % 5 = 1 THEN 'HetHan'
        ELSE 'ChuaSuDung'
    END,
    'BM_KH' + RIGHT('0000' + CAST(((n - 1) % 2000) + 1 AS VARCHAR(10)), 4),
    CASE
        WHEN m % 5 = 0 THEN 'BM_DH' + RIGHT('000000' + CAST(((n - 1) % 80000) + 1 AS VARCHAR(10)), 6)
        ELSE NULL
    END,
    CASE WHEN m % 5 = 0 THEN 20000 ELSE 0 END
FROM DataGen;
GO

-- BƯỚC 2: ĐO HIỆU NĂNG TRƯỚC KHI ĐÁNH CHỈ MỤC
DROP INDEX IF EXISTS IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD ON VoucherCaNhan;
DROP INDEX IF EXISTS IX_DongDonHang_SanPham                    ON DongDonHang;
DROP INDEX IF EXISTS IX_DonHang_MaKH_ThoiGianDat               ON DonHang;
GO

UPDATE STATISTICS VoucherCaNhan WITH FULLSCAN;
UPDATE STATISTICS DongDonHang   WITH FULLSCAN;
UPDATE STATISTICS DonHang       WITH FULLSCAN;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 1: Ví Voucher khả dụng của khách hàng   ===';
SELECT
    MaVoucher, ID, NgayNhan, HanSuDung, MaDonHang, SoTienThucGiam
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = 'BM_KH0001'
  AND TrangThai = 'ChuaSuDung'
  AND HanSuDung >= '2026-12-07'
ORDER BY HanSuDung ASC;
GO

PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 2A: Kiểm tra trước khi Xóa sản phẩm ===';
SELECT CASE
    WHEN EXISTS (
        SELECT 1
        FROM DongDonHang
        WHERE MaSanPham = 'SP07' AND size = 'Standard'
    ) THEN 1 ELSE 0
END AS DaPhatSinhTrongDonHang;
GO

PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 2B: Thống kê bán hàng theo 1 sản phẩm ===';
SELECT
    MaSanPham,
    size,
    COUNT(*)              AS SoDongDon,
    SUM(SoLuong)          AS TongSoLuongBan,
    SUM(SoLuong * DonGia) AS TongDoanhThu
FROM DongDonHang
WHERE MaSanPham = 'SP08' AND size = 'M'
GROUP BY MaSanPham, size;
GO

PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 3: Lịch sử / Theo dõi đơn của khách hàng ===';
SELECT TOP (20)
    MaDonHang, ThoiGianDat, MaChiNhanh,
    TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc
FROM DonHang
WHERE MaKH = 'BM_KH0001'
  AND MaKH IS NOT NULL
  AND ThoiGianDat >= '2026-01-01'
ORDER BY ThoiGianDat DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- BƯỚC 3: TẠO 3 CHỈ MỤC (TƯƠNG ĐƯƠNG FILE 03_create_index.sql)
CREATE NONCLUSTERED INDEX IX_VoucherCaNhan_NguoiSoHuu_TrangThai_HSD
ON VoucherCaNhan (MaNguoiSoHuu, TrangThai, HanSuDung)
INCLUDE (NgayNhan, MaDonHang, SoTienThucGiam);

CREATE NONCLUSTERED INDEX IX_DongDonHang_SanPham
ON DongDonHang (MaSanPham, size)
INCLUDE (SoLuong, DonGia);

CREATE NONCLUSTERED INDEX IX_DonHang_MaKH_ThoiGianDat
ON DonHang (MaKH, ThoiGianDat DESC)
INCLUDE (MaChiNhanh, TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc)
WHERE MaKH IS NOT NULL;
GO

-- BƯỚC 4: ĐO HIỆU NĂNG SAU KHI ĐÁNH CHỈ MỤC (NONCLUSTERED INDEX SEEK)
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

PRINT N'=== [SAU CHỈ MỤC] TEST 1: Ví Voucher khả dụng của khách hàng ===';
SELECT
    MaVoucher, ID, NgayNhan, HanSuDung, MaDonHang, SoTienThucGiam
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = 'BM_KH0001'
  AND TrangThai = 'ChuaSuDung'
  AND HanSuDung >= '2026-12-07'
ORDER BY HanSuDung ASC;
GO

PRINT N'=== [SAU CHỈ MỤC] TEST 2A: Kiểm tra trước khi Xóa sản phẩm ===';
SELECT CASE
    WHEN EXISTS (
        SELECT 1
        FROM DongDonHang
        WHERE MaSanPham = 'SP07' AND size = 'Standard'
    ) THEN 1 ELSE 0
END AS DaPhatSinhTrongDonHang;
GO

PRINT N'=== [SAU CHỈ MỤC] TEST 2B: Thống kê bán hàng theo 1 sản phẩm ===';
SELECT
    MaSanPham,
    size,
    COUNT(*)              AS SoDongDon,
    SUM(SoLuong)          AS TongSoLuongBan,
    SUM(SoLuong * DonGia) AS TongDoanhThu
FROM DongDonHang
WHERE MaSanPham = 'SP08' AND size = 'M'
GROUP BY MaSanPham, size;
GO

PRINT N'=== [SAU CHỈ MỤC] TEST 3: Lịch sử / Theo dõi đơn của khách hàng ===';
SELECT TOP (20)
    MaDonHang, ThoiGianDat, MaChiNhanh,
    TrangThaiDon, TrangThaiThanhToan, TongTien, DiemThuongNhanDuoc
FROM DonHang
WHERE MaKH = 'BM_KH0001'
  AND MaKH IS NOT NULL
  AND ThoiGianDat >= '2026-01-01'
ORDER BY ThoiGianDat DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- BƯỚC 5: DỌN DẸP DỮ LIỆU BENCHMARK

UPDATE DonHang
SET TrangThaiDon = 'DangChon', TrangThaiThanhToan = 'ChuaThanhToan'
WHERE MaDonHang LIKE 'BM[_]DH%';

DELETE FROM VoucherCaNhan WHERE ID >= 100001;
DELETE FROM DongDonHang   WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM DonHang       WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM KhachHang     WHERE MaKH LIKE 'BM[_]KH%';
DELETE FROM NguoiDung     WHERE MaNguoiDung LIKE 'BM[_]KH%';
GO