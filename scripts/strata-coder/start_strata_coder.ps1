# start_strata_coder.ps1 - start the installed ISTA-DAS-Coder model through
# the isolated Strata 0.2.13 terminal (D:\Strata0213) and the official signed
# strata-dsv41 0.1.59 engine package. Does not use the local IQ3_XXS patch.
#
# Dry run by default. Add -Run to start. Refuses a busy port, waits for the
# server's `ready:` line, /v1/models, and the engine's VRAM threshold.
param(
    [int]$Port = 18097,
    [string]$StrataDir = '',
    [string]$Config = '',
    [string]$Label = 'strata-coder',
    [int]$ReadyTimeoutSeconds = 600,
    [int]$MinVramMiB = 15000,
    [switch]$Run
)

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'config-resolve.ps1')
$StrataDir = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('StrataDir')) -CliValue $StrataDir `
    -EnvName 'STRATA_DIR' -ConfigKey 'strata_dir' -ParamName 'StrataDir' -ExampleKey 'strata_dir'
$StrataDir = (Resolve-Path $StrataDir).Path
$term = Join-Path $StrataDir 'terminal\current'
if (-not $Config) {
    $Config = Resolve-DeepSeekConfigString -EnvName 'STRATA_CODER_CONFIG' -ConfigKey 'strata_coder_config' -ExampleKey 'strata_coder_config' -DefaultValue (Join-Path $StrataDir 'terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.json')
}

foreach ($p in @($term, $Config)) {
    if (-not (Test-Path $p)) { throw "Missing required path: $p" }
}
$cfg = Get-Content $Config -Raw | ConvertFrom-Json
$exe = [string]$cfg.exe
$tokenizer = [string]$cfg.tokenizer
$engineLog = [string]$cfg.log
$pack = $null
$cfgArgs = @($cfg.args)
for ($i = 0; $i -lt $cfgArgs.Count - 1; $i++) {
    if ($cfgArgs[$i] -eq '--pack') { $pack = [string]$cfgArgs[$i + 1]; break }
}
if (-not $pack) { throw "No --pack argument found in $Config" }

$py = Join-Path $term 'python\python.exe'
$server = Join-Path $term 'serve\server.py'
foreach ($p in @($py, $server, $exe,
        (Join-Path $pack 'ds4.txt'), (Join-Path $pack 'tensors.txt'),
        (Join-Path $tokenizer 'vocab.json'))) {
    if (-not (Test-Path $p)) { throw "Missing required file: $p" }
}

$logs = Join-Path $StrataDir 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$outLog = Join-Path $logs "$Label-stdout.log"
$errLog = Join-Path $logs "$Label-stderr.log"
$pidPath = Join-Path $logs "$Label.pid"

$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($busy) {
    if ($Run) { throw "Port $Port is already in use (pid $($busy[0].OwningProcess)); refusing to start." }
    Write-Host "Port $Port is already in use (pid $($busy[0].OwningProcess))." -ForegroundColor Yellow
}

Write-Host 'Official-engine Strata 0.2.13 ISTA-DAS-Coder server' -ForegroundColor Cyan
Write-Host "  label     : $Label"
Write-Host "  url       : http://127.0.0.1:$Port/v1"
Write-Host "  engine    : $exe"
Write-Host "  pack      : $pack"
Write-Host "  config    : $Config"
Write-Host "  engine log: $engineLog"
Write-Host "  stdout    : $outLog"
Write-Host "  stderr    : $errLog"
Write-Host "  command   : $py $server --engine strata --config $Config --port $Port --host 127.0.0.1"

if (-not $Run) {
    Write-Host 'DRY RUN: nothing started. Re-run with -Run.' -ForegroundColor Yellow
    exit 0
}

# Isolated environment for the 0.2.13 terminal; the normal Strata 0.2.33 install is untouched.
$env:STRATA_DATA_DIR = $StrataDir
$env:LOCALAPPDATA = Join-Path $StrataDir 'LocalAppData'
$env:APPDATA = Join-Path $StrataDir 'AppData\Roaming'
$env:PYTHONIOENCODING = 'utf-8'
$engineDir = Split-Path -Parent $exe
$env:PATH = $engineDir + ';' + $env:PATH

Remove-Item $outLog, $errLog, $pidPath -ErrorAction SilentlyContinue
$proc = Start-Process -FilePath $py -ArgumentList @($server, '--engine', 'strata', '--config', $Config,
        '--port', "$Port", '--host', '127.0.0.1') -WorkingDirectory $term -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput $outLog -RedirectStandardError $errLog
$proc.Id | Set-Content $pidPath -Encoding ascii

$deadline = (Get-Date).AddSeconds($ReadyTimeoutSeconds)
$ready = $false
$lastVram = 0
while ((Get-Date) -lt $deadline) {
    if ($proc.HasExited) { break }
    Start-Sleep -Seconds 2
    $stdout = if (Test-Path $outLog) { Get-Content $outLog -Raw -ErrorAction SilentlyContinue } else { '' }
    if ($stdout -notmatch '(?m)^ready:') { continue }
    try {
        $models = Invoke-RestMethod "http://127.0.0.1:$Port/v1/models" -TimeoutSec 3
        $lastVram = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
        if ($models.data[0].id -and $lastVram -ge $MinVramMiB) { $ready = $true; break }
    } catch { }
}

if (-not $ready) {
    Write-Host "Coder server did not become ready (pid $($proc.Id), exited=$($proc.HasExited), vram=${lastVram} MiB)." -ForegroundColor Red
    if (Test-Path $outLog) { Get-Content $outLog -Tail 25 | ForEach-Object { "out| $_" } }
    if (Test-Path $errLog) { Get-Content $errLog -Tail 15 | ForEach-Object { "err| $_" } }
    if (Test-Path $engineLog) { Get-Content $engineLog -Tail 20 | ForEach-Object { "eng| $_" } }
    foreach ($k in @(Get-CimInstance Win32_Process -Filter "ParentProcessId=$($proc.Id)" -ErrorAction SilentlyContinue)) {
        if ($k.Name -match '^strata-dsv41(\.exe)?$') { Stop-Process -Id $k.ProcessId -Force -ErrorAction SilentlyContinue }
    }
    if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item $pidPath -ErrorAction SilentlyContinue
    exit 1
}

Start-Sleep -Seconds 2
$model = (Invoke-RestMethod "http://127.0.0.1:$Port/v1/models" -TimeoutSec 5).data[0].id
$used = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
Write-Host ("READY pid={0} model={1} vram_used={2} MiB url=http://127.0.0.1:{3}/" -f $proc.Id, $model, $used, $Port) -ForegroundColor Green
exit 0
