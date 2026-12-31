$files = @(
    "01_create_table.sql",
    "02_seed_data.sql",
    "03_create_index.sql",
    "05_procedures.sql",
    "06_triggers.sql",
    "07_procedures.sql",
    "08_functions.sql",
    "09_app_triggers.sql",
    "Huy_extend.sql"
)

foreach ($file in $files) {
    Write-Host "Executing $file..." -ForegroundColor Cyan

    docker exec -i btl_mssql /opt/mssql-tools18/bin/sqlcmd `
        -S localhost `
        -U sa `
        -P "superSecretPasswork@123" `
        -C -b `
        -i "/scripts/sql/$file"

    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed at $file" -ForegroundColor Red
        exit 1
    }

    Write-Host "SUCCESS: $file" -ForegroundColor Green
}

Write-Host "All SQL scripts executed successfully!" -ForegroundColor Green