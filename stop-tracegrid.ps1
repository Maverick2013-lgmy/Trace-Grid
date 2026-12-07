<#
.SYNOPSIS
  Stops TraceGrid API (5000), Web (5173), and portable PostgreSQL 16 (5432).
#>

$PgRoot = Join-Path $env:LOCALAPPDATA "tracegrid-pg"
$PgCtl = Join-Path $PgRoot "pgsql\bin\pg_ctl.exe"
$PgData = Join-Path $PgRoot "data"

foreach ($port in @(5173, 5000)) {
    $conns = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    foreach ($c in $conns) {
        if ($c.OwningProcess -gt 0) {
            Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue
            Write-Host "Stopped process $($c.OwningProcess) on port $port"
        }
    }
}

if ((Test-Path $PgCtl) -and (Get-Process -Name "postgres" -ErrorAction SilentlyContinue)) {
    & $PgCtl -D $PgData stop -m fast | Out-Null
    Write-Host "Stopped portable PostgreSQL 16."
}
