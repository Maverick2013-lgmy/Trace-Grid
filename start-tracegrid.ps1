<#
.SYNOPSIS
  Starts portable PostgreSQL 16, TraceGrid API (port 5000), and TraceGrid Web (port 5173).
#>

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $RepoRoot

$PgRoot = Join-Path $env:LOCALAPPDATA "tracegrid-pg"
$PgBin = Join-Path $PgRoot "pgsql\bin"
$PgData = Join-Path $PgRoot "data"
$PgLog = Join-Path $PgRoot "postgres.log"
$PgCtl = Join-Path $PgBin "pg_ctl.exe"
$PgIsReady = Join-Path $PgBin "pg_isready.exe"

function Test-LocalPort {
    param([int]$Port)
    foreach ($addr in @("127.0.0.1", "::1")) {
        $family = if ($addr -eq "::1") { [System.Net.Sockets.AddressFamily]::InterNetworkV6 } else { [System.Net.Sockets.AddressFamily]::InterNetwork }
        $client = New-Object System.Net.Sockets.TcpClient($family)
        try {
            $iar = $client.BeginConnect($addr, $Port, $null, $null)
            $connected = $iar.AsyncWaitHandle.WaitOne(400, $false)
            if ($connected -and $client.Connected) {
                $client.EndConnect($iar) | Out-Null
                return $true
            }
        } catch {
        } finally {
            $client.Close()
        }
    }
    return $false
}

Write-Host "=== TraceGrid Launcher ===" -ForegroundColor Cyan

# 1. Ensure portable PostgreSQL 16 is running on 127.0.0.1:5432
if (-not (Test-Path $PgCtl)) {
    Write-Error "Portable PostgreSQL not found at $PgRoot. Please run setup first."
    exit 1
}

if (-not (Test-LocalPort -Port 5432)) {
    Write-Host "[1/3] Starting portable PostgreSQL 16 on 127.0.0.1:5432..." -ForegroundColor Yellow
    $pidFile = Join-Path $PgData "postmaster.pid"
    if ((Test-Path $pidFile) -and -not (Get-Process -Name "postgres" -ErrorAction SilentlyContinue)) {
        Remove-Item $pidFile -Force
    }
    & $PgCtl -D $PgData -l $PgLog -o "-p 5432 -h 127.0.0.1" start | Out-Null
    for ($i = 0; $i -lt 20; $i++) {
        & $PgIsReady -h 127.0.0.1 -p 5432 -q
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Milliseconds 500
    }
    if ($LASTEXITCODE -ne 0) {
        Write-Error "PostgreSQL failed to become ready. Check $PgLog"
        exit 1
    }
    Write-Host "      PostgreSQL is ready." -ForegroundColor Green
} else {
    Write-Host "[1/3] PostgreSQL already running on 127.0.0.1:5432." -ForegroundColor Green
}

# 2. Ensure API server is running on port 5000
if (-not (Test-LocalPort -Port 5000)) {
    Write-Host "[2/3] Launching TraceGrid API (http://localhost:5000)..." -ForegroundColor Yellow
    Start-Process powershell -WorkingDirectory $RepoRoot -ArgumentList @(
        "-NoExit",
        "-Command",
        "`$Host.UI.RawUI.WindowTitle = 'TraceGrid API (5000)'; npm run dev:api"
    ) | Out-Null
} else {
    Write-Host "[2/3] TraceGrid API already running on port 5000." -ForegroundColor Green
}

# 3. Ensure Web client is running on port 5173
if (-not (Test-LocalPort -Port 5173)) {
    Write-Host "[3/3] Launching TraceGrid Web (http://localhost:5173)..." -ForegroundColor Yellow
    Start-Process powershell -WorkingDirectory $RepoRoot -ArgumentList @(
        "-NoExit",
        "-Command",
        "`$Host.UI.RawUI.WindowTitle = 'TraceGrid Web (5173)'; npm run dev:web"
    ) | Out-Null
} else {
    Write-Host "[3/3] TraceGrid Web already running on port 5173." -ForegroundColor Green
}

# Wait briefly for HTTP services
for ($i = 0; $i -lt 30; $i++) {
    if ((Test-LocalPort -Port 5000) -and (Test-LocalPort -Port 5173)) { break }
    Start-Sleep -Milliseconds 500
}

Write-Host ""
Write-Host "TraceGrid is ready!" -ForegroundColor Green
Write-Host "  Web App:    http://localhost:5173"
Write-Host "  API Health: http://localhost:5000/api/health"
Write-Host ""
Write-Host "Demo Accounts (Password for all: Password123!):" -ForegroundColor Cyan
Write-Host "  - supervisor.roy@tracegrid.local  (Supervisor - North District)"
Write-Host "  - officer.sharma@tracegrid.local  (Case Officer - North District)"
Write-Host "  - clerk.verma@tracegrid.local     (Data Clerk - North District)"
Write-Host "  - admin.root@tracegrid.local      (System Admin - Global Scope)"
Write-Host "  - reviewer.mehta@tracegrid.local  (Read-Only Reviewer - North District)"
Write-Host ""
