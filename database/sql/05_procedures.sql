USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_InsertSanPham -- 2.1.a
    @MaSanPham    VARCHAR(20),
    @size         VARCHAR(20),
    @TenSanPham   NVARCHAR(150),
    @MoTa         NVARCHAR(500)  = NULL,
    @GiaGiamThem  DECIMAL(18, 2) = 0,
    @Nhan         NVARCHAR(50)   = NULL,
    @MaDanhMuc    VARCHAR(20),
    @MucGiaApDung DECIMAL(18, 2),
    @LoaiSP       VARCHAR(20),
    @DungTich     INT            = 350,
    @DinhLuong    DECIMAL(10, 2) = 100.00,
    @NgayNhap     DATE           = NULL,
    @HanSuDung    DATE           = NULL,
    @CachBaoQuan  NVARCHAR(255)  = NULL,
    @TrongLuong   DECIMAL(10, 2) = 30.00
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaSanPham  = UPPER(LTRIM(RTRIM(@MaSanPham)));
    SET @size       = LTRIM(RTRIM(@size));
    SET @TenSanPham = LTRIM(RTRIM(@TenSanPham));
    SET @MaDanhMuc  = UPPER(LTRIM(RTRIM(@MaDanhMuc)));
    SET @LoaiSP     = LTRIM(RTRIM(@LoaiSP));

    -- 1. Kiểm tra mã sản phẩm và tên sản phẩm không rỗng
    IF @MaSanPham IS NULL OR @MaSanPham = ''
       OR @TenSanPham IS NULL OR @TenSanPham = N''
    BEGIN
        THROW 50001, N'Lỗi (50001): Mã sản phẩm và Tên sản phẩm không được để trống.', 1;
    END

    -- 2. Kiểm tra size hợp lệ
    IF @size IS NULL OR @size NOT IN ('S', 'M', 'L', 'Standard')
    BEGIN
        THROW 50002, N'Lỗi (50002): Size sản phẩm không hợp lệ (chỉ chấp nhận S, M, L, Standard).', 1;
    END

    -- 3. Kiểm tra giá bán niêm yết và giá giảm thêm hợp lệ
    IF @MucGiaApDung IS NULL OR @MucGiaApDung <= 0
       OR @GiaGiamThem IS NULL OR @GiaGiamThem < 0
       OR @GiaGiamThem >= @MucGiaApDung
    BEGIN
        THROW 50003, N'Lỗi (50003): Giá niêm yết phải > 0, giá giảm thêm phải >= 0 và nhỏ hơn giá niêm yết.', 1;
    END

    -- 4. Kiểm tra khóa ngoại MaDanhMuc tồn tại trong DanhMuc
    IF NOT EXISTS (SELECT 1 FROM dbo.DanhMuc WHERE MaDanhMuc = @MaDanhMuc)
    BEGIN
        THROW 50004, N'Lỗi (50004): Mã danh mục không tồn tại trong bảng DanhMuc.', 1;
    END

    -- 5. Kiểm tra trùng khóa chính (MaSanPham, size)
    IF EXISTS (
        SELECT 1
        FROM dbo.SanPham
        WHERE MaSanPham = @MaSanPham AND size = @size
    )
    BEGIN
        THROW 50005, N'Lỗi (50005): Phiên bản sản phẩm (MaSanPham, size) đã tồn tại trong hệ thống.', 1;
    END

    -- 6. Kiểm tra loại sản phẩm và thông số chuyên biệt của bảng con
    IF @LoaiSP IS NULL OR @LoaiSP NOT IN ('DoUong', 'DoAn', 'Topping', 'Combo')
    BEGIN
        THROW 50006, N'Lỗi (50006): Loại sản phẩm không hợp lệ (chỉ chấp nhận DoUong, DoAn, Topping, Combo).', 1;
    END

    IF @LoaiSP = 'DoUong' AND (@DungTich IS NULL OR @DungTich <= 0)
    BEGIN
        THROW 50006, N'Lỗi (50006): Thức uống phải có dung tích (DungTich) > 0 ml.', 1;
    END

    IF @LoaiSP = 'DoAn'
    BEGIN
        SET @NgayNhap  = ISNULL(@NgayNhap, CAST(GETDATE() AS DATE));
        SET @HanSuDung = ISNULL(@HanSuDung, DATEADD(DAY, 7, @NgayNhap));

        IF @DinhLuong IS NULL OR @DinhLuong <= 0 OR @HanSuDung < @NgayNhap
        BEGIN
            THROW 50006, N'Lỗi (50006): Đồ ăn phải có định lượng > 0 và hạn sử dụng >= ngày nhập.', 1;
        END
    END

    IF @LoaiSP = 'Topping' AND (@TrongLuong IS NULL OR @TrongLuong <= 0)
    BEGIN
        THROW 50006, N'Lỗi (50006): Topping phải có trọng lượng (TrongLuong) > 0 gam.', 1;
    END

    -- 7. Thực thi thêm dữ liệu trong giao tác
    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.SanPham (MaSanPham, size, TenSanPham, MoTa, GiaGiamThem, Nhan, MaDanhMuc)
        VALUES (@MaSanPham, @size, @TenSanPham, @MoTa, @GiaGiamThem, @Nhan, @MaDanhMuc);

        INSERT INTO dbo.LichSuGia (MaSanPham, size, NgayCoHieuLuc, MucGiaApDung)
        VALUES (@MaSanPham, @size, CAST(GETDATE() AS DATE), @MucGiaApDung);

        IF @LoaiSP = 'DoUong'
        BEGIN
            INSERT INTO dbo.DoUong (MaSanPham, size, DungTich)
            VALUES (@MaSanPham, @size, @DungTich);
        END
        ELSE IF @LoaiSP = 'DoAn'
        BEGIN
            INSERT INTO dbo.DoAn (MaSanPham, size, DinhLuong, NgayNhap, HanSuDung, CachBaoQuan)
            VALUES (@MaSanPham, @size, @DinhLuong, @NgayNhap, @HanSuDung, @CachBaoQuan);
        END
        ELSE IF @LoaiSP = 'Topping'
        BEGIN
            INSERT INTO dbo.Topping (MaSanPham, size, TrongLuong)
            VALUES (@MaSanPham, @size, @TrongLuong);
        END
        ELSE IF @LoaiSP = 'Combo'
        BEGIN
            INSERT INTO dbo.Combo (MaCombo, size)
            VALUES (@MaSanPham, @size);
        END

        COMMIT TRANSACTION;

        -- Trả về thông tin sản phẩm vừa thêm mới
        SELECT
            sp.MaSanPham,
            sp.size,
            sp.TenSanPham,
            sp.MoTa,
            sp.GiaGiamThem,
            sp.Nhan,
            sp.MaDanhMuc,
            @MucGiaApDung AS MucGiaApDung,
            @LoaiSP       AS LoaiSP
        FROM dbo.SanPham AS sp
        WHERE sp.MaSanPham = @MaSanPham AND sp.size = @size;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UpdateSanPham -- 2.1.b
    @MaSanPham    VARCHAR(20),
    @size         VARCHAR(20),
    @TenSanPham   NVARCHAR(150),
    @MoTa         NVARCHAR(500)  = NULL,
    @GiaGiamThem  DECIMAL(18, 2) = 0,
    @Nhan         NVARCHAR(50)   = NULL,
    @MaDanhMuc    VARCHAR(20),
    @MucGiaApDung DECIMAL(18, 2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaSanPham  = UPPER(LTRIM(RTRIM(@MaSanPham)));
    SET @size       = LTRIM(RTRIM(@size));
    SET @TenSanPham = LTRIM(RTRIM(@TenSanPham));
    SET @MaDanhMuc  = UPPER(LTRIM(RTRIM(@MaDanhMuc)));

    -- 1. Kiểm tra sản phẩm tồn tại
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.SanPham
        WHERE MaSanPham = @MaSanPham AND size = @size
    )
    BEGIN
        THROW 50011, N'Lỗi (50011): Không tìm thấy phiên bản sản phẩm (MaSanPham, size) cần cập nhật.', 1;
    END

    -- 2. Kiểm tra tên sản phẩm không rỗng
    IF @TenSanPham IS NULL OR @TenSanPham = N''
    BEGIN
        THROW 50012, N'Lỗi (50012): Tên sản phẩm không được để trống.', 1;
    END

    -- 3. Kiểm tra danh mục tồn tại
    IF NOT EXISTS (SELECT 1 FROM dbo.DanhMuc WHERE MaDanhMuc = @MaDanhMuc)
    BEGIN
        THROW 50013, N'Lỗi (50013): Mã danh mục mới không tồn tại trong bảng DanhMuc.', 1;
    END

    -- 4. Kiểm tra giá giảm thêm và giá niêm yết mới (nếu có truyền)
    IF @GiaGiamThem IS NULL OR @GiaGiamThem < 0
       OR (@MucGiaApDung IS NOT NULL AND @MucGiaApDung <= 0)
    BEGIN
        THROW 50014, N'Lỗi (50014): Giá giảm thêm phải >= 0 và giá niêm yết mới (nếu cập nhật) phải > 0.', 1;
    END

    -- 5. Kiểm tra giá giảm thêm phải nhỏ hơn mức giá hiệu lực
    DECLARE @GiaHieuLuc DECIMAL(18, 2);
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);

    IF @MucGiaApDung IS NOT NULL
    BEGIN
        SET @GiaHieuLuc = @MucGiaApDung;
    END
    ELSE
    BEGIN
        SELECT TOP (1) @GiaHieuLuc = MucGiaApDung
        FROM dbo.LichSuGia
        WHERE MaSanPham = @MaSanPham
          AND size = @size
          AND NgayCoHieuLuc <= @Today
        ORDER BY NgayCoHieuLuc DESC;

        IF @GiaHieuLuc IS NULL
        BEGIN
            SELECT TOP (1) @GiaHieuLuc = MucGiaApDung
            FROM dbo.LichSuGia
            WHERE MaSanPham = @MaSanPham AND size = @size
            ORDER BY NgayCoHieuLuc DESC;
        END
    END

    IF @GiaHieuLuc IS NOT NULL AND @GiaGiamThem >= @GiaHieuLuc
    BEGIN
        THROW 50015, N'Lỗi (50015): Giá giảm thêm không được lớn hơn hoặc bằng mức giá niêm yết hiệu lực.', 1;
    END

    -- 6. Thực thi cập nhật trong một giao dịch
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.SanPham
        SET
            TenSanPham  = @TenSanPham,
            MoTa        = @MoTa,
            GiaGiamThem = @GiaGiamThem,
            Nhan        = @Nhan,
            MaDanhMuc   = @MaDanhMuc
        WHERE MaSanPham = @MaSanPham AND size = @size;

        IF @MucGiaApDung IS NOT NULL
        BEGIN
            IF EXISTS (
                SELECT 1
                FROM dbo.LichSuGia
                WHERE MaSanPham = @MaSanPham
                  AND size = @size
                  AND NgayCoHieuLuc = @Today
            )
            BEGIN
                UPDATE dbo.LichSuGia
                SET MucGiaApDung = @MucGiaApDung
                WHERE MaSanPham = @MaSanPham
                  AND size = @size
                  AND NgayCoHieuLuc = @Today;
            END
            ELSE
            BEGIN
                INSERT INTO dbo.LichSuGia (MaSanPham, size, NgayCoHieuLuc, MucGiaApDung)
                VALUES (@MaSanPham, @size, @Today, @MucGiaApDung);
            END
        END

        COMMIT TRANSACTION;

        -- Trả về bản ghi sau cập nhật
        SELECT
            sp.MaSanPham,
            sp.size,
            sp.TenSanPham,
            sp.MoTa,
            sp.GiaGiamThem,
            sp.Nhan,
            sp.MaDanhMuc,
            @GiaHieuLuc AS MucGiaHieuLuc
        FROM dbo.SanPham AS sp
        WHERE sp.MaSanPham = @MaSanPham AND sp.size = @size;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DeleteSanPham -- 2.1.c
    @MaSanPham VARCHAR(20),
    @size      VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @MaSanPham = UPPER(LTRIM(RTRIM(@MaSanPham)));
    SET @size      = LTRIM(RTRIM(@size));

    -- 1. Kiểm tra sản phẩm tồn tại
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.SanPham
        WHERE MaSanPham = @MaSanPham AND size = @size
    )
    BEGIN
        THROW 50021, N'Lỗi (50021): Không tìm thấy phiên bản sản phẩm (MaSanPham, size) cần xóa.', 1;
    END

    -- 2. Chặn xóa nếu đã phát sinh trong lịch sử đơn hàng (tận dụng IX_DongDonHang_SanPham)
    IF EXISTS (
        SELECT 1
        FROM dbo.DongDonHang
        WHERE MaSanPham = @MaSanPham AND size = @size
    )
    BEGIN
        THROW 50022, N'Lỗi (50022): Không thể xóa sản phẩm vì đã phát sinh trong lịch sử đơn hàng (DongDonHang).', 1;
    END

    -- 3. Chặn xóa nếu đang là sản phẩm thành phần của một gói Combo
    IF EXISTS (
        SELECT 1
        FROM dbo.ComboBaoGomSP
        WHERE MaSanPham = @MaSanPham AND sizeSanPham = @size
    )
    BEGIN
        THROW 50024, N'Lỗi (50024): Không thể xóa sản phẩm vì đang là thành phần trong gói Combo (ComboBaoGomSP).', 1;
    END

    -- 4. Chặn xóa nếu đang nằm trong danh sách áp dụng Voucher
    IF EXISTS (
        SELECT 1
        FROM dbo.SanPhamApDungDuocVoucher
        WHERE MaSanPham = @MaSanPham AND size = @size
    )
    BEGIN
        THROW 50025, N'Lỗi (50025): Không thể xóa sản phẩm vì đang được gắn phạm vi áp dụng Voucher (SanPhamApDungDuocVoucher).', 1;
    END

    -- 5. Chặn xóa nếu đang có ràng buộc đi kèm Topping (DoAn_Topping / DoUong_Topping)
    IF EXISTS (
        SELECT 1
        FROM dbo.DoAn_Topping
        WHERE (MaDoAn = @MaSanPham AND SizeDoAn = @size)
           OR (MaTopping = @MaSanPham AND SizeTopping = @size)
    )
    OR EXISTS (
        SELECT 1
        FROM dbo.DoUong_Topping
        WHERE (MaDoUong = @MaSanPham AND SizeDoUong = @size)
           OR (MaTopping = @MaSanPham AND SizeTopping = @size)
    )
    BEGIN
        THROW 50026, N'Lỗi (50026): Không thể xóa sản phẩm vì đang có cấu hình đi kèm Topping (DoAn_Topping / DoUong_Topping).', 1;
    END

    -- 6. Thực hiện giao dịch
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Nếu bản thân sản phẩm là gói Combo chưa từng bán, gỡ danh sách món thành phần của nó trước
        DELETE FROM dbo.ComboBaoGomSP
        WHERE MaCombo = @MaSanPham AND sizeCombo = @size;

        -- Gỡ khỏi thực đơn chi nhánh (nếu có)
        DELETE FROM dbo.ChiNhanhBaoGomSP
        WHERE MaSanPham = @MaSanPham AND size = @size;

        -- Xóa ở bảng chính SanPham (tự ON DELETE CASCADE sang DoUong/DoAn/Topping/Combo, LichSuGia, HinhAnh_SanPham)
        DELETE FROM dbo.SanPham
        WHERE MaSanPham = @MaSanPham AND size = @size;

        COMMIT TRANSACTION;

        SELECT
            @MaSanPham                         AS MaSanPhamDaXoa,
            @size                              AS SizeDaXoa,
            N'Xóa phiên bản sản phẩm thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
