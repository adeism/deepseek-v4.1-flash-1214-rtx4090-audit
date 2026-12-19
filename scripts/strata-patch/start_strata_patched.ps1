# start_strata_patched.ps1 - start DeepSeek-V4.1-Flash-1214 UD-IQ3_XXS through
# the isolated Strata 0.2.13 terminal (D:\Strata0213) with the patched
# strata-dsv41 engine (mixed low-bit gate/up + MXFP4 down support).
#
# Dry run by default. Add -Run to start. Refuses a busy port. Writes the run
# config and logs under <StrataDir>\logs\ and waits for /v1/models.
param(
    [int]$Port = 18097,
    [int]$Context = 32768,
    [string]$StrataDir = '',
    [string]$Label = 'strata-deepseek-v41-iq3xxs',
    [string]$CudaBin = '',
    [switch]$Run
)

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'config-resolve.ps1')
$StrataDir = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('StrataDir')) -CliValue $StrataDir `
    -EnvName 'STRATA_DIR' -ConfigKey 'strata_dir' -ParamName 'StrataDir' -ExampleKey 'strata_dir'
$CudaBin = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('CudaBin')) -CliValue $CudaBin `
    -EnvName 'STRATA_CUDA_BIN' -ConfigKey 'cuda12_bin' -ParamName 'CudaBin' -ExampleKey 'cuda12_bin'
$StrataDir = (Resolve-Path $StrataDir).Path
$term = Join-Path $StrataDir 'terminal\current'
$py = Join-Path $term 'python\python.exe'
$server = Join-Path $term 'serve\server.py'
$exe = Join-Path $StrataDir 'build-dsv41\strata-dsv41.exe'
$pack = Join-Path $StrataDir 'packs\ud-iq3xxs'
$logs = Join-Path $StrataDir 'logs'
$cfgPath = Join-Path $StrataDir "$Label.json"
$outLog = Join-Path $logs "$Label-stdout.log"
$errLog = Join-Path $logs "$Label-stderr.log"
$pidPath = Join-Path $logs "$Label.pid"

foreach ($p in @($py, $server, $exe, (Join-Path $pack 'ds4.txt'), (Join-Path $pack 'tokenizer\vocab.json'))) {
    if (-not (Test-Path $p)) { throw "Missing required file: $p" }
}
New-Item -ItemType Directory -Force -Path $logs | Out-Null

$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($busy) {
    if ($Run) { throw "Port $Port is already in use (pid $($busy[0].OwningProcess)); refusing to start." }
    Write-Host "Port $Port is already in use (pid $($busy[0].OwningProcess))." -ForegroundColor Yellow
}

$cfg = [ordered]@{
    exe = $exe
    args = @('--pack', $pack, '--max-context', "$Context", '--eos', '1', '--vision', 'off',
             '--dspark', 'none', '--gpus', '0')
    cwd = $term
    tokenizer = (Join-Path $pack 'tokenizer')
    model_name = 'deepseek-v4.1-flash'
    arch = 'deepseek41'
    log = (Join-Path $logs "$Label.log")
    lib_dirs = @($CudaBin)
    port = $Port
    host = '127.0.0.1'
    engine_ready_s = 3600
}
$cfg | ConvertTo-Json -Depth 6 | Set-Content $cfgPath -Encoding utf8

Write-Host 'Patched Strata 0.2.13 DeepSeek-V4.1-Flash server' -ForegroundColor Cyan
Write-Host "  label     : $Label"
Write-Host "  url       : http://127.0.0.1:$Port/v1"
Write-Host "  context   : $Context"
Write-Host "  engine    : $exe"
Write-Host "  pack      : $pack"
Write-Host "  config    : $cfgPath"
Write-Host "  stdout    : $outLog"
Write-Host "  stderr    : $errLog"
Write-Host "  command   : $py $server --engine strata --config $cfgPath --port $Port --host 127.0.0.1"

if (-not $Run) {
    Write-Host 'DRY RUN: nothing started. Re-run with -Run.' -ForegroundColor Yellow
    exit 0
}

# Isolated environment for the 0.2.13 terminal; the current Strata install is untouched.
$env:STRATA_DATA_DIR = $StrataDir
$env:LOCALAPPDATA = Join-Path $StrataDir 'LocalAppData'
$env:APPDATA = Join-Path $StrataDir 'AppData\Roaming'
$env:PYTHONIOENCODING = 'utf-8'
$env:PATH = (Split-Path $exe) + ';' + $CudaBin + ';' + $env:PATH

Remove-Item $outLog, $errLog, $pidPath -ErrorAction SilentlyContinue
$proc = Start-Process -FilePath $py -ArgumentList @($server, '--engine', 'strata', '--config', $cfgPath,
        '--port', "$Port", '--host', '127.0.0.1') -WorkingDirectory $term -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput $outLog -RedirectStandardError $errLog
$proc.Id | Set-Content $pidPath -Encoding ascii

$ready = $false
for ($i = 0; $i -lt 150; $i++) {
    Start-Sleep -Seconds 2
    if ($proc.HasExited) { break }
    try {
        $null = Invoke-RestMethod "http://127.0.0.1:$Port/v1/models" -TimeoutSec 3
        $ready = $true
        break
    } catch { }
}
if (-not $ready) {
    Write-Host "Patched Strata server did not become ready (pid $($proc.Id), exited=$($proc.HasExited))." -ForegroundColor Red
    if (Test-Path $outLog) { Get-Content $outLog -Tail 25 | ForEach-Object { "out| $_" } }
    if (Test-Path $errLog) { Get-Content $errLog -Tail 15 | ForEach-Object { "err| $_" } }
    if (Test-Path (Join-Path $logs "$Label.log")) { Get-Content (Join-Path $logs "$Label.log") -Tail 15 | ForEach-Object { "eng| $_" } }
    exit 1
}
$used = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
Write-Host "READY pid=$($proc.Id) vram_used=$used MiB url=http://127.0.0.1:$Port/" -ForegroundColor Green
exit 0
