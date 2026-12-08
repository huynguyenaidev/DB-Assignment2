-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 1.2 (DEMO): MINH HỌA HIỆU QUẢ TRUY VẤN TRƯỚC VÀ SAU KHI ĐÁNH CHỈ MỤC
-- ============================================================================
-- HƯỚNG DẪN SỬ DỤNG TRONG SSMS / AZURE DATA STUDIO / VS CODE MSSQL:
--   1. Đảm bảo đã chạy 01_create_table.sql và 02_seed_data.sql trước.
--   2. Bật "Include Actual Execution Plan" (SSMS: Ctrl + M) để xem kế hoạch
--      thực thi chuyển từ Clustered Index Scan -> Index Seek (NonClustered).
--   3. Có thể chạy toàn bộ file 1 lần (F5) để xem bảng so sánh trong tab
--      Messages (STATISTICS IO & TIME) và Execution Plan; bước cuối tự động
--      dọn sạch dữ liệu benchmark (tiền tố BM_) nhưng GIỮ NGUYÊN 3 chỉ mục.
--   4. Hoặc bôi đen chạy từng BƯỚC (1 -> 2 -> 3 -> 4 -> 5) để chụp ảnh báo cáo.
-- ============================================================================

USE AssignmentDB;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Kiểm tra dữ liệu nền từ 02_seed_data.sql
IF NOT EXISTS (SELECT 1 FROM ChiNhanh WHERE MaChiNhanh = 'CN01')
   OR NOT EXISTS (SELECT 1 FROM NhanVien WHERE MaNV = 'NV01')
   OR NOT EXISTS (SELECT 1 FROM SanPham WHERE MaSanPham = 'SP08' AND size = 'M')
   OR NOT EXISTS (SELECT 1 FROM Voucher WHERE MaVoucher = 'VC_GIAM20K')
BEGIN
    RAISERROR(N'Vui lòng chạy 01_create_table.sql và 02_seed_data.sql trước khi chạy test_1_2.sql!', 16, 1);
    RETURN;
END
GO

-- ============================================================================
-- BƯỚC 1: SINH DỮ LIỆU BENCHMARK QUY MÔ LỚN (344.000 DÒNG, TIỀN TỐ BM_)
--   - 2.000 Người dùng & 2.000 Khách hàng (BM_KH0001 .. BM_KH2000)
--   - 80.000 Đơn hàng (BM_DH000001 .. BM_DH080000; 20% khách vãng lai MaKH NULL)
--   - 160.000 Dòng đơn hàng (riêng SP07/Standard = 0 dòng, SP08/M = 50 dòng)
--   - 100.000 Voucher cá nhân (ID từ 100001 .. 200000, mỗi KH 50 voucher)
-- ============================================================================
PRINT N'>>> [BƯỚC 1] Đang dọn dữ liệu BM_ cũ (nếu có) và sinh dữ liệu benchmark...';

-- Đưa các đơn BM_DH* về DangChon trước khi xóa để tương thích cả khi đã bật Trigger 2.2.b
UPDATE DonHang
SET TrangThaiDon = 'DangChon', TrangThaiThanhToan = 'ChuaThanhToan'
WHERE MaDonHang LIKE 'BM[_]DH%';

DELETE FROM VoucherCaNhan WHERE ID >= 100001;
DELETE FROM DongDonHang   WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM DonHang       WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM KhachHang     WHERE MaKH LIKE 'BM[_]KH%';
DELETE FROM NguoiDung     WHERE MaNguoiDung LIKE 'BM[_]KH%';
GO

-- 1.1 Sinh 2.000 NguoiDung & KhachHang
;WITH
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

;WITH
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

-- 1.2 Sinh 80.000 DonHang (tạo trạng thái DangChon trước để tương thích cả khi có Trigger 2.2)
--     Dùng m = n + (n - 1) / 2000 để phân bố đều trạng thái/kênh/vãng lai cho từng khách hàng
;WITH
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

-- 1.3 Sinh 160.000 DongDonHang (2 dòng cho mỗi đơn BM_DH*)
--     Lưu ý: SP07/Standard có 0 dòng (test sp_DeleteSanPham),
--            SP08/M chỉ có 50 dòng (test thống kê doanh số 1 món cụ thể).
;WITH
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

-- 1.4 Sinh 100.000 VoucherCaNhan (ID = 100001 .. 200000)
--     Mỗi BM_KH* có 50 voucher phân bố đủ 3 trạng thái (30 ChuaSuDung, 10 HetHan, 10 DaSuDung)
--     và nhiều hạn sử dụng khác nhau để TEST 1 trả về kết quả thực tế (~15-20 dòng)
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

PRINT N'>>> Hoàn tất sinh dữ liệu benchmark:';
SELECT 'VoucherCaNhan' AS TenBang, COUNT(*) AS TongSoDong FROM VoucherCaNhan
UNION ALL
SELECT 'DongDonHang',              COUNT(*)              FROM DongDonHang
UNION ALL
SELECT 'DonHang',                  COUNT(*)              FROM DonHang;
GO

-- ============================================================================
-- BƯỚC 2: ĐO HIỆU NĂNG TRƯỚC KHI ĐÁNH CHỈ MỤC (CLUSTERED INDEX SCAN)
-- ============================================================================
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

PRINT N'====================================================================';
PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 1: Ví Voucher khả dụng của khách hàng   ===';
PRINT N'====================================================================';
SELECT
    MaVoucher, ID, NgayNhan, HanSuDung, MaDonHang, SoTienThucGiam
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = 'BM_KH0001'
  AND TrangThai = 'ChuaSuDung'
  AND HanSuDung >= '2026-12-07'
ORDER BY HanSuDung ASC;
GO

PRINT N'====================================================================';
PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 2A: Kiểm tra trước khi Xóa sản phẩm     ===';
PRINT N'====================================================================';
SELECT CASE
    WHEN EXISTS (
        SELECT 1
        FROM DongDonHang
        WHERE MaSanPham = 'SP07' AND size = 'Standard'
    ) THEN 1 ELSE 0
END AS DaPhatSinhTrongDonHang;
GO

PRINT N'====================================================================';
PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 2B: Thống kê bán hàng theo 1 sản phẩm   ===';
PRINT N'====================================================================';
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

PRINT N'====================================================================';
PRINT N'=== [TRƯỚC CHỈ MỤC] TEST 3: Lịch sử / Theo dõi đơn của khách hàng===';
PRINT N'====================================================================';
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

-- ============================================================================
-- BƯỚC 3: TẠO 3 CHỈ MỤC (TƯƠNG ĐƯƠNG FILE 03_create_index.sql)
-- ============================================================================
PRINT N'>>> [BƯỚC 3] Đang tạo 3 chỉ mục Nonclustered...';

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

-- ============================================================================
-- BƯỚC 4: ĐO HIỆU NĂNG SAU KHI ĐÁNH CHỈ MỤC (NONCLUSTERED INDEX SEEK)
-- ============================================================================
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

PRINT N'====================================================================';
PRINT N'=== [SAU CHỈ MỤC] TEST 1: Ví Voucher khả dụng của khách hàng     ===';
PRINT N'====================================================================';
SELECT
    MaVoucher, ID, NgayNhan, HanSuDung, MaDonHang, SoTienThucGiam
FROM VoucherCaNhan
WHERE MaNguoiSoHuu = 'BM_KH0001'
  AND TrangThai = 'ChuaSuDung'
  AND HanSuDung >= '2026-12-07'
ORDER BY HanSuDung ASC;
GO

PRINT N'====================================================================';
PRINT N'=== [SAU CHỈ MỤC] TEST 2A: Kiểm tra trước khi Xóa sản phẩm       ===';
PRINT N'====================================================================';
SELECT CASE
    WHEN EXISTS (
        SELECT 1
        FROM DongDonHang
        WHERE MaSanPham = 'SP07' AND size = 'Standard'
    ) THEN 1 ELSE 0
END AS DaPhatSinhTrongDonHang;
GO

PRINT N'====================================================================';
PRINT N'=== [SAU CHỈ MỤC] TEST 2B: Thống kê bán hàng theo 1 sản phẩm     ===';
PRINT N'====================================================================';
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

PRINT N'====================================================================';
PRINT N'=== [SAU CHỈ MỤC] TEST 3: Lịch sử / Theo dõi đơn của khách hàng  ===';
PRINT N'====================================================================';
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

-- ============================================================================
-- BƯỚC 5: DỌN DẸP DỮ LIỆU BENCHMARK (TRẢ LẠI DỮ LIỆU MẪU GỌN CỦA 02_seed_data.sql)
-- Lưu ý: Giữ nguyên 3 chỉ mục đã tạo trong AssignmentDB.
-- ============================================================================
PRINT N'>>> [BƯỚC 5] Đang dọn dữ liệu BM_ để khôi phục dữ liệu mẫu chuẩn...';

-- Đưa các đơn BM_DH* về DangChon trước khi xóa để tương thích cả khi đã bật Trigger 2.2.b
UPDATE DonHang
SET TrangThaiDon = 'DangChon', TrangThaiThanhToan = 'ChuaThanhToan'
WHERE MaDonHang LIKE 'BM[_]DH%';

DELETE FROM VoucherCaNhan WHERE ID >= 100001;
DELETE FROM DongDonHang   WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM DonHang       WHERE MaDonHang LIKE 'BM[_]DH%';
DELETE FROM KhachHang     WHERE MaKH LIKE 'BM[_]KH%';
DELETE FROM NguoiDung     WHERE MaNguoiDung LIKE 'BM[_]KH%';
GO

PRINT N'>>> Hoàn tất dọn dẹp. Số dòng hiện tại (khớp 02_seed_data.sql):';
SELECT 'VoucherCaNhan' AS TenBang, COUNT(*) AS TongSoDong FROM VoucherCaNhan
UNION ALL
SELECT 'DongDonHang',              COUNT(*)              FROM DongDonHang
UNION ALL
SELECT 'DonHang',                  COUNT(*)              FROM DonHang;
GO
