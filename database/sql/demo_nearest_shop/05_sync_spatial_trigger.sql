USE AssignmentDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_ChiNhanh_SyncViTri
ON dbo.ChiNhanh
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT (UPDATE(KinhDo) OR UPDATE(ViDo))
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        WHERE (i.ViDo IS NOT NULL AND (i.ViDo < -90 OR i.ViDo > 90))
           OR (i.KinhDo IS NOT NULL AND (i.KinhDo < -180 OR i.KinhDo > 180))
    )
    BEGIN
        THROW 50303, N'Tọa độ chi nhánh không hợp lệ: ViDo phải trong [-90, 90] và KinhDo phải trong [-180, 180].', 1;
    END

    UPDATE cn
    SET cn.ViTri = CASE
        WHEN i.ViDo IS NOT NULL AND i.KinhDo IS NOT NULL
            THEN geography::Point(CAST(i.ViDo AS FLOAT), CAST(i.KinhDo AS FLOAT), 4326)
        ELSE NULL
    END
    FROM dbo.ChiNhanh AS cn
    INNER JOIN inserted AS i
        ON i.MaChiNhanh = cn.MaChiNhanh;
END
GO
