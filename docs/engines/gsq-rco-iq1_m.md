# ISTA-DASLab GSQ-RCO DeepSeek-V4.1-Flash-1214 — IQ1_M preparation (RTX 4090 24 GB + 128 GB RAM)

**Status as of 2026-12-28: PREPARED — DOWNLOAD IN PROGRESS, NOT YET MEASURED.**
No speed, memory, or quality number in this file is a local measurement unless
it appears in the historical references to `UD-IQ3_XXS` / ISTA-DAS-Coder.
Everything in the "Upstream model card" tables is quoted from
<https://huggingface.co/ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF> and
is marked upstream. Replace `Pending` entries only after raw JSON/CSV/logs
exist under `results/`.

## 1. Source and pinned revision

| Item | Value |
|---|---|
| Repository | `ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF` (MIT; base model `deepseek-ai/DeepSeek-V4.1-Flash-1214`) |
| Pinned revision | `02631ea947c2548e52b520d72a8fe63d43804bf5` (last modified 2026-12-22T21:07:28Z; checked 2026-12-28 via the HF API) |
| Architecture | `deepseek41` (same family as the `UD-IQ3_XXS` audit): 763.2B parameters total, 384 routed experts per layer (6 active), vision encoder, 1M-token training context (upstream) |
| Backbone | 551.9B parameters in five shards `DeepSeek-V4.1-Flash-1214-GSQ-RCO-<ID>-0000i-of-00005.gguf`; shard 1 is metadata only |
| Engram | Separate shared file `DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf` (196.6B parameters, 110.60 GB), loaded with `--ple`; identical for all three builds (upstream) |
| Local destination | `D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\` |

## 2. Builds offered (upstream model card)

All rows below are **upstream** published numbers, not re-measured here. The
model card uses GB = 10^9 bytes; GiB figures in this repo are 2^30 bytes.

| Build | bpw | Backbone | Engram (shared) | Total download | AIME25 / GPQA-D / LCB v6 / task avg / recovery (upstream) | Fit on 24 GB VRAM + 128 GB RAM | Decision |
|---|---:|---:|---:|---:|---|---|---|
| `IQ1_S` | 1.50 | 103.84 GB | 110.60 GB | 214.44 GB | 99.58 / 89.90 / 88.95 / 92.81 / 98.9% | Backbone fits with the most RAM headroom | Fallback if RAM is tight |
| **`IQ1_M`** | **1.75** | **121.04 GB** | **110.60 GB** | **231.64 GB** | **99.17 / 91.58 / 91.24 / 94.00 / 100.2%** | Backbone needs about 20 GB VRAM + about 100 GB RAM after GPU offload; Engram stays mmap'd on NVMe | **Selected (prepared)** |
| `IQ2_XXS` | 2.00 | 138.81 GB | 110.60 GB | 249.40 GB | 99.58 / 91.08 / 89.90 / 93.52 / 99.7% | About 115+ GB would have to stay in RAM after GPU offload — too close to 128 GB total | Not selected |
| Base `deepseek-ai/DeepSeek-V4.1-Flash-1214` (FP8/FP4, vLLM) | n/a | n/a | n/a | n/a | 99.58 / 91.25 / 90.67 / 93.83 / 100.0% | Reference row | Reference |

Upstream caveats from the model card:

- Benchmarks were run in llama.cpp with the Engram tables at BF16; the
  published `Engram-IQ4_NL` file was not used for those runs and the benchmarks
  were not repeated with it.
- `IQ1_M` and `IQ2_XXS` are within benchmark noise of the base model (task
  averages differ by 0.2 and 0.3 points); `IQ1_S` retains 98.9% recovery.
- Non-uniform quantization: for `IQ1_M` the 120 routed-expert tensors are
  assigned 90 `IQ1_S`, 6 `IQ1_M`, 19 `IQ2_XXS`, 1 `IQ2_XS`, 4 `IQ2_S`; the
  down projections get more bits than gate/up. Of the 391 dense/other tensors,
  243/244 are `Q5_K`, 80/81 `Q8_0`, 67 `BF16`; norms stay `F32`. Per-tensor
  allocation: `tensor-allocation/DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M.rco-allocation.txt`
  in the upstream repo.
- The Engram tables are read sparsely (one row per token) via mmap; they need
  neither VRAM nor RAM but should sit on an SSD (upstream).
- The Engram/DSpark files of `DeepSeek-V4.1-Flash-1017` hold different values
  and must not be paired with 1214 weights (upstream model card).

## 3. Files to download for IQ1_M (revision `02631ea9...`)

The selected set is **IQ1_M + Engram IQ4_NL + mmproj Q8_0**: 232,153,032,997
bytes = 232.15 GB = 216.21 GiB. Sizes and LFS SHA-256 values come from the HF
API model listing (checked 2026-12-28).

| File | Bytes | GiB | LFS SHA-256 |
|---|---:|---:|---|
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-00001-of-00005.gguf` | 5,779,749 | 0.01 | `d382675d3c36746e39bc332d8917df124b4f27c8383c4ae3700cf436d4dcbf60` |
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-00002-of-00005.gguf` | 39,906,244,064 | 37.17 | `733b153bb47ba1e4e988f0ce4e293a2181c76379cdd8987342ef5aa204dc43e8` |
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-00003-of-00005.gguf` | 39,052,700,384 | 36.37 | `d1847b0e7cffc0fca110de5107ecb17055c06dcce3140e84b30e28ad301291ca` |
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-00004-of-00005.gguf` | 39,715,165,312 | 36.99 | `ce383262780b36df5e2ab1f0395b4c0eb0f95d37d1c722dfd5b543ab71f34665` |
| `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-00005-of-00005.gguf` | 2,359,809,152 | 2.20 | `9d989b9513fee606692b72cbcd64ea443d99fec89cd634074c1beaa5f35fa105` |
| `DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf` | 110,595,290,720 | 103.00 | `ddac0174e07f396ddf1933e651b6e595681cadee1bb8719179ccae79fd3c214a` |
| `mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf` | 518,043,616 | 0.48 | `56150486a6f469ffc780d11fe75a2f6b506e632889c1b46176823ba7bcf3091d` |

Optional shared files (not downloaded on 2026-12-28): `mmproj-...-BF16.gguf`
(972,208,096 bytes) and `dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf`
(8,506,280,032 bytes). The DSpark draft adds speculative decoding upstream
(1.17–1.26× at temperature 1.0, 1.47–1.51× greedy on one or two H200 GPUs;
not measured on this PC). On 24 GB VRAM an extra 8.51 GB draft competes with a
121 GB backbone, so `-Draft` is off by default.

## 4. Why IQ1_M on this PC

Estimates only (not measured); confirmed numbers will replace this section
after the first run.

- Hardware: RTX 4090 with 24,563 MiB VRAM (about 22.4 GiB free after the
  desktop), 128 GB RAM (127.7 GB visible), i9-13900K, Windows 11, D: NVMe SSD.
- `IQ1_M`: 121.04 GB backbone (~112.7 GiB). With roughly 19–21 GB left on the
  GPU for weights, about 100 GB (~93 GiB) of backbone has to live in system
  RAM. That fits in 127.7 GB visible RAM if other RAM-heavy processes are
  closed (WSL `vmmemWSL` alone was using 6.9 GB on 2026-12-28). The 110.60 GB
  Engram table stays memory-mapped on the D: NVMe SSD and is read per token.
- `IQ1_S`: 103.84 GB backbone (~96.7 GiB) leaves about 10% more RAM headroom
  for a small quality drop (98.9% vs 100.2% recovery upstream).
- `IQ2_XXS`: 138.81 GB backbone (~129.3 GiB) would leave roughly 10 GiB for
  Windows and KV cache after GPU offload — too tight for 128 GB, and it also
  needs the most disk (249.40 GB). Not selected.
- Disk before this change: C: 12.7 GB free, D: 39.2 GB free, G: 43 GB free
  (USB) — not enough for any build. The old `UD-IQ3_XXS` folder was deleted
  on 2026-12-28 at the user's direction (section 5).

## 5. Dependency audit (2026-12-28, this PC)

| Requirement | Status | Evidence |
|---|---|---|
| llama.cpp with DeepSeek-V4.1 and `--ple` | **Present** | `C:\Users\MSI\qwen4-a3b-bench\llama-b13400\llama-server.exe` (1.2.0-dev, build 13400, commit `e14727229`, Clang 22.1.8). `--help` lists `--ple, --shard FNAME,...` and `--spec-type ... draft-dspark ...`. This is the configured `llama_server_bin`. |
| Second llama.cpp build | Present | Unsloth prebuilt `b13029-mix-3d14997` (1.1.1-dev, commit `19c1e86`, built 2026-12-06) at `C:\Users\MSI\.unsloth\llama.cpp\build\bin\Release\`: source has `src/models/deepseek41.cpp`; `--help` lists `--ple`, `--spec-type draft-dspark`, `--reasoning-effort`, `--mmproj`. Only `llama-server.exe`, `llama-bench.exe`, `llama-quantize.exe` exist there (no `llama-cli.exe`). |
| CUDA 13 runtime DLLs | Present | `cudart64_13.dll`, `cublas64_13.dll`, `cublasLt64_13.dll` in `C:\Users\MSI\.unsloth\studio\unsloth_studio\Lib\site-packages\torch\lib`; prepend that directory to `PATH` (the repo launchers do). With it, b13029 `llama-bench --list-devices` found `CUDA0: NVIDIA GeForce RTX 4090 (24563 MiB, 22405 MiB free)`. |
| `hf` CLI | Present and working | `C:\Users\MSI\miniconda3\Scripts\hf.exe` — huggingface_hub 0.35.3, hf_xet 1.8.0, hf_transfer 0.1.9, Python 3.11.5. The repo is public (`gated: false`, MIT) so no login is needed; a test download of `README.md` + `chat_template.jinja` on 2026-12-28 succeeded. |
| Python 3.11 (miniconda3) | Present | Not needed for GGUF inference; benchmark clients are stdlib only. |
| LM Studio llama.cpp backend 2.34.0 | **Not suitable** | `llama-server.exe --help` (in `.lmstudio\extensions\backends\...-cuda12-avx2-2.34.0`) has `--spec-type draft-dspark`, `--reasoning-effort` and `--lazy-mode`, but no `--ple` / `--shard`, so the separate Engram file cannot be loaded. |
| Ollama 0.40.1 | **Not usable** | `ollama list` failed: server process exits with status 1 in a loop (`ollama exited err="exit status 1"`), and it has no `--ple` workflow for this layout. |
| Strata / `RustingStrata` | **Not usable for DeepSeek** | Current Strata retired DeepSeek-V4.1: upstream `docs/DEEPSEEK41.md` says 0.2.13 was the last version that set it up, and the installed terminal 0.1.83 `strata models list` reports four DeepSeek rows as `retired`. The isolated Strata 0.2.13 in `D:\Strata0213` remains in use for the 1017 Coder arm only. |
| Docker `llama-server.exe` (2026-08-10) | Not checked / not used | Older than the DeepSeek-V4.1 builds above. |

## 6. What changed on disk (2026-12-28)

- **Deleted:** `D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\` (Unsloth
  `UD-IQ3_XXS`, 367.63 GiB / 394.7 GB, 7 shards) at the user's direction to
  free disk space. D: free went from 39.22 GiB to 406.84 GiB. The historical
  `UD-IQ3_XXS` numbers elsewhere in this repository were measured before this
  deletion and remain valid as history; `scripts/config.local.json` still has
  the old `models_dir` entry for reference only.
- **Created:** `D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\` and
  started the IQ1_M + Engram + mmproj Q8_0 download with `hf download` at about
  05:37 local time (UTC+7) on 2026-12-28
  (`.\scripts\gsq-rco\download_gsq_rco.ps1 -Quant IQ1_M -Vision`).
- **Download status at the time of this update: IN PROGRESS.** Shard 1, shard
  5 and the mmproj were complete; shards 2–4 and the Engram file were still
  downloading. Do not treat the set as ready or run benchmarks until the
  download reports finished and file sizes match section 3.
- **Untouched:** `D:\Strata0213\data\models\deepseek-v4.1-flash-ISTA-DAS-Coder\`
  and `...\deepseek-v4.1-flash-shared\` (ISTA-DAS-Coder 1017 set: 5 shards
  67.17 GiB + 1017 Engram 103.00 GiB + 1017 DSpark 7.43 GiB + mmproj 0.91 GiB).
  Those files belong to `DeepSeek-V4.1-Flash-1017` and are not reused for 1214
  because the Engram tables differ.

## 7. Launch profile (prepared; not yet validated for GSQ-RCO)

New helpers: `scripts/gsq-rco/download_gsq_rco.ps1`, `start_gsq_rco.ps1`
(dry run by default, `-Run` starts) and `stop_gsq_rco.ps1`. Config keys:
`gsq_rco_dir` (destination / model directory), `hf_exe`; engine entry
`gsq_rco_llamacpp`.

```powershell
cd D:\Github\deepseek-v4.1-flash-1214-rtx4090-audit

# 1. Check plan + free space (downloads nothing)
.\scripts\gsq-rco\download_gsq_rco.ps1 -Quant IQ1_M -Vision -PlanOnly

# 2. Download (resumable; uses hf CLI)
.\scripts\gsq-rco\download_gsq_rco.ps1 -Quant IQ1_M -Vision

# 3. Dry run of the server command, then start
.\scripts\gsq-rco\start_gsq_rco.ps1 -Quant IQ1_M -Context 32768 -Vision
.\scripts\gsq-rco\start_gsq_rco.ps1 -Quant IQ1_M -Context 32768 -Vision -Run

# 4. Stop
.\scripts\gsq-rco\stop_gsq_rco.ps1 -Label deepseek-v41-gsq-rco-iq1_m-32k -Port 18097
```

Engine flags in `start_gsq_rco.ps1` (starting profile carried over from the
measured `UD-IQ3_XXS` llama.cpp run; **not tuned for GSQ-RCO IQ1_M**):
`--model <shard1> --ple <Engram> --alias deepseek-v4.1-flash-1214-gsq-rco
--host 127.0.0.1 --port 18097 --ctx-size 32768 --parallel 1 --threads 16
--threads-batch 16 --batch-size 2048 --ubatch-size 512 --load-mode auto
--lazy-mode auto -cmoe --moe-cache-mib 8192 --moe-cache-cpu-share 0
--jinja --reasoning-format deepseek --cache-ram 0 --temp 1.0 --top-p 1.0
--top-k 0 --min-p 0.0 --seed 42 --metrics` plus `--mmproj
mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf` with `-Vision`, and
`--reasoning on --reasoning-effort <level>` when `-ReasoningEffort` is given,
and `--model-draft <dspark> --spec-type draft-dspark` with `-Draft`.

Differences from the `UD-IQ3_XXS` launcher and why:

- `--ple <Engram>` is required by every GSQ-RCO build; the Engram table is a
  separate shared file instead of shard 7.
- `-ot per_layer_token_embd.weight=CPU` is omitted: the Engram tensor is not
  inside the backbone shards for GSQ-RCO.
- `--lazy-mode auto` (default) keeps the Engram table read on demand from the
  mmap'd file; the model card says auto already handles tensors over 4 GiB.
- Upstream notes that conversations without tools drop earlier reasoning by
  default in DeepSeek's format; `--no-reasoning-preserve` restores it if needed
  (not passed by default).

## 8. Measurement plan (pending; run only after the download completes)

1. Confirm every file in section 3 exists with the listed size; `hf download`
   re-run is a no-op check when files are complete.
2. One server at a time: check ports 18097/18099/18098 and
   `nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader`.
   On 2026-12-28 the NemoChonk / Mistral 5 Nano audit server held port 18096
   and about 22.6 GiB VRAM (`strata-nemochonk.exe`), so do not start DeepSeek
   until that server is stopped by its own audit helper.
3. Start with `start_gsq_rco.ps1 ... -Run`; record startup time, VRAM/RAM,
   `/props`, and the `model loaded` / `listening on` log lines.
4. Correctness gate: `scripts/run_cross_engine_eval.py --engine llamacpp
   --base-url http://127.0.0.1:18097 --model deepseek-v4.1-flash-1214-gsq-rco
   --reasoning-effort off --effort-style deepseek --temperature 0.7 --top-p
   0.9 --top-k 0`, then `scripts/run_context_sweep.py` with the canonical
   tiers that fit (repo target <=32,768 unless the fit check says otherwise),
   then `scripts/bench_deepseek_v41.py` for smoke/identity/decode/prefill/
   six-problem thinking off-on/thinking probe/JSON/code.
5. Save new timestamped outputs under `results/deepseek-2026-12/gsq-rco/`
   (new files only; never overwrite existing results) and update this report,
   README, AGENTS.md and the comparison matrix with the measured numbers.

## 9. Open items / unmeasured questions

- Actual decode/prefill speed of `IQ1_M` on llama.cpp b13400 with `--ple`
  (expected to differ from `UD-IQ3_XXS` because the backbone is 121.04 GB
  instead of 233.5 GB non-Engram, so more of it fits in RAM/VRAM; unmeasured).
- Best `--moe-cache-mib`, `--load-mode`, `--ubatch-size` for this quant;
  `--moe-cache-mib auto` was rejected by b13400 for `UD-IQ3_XXS` and is not
  used here.
- RAM peak with the 110.60 GB Engram file on the D: NVMe SSD (mmap page cache
  behaviour on Windows).
- Whether the isolated Strata 0.2.13 `strata-dsv41` engine (which listed a
  retired `deepseek-v4.1-flash-ist-das-2.00bpw` entry in the installed
  terminal's model list) can serve any GSQ-RCO build; untested, and the
  current Strata releases no longer run DeepSeek at all.
- Vision (`-Vision`) and DSpark (`-Draft`) are wired in the launcher but
  neither is downloaded/tested yet (DSpark not downloaded).
