$demoFiles = @(
    "01_add_spatial_column.sql",
    "02_seed_spatial_locations.sql",
    "03_create_spatial_index.sql",
    "04_nearest_shop_procedure.sql",
    "05_sync_spatial_trigger.sql"
)

foreach ($file in $demoFiles) {
    docker exec -i btl_mssql /opt/mssql-tools18/bin/sqlcmd `
        -S localhost -U sa -P "superSecretPasswork@123" -C -b `
        -i "/scripts/sql/demo_nearest_shop/$file"
    if ($LASTEXITCODE -ne 0) { break }
}