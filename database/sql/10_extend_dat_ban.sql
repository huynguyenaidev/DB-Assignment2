-- mở rộng

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- tạo bảng

IF OBJECT_ID(N'dbo.Ban', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Ban (
        MaBan       VARCHAR(20)   NOT NULL,
        TenBan      NVARCHAR(50)  NOT NULL,
        SoChoNgoi   INT           NOT NULL,
        KhuVuc      NVARCHAR(50)  NULL,
        TrangThai   VARCHAR(20)   NOT NULL CONSTRAINT DF_Ban_TrangThai DEFAULT 'HoatDong',
        MaChiNhanh  VARCHAR(20)   NOT NULL,
        CONSTRAINT PK_Ban PRIMARY KEY (MaBan),
        CONSTRAINT UQ_Ban_ChiNhanh_TenBan UNIQUE (MaChiNhanh, TenBan),
        CONSTRAINT FK_Ban_ChiNhanh FOREIGN KEY (MaChiNhanh)
            REFERENCES dbo.ChiNhanh(MaChiNhanh),
        CONSTRAINT CK_Ban_SoChoNgoi CHECK (SoChoNgoi > 0),
        CONSTRAINT CK_Ban_TrangThai CHECK (TrangThai IN ('HoatDong', 'BaoTri'))
    );
END
GO

IF OBJECT_ID(N'dbo.DonDatBan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DonDatBan (
        MaDatBan         VARCHAR(20)   NOT NULL,
        MaBan            VARCHAR(20)   NOT NULL,
        MaKH             VARCHAR(20)   NOT NULL,
        SoNguoi          INT           NOT NULL,
        ThoiGianBatDau   DATETIME2(0)  NOT NULL,
        ThoiGianKetThuc  DATETIME2(0)  NOT NULL,
        TrangThai        VARCHAR(20)   NOT NULL CONSTRAINT DF_DonDatBan_TrangThai DEFAULT 'ChoXacNhan',
        NgayTao          DATETIME2(0)  NOT NULL CONSTRAINT DF_DonDatBan_NgayTao DEFAULT GETDATE(),
        CONSTRAINT PK_DonDatBan PRIMARY KEY (MaDatBan),
        CONSTRAINT FK_DonDatBan_Ban FOREIGN KEY (MaBan)
            REFERENCES dbo.Ban(MaBan),
        CONSTRAINT FK_DonDatBan_KhachHang FOREIGN KEY (MaKH)
            REFERENCES dbo.KhachHang(MaKH),
        CONSTRAINT CK_DonDatBan_SoNguoi CHECK (SoNguoi > 0),
        CONSTRAINT CK_DonDatBan_ThoiGian CHECK (
            ThoiGianKetThuc > ThoiGianBatDau
            AND CAST(ThoiGianBatDau AS DATE) = CAST(ThoiGianKetThuc AS DATE)
        ),
        CONSTRAINT CK_DonDatBan_TrangThai CHECK (
            TrangThai IN ('ChoXacNhan', 'DaXacNhan', 'DangPhucVu', 'HoanThanh', 'DaHuy')
        )
    );
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'IX_DonDatBan_MaBan_TrangThai_ThoiGian'
      AND object_id = OBJECT_ID(N'dbo.DonDatBan')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DonDatBan_MaBan_TrangThai_ThoiGian
    ON dbo.DonDatBan (MaBan, TrangThai, ThoiGianBatDau, ThoiGianKetThuc)
    INCLUDE (MaKH, SoNguoi);
END
GO

-- seed data

IF NOT EXISTS (SELECT 1 FROM dbo.Ban WHERE MaBan = 'B01')
BEGIN
    INSERT INTO dbo.Ban (MaBan, TenBan, SoChoNgoi, KhuVuc, TrangThai, MaChiNhanh)
    VALUES
        ('B01', N'Bàn 01', 2, N'Tầng trệt',  'HoatDong', 'CN01'),
        ('B02', N'Bàn 02', 4, N'Tầng trệt',  'HoatDong', 'CN01'),
        ('B03', N'Bàn 03', 6, N'Phòng lạnh', 'HoatDong', 'CN01'),
        ('B04', N'Bàn 04', 4, N'Sân vườn',   'BaoTri',   'CN01'),
        ('B05', N'Bàn 01', 2, N'Tầng 1',     'HoatDong', 'CN02'),
        ('B06', N'Bàn 02', 4, N'Cửa sổ',     'HoatDong', 'CN02'),
        ('B07', N'Bàn 01', 4, N'Tầng trệt',  'HoatDong', 'CN04');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.DonDatBan WHERE MaDatBan = 'DB001')
BEGIN
    INSERT INTO dbo.DonDatBan (MaDatBan, MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
    VALUES
        ('DB001', 'B02', 'KH01', 3, '2026-12-20 18:00:00', '2026-12-20 20:00:00', 'DaXacNhan'),
        ('DB002', 'B03', 'KH02', 5, '2026-12-20 19:00:00', '2026-12-20 21:00:00', 'ChoXacNhan'),
        ('DB003', 'B01', 'KH03', 2, '2026-12-20 09:00:00', '2026-12-20 11:00:00', 'DaHuy');
END
GO

-- ============================================================================
-- 3. HÀM TÌM BÀN PHÙ HỢP THEO SỐ KHÁCH & KHOẢNG THỜI GIAN DỰ KIẾN
-- Tên: dbo.fn_TimBanPhuHop
-- Quy tắc lọc:
--   - Chi nhánh phải đang mở bán ('DangMoBan') và khoảng thời gian đặt nằm trọn
--     trong [GioMoCua, GioDongCua] trong cùng 1 ngày.
--   - Bàn đang 'HoatDong' và có SoChoNgoi >= @SoNguoi.
--   - Không có đơn đặt bàn nào ở trạng thái giữ chỗ ('DaXacNhan', 'DangPhucVu')
--     chồng lấn thời gian: db.ThoiGianBatDau < @ThoiGianKetThuc
--                     AND db.ThoiGianKetThuc > @ThoiGianBatDau.
--   - Sắp xếp ưu tiên bàn có SoChoNgoi nhỏ nhất trước (vừa khít số khách nhất).
-- ============================================================================
CREATE OR ALTER FUNCTION dbo.fn_TimBanPhuHop
(
    @MaChiNhanh       VARCHAR(20),
    @SoNguoi          INT,
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0)
)
RETURNS @BanTrong TABLE
(
    MaBan       VARCHAR(20),
    TenBan      NVARCHAR(50),
    KhuVuc      NVARCHAR(50),
    SoChoNgoi   INT,
    SoChoDu     INT,
    MaChiNhanh  VARCHAR(20),
    TenChiNhanh NVARCHAR(150)
)
AS
BEGIN
    SET @MaChiNhanh = NULLIF(UPPER(LTRIM(RTRIM(@MaChiNhanh))), '');

    IF @MaChiNhanh IS NULL
       OR @SoNguoi IS NULL OR @SoNguoi <= 0
       OR @ThoiGianBatDau IS NULL OR @ThoiGianKetThuc IS NULL
       OR @ThoiGianKetThuc <= @ThoiGianBatDau
       OR CAST(@ThoiGianBatDau AS DATE) <> CAST(@ThoiGianKetThuc AS DATE)
        RETURN;

    DECLARE @GioBatDau  TIME(0) = CAST(@ThoiGianBatDau AS TIME(0));
    DECLARE @GioKetThuc TIME(0) = CAST(@ThoiGianKetThuc AS TIME(0));

    INSERT INTO @BanTrong (MaBan, TenBan, KhuVuc, SoChoNgoi, SoChoDu, MaChiNhanh, TenChiNhanh)
    SELECT
        b.MaBan,
        b.TenBan,
        b.KhuVuc,
        b.SoChoNgoi,
        b.SoChoNgoi - @SoNguoi AS SoChoDu,
        cn.MaChiNhanh,
        cn.TenChiNhanh
    FROM dbo.Ban AS b
    INNER JOIN dbo.ChiNhanh AS cn
        ON b.MaChiNhanh = cn.MaChiNhanh
    WHERE cn.MaChiNhanh = @MaChiNhanh
      AND cn.TrangThai = 'DangMoBan'
      AND @GioBatDau >= cn.GioMoCua
      AND @GioKetThuc <= cn.GioDongCua
      AND b.TrangThai = 'HoatDong'
      AND b.SoChoNgoi >= @SoNguoi
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.DonDatBan AS db
          WHERE db.MaBan = b.MaBan
            AND db.TrangThai IN ('DaXacNhan', 'DangPhucVu')
            AND db.ThoiGianBatDau < @ThoiGianKetThuc
            AND db.ThoiGianKetThuc > @ThoiGianBatDau
      )
    ORDER BY b.SoChoNgoi ASC, b.MaBan ASC;

    RETURN;
END;
GO

-- ============================================================================
-- 4. THỦ TỤC TẠO YÊU CẦU ĐẶT BÀN (TRẠNG THÁI CHỜ XÁC NHẬN: 'ChoXacNhan')
-- Cho phép nhiều yêu cầu gửi vào trạng thái chờ; việc tranh chấp giữ bàn
-- được phân xử chặt chẽ khi xác nhận tại sp_XacNhanDatBan.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_TaoYeuCauDatBan
    @MaDatBan         VARCHAR(20),
    @MaBan            VARCHAR(20),
    @MaKH             VARCHAR(20),
    @SoNguoi          INT,
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaDatBan = NULLIF(UPPER(LTRIM(RTRIM(@MaDatBan))), '');
    SET @MaBan    = NULLIF(UPPER(LTRIM(RTRIM(@MaBan))), '');
    SET @MaKH     = NULLIF(UPPER(LTRIM(RTRIM(@MaKH))), '');

    IF @MaDatBan IS NULL OR @MaBan IS NULL OR @MaKH IS NULL
       OR @SoNguoi IS NULL OR @SoNguoi <= 0
       OR @ThoiGianBatDau IS NULL OR @ThoiGianKetThuc IS NULL
    BEGIN
        THROW 50091, N'Lỗi (50091): Thiếu thông tin đặt bàn hoặc số người không hợp lệ.', 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.DonDatBan WHERE MaDatBan = @MaDatBan)
    BEGIN
        THROW 50091, N'Lỗi (50091): Mã đơn đặt bàn đã tồn tại.', 1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @MaKH)
    BEGIN
        THROW 50092, N'Lỗi (50092): Khách hàng không tồn tại trong hệ thống (không hỗ trợ khách vãng lai).', 1;
    END

    DECLARE @SoChoNgoi   INT;
    DECLARE @TrangThaiB  VARCHAR(20);
    DECLARE @TrangThaiCN VARCHAR(20);
    DECLARE @GioMoCua    TIME(0);
    DECLARE @GioDongCua  TIME(0);

    SELECT
        @SoChoNgoi   = b.SoChoNgoi,
        @TrangThaiB  = b.TrangThai,
        @TrangThaiCN = cn.TrangThai,
        @GioMoCua    = cn.GioMoCua,
        @GioDongCua  = cn.GioDongCua
    FROM dbo.Ban AS b
    INNER JOIN dbo.ChiNhanh AS cn
        ON b.MaChiNhanh = cn.MaChiNhanh
    WHERE b.MaBan = @MaBan;

    IF @SoChoNgoi IS NULL
    BEGIN
        THROW 50092, N'Lỗi (50092): Không tìm thấy bàn cần đặt.', 1;
    END

    IF @TrangThaiB <> 'HoatDong' OR @TrangThaiCN <> 'DangMoBan'
    BEGIN
        THROW 50093, N'Lỗi (50093): Bàn đang bảo trì hoặc chi nhánh hiện không mở bán.', 1;
    END

    IF @SoNguoi > @SoChoNgoi
    BEGIN
        THROW 50094, N'Lỗi (50094): Số người vượt quá sức chứa của bàn.', 1;
    END

    IF @ThoiGianKetThuc <= @ThoiGianBatDau
       OR CAST(@ThoiGianBatDau AS DATE) <> CAST(@ThoiGianKetThuc AS DATE)
       OR CAST(@ThoiGianBatDau AS TIME(0)) < @GioMoCua
       OR CAST(@ThoiGianKetThuc AS TIME(0)) > @GioDongCua
    BEGIN
        THROW 50095, N'Lỗi (50095): Khoảng thời gian đặt bàn phải trong cùng một ngày và nằm trong giờ hoạt động của chi nhánh.', 1;
    END

    INSERT INTO dbo.DonDatBan (MaDatBan, MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
    VALUES (@MaDatBan, @MaBan, @MaKH, @SoNguoi, @ThoiGianBatDau, @ThoiGianKetThuc, 'ChoXacNhan');

    SELECT * FROM dbo.DonDatBan WHERE MaDatBan = @MaDatBan;
END;
GO

-- ============================================================================
-- 5. THỦ TỤC XÁC NHẬN ĐẶT BÀN & XỬ LÝ TRUY CẬP ĐỒNG THỜI
-- Tên: dbo.sp_XacNhanDatBan
-- Hỗ trợ 2 chế độ:
--   - Chế độ 1 (Duyệt đơn 'ChoXacNhan' có sẵn): chỉ cần truyền @MaDatBan.
--   - Chế độ 2 (Đặt & xác nhận trực tiếp 1 bước): truyền đủ @MaDatBan, @MaBan,
--     @MaKH, @SoNguoi, @ThoiGianBatDau, @ThoiGianKetThuc.
-- Cơ chế chống tranh chấp đồng thời (Concurrency Control):
--   1. Đặt ISOLATION LEVEL SERIALIZABLE trong giao tác.
--   2. Xin khóa U-Lock (UPDLOCK, HOLDLOCK) trực tiếp trên dòng dbo.Ban(@MaBan)
--      TRƯỚC KHI kiểm tra và ghi dbo.DonDatBan:
--        + Các yêu cầu đặt 2 bàn khác nhau chạy song song bình thường.
--        + Các yêu cầu đồng thời trên CÙNG 1 bàn phải xếp hàng tuần tự tại
--          bước khóa Ban, tránh triệt để Phantom Read và Conversion Deadlock.
--   3. Tham số @DelaySeconds (0..15, mặc định 0) dùng để giữ khóa khi demo
--      kiểm thử tranh chấp đồng thời trên 2 phiên SSMS / API song song.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_XacNhanDatBan
    @MaDatBan         VARCHAR(20),
    @MaBan            VARCHAR(20)  = NULL,
    @MaKH             VARCHAR(20)  = NULL,
    @SoNguoi          INT          = NULL,
    @ThoiGianBatDau   DATETIME2(0) = NULL,
    @ThoiGianKetThuc  DATETIME2(0) = NULL,
    @DelaySeconds     INT          = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaDatBan = NULLIF(UPPER(LTRIM(RTRIM(@MaDatBan))), '');
    SET @MaBan    = NULLIF(UPPER(LTRIM(RTRIM(@MaBan))), '');
    SET @MaKH     = NULLIF(UPPER(LTRIM(RTRIM(@MaKH))), '');

    IF @MaDatBan IS NULL OR @DelaySeconds IS NULL OR @DelaySeconds < 0 OR @DelaySeconds > 15
    BEGIN
        THROW 50091, N'Lỗi (50091): Mã đơn đặt bàn không hợp lệ hoặc tham số DelaySeconds vượt phạm vi (0..15 giây).', 1;
    END

    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @DaTonTai        BIT = 0;
        DECLARE @TrangThaiHienTai VARCHAR(20);
        DECLARE @TargetMaBan     VARCHAR(20);
        DECLARE @TargetMaKH      VARCHAR(20);
        DECLARE @TargetSoNguoi   INT;
        DECLARE @TargetBatDau    DATETIME2(0);
        DECLARE @TargetKetThuc   DATETIME2(0);

        SELECT
            @DaTonTai        = 1,
            @TrangThaiHienTai = TrangThai,
            @TargetMaBan     = MaBan,
            @TargetMaKH      = MaKH,
            @TargetSoNguoi   = SoNguoi,
            @TargetBatDau    = ThoiGianBatDau,
            @TargetKetThuc   = ThoiGianKetThuc
        FROM dbo.DonDatBan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaDatBan = @MaDatBan;

        IF @DaTonTai = 1
        BEGIN
            IF @TrangThaiHienTai <> 'ChoXacNhan'
            BEGIN
                THROW 50093, N'Lỗi (50093): Chỉ đơn đặt bàn ở trạng thái ChoXacNhan mới có thể xác nhận.', 1;
            END
        END
        ELSE
        BEGIN
            IF @MaBan IS NULL OR @MaKH IS NULL OR @SoNguoi IS NULL OR @SoNguoi <= 0
               OR @ThoiGianBatDau IS NULL OR @ThoiGianKetThuc IS NULL
            BEGIN
                THROW 50091, N'Lỗi (50091): Khi đặt và xác nhận mới phải truyền đầy đủ MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc.', 1;
            END

            SET @TargetMaBan   = @MaBan;
            SET @TargetMaKH    = @MaKH;
            SET @TargetSoNguoi = @SoNguoi;
            SET @TargetBatDau  = @ThoiGianBatDau;
            SET @TargetKetThuc = @ThoiGianKetThuc;
        END

        -- Khóa dòng bàn mục tiêu trước (Pessimistic Lock theo từng bàn)
        DECLARE @SoChoNgoi   INT;
        DECLARE @TrangThaiB  VARCHAR(20);
        DECLARE @TrangThaiCN VARCHAR(20);
        DECLARE @GioMoCua    TIME(0);
        DECLARE @GioDongCua  TIME(0);

        SELECT
            @SoChoNgoi   = b.SoChoNgoi,
            @TrangThaiB  = b.TrangThai,
            @TrangThaiCN = cn.TrangThai,
            @GioMoCua    = cn.GioMoCua,
            @GioDongCua  = cn.GioDongCua
        FROM dbo.Ban AS b WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.ChiNhanh AS cn
            ON b.MaChiNhanh = cn.MaChiNhanh
        WHERE b.MaBan = @TargetMaBan;

        IF @SoChoNgoi IS NULL
        BEGIN
            THROW 50092, N'Lỗi (50092): Không tìm thấy bàn cần xác nhận.', 1;
        END

        IF NOT EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @TargetMaKH)
        BEGIN
            THROW 50092, N'Lỗi (50092): Khách hàng không tồn tại trong hệ thống.', 1;
        END

        IF @TrangThaiB <> 'HoatDong' OR @TrangThaiCN <> 'DangMoBan'
        BEGIN
            THROW 50093, N'Lỗi (50093): Bàn đang bảo trì hoặc chi nhánh hiện không mở bán.', 1;
        END

        IF @TargetSoNguoi > @SoChoNgoi
        BEGIN
            THROW 50094, N'Lỗi (50094): Số người vượt quá sức chứa của bàn.', 1;
        END

        IF @TargetKetThuc <= @TargetBatDau
           OR CAST(@TargetBatDau AS DATE) <> CAST(@TargetKetThuc AS DATE)
           OR CAST(@TargetBatDau AS TIME(0)) < @GioMoCua
           OR CAST(@TargetKetThuc AS TIME(0)) > @GioDongCua
        BEGIN
            THROW 50095, N'Lỗi (50095): Khoảng thời gian đặt bàn phải trong cùng một ngày và nằm trong giờ hoạt động của chi nhánh.', 1;
        END

        -- Tùy chọn giữ khóa để mô phỏng yêu cầu đồng thời trong quá trình kiểm thử
        IF @DelaySeconds > 0
        BEGIN
            DECLARE @DelayStr CHAR(8) = '00:00:' + RIGHT('00' + CAST(@DelaySeconds AS VARCHAR(2)), 2);
            WAITFOR DELAY @DelayStr;
        END

        -- Kiểm tra chồng lấn khung giờ với các lượt đã xác nhận / đang phục vụ
        IF EXISTS (
            SELECT 1
            FROM dbo.DonDatBan WITH (UPDLOCK, HOLDLOCK)
            WHERE MaBan = @TargetMaBan
              AND MaDatBan <> @MaDatBan
              AND TrangThai IN ('DaXacNhan', 'DangPhucVu')
              AND ThoiGianBatDau < @TargetKetThuc
              AND ThoiGianKetThuc > @TargetBatDau
        )
        BEGIN
            THROW 50096, N'Lỗi (50096): Bàn đã được xác nhận cho lượt khách khác có thời gian chồng lấn.', 1;
        END

        IF @DaTonTai = 1
        BEGIN
            UPDATE dbo.DonDatBan
            SET TrangThai = 'DaXacNhan'
            WHERE MaDatBan = @MaDatBan;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.DonDatBan (MaDatBan, MaBan, MaKH, SoNguoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
            VALUES (@MaDatBan, @TargetMaBan, @TargetMaKH, @TargetSoNguoi, @TargetBatDau, @TargetKetThuc, 'DaXacNhan');
        END

        COMMIT TRANSACTION;

        SELECT * FROM dbo.DonDatBan WHERE MaDatBan = @MaDatBan;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- ============================================================================
-- 6. TRIGGER PHÒNG THỦ TẦNG CSDL: dbo.trg_DonDatBan_KiemTraHopLeVaChongTrung
-- Bảo vệ toàn vẹn dữ liệu ngay cả khi thao tác INSERT/UPDATE trực tiếp ngoài SP:
--   - 50101: Bàn bảo trì / chi nhánh không mở bán hoặc số người > SoChoNgoi.
--   - 50102: Thời gian đặt nằm ngoài giờ mở/đóng cửa của chi nhánh.
--   - 50103: Hai lượt khách 'DaXacNhan' / 'DangPhucVu' trên cùng bàn bị trùng giờ.
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_DonDatBan_KiemTraHopLeVaChongTrung
ON dbo.DonDatBan
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- 1. Kiểm tra sức chứa & trạng thái bàn/chi nhánh đối với các đơn còn hiệu lực
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.Ban AS b
            ON i.MaBan = b.MaBan
        INNER JOIN dbo.ChiNhanh AS cn
            ON b.MaChiNhanh = cn.MaChiNhanh
        WHERE i.TrangThai IN ('ChoXacNhan', 'DaXacNhan', 'DangPhucVu')
          AND (
              b.TrangThai <> 'HoatDong'
              OR cn.TrangThai <> 'DangMoBan'
              OR i.SoNguoi > b.SoChoNgoi
          )
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50101, N'Lỗi (50101): Bàn đang bảo trì, chi nhánh chưa mở bán hoặc số người vượt quá số chỗ ngồi.', 1;
    END

    -- 2. Kiểm tra khung giờ nằm trong giờ mở/đóng cửa chi nhánh
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.Ban AS b
            ON i.MaBan = b.MaBan
        INNER JOIN dbo.ChiNhanh AS cn
            ON b.MaChiNhanh = cn.MaChiNhanh
        WHERE i.TrangThai IN ('ChoXacNhan', 'DaXacNhan', 'DangPhucVu')
          AND (
              CAST(i.ThoiGianBatDau AS TIME(0)) < cn.GioMoCua
              OR CAST(i.ThoiGianKetThuc AS TIME(0)) > cn.GioDongCua
          )
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50102, N'Lỗi (50102): Thời gian đặt bàn nằm ngoài giờ mở/đóng cửa của chi nhánh.', 1;
    END

    -- 3. Chặn 2 lượt khách đã xác nhận / đang phục vụ trùng giờ trên cùng 1 bàn
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.DonDatBan AS d
            ON i.MaBan = d.MaBan
           AND i.MaDatBan <> d.MaDatBan
        WHERE i.TrangThai IN ('DaXacNhan', 'DangPhucVu')
          AND d.TrangThai IN ('DaXacNhan', 'DangPhucVu')
          AND i.ThoiGianBatDau < d.ThoiGianKetThuc
          AND i.ThoiGianKetThuc > d.ThoiGianBatDau
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50103, N'Lỗi (50103): Một bàn không được xác nhận cho hai lượt khách trùng hoặc chồng lấn giờ.', 1;
    END
END;
GO
