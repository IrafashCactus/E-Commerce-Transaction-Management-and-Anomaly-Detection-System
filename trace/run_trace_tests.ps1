# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$envLines = Get-Content (Join-Path $root "innovation/.env")
$pairs = @{}

foreach ($line in $envLines) {
    if ($line -match '^([^#=]+)=(.*)$') {
        $pairs[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

$connection = "$($pairs['DB_USER'])/$($pairs['DB_PASS'])@localhost:1521/ecom_pdb"
$sqlplus = "sqlplus.exe"
$tkprof = "tkprof.exe"

Push-Location $root
try {
    "@trace/01_trace_allowed_transaction.sql" |
        & $sqlplus -L -s $connection

    "@trace/02_trace_denied_transaction.sql" |
        & $sqlplus -L -s $connection

    $allowedTrace = Get-Content "trace/allowed_trace_name.txt" |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -match '\\.+\.trc$' } |
        Select-Object -First 1
    $deniedTrace = Get-Content "trace/denied_trace_name.txt" |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -match '\\.+\.trc$' } |
        Select-Object -First 1

    if (-not $allowedTrace -or -not $deniedTrace) {
        throw "Could not locate both Oracle trace files."
    }

    New-Item -ItemType Directory -Force "trace/tkprof" | Out-Null

    & $tkprof $allowedTrace "trace/tkprof/allowed_transaction.txt" sys=no
    if ($LASTEXITCODE -ne 0) {
        throw "TKPROF failed for the allowed transaction."
    }

    & $tkprof $deniedTrace "trace/tkprof/denied_transaction.txt" sys=no
    if ($LASTEXITCODE -ne 0) {
        throw "TKPROF failed for the denied transaction."
    }

    Write-Output "TKPROF outputs created."
}
finally {
    Pop-Location
}
