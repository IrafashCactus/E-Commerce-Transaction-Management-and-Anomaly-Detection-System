# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$pairs = @{}

foreach ($line in Get-Content (Join-Path $root "innovation/.env")) {
    if ($line -match '^([^#=]+)=(.*)$') {
        $pairs[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

$password = -join (
    (65..90) + (97..122) + (48..57) |
    Get-Random -Count 24 |
    ForEach-Object { [char]$_ }
)

$dbaConnection = "$($pairs['DB_USER'])/$($pairs['DB_PASS'])@localhost:1521/ecom_pdb"
$outsiderConnection = "OUTSIDER/$password@localhost:1521/ecom_pdb"

Push-Location $root
try {
    "@tests/create_outsider.sql $password" |
        & sqlplus.exe -L -s $dbaConnection

    "@tests/test_outsider_attempt.sql" |
        & sqlplus.exe -L -s $outsiderConnection

    "@tests/log_outsider_attempt.sql" |
        & sqlplus.exe -L -s "ORDER_OWNER/$($env:ORDER_OWNER_PASSWORD)@localhost:1521/ecom_pdb"

    Write-Output "Outsider attempts were logged."
}
finally {
    Pop-Location
}
