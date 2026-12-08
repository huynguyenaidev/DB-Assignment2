-- ============================================================================
-- BÀI TẬP LỚN SỐ 2 - HỆ CƠ SỞ DỮ LIỆU (SQL Server / T-SQL)
-- Chủ đề: Hệ thống phần mềm quản lý đặt đồ ăn thức uống cho quán cafe
-- Ánh xạ đầy đủ 31 bảng từ BTL1 (Mục 6 - Mapping) & ràng buộc theo Mục 1.1
-- ============================================================================

IF DB_ID(N'AssignmentDB') IS NULL
BEGIN
    CREATE DATABASE AssignmentDB;
END
GO

USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================================
-- PHẦN 1: TẠO CÁC BẢNG DỮ LIỆU (31 BẢNG)
-- ============================================================================

-- 1. ChiNhanh (FK MaQuanLy -> NhanVien được thêm sau để tránh tham chiếu vòng)
CREATE TABLE ChiNhanh (
    MaChiNhanh   VARCHAR(20)    NOT NULL,
    TenChiNhanh  NVARCHAR(150)  NOT NULL,
    DiaChi       NVARCHAR(255)  NOT NULL,
    TrangThai    VARCHAR(20)    NOT NULL CONSTRAINT DF_ChiNhanh_TrangThai DEFAULT 'DangMoBan',
    KinhDo       DECIMAL(9, 6)  NULL,
    ViDo         DECIMAL(9, 6)  NULL,
    GioMoCua     TIME(0)        NOT NULL,
    GioDongCua   TIME(0)        NOT NULL,
    MaQuanLy     VARCHAR(20)    NULL,
    NgayBoNhiem  DATE           NULL,
    CONSTRAINT PK_ChiNhanh PRIMARY KEY (MaChiNhanh)
);
GO

-- 2. ChiNhanh_SDT
CREATE TABLE ChiNhanh_SDT (
    MaChiNhanh  VARCHAR(20)  NOT NULL,
    SDT         VARCHAR(15)  NOT NULL,
    CONSTRAINT PK_ChiNhanh_SDT PRIMARY KEY (MaChiNhanh, SDT),
    CONSTRAINT FK_ChiNhanh_SDT_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh) ON DELETE CASCADE
);
GO

-- 3. CaLamViec
CREATE TABLE CaLamViec (
    NgayTruc  DATE         NOT NULL,
    KhungGio  VARCHAR(30)  NOT NULL,
    CONSTRAINT PK_CaLamViec PRIMARY KEY (NgayTruc, KhungGio)
);
GO

-- 4. NguoiDung
CREATE TABLE NguoiDung (
    MaNguoiDung      VARCHAR(20)    NOT NULL,
    Username         VARCHAR(50)    NOT NULL,
    Password         VARCHAR(255)   NOT NULL,
    NgayTaoTaiKhoan  DATETIME2(0)   NOT NULL CONSTRAINT DF_NguoiDung_NgayTao DEFAULT GETDATE(),
    Ho               NVARCHAR(50)   NOT NULL,
    Ten              NVARCHAR(50)   NOT NULL,
    NgaySinh         DATE           NULL,
    GioiTinh         NVARCHAR(10)   NULL,
    SoNha            NVARCHAR(50)   NULL,
    TenDuong         NVARCHAR(100)  NULL,
    PhuongXa         NVARCHAR(100)  NULL,
    TinhTP           NVARCHAR(100)  NULL,
    CONSTRAINT PK_NguoiDung PRIMARY KEY (MaNguoiDung),
    CONSTRAINT UQ_NguoiDung_Username UNIQUE (Username)
);
GO

-- 5. NguoiDung_SDT
CREATE TABLE NguoiDung_SDT (
    MaNguoiDung  VARCHAR(20)  NOT NULL,
    SDT          VARCHAR(15)  NOT NULL,
    CONSTRAINT PK_NguoiDung_SDT PRIMARY KEY (MaNguoiDung, SDT),
    CONSTRAINT FK_NguoiDung_SDT_NguoiDung FOREIGN KEY (MaNguoiDung)
        REFERENCES NguoiDung(MaNguoiDung) ON DELETE CASCADE
);
GO

-- 6. NhanVien
CREATE TABLE NhanVien (
    MaNV            VARCHAR(20)   NOT NULL,
    CCCD            VARCHAR(12)   NOT NULL,
    NgayVaoLam      DATE          NOT NULL,
    TrangThai       VARCHAR(20)   NOT NULL CONSTRAINT DF_NhanVien_TrangThai DEFAULT 'DangLam',
    MaChiNhanh      VARCHAR(20)   NOT NULL,
    MaNguoiGiamSat  VARCHAR(20)   NULL,
    CONSTRAINT PK_NhanVien PRIMARY KEY (MaNV),
    CONSTRAINT UQ_NhanVien_CCCD UNIQUE (CCCD),
    CONSTRAINT FK_NhanVien_NguoiDung FOREIGN KEY (MaNV)
        REFERENCES NguoiDung(MaNguoiDung),
    CONSTRAINT FK_NhanVien_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh),
    CONSTRAINT FK_NhanVien_GiamSat FOREIGN KEY (MaNguoiGiamSat)
        REFERENCES NhanVien(MaNV)
);
GO

-- Bổ sung FK và ràng buộc 1-1 cho ChiNhanh.MaQuanLy -> NhanVien(MaNV)
ALTER TABLE ChiNhanh
ADD CONSTRAINT FK_ChiNhanh_QuanLy FOREIGN KEY (MaQuanLy)
    REFERENCES NhanVien(MaNV);
GO

CREATE UNIQUE INDEX UQ_ChiNhanh_MaQuanLy
ON ChiNhanh(MaQuanLy)
WHERE MaQuanLy IS NOT NULL;
GO

-- 7. NhanVien_BangCap
CREATE TABLE NhanVien_BangCap (
    MaNV          VARCHAR(20)    NOT NULL,
    BangCap       NVARCHAR(100)  NOT NULL,
    TenChungChi   NVARCHAR(150)  NOT NULL,
    NamCap        INT            NOT NULL,
    CONSTRAINT PK_NhanVien_BangCap PRIMARY KEY (MaNV, BangCap),
    CONSTRAINT FK_NhanVien_BangCap_NhanVien FOREIGN KEY (MaNV)
        REFERENCES NhanVien(MaNV) ON DELETE CASCADE
);
GO

-- 8. PhanCongCa
CREATE TABLE PhanCongCa (
    MaNV           VARCHAR(20)    NOT NULL,
    NgayTruc       DATE           NOT NULL,
    KhungGio       VARCHAR(30)    NOT NULL,
    MaChiNhanh     VARCHAR(20)    NOT NULL,
    TrangThai      VARCHAR(30)    NOT NULL CONSTRAINT DF_PhanCongCa_TrangThai DEFAULT 'DaPhanCong',
    GhiChu         NVARCHAR(255)  NULL,
    VaiTroTrongCa  NVARCHAR(50)   NOT NULL,
    CONSTRAINT PK_PhanCongCa PRIMARY KEY (MaNV, NgayTruc, KhungGio),
    CONSTRAINT FK_PhanCongCa_NhanVien FOREIGN KEY (MaNV)
        REFERENCES NhanVien(MaNV),
    CONSTRAINT FK_PhanCongCa_CaLamViec FOREIGN KEY (NgayTruc, KhungGio)
        REFERENCES CaLamViec(NgayTruc, KhungGio),
    CONSTRAINT FK_PhanCongCa_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh)
);
GO

-- 9. HangHoiVien
CREATE TABLE HangHoiVien (
    MaHang               VARCHAR(20)   NOT NULL,
    TenHang              NVARCHAR(50)  NOT NULL,
    DiemTichLuyToiThieu  INT           NOT NULL,
    TiLeChietKhau        DECIMAL(5, 2) NOT NULL CONSTRAINT DF_HangHoiVien_ChietKhau DEFAULT 0,
    CONSTRAINT PK_HangHoiVien PRIMARY KEY (MaHang),
    CONSTRAINT UQ_HangHoiVien_TenHang UNIQUE (TenHang),
    CONSTRAINT UQ_HangHoiVien_DiemToiThieu UNIQUE (DiemTichLuyToiThieu)
);
GO

-- 10. KhachHang
CREATE TABLE KhachHang (
    MaKH         VARCHAR(20)    NOT NULL,
    Email        VARCHAR(150)   NOT NULL,
    DiemThuong   INT            NOT NULL CONSTRAINT DF_KhachHang_DiemThuong DEFAULT 0,
    DiemTichLuy  INT            NOT NULL CONSTRAINT DF_KhachHang_DiemTichLuy DEFAULT 0,
    CONSTRAINT PK_KhachHang PRIMARY KEY (MaKH),
    CONSTRAINT UQ_KhachHang_Email UNIQUE (Email),
    CONSTRAINT FK_KhachHang_NguoiDung FOREIGN KEY (MaKH)
        REFERENCES NguoiDung(MaNguoiDung)
);
GO

-- 11. ThuocHang
CREATE TABLE ThuocHang (
    MaKH             VARCHAR(20)   NOT NULL,
    MaHang           VARCHAR(20)   NOT NULL,
    ThoiDiemLenHang  DATETIME2(0)  NOT NULL CONSTRAINT DF_ThuocHang_ThoiDiem DEFAULT GETDATE(),
    CONSTRAINT PK_ThuocHang PRIMARY KEY (MaKH, MaHang),
    CONSTRAINT FK_ThuocHang_KhachHang FOREIGN KEY (MaKH)
        REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_ThuocHang_HangHoiVien FOREIGN KEY (MaHang)
        REFERENCES HangHoiVien(MaHang)
);
GO

-- 12. ChienDichKhuyenMai
CREATE TABLE ChienDichKhuyenMai (
    MaKM             VARCHAR(20)    NOT NULL,
    TenKM            NVARCHAR(150)  NOT NULL,
    ThoiGianBatDau   DATETIME2(0)   NOT NULL,
    ThoiGianKetThuc  DATETIME2(0)   NOT NULL,
    MoTa             NVARCHAR(500)  NULL,
    CONSTRAINT PK_ChienDichKhuyenMai PRIMARY KEY (MaKM)
);
GO

-- 13. KhuyenMai_HoiVien
CREATE TABLE KhuyenMai_HoiVien (
    MaHang  VARCHAR(20)  NOT NULL,
    MaKM    VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_KhuyenMai_HoiVien PRIMARY KEY (MaHang, MaKM),
    CONSTRAINT FK_KM_HV_Hang FOREIGN KEY (MaHang)
        REFERENCES HangHoiVien(MaHang),
    CONSTRAINT FK_KM_HV_KM FOREIGN KEY (MaKM)
        REFERENCES ChienDichKhuyenMai(MaKM)
);
GO

-- 14. Voucher
CREATE TABLE Voucher (
    MaVoucher            VARCHAR(30)     NOT NULL,
    TenVoucher           NVARCHAR(150)   NOT NULL,
    LoaiVoucher          VARCHAR(20)     NOT NULL,
    LoaiUuDai            VARCHAR(20)     NOT NULL,
    GiaTriUuDai          DECIMAL(18, 2)  NOT NULL,
    SoDiemCanDoi         INT             NOT NULL CONSTRAINT DF_Voucher_SoDiem DEFAULT 0,
    TongSoLuongPhatHanh  INT             NOT NULL CONSTRAINT DF_Voucher_TongSL DEFAULT 0,
    SoTienGiamToiDa      DECIMAL(18, 2)  NOT NULL CONSTRAINT DF_Voucher_GiamToiDa DEFAULT 0,
    DieuKienApDung       DECIMAL(18, 2)  NOT NULL CONSTRAINT DF_Voucher_DieuKien DEFAULT 0,
    MaKM                 VARCHAR(20)     NULL,
    CONSTRAINT PK_Voucher PRIMARY KEY (MaVoucher),
    CONSTRAINT FK_Voucher_ChienDichKM FOREIGN KEY (MaKM)
        REFERENCES ChienDichKhuyenMai(MaKM)
);
GO

-- 15. DanhMuc
CREATE TABLE DanhMuc (
    MaDanhMuc   VARCHAR(20)    NOT NULL,
    TenDanhMuc  NVARCHAR(100)  NOT NULL,
    MoTa        NVARCHAR(500)  NULL,
    CONSTRAINT PK_DanhMuc PRIMARY KEY (MaDanhMuc)
);
GO

-- 16. SanPham
CREATE TABLE SanPham (
    MaSanPham    VARCHAR(20)     NOT NULL,
    size         VARCHAR(20)     NOT NULL,
    TenSanPham   NVARCHAR(150)   NOT NULL,
    MoTa         NVARCHAR(500)   NULL,
    GiaGiamThem  DECIMAL(18, 2)  NOT NULL CONSTRAINT DF_SanPham_GiaGiamThem DEFAULT 0,
    Nhan         NVARCHAR(50)    NULL,
    MaDanhMuc    VARCHAR(20)     NOT NULL,
    CONSTRAINT PK_SanPham PRIMARY KEY (MaSanPham, size),
    CONSTRAINT FK_SanPham_DanhMuc FOREIGN KEY (MaDanhMuc)
        REFERENCES DanhMuc(MaDanhMuc)
);
GO

-- 17. SanPhamApDungDuocVoucher
CREATE TABLE SanPhamApDungDuocVoucher (
    MaVoucher  VARCHAR(30)  NOT NULL,
    MaSanPham  VARCHAR(20)  NOT NULL,
    size       VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_SanPhamApDungDuocVoucher PRIMARY KEY (MaVoucher, MaSanPham, size),
    CONSTRAINT FK_SP_Voucher_Voucher FOREIGN KEY (MaVoucher)
        REFERENCES Voucher(MaVoucher),
    CONSTRAINT FK_SP_Voucher_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size)
);
GO

-- 18. ChiNhanhApDungDuocVoucher
CREATE TABLE ChiNhanhApDungDuocVoucher (
    MaVoucher   VARCHAR(30)  NOT NULL,
    MaChiNhanh  VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_ChiNhanhApDungDuocVoucher PRIMARY KEY (MaVoucher, MaChiNhanh),
    CONSTRAINT FK_CN_Voucher_Voucher FOREIGN KEY (MaVoucher)
        REFERENCES Voucher(MaVoucher),
    CONSTRAINT FK_CN_Voucher_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh)
);
GO

-- 19. DonHang (có thêm cột dẫn xuất TongTien cập nhật qua Trigger 2.2)
CREATE TABLE DonHang (
    MaDonHang            VARCHAR(20)     NOT NULL,
    ThoiGianDat          DATETIME2(0)    NOT NULL CONSTRAINT DF_DonHang_ThoiGianDat DEFAULT GETDATE(),
    KenhDatHang          VARCHAR(20)     NOT NULL,
    PTThanhToan          VARCHAR(20)     NOT NULL,
    TrangThaiDon         VARCHAR(20)     NOT NULL CONSTRAINT DF_DonHang_TrangThaiDon DEFAULT 'DangChon',
    TrangThaiThanhToan   VARCHAR(20)     NOT NULL CONSTRAINT DF_DonHang_TrangThaiTT DEFAULT 'ChuaThanhToan',
    DiaChiNhan           NVARCHAR(255)   NULL,
    SoSao                INT             NULL,
    NoiDungDanhGia       NVARCHAR(500)   NULL,
    ThoiGianDanhGia      DATETIME2(0)    NULL,
    DiemThuongNhanDuoc   INT             NOT NULL CONSTRAINT DF_DonHang_DiemThuong DEFAULT 0,
    DiemTichLuyNhanDuoc  INT             NOT NULL CONSTRAINT DF_DonHang_DiemTichLuy DEFAULT 0,
    TongTien             DECIMAL(18, 2)  NOT NULL CONSTRAINT DF_DonHang_TongTien DEFAULT 0,
    MaKH                 VARCHAR(20)     NULL,
    MaNV                 VARCHAR(20)     NULL,
    MaChiNhanh           VARCHAR(20)     NOT NULL,
    CONSTRAINT PK_DonHang PRIMARY KEY (MaDonHang),
    CONSTRAINT FK_DonHang_KhachHang FOREIGN KEY (MaKH)
        REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_DonHang_NhanVien FOREIGN KEY (MaNV)
        REFERENCES NhanVien(MaNV),
    CONSTRAINT FK_DonHang_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh)
);
GO

-- 20. VoucherCaNhan
CREATE TABLE VoucherCaNhan (
    MaVoucher       VARCHAR(30)     NOT NULL,
    ID              INT             NOT NULL,
    NgayNhan        DATE            NOT NULL CONSTRAINT DF_VoucherCaNhan_NgayNhan DEFAULT CAST(GETDATE() AS DATE),
    HanSuDung       DATE            NOT NULL,
    TrangThai       VARCHAR(20)     NOT NULL CONSTRAINT DF_VoucherCaNhan_TrangThai DEFAULT 'ChuaSuDung',
    MaNguoiSoHuu    VARCHAR(20)     NOT NULL,
    MaDonHang       VARCHAR(20)     NULL,
    SoTienThucGiam  DECIMAL(18, 2)  NOT NULL CONSTRAINT DF_VoucherCaNhan_ThucGiam DEFAULT 0,
    CONSTRAINT PK_VoucherCaNhan PRIMARY KEY (MaVoucher, ID),
    CONSTRAINT FK_VoucherCaNhan_Voucher FOREIGN KEY (MaVoucher)
        REFERENCES Voucher(MaVoucher),
    CONSTRAINT FK_VoucherCaNhan_KhachHang FOREIGN KEY (MaNguoiSoHuu)
        REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_VoucherCaNhan_DonHang FOREIGN KEY (MaDonHang)
        REFERENCES DonHang(MaDonHang)
);
GO

-- 21. DongDonHang
CREATE TABLE DongDonHang (
    MaDonHang  VARCHAR(20)     NOT NULL,
    STTDong    INT             NOT NULL,
    SoLuong    INT             NOT NULL,
    DonGia     DECIMAL(18, 2)  NOT NULL,
    GhiChu     NVARCHAR(255)   NULL,
    MaSanPham  VARCHAR(20)     NOT NULL,
    size       VARCHAR(20)     NOT NULL,
    CONSTRAINT PK_DongDonHang PRIMARY KEY (MaDonHang, STTDong),
    CONSTRAINT FK_DongDonHang_DonHang FOREIGN KEY (MaDonHang)
        REFERENCES DonHang(MaDonHang) ON DELETE CASCADE,
    CONSTRAINT FK_DongDonHang_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size)
);
GO

-- 22. HinhAnh_SanPham (VARCHAR(500) cho URL/đường dẫn ảnh, tổng PK = 540 bytes <= 900 bytes giới hạn Clustered Index SQL Server)
CREATE TABLE HinhAnh_SanPham (
    MaSanPham  VARCHAR(20)    NOT NULL,
    size       VARCHAR(20)    NOT NULL,
    HinhAnh    VARCHAR(500)   NOT NULL,
    CONSTRAINT PK_HinhAnh_SanPham PRIMARY KEY (MaSanPham, size, HinhAnh),
    CONSTRAINT FK_HinhAnh_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 23. LichSuGia
CREATE TABLE LichSuGia (
    MaSanPham      VARCHAR(20)     NOT NULL,
    size           VARCHAR(20)     NOT NULL,
    NgayCoHieuLuc  DATE            NOT NULL,
    MucGiaApDung   DECIMAL(18, 2)  NOT NULL,
    CONSTRAINT PK_LichSuGia PRIMARY KEY (MaSanPham, size, NgayCoHieuLuc),
    CONSTRAINT FK_LichSuGia_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 24. DoAn
CREATE TABLE DoAn (
    MaSanPham    VARCHAR(20)    NOT NULL,
    size         VARCHAR(20)    NOT NULL,
    DinhLuong    DECIMAL(10, 2) NOT NULL,
    NgayNhap     DATE           NOT NULL,
    HanSuDung    DATE           NOT NULL,
    CachBaoQuan  NVARCHAR(255)  NULL,
    CONSTRAINT PK_DoAn PRIMARY KEY (MaSanPham, size),
    CONSTRAINT FK_DoAn_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 25. Topping
CREATE TABLE Topping (
    MaSanPham   VARCHAR(20)     NOT NULL,
    size        VARCHAR(20)     NOT NULL,
    TrongLuong  DECIMAL(10, 2)  NOT NULL,
    CONSTRAINT PK_Topping PRIMARY KEY (MaSanPham, size),
    CONSTRAINT FK_Topping_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 26. DoUong
CREATE TABLE DoUong (
    MaSanPham  VARCHAR(20)  NOT NULL,
    size       VARCHAR(20)  NOT NULL,
    DungTich   INT          NOT NULL,
    CONSTRAINT PK_DoUong PRIMARY KEY (MaSanPham, size),
    CONSTRAINT FK_DoUong_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 27. Combo
CREATE TABLE Combo (
    MaCombo  VARCHAR(20)  NOT NULL,
    size     VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_Combo PRIMARY KEY (MaCombo, size),
    CONSTRAINT FK_Combo_SanPham FOREIGN KEY (MaCombo, size)
        REFERENCES SanPham(MaSanPham, size) ON DELETE CASCADE
);
GO

-- 28. ChiNhanhBaoGomSP
CREATE TABLE ChiNhanhBaoGomSP (
    MaChiNhanh  VARCHAR(20)   NOT NULL,
    MaSanPham   VARCHAR(20)   NOT NULL,
    size        VARCHAR(20)   NOT NULL,
    TrangThai   VARCHAR(20)   NOT NULL CONSTRAINT DF_CNBaoGomSP_TrangThai DEFAULT 'ConMon',
    CONSTRAINT PK_ChiNhanhBaoGomSP PRIMARY KEY (MaChiNhanh, MaSanPham, size),
    CONSTRAINT FK_CNBaoGomSP_ChiNhanh FOREIGN KEY (MaChiNhanh)
        REFERENCES ChiNhanh(MaChiNhanh),
    CONSTRAINT FK_CNBaoGomSP_SanPham FOREIGN KEY (MaSanPham, size)
        REFERENCES SanPham(MaSanPham, size)
);
GO

-- 29. ComboBaoGomSP
CREATE TABLE ComboBaoGomSP (
    MaCombo      VARCHAR(20)  NOT NULL,
    sizeCombo    VARCHAR(20)  NOT NULL,
    MaSanPham    VARCHAR(20)  NOT NULL,
    sizeSanPham  VARCHAR(20)  NOT NULL,
    SoLuong      INT          NOT NULL CONSTRAINT DF_ComboBaoGomSP_SoLuong DEFAULT 1,
    CONSTRAINT PK_ComboBaoGomSP PRIMARY KEY (MaCombo, sizeCombo, MaSanPham, sizeSanPham),
    CONSTRAINT FK_ComboBaoGomSP_Combo FOREIGN KEY (MaCombo, sizeCombo)
        REFERENCES Combo(MaCombo, size),
    CONSTRAINT FK_ComboBaoGomSP_SanPham FOREIGN KEY (MaSanPham, sizeSanPham)
        REFERENCES SanPham(MaSanPham, size)
);
GO

-- 30. DoAn_Topping
CREATE TABLE DoAn_Topping (
    MaDoAn       VARCHAR(20)  NOT NULL,
    SizeDoAn     VARCHAR(20)  NOT NULL,
    MaTopping    VARCHAR(20)  NOT NULL,
    SizeTopping  VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_DoAn_Topping PRIMARY KEY (MaDoAn, SizeDoAn, MaTopping, SizeTopping),
    CONSTRAINT FK_DoAn_Topping_DoAn FOREIGN KEY (MaDoAn, SizeDoAn)
        REFERENCES DoAn(MaSanPham, size),
    CONSTRAINT FK_DoAn_Topping_Topping FOREIGN KEY (MaTopping, SizeTopping)
        REFERENCES Topping(MaSanPham, size)
);
GO

-- 31. DoUong_Topping
CREATE TABLE DoUong_Topping (
    MaDoUong     VARCHAR(20)  NOT NULL,
    SizeDoUong   VARCHAR(20)  NOT NULL,
    MaTopping    VARCHAR(20)  NOT NULL,
    SizeTopping  VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_DoUong_Topping PRIMARY KEY (MaDoUong, SizeDoUong, MaTopping, SizeTopping),
    CONSTRAINT FK_DoUong_Topping_DoUong FOREIGN KEY (MaDoUong, SizeDoUong)
        REFERENCES DoUong(MaSanPham, size),
    CONSTRAINT FK_DoUong_Topping_Topping FOREIGN KEY (MaTopping, SizeTopping)
        REFERENCES Topping(MaSanPham, size)
);
GO


-- ============================================================================
-- PHẦN 2: RÀNG BUỘC KIỂM TRA (CHECK CONSTRAINTS - MỤC 1.1 YÊU CẦU >= 10)
-- ============================================================================

-- 1. Trạng thái hoạt động của chi nhánh
ALTER TABLE ChiNhanh
ADD CONSTRAINT CK_ChiNhanh_TrangThai
    CHECK (TrangThai IN ('DangMoBan', 'TamNgung', 'DongCua'));

-- 2. Giờ đóng cửa phải sau giờ mở cửa
ALTER TABLE ChiNhanh
ADD CONSTRAINT CK_ChiNhanh_GioHoatDong
    CHECK (GioDongCua > GioMoCua);

-- 3. Kinh độ (-180..180), Vĩ độ (-90..90) hợp lệ và đồng bộ cặp (MaQuanLy, NgayBoNhiem)
ALTER TABLE ChiNhanh
ADD CONSTRAINT CK_ChiNhanh_ToaDo
    CHECK (
        (KinhDo IS NULL OR (KinhDo BETWEEN -180 AND 180))
        AND (ViDo IS NULL OR (ViDo BETWEEN -90 AND 90))
    );

ALTER TABLE ChiNhanh
ADD CONSTRAINT CK_ChiNhanh_QuanLy_NgayBoNhiem
    CHECK (
        (MaQuanLy IS NULL AND NgayBoNhiem IS NULL)
        OR (MaQuanLy IS NOT NULL AND NgayBoNhiem IS NOT NULL)
    );

-- 4. Giới tính và ngày sinh của người dùng
ALTER TABLE NguoiDung
ADD CONSTRAINT CK_NguoiDung_GioiTinh
    CHECK (GioiTinh IS NULL OR GioiTinh IN (N'Nam', N'Nữ', N'Khác'));

ALTER TABLE NguoiDung
ADD CONSTRAINT CK_NguoiDung_NgaySinh
    CHECK (NgaySinh IS NULL OR NgaySinh < CAST(GETDATE() AS DATE));

-- 5. CCCD nhân viên gồm đúng 12 chữ số, trạng thái làm việc hợp lệ, không tự giám sát chính mình
ALTER TABLE NhanVien
ADD CONSTRAINT CK_NhanVien_CCCD
    CHECK (LEN(CCCD) = 12 AND CCCD NOT LIKE '%[^0-9]%');

ALTER TABLE NhanVien
ADD CONSTRAINT CK_NhanVien_TrangThai
    CHECK (TrangThai IN ('DangLam', 'TamNghi', 'NghiViec'));

ALTER TABLE NhanVien
ADD CONSTRAINT CK_NhanVien_GiamSat
    CHECK (MaNguoiGiamSat IS NULL OR MaNguoiGiamSat <> MaNV);

-- 5b. Năm cấp bằng cấp nhân viên hợp lệ và trạng thái phân công ca
ALTER TABLE NhanVien_BangCap
ADD CONSTRAINT CK_NhanVien_BangCap_NamCap
    CHECK (NamCap BETWEEN 1950 AND YEAR(GETDATE()));

ALTER TABLE PhanCongCa
ADD CONSTRAINT CK_PhanCongCa_TrangThai
    CHECK (TrangThai IN ('DaPhanCong', 'DangThucHien', 'DaHoanThanh', 'DaHuy'));

-- 6. Điểm thưởng và điểm tích lũy khách hàng không âm
ALTER TABLE KhachHang
ADD CONSTRAINT CK_KhachHang_Diem
    CHECK (DiemThuong >= 0 AND DiemTichLuy >= 0);

-- 7. Chính sách hạng hội viên: điểm tối thiểu >= 0 và tỉ lệ chiết khấu từ 0% đến 100%
ALTER TABLE HangHoiVien
ADD CONSTRAINT CK_HangHoiVien_ChinhSach
    CHECK (DiemTichLuyToiThieu >= 0 AND TiLeChietKhau BETWEEN 0 AND 100);

-- 8. Thời gian kết thúc chiến dịch khuyến mãi phải sau thời gian bắt đầu
ALTER TABLE ChienDichKhuyenMai
ADD CONSTRAINT CK_ChienDichKM_ThoiGian
    CHECK (ThoiGianKetThuc > ThoiGianBatDau);

-- 9. Ràng buộc loại voucher (đồng bộ với MaKM), loại ưu đãi và các giá trị số của Voucher
ALTER TABLE Voucher
ADD CONSTRAINT CK_Voucher_Loai
    CHECK (
        LoaiVoucher IN ('ChienDich', 'PhoThong')
        AND LoaiUuDai IN ('PhanTram', 'TienCoDinh')
        AND (
            (LoaiVoucher = 'ChienDich' AND MaKM IS NOT NULL)
            OR (LoaiVoucher = 'PhoThong' AND MaKM IS NULL)
        )
    );

ALTER TABLE Voucher
ADD CONSTRAINT CK_Voucher_GiaTri
    CHECK (
        GiaTriUuDai > 0
        AND SoDiemCanDoi >= 0
        AND TongSoLuongPhatHanh >= 0
        AND SoTienGiamToiDa >= 0
        AND DieuKienApDung >= 0
        AND (LoaiUuDai <> 'PhanTram' OR GiaTriUuDai <= 100)
    );

-- 10. Trạng thái (đồng bộ với MaDonHang, SoTienThucGiam), hạn sử dụng của VoucherCaNhan
ALTER TABLE VoucherCaNhan
ADD CONSTRAINT CK_VoucherCaNhan_HopLe
    CHECK (
        TrangThai IN ('ChuaSuDung', 'DaSuDung', 'HetHan')
        AND HanSuDung >= NgayNhan
        AND SoTienThucGiam >= 0
        AND (
            (TrangThai = 'DaSuDung' AND MaDonHang IS NOT NULL)
            OR (TrangThai IN ('ChuaSuDung', 'HetHan') AND MaDonHang IS NULL AND SoTienThucGiam = 0)
        )
    );

-- 11. Size và giá giảm thêm của Sản phẩm
ALTER TABLE SanPham
ADD CONSTRAINT CK_SanPham_Size_GiaGiam
    CHECK (size IN ('S', 'M', 'L', 'Standard') AND GiaGiamThem >= 0);

-- 12. Mức giá áp dụng trong LichSuGia phải dương
ALTER TABLE LichSuGia
ADD CONSTRAINT CK_LichSuGia_MucGia
    CHECK (MucGiaApDung > 0);

-- 13. Định lượng và hạn sử dụng đồ ăn
ALTER TABLE DoAn
ADD CONSTRAINT CK_DoAn_ThongTin
    CHECK (DinhLuong > 0 AND HanSuDung >= NgayNhap);

-- 14. Trọng lượng topping và dung tích đồ uống phải dương
ALTER TABLE Topping
ADD CONSTRAINT CK_Topping_TrongLuong
    CHECK (TrongLuong > 0);

ALTER TABLE DoUong
ADD CONSTRAINT CK_DoUong_DungTich
    CHECK (DungTich > 0);

-- 15. Số lượng món trong Combo > 0 và không chứa trực tiếp chính nó
ALTER TABLE ComboBaoGomSP
ADD CONSTRAINT CK_ComboBaoGomSP_HopLe
    CHECK (SoLuong > 0 AND NOT (MaCombo = MaSanPham AND sizeCombo = sizeSanPham));

-- 16. Trạng thái món tại chi nhánh
ALTER TABLE ChiNhanhBaoGomSP
ADD CONSTRAINT CK_ChiNhanhBaoGomSP_TrangThai
    CHECK (TrangThai IN ('ConMon', 'TamHet'));

-- 17. Các ràng buộc kiểm tra của DonHang (kênh đặt, thanh toán, trạng thái, sao đánh giá, người đặt)
ALTER TABLE DonHang
ADD CONSTRAINT CK_DonHang_TrangThai_Kenh
    CHECK (
        KenhDatHang IN ('TaiQuay', 'UngDung')
        AND PTThanhToan IN ('TienMat', 'ChuyenKhoan', 'ViDienTu')
        AND TrangThaiDon IN ('DangChon', 'TiepNhan', 'DangPhaChe', 'HoanThanh')
        AND TrangThaiThanhToan IN ('ChuaThanhToan', 'DaThanhToan')
    );

ALTER TABLE DonHang
ADD CONSTRAINT CK_DonHang_DanhGia_Diem_Tien
    CHECK (
        (SoSao IS NULL OR (SoSao BETWEEN 1 AND 5))
        AND (
            (SoSao IS NULL AND NoiDungDanhGia IS NULL AND ThoiGianDanhGia IS NULL)
            OR (
                TrangThaiDon = 'HoanThanh'
                AND SoSao IS NOT NULL
                AND (ThoiGianDanhGia IS NULL OR ThoiGianDanhGia >= ThoiGianDat)
            )
        )
        AND TongTien >= 0
        AND DiemThuongNhanDuoc >= 0
        AND DiemTichLuyNhanDuoc >= 0
    );

ALTER TABLE DonHang
ADD CONSTRAINT CK_DonHang_NguoiDat
    CHECK (
        (MaKH IS NOT NULL OR MaNV IS NOT NULL)
        AND (KenhDatHang <> 'UngDung' OR MaKH IS NOT NULL)
    );

-- 18. Số thứ tự dòng, số lượng và đơn giá trong DongDonHang
ALTER TABLE DongDonHang
ADD CONSTRAINT CK_DongDonHang_HopLe
    CHECK (STTDong > 0 AND SoLuong > 0 AND DonGia >= 0);
GO
