# stop_strata_coder.ps1 - stop the ISTA-DAS-Coder server started by
# start_strata_coder.ps1. Verifies the PID file, server command line, and
# engine child match the isolated Strata folder and Coder config before
# stopping them; waits for the port to clear and VRAM to return to idle.
param(
    [string]$StrataDir = '',
    [string]$Label = 'strata-coder',
    [int]$Port = 18097,
    [int]$IdleMaxMiB = 3000,
    [int]$WaitSeconds = 90
)

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'config-resolve.ps1')
$StrataDir = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('StrataDir')) -CliValue $StrataDir `
    -EnvName 'STRATA_DIR' -ConfigKey 'strata_dir' -ParamName 'StrataDir' -ExampleKey 'strata_dir'
$StrataDir = (Resolve-Path $StrataDir).Path
$logs = Join-Path $StrataDir 'logs'
$pidPath = Join-Path $logs "$Label.pid"
if (-not (Test-Path $pidPath)) { throw "Missing PID file: $pidPath" }
$serverPid = [int](Get-Content $pidPath -Raw).Trim()
$p = Get-CimInstance Win32_Process -Filter "ProcessId=$serverPid" -ErrorAction SilentlyContinue
if (-not $p) {
    Write-Host "PID $serverPid is not running; removing stale PID file." -ForegroundColor Yellow
    Remove-Item $pidPath -ErrorAction SilentlyContinue
    exit 0
}
if ($p.Name -ne 'python.exe' -or $p.CommandLine -notmatch 'server\.py' `
        -or $p.CommandLine -notmatch 'strata-deepseek-v4\.1-flash-ista-das-coder\.json' `
        -or $p.CommandLine -notmatch [regex]::Escape($StrataDir)) {
    throw "PID $serverPid is not the isolated Strata Coder server for $StrataDir; refusing to stop."
}

Write-Host "Stopping Strata ISTA-DAS-Coder server pid=$serverPid ..." -ForegroundColor Cyan
$kids = Get-CimInstance Win32_Process -Filter "ParentProcessId=$serverPid" -ErrorAction SilentlyContinue
foreach ($k in $kids) {
    if ($k.Name -match '^strata-dsv41(\.exe)?$' -and $k.CommandLine -match [regex]::Escape($StrataDir)) {
        Write-Host "  stopping engine child pid=$($k.ProcessId) $($k.Name)"
        Stop-Process -Id $k.ProcessId -Force -ErrorAction SilentlyContinue
    }
}
Stop-Process -Id $serverPid -Force -ErrorAction SilentlyContinue

$deadline = (Get-Date).AddSeconds($WaitSeconds)
$busy = $null
$vram = 99999
do {
    Start-Sleep -Seconds 2
    $busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
    $vram = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
} while ((Get-Date) -lt $deadline -and ($busy -or $vram -gt $IdleMaxMiB))
if (-not (Get-Process -Id $serverPid -ErrorAction SilentlyContinue)) { Remove-Item $pidPath -ErrorAction SilentlyContinue }
Write-Host ("stopped={0} port_busy={1} vram_used_mib={2}" -f (-not (Get-Process -Id $serverPid -ErrorAction SilentlyContinue)), [bool]$busy, $vram) -ForegroundColor Green
exit 0
