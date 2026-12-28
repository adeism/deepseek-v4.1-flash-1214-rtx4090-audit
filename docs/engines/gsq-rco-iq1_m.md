# ISTA-DASLab GSQ-RCO DeepSeek-V4.1-Flash-1214 — IQ1_M preparation (RTX 4090 24 GB + 128 GB RAM)

**Status as of 2026-12-28: DOWNLOADED, SIZE-VERIFIED AND MEASURED — llama.cpp
quick suite, cross-engine correctness gate and calibrated 4K/32K context sweep
all complete on this PC (see section 8/9); tuning probes, thinking-on
six-problem, vision input and DSpark are still untested.**

Local numbers in this file were measured on this PC on 2026-12-28 and are tied
to the raw files under `results/deepseek-2026-12/gsq-rco/`. Everything in the
"Upstream model card" tables is quoted from
<https://huggingface.co/ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF> and
is marked upstream.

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

The fit estimates below were written before the first run; the measured peaks
in section 8 (VRAM 19,020 MiB, RAM 112.27 GiB used / 15.42 GiB available) are
consistent with them.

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
- **Download: COMPLETED** at about 06:11 local on 2026-12-28 (33 min 30 s per
  the `hf` progress bar). All seven files in section 3 exist with the exact
  expected byte sizes (checked 2026-12-28); D: free is 190.63 GiB after the
  download. No file was re-hashed here beyond `hf`'s own xet verification.
- **Untouched:** `D:\Strata0213\data\models\deepseek-v4.1-flash-ISTA-DAS-Coder\`
  and `...\deepseek-v4.1-flash-shared\` (ISTA-DAS-Coder 1017 set: 5 shards
  67.17 GiB + 1017 Engram 103.00 GiB + 1017 DSpark 7.43 GiB + mmproj 0.91 GiB).
  Those files belong to `DeepSeek-V4.1-Flash-1017` and are not reused for 1214
  because the Engram tables differ.

## 7. Launch profile (validated 2026-12-28)

New helpers: `scripts/gsq-rco/download_gsq_rco.ps1`, `start_gsq_rco.ps1`
(dry run by default, `-Run` starts) and `stop_gsq_rco.ps1`. Config keys:
`gsq_rco_dir` (destination / model directory), `hf_exe`; engine entry
`gsq_rco_llamacpp`.

The profile below started successfully on 2026-12-28 (`READY pid=64404`,
port 18097, 32,768 context, vision on) after the NemoChonk / Mistral 5 Nano
audit server on port 18096 was stopped with the user's approval
(`strata-nemochonk.exe` + its `serve.server` wrapper; port 18096 free, VRAM
back to 1,488 MiB, 87.3 GiB RAM free before load). It has been started once;
the MoE cache / ubatch / load-mode settings are still untuned for this quant.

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

## 8. Measured results — llama.cpp b13400 quick suite (2026-12-28)

Command (from the repository root; raw output
`results/deepseek-2026-12/gsq-rco/gsq-rco-iq1_m-b13400-20261228-064802.json`,
`.csv`, `-samples.csv`; an earlier two-cell smoke run at 06:47 is in
`gsq-rco-iq1_m-smoke-20261228-064729.*`):

```powershell
python .\scripts\bench_deepseek_v41.py --url http://127.0.0.1:18097 `
  --model deepseek-v4.1-flash-1214-gsq-rco `
  --engine-label "llama.cpp-b13400-DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M" `
  --config logs\deepseek-v41-gsq-rco-iq1_m-32k-launch.json `
  --server-log logs\deepseek-v41-gsq-rco-iq1_m-32k-server.err --llama-pid 64404 `
  --llama-server C:\Users\MSI\qwen4-a3b-bench\llama-b13400\llama-server.exe `
  --tests smoke,identity,decode,prefill,reasoning,thinking,json,code `
  --decode-reps 3 --decode-max-tokens 128 --prefill-targets 512 2048 `
  --reasoning-arms off --thinking-max-tokens 512 `
  --out results\deepseek-2026-12\gsq-rco\gsq-rco-iq1_m-b13400-20261228-064802.json
```

Startup: launcher `READY pid=64404` in **92.2 s** wall (engine log:
`listening on http://127.0.0.1:18097` at 1 min 28.3 s). Loaded with vision
(`mmproj Q8_0`), single slot, 32,768-token context, sampling defaults
temperature 1.0 / top-p 1.0 / top-k 0 / min-p 0.0 / seed 42,
`cache_prompt:false`, thinking off except the thinking probe (effort 75,
temperature 0.7 / top-p 0.9).

| Cell | Prompt / completion | Prefill / TTFT | Decode | Wall | Result |
|---|---|---|---|---|---|
| Smoke (thinking off) | 15 / 8 | 2.86 s (5.29 tok/s) | 7.63 tok/s | 3.78 s | OK `DEEPSEEK_V41_OK` |
| Identity | 19 / 10 | 3.07 s (6.21 tok/s) | 4.59 tok/s | 5.03 s | "I'm Claude, developed by Anthropic." |
| Decode ×3 (128 tok) | 52/49/49 / 128 | 10.16/10.43/10.46 s (5.12/4.70/4.69 tok/s) | **5.155 / 5.029 / 5.655 tok/s** (mean **5.28**) | 34.80 / 35.68 / 32.92 s | finish `length` |
| Prefill + needle | 419 / 3 | 15.70 s (**26.70 tok/s**) | 3.58 tok/s | 16.26 s | `48217` ✓ |
| Prefill + needle | 1,488 / 3 | 27.38 s (**54.35 tok/s**) | 4.03 tok/s | 27.88 s | `48217` ✓ |
| Six-problem, thinking off | 237 / 37 | 15.93 s (14.88 tok/s) | 4.35 tok/s | 24.22 s | **2/6** (E, F correct; `{A:466,B:6,C:223,D:100,E:115,F:89}`) |
| Thinking probe 17×23, effort 75 | 48 / 26 | 11.31 s (4.24 tok/s) | 5.00 tok/s | 16.31 s | `391` ✓, 89 reasoning chars |
| Strict JSON, thinking off | 72 / 127 | 11.79 s (6.11 tok/s) | 4.38 tok/s | 40.58 s | valid 3-object array ✓ |
| Code `is_prime`, thinking off | 41 / 78 | 9.39 s (4.37 tok/s) | 4.72 tok/s | 25.71 s | **6/6** test cases ✓ |

- Peak board VRAM **19,020 MiB** (min free **5,119 MiB**; desktop included);
  idle loaded VRAM 18,926 MiB used / 5,213 MiB free; RAM idle loaded
  108.94 GiB used / 18.76 GiB available; peak RAM used **112.27 GiB** / min
  available **15.42 GiB** (llama-server working set peak 74,006.8 MiB); GPU
  power peak **136.79 W**, temperature peak 49 °C.
- Engine log evidence (`logs/deepseek-v41-gsq-rco-iq1_m-32k-server.err`):
  `pinned 61256.25 of 109552.50 MiB of mmap'd weights, uploads from the others
  are slower` (59.82 of 106.98 GiB host-side weights pinned; the rest streamed
  from mmap). Warnings: `tensor overrides to CPU are used with mmap enabled -
  consider using --load-mode none for better performance`,
  `--cache-idle-slots requires --cache-ram, disabling`, `chat template supports
  preserving reasoning, it is enabled by default`; `image max tokens is capped
  to 940 by default` (model supports up to 1024).
- Interpretation limits: single 32K session, one server start; tiny cells
  (41–72 prompt tokens) show 4.2–6.2 tok/s prompt processing where per-request
  overhead dominates; prefill scales to 26.70 tok/s at 419 tokens and 54.35
  tok/s at 1,488 tokens. Six-problem thinking-off **2/6** vs 3/6 for
  `UD-IQ3_XXS` (llama.cpp and patched Strata) and 1/6 for Coder — a single
  37-token sample, not a stable quality verdict. Identity observed "I'm
  Claude, developed by Anthropic." (same as official Coder). This is a
  different quant and memory layout from the `UD-IQ3_XXS` llama.cpp run
  (backbone 121.04 GB vs 233.5 GB non-Engram; pinned 59.82 GiB here vs
  60,952.5 MiB there): compare cells as separate arms, not a controlled A/B.
- Cross-engine correctness gate (`scripts/run_cross_engine_eval.py --engine
  gsq-rco-llamacpp --base-url http://127.0.0.1:18097 --model
  deepseek-v4.1-flash-1214-gsq-rco --reasoning-effort off --effort-style
  deepseek --temperature 0.7 --top-p 0.9 --top-k 0 --out-dir
  results\deepseek-2026-12\gsq-rco`), raw
  `results/deepseek-2026-12/gsq-rco/cross-engine-eval-gsq-rco-llamacpp-20261228-065250.json`:
  **all checks passed** — `identity` passed, no special-token leak, observed
  "I'm Claude, developed by Anthropic." (7.09 s); `reasoning_17x23` = `391`
  (4.55 s); `strict_json` passed (37.34 s); `is_prime` 6/6 (24.16 s);
  `decode_baseline` passed with 3 × max 1024-token runs finishing `stop` at
  **408 / 449 / 549 completion tokens**: **5.23 / 5.63 / 6.07 tok/s** (mean
  **5.65**), wall 88.59 / 89.59 / 99.92 s, TTFT 10.83 / 10.08 / 9.70 s.
- Calibrated context sweep (`scripts/run_context_sweep.py --engine
  gsq-rco-llamacpp --tiers 4096 32768 --reasoning-effort off --effort-style
  deepseek --temperature 0.7 --top-p 0.9 --top-k 0 --out-dir
  results\deepseek-2026-12\gsq-rco\context-sweep --timeout 3600`), run
  06:59:02-07:07:46 local (523.9 s total), raw
  `results/deepseek-2026-12/gsq-rco/context-sweep/context-sweep-20261228-065902.json`
  (+ `.md`, server log, launch JSON and engine version text in the same
  folder): **both tiers OK, 3-depth multi-needle (10%/50%/90%) all PASS.**

  | Tier | Actual prompt tokens (fill) | Cold prefill & TTFT | Filled-context decode | Warm prefix + ~1K append | VRAM peak / free | 3-depth needle |
  |---|---|---|---|---|---|---|
  | 4K (4,096) | 2,052 (50.1%, capped by reserve; target 2,048) | 57.77 tok/s, 35.55 s | 4.22 tok/s (58 completion, `stop`) | 27.13 s TTFT, +881 tokens (cache_n 2,048), warm decode 4.28 tok/s | 19,020 / 5,119 MiB | 10% / 50% / 90% PASS |
  | 32K (32,768) | 30,281 (92.41%; target 30,146) | 97.79 tok/s, 309.72 s | 4.94 tok/s (256 completion, `length`) | 30.75 s TTFT, +864 tokens (cache_n 30,277), warm decode 4.11 tok/s | 19,020 / 5,119 MiB | 10% / 50% / 90% PASS |

  Both tiers returned the full needle JSON (`CEDAR-HARBOR`, `INC-40917`, port
  `18427`, `eu-north-2`, `a91f4c`, `RT-58231`) and `WARM_ACK` for the warm
  append; per-tier duration 107.05 s (4K) and 416.77 s (32K). GPU power in the
  sweep peaked at 60.59 W, 51 °C (board VRAM unchanged at 19,020 MiB used /
  5,119 MiB free throughout). Tier time is dominated by the cold prefill of
  the single 30K prompt (309.6 s server prompt time).

## 9. Remaining measurement plan (2026-12-28: steps 1–4 done)

1. ~~Confirm every file in section 3 exists with the listed size~~ — done
   2026-12-28 (all seven exact).
2. ~~One server at a time; stop the NemoChonk server holding port 18096~~ —
   done 2026-12-28 with user approval; ports 18097/18098/18099 free.
3. ~~Start with `start_gsq_rco.ps1 ... -Run`; record startup time, VRAM/RAM,
   `/props` and the `model loaded` / `listening on` log lines~~ — done.
4. a. ~~Quick suite with `scripts/bench_deepseek_v41.py`~~ — done (section 8).
   b. ~~Cross-engine correctness gate `scripts/run_cross_engine_eval.py`~~ —
   done 2026-12-28, all checks passed (section 8).
   c. ~~Calibrated context sweep `scripts/run_context_sweep.py` with tiers
   4,096 and 32,768~~ — done 2026-12-28 (both tiers OK, 3-depth needle PASS;
   section 8); raw in `results\deepseek-2026-12\gsq-rco\context-sweep\`.
5. Tuning probes (unmeasured; only if asked): `--moe-cache-mib`,
   `--load-mode none` vs `auto` (the loader itself suggests `--load-mode none`
   when tensor overrides to CPU are active), `--ubatch-size`. Save new
   timestamped outputs under `results/deepseek-2026-12/gsq-rco/` (new files
   only; never overwrite existing results) and update this report, README,
   AGENTS.md and the comparison matrix with any new measured numbers.

## 10. Open items / unmeasured questions

- Best `--moe-cache-mib`, `--load-mode` (the loader warned that `--load-mode
  none` may be faster with the CPU tensor overrides), and `--ubatch-size` for
  this quant; `--moe-cache-mib auto` was rejected by b13400 for `UD-IQ3_XXS`
  and is not used here.
- Contexts above 32,768 tokens (server ctx 32,768), quantised KV cache and
  concurrent requests (single slot) are untested.
- Thinking-on six-problem arm, vision input (`-Vision` is loaded but not yet
  exercised) and DSpark (`-Draft` not downloaded).
- Whether the isolated Strata 0.2.13 `strata-dsv41` engine (which listed a
  retired `deepseek-v4.1-flash-ist-das-2.00bpw` entry in the installed
  terminal's model list) can serve any GSQ-RCO build; untested, and the
  current Strata releases no longer run DeepSeek at all.
- The server from this quick suite was left running on `http://127.0.0.1:18097`
  (PID 64404) as of 2026-12-28 and is used by the context sweep; the NemoChonk
  server on 18096 was stopped and not restarted.
