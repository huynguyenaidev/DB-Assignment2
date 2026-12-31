USE AssignmentDB;
GO

SET NOCOUNT ON;
GO

DECLARE @KetQua TABLE (
    MaChiNhanh    VARCHAR(20),
    TenChiNhanh   NVARCHAR(150),
    DiaChi        NVARCHAR(255),
    TrangThai     VARCHAR(20),
    GioMoCua      VARCHAR(5),
    GioDongCua    VARCHAR(5),
    KinhDo        FLOAT,
    ViDo          FLOAT,
    SDT           VARCHAR(15),
    TrangThaiMon  VARCHAR(20),
    KhoangCachMet FLOAT,
    LyDoLoai      VARCHAR(20)
);

DECLARE @SoBiLoai INT;

-- 0. Kiểm tra đủ 8 chi nhánh demo (CN01..CN08) có ViTri hợp lệ, SRID 4326 và khớp KinhDo/ViDo.
IF (SELECT COUNT(*) FROM dbo.ChiNhanh WHERE MaChiNhanh IN ('CN01','CN02','CN03','CN04','CN05','CN06','CN07','CN08')) <> 8
    THROW 50200, N'Cần có đủ 8 chi nhánh demo (CN01..CN08) sau khi chạy 02_seed_spatial_locations.sql.', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.ChiNhanh
    WHERE MaChiNhanh IN ('CN01','CN02','CN03','CN04','CN05','CN06','CN07','CN08')
      AND (
            ViTri IS NULL
         OR ViTri.STSrid <> 4326
         OR KinhDo IS NULL
         OR ViDo IS NULL
         OR ABS(CONVERT(FLOAT, KinhDo) - ViTri.Long) > 0.000001
         OR ABS(CONVERT(FLOAT, ViDo) - ViTri.Lat) > 0.000001
      )
)
    THROW 50200, N'Tọa độ seed phải hợp lệ, dùng SRID 4326 và khớp giữa ViTri với KinhDo/ViDo.', 1;
PRINT N'PASS [00] Seed 8 chi nhánh (CN01..CN08) hợp lệ, SRID 4326.';

-- 1. Tọa độ trả về phải suy ra đúng trục từ ViTri; giờ mở/đóng định dạng HH:mm; ngoài bán kính không vào danh sách bị loại.
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 1000,
    @MaSanPham = NULL,
    @Size = NULL,
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua) <> 1 OR @SoBiLoai <> 0
    THROW 50201, N'Bán kính 1 km quanh CN01 phải chỉ trả CN01 và @SoChiNhanhBiLoai = 0.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM @KetQua
    WHERE MaChiNhanh = 'CN01'
      AND GioMoCua = '07:00'
      AND GioDongCua = '22:30'
      AND ABS(KinhDo - 106.657891) < 0.000001
      AND ABS(ViDo - 10.772109) < 0.000001
      AND KhoangCachMet < 0.01
      AND TrangThaiMon IS NULL
      AND LyDoLoai IS NULL
)
    THROW 50202, N'Không trả đúng tọa độ, giờ mở/đóng HH:mm, khoảng cách hoặc trạng thái món cho CN01.', 1;
PRINT N'PASS [01] Tọa độ, HH:mm và khoảng cách CN01 trong 1 km.';

DELETE FROM @KetQua;

-- 2. Lọc SP03/M trong 10 km quanh CN01 (gồm CN01, CN02, CN04, CN05, CN06, CN07, CN08; CN03 ở ~19.5 km nằm ngoài):
--    Phù hợp (4): CN05, CN02, CN07, CN08.
--    Bị loại (3): CN01 (TamHet), CN06 (KhongBan), CN04 (TamNgung).
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 10000,
    @MaSanPham = 'SP03',
    @Size = 'M',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF @SoBiLoai <> 3
   OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai IS NULL) <> 4
   OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai IS NOT NULL) <> 3
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN02' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN05' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN07' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN08' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND TrangThaiMon = 'TamHet' AND LyDoLoai = 'TamHet')
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN06' AND TrangThaiMon = 'KhongBan' AND LyDoLoai = 'KhongBan')
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN04' AND TrangThaiMon = 'KhongBan' AND LyDoLoai = 'TamNgung')
    THROW 50203, N'Kết quả lọc SP03/M trong 10 km, lý do loại hoặc @SoChiNhanhBiLoai không đúng.', 1;
PRINT N'PASS [02] Lọc SP03/M trong 10 km (4 phù hợp, 3 bị loại).';

DELETE FROM @KetQua;

-- 3. Khi @HienChiNhanhBiLoai = 0, procedure chỉ trả 4 kết quả phù hợp nhưng OUTPUT @SoChiNhanhBiLoai vẫn bằng 3.
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 10000,
    @MaSanPham = 'SP03',
    @Size = 'M',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 0,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua) <> 4
   OR EXISTS (SELECT 1 FROM @KetQua WHERE LyDoLoai IS NOT NULL)
   OR @SoBiLoai <> 3
    THROW 50204, N'Tùy chọn ẩn chi nhánh bị loại hoặc tham số OUTPUT @SoChiNhanhBiLoai không đúng.', 1;
PRINT N'PASS [03] @HienChiNhanhBiLoai = 0 và OUTPUT @SoChiNhanhBiLoai.';

-- 4. @ChiDangMoBan = 0 cho phép chi nhánh tạm ngưng (CN04) vào kết quả phù hợp.
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 10000,
    @MaSanPham = NULL,
    @Size = NULL,
    @ChiDangMoBan = 0,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua) <> 7
   OR @SoBiLoai <> 0
   OR NOT EXISTS (
        SELECT 1
        FROM @KetQua
        WHERE MaChiNhanh = 'CN04'
          AND TrangThai = 'TamNgung'
          AND LyDoLoai IS NULL
   )
    THROW 50205, N'ChiDangMoBan = 0 phải trả đủ 7 chi nhánh trong 10 km, gồm CN04 tạm ngưng là phù hợp.', 1;
PRINT N'PASS [04] @ChiDangMoBan = 0 bao gồm CN04 (TamNgung).';

-- 5. Với đủ 8 chi nhánh demo, SP08/M có bán tại CN05, CN07, CN08 (trong 10 km quanh CN01).
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 10000,
    @MaSanPham = 'SP08',
    @Size = 'M',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai IS NULL) <> 3
   OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai = 'KhongBan') <> 3
   OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai = 'TamNgung') <> 1
   OR @SoBiLoai <> 4
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN05' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN07' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
   OR NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN08' AND TrangThaiMon = 'ConMon' AND LyDoLoai IS NULL)
    THROW 50206, N'Kết quả lọc SP08/M trong 10 km với CN01..CN08 không đúng.', 1;
PRINT N'PASS [05] Lọc SP08/M trong 10 km.';

-- 6. Trong phạm vi 1 km quanh CN01, SP08/M không được bán tại bất kỳ chi nhánh nào.
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 1000,
    @MaSanPham = 'SP08',
    @Size = 'M',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF EXISTS (SELECT 1 FROM @KetQua WHERE LyDoLoai IS NULL)
   OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai = 'KhongBan') <> 1
   OR @SoBiLoai <> 1
    THROW 50212, N'Trong bán kính 1 km quanh CN01, SP08/M phải trả 0 phù hợp và 1 KhongBan.', 1;
PRINT N'PASS [06] Lọc SP08/M trong 1 km (0 phù hợp, 1 KhongBan).';

-- 7. Một cặp sản phẩm/kích cỡ hợp lệ nhưng chưa chi nhánh nào bán (SP99/M) trong 30 km phải trả 0 phù hợp, 7 KhongBan, 1 TamNgung.
DECLARE @MaDanhMucTest VARCHAR(20) = (SELECT TOP (1) MaDanhMuc FROM dbo.DanhMuc ORDER BY MaDanhMuc);

BEGIN TRAN;
    INSERT INTO dbo.SanPham (MaSanPham, size, TenSanPham, MaDanhMuc)
    VALUES ('SP99', 'M', N'Sản phẩm kiểm thử chưa bán', @MaDanhMucTest);

    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 30000,
        @MaSanPham = 'SP99',
        @Size = 'M',
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

    IF EXISTS (SELECT 1 FROM @KetQua WHERE LyDoLoai IS NULL)
       OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai = 'KhongBan') <> 7
       OR (SELECT COUNT(*) FROM @KetQua WHERE LyDoLoai = 'TamNgung') <> 1
       OR @SoBiLoai <> 8
        THROW 50213, N'Cặp SP99/M hợp lệ nhưng không được bán phải trả 0 phù hợp, 7 KhongBan và 1 TamNgung trên 30 km.', 1;
ROLLBACK TRAN;
PRINT N'PASS [07] SP99/M hợp lệ nhưng chưa bán trên 30 km.';

-- 8. Bán kính chính xác bằng khoảng cách tới CN02 phải bao gồm CN02.
DECLARE @BanKinhBien FLOAT = (
    SELECT cn01.ViTri.STDistance(cn02.ViTri)
    FROM dbo.ChiNhanh AS cn01
    CROSS JOIN dbo.ChiNhanh AS cn02
    WHERE cn01.MaChiNhanh = 'CN01'
      AND cn02.MaChiNhanh = 'CN02'
);

DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = @BanKinhBien,
    @MaSanPham = NULL,
    @Size = NULL,
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF NOT EXISTS (
    SELECT 1
    FROM @KetQua
    WHERE MaChiNhanh = 'CN02'
      AND LyDoLoai IS NULL
      AND ABS(KhoangCachMet - @BanKinhBien) < 0.01
)
    THROW 50207, N'Chi nhánh đúng trên biên bán kính phải được trả về.', 1;
PRINT N'PASS [08] Biên bán kính chính xác tới CN02.';

-- 9. Mức bán kính tối đa 30 km phải bao phủ đủ 8 chi nhánh demo (CN01..CN08).
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 30000,
    @MaSanPham = NULL,
    @Size = NULL,
    @ChiDangMoBan = 0,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua) <> 8 OR @SoBiLoai <> 0
    THROW 50211, N'Bán kính tối đa 30 km phải chấp nhận và trả đủ 8 chi nhánh demo.', 1;
PRINT N'PASS [09] Bán kính tối đa 30 km trả đủ 8 chi nhánh.';

-- 10. Không tìm thấy chi nhánh trong bán kính; tọa độ cực biên vẫn hợp lệ.
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 90,
    @KinhDo = -180,
    @BanKinhMet = 1000,
    @MaSanPham = NULL,
    @Size = NULL,
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF EXISTS (SELECT 1 FROM @KetQua) OR @SoBiLoai <> 0
    THROW 50208, N'Tìm kiếm tại vị trí không có chi nhánh trong bán kính phải trả tập rỗng và @SoChiNhanhBiLoai = 0.', 1;
PRINT N'PASS [10] Tọa độ cực biên (90, -180) trả tập rỗng.';

-- 11. Tham số chỉ chứa khoảng trắng được chuẩn hóa về NULL (không lọc theo món).
DELETE FROM @KetQua;
SET @SoBiLoai = NULL;
INSERT INTO @KetQua
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 1000,
    @MaSanPham = '   ',
    @Size = '  ',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1,
    @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

IF (SELECT COUNT(*) FROM @KetQua) <> 1
   OR NOT EXISTS (
        SELECT 1
        FROM @KetQua
        WHERE MaChiNhanh = 'CN01'
          AND TrangThaiMon IS NULL
          AND LyDoLoai IS NULL
   )
    THROW 50214, N'Chuỗi chỉ gồm khoảng trắng cho @MaSanPham/@Size phải được coi là NULL.', 1;
PRINT N'PASS [11] Chuẩn hóa khoảng trắng về NULL.';

-- 12. Sắp xếp kết hợp: nhóm phù hợp đứng trước nhóm bị loại; mỗi nhóm tăng dần theo khoảng cách.
DECLARE @ThuTuKetQua TABLE (
    ThuTu INT IDENTITY(1, 1) PRIMARY KEY,
    MaChiNhanh VARCHAR(20),
    TenChiNhanh NVARCHAR(150),
    DiaChi NVARCHAR(255),
    TrangThai VARCHAR(20),
    GioMoCua VARCHAR(5),
    GioDongCua VARCHAR(5),
    KinhDo FLOAT,
    ViDo FLOAT,
    SDT VARCHAR(15),
    TrangThaiMon VARCHAR(20),
    KhoangCachMet FLOAT,
    LyDoLoai VARCHAR(20)
);

INSERT INTO @ThuTuKetQua (
    MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua,
    KinhDo, ViDo, SDT, TrangThaiMon, KhoangCachMet, LyDoLoai
)
EXEC dbo.sp_TimChiNhanhGanNhat
    @ViDo = 10.772109,
    @KinhDo = 106.657891,
    @BanKinhMet = 10000,
    @MaSanPham = 'SP03',
    @Size = 'M',
    @ChiDangMoBan = 1,
    @HienChiNhanhBiLoai = 1;

IF EXISTS (
    SELECT 1
    FROM (
        SELECT
            CASE WHEN LyDoLoai IS NULL THEN 0 ELSE 1 END AS Nhom,
            LAG(CASE WHEN LyDoLoai IS NULL THEN 0 ELSE 1 END) OVER (ORDER BY ThuTu) AS NhomTruoc,
            KhoangCachMet,
            LAG(KhoangCachMet) OVER (ORDER BY ThuTu) AS KhoangCachTruoc
        FROM @ThuTuKetQua
    ) AS thu_tu
    WHERE NhomTruoc > Nhom
       OR (NhomTruoc = Nhom AND KhoangCachTruoc > KhoangCachMet)
)
    THROW 50209, N'Nhóm phù hợp phải đứng trước nhóm bị loại và mỗi nhóm phải sắp xếp theo khoảng cách tăng dần.', 1;
PRINT N'PASS [12] Thứ tự ưu tiên và khoảng cách tăng dần.';

-- 13. Kiểm thử cô lập bằng giao dịch (ROLLBACK): DongCua, ViTri IS NULL, và tie-break theo MaChiNhanh.
BEGIN TRY
    BEGIN TRAN;

    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua, ViTri)
    VALUES
        ('CN_TEST_DONG', N'CN Test Đóng Cửa', N'Test', 'DongCua',   106.657891, 10.772109, '07:00:00', '22:00:00', geography::Point(10.772109, 106.657891, 4326)),
        ('CN_TEST_NULL', N'CN Test NULL',     N'Test', 'DangMoBan', NULL,       NULL,      '07:00:00', '22:00:00', NULL),
        ('CN_TIE_B',     N'CN Test Tie B',    N'Test', 'DangMoBan', 106.657891, 10.772109, '07:00:00', '22:00:00', geography::Point(10.772109, 10.772109, 4326)),
        ('CN_TIE_A',     N'CN Test Tie A',    N'Test', 'DangMoBan', 106.657891, 10.772109, '07:00:00', '22:00:00', geography::Point(10.772109, 10.772109, 4326));

    DELETE FROM @ThuTuKetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @ThuTuKetQua (
        MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua,
        KinhDo, ViDo, SDT, TrangThaiMon, KhoangCachMet, LyDoLoai
    )
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 500,
        @MaSanPham = NULL,
        @Size = NULL,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT;

    IF NOT EXISTS (SELECT 1 FROM @ThuTuKetQua WHERE MaChiNhanh = 'CN_TEST_DONG' AND LyDoLoai = 'DongCua')
       OR @SoBiLoai <> 1
        THROW 50215, N'Chi nhánh DongCua phải bị loại với LyDoLoai = DongCua và được tính vào @SoChiNhanhBiLoai.', 1;

    IF EXISTS (SELECT 1 FROM @ThuTuKetQua WHERE MaChiNhanh = 'CN_TEST_NULL')
        THROW 50216, N'Chi nhánh có ViTri IS NULL không được xuất hiện trong kết quả hoặc danh sách bị loại.', 1;

    IF (
        SELECT ThuTu FROM @ThuTuKetQua WHERE MaChiNhanh = 'CN_TIE_A'
    ) >= (
        SELECT ThuTu FROM @ThuTuKetQua WHERE MaChiNhanh = 'CN_TIE_B'
    )
        THROW 50217, N'Hai chi nhánh cùng khoảng cách phải được sắp xếp tăng dần theo MaChiNhanh.', 1;

    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRAN;
    THROW;
END CATCH;
PRINT N'PASS [13] DongCua, ViTri NULL và tie-break theo MaChiNhanh.';

-- 14. Tham số sai phải phát sinh đúng lỗi hợp đồng của procedure.
DECLARE @CaLoi TABLE (
    TenCa NVARCHAR(100),
    ViDo FLOAT NULL,
    KinhDo FLOAT NULL,
    BanKinhMet FLOAT NULL,
    MaSanPham VARCHAR(20) NULL,
    Size VARCHAR(20) NULL,
    ChiDangMoBan BIT NULL,
    HienChiNhanhBiLoai BIT NULL,
    MaLoiMongDoi INT
);

INSERT INTO @CaLoi
    (TenCa, ViDo, KinhDo, BanKinhMet, MaSanPham, Size, ChiDangMoBan, HienChiNhanhBiLoai, MaLoiMongDoi)
VALUES
    (N'Vĩ độ vượt cận trên', 91, 106.657891, 1000, NULL, NULL, 1, 0, 50101),
    (N'Vĩ độ vượt cận dưới', -91, 106.657891, 1000, NULL, NULL, 1, 0, 50101),
    (N'Kinh độ vượt cận trên', 10.772109, 181, 1000, NULL, NULL, 1, 0, 50101),
    (N'Kinh độ vượt cận dưới', 10.772109, -181, 1000, NULL, NULL, 1, 0, 50101),
    (N'Vĩ độ NULL', NULL, 106.657891, 1000, NULL, NULL, 1, 0, 50101),
    (N'Kinh độ NULL', 10.772109, NULL, 1000, NULL, NULL, 1, 0, 50101),
    (N'Bán kính bằng 0', 10.772109, 106.657891, 0, NULL, NULL, 1, 0, 50102),
    (N'Bán kính âm', 10.772109, 106.657891, -1, NULL, NULL, 1, 0, 50102),
    (N'Bán kính vượt 30 km', 10.772109, 106.657891, 30001, NULL, NULL, 1, 0, 50102),
    (N'Bán kính NULL', 10.772109, 106.657891, NULL, NULL, NULL, 1, 0, 50102),
    (N'Chỉ có sản phẩm', 10.772109, 106.657891, 1000, 'SP03', NULL, 1, 0, 50103),
    (N'Chỉ có kích cỡ', 10.772109, 106.657891, 1000, NULL, 'M', 1, 0, 50103),
    (N'ChiDangMoBan NULL', 10.772109, 106.657891, 1000, NULL, NULL, NULL, 0, 50104),
    (N'HienChiNhanhBiLoai NULL', 10.772109, 106.657891, 1000, NULL, NULL, 1, NULL, 50104),
    (N'SanPham không tồn tại', 10.772109, 106.657891, 1000, 'SP99', 'M', 1, 0, 50105);

DECLARE
    @TenCaLoi NVARCHAR(100),
    @ViDoLoi FLOAT,
    @KinhDoLoi FLOAT,
    @BanKinhLoi FLOAT,
    @MaSanPhamLoi VARCHAR(20),
    @SizeLoi VARCHAR(20),
    @ChiDangMoBanLoi BIT,
    @HienChiNhanhBiLoaiLoi BIT,
    @MaLoiMongDoi INT;

DECLARE ca_loi_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT
        TenCa, ViDo, KinhDo, BanKinhMet, MaSanPham, Size,
        ChiDangMoBan, HienChiNhanhBiLoai, MaLoiMongDoi
    FROM @CaLoi;

OPEN ca_loi_cursor;
FETCH NEXT FROM ca_loi_cursor INTO
    @TenCaLoi, @ViDoLoi, @KinhDoLoi, @BanKinhLoi, @MaSanPhamLoi, @SizeLoi,
    @ChiDangMoBanLoi, @HienChiNhanhBiLoaiLoi, @MaLoiMongDoi;

WHILE @@FETCH_STATUS = 0
BEGIN
    BEGIN TRY
        EXEC dbo.sp_TimChiNhanhGanNhat
            @ViDo = @ViDoLoi,
            @KinhDo = @KinhDoLoi,
            @BanKinhMet = @BanKinhLoi,
            @MaSanPham = @MaSanPhamLoi,
            @Size = @SizeLoi,
            @ChiDangMoBan = @ChiDangMoBanLoi,
            @HienChiNhanhBiLoai = @HienChiNhanhBiLoaiLoi;

        THROW 50210, N'Thủ tục không từ chối một tham số không hợp lệ.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> @MaLoiMongDoi
            THROW;
    END CATCH;

    FETCH NEXT FROM ca_loi_cursor INTO
        @TenCaLoi, @ViDoLoi, @KinhDoLoi, @BanKinhLoi, @MaSanPhamLoi, @SizeLoi,
        @ChiDangMoBanLoi, @HienChiNhanhBiLoaiLoi, @MaLoiMongDoi;
END

CLOSE ca_loi_cursor;
DEALLOCATE ca_loi_cursor;
PRINT N'PASS [14] Validate tham số (mã lỗi 50101..50105).';

-- 15. @ChiDangMoCua = NULL -> lỗi 50104.
BEGIN TRY
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoCua = NULL;

    THROW 50218, N'@ChiDangMoCua = NULL phải bị từ chối với lỗi 50104.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50104
        THROW;
END CATCH;
PRINT N'PASS [15] @ChiDangMoCua = NULL trả lỗi 50104.';

-- 16. Lọc giờ mở cửa (@ChiDangMoCua, @GioThamChieu): ca thường, biên, và ưu tiên LyDoLoai.
BEGIN TRAN;
    UPDATE dbo.ChiNhanh
    SET GioMoCua = '07:00',
        GioDongCua = '22:00'
    WHERE MaChiNhanh = 'CN01';

    -- Trong giờ (10:00) -> phù hợp
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '10:00';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai IS NULL)
       OR @SoBiLoai <> 0
        THROW 50219, N'CN01 phải phù hợp tại 10:00.', 1;

    -- Ngoài giờ (23:30) -> NgoaiGioMoCua
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '23:30';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai = 'NgoaiGioMoCua')
       OR @SoBiLoai <> 1
        THROW 50220, N'CN01 phải bị loại NgoaiGioMoCua tại 23:30.', 1;

    -- Biên mở cửa (07:00) -> phù hợp
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '07:00';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai IS NULL)
       OR @SoBiLoai <> 0
        THROW 50221, N'CN01 phải phù hợp tại biên mở cửa 07:00.', 1;

    -- Trước mở cửa (06:59) -> NgoaiGioMoCua
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '06:59';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai = 'NgoaiGioMoCua')
       OR @SoBiLoai <> 1
        THROW 50222, N'CN01 phải bị loại NgoaiGioMoCua tại 06:59.', 1;

    -- Biên đóng cửa (22:00) -> phù hợp
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '22:00';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai IS NULL)
       OR @SoBiLoai <> 0
        THROW 50229, N'CN01 phải phù hợp tại biên đóng cửa 22:00.', 1;

    -- Sau đóng cửa (22:01) -> NgoaiGioMoCua
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '22:01';

    IF NOT EXISTS (SELECT 1 FROM @KetQua WHERE MaChiNhanh = 'CN01' AND LyDoLoai = 'NgoaiGioMoCua')
       OR @SoBiLoai <> 1
        THROW 50230, N'CN01 phải bị loại NgoaiGioMoCua tại 22:01.', 1;

    -- Ưu tiên LyDoLoai: NgoaiGioMoCua đứng trước TamHet (SP03/M ở CN01 là TamHet)
    DELETE FROM @KetQua;
    SET @SoBiLoai = NULL;
    INSERT INTO @KetQua
    EXEC dbo.sp_TimChiNhanhGanNhat
        @ViDo = 10.772109,
        @KinhDo = 106.657891,
        @BanKinhMet = 1000,
        @MaSanPham = 'SP03',
        @Size = 'M',
        @ChiDangMoBan = 1,
        @HienChiNhanhBiLoai = 1,
        @SoChiNhanhBiLoai = @SoBiLoai OUTPUT,
        @ChiDangMoCua = 1,
        @GioThamChieu = '23:30';

    IF NOT EXISTS (
        SELECT 1
        FROM @KetQua
        WHERE MaChiNhanh = 'CN01'
          AND TrangThaiMon = 'TamHet'
          AND LyDoLoai = 'NgoaiGioMoCua'
    ) OR @SoBiLoai <> 1
        THROW 50231, N'NgoaiGioMoCua phải ưu tiên hơn TamHet trong LyDoLoai.', 1;
ROLLBACK TRAN;
PRINT N'PASS [16] Lọc giờ mở cửa, biên 07:00/22:00 và ưu tiên LyDoLoai.';

-- 17. Kiểm tra Spatial Index SIX_ChiNhanh_ViTri (03_create_spatial_index.sql).
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.ChiNhanh')
      AND name = N'SIX_ChiNhanh_ViTri'
)
    THROW 50232, N'Chưa tạo Spatial Index SIX_ChiNhanh_ViTri.', 1;
PRINT N'PASS [17] Tồn tại Spatial Index SIX_ChiNhanh_ViTri.';

-- 18. CK_ChiNhanh_ViTri chặn SRID khác 4326 (01_add_spatial_column.sql).
BEGIN TRAN;
    BEGIN TRY
        INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua, ViTri)
        VALUES ('CN96', N'CN sai SRID', N'TP.HCM', 'DangMoBan', '07:00', '22:00', geography::Point(10.772109, 106.657891, 4269));

        THROW 50233, N'CK_ChiNhanh_ViTri phải từ chối SRID khác 4326.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            THROW;
    END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
PRINT N'PASS [18] CK_ChiNhanh_ViTri chặn SRID khác 4326 (lỗi 547).';

-- 19. Kiểm thử trigger dbo.trg_ChiNhanh_SyncViTri (05_sync_spatial_trigger.sql).
IF OBJECT_ID(N'dbo.trg_ChiNhanh_SyncViTri', N'TR') IS NULL
    THROW 50223, N'Chưa tạo trigger dbo.trg_ChiNhanh_SyncViTri.', 1;

BEGIN TRAN;
    -- INSERT chỉ có KinhDo/ViDo -> tự sinh ViTri (SRID 4326)
    INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua)
    VALUES ('CN98', N'Chi nhánh test trigger', N'TP.HCM', 'DangMoBan', 106.700000, 10.800000, '07:00', '22:00');

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ChiNhanh
        WHERE MaChiNhanh = 'CN98'
          AND ViTri IS NOT NULL
          AND ViTri.STSrid = 4326
          AND ABS(ViTri.Lat - 10.800000) < 0.000001
          AND ABS(ViTri.Long - 106.700000) < 0.000001
    )
        THROW 50224, N'Trigger không tự sinh ViTri đúng khi INSERT.', 1;

    -- UPDATE cột không liên quan -> giữ nguyên ViTri
    UPDATE dbo.ChiNhanh
    SET TenChiNhanh = N'Chi nhánh test đổi tên'
    WHERE MaChiNhanh = 'CN98';

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ChiNhanh
        WHERE MaChiNhanh = 'CN98'
          AND ViTri IS NOT NULL
          AND ABS(ViTri.Lat - 10.800000) < 0.000001
          AND ABS(ViTri.Long - 106.700000) < 0.000001
    )
        THROW 50225, N'UPDATE TenChiNhanh không được đổi ViTri.', 1;

    -- UPDATE KinhDo/ViDo -> cập nhật ViTri
    UPDATE dbo.ChiNhanh
    SET ViDo = 10.755555,
        KinhDo = 106.666666
    WHERE MaChiNhanh = 'CN98';

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ChiNhanh
        WHERE MaChiNhanh = 'CN98'
          AND ViTri IS NOT NULL
          AND ABS(ViTri.Lat - 10.755555) < 0.000001
          AND ABS(ViTri.Long - 106.666666) < 0.000001
    )
        THROW 50226, N'UPDATE KinhDo/ViDo không đồng bộ ViTri.', 1;

    -- KinhDo = NULL -> ViTri = NULL
    UPDATE dbo.ChiNhanh
    SET KinhDo = NULL
    WHERE MaChiNhanh = 'CN98';

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ChiNhanh
        WHERE MaChiNhanh = 'CN98'
          AND ViTri IS NULL
    )
        THROW 50227, N'Khi KinhDo = NULL, ViTri phải là NULL.', 1;
ROLLBACK TRAN;

-- Tọa độ ngoài miền -> CK_ChiNhanh_ToaDo chặn với lỗi 547
BEGIN TRAN;
    BEGIN TRY
        INSERT INTO dbo.ChiNhanh (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua)
        VALUES ('CN97', N'Chi nhánh tọa độ sai', N'TP.HCM', 'DangMoBan', 106.700000, 91.000000, '07:00', '22:00');

        THROW 50228, N'CK_ChiNhanh_ToaDo phải từ chối ViDo ngoài [-90, 90].', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            THROW;
    END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
PRINT N'PASS [19] Trigger trg_ChiNhanh_SyncViTri và CK_ChiNhanh_ToaDo (lỗi 547).';
GO
