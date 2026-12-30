USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- 1. Bổ sung 4 chi nhánh demo (CN05..CN08) kèm ViTri, SĐT và thực đơn
-- để khớp đúng bộ dữ liệu mẫu ban đầu của ứng dụng (MaQuanLy để NULL).
DECLARE @ChiNhanhBoSung TABLE (
    MaChiNhanh  VARCHAR(20)   PRIMARY KEY,
    TenChiNhanh NVARCHAR(150) NOT NULL,
    DiaChi      NVARCHAR(255) NOT NULL,
    TrangThai   VARCHAR(20)   NOT NULL,
    GioMoCua    TIME(0)       NOT NULL,
    GioDongCua  TIME(0)       NOT NULL,
    KinhDo      DECIMAL(9, 6) NOT NULL,
    ViDo        DECIMAL(9, 6) NOT NULL,
    SDT         VARCHAR(15)   NOT NULL
);

INSERT INTO @ChiNhanhBoSung (
    MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, GioMoCua, GioDongCua, KinhDo, ViDo, SDT
)
VALUES
    ('CN05', N'CN Võ Văn Tần (Q.3)',            N'185 Võ Văn Tần, P.5, Q.3, TP.HCM',             'DangMoBan', '07:00:00', '22:30:00', 106.686920, 10.776850, '02839305555'),
    ('CN06', N'CN An Dương Vương (Q.5)',        N'227 An Dương Vương, P.4, Q.5, TP.HCM',         'DangMoBan', '06:30:00', '22:00:00', 106.678210, 10.759480, '02838356666'),
    ('CN07', N'CN Điện Biên Phủ (Bình Thạnh)',  N'520 Điện Biên Phủ, P.21, Q. Bình Thạnh, TP.HCM','DangMoBan', '07:00:00', '23:00:00', 106.711950, 10.801680, '02835127777'),
    ('CN08', N'CN Nguyễn Thị Thập (Q.7)',       N'312 Nguyễn Thị Thập, Tân Quy, Q.7, TP.HCM',    'DangMoBan', '07:00:00', '22:30:00', 106.708840, 10.738520, '02837718888');

INSERT INTO dbo.ChiNhanh (
    MaChiNhanh, TenChiNhanh, DiaChi, TrangThai, KinhDo, ViDo, GioMoCua, GioDongCua, ViTri
)
SELECT
    bs.MaChiNhanh,
    bs.TenChiNhanh,
    bs.DiaChi,
    bs.TrangThai,
    bs.KinhDo,
    bs.ViDo,
    bs.GioMoCua,
    bs.GioDongCua,
    geography::Point(bs.ViDo, bs.KinhDo, 4326)
FROM @ChiNhanhBoSung AS bs
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ChiNhanh AS cn
    WHERE cn.MaChiNhanh = bs.MaChiNhanh
);

INSERT INTO dbo.ChiNhanh_SDT (MaChiNhanh, SDT)
SELECT bs.MaChiNhanh, bs.SDT
FROM @ChiNhanhBoSung AS bs
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ChiNhanh_SDT AS s
    WHERE s.MaChiNhanh = bs.MaChiNhanh
      AND s.SDT = bs.SDT
);

DECLARE @MenuBoSung TABLE (
    MaChiNhanh VARCHAR(20) NOT NULL,
    MaSanPham  VARCHAR(20) NOT NULL,
    size       VARCHAR(20) NOT NULL,
    TrangThai  VARCHAR(20) NOT NULL,
    PRIMARY KEY (MaChiNhanh, MaSanPham, size)
);

INSERT INTO @MenuBoSung (MaChiNhanh, MaSanPham, size, TrangThai)
VALUES
    -- CN05: CN Võ Văn Tần (Q.3)
    ('CN05', 'SP01', 'S',        'ConMon'),
    ('CN05', 'SP01', 'M',        'ConMon'),
    ('CN05', 'SP01', 'L',        'ConMon'),
    ('CN05', 'SP02', 'M',        'ConMon'),
    ('CN05', 'SP03', 'M',        'ConMon'),
    ('CN05', 'SP04', 'Standard', 'ConMon'),
    ('CN05', 'SP07', 'Standard', 'ConMon'),
    ('CN05', 'SP08', 'M',        'ConMon'),
    ('CN05', 'CB03', 'Standard', 'ConMon'),
    -- CN06: CN An Dương Vương (Q.5)
    ('CN06', 'SP01', 'S',        'ConMon'),
    ('CN06', 'SP01', 'M',        'ConMon'),
    ('CN06', 'SP01', 'L',        'ConMon'),
    ('CN06', 'SP02', 'M',        'TamHet'),
    ('CN06', 'SP05', 'Standard', 'ConMon'),
    ('CN06', 'SP06', 'Standard', 'ConMon'),
    ('CN06', 'CB01', 'Standard', 'ConMon'),
    -- CN07: CN Điện Biên Phủ (Bình Thạnh)
    ('CN07', 'SP01', 'M',        'ConMon'),
    ('CN07', 'SP01', 'L',        'ConMon'),
    ('CN07', 'SP02', 'M',        'ConMon'),
    ('CN07', 'SP03', 'M',        'ConMon'),
    ('CN07', 'SP04', 'Standard', 'TamHet'),
    ('CN07', 'SP07', 'Standard', 'ConMon'),
    ('CN07', 'SP08', 'M',        'ConMon'),
    ('CN07', 'CB02', 'Standard', 'ConMon'),
    -- CN08: CN Nguyễn Thị Thập (Q.7)
    ('CN08', 'SP01', 'S',        'ConMon'),
    ('CN08', 'SP01', 'M',        'ConMon'),
    ('CN08', 'SP02', 'M',        'ConMon'),
    ('CN08', 'SP03', 'M',        'ConMon'),
    ('CN08', 'SP04', 'Standard', 'ConMon'),
    ('CN08', 'SP08', 'M',        'ConMon'),
    ('CN08', 'CB01', 'Standard', 'ConMon'),
    ('CN08', 'CB03', 'Standard', 'ConMon');

IF EXISTS (
    SELECT 1
    FROM @MenuBoSung AS m
    LEFT JOIN dbo.SanPham AS sp
        ON sp.MaSanPham = m.MaSanPham
       AND sp.size = m.size
    WHERE sp.MaSanPham IS NULL
)
BEGIN
    THROW 50302, N'Dữ liệu thực đơn demo (CN05..CN08) tham chiếu sản phẩm chưa tồn tại trong dbo.SanPham.', 1;
END

INSERT INTO dbo.ChiNhanhBaoGomSP (MaChiNhanh, MaSanPham, size, TrangThai)
SELECT m.MaChiNhanh, m.MaSanPham, m.size, m.TrangThai
FROM @MenuBoSung AS m
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ChiNhanhBaoGomSP AS c
    WHERE c.MaChiNhanh = m.MaChiNhanh
      AND c.MaSanPham = m.MaSanPham
      AND c.size = m.size
);

-- 2. Kiểm tra đối chiếu tọa độ và cập nhật ViTri (SRID 4326) cho đủ 8 chi nhánh demo (CN01..CN08)
DECLARE @ViTriDemo TABLE (
    MaChiNhanh VARCHAR(20) PRIMARY KEY,
    KinhDo DECIMAL(9, 6) NOT NULL,
    ViDo DECIMAL(9, 6) NOT NULL
);

INSERT INTO @ViTriDemo (MaChiNhanh, KinhDo, ViDo)
VALUES
    ('CN01', 106.657891, 10.772109),
    ('CN02', 106.703712, 10.774518),
    ('CN03', 106.802450, 10.875620),
    ('CN04', 106.688920, 10.799510),
    ('CN05', 106.686920, 10.776850),
    ('CN06', 106.678210, 10.759480),
    ('CN07', 106.711950, 10.801680),
    ('CN08', 106.708840, 10.738520);

IF EXISTS (
    SELECT 1
    FROM @ViTriDemo AS demo
    LEFT JOIN dbo.ChiNhanh AS cn
        ON cn.MaChiNhanh = demo.MaChiNhanh
    WHERE cn.MaChiNhanh IS NULL
       OR cn.KinhDo IS NULL
       OR cn.ViDo IS NULL
       OR ABS(cn.KinhDo - demo.KinhDo) > 0.000001
       OR ABS(cn.ViDo - demo.ViDo) > 0.000001
)
BEGIN
    THROW 50301, N'Dữ liệu tọa độ demo không khớp với các chi nhánh mẫu hiện có.', 1;
END

UPDATE cn
SET ViTri = geography::Point(demo.ViDo, demo.KinhDo, 4326)
FROM dbo.ChiNhanh AS cn
INNER JOIN @ViTriDemo AS demo
    ON demo.MaChiNhanh = cn.MaChiNhanh;
GO
