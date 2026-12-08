-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 2.4: HÀM XỬ LÝ DỮ LIỆU CÓ ĐIỀU KIỆN (IF/ELSE) VÀ VÒNG LẶP (WHILE/CURSOR)
-- Màn hình ứng dụng (Phần 3):
--   - Hàm 2.4.a (fn_TinhTongGiamGiaDonHang): /dat-hang (Giỏ hàng & Thanh toán)
--   - Hàm 2.4.b (fn_TinhTongUuDaiViVoucher): /hoi-vien (Thẻ Hội Viên & Ví Voucher)
-- ============================================================================

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- 2.4.a HÀM 1: dbo.fn_TinhTongGiamGiaDonHang
-- Màn hình ứng dụng: /dat-hang (Drawer Giỏ hàng & Thanh toán)
-- Input:
--   @MaKH            : Mã khách hàng (NULL nếu khách vãng lai tại quầy)
--   @TongTien        : Tổng tiền hàng tạm tính trước giảm giá (DonHang.TongTien)
--   @DanhSachVoucher : Chuỗi các voucher cá nhân khách chọn áp dụng, cách nhau
--                      bởi dấu phẩy dạng 'MaVoucher:ID,MaVoucher:ID'
--                      (VD: 'VC_GIAM20K:1,VC_GIAM25PCT:2'; NULL hoặc '' nếu không chọn)
-- Output:
--   DECIMAL(18, 2)   : Tổng số tiền được giảm giá hợp lệ (ưu đãi hạng hội viên
--                      + cộng dồn các voucher hợp lệ, không vượt quá @TongTien).
-- ============================================================================
CREATE OR ALTER FUNCTION dbo.fn_TinhTongGiamGiaDonHang
(
    @MaKH            VARCHAR(20),
    @TongTien        DECIMAL(18, 2),
    @DanhSachVoucher NVARCHAR(MAX)
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    -- 1. Kiểm tra điều kiện đầu vào cơ bản
    IF @TongTien IS NULL OR @TongTien <= 0
        RETURN 0;

    SET @MaKH = NULLIF(UPPER(LTRIM(RTRIM(@MaKH))), '');

    DECLARE @GiamHang    DECIMAL(18, 2) = 0;
    DECLARE @GiamVoucher DECIMAL(18, 2) = 0;
    DECLARE @ConLai      DECIMAL(18, 2) = @TongTien;
    DECLARE @Today       DATE           = CAST(GETDATE() AS DATE);
    DECLARE @Now         DATETIME2(0)   = GETDATE();

    -- 2. Tính ưu đãi chiết khấu theo hạng hội viên cao nhất đang sở hữu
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

    -- 3. Dùng vòng lặp WHILE tách từng cặp 'MaVoucher:ID' và cộng dồn ưu đãi hợp lệ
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

                -- Reset biến đọc trước mỗi vòng lặp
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
                  AND (@MaKH IS NULL OR vcn.MaNguoiSoHuu = @MaKH);

                -- Kiểm tra điều kiện đơn tối thiểu và hiệu lực chiến dịch (nếu có)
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

-- ============================================================================
-- 2.4.b HÀM 2: dbo.fn_TinhTongUuDaiViVoucher
-- Màn hình ứng dụng: /hoi-vien (Hiển thị tổng ưu đãi khả dụng trên Thẻ Hội Viên
--                    và tiêu đề khu vực Ví Voucher của tôi)
-- Input:
--   @MaKH          : Mã khách hàng cần tính tổng giá trị ưu đãi khả dụng trong ví
-- Output:
--   DECIMAL(18, 2) : Tổng giá trị giảm tối đa khả dụng của toàn bộ voucher đang
--                    'ChuaSuDung', còn hạn sử dụng và thỏa điều kiện chiến dịch
--                    + hạng hội viên của khách hàng.
-- ============================================================================
CREATE OR ALTER FUNCTION dbo.fn_TinhTongUuDaiViVoucher
(
    @MaKH VARCHAR(20)
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    SET @MaKH = UPPER(LTRIM(RTRIM(@MaKH)));

    -- 1. Nếu khách hàng không tồn tại -> trả về 0
    IF @MaKH IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KhachHang WHERE MaKH = @MaKH)
        RETURN 0;

    DECLARE @TongUuDai   DECIMAL(18, 2) = 0;
    DECLARE @Today       DATE           = CAST(GETDATE() AS DATE);
    DECLARE @Now         DATETIME2(0)   = GETDATE();

    DECLARE @HanSuDung   DATE;
    DECLARE @LoaiUuDai   VARCHAR(20);
    DECLARE @GiaTriUuDai DECIMAL(18, 2);
    DECLARE @GiamToiDa   DECIMAL(18, 2);
    DECLARE @MaKM        VARCHAR(20);
    DECLARE @TGBatDau    DATETIME2(0);
    DECLARE @TGKetThuc   DATETIME2(0);
    DECLARE @HopLeKM     BIT;

    -- 2. Duyệt từng voucher chưa sử dụng của khách hàng bằng CURSOR + WHILE
    DECLARE cur_ViVoucher CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            vcn.HanSuDung,
            v.LoaiUuDai,
            v.GiaTriUuDai,
            v.SoTienGiamToiDa,
            v.MaKM,
            cd.ThoiGianBatDau,
            cd.ThoiGianKetThuc
        FROM dbo.VoucherCaNhan AS vcn
        INNER JOIN dbo.Voucher AS v
            ON vcn.MaVoucher = v.MaVoucher
        LEFT JOIN dbo.ChienDichKhuyenMai AS cd
            ON v.MaKM = cd.MaKM
        WHERE vcn.MaNguoiSoHuu = @MaKH
          AND vcn.TrangThai = 'ChuaSuDung';

    OPEN cur_ViVoucher;
    FETCH NEXT FROM cur_ViVoucher
        INTO @HanSuDung, @LoaiUuDai, @GiaTriUuDai, @GiamToiDa, @MaKM, @TGBatDau, @TGKetThuc;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Lọc bỏ voucher quá hạn sử dụng dù trạng thái chưa được quét sang 'HetHan'
        IF @HanSuDung >= @Today
        BEGIN
            SET @HopLeKM = 1;

            -- Kiểm tra điều kiện hiệu lực chiến dịch và hạng hội viên (nếu là voucher chiến dịch)
            IF @MaKM IS NOT NULL
            BEGIN
                IF @TGBatDau IS NULL OR @Now < @TGBatDau OR @Now > @TGKetThuc
                    SET @HopLeKM = 0;
                ELSE IF NOT EXISTS (
                    SELECT 1
                    FROM dbo.ThuocHang AS th
                    INNER JOIN dbo.KhuyenMai_HoiVien AS kmhv
                        ON th.MaHang = kmhv.MaHang
                    WHERE th.MaKH = @MaKH AND kmhv.MaKM = @MaKM
                )
                    SET @HopLeKM = 0;
            END

            -- Cộng dồn giá trị ưu đãi theo loại ưu đãi (PhanTram dùng trần SoTienGiamToiDa; TienCoDinh dùng GiaTriUuDai)
            IF @HopLeKM = 1
            BEGIN
                IF @LoaiUuDai = 'PhanTram'
                BEGIN
                    IF @GiamToiDa > 0
                        SET @TongUuDai = @TongUuDai + @GiamToiDa;
                END
                ELSE
                BEGIN
                    SET @TongUuDai = @TongUuDai + @GiaTriUuDai;
                END
            END
        END

        FETCH NEXT FROM cur_ViVoucher
            INTO @HanSuDung, @LoaiUuDai, @GiaTriUuDai, @GiamToiDa, @MaKM, @TGBatDau, @TGKetThuc;
    END

    CLOSE cur_ViVoucher;
    DEALLOCATE cur_ViVoucher;

    RETURN @TongUuDai;
END;
GO
