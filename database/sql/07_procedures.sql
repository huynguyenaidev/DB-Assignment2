-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- PHẦN 2.3: THỦ TỤC XỬ LÝ DỮ LIỆU CÓ ĐIỀU KIỆN (IF/ELSE) VÀ VÒNG LẶP (WHILE/CURSOR)
-- Màn hình ứng dụng (Phần 3 - Yêu cầu 3): /hoi-vien
-- Quy ước mã lỗi THROW:
--   - 50051..50057: sp_DoiDiemVaNangHang
--   - 50061..50062: sp_BaoCaoHoatDongHoiVien
-- ============================================================================

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- 2.3.a THỦ TỤC 1: sp_DoiDiemVaNangHang
-- Màn hình ứng dụng: /hoi-vien (Trung tâm Đổi điểm lấy Voucher & Thẻ Hội Viên)
-- Mục đích:
--   1. Kiểm tra tính hợp lệ của giao dịch đổi điểm lấy @SoLuongDoi voucher
--      (khách hàng, voucher, voucher cho phép đổi điểm, điều kiện chiến dịch &
--      hạng hội viên, hạn mức phát hành, số dư điểm thưởng).
--   2. Dùng vòng lặp WHILE để cấp phát lần lượt @SoLuongDoi bản ghi
--      VoucherCaNhan với ID tự tăng liên tiếp.
--   3. Trừ điểm thưởng của khách hàng và dùng CURSOR + WHILE duyệt bảng
--      HangHoiVien để tự động đồng bộ nâng hạng vào ThuocHang nếu DiemTichLuy
--      đã đạt các mốc hạng mới.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_DoiDiemVaNangHang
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

    -- 1. Kiểm tra tham số số lượng đổi và thời hạn hiệu lực
    IF @SoLuongDoi IS NULL OR @SoLuongDoi <= 0
       OR @SoNgayHieuLuc IS NULL OR @SoNgayHieuLuc <= 0
    BEGIN
        THROW 50051, N'Lỗi (50051): Số lượng voucher đổi và số ngày hiệu lực phải lớn hơn 0.', 1;
    END

    -- 2. Kiểm tra khách hàng tồn tại và lấy điểm hiện tại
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

    -- 3. Kiểm tra voucher gốc tồn tại và lấy thông tin cấu hình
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

    -- 4. Kiểm tra voucher có thuộc loại cho phép đổi bằng điểm thưởng không
    IF @SoDiemCanDoi <= 0
    BEGIN
        THROW 50054, N'Lỗi (50054): Voucher này là voucher tặng sự kiện (SoDiemCanDoi = 0), không hỗ trợ đổi bằng điểm thưởng.', 1;
    END

    -- 5. Nếu voucher thuộc chiến dịch khuyến mãi: kiểm tra hiệu lực thời gian và điều kiện hạng hội viên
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

    -- 6. Kiểm tra đủ điểm thưởng
    DECLARE @TongDiemCan INT = @SoDiemCanDoi * @SoLuongDoi;

    IF @DiemThuong < @TongDiemCan
    BEGIN
        THROW 50057, N'Lỗi (50057): Khách hàng không đủ điểm thưởng để đổi số lượng voucher yêu cầu.', 1;
    END

    -- Bảng tạm lưu danh sách voucher cá nhân vừa cấp để trả về cho màn hình /hoi-vien
    DECLARE @VoucherMoi TABLE (
        MaVoucher  VARCHAR(30),
        ID         INT,
        TenVoucher NVARCHAR(150),
        NgayNhan   DATE,
        HanSuDung  DATE,
        TrangThai  VARCHAR(20)
    );

    DECLARE @SoHangMoiNang INT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 7. Kiểm tra hạn mức phát hành (khóa chống tranh chấp khi phát hành đồng thời)
        DECLARE @SoDaPhatHanh INT;
        SELECT @SoDaPhatHanh = COUNT(*)
        FROM dbo.VoucherCaNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaVoucher = @MaVoucher;

        IF @TongSoLuongPhatHanh > 0 AND (@SoDaPhatHanh + @SoLuongDoi) > @TongSoLuongPhatHanh
        BEGIN
            THROW 50056, N'Lỗi (50056): Vượt quá tổng số lượng phát hành tối đa (TongSoLuongPhatHanh) của voucher.', 1;
        END

        -- 8. Vòng lặp WHILE cấp phát lần lượt @SoLuongDoi voucher cá nhân với ID tự tăng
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

        -- 9. Trừ điểm thưởng của khách hàng
        UPDATE dbo.KhachHang
        SET DiemThuong = DiemThuong - @TongDiemCan
        WHERE MaKH = @MaKH;

        /*
        -- 10. Vòng lặp CURSOR + WHILE tự động đồng bộ nâng hạng hội viên nếu DiemTichLuy đạt mốc mới
        -- (Đã tạm comment vì việc đồng bộ hạng tự động đã chuyển sang trigger dbo.trg_KhachHang_DongBoHang ở 09_app_triggers.sql)
        DECLARE @MaHangMoi VARCHAR(20);

        DECLARE cur_HangMoi CURSOR LOCAL FAST_FORWARD FOR
            SELECT h.MaHang
            FROM dbo.HangHoiVien AS h
            WHERE h.DiemTichLuyToiThieu <= @DiemTichLuy
              AND NOT EXISTS (
                  SELECT 1
                  FROM dbo.ThuocHang AS th
                  WHERE th.MaKH = @MaKH AND th.MaHang = h.MaHang
              )
            ORDER BY h.DiemTichLuyToiThieu ASC;

        OPEN cur_HangMoi;
        FETCH NEXT FROM cur_HangMoi INTO @MaHangMoi;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            INSERT INTO dbo.ThuocHang (MaKH, MaHang, ThoiDiemLenHang)
            VALUES (@MaKH, @MaHangMoi, GETDATE());

            SET @SoHangMoiNang = @SoHangMoiNang + 1;
            FETCH NEXT FROM cur_HangMoi INTO @MaHangMoi;
        END

        CLOSE cur_HangMoi;
        DEALLOCATE cur_HangMoi;
        */

        COMMIT TRANSACTION;

        -- Tập kết quả 1: Thông tin hội viên sau khi đổi điểm & đồng bộ hạng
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
            )                     AS HangHienTai,
            @SoHangMoiNang        AS SoHangMoiDuocNang
        FROM dbo.KhachHang AS kh
        INNER JOIN dbo.NguoiDung AS nd ON kh.MaKH = nd.MaNguoiDung
        WHERE kh.MaKH = @MaKH;

        -- Tập kết quả 2: Danh sách voucher cá nhân vừa cấp phát
        SELECT MaVoucher, ID, TenVoucher, NgayNhan, HanSuDung, TrangThai
        FROM @VoucherMoi
        ORDER BY ID ASC;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_HangMoi') >= -1
        BEGIN
            IF CURSOR_STATUS('local', 'cur_HangMoi') >= 0
                CLOSE cur_HangMoi;
            DEALLOCATE cur_HangMoi;
        END

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- ============================================================================
-- 2.3.b THỦ TỤC 2: sp_BaoCaoHoatDongHoiVien
-- Màn hình ứng dụng: /hoi-vien (Lịch sử chi tiêu & tích điểm hội viên)
-- Mục đích:
--   Tổng hợp lịch sử mua hàng đã thanh toán của một hội viên trong khoảng thời
--   gian [@TuNgay, @DenNgay]. Dùng CURSOR + WHILE duyệt từng đơn hàng để tính
--   số lượng món, số tiền tiết kiệm từ voucher, số tiền thực trả, phân loại
--   quy mô từng đơn hàng và xếp hạng mức độ gắn bó của hội viên trong kỳ.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_BaoCaoHoatDongHoiVien
    @MaKH   VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE
AS
BEGIN
    SET NOCOUNT ON;

    SET @MaKH = UPPER(LTRIM(RTRIM(@MaKH)));

    -- 1. Kiểm tra khách hàng tồn tại
    DECLARE @HoTen NVARCHAR(101);
    SELECT @HoTen = nd.Ho + N' ' + nd.Ten
    FROM dbo.KhachHang AS kh
    INNER JOIN dbo.NguoiDung AS nd ON kh.MaKH = nd.MaNguoiDung
    WHERE kh.MaKH = @MaKH;

    IF @HoTen IS NULL
    BEGIN
        THROW 50061, N'Lỗi (50061): Không tìm thấy mã khách hàng trong bảng KhachHang.', 1;
    END

    -- 2. Kiểm tra khoảng thời gian hợp lệ
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
    BEGIN
        THROW 50062, N'Lỗi (50062): Khoảng thời gian báo cáo không hợp lệ (TuNgay và DenNgay không được rỗng và TuNgay <= DenNgay).', 1;
    END

    -- Biến bảng lưu chi tiết từng đơn hàng sau khi xử lý qua vòng lặp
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

    -- Biến tích lũy toàn kỳ
    DECLARE @TongSoDon       INT            = 0;
    DECLARE @TongSoMon       INT            = 0;
    DECLARE @TongTienHangKy  DECIMAL(18, 2) = 0;
    DECLARE @TongTietKiemKy  DECIMAL(18, 2) = 0;
    DECLARE @TongThucTraKy   DECIMAL(18, 2) = 0;
    DECLARE @TongDiemTichKy  INT            = 0;

    -- Biến đọc từng dòng từ CURSOR
    DECLARE @MaDonHang       VARCHAR(20);
    DECLARE @ThoiGianDat     DATETIME2(0);
    DECLARE @TenChiNhanh     NVARCHAR(150);
    DECLARE @TongTien        DECIMAL(18, 2);
    DECLARE @DiemNhanDuoc    INT;
    DECLARE @SoLuongMon      INT;
    DECLARE @TienGiamVoucher DECIMAL(18, 2);
    DECLARE @TienThucTra     DECIMAL(18, 2);
    DECLARE @PhanLoaiDon     NVARCHAR(50);

    -- 3. Mở CURSOR duyệt các đơn hàng đã thanh toán của @MaKH trong khoảng ngày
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

        IF @TongTien > @TienGiamVoucher
            SET @TienThucTra = @TongTien - @TienGiamVoucher;
        ELSE
            SET @TienThucTra = 0;

        -- Phân loại quy mô đơn hàng bằng IF / ELSE IF / ELSE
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

    -- 4. Xếp loại mức độ gắn bó của hội viên trong kỳ báo cáo
    DECLARE @XepLoaiHoiVien NVARCHAR(50);

    IF @TongSoDon = 0
        SET @XepLoaiHoiVien = N'Chưa phát sinh giao dịch';
    ELSE IF @TongTienHangKy >= 2000000
        SET @XepLoaiHoiVien = N'Khách hàng VIP';
    ELSE IF @TongTienHangKy >= 500000
        SET @XepLoaiHoiVien = N'Khách hàng thân thiết';
    ELSE
        SET @XepLoaiHoiVien = N'Khách hàng tiềm năng';

    -- Tập kết quả 1: Báo cáo tổng hợp hoạt động hội viên trong kỳ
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

    -- Tập kết quả 2: Danh sách chi tiết các đơn hàng hợp lệ trong kỳ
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
