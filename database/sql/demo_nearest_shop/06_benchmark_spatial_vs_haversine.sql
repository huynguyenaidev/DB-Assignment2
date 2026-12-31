USE AssignmentDB;
GO

-- =====================================================================
-- Script đối chứng & benchmark: Haversine vs Spatial vs Spatial Index
-- Phục vụ mục 5.4 (lý thuyết) và mục 5.6 (đo kiểm thực nghiệm).
--
-- Lưu ý khi chạy trên SSMS / Azure Data Studio:
--   1. Bật "Include Actual Execution Plan" (Ctrl + M) để xem kế hoạch thực thi.
--   2. Script tạo bảng riêng dbo.ChiNhanhBenchmark để KHÔNG ảnh hưởng dbo.ChiNhanh.
--   3. Xem tab Messages để ghi nhận CPU time, elapsed time và logical reads.
-- =====================================================================

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
GO

-- 1. Tạo bảng benchmark riêng (200.000 điểm chi nhánh giả lập)
--    Nếu bảng cũ tồn tại với số dòng khác 200.000 thì tự động tạo lại.
DECLARE @TargetRows INT = 200000;
IF OBJECT_ID(N'dbo.ChiNhanhBenchmark', N'U') IS NOT NULL
BEGIN
    DECLARE @CurrentRows BIGINT;
    SELECT @CurrentRows = SUM(row_count)
    FROM sys.dm_db_partition_stats
    WHERE object_id = OBJECT_ID(N'dbo.ChiNhanhBenchmark')
      AND index_id IN (0, 1);

    IF ISNULL(@CurrentRows, 0) <> @TargetRows
        DROP TABLE dbo.ChiNhanhBenchmark;
END
GO

IF OBJECT_ID(N'dbo.ChiNhanhBenchmark', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChiNhanhBenchmark (
        MaChiNhanh INT            NOT NULL,
        TenChiNhanh NVARCHAR(100) NOT NULL,
        ViDo       FLOAT          NOT NULL,
        KinhDo     FLOAT          NOT NULL,
        ViTri      GEOGRAPHY      NOT NULL,
        CONSTRAINT PK_ChiNhanhBenchmark PRIMARY KEY CLUSTERED (MaChiNhanh)
    );
END
GO

-- 2. Sinh dữ liệu mẫu tất định (deterministic) nếu bảng đang rỗng
--    Phân bố 200.000 điểm trải rộng quanh Việt Nam:
--    ViDo in [8.5, 22.5], KinhDo in [102.5, 109.5]
IF NOT EXISTS (SELECT 1 FROM dbo.ChiNhanhBenchmark)
BEGIN
    DECLARE @SoLuong INT = 200000;

    ;WITH
        E1(N) AS (SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1
                  UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1),
        E2(N) AS (SELECT 1 FROM E1 AS a CROSS JOIN E1 AS b),          -- 100
        E4(N) AS (SELECT 1 FROM E2 AS a CROSS JOIN E2 AS b),          -- 10.000
        E6(N) AS (SELECT 1 FROM E4 AS a CROSS JOIN E2 AS b),          -- 1.000.000
        Nums(n) AS (
            SELECT TOP (@SoLuong) ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
            FROM E6
        ),
        Coords AS (
            SELECT
                n,
                -- Hàm băm số nguyên tất định -> giá trị trong [0, 1)
                CAST((CAST(n AS BIGINT) * 48271) % 2147483647 AS FLOAT) / 2147483647.0 AS r1,
                CAST((CAST(n AS BIGINT) * 69621 + 1234567) % 2147483647 AS FLOAT) / 2147483647.0 AS r2
            FROM Nums
        )
    INSERT INTO dbo.ChiNhanhBenchmark (MaChiNhanh, TenChiNhanh, ViDo, KinhDo, ViTri)
    SELECT
        n,
        CONCAT(N'Chi nhánh giả lập #', n),
        8.5 + (r1 * 14.0),
        102.5 + (r2 * 7.0),
        geography::Point(8.5 + (r1 * 14.0), 102.5 + (r2 * 7.0), 4326)
    FROM Coords;

    -- Đảm bảo tâm tìm kiếm (khu vực TP.HCM) có điểm gần để kiểm chứng kết quả
    UPDATE dbo.ChiNhanhBenchmark
    SET ViDo = 10.772109,
        KinhDo = 106.657891,
        ViTri = geography::Point(10.772109, 106.657891, 4326)
    WHERE MaChiNhanh = 1;
END
GO

-- 3. Tạo Spatial Index trên cột ViTri
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.ChiNhanhBenchmark')
      AND name = N'SIX_ChiNhanhBenchmark_ViTri'
)
BEGIN
    CREATE SPATIAL INDEX SIX_ChiNhanhBenchmark_ViTri
        ON dbo.ChiNhanhBenchmark (ViTri)
        USING GEOGRAPHY_AUTO_GRID
        WITH (CELLS_PER_OBJECT = 16);
END
GO

UPDATE STATISTICS dbo.ChiNhanhBenchmark WITH FULLSCAN;
GO

-- =====================================================================
-- 4. Bắt đầu đo kiểm cùng 1 vị trí tâm và bán kính R = 10.000 m (10 km)
-- =====================================================================
DECLARE @UserLat FLOAT = 10.772109;
DECLARE @UserLng FLOAT = 106.657891;
DECLARE @BanKinhMet FLOAT = 10000.0;
DECLARE @EarthRadiusMet FLOAT = 6371000.0;
DECLARE @ViTriTimKiem GEOGRAPHY = geography::Point(@UserLat, @UserLng, 4326);

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

PRINT N'--- [A] Traditional: Haversine trên (ViDo, KinhDo) ---';
SELECT
    b.MaChiNhanh,
    b.TenChiNhanh,
    h.KhoangCachMet
FROM dbo.ChiNhanhBenchmark AS b
CROSS APPLY (
    SELECT
        RADIANS(@UserLat) AS lat1,
        RADIANS(b.ViDo) AS lat2,
        RADIANS(b.ViDo - @UserLat) AS dLat,
        RADIANS(b.KinhDo - @UserLng) AS dLng
) AS r
CROSS APPLY (
    SELECT
        CASE
            WHEN raw_a < 0.0 THEN 0.0
            WHEN raw_a > 1.0 THEN 1.0
            ELSE raw_a
        END AS a
    FROM (
        SELECT
            POWER(SIN(r.dLat / 2.0), 2)
            + COS(r.lat1) * COS(r.lat2) * POWER(SIN(r.dLng / 2.0), 2) AS raw_a
    ) AS s
) AS calc
CROSS APPLY (
    SELECT @EarthRadiusMet * (2.0 * ATN2(SQRT(calc.a), SQRT(1.0 - calc.a))) AS KhoangCachMet
) AS h
WHERE h.KhoangCachMet <= @BanKinhMet
ORDER BY h.KhoangCachMet ASC, b.MaChiNhanh ASC
OPTION (MAXDOP 1);

PRINT N'--- [B] Spatial STDistance() KHÔNG dùng Spatial Index (ép Clustered Index Scan) ---';
SELECT
    b.MaChiNhanh,
    b.TenChiNhanh,
    b.ViTri.STDistance(@ViTriTimKiem) AS KhoangCachMet
FROM dbo.ChiNhanhBenchmark AS b WITH (INDEX(PK_ChiNhanhBenchmark))
WHERE b.ViTri.STDistance(@ViTriTimKiem) <= @BanKinhMet
ORDER BY KhoangCachMet ASC, b.MaChiNhanh ASC
OPTION (MAXDOP 1);

PRINT N'--- [C] Spatial STDistance() CÓ Spatial Index (ép SIX_ChiNhanhBenchmark_ViTri) ---';
SELECT
    b.MaChiNhanh,
    b.TenChiNhanh,
    b.ViTri.STDistance(@ViTriTimKiem) AS KhoangCachMet
FROM dbo.ChiNhanhBenchmark AS b WITH (INDEX(SIX_ChiNhanhBenchmark_ViTri))
WHERE b.ViTri.STDistance(@ViTriTimKiem) <= @BanKinhMet
ORDER BY KhoangCachMet ASC, b.MaChiNhanh ASC
OPTION (MAXDOP 1);

PRINT N'--- [D] Spatial Nearest Neighbor (k-NN: TOP 5 quán gần nhất) ---';
SELECT TOP (5)
    b.MaChiNhanh,
    b.TenChiNhanh,
    b.ViTri.STDistance(@ViTriTimKiem) AS KhoangCachMet
FROM dbo.ChiNhanhBenchmark AS b
WHERE b.ViTri.STDistance(@ViTriTimKiem) IS NOT NULL
ORDER BY b.ViTri.STDistance(@ViTriTimKiem) ASC
OPTION (MAXDOP 1);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

DROP TABLE IF EXISTS dbo.ChiNhanhBenchmark;
GO
