<#
  start_gsq_rco.ps1 - start an ISTA-DASLab GSQ-RCO DeepSeek-V4.1-Flash-1214 build
  (IQ1_M / IQ1_S / IQ2_XXS) on llama.cpp with the shared 1214 Engram table
  loaded through --ple.

  STATUS (2026-12-28): PREPARED, NOT YET VALIDATED against the downloaded
  GSQ-RCO files (download was still in progress when this script was written).
  The engine flags below are the starting profile carried over from the
  measured UD-IQ3_XXS llama.cpp run on b13400; they are NOT tuned for
  GSQ-RCO IQ1_M. Verify flags with `llama-server --help` for the binary in use.

  Dry run by default. Add -Run to start. Refuses a busy port. Readiness
  requires server log "model loaded" and "listening on", HTTP /health 200,
  VRAM >= 5000 MiB, then a 2 s pause. Writes logs\<Label>.pid, -server.log,
  -server.err, -launch.json.

  Files in the GSQ-RCO directory (config.local.json: gsq_rco_dir):
    DeepSeek-V4.1-Flash-1214-GSQ-RCO-<Quant>-00001-of-00005.gguf  shard 1
        (llama.cpp opens shards 00002..00005 from the same directory)
    DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf                  shared 1214 Engram (--ple)
    mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf                    -Vision only
    dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf                   -Draft only

  Do not pair the 1017 Engram/DSpark/mmproj files under D:\Strata0213 with 1214
  weights: the 1214 Engram table holds different values (upstream model card).

  Resolution: CLI parameter > environment variable > scripts/config.local.json
  > actionable error (see scripts\config-resolve.ps1).
#>
[CmdletBinding()]
param(
    [ValidateSet('IQ1_M','IQ1_S','IQ2_XXS')]
    [string]$Quant = 'IQ1_M',
    [int]$Port = 18097,
    [string]$Label = '',
    [int]$Context = 32768,
    [int]$MoeCacheMiB = 8192,
    [double]$MoeCacheCpuShare = 0.0,
    [int]$Threads = 16,
    [int]$BatchSize = 2048,
    [int]$UbatchSize = 512,
    [string]$LoadMode = 'auto',
    [string]$LazyMode = 'auto',
    [string]$ReasoningEffort = '',
    [string]$ModelDir = '',
    [string]$ModelFile = '',
    [string]$EngramFile = 'DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf',
    [string]$MmprojFile = 'mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf',
    [string]$DraftFile = 'dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf',
    [string]$LlamaServer = '',
    [string]$CudaRuntimeDir = '',
    [string]$Alias = 'deepseek-v4.1-flash-1214-gsq-rco',
    [string]$OutDir = '',
    [switch]$Vision,
    [switch]$Draft,
    [string[]]$ExtraArgs = @(),
    [switch]$Run
)

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'config-resolve.ps1')
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $OutDir) { $OutDir = Join-Path $Root 'logs' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path $OutDir).Path

$QuantLower = $Quant.ToLowerInvariant()
if (-not $Label) { $Label = "deepseek-v41-gsq-rco-$QuantLower-32k" }
if (-not $ModelFile) { $ModelFile = "DeepSeek-V4.1-Flash-1214-GSQ-RCO-$Quant-00001-of-00005.gguf" }

$ModelDir = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('ModelDir')) -CliValue $ModelDir `
    -EnvName 'GSQ_RCO_MODELS_DIR' -ConfigKey 'gsq_rco_dir' -ParamName 'ModelDir' -ExampleKey 'gsq_rco_dir'
$LlamaServer = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('LlamaServer')) -CliValue $LlamaServer `
    -EnvName 'LLAMA_SERVER_BIN' -ConfigKey 'llama_server_bin' -ParamName 'LlamaServer' -ExampleKey 'llama_server_bin'
$CudaRuntimeDir = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('CudaRuntimeDir')) -CliValue $CudaRuntimeDir `
    -EnvName 'DEEPSEEK_CUDA_RUNTIME_DIR' -ConfigKey 'cuda_runtime_dir' -ParamName 'CudaRuntimeDir' -ExampleKey 'cuda_runtime_dir'

$modelPath  = Join-Path $ModelDir $ModelFile
$engramPath = Join-Path $ModelDir $EngramFile
$mmprojPath = Join-Path $ModelDir $MmprojFile
$draftPath  = Join-Path $ModelDir $DraftFile

$required = @($LlamaServer, $modelPath, $engramPath)
if ($ModelFile -match '-00001-of-(\d{5})\.gguf$') {
    for ($i = 2; $i -le [int]$Matches[1]; $i++) {
        $required += (Join-Path $ModelDir ($ModelFile -replace '-00001-of-', ('-{0:d5}-of-' -f $i)))
    }
}
if ($Vision) { $required += $mmprojPath }
if ($Draft)  { $required += $draftPath }
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath $_) })
if ($missing.Count) {
    throw ("Missing required file(s):`n  " + ($missing -join "`n  ") + "`nRun scripts\gsq-rco\download_gsq_rco.ps1 -Quant $Quant first (or check gsq_rco_dir).")
}

# CUDA 13 runtime DLLs live in the Unsloth torch package; without them the
# CUDA backend fails to load ("MoE cache requires a GPU backend" on b13400).
if (Test-Path (Join-Path $CudaRuntimeDir 'cudart64_13.dll')) {
    $env:PATH = $CudaRuntimeDir + ';' + $env:PATH
} else {
    Write-Host "WARNING: cudart64_13.dll not found in $CudaRuntimeDir; CUDA backend may not load." -ForegroundColor Yellow
}

$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($busy) {
    if ($Run) { throw "Port $Port is already in use (pid $($busy[0].OwningProcess)); refusing to start." }
    Write-Host "Port $Port is already in use (pid $($busy[0].OwningProcess))." -ForegroundColor Yellow
}

$argList = @(
    '--model', $modelPath,
    '--ple', $engramPath,
    '--alias', $Alias,
    '--host', '127.0.0.1',
    '--port', "$Port",
    '--ctx-size', "$Context",
    '--parallel', '1',
    '--threads', "$Threads",
    '--threads-batch', "$Threads",
    '--batch-size', "$BatchSize",
    '--ubatch-size', "$UbatchSize",
    '--load-mode', $LoadMode,
    '--lazy-mode', $LazyMode,
    '-cmoe',
    '--moe-cache-mib', "$MoeCacheMiB",
    '--moe-cache-cpu-share', "$MoeCacheCpuShare",
    '--jinja',
    '--reasoning-format', 'deepseek',
    '--cache-ram', '0',
    '--temp', '1.0',
    '--top-p', '1.0',
    '--top-k', '0',
    '--min-p', '0.0',
    '--seed', '42',
    '--metrics'
)
if ($ReasoningEffort) { $argList += @('--reasoning', 'on', '--reasoning-effort', $ReasoningEffort) }
if ($Vision) { $argList += @('--mmproj', $mmprojPath) }
if ($Draft)  { $argList += @('--model-draft', $draftPath, '--spec-type', 'draft-dspark') }
$argList += $ExtraArgs

$serverLog  = Join-Path $OutDir "$Label-server.log"
$serverErr  = Join-Path $OutDir "$Label-server.err"
$pidPath    = Join-Path $OutDir "$Label.pid"
$launchPath = Join-Path $OutDir "$Label-launch.json"

Write-Host 'DeepSeek-V4.1-Flash-1214 GSQ-RCO llama.cpp server' -ForegroundColor Cyan
Write-Host "  label        : $Label"
Write-Host "  quant        : $Quant"
Write-Host "  port         : $Port"
Write-Host "  context      : $Context"
Write-Host "  moe-cache    : ${MoeCacheMiB} MiB (cpu-share $MoeCacheCpuShare), load-mode $LoadMode, lazy-mode $LazyMode"
Write-Host "  threads      : $Threads (batch $Threads), batch $BatchSize, ubatch $UbatchSize"
Write-Host "  model        : $modelPath"
Write-Host "  engram (--ple): $engramPath"
if ($Vision) { Write-Host "  mmproj       : $mmprojPath" }
if ($Draft)  { Write-Host "  draft        : $draftPath (draft-dspark)" }
Write-Host "  server       : $LlamaServer"
Write-Host "  server log   : $serverLog"
Write-Host "  command      : `"$LlamaServer`" $($argList -join ' ')"

if (-not $Run) {
    Write-Host 'DRY RUN: nothing started. Re-run with -Run.' -ForegroundColor Yellow
    exit 0
}

Remove-Item $serverLog, $serverErr, $pidPath -ErrorAction SilentlyContinue
$quotedArgs = $argList | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
$startedAt = (Get-Date).ToString('o')
$proc = Start-Process -FilePath $LlamaServer -ArgumentList $quotedArgs -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput $serverLog -RedirectStandardError $serverErr
$proc.Id | Set-Content $pidPath -Encoding ascii

$ready = $false
$health = $null
for ($i = 0; $i -lt 300; $i++) {
    Start-Sleep -Seconds 2
    if ($proc.HasExited) { break }
    $logText = ''
    if (Test-Path $serverLog) { $logText += (Get-Content $serverLog -Raw -ErrorAction SilentlyContinue) }
    if (Test-Path $serverErr) { $logText += "`n" + (Get-Content $serverErr -Raw -ErrorAction SilentlyContinue) }
    $loadedOk = $logText -match 'model loaded'
    $listenOk = $logText -match "listening on http://127\.0\.0\.1:$Port"
    if ($loadedOk -and $listenOk) {
        try {
            $health = Invoke-RestMethod "http://127.0.0.1:$Port/health" -TimeoutSec 5
            if ($health.status -eq 'ok') {
                $used = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
                if ($used -ge 5000) { $ready = $true; break }
            }
        } catch { }
    }
}
if (-not $ready) {
    Write-Host "Server did not become ready (pid $($proc.Id), exited=$($proc.HasExited))." -ForegroundColor Red
    if (Test-Path $serverLog) { Get-Content $serverLog -Tail 40 | ForEach-Object { "srv| $_" } }
    if (Test-Path $serverErr) { Get-Content $serverErr -Tail 25 | ForEach-Object { "err| $_" } }
    exit 1
}
Start-Sleep -Seconds 2
$used = [int](& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
$free = [int](& nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | Select-Object -First 1)
$os = Get-CimInstance Win32_OperatingSystem
$ramUsedGiB = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 2)
$ramAvailGiB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$sysInfo = [ordered]@{}
try {
    $lp = Get-CimInstance Win32_Process -Filter "ProcessId=$($proc.Id)"
    $sysInfo.launch_command = $lp.CommandLine
} catch { }
$launch = [ordered]@{
    label          = $Label
    started_at     = $startedAt
    pid            = $proc.Id
    port           = $Port
    alias          = $Alias
    quant          = $Quant
    model          = $modelPath
    engram         = $engramPath
    mmproj         = if ($Vision) { $mmprojPath } else { $null }
    draft          = if ($Draft) { $draftPath } else { $null }
    llama_server   = $LlamaServer
    args           = $argList
    context        = $Context
    moe_cache_mib  = $MoeCacheMiB
    moe_cache_cpu_share = $MoeCacheCpuShare
    load_mode      = $LoadMode
    lazy_mode      = $LazyMode
    reasoning_effort = $ReasoningEffort
    threads        = $Threads
    batch_size     = $BatchSize
    ubatch_size    = $UbatchSize
    server_log     = $serverLog
    server_err     = $serverErr
    ready_at       = (Get-Date).ToString('o')
    vram_used_mib  = $used
    vram_free_mib  = $free
    ram_used_gib   = $ramUsedGiB
    ram_avail_gib  = $ramAvailGiB
    health         = $health
    launch_command = $sysInfo.launch_command
}
$launch | ConvertTo-Json -Depth 8 | Set-Content $launchPath -Encoding utf8
Write-Host "READY pid=$($proc.Id) vram_used=$used MiB vram_free=$free MiB ram_used=$ramUsedGiB GiB ram_avail=$ramAvailGiB GiB" -ForegroundColor Green
exit 0
