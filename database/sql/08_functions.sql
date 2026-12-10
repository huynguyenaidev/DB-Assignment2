USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 2.4.a. Tổng tiền giảm theo hạng và các voucher đã chọn.
-- Danh sách phiếu có dạng 'VC_GIAM20K:1,VC_GIAM25PCT:2'.
-- Điều kiện về món và chi nhánh được kiểm tra ở hàm 2.4.b.
CREATE OR ALTER FUNCTION dbo.fn_TinhTongGiamGiaDonHang
(
    @MaKH            VARCHAR(20),
    @TongTien        DECIMAL(18, 2),
    @DanhSachVoucher NVARCHAR(MAX)
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    IF @TongTien IS NULL OR @TongTien <= 0
        RETURN 0;

    SET @MaKH = NULLIF(UPPER(LTRIM(RTRIM(@MaKH))), '');

    DECLARE @GiamHang    DECIMAL(18, 2) = 0;
    DECLARE @GiamVoucher DECIMAL(18, 2) = 0;
    DECLARE @ConLai      DECIMAL(18, 2) = @TongTien;
    DECLARE @Today       DATE           = CAST(GETDATE() AS DATE);
    DECLARE @Now         DATETIME2(0)   = GETDATE();

    IF @MaKH IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @MaKH)
    BEGIN
        DECLARE @TiLeChietKhau DECIMAL(5, 2) = 0;

        SELECT TOP (1) @TiLeChietKhau = h.TiLeChietKhau
        FROM dbo.ThuocHang AS th
        INNER JOIN dbo.HangHoiVien AS h
            ON th.MaHang = h.MaHang
        WHERE th.MaKH = @MaKH
        ORDER BY h.DiemTichLuyToiThieu DESC;

        IF @TiLeChietKhau > 0
        BEGIN
            SET @GiamHang = ROUND(@TongTien * @TiLeChietKhau / 100.0, 0);
            IF @GiamHang > @TongTien
                SET @GiamHang = @TongTien;
            SET @ConLai = @TongTien - @GiamHang;
        END
    END

    DECLARE @WorkStr NVARCHAR(MAX) = LTRIM(RTRIM(ISNULL(@DanhSachVoucher, N'')));
    DECLARE @DaXet TABLE (
        MaVoucher VARCHAR(30),
        ID        INT,
        PRIMARY KEY (MaVoucher, ID)
    );

    DECLARE @PosComma     INT;
    DECLARE @PosColon     INT;
    DECLARE @Token        NVARCHAR(100);
    DECLARE @MaVoucher    VARCHAR(30);
    DECLARE @VoucherID    INT;
    DECLARE @LoaiUuDai    VARCHAR(20);
    DECLARE @GiaTriUuDai  DECIMAL(18, 2);
    DECLARE @GiamToiDa    DECIMAL(18, 2);
    DECLARE @DieuKien     DECIMAL(18, 2);
    DECLARE @MaKM         VARCHAR(20);
    DECLARE @TGBatDau     DATETIME2(0);
    DECLARE @TGKetThuc    DATETIME2(0);
    DECLARE @MucGiam      DECIMAL(18, 2);
    DECLARE @HopLeKM      BIT;

    WHILE LEN(@WorkStr) > 0 AND @ConLai > 0
    BEGIN
        SET @PosComma = CHARINDEX(N',', @WorkStr);

        IF @PosComma > 0
        BEGIN
            SET @Token   = LTRIM(RTRIM(LEFT(@WorkStr, @PosComma - 1)));
            SET @WorkStr = LTRIM(RTRIM(SUBSTRING(@WorkStr, @PosComma + 1, LEN(@WorkStr))));
        END
        ELSE
        BEGIN
            SET @Token   = LTRIM(RTRIM(@WorkStr));
            SET @WorkStr = N'';
        END

        SET @PosColon = CHARINDEX(N':', @Token);

        IF @PosColon > 1 AND @PosColon < LEN(@Token)
        BEGIN
            SET @MaVoucher = UPPER(LTRIM(RTRIM(LEFT(@Token, @PosColon - 1))));
            SET @VoucherID = TRY_CAST(LTRIM(RTRIM(SUBSTRING(@Token, @PosColon + 1, LEN(@Token)))) AS INT);

            IF @VoucherID IS NOT NULL
               AND NOT EXISTS (SELECT 1 FROM @DaXet WHERE MaVoucher = @MaVoucher AND ID = @VoucherID)
            BEGIN
                INSERT INTO @DaXet (MaVoucher, ID) VALUES (@MaVoucher, @VoucherID);

                -- Nếu không tìm thấy phiếu, SELECT sẽ giữ giá trị của lần lặp trước.
                SET @LoaiUuDai   = NULL;
                SET @GiaTriUuDai = NULL;
                SET @GiamToiDa   = NULL;
                SET @DieuKien    = NULL;
                SET @MaKM        = NULL;
                SET @TGBatDau    = NULL;
                SET @TGKetThuc   = NULL;

                SELECT
                    @LoaiUuDai   = v.LoaiUuDai,
                    @GiaTriUuDai = v.GiaTriUuDai,
                    @GiamToiDa   = v.SoTienGiamToiDa,
                    @DieuKien    = v.DieuKienApDung,
                    @MaKM        = v.MaKM,
                    @TGBatDau    = cd.ThoiGianBatDau,
                    @TGKetThuc   = cd.ThoiGianKetThuc
                FROM dbo.VoucherCaNhan AS vcn
                INNER JOIN dbo.Voucher AS v
                    ON vcn.MaVoucher = v.MaVoucher
                LEFT JOIN dbo.ChienDichKhuyenMai AS cd
                    ON v.MaKM = cd.MaKM
                WHERE vcn.MaVoucher = @MaVoucher
                  AND vcn.ID = @VoucherID
                  AND vcn.TrangThai = 'ChuaSuDung'
                  AND vcn.HanSuDung >= @Today
                  AND vcn.MaNguoiSoHuu = @MaKH;

                IF @LoaiUuDai IS NOT NULL AND @TongTien >= @DieuKien
                BEGIN
                    SET @HopLeKM = 1;

                    IF @MaKM IS NOT NULL
                    BEGIN
                        IF @TGBatDau IS NULL OR @Now < @TGBatDau OR @Now > @TGKetThuc
                            SET @HopLeKM = 0;
                        ELSE IF @MaKH IS NOT NULL AND NOT EXISTS (
                            SELECT 1
                            FROM dbo.ThuocHang AS th
                            INNER JOIN dbo.KhuyenMai_HoiVien AS kmhv
                                ON th.MaHang = kmhv.MaHang
                            WHERE th.MaKH = @MaKH AND kmhv.MaKM = @MaKM
                        )
                            SET @HopLeKM = 0;
                    END

                    IF @HopLeKM = 1
                    BEGIN
                        IF @LoaiUuDai = 'PhanTram'
                        BEGIN
                            SET @MucGiam = ROUND(@TongTien * @GiaTriUuDai / 100.0, 0);
                            IF @GiamToiDa > 0 AND @MucGiam > @GiamToiDa
                                SET @MucGiam = @GiamToiDa;
                        END
                        ELSE
                        BEGIN
                            SET @MucGiam = @GiaTriUuDai;
                        END

                        IF @MucGiam > @ConLai
                            SET @MucGiam = @ConLai;

                        SET @GiamVoucher = @GiamVoucher + @MucGiam;
                        SET @ConLai      = @ConLai - @MucGiam;
                    END
                END
            END
        END
    END

    RETURN @GiamHang + @GiamVoucher;
END;
GO

-- 2.4.b. Mỗi phiếu chưa dùng trong ví có một dòng kết quả.
CREATE OR ALTER FUNCTION dbo.fn_LayVoucherKhaDungChoDonHang
(
    @MaDonHang VARCHAR(20)
)
RETURNS @KetQua TABLE
(
    MaVoucher       VARCHAR(30),
    ID              INT,
    TenVoucher      NVARCHAR(150),
    LoaiUuDai       VARCHAR(20),
    GiaTriUuDai     DECIMAL(18, 2),
    SoTienGiamToiDa DECIMAL(18, 2),
    DieuKienApDung  DECIMAL(18, 2),
    HanSuDung       DATE,
    CoTheApDung     BIT,
    MucGiamDuKien   DECIMAL(18, 2),
    LyDoKhongHopLe  NVARCHAR(255)
)
AS
BEGIN
    SET @MaDonHang = NULLIF(UPPER(LTRIM(RTRIM(@MaDonHang))), '');
    IF @MaDonHang IS NULL
        RETURN;

    DECLARE @MaKH         VARCHAR(20);
    DECLARE @MaChiNhanh   VARCHAR(20);
    DECLARE @TongTien     DECIMAL(18, 2);
    DECLARE @TrangThaiDon VARCHAR(20);
    DECLARE @TrangThaiTT  VARCHAR(20);

    SELECT
        @MaKH         = MaKH,
        @MaChiNhanh   = MaChiNhanh,
        @TongTien     = TongTien,
        @TrangThaiDon = TrangThaiDon,
        @TrangThaiTT  = TrangThaiThanhToan
    FROM dbo.DonHang
    WHERE MaDonHang = @MaDonHang;

    IF @MaChiNhanh IS NULL
       OR @MaKH IS NULL
       OR @TongTien IS NULL OR @TongTien <= 0
       OR @TrangThaiDon = 'HoanThanh'
       OR @TrangThaiTT = 'DaThanhToan'
        RETURN;

    DECLARE @Today DATE         = CAST(GETDATE() AS DATE);
    DECLARE @Now   DATETIME2(0) = GETDATE();

    DECLARE @MaVoucher   VARCHAR(30);
    DECLARE @VoucherID   INT;
    DECLARE @TenVoucher  NVARCHAR(150);
    DECLARE @LoaiUuDai   VARCHAR(20);
    DECLARE @GiaTriUuDai DECIMAL(18, 2);
    DECLARE @GiamToiDa   DECIMAL(18, 2);
    DECLARE @DieuKien    DECIMAL(18, 2);
    DECLARE @HanSuDung   DATE;
    DECLARE @MaKM        VARCHAR(20);
    DECLARE @TGBatDau    DATETIME2(0);
    DECLARE @TGKetThuc   DATETIME2(0);

    DECLARE @CoTheApDung BIT;
    DECLARE @MucGiam     DECIMAL(18, 2);
    DECLARE @LyDo        NVARCHAR(255);

    DECLARE cur_VoucherVi CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            vcn.MaVoucher,
            vcn.ID,
            v.TenVoucher,
            v.LoaiUuDai,
            v.GiaTriUuDai,
            v.SoTienGiamToiDa,
            v.DieuKienApDung,
            vcn.HanSuDung,
            v.MaKM,
            cd.ThoiGianBatDau,
            cd.ThoiGianKetThuc
        FROM dbo.VoucherCaNhan AS vcn
        INNER JOIN dbo.Voucher AS v
            ON vcn.MaVoucher = v.MaVoucher
        LEFT JOIN dbo.ChienDichKhuyenMai AS cd
            ON v.MaKM = cd.MaKM
        WHERE vcn.MaNguoiSoHuu = @MaKH
          AND vcn.TrangThai = 'ChuaSuDung'
        ORDER BY vcn.HanSuDung ASC, v.DieuKienApDung ASC;

    OPEN cur_VoucherVi;
    FETCH NEXT FROM cur_VoucherVi
        INTO @MaVoucher, @VoucherID, @TenVoucher, @LoaiUuDai, @GiaTriUuDai,
             @GiamToiDa, @DieuKien, @HanSuDung, @MaKM, @TGBatDau, @TGKetThuc;

    -- Phiếu bị loại sẽ mang lý do đầu tiên gặp phải.
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @CoTheApDung = 0;
        SET @MucGiam     = 0;
        SET @LyDo        = NULL;

        IF @HanSuDung < @Today
        BEGIN
            SET @LyDo = N'Voucher đã hết hạn sử dụng';
        END
        ELSE IF @MaKM IS NOT NULL AND (@TGBatDau IS NULL OR @Now < @TGBatDau OR @Now > @TGKetThuc)
        BEGIN
            SET @LyDo = N'Chiến dịch khuyến mãi chưa bắt đầu hoặc đã kết thúc';
        END
        ELSE IF @MaKM IS NOT NULL AND NOT EXISTS (
            SELECT 1
            FROM dbo.ThuocHang AS th
            INNER JOIN dbo.KhuyenMai_HoiVien AS kmhv
                ON th.MaHang = kmhv.MaHang
            WHERE th.MaKH = @MaKH AND kmhv.MaKM = @MaKM
        )
        BEGIN
            SET @LyDo = N'Hạng hội viên hiện tại không thuộc phạm vi chiến dịch';
        END
        ELSE IF EXISTS (
            SELECT 1 FROM dbo.ChiNhanhApDungDuocVoucher WHERE MaVoucher = @MaVoucher
        ) AND NOT EXISTS (
            SELECT 1 FROM dbo.ChiNhanhApDungDuocVoucher
            WHERE MaVoucher = @MaVoucher AND MaChiNhanh = @MaChiNhanh
        )
        BEGIN
            SET @LyDo = N'Voucher không áp dụng tại chi nhánh của đơn hàng';
        END
        ELSE IF EXISTS (
            SELECT 1 FROM dbo.SanPhamApDungDuocVoucher WHERE MaVoucher = @MaVoucher
        ) AND NOT EXISTS (
            SELECT 1
            FROM dbo.DongDonHang AS ddh
            INNER JOIN dbo.SanPhamApDungDuocVoucher AS spv
                ON ddh.MaSanPham = spv.MaSanPham
               AND ddh.size = spv.size
            WHERE ddh.MaDonHang = @MaDonHang
              AND spv.MaVoucher = @MaVoucher
        )
        BEGIN
            SET @LyDo = N'Đơn hàng chưa có sản phẩm thuộc phạm vi áp dụng voucher';
        END
        ELSE IF @TongTien < @DieuKien
        BEGIN
            SET @LyDo = N'Cần đơn tối thiểu ' + REPLACE(CONVERT(VARCHAR(30), CAST(@DieuKien AS MONEY), 1), '.00', '') + N'đ';
        END
        ELSE
        BEGIN
            SET @CoTheApDung = 1;

            IF @LoaiUuDai = 'PhanTram'
            BEGIN
                SET @MucGiam = ROUND(@TongTien * @GiaTriUuDai / 100.0, 0);
                IF @GiamToiDa > 0 AND @MucGiam > @GiamToiDa
                    SET @MucGiam = @GiamToiDa;
            END
            ELSE
            BEGIN
                SET @MucGiam = @GiaTriUuDai;
            END

            IF @MucGiam > @TongTien
                SET @MucGiam = @TongTien;
        END

        INSERT INTO @KetQua (
            MaVoucher, ID, TenVoucher, LoaiUuDai, GiaTriUuDai,
            SoTienGiamToiDa, DieuKienApDung, HanSuDung,
            CoTheApDung, MucGiamDuKien, LyDoKhongHopLe
        )
        VALUES (
            @MaVoucher, @VoucherID, @TenVoucher, @LoaiUuDai, @GiaTriUuDai,
            @GiamToiDa, @DieuKien, @HanSuDung,
            @CoTheApDung, @MucGiam, @LyDo
        );

        FETCH NEXT FROM cur_VoucherVi
            INTO @MaVoucher, @VoucherID, @TenVoucher, @LoaiUuDai, @GiaTriUuDai,
                 @GiamToiDa, @DieuKien, @HanSuDung, @MaKM, @TGBatDau, @TGKetThuc;
    END

    CLOSE cur_VoucherVi;
    DEALLOCATE cur_VoucherVi;

    RETURN;
END;
GO
