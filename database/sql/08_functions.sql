-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 2.4: HÀM XỬ LÝ DỮ LIỆU CÓ ĐIỀU KIỆN (IF/ELSE) VÀ VÒNG LẶP (WHILE/CURSOR)
-- Màn hình ứng dụng (Phần 3):
--   - Hàm 2.4.a (fn_TinhTongGiamGiaDonHang)      : /dat-hang (Giỏ hàng & Thanh toán)
--   - Hàm 2.4.b (fn_LayVoucherKhaDungChoDonHang): /dat-hang (Lọc & kiểm tra Voucher từ ví)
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

/*
-- ============================================================================
-- [ĐÃ TẠM COMMENT] 2.4.b HÀM CŨ: dbo.fn_TinhTongUuDaiViVoucher
-- Lý do: Thay bằng dbo.fn_LayVoucherKhaDungChoDonHang bên dưới để phục vụ trực tiếp
--       khu vực "Áp dụng Voucher từ ví" trên /dat-hang và kiểm tra đủ chi nhánh + món.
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
*/
GO

-- ============================================================================
-- 2.4.b HÀM 2 (MỚI): dbo.fn_LayVoucherKhaDungChoDonHang
-- Loại hàm: Multi-statement Table-Valued Function (trả về bảng)
-- Màn hình ứng dụng: /dat-hang (Drawer Giỏ hàng - khu vực "Áp dụng Voucher từ ví")
-- Input:
--   @MaDonHang : Mã đơn hàng đang chọn món trên giỏ hàng
-- Output (Bảng):
--   Liệt kê toàn bộ voucher 'ChuaSuDung' trong ví của khách đặt đơn kèm:
--   - CoTheApDung    (BIT): 1 nếu hợp lệ với đơn hàng hiện tại, 0 nếu không
--   - MucGiamDuKien  (DECIMAL): Số tiền dự kiến giảm được cho đơn hàng
--   - LyDoKhongHopLe (NVARCHAR): Lý do cụ thể nếu CoTheApDung = 0 (NULL nếu hợp lệ)
-- ============================================================================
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
    -- 1. Chuẩn hóa và kiểm tra mã đơn hàng đầu vào
    SET @MaDonHang = NULLIF(UPPER(LTRIM(RTRIM(@MaDonHang))), '');
    IF @MaDonHang IS NULL
        RETURN;

    -- 2. Lấy thông tin đơn hàng (khách hàng, chi nhánh, tổng tiền, trạng thái)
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

    -- Nếu đơn không tồn tại, là khách vãng lai (MaKH NULL), chưa có tiền hoặc đã chốt -> trả bảng rỗng
    IF @MaChiNhanh IS NULL
       OR @MaKH IS NULL
       OR @TongTien IS NULL OR @TongTien <= 0
       OR @TrangThaiDon = 'HoanThanh'
       OR @TrangThaiTT = 'DaThanhToan'
        RETURN;

    DECLARE @Today DATE         = CAST(GETDATE() AS DATE);
    DECLARE @Now   DATETIME2(0) = GETDATE();

    -- Biến tạm giữ từng dòng voucher đọc từ CURSOR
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

    -- 3. Mở CURSOR duyệt toàn bộ voucher 'ChuaSuDung' trong ví của khách hàng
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

    -- 4. Vòng lặp kiểm tra từng điều kiện áp dụng bằng IF / ELSE IF / ELSE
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
