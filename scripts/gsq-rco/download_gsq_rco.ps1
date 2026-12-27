<#
  download_gsq_rco.ps1 - download an ISTA-DASLab GSQ-RCO DeepSeek-V4.1-Flash-1214
  build (IQ1_M / IQ1_S / IQ2_XXS) plus the shared 1214 Engram table with the
  `hf` CLI (huggingface_hub).

  Repo : ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF (public, MIT, no login)
  Files: 5 backbone shards DeepSeek-V4.1-Flash-1214-GSQ-RCO-<Quant>-0000i-of-00005.gguf
         DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf (shared, needed by every build)
         optional: mmproj-...-Q8_0.gguf (-Vision), dspark-...-MXFP4.gguf (-Draft)
         plus chat_template.jinja, README.md and the RCO allocation text.

  Checks free disk space on the destination drive before downloading (sizes are
  the exact byte sizes published in the repo). Safe to re-run: `hf download`
  resumes/verifies existing files.

  Destination resolution: -Dest > GSQ_RCO_MODELS_DIR > gsq_rco_dir in
  scripts/config.local.json > actionable error.
  hf CLI resolution: -HfExe > HF_CLI > hf_exe in config.local.json > 'hf'.

  Examples:
    .\download_gsq_rco.ps1 -Quant IQ1_M -Vision -PlanOnly
    .\download_gsq_rco.ps1 -Quant IQ1_M -Vision
    .\download_gsq_rco.ps1 -Quant IQ1_S -PlanOnly
#>
[CmdletBinding()]
param(
    [ValidateSet('IQ1_M','IQ1_S','IQ2_XXS')]
    [string]$Quant = 'IQ1_M',
    [switch]$Vision,
    [switch]$Draft,
    [switch]$PlanOnly,
    [string]$Dest = '',
    [string]$HfExe = ''
)

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'config-resolve.ps1')

$Repo = 'ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF'
$Dest = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('Dest')) -CliValue $Dest `
    -EnvName 'GSQ_RCO_MODELS_DIR' -ConfigKey 'gsq_rco_dir' -ParamName 'Dest' -ExampleKey 'gsq_rco_dir'
$HfExe = Resolve-DeepSeekConfigString -HasCli ($PSBoundParameters.ContainsKey('HfExe')) -CliValue $HfExe `
    -EnvName 'HF_CLI' -ConfigKey 'hf_exe' -ParamName 'HfExe' -ExampleKey 'hf_exe' -DefaultValue 'hf'
$hfCmd = Get-Command $HfExe -ErrorAction SilentlyContinue
if (-not $hfCmd) { throw "hf CLI not found: $HfExe (install huggingface_hub or set -HfExe / hf_exe)." }
$HfPath = $hfCmd.Source

# Exact byte sizes published in the repo (2026-12-22 revision
# 02631ea947c2548e52b520d72a8fe63d43804bf5); GB in the model card is 10^9 bytes.
$BackboneBytes = @{
    'IQ1_S'   = 103840430821L
    'IQ1_M'   = 121039698661L
    'IQ2_XXS' = 138805689031L
}
$EngramBytes = 110595290720L
$MmprojBytes = 518043616L       # mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf
$DraftBytes  = 8506280032L      # dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf

$Need = $BackboneBytes[$Quant] + $EngramBytes
if ($Vision) { $Need += $MmprojBytes }
if ($Draft)  { $Need += $DraftBytes }

$DriveName = (Split-Path -Qualifier $Dest).TrimEnd(':')
$Drive = Get-PSDrive -Name $DriveName -ErrorAction SilentlyContinue
if (-not $Drive) { throw "Destination drive not found: ${DriveName}: ($Dest)" }
$FreeBytes = $Drive.Free
$NeedGiB = [math]::Round($Need / 1GB, 2)
$FreeGiB = [math]::Round($FreeBytes / 1GB, 2)
$Extra = @()
if ($Vision) { $Extra += 'mmproj Q8_0' }
if ($Draft)  { $Extra += 'dspark MXFP4' }
$ExtraLabel = if ($Extra.Count) { ' + ' + ($Extra -join ' + ') } else { '' }

Write-Host 'ISTA-DASLab GSQ-RCO DeepSeek-V4.1-Flash-1214 download' -ForegroundColor Cyan
Write-Host "  repo   : $Repo"
Write-Host "  build  : $Quant"
Write-Host "  dest   : $Dest"
Write-Host "  hf     : $HfPath"
Write-Host ("  needs  : {0} GiB (backbone + Engram{1}) = {2} GB decimal" -f $NeedGiB, $ExtraLabel, [math]::Round($Need / 1e9, 2))
Write-Host ("  {0}: free : {1} GiB" -f $DriveName, $FreeGiB)

$Include = @(
    "*GSQ-RCO-$Quant-*.gguf",
    '*Engram-IQ4_NL.gguf',
    "tensor-allocation/*GSQ-RCO-$Quant.rco-allocation.txt",
    'chat_template.jinja',
    'README.md'
)
if ($Vision) { $Include += 'mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf' }
if ($Draft)  { $Include += 'dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf' }

if ($PlanOnly) {
    Write-Host "`nCommand that would run (PlanOnly):"
    Write-Host ("  `"{0}`" download {1} --include {2} --local-dir `"{3}`"" -f $HfPath, $Repo, (($Include | ForEach-Object { "`"$_`"" }) -join ' '), $Dest)
    if ($FreeBytes -lt $Need) {
        Write-Warning ("Not enough free space: short by {0} GiB. Free space first or pick a smaller build / another drive." -f [math]::Round(($Need - $FreeBytes) / 1GB, 2))
    } else {
        Write-Host ("Space OK: about {0} GiB would remain after download." -f [math]::Round(($FreeBytes - $Need) / 1GB, 2))
    }
    exit 0
}

if ($FreeBytes -lt $Need) {
    throw ("Not enough free space on {0}: need {1} GiB, {2} GiB free (short by {3} GiB)." -f $DriveName, $NeedGiB, $FreeGiB, [math]::Round(($Need - $FreeBytes) / 1GB, 2))
}

New-Item -ItemType Directory -Force -Path $Dest | Out-Null

# hf writes progress lines to stderr; Windows PowerShell turns native stderr into
# error records when $ErrorActionPreference is Stop, so relax it around the call
# and check the exit code instead.
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& $HfPath download $Repo --include @Include --local-dir $Dest
$code = $LASTEXITCODE
$ErrorActionPreference = $prevEap
if ($code -ne 0) { throw "hf download failed (exit code $code)." }

Write-Host "`nDownload finished. GGUF files in ${Dest}:"
Get-ChildItem -LiteralPath $Dest -Filter '*.gguf' | Sort-Object Name |
    ForEach-Object { "{0,8:N2} GiB  {1}" -f ($_.Length / 1GB), $_.Name }
$startArgs = "-Quant $Quant"
if ($Vision) { $startArgs += ' -Vision' }
if ($Draft)  { $startArgs += ' -Draft' }
Write-Host "`nStart the server: .\scripts\gsq-rco\start_gsq_rco.ps1 $startArgs -Run"
