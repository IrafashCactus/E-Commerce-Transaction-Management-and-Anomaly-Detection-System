# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

$ErrorActionPreference = "Stop"

$ownerPassword = $env:ORDER_OWNER_PASSWORD
$appPassword = $env:ORDER_APP_PASSWORD

if (-not $ownerPassword -or -not $appPassword) {
    throw "Set ORDER_OWNER_PASSWORD and ORDER_APP_PASSWORD before running."
}

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$envLines = Get-Content (Join-Path $root "innovation/.env")
$pairs = @{}

foreach ($line in $envLines) {
    if ($line -match '^([^#=]+)=(.*)$') {
        $pairs[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

$dbaUser = $pairs["DB_USER"]
$dbaPassword = $pairs["DB_PASS"]
$dsn = "localhost:1521/ecom_pdb"

Push-Location $root
try {
    "@database/setup/07_create_order_schemas.sql $ownerPassword $appPassword" |
        & sqlplus.exe -L -s "$dbaUser/$dbaPassword@$dsn"
    if ($LASTEXITCODE -ne 0) {
        throw "Order schema creation failed with sqlplus exit code $LASTEXITCODE."
    }

    "@database/setup/run_workflow_setup.sql" |
        & sqlplus.exe -L -s "ORDER_OWNER/$ownerPassword@$dsn"
    if ($LASTEXITCODE -ne 0) {
        throw "Workflow setup failed with sqlplus exit code $LASTEXITCODE."
    }

    "@database/setup/03_holidays_and_audit.sql" |
        & sqlplus.exe -L -s "ORDER_OWNER/$ownerPassword@$dsn"
    if ($LASTEXITCODE -ne 0) {
        throw "Holiday and audit setup failed with sqlplus exit code $LASTEXITCODE."
    }

    "@plsql/procedures/03_audit_api.sql`n@plsql/functions/01_f_is_holiday_or_weekend.sql`n@plsql/functions/02_f_can_modify.sql`n@plsql/functions/03_upcoming_month_holidays.sql`nEXIT" |
        & sqlplus.exe -L -s "ORDER_OWNER/$ownerPassword@$dsn"
    if ($LASTEXITCODE -ne 0) {
        throw "Phase V utility setup failed with sqlplus exit code $LASTEXITCODE."
    }

    Write-Output "Workflow schema, packages, functions, triggers, and grants created."
}
finally {
    Pop-Location
}
