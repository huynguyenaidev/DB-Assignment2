USE AssignmentDB;
GO

IF COL_LENGTH('dbo.ChiNhanh', 'ViTri') IS NULL
BEGIN
    ALTER TABLE dbo.ChiNhanh
    ADD ViTri GEOGRAPHY NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.ChiNhanh')
      AND name = N'CK_ChiNhanh_ViTri'
)
BEGIN
    ALTER TABLE dbo.ChiNhanh
    ADD CONSTRAINT CK_ChiNhanh_ViTri
        CHECK (
            ViTri IS NULL
            OR (ViTri.STSrid = 4326 AND ViTri.STIsValid() = 1)
        );
END
GO
