USE AssignmentDB;
GO

-- Optional SQL extension used by the nearest-shop demo.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TimChiNhanhGanNhat
    @ViDo                  FLOAT,
    @KinhDo                 FLOAT,
    @BanKinhMet             FLOAT,
    @MaSanPham              VARCHAR(20) = NULL,
    @Size                   VARCHAR(20) = NULL,
    @ChiDangMoBan           BIT = 1,
    @HienChiNhanhBiLoai     BIT = 0,
    @SoChiNhanhBiLoai       INT = NULL OUTPUT,
    @ChiDangMoCua           BIT = 0,
    @GioThamChieu           TIME(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaSanPham = NULLIF(LTRIM(RTRIM(@MaSanPham)), '');
    SET @Size = NULLIF(LTRIM(RTRIM(@Size)), '');

    IF @ViDo IS NULL OR @ViDo < -90 OR @ViDo > 90
       OR @KinhDo IS NULL OR @KinhDo < -180 OR @KinhDo > 180
    BEGIN
        THROW 50101, N'Vĩ độ hoặc kinh độ không hợp lệ.', 1;
    END

    IF @BanKinhMet IS NULL OR @BanKinhMet <= 0 OR @BanKinhMet > 30000
    BEGIN
        THROW 50102, N'Bán kính phải lớn hơn 0 và không vượt quá 30000 mét.', 1;
    END

    IF (@MaSanPham IS NULL AND @Size IS NOT NULL)
       OR (@MaSanPham IS NOT NULL AND @Size IS NULL)
    BEGIN
        THROW 50103, N'Mã sản phẩm và kích cỡ phải cùng có giá trị hoặc cùng là NULL.', 1;
    END

    IF @ChiDangMoBan IS NULL OR @HienChiNhanhBiLoai IS NULL OR @ChiDangMoCua IS NULL
    BEGIN
        THROW 50104, N'Các tham số trạng thái phải có giá trị 0 hoặc 1.', 1;
    END

    IF @MaSanPham IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM dbo.SanPham
        WHERE MaSanPham = @MaSanPham
          AND size = @Size
    )
    BEGIN
        THROW 50105, N'Sản phẩm hoặc kích cỡ không tồn tại.', 1;
    END

    DECLARE @GioKiemTra TIME(0) = COALESCE(
        @GioThamChieu,
        CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'SE Asia Standard Time' AS TIME(0))
    );

    DECLARE @ViTriTimKiem GEOGRAPHY = geography::Point(@ViDo, @KinhDo, 4326);

    CREATE TABLE #ChiNhanhTrongBanKinh (
        MaChiNhanh  VARCHAR(20)    NOT NULL,
        TenChiNhanh NVARCHAR(150)  NOT NULL,
        DiaChi      NVARCHAR(255)  NOT NULL,
        TrangThai   VARCHAR(20)    NOT NULL,
        GioMoCua    VARCHAR(5)     NOT NULL,
        GioDongCua  VARCHAR(5)     NOT NULL,
        GioMoCuaRaw TIME(0)        NOT NULL,
        GioDongCuaRaw TIME(0)      NOT NULL,
        KinhDo      FLOAT          NOT NULL,
        ViDo        FLOAT          NOT NULL,
        SDT         VARCHAR(15)    NULL,
        KhoangCachMet FLOAT        NOT NULL
    );

    INSERT INTO #ChiNhanhTrongBanKinh (
        MaChiNhanh,
        TenChiNhanh,
        DiaChi,
        TrangThai,
        GioMoCua,
        GioDongCua,
        GioMoCuaRaw,
        GioDongCuaRaw,
        KinhDo,
        ViDo,
        SDT,
        KhoangCachMet
    )
    SELECT
        cn.MaChiNhanh,
        cn.TenChiNhanh,
        cn.DiaChi,
        cn.TrangThai,
        LEFT(CONVERT(VARCHAR(8), cn.GioMoCua, 108), 5),
        LEFT(CONVERT(VARCHAR(8), cn.GioDongCua, 108), 5),
        cn.GioMoCua,
        cn.GioDongCua,
        cn.ViTri.Long,
        cn.ViTri.Lat,
        sdt.SDT,
        cn.ViTri.STDistance(@ViTriTimKiem)
    FROM dbo.ChiNhanh AS cn
    OUTER APPLY (
        SELECT TOP (1) cn_sdt.SDT
        FROM dbo.ChiNhanh_SDT AS cn_sdt
        WHERE cn_sdt.MaChiNhanh = cn.MaChiNhanh
        ORDER BY cn_sdt.SDT
    ) AS sdt
    WHERE cn.ViTri IS NOT NULL
      AND cn.ViTri.STDistance(@ViTriTimKiem) <= @BanKinhMet;

    CREATE TABLE #KetQua (
        MaChiNhanh   VARCHAR(20)    NOT NULL,
        TenChiNhanh  NVARCHAR(150)  NOT NULL,
        DiaChi       NVARCHAR(255)  NOT NULL,
        TrangThai    VARCHAR(20)    NOT NULL,
        GioMoCua     VARCHAR(5)     NOT NULL,
        GioDongCua   VARCHAR(5)     NOT NULL,
        KinhDo       FLOAT          NOT NULL,
        ViDo         FLOAT          NOT NULL,
        SDT          VARCHAR(15)    NULL,
        TrangThaiMon VARCHAR(20)    NULL,
        KhoangCachMet FLOAT         NOT NULL,
        LyDoLoai     VARCHAR(20)    NULL
    );

    IF @MaSanPham IS NULL
    BEGIN
        INSERT INTO #KetQua (
            MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua,
            KinhDo, ViDo, SDT, TrangThaiMon, KhoangCachMet, LyDoLoai
        )
        SELECT
            cn.MaChiNhanh,
            cn.TenChiNhanh,
            cn.DiaChi,
            cn.TrangThai,
            cn.GioMoCua,
            cn.GioDongCua,
            cn.KinhDo,
            cn.ViDo,
            cn.SDT,
            NULL,
            cn.KhoangCachMet,
            CASE
                WHEN @ChiDangMoBan = 1 AND cn.TrangThai <> 'DangMoBan'
                    THEN cn.TrangThai
                WHEN @ChiDangMoCua = 1
                     AND NOT (
                         (cn.GioMoCuaRaw <= cn.GioDongCuaRaw
                          AND @GioKiemTra >= cn.GioMoCuaRaw
                          AND @GioKiemTra <= cn.GioDongCuaRaw)
                         OR
                         (cn.GioMoCuaRaw > cn.GioDongCuaRaw
                          AND (@GioKiemTra >= cn.GioMoCuaRaw
                               OR @GioKiemTra <= cn.GioDongCuaRaw))
                     )
                    THEN 'NgoaiGioMoCua'
                ELSE NULL
            END
        FROM #ChiNhanhTrongBanKinh AS cn;
    END
    ELSE
    BEGIN
        INSERT INTO #KetQua (
            MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua,
            KinhDo, ViDo, SDT, TrangThaiMon, KhoangCachMet, LyDoLoai
        )
        SELECT
            cn.MaChiNhanh,
            cn.TenChiNhanh,
            cn.DiaChi,
            cn.TrangThai,
            cn.GioMoCua,
            cn.GioDongCua,
            cn.KinhDo,
            cn.ViDo,
            cn.SDT,
            ISNULL(menu.TrangThai, 'KhongBan'),
            cn.KhoangCachMet,
            CASE
                WHEN @ChiDangMoBan = 1 AND cn.TrangThai <> 'DangMoBan'
                    THEN cn.TrangThai
                WHEN @ChiDangMoCua = 1
                     AND NOT (
                         (cn.GioMoCuaRaw <= cn.GioDongCuaRaw
                          AND @GioKiemTra >= cn.GioMoCuaRaw
                          AND @GioKiemTra <= cn.GioDongCuaRaw)
                         OR
                         (cn.GioMoCuaRaw > cn.GioDongCuaRaw
                          AND (@GioKiemTra >= cn.GioMoCuaRaw
                               OR @GioKiemTra <= cn.GioDongCuaRaw))
                     )
                    THEN 'NgoaiGioMoCua'
                WHEN menu.TrangThai IS NULL
                    THEN 'KhongBan'
                WHEN menu.TrangThai <> 'ConMon'
                    THEN menu.TrangThai
                ELSE NULL
            END
        FROM #ChiNhanhTrongBanKinh AS cn
        LEFT JOIN dbo.ChiNhanhBaoGomSP AS menu
            ON menu.MaChiNhanh = cn.MaChiNhanh
           AND menu.MaSanPham = @MaSanPham
           AND menu.size = @Size;
    END

    SELECT @SoChiNhanhBiLoai = COUNT(*)
    FROM #KetQua
    WHERE LyDoLoai IS NOT NULL;

    SELECT
        MaChiNhanh,
        TenChiNhanh,
        DiaChi,
        TrangThai,
        GioMoCua,
        GioDongCua,
        KinhDo,
        ViDo,
        SDT,
        TrangThaiMon,
        KhoangCachMet,
        LyDoLoai
    FROM #KetQua
    WHERE LyDoLoai IS NULL OR @HienChiNhanhBiLoai = 1
    ORDER BY
        CASE WHEN LyDoLoai IS NULL THEN 0 ELSE 1 END,
        KhoangCachMet,
        MaChiNhanh;
END
GO
