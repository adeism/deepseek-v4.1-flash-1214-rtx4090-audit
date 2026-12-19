# ISTA-DAS-Coder on Strata 0.2.13 (official engine) — speed, memory, quality (2026-12-19)

**Result:** The official **ISTA-DAS-Coder** set (`ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF`,
`IQ2_XXS`, 191.67 GB / 178.51 GiB on disk) installs and runs through the
**isolated Strata 0.2.13 setup** and the **signed official `strata-dsv41` 0.1.59**
engine (`build 712fec6b4`) with **no source patch**. On this RTX 4090 + 128 GB
PC it decoded **17.8–23.4 tok/s** (mean **20.93**, 3 × 128 tokens), **3.5×**
the patched-Strata `UD-IQ3_XXS` mean (5.97 tok/s) and **15×** llama.cpp b13400
on `UD-IQ3_XXS` (1.394 tok/s mean). Prefill reached **92.9 / 289.4 tok/s** at
419 / 1,488 prompt tokens in the main suite and **780.0 / 1,605.1 tok/s** at
5,699 / 22,541 tokens in a supplementary long-prompt probe; all four needle
checks returned `48217`.

The speed comes from **all 7,680 experts fitting in VRAM + system RAM** (the
Coder set keeps 192 of 384 experts per layer, only 66 GB of expert weights):
1,730 experts (15.21 GB) on the GPU, 5,950 experts (51.2 GB) copied into RAM
in 14.7 s, leaving ~38–39 GiB RAM available and ~460 MiB VRAM free. Only the
110.6 GB Engram n-gram table remains on NVMe. DSpark was **not loaded**
(`--dspark auto`: the routed experts exceed VRAM, so the drafter stays off).

**Quality caveat:** this is a coding/pruned variant, and its general reasoning
is clearly weaker than `UD-IQ3_XXS` in our quick suite. Six-problem thinking-off
scored **1/6** (only F; patched Strata and llama.cpp `UD-IQ3_XXS` both scored
3/6). With **thinking on** the same six problems scored **6/6** with exactly
the expected answers (1,579 completion tokens and 3,275 reasoning chars per
the client, 69.62 s, 23.7 tok/s; engine log: 1,536 generated in 64,717 ms,
then 26 generated in 1,145 ms after the reasoning phase). The
identity prompt returned `"I am Claude, developed by Anthropic."` instead of
DeepSeek. Strict JSON passed, the synthetic `is_prime` code test scored 6/6,
and the 17×23 thinking probe returned `391`. Vision is enabled (`--vision on`)
but no image request was benchmarked. Treat Coder as fast for interactive
coding/agent experiments, not as a general-quality replacement for `UD-IQ3_XXS`
or the official 2.00 bpw set.

The Coder server was left running on `http://127.0.0.1:18097` (PID 25436,
`deepseek-v4.1-flash`, loaded). See [Run and artifacts](#run-and-artifacts).

## Why this fits now

- `UD-IQ3_XXS` (367.63 GiB) was left in place at
  `D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\`.
- To free D: without touching any active model, the old Qwen3.8 Strata
  experiment set `D:\StrataModels` (215.27 GiB, last changed November 2026)
  was deleted. D: free rose **155.5 → 370.8 GiB** before the Coder download
  and was **192.3 GiB** after installing Coder.
- The isolated `D:\Strata0213` terminal/engine environment from the IQ3_XXS
  work was reused; the normal Strata 0.2.33 install and `%LOCALAPPDATA%` were
  not changed. No BIOS/display/RAM settings were changed.

## Model set and setup

- Repository: `ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF`,
  revision `0b1d5da5734d76375bdad4e72af85a420fde7af7` (pinned 2026-11-02).
- Files and on-disk sizes under `D:\Strata0213\data\models\`:

| File | Bytes | GiB | Verified |
|---|---:|---:|---|
| `deepseek-v4.1-flash-ISTA-DAS-Coder/...-IQ2_XXS-00001-of-00006.gguf` | 5,780,704 | 0.005 | SHA-256 |
| `...-IQ2_XXS-00002-of-00006.gguf` | 19,776,064,960 | 18.418 | SHA-256 |
| `...-IQ2_XXS-00003-of-00006.gguf` | 19,939,989,696 | 18.571 | SHA-256 |
| `...-IQ2_XXS-00004-of-00006.gguf` | 19,682,533,472 | 18.331 | SHA-256 |
| `...-IQ2_XXS-00005-of-00006.gguf` | 12,719,198,624 | 11.846 | SHA-256 |
| `deepseek-v4.1-flash-shared/DeepSeek-V4.1-Flash-Engram-IQ4_NL.gguf` | 110,595,290,816 | 103.000 | SHA-256 |
| `deepseek-v4.1-flash-shared/dspark-DeepSeek-V4.1-Flash-1017-Q8_0.gguf` | 7,976,914,240 | 7.429 | SHA-256 |
| `deepseek-v4.1-flash-shared/mmproj-BF16.gguf` | 972,208,288 | 0.905 | SHA-256 |
| **Total (plus 7 × 71-byte `.done` markers)** | **191,667,981,368** | **178.505** | |

- Setup command (isolated environment, `--no-start`):
  `python setup.py --family deepseek41 --model ISTA-DAS-Coder --context 131072
  --vision yes --port 18097 --data-dir D:\Strata0213\data
  --models-dir D:\Strata0213\data\models --no-start --yes`.
  The setup log is `results/strata-coder-2026-12/strata-coder-setup.txt`;
  setup exited 0 after:
  - download/verification of 5 shards, Engram, DSpark, mmproj;
  - packing 25,784 tensors in 8 files: BF16 1.3 GB, F32 0.2 GB, IQ1_M 29.7 GB,
    IQ2_XS 11.8 GB, IQ2_XXS 24.5 GB, IQ4_NL 110.6 GB, MXFP4 7.2 GB, Q5_K
    5.3 GB, Q8_0 1.0 GB; Engram 2 layers × 24 hash columns; DSpark drafter
    3 blocks; vision tower 32 blocks (image token 129264);
  - `[ok] pack: D:\Strata0213\data\packs\deepseek-v4.1-flash-ista-das-coder
    (checked: every file the engine needs is there)`;
  - `[ok] test question answered sensibly`.
- Engine: **official signed** package, no patch:
  `D:\Strata0213\terminal\0.1.59\engine-dsv41\0.1.59-windows-x86_64-cuda-cuda13\strata-dsv41.exe`
  (96,864,256 bytes; sha256
  `0bfe5db49424d345e6ff56d0f2e96b12c0db0cabe5312d6d33ed9b1f75cf7d06`;
  `--version` → `strata-dsv41 0.1.59 build 712fec6b4`). The patched IQ3_XXS
  binary at `D:\Strata0213\build-dsv41\strata-dsv41.exe` was not used.
- Run config (sha256 `94a0db2954c1dc543d59d23b0887b9dce894da34a1a391ee022b0e72ef4e3b74`):
  `D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.json`.
  Args:
  `--pack D:\Strata0213\data\packs\deepseek-v4.1-flash-ista-das-coder
  --max-context 131072 --eos 1 --vision on --dspark auto --dspark-conf 0.65
  --reserve-mib 900`; model name `deepseek-v4.1-flash`, arch `deepseek41`,
  cwd `D:\Strata0213\terminal\0.1.59`, `"gpu": 0`, port 18097.
- Startup: server ready in **48.1 s** (19:37:05 → 19:37:53); engine copied
  5,950 CPU-lane experts (51.2 GB) into RAM in 14.7 s. Setup claims 1,796
  experts in VRAM; actual placement was 1,730 of 7,680 (15.21 GB) on CUDA0
  plus 5,950 on the CPU lane.

## Method

- One server at a time: the patched-Strata IQ3_XXS server on `:18097` was
  stopped first; idle VRAM was 1,084–1,099 MiB (desktop on the RTX 4090,
  DDR5 at 4000 MT/s). No Swift/`:18099` server ran during these measurements.
- Benchmark client: `scripts/bench_deepseek_v41.py` (same client and cell
  definitions as the IQ3_XXS llama.cpp and patched-Strata runs). Throughput
  cells use explicit sampling from the client, `cache_prompt:false`, unique
  random nonces and `ignore_eos` where applicable; prefill cells use
  needle-in-a-haystack and expect `48217`. Client records server timings, wall
  clock, and a 1 s GPU/RAM/power sampler (`-samples.csv`).
- Main suite: `--tests smoke,identity,decode,prefill,reasoning,thinking,json,code
  --decode-reps 3 --decode-max-tokens 128 --prefill-targets 512 2048
  --prefill-max-tokens 16 --reasoning-arms off --thinking-max-tokens 512
  --json-max-tokens 512 --code-max-tokens 512 --seed 42`.
- Supplementary runs, same server/config:
  - six-problem with thinking on: `--tests reasoning --reasoning-arms on
    --reasoning-reps 1 --reasoning-max-tokens 2048`;
  - long-prompt needle: `--tests prefill --prefill-targets 8192 32768
    --prefill-max-tokens 8`.
- All Coder numbers come from `results/strata-coder-2026-12/`:
  `strata-coder-suite-20261219-193807.json` (main suite, created 19:38:07,
  updated 19:39:01), `strata-coder-reasoning-thinking-on-20261219-193946.json`
  (19:39:47–19:40:56), and `strata-coder-prefill-long-20261219-194102.json`
  (19:41:02–19:41:24). Raw JSON parses cleanly; CSVs accompany each file.

## Results

### Coder cells

| Cell | Prompt / completion | TTFT / prefill | Decode | Wall | Result |
|---|---|---:|---:|---:|---|
| Smoke (thinking off) | 15 / 8 | 717.6 ms (21.3 tok/s) | 20.5 tok/s | 1.10 s | `DEEPSEEK_V41_OK` ✓ |
| Identity | 19 / 10 | 498.5 ms (38.8 tok/s) | 20.5 tok/s | 0.99 s | answered "I am Claude, developed by Anthropic." |
| Decode 1 (128 tok) | 49 / 128 | 1,081.8 ms (45.5 tok/s) | 17.8 tok/s | 8.28 s | finish length |
| Decode 2 | 48 / 128 | 778.6 ms (62.0 tok/s) | 21.6 tok/s | 6.71 s | finish length |
| Decode 3 | 49 / 128 | 770.0 ms (63.8 tok/s) | 23.4 tok/s | 6.24 s | finish length |
| Prefill + needle | 419 / 3 | 4,515.8 ms (92.9 tok/s) | 41.4 tok/s | 4.59 s | `48217` ✓ |
| Prefill + needle | 1,488 / 3 | 5,146.8 ms (289.4 tok/s) | 31.6 tok/s | 5.24 s | `48217` ✓ |
| Long prefill + needle | 5,699 / 3 | 7,317.9 ms (780.0 tok/s) | 48.9 tok/s | 7.38 s | `48217` ✓ |
| Long prefill + needle | 22,541 / 3 | 14,111.0 ms (1,605.1 tok/s) | 40.6 tok/s | 14.19 s | `48217` ✓ |
| Six-problem, thinking off | 239 / 37 | 3,493.7 ms (68.5 tok/s) | 17.5 tok/s | 5.60 s | **1/6** (F only) |
| Six-problem, thinking on | 253 / 1,579 | 3,373.9 ms (67.6 tok/s) | 23.7 tok/s | 69.62 s | **6/6** ✓ |
| Thinking probe 17×23 | 48 / 21 | 987.7 ms (48.7 tok/s) | 20.0 tok/s | 2.04 s | `391` ✓, 61 reasoning chars |
| Strict JSON, thinking off | 72 / 81 | 1,547.8 ms (47.2 tok/s) | 17.0 tok/s | 6.30 s | valid 3-object array ✓ |
| Code `is_prime`, thinking off | 41 / 78 | 963.0 ms (42.7 tok/s) | 16.0 tok/s | 5.85 s | **6/6** tests ✓ |

- Decode mean: **20.93 tok/s** (17.8, 21.6, 23.4; range 17.8–23.4, ±14% around
  mean). The upward trend within this single session is larger than the 5%
  noise rule; report the range and mean, not just 23.4. All decode cells had
  `draft_n = 0`, `draft_n_accepted = 0` (DSpark not loaded).
- Six-problem expected:
  `{"A":401,"B":4,"C":269,"D":385,"E":115,"F":89}`.
  - Thinking off: answered
    `{"A":267,"B":6,"C":394,"D":100,"E":157,"F":89}` → only F correct (1/6).
  - Thinking on: answered
    `{"A":401,"B":4,"C":269,"D":385,"E":115,"F":89}` → 6/6; 1,579 completion
    tokens (server usage; client reports 3,275 reasoning chars), 69.62 s.
    Engine log: `1536 generated in 64717 ms (23.73 tok/s)` then a second phase
    `prompt 1806 tokens = 1789 reused + 17 read ... 26 generated in 1145 ms
    (22.72 tok/s)`.
- Long-prompt targets were requested as 512/2,048/8,192/32,768 tokens; actual
  prompt token counts were 419/1,488/5,699/22,541 as constructed by the client.
  At 22,541 tokens the engine log reports `22541 read in 14043 ms (1605.1
  tok/s)`.
- JSON response was a valid array of exactly 3 objects with the required keys
  and types (`Tokyo`, `Lima`, `Cairo`), no parse error. The code task is a
  single synthetic Python function (`is_prime`) and passed all 6 client test
  cases; it is not a broad coding benchmark.

### Comparison with `UD-IQ3_XXS`

Cross-quant comparison: same machine/client/suite, different model sets
(`UD-IQ3_XXS` IQ3_XXS vs Coder IQ2_XXS with 192 of 384 experts per layer).
Label as indicative, not a controlled single-variable A/B.

| Metric | `UD-IQ3_XXS` llama.cpp b13400 | `UD-IQ3_XXS` patched Strata 0.2.13 | ISTA-DAS-Coder official Strata 0.2.13 |
|---|---:|---:|---:|
| Decode (128 tok × 3) | 1.323 / 1.417 / 1.443 tok/s (mean 1.394) | 5.3 / 6.5 / 6.1 tok/s (mean 5.97) | **17.8 / 21.6 / 23.4 tok/s (mean 20.93)** |
| Prefill + needle @419 | 9.614 tok/s | 16.5 tok/s | **92.9 tok/s** |
| Prefill + needle @1,488 | 16.842 tok/s | 43.7 tok/s | **289.4 tok/s** |
| Long prefill | not run | not run | **780.0 tok/s @5,699; 1,605.1 tok/s @22,541** |
| Six-problem, thinking off | 3/6 (D, E, F) | 3/6 (D, E, F) | **1/6 (F)** |
| Six-problem, thinking on | not run | not run | **6/6** (69.62 s) |
| Thinking probe 17×23 | `391` ✓ (21 tok, 59 chars, 76.54 s) | `391` ✓ (20 tok, 57 chars, 17.50 s) | `391` ✓ (21 tok, 61 chars, 2.04 s) |
| Strict JSON | valid, 82 tok | valid, 82 tok | valid, 81 tok (6.30 s) |
| `is_prime` code | 6/6, 78 tok | 6/6, 101 tok | 6/6, 78 tok (5.85 s) |
| Peak VRAM (min free) | 23,167 MiB (972 MiB) | 23,916 MiB (223 MiB) | **23,680 MiB (459 MiB)** |
| Peak RAM used (min avail) | 127.7 GiB (0.0 GiB) | 119.3 GiB (8.4 GiB) | **89.5 GiB (38.2 GiB)** |
| Startup / engine | ~16–30 s load | ~45–60 s | **48.1 s** |

- Ratio Coder vs llama.cpp IQ3_XXS: **15.0×** mean decode, **9.7×** prefill
  @419, **17.2×** prefill @1,488.
- Ratio Coder vs patched-Strata IQ3_XXS: **3.5×** mean decode, **5.6×** prefill
  @419, **6.6×** prefill @1,488.
- Peak/cell sampling for Coder:
  - Server loaded idle before suite: GPU 23,604 MiB used / 535 MiB free; RAM
    87.3 GiB used / 40.4 GiB available; GPU 20.3 W, 37 °C.
  - Main suite: peak GPU 23,678 MiB used / 461 MiB free; peak RAM 88.6 GiB
    used / 39.1 GiB available; peak suite power 194.2 W (prefill cell) and
    50 °C.
  - Long-prefill cell: peak GPU 23,680 MiB used / 459 MiB free; peak RAM
    89.5 GiB used / 38.2 GiB available; **447.2 W**, 66 °C.
  - Thinking-on cell: peak RAM 88.5 GiB used / 39.2 GiB available; power
    175.9 W, 46 °C.
  - VRAM figures include the desktop (~1.1 GiB idle); RAM is total system
    used (`total - available`), not model-attributable alone.

### Engine log evidence

From `results/strata-coder-2026-12/strata-coder-engine.txt` (copied before the
scripted restart):

```text
[strata] 2026-12-19 19:37:06 engine started: ...\strata-dsv41.exe --serve --pack D:\Strata0213\data\packs\deepseek-v4.1-flash-ista-das-coder --max-context 131072 --eos 1 --vision on --dspark auto --dspark-conf 0.65 --reserve-mib 900
ds4: prompts in chunks of 4096 tokens (the experts are copied into RAM, 24 GiB of graphics memory; --prefill-chunk N changes it)
ds4: DSpark not loaded: the routed experts (66 GB) are far more than the GPU holds (23 GB), where its verify rounds read 3.3x a token's bytes and gain nothing (--dspark on loads it anyway)
ds4: --mmap-experts auto: the CPU lane's experts (51.5 GB) fit the RAM this process can get (64.0 GB beside 9 GB for the rest): copied in at load, no demand store (--mmap-experts on keeps them in place)
ds4: 5950 of the CPU lane's 5950 experts copied into RAM (51.2 GB, 1 NUMA part) in 14.7 s
ds4: CPU lane: cores, 24 threads (measured, 4 experts of one token a call: cores 0.86 ms, pcores 1.40 ms)
ds4: CUDA0 layers [0, 39] + head: weights 5.70 GB, experts 15.21 GB (1730 of 7680 in VRAM), caches 0.12 GB, 492 MiB free
ds4: 5950 routed experts on the CPU lane (51.2 GB): 5950 copied into RAM (1 NUMA parts), the rest in place in the model's files; 24 threads
maya ds4 serve: prompt 49 tokens = 0 reused + 49 read in 1078 ms (45.5 tok/s), 128 generated in 7196 ms (17.79 tok/s); CPU lane 49.5% of the experts
maya ds4 serve: prompt 48 tokens = 0 reused + 48 read in 774 ms (62.0 tok/s), 128 generated in 5934 ms (21.57 tok/s); CPU lane 43.1% of the experts
maya ds4 serve: prompt 49 tokens = 0 reused + 49 read in 768 ms (63.8 tok/s), 128 generated in 5468 ms (23.41 tok/s); CPU lane 39.0% of the experts
maya ds4 serve: prompt 419 tokens = 0 reused + 419 read in 4511 ms (92.9 tok/s), 3 generated in 72 ms (41.43 tok/s); CPU lane 22.6% of the experts
maya ds4 serve: prompt 1488 tokens = 0 reused + 1488 read in 5142 ms (289.4 tok/s), 3 generated in 95 ms (31.57 tok/s); CPU lane 9.1% of the experts
maya ds4 serve: prompt 239 tokens = 0 reused + 239 read in 3488 ms (68.5 tok/s), 37 generated in 2109 ms (17.54 tok/s); CPU lane 8.9% of the experts
maya ds4 serve: prompt 253 tokens = 0 reused + 253 read in 3372 ms (75.0 tok/s), 1536 generated in 64717 ms (23.73 tok/s); CPU lane 18.6% of the experts
maya ds4 serve: prompt 5699 tokens = 0 reused + 5699 read in 7307 ms (780.0 tok/s), 3 generated in 61 ms (48.85 tok/s); CPU lane 9.9% of the experts
maya ds4 serve: prompt 22541 tokens = 0 reused + 22541 read in 14043 ms (1605.1 tok/s), 3 generated in 74 ms (40.59 tok/s); CPU lane 4.2% of the experts
```

No prompt cache reuse was observed in the cold throughput/prefill cells
(`0 reused`), and `draft_n = 0` in every JSON response. The idle 22,541-token
prefill left the GPU at 23,680 MiB used / 459 MiB free; the server keeps the
51.2 GB CPU-lane expert copy in RAM as intended.

## Quality and limitations

- **Coder is not a general-quality drop-in for `UD-IQ3_XXS`.** The set keeps
  half the experts (192 of 384 per layer); the setup log quotes upstream
  +48% perplexity / KL 0.40 vs the original model (2.00 bpw: +16% / 0.17),
  and code/agent-work KL 0.23 / 0.20 (2.00 bpw: 0.10 / 0.11). Those upstream
  figures were not re-verified here. Our measured six-problem thinking-off
  result dropped from 3/6 to 1/6, and the identity prompt produced a Claude
  persona answer. Thinking-on recovered 6/6 on the six-problem suite but cost
  69.62 s.
- **Coding evidence is thin:** the only code check is a synthetic `is_prime`
  function (6/6 test cases, no markdown fence). No repository-scale, Go/TS, or
  multi-turn tool-use benchmark was run. The synthetic test does not establish
  real coding-agent quality.
- **Not a controlled A/B:** Coder vs `UD-IQ3_XXS` differs in quant (IQ2_XXS
  vs IQ3_XXS), expert count, file layout (5 shards vs 7 / 4 shards), Engram
  storage, engine (official signed 0.1.59 vs patched build) and context
  (131,072 vs 32,768). Comparisons are informative, not single-variable.
- **Protocol deviations:** decode was 128 tokens × 3 rather than 368; main
  prefill used 419 / 1,488 actual tokens; long prefill used 5,699 / 22,541
  actual tokens (single sample each); six-problem thinking-on and long
  prefill are supplementary single-sample runs; 5% noise rule applies. Decode
  varied 17.8–23.4 tok/s across the three same-session runs.
- **DSpark not exercised:** `--dspark auto` left the drafter unloaded (JSON
  `draft_n=0`), so no accepted-draft counts exist for Coder; forcing
  `--dspark on` was not tested. Vision is on in the config but no image prompt
  was sent; single-slot concurrency and contexts above 22,541 tokens were not
  tested (config supports 131,072, and `ds4.txt` reports 129,280 vocab,
  40 layers, 192 routed experts, 6 used).
- **Machine state:** RTX 4090 driving the display (1920×1080@60), DDR5 at
  4000 MT/s, driver 616.92, Windows 11; idle VRAM ~1.1 GiB. No BIOS/display/RAM
  changes were made.
- **Disk/state:** deleting old `D:\StrataModels` (Qwen3.8) was required to fit
  the 178.5 GiB Coder set while keeping `UD-IQ3_XXS`; no active model was
  removed. Setup was interrupted once by the harness' 600 s shell limit and
  resumed from `.part` files to completion (`setup_exit=0`). The normal Strata
  0.2.33 install and Qwen4/Swift files were not modified.

## Run and artifacts

Server state at the end of this measurement (2026-12-19):

- Running: **ISTA-DAS-Coder** on `http://127.0.0.1:18097/v1` (OpenAI and
  Anthropic-compatible endpoints; model `deepseek-v4.1-flash`; PID 25436;
  server log `D:\Strata0213\logs\strata-coder-stdout.log`; engine log
  `D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.log`;
  PID file `D:\Strata0213\logs\strata-coder.pid`).
- Stopped: patched-Strata IQ3_XXS (`:18097` before Coder) and the Qwen4/Swift
  server (`:18099`).
- Start (dry run first; `-Run` starts headless and waits for `ready:`,
  `/v1/models`, VRAM ≥ 15,000 MiB):
  `.\scripts\strata-coder\start_strata_coder.ps1 -Run`
- Stop (verifies PID/config/engine child, waits for port clear and idle VRAM):
  `.\scripts\strata-coder\stop_strata_coder.ps1`
- To switch back to the patched IQ3_XXS server:
  `.\scripts\strata-coder\stop_strata_coder.ps1`, then
  `.\scripts\strata-patch\start_strata_patched.ps1 -Label strata-deepseek-v41-iq3xxs -Run`
  (the old helper uses the patched build and IQ3 pack).
- To switch to Swift/Qwen4 on `:18099`, stop Coder first, then run
  `..\qwen4-35b-a3b-rtx4090-audit\scripts\swift\start_strata_swift.ps1 -Label
  swift-mtp-opencode -MaxContext 262144 -Run`.

Tracked in this repository:

- `docs/engines/strata-coder.md` — this report.
- `scripts/strata-coder/start_strata_coder.ps1`,
  `scripts/strata-coder/stop_strata_coder.ps1` — headless Coder server helpers.
- `results/strata-coder-2026-12/`:
  - `strata-coder-suite-20261219-193807.{json,csv}` and `-samples.csv` — main suite;
  - `strata-coder-reasoning-thinking-on-20261219-193946.{json,csv}` and `-samples.csv`;
  - `strata-coder-prefill-long-20261219-194102.{json,csv}` and `-samples.csv`;
  - `strata-coder-setup.txt`, `strata-coder-engine.txt`,
    `strata-coder-config.json` — setup/engine/config evidence.

Outside the repo (not committed):

- Model files: `D:\Strata0213\data\models\deepseek-v4.1-flash-ISTA-DAS-Coder\`
  and `D:\Strata0213\data\models\deepseek-v4.1-flash-shared\` (178.5 GiB total).
- Pack: `D:\Strata0213\data\packs\deepseek-v4.1-flash-ista-das-coder\`
  (25,784 tensors in 8 files; metadata ~2.5 MB: `ds4.txt`, `tensors.txt`,
  `engram.bin`, tokenizer, `expert-profile.bin`, `pack-source.json`).
- Engine package:
  `D:\Strata0213\terminal\0.1.59\engine-dsv41\0.1.59-windows-x86_64-cuda-cuda13\`
  (signed; `strata-dsv41.exe` sha256 `0bfe5db4…cf7d06`).
- Isolated terminal: `D:\Strata0213\terminal\current` (junction to
  `terminal\0.1.59`), env overrides `STRATA_DATA_DIR=D:\Strata0213`,
  `LOCALAPPDATA=D:\Strata0213\LocalAppData`,
  `APPDATA=D:\Strata0213\AppData\Roaming`.
- Unchanged existing model: `D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\`
  (367.63 GiB, 7 shards).
- `D:\StrataModels` (old Qwen3.8 experiment set, 215.27 GiB) was removed;
  `D:\Github\qwen3.8\models` and `C:\StrataModels`, `D:\StrataData`,
  `D:\basalt-rtx40` were left intact.

Reproduce from the repo:

```powershell
# Start/stop the installed Coder server (dry run, then -Run)
.\scripts\strata-coder\start_strata_coder.ps1 -Run
Invoke-RestMethod 'http://127.0.0.1:18097/v1/models'

# Benchmarks (client lives in this repo)
D:\Strata0213\terminal\current\python\python.exe scripts\bench_deepseek_v41.py `
  --url http://127.0.0.1:18097 --model deepseek-v4.1-flash `
  --engine-label "strata-0.2.13-official-dsv41-0.1.59-ISTA-DAS-Coder-131072k" `
  --config D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.json `
  --server-log D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.log `
  --tests smoke,identity,decode,prefill,reasoning,thinking,json,code `
  --decode-reps 3 --decode-max-tokens 128 --prefill-targets 512 2048 `
  --prefill-max-tokens 16 --reasoning-arms off --thinking-max-tokens 512 `
  --json-max-tokens 512 --code-max-tokens 512 `
  --out results\strata-coder-2026-12\strata-coder-suite-<timestamp>.json

.\scripts\strata-coder\stop_strata_coder.ps1
```
