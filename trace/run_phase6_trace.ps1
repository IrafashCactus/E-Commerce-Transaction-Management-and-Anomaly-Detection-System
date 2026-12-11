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

$ownerPassword = $env:ORDER_OWNER_PASSWORD

if (-not $ownerPassword) {
    throw "Set ORDER_OWNER_PASSWORD for the trace session."
}

$connection = "ORDER_OWNER/$ownerPassword@localhost:1521/ecom_pdb"
$dbaConnection = "$($pairs['DB_USER'])/$($pairs['DB_PASS'])@localhost:1521/ecom_pdb"
$traceDirFile = Join-Path $env:TEMP "phase6_trace_dir.txt"

$traceDirQuery = @'
SET HEADING OFF
SET FEEDBACK OFF
SET VERIFY OFF
SET PAGESIZE 0
SELECT value FROM v$diag_info WHERE name = 'Diag Trace';
'@

$traceDirQuery | & sqlplus.exe -L -s $dbaConnection |
    Set-Content -LiteralPath $traceDirFile

$traceDir = (Get-Content $traceDirFile |
    ForEach-Object { $_.Trim() } |
    Where-Object { $_ } |
    Select-Object -First 1)

if (-not $traceDir -or -not (Test-Path $traceDir)) {
    throw "Could not locate the Oracle trace directory."
}

Push-Location $root
try {
    $t1Start = Get-Date
    "@trace/t1_workflow_create.sql" |
        & sqlplus.exe -L -s $connection

    Start-Sleep -Seconds 1
    $t1 = Get-ChildItem $traceDir -Filter "*.trc" |
        Where-Object { $_.LastWriteTime -ge $t1Start } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1 -ExpandProperty FullName

    $t2Start = Get-Date
    "@trace/t2_reviewer_approve.sql" |
        & sqlplus.exe -L -s $connection

    Start-Sleep -Seconds 1
    $t2 = Get-ChildItem $traceDir -Filter "*.trc" |
        Where-Object {
            $_.LastWriteTime -ge $t2Start -and
            $_.FullName -ne $t1
        } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1 -ExpandProperty FullName

    if (-not $t1 -or -not $t2) {
        throw "Could not locate both trace files."
    }

    New-Item -ItemType Directory -Force "trace/tkprof" | Out-Null

    & tkprof.exe $t1 "trace/t1_tkprof.txt" sort=exeela,fchela sys=no
    if ($LASTEXITCODE -ne 0) {
        throw "TKPROF failed for T1."
    }

    & tkprof.exe $t2 "trace/t2_tkprof.txt" sort=exeela,fchela sys=no
    if ($LASTEXITCODE -ne 0) {
        throw "TKPROF failed for T2."
    }

    Write-Output "T1 and T2 TKPROF outputs created."
}
finally {
    Pop-Location
}
