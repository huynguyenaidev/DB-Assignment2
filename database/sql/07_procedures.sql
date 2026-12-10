USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 2.3.a. Đổi điểm thưởng lấy voucher.
CREATE OR ALTER PROCEDURE dbo.sp_DoiDiemLayVoucher
    @MaKH          VARCHAR(20),
    @MaVoucher     VARCHAR(30),
    @SoLuongDoi    INT = 1,
    @SoNgayHieuLuc INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaKH      = UPPER(LTRIM(RTRIM(@MaKH)));
    SET @MaVoucher = UPPER(LTRIM(RTRIM(@MaVoucher)));

    IF @SoLuongDoi IS NULL OR @SoLuongDoi <= 0
       OR @SoNgayHieuLuc IS NULL OR @SoNgayHieuLuc <= 0
    BEGIN
        THROW 50051, N'Lỗi (50051): Số lượng voucher đổi và số ngày hiệu lực phải lớn hơn 0.', 1;
    END

    DECLARE @DiemThuong  INT;
    DECLARE @DiemTichLuy INT;

    SELECT
        @DiemThuong  = DiemThuong,
        @DiemTichLuy = DiemTichLuy
    FROM dbo.KhachHang
    WHERE MaKH = @MaKH;

    IF @DiemThuong IS NULL
    BEGIN
        THROW 50052, N'Lỗi (50052): Không tìm thấy khách hàng trong bảng KhachHang.', 1;
    END

    DECLARE @SoDiemCanDoi        INT;
    DECLARE @TongSoLuongPhatHanh INT;
    DECLARE @MaKM                VARCHAR(20);
    DECLARE @TenVoucher          NVARCHAR(150);

    SELECT
        @SoDiemCanDoi        = SoDiemCanDoi,
        @TongSoLuongPhatHanh = TongSoLuongPhatHanh,
        @MaKM                = MaKM,
        @TenVoucher          = TenVoucher
    FROM dbo.Voucher
    WHERE MaVoucher = @MaVoucher;

    IF @TenVoucher IS NULL
    BEGIN
        THROW 50053, N'Lỗi (50053): Mã voucher không tồn tại trong bảng Voucher.', 1;
    END

    IF @SoDiemCanDoi <= 0
    BEGIN
        THROW 50054, N'Lỗi (50054): Voucher này là voucher tặng sự kiện (SoDiemCanDoi = 0), không hỗ trợ đổi bằng điểm thưởng.', 1;
    END

    IF @MaKM IS NOT NULL
    BEGIN
        DECLARE @Now DATETIME2(0) = GETDATE();

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.ChienDichKhuyenMai
            WHERE MaKM = @MaKM
              AND @Now BETWEEN ThoiGianBatDau AND ThoiGianKetThuc
        )
        BEGIN
            THROW 50055, N'Lỗi (50055): Chiến dịch khuyến mãi của voucher này đã hết hạn hoặc chưa bắt đầu.', 1;
        END

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.ThuocHang AS th
            INNER JOIN dbo.KhuyenMai_HoiVien AS kmhv
                ON th.MaHang = kmhv.MaHang
            WHERE th.MaKH = @MaKH
              AND kmhv.MaKM = @MaKM
        )
        BEGIN
            THROW 50055, N'Lỗi (50055): Hạng hội viên hiện tại của khách hàng không thuộc phạm vi áp dụng của chiến dịch khuyến mãi.', 1;
        END
    END

    DECLARE @TongDiemCan INT = @SoDiemCanDoi * @SoLuongDoi;

    IF @DiemThuong < @TongDiemCan
    BEGIN
        THROW 50057, N'Lỗi (50057): Khách hàng không đủ điểm thưởng để đổi số lượng voucher yêu cầu.', 1;
    END

    DECLARE @VoucherMoi TABLE (
        MaVoucher  VARCHAR(30),
        ID         INT,
        TenVoucher NVARCHAR(150),
        NgayNhan   DATE,
        HanSuDung  DATE,
        TrangThai  VARCHAR(20)
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Giữ khóa đến khi cấp phiếu xong để hai lượt đổi không dùng chung suất còn lại.
        DECLARE @SoDaPhatHanh INT;
        SELECT @SoDaPhatHanh = COUNT(*)
        FROM dbo.VoucherCaNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaVoucher = @MaVoucher;

        IF @TongSoLuongPhatHanh > 0 AND (@SoDaPhatHanh + @SoLuongDoi) > @TongSoLuongPhatHanh
        BEGIN
            THROW 50056, N'Lỗi (50056): Vượt quá tổng số lượng phát hành tối đa (TongSoLuongPhatHanh) của voucher.', 1;
        END

        DECLARE @NextID INT;
        SELECT @NextID = ISNULL(MAX(ID), 0) + 1
        FROM dbo.VoucherCaNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaVoucher = @MaVoucher;

        DECLARE @NgayNhan  DATE = CAST(GETDATE() AS DATE);
        DECLARE @HanSuDung DATE = DATEADD(DAY, @SoNgayHieuLuc, @NgayNhan);
        DECLARE @i         INT  = 1;

        WHILE @i <= @SoLuongDoi
        BEGIN
            INSERT INTO dbo.VoucherCaNhan (
                MaVoucher, ID, NgayNhan, HanSuDung, TrangThai,
                MaNguoiSoHuu, MaDonHang, SoTienThucGiam
            )
            VALUES (
                @MaVoucher, @NextID, @NgayNhan, @HanSuDung, 'ChuaSuDung',
                @MaKH, NULL, 0
            );

            INSERT INTO @VoucherMoi (MaVoucher, ID, TenVoucher, NgayNhan, HanSuDung, TrangThai)
            VALUES (@MaVoucher, @NextID, @TenVoucher, @NgayNhan, @HanSuDung, 'ChuaSuDung');

            SET @NextID = @NextID + 1;
            SET @i = @i + 1;
        END

        UPDATE dbo.KhachHang
        SET DiemThuong = DiemThuong - @TongDiemCan
        WHERE MaKH = @MaKH;

        COMMIT TRANSACTION;

        SELECT
            kh.MaKH,
            nd.Ho + N' ' + nd.Ten AS HoTen,
            @TongDiemCan          AS SoDiemDaTru,
            kh.DiemThuong         AS DiemThuongConLai,
            kh.DiemTichLuy,
            (
                SELECT TOP (1) h.TenHang
                FROM dbo.ThuocHang AS th
                INNER JOIN dbo.HangHoiVien AS h ON th.MaHang = h.MaHang
                WHERE th.MaKH = kh.MaKH
                ORDER BY h.DiemTichLuyToiThieu DESC
            )                     AS HangHienTai
        FROM dbo.KhachHang AS kh
        INNER JOIN dbo.NguoiDung AS nd ON kh.MaKH = nd.MaNguoiDung
        WHERE kh.MaKH = @MaKH;

        SELECT MaVoucher, ID, TenVoucher, NgayNhan, HanSuDung, TrangThai
        FROM @VoucherMoi
        ORDER BY ID ASC;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 2.3.b. Tổng hợp các đơn đã thanh toán trong kỳ.
CREATE OR ALTER PROCEDURE dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH   VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaKH = UPPER(LTRIM(RTRIM(@MaKH)));

    DECLARE @HoTen NVARCHAR(101);
    SELECT @HoTen = nd.Ho + N' ' + nd.Ten
    FROM dbo.KhachHang AS kh
    INNER JOIN dbo.NguoiDung AS nd ON kh.MaKH = nd.MaNguoiDung
    WHERE kh.MaKH = @MaKH;

    IF @HoTen IS NULL
    BEGIN
        THROW 50061, N'Lỗi (50061): Không tìm thấy mã khách hàng trong bảng KhachHang.', 1;
    END

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
    BEGIN
        THROW 50062, N'Lỗi (50062): Khoảng thời gian báo cáo không hợp lệ (TuNgay và DenNgay không được rỗng và TuNgay <= DenNgay).', 1;
    END

    DECLARE @ChiTietDon TABLE (
        MaDonHang       VARCHAR(20),
        ThoiGianDat     DATETIME2(0),
        TenChiNhanh     NVARCHAR(150),
        SoLuongMon      INT,
        TongTienHang    DECIMAL(18, 2),
        TienGiamVoucher DECIMAL(18, 2),
        TienThucTra     DECIMAL(18, 2),
        DiemNhanDuoc    INT,
        PhanLoaiDon     NVARCHAR(50)
    );

    DECLARE @TongSoDon       INT            = 0;
    DECLARE @TongSoMon       INT            = 0;
    DECLARE @TongTienHangKy  DECIMAL(18, 2) = 0;
    DECLARE @TongTietKiemKy  DECIMAL(18, 2) = 0;
    DECLARE @TongThucTraKy   DECIMAL(18, 2) = 0;
    DECLARE @TongDiemTichKy  INT            = 0;

    DECLARE @MaDonHang       VARCHAR(20);
    DECLARE @ThoiGianDat     DATETIME2(0);
    DECLARE @TenChiNhanh     NVARCHAR(150);
    DECLARE @TongTien        DECIMAL(18, 2);
    DECLARE @DiemNhanDuoc    INT;
    DECLARE @SoLuongMon      INT;
    DECLARE @TienGiamVoucher DECIMAL(18, 2);
    DECLARE @TienThucTra     DECIMAL(18, 2);
    DECLARE @PhanLoaiDon     NVARCHAR(50);

    DECLARE cur_DonHang CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            dh.MaDonHang,
            dh.ThoiGianDat,
            cn.TenChiNhanh,
            dh.TongTien,
            dh.DiemTichLuyNhanDuoc
        FROM dbo.DonHang AS dh
        INNER JOIN dbo.ChiNhanh AS cn
            ON dh.MaChiNhanh = cn.MaChiNhanh
        WHERE dh.MaKH = @MaKH
          AND dh.TrangThaiThanhToan = 'DaThanhToan'
          AND CAST(dh.ThoiGianDat AS DATE) BETWEEN @TuNgay AND @DenNgay
        ORDER BY dh.ThoiGianDat DESC;

    DECLARE @TienGiamHang DECIMAL(18, 2);
    OPEN cur_DonHang;
    FETCH NEXT FROM cur_DonHang INTO @MaDonHang, @ThoiGianDat, @TenChiNhanh, @TongTien, @DiemNhanDuoc;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @SoLuongMon = ISNULL(SUM(SoLuong), 0)
        FROM dbo.DongDonHang
        WHERE MaDonHang = @MaDonHang;

        SELECT @TienGiamVoucher = ISNULL(SUM(SoTienThucGiam), 0)
        FROM dbo.VoucherCaNhan
        WHERE MaDonHang = @MaDonHang
          AND TrangThai = 'DaSuDung';

        SET @TienGiamHang = COALESCE((
            SELECT TOP (1) ROUND(@TongTien * h.TiLeChietKhau / 100.0, 0)
            FROM dbo.ThuocHang AS th
            JOIN dbo.HangHoiVien AS h ON h.MaHang = th.MaHang
            WHERE th.MaKH = @MaKH AND th.ThoiDiemLenHang <= @ThoiGianDat
            ORDER BY th.ThoiDiemLenHang DESC, h.DiemTichLuyToiThieu DESC, h.MaHang
        ), 0);

        SET @TienThucTra = @TongTien - @TienGiamHang - @TienGiamVoucher;
        IF @TienThucTra < 0 SET @TienThucTra = 0;

        -- Xếp loại đơn theo tiền hàng trước giảm.
        IF @TongTien >= 500000
            SET @PhanLoaiDon = N'Đơn giá trị cao';
        ELSE IF @TongTien >= 100000
            SET @PhanLoaiDon = N'Đơn trung bình';
        ELSE
            SET @PhanLoaiDon = N'Đơn nhỏ';

        INSERT INTO @ChiTietDon (
            MaDonHang, ThoiGianDat, TenChiNhanh, SoLuongMon,
            TongTienHang, TienGiamVoucher, TienThucTra, DiemNhanDuoc, PhanLoaiDon
        )
        VALUES (
            @MaDonHang, @ThoiGianDat, @TenChiNhanh, @SoLuongMon,
            @TongTien, @TienGiamVoucher, @TienThucTra, @DiemNhanDuoc, @PhanLoaiDon
        );

        SET @TongSoDon      = @TongSoDon + 1;
        SET @TongSoMon      = @TongSoMon + @SoLuongMon;
        SET @TongTienHangKy = @TongTienHangKy + @TongTien;
        SET @TongTietKiemKy = @TongTietKiemKy + @TienGiamVoucher;
        SET @TongThucTraKy  = @TongThucTraKy + @TienThucTra;
        SET @TongDiemTichKy = @TongDiemTichKy + @DiemNhanDuoc;

        FETCH NEXT FROM cur_DonHang INTO @MaDonHang, @ThoiGianDat, @TenChiNhanh, @TongTien, @DiemNhanDuoc;
    END

    CLOSE cur_DonHang;
    DEALLOCATE cur_DonHang;

    DECLARE @XepLoaiHoiVien NVARCHAR(50);

    IF @TongSoDon = 0
        SET @XepLoaiHoiVien = N'Chưa phát sinh giao dịch';
    ELSE IF @TongTienHangKy >= 2000000
        SET @XepLoaiHoiVien = N'Khách hàng VIP';
    ELSE IF @TongTienHangKy >= 500000
        SET @XepLoaiHoiVien = N'Khách hàng thân thiết';
    ELSE
        SET @XepLoaiHoiVien = N'Khách hàng tiềm năng';

    SELECT
        @MaKH           AS MaKH,
        @HoTen          AS HoTen,
        @TuNgay         AS TuNgay,
        @DenNgay        AS DenNgay,
        @TongSoDon      AS TongSoDonDaThanhToan,
        @TongSoMon      AS TongSoLuongMon,
        @TongTienHangKy AS TongTienHang,
        @TongTietKiemKy AS TongTienGiamVoucher,
        @TongThucTraKy  AS TongTienThucTra,
        @TongDiemTichKy AS TongDiemTichLuyTrongKy,
        @XepLoaiHoiVien AS XepLoaiHoatDong;

    SELECT
        MaDonHang,
        ThoiGianDat,
        TenChiNhanh,
        SoLuongMon,
        TongTienHang,
        TienGiamVoucher,
        TienThucTra,
        DiemNhanDuoc,
        PhanLoaiDon
    FROM @ChiTietDon
    ORDER BY ThoiGianDat DESC;
END;
GO
