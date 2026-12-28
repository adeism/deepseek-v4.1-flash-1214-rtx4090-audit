# AGENTS.md — DeepSeek-V4.1-Flash-1214 RTX 4090 audit repo guide

## Purpose

This repository is the local audit of **DeepSeek-V4.1-Flash-1214**
(`unsloth/DeepSeek-V4.1-Flash-1214-GGUF`, `UD-IQ3_XXS`, 394.7 GB, 7 shards) on
one **RTX 4090 24 GB** with **128 GB DDR5** under Windows 11. It records the
measured feasibility test, quant selection, scripts, raw JSON/CSV, and
caveats. Every number in the docs was measured on this machine unless marked
as upstream; conclusions must stay tied to logs and raw JSON.

**2026-12-28 update:** the `UD-IQ3_XXS` folder was deleted at the user's
choice to free disk space and a new arm is **prepared only** (download still in
progress, zero local measurements): **ISTA-DASLab GSQ-RCO `IQ1_M`**
(`ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF`, revision
`02631ea947c2548e52b520d72a8fe63d43804bf5`) on llama.cpp with the shared
110.60 GB Engram file loaded through `--ple`. See the 2026-12-28 bullets in
the context section, `docs/engines/gsq-rco-iq1_m.md`, and
`scripts/gsq-rco/`.

This repo was split out of `D:\Github\qwen4-35b-a3b-rtx4090-audit` (Qwen4 /
Swift audits) so each model has its own repository. Sibling audits: Qwen4-35B-A3B/Swift
(<https://github.com/adeism/qwen4-35b-a3b-rtx4090-audit>), Muse Glimmer 1.5 30B (<https://github.com/adeism/muse-glimmer-1.5-30b-rtx4090-audit>) and Mistral 5 Nano /
NemoChonk Nano 95B-A7B (<https://github.com/adeism/mistral-5-nano-nemochonk-95b-rtx4090-audit>). Do not commit Qwen4/Swift
benchmark artifacts here.

## Language and style

- **All tracked repository content must be in English** (docs, scripts,
  comments, strings, JSON keys/text, CSV headers). Chat replies may be in
  Indonesian if the user writes Indonesian.
- Preserve measured numbers, tables, paths, and caveats exactly; never invent
  or "fix" a measured value. Use English number formatting in prose.

## Hardware, model, and software context (as of 2026-12-19; updated 2026-12-28)

- **Machine drift:** 4×32 GB Corsair DDR5-5200 modules running at **4000
  MT/s**, display on the **RTX 4090** (1920×1080@60; Intel UHD 770 present but
  idle), desktop idle VRAM **~1.6–1.9 GiB**. The user plans to restore
  5200 MT/s + iGPU later; do not alter BIOS/display/RAM settings yourself, and
  state which machine state a measurement came from.
- **Model:** `unsloth/DeepSeek-V4.1-Flash-1214-GGUF`, revision
  `d84dcdef7b153330554f89c54070152486b12b8f` (last modified 2026-12-15),
  quant **`UD-IQ3_XXS`**: 394.7 GB / **367.63 GiB** in 7 shards, 233.5 GB
  non-Engram weights + 161.3 GB Q6_K Engram table (`per_layer_token_embd.weight`
  = 153,813 MiB) in shard 7. Architecture `deepseek41`: 40 blocks, 384 experts
  (6 used), embedding 5120, expert FF 2304, 1M training context.
  Location: **`D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\`**,
  first shard
  `DeepSeek-V4.1-Flash-1214-UD-IQ3_XXS-00001-of-00007.gguf`.
  **ISTA-DAS-Coder** is also installed: `ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF`
  revision `0b1d5da5734d76375bdad4e72af85a420fde7af7`, `IQ2_XXS`, 191.67 GB /
  178.51 GiB total, split across
  `D:\Strata0213\data\models\deepseek-v4.1-flash-ISTA-DAS-Coder\` (5 shards,
  67.17 GiB) and `D:\Strata0213\data\models\deepseek-v4.1-flash-shared\`
  (Engram 103.00 GiB, DSpark 7.43 GiB, mmproj 0.91 GiB). The old Qwen3.8
  experiment set `D:\StrataModels` (215.27 GiB) was deleted on 2026-12-19 to
  free space; no active model was removed. D: had **192.3 GiB free** after the
  Coder install; models live outside the repo; never commit or delete them
  without being asked. **Update 2026-12-28:** the `UD-IQ3_XXS` folder was
  deleted at the user's direction (see the 2026-12-28 bullets below); the
  `UD-IQ3_XXS` location and numbers in this file are historical.
- **2026-12-28 — UD-IQ3_XXS deleted, ISTA-DASLab GSQ-RCO IQ1_M prepared
  (download in progress, NOT yet measured):** per the user's choice the
  `UD-IQ3_XXS` folder (`D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\`,
  367.6 GB) was deleted on 2026-12-28; D: free went 39.22 GiB to 406.84 GiB.
  New target: `ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF`, revision
  `02631ea947c2548e52b520d72a8fe63d43804bf5` (last modified 2026-12-22,
  checked 2026-12-28), build **`IQ1_M`** (1.75 bpw): 5 backbone shards
  `DeepSeek-V4.1-Flash-1214-GSQ-RCO-IQ1_M-0000i-of-00005.gguf` (121.04 GB
  total / 112.72 GiB; shard 1 is 5,779,749 bytes of metadata), shared Engram
  `DeepSeek-V4.1-Flash-1214-Engram-IQ4_NL.gguf` (110.60 GB / 103.00 GiB,
  loaded with `--ple`; identical for all GSQ-RCO builds; the 1017 Engram
  differs and must not be used), plus downloaded
  `mmproj-DeepSeek-V4.1-Flash-1214-Q8_0.gguf` (0.52 GB / 0.48 GiB). Selected
  set = 232.15 GB = 216.21 GiB at
  `D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\`. DSpark
  (`dspark-DeepSeek-V4.1-Flash-1214-MXFP4.gguf`, 8.51 GB) is NOT downloaded.
  Download started 2026-12-28 ~05:37 local (UTC+7) via `hf download`
  (huggingface_hub 0.35.3) and completed ~06:11 (33 min 30 s); all seven
  files exist with the exact expected byte sizes and D: free is 190.63 GiB.
  **Measured 2026-12-28 (llama.cpp b13400 quick suite; server PID 64404 on
  port 18097, 32K, vision on, started 06:45:40, READY in 92.2 s; the
  NemoChonk server on port 18096 was stopped with user approval first):**
  decode 128 tok x3 = **5.155 / 5.029 / 5.655 tok/s (mean 5.28)**; prefill
  **26.70 tok/s @419** (15.70 s TTFT) and **54.35 tok/s @1,488** (27.38 s
  TTFT), both needle `48217` OK; smoke OK `DEEPSEEK_V41_OK`; identity
  "I'm Claude, developed by Anthropic."; strict JSON valid; code `is_prime`
  6/6; six-problem thinking-off **2/6** (`{A:466,B:6,C:223,D:100,E:115,F:89}`;
  E, F correct); thinking probe 17x23 effort 75 = `391` (89 reasoning chars,
  16.31 s). Peaks: VRAM 19,020 MiB used / 5,119 MiB free (idle loaded 18,926
  / 5,213); RAM 112.27 GiB used / 15.42 GiB available (idle loaded 108.94 /
  18.76); llama WS peak 74,006.8 MiB; GPU power peak 136.79 W, 49 C. Engine
  log: `pinned 61256.25 of 109552.50 MiB of mmap'd weights` (59.82 of 106.98
  GiB pinned), warning `tensor overrides to CPU are used with mmap enabled -
  consider using --load-mode none for better performance`,
  `--cache-idle-slots requires --cache-ram, disabling`, reasoning preserve on
  by default, image max tokens capped to 940. Raw:
  `results/deepseek-2026-12/gsq-rco/gsq-rco-iq1_m-b13400-20261228-064802.{json,csv}`
  + `-samples.csv`; smoke `gsq-rco-iq1_m-smoke-20261228-064729.*`.
  Cross-engine correctness gate (`run_cross_engine_eval.py --engine
  gsq-rco-llamacpp --reasoning-effort off --effort-style deepseek
  --temperature 0.7 --top-p 0.9 --top-k 0`, raw
  `results/deepseek-2026-12/gsq-rco/cross-engine-eval-gsq-rco-llamacpp-20261228-065250.json`)
  **passed all checks** on 2026-12-28: identity passed (no special-token
  leak, "I'm Claude, developed by Anthropic.", 7.09 s), `reasoning_17x23` =
  `391` (4.55 s), `strict_json` passed (37.34 s), `is_prime` 6/6 (24.16 s),
  `decode_baseline` passed with 3 x max 1024-token runs finishing `stop` at
  408 / 449 / 549 completion tokens: **5.23 / 5.63 / 6.07 tok/s (mean
  5.65)**, wall 88.59 / 89.59 / 99.92 s, TTFT 10.83 / 10.08 / 9.70 s. The
  calibrated context sweep (`run_context_sweep.py --engine gsq-rco-llamacpp
  --tiers 4096 32768 --reasoning-effort off --effort-style deepseek
  --temperature 0.7 --top-p 0.9 --top-k 0 --out-dir
  results\deepseek-2026-12\gsq-rco\context-sweep --timeout 3600`, raw
  `context-sweep-20261228-065902.json`/`.md`, run 06:59:02-07:07:46 local,
  523.9 s) **passed both tiers with 3-depth multi-needle all PASS**: 4K =
  2,052 actual prompt tokens (50.1%, capped by reserve), cold prefill
  57.77 tok/s / 35.55 s TTFT, filled decode 4.22 tok/s, warm +881 tokens
  27.13 s TTFT / 4.28 tok/s; 32K = 30,281 tokens (92.41%), cold prefill
  97.79 tok/s / 309.72 s TTFT, filled decode 4.94 tok/s (256 completion,
  `length`), warm +864 tokens 30.75 s TTFT / 4.11 tok/s; needle JSON and
  `WARM_ACK` on both; VRAM 19,020 / 5,119 MiB throughout, GPU power peak
  60.59 W, 51 C. Evidence copies in that folder: server log `.txt`, launch
  JSON, engine version `.txt`. Remaining untested: thinking-on six-problem,
  vision input, DSpark, contexts >32,768, quantised KV, tuning probes.
  Launcher flags are the untuned UD-IQ3_XXS profile carried over.
- **GSQ-RCO upstream model-card numbers (upstream, not local):** task avg /
  recovery of base: `IQ1_S` 1.50 bpw, 103.84 GB backbone, 214.44 GB total,
  92.81 / 98.9%; `IQ1_M` 1.75 bpw, 121.04 GB backbone, 231.64 GB total,
  94.00 / 100.2%; `IQ2_XXS` 2.00 bpw, 138.81 GB backbone, 249.40 GB total,
  93.52 / 99.7%. Why `IQ1_M`: about 20 GB VRAM + about 100 GB RAM after GPU
  offload fits the 127.7 GB visible RAM with the Engram mmap'd on the D: NVMe
  SSD; `IQ2_XXS` would need about 115+ GB in RAM (too tight); `IQ1_S` is the
  fallback if RAM is tight. Upstream benchmarks used BF16 Engram in llama.cpp,
  not the IQ4_NL file.
- **Dependency audit 2026-12-28:** llama.cpp **b13400** at
  `C:\Users\MSI\qwen4-a3b-bench\llama-b13400\llama-server.exe` has
  `--ple, --shard FNAME,...` and `--spec-type ... draft-dspark ...` (checked
  in `--help`); Unsloth prebuilt **b13029** at
  `C:\Users\MSI\.unsloth\llama.cpp\build\bin\Release\` also has
  `src/models/deepseek41.cpp`, `--ple`/`--shard`, `draft-dspark` (no
  `llama-cli.exe` there); CUDA 13 DLL dir as above (with it b13029 listed
  `CUDA0: NVIDIA GeForce RTX 4090 (24563 MiB, 22405 MiB free)`). `hf` CLI
  `C:\Users\MSI\miniconda3\Scripts\hf.exe` (huggingface_hub 0.35.3, hf_xet
  1.8.0, hf_transfer 0.1.9) works without login on this public repo. Not
  suitable: LM Studio llama.cpp 2.34.0 (no `--ple`), Ollama 0.40.1 (server
  exits 1; no `--ple` path), current Strata / RustingStrata (DeepSeek-V4.1
  retired; docs `DEEPSEEK41.md`, installed terminal 0.1.83
  `strata models list` shows four DeepSeek rows `retired`). New helpers:
  `scripts/gsq-rco/download_gsq_rco.ps1`, `start_gsq_rco.ps1`,
  `stop_gsq_rco.ps1`; config keys `gsq_rco_dir`, `hf_exe`; engine entry
  `gsq_rco_llamacpp`; report `docs/engines/gsq-rco-iq1_m.md`.
- **GPU/ports state 2026-12-28 after the IQ1_M run started:** the NemoChonk /
  Mistral 5 Nano audit server on port 18096 (`strata-nemochonk.exe` PID 50024
  + its `serve.server` wrapper PID 48736) was stopped at ~06:40 local with
  explicit user approval; VRAM fell to 1,488 MiB and RAM free rose to
  87.3 GiB. The GSQ-RCO IQ1_M llama.cpp server (`llama-server.exe` PID 64404,
  port 18097, 32K, vision on, label `deepseek-v41-gsq-rco-iq1_m-32k`) is
  running as of the last update; ports 18096/18098/18099 are free. One
  server at a time; check `nvidia-smi` and `:18096`/`:18097` before starting
  anything. Stop IQ1_M with `scripts\gsq-rco\stop_gsq_rco.ps1 -Label
  deepseek-v41-gsq-rco-iq1_m-32k -Port 18097`.
- **Engine:** llama.cpp **b13400** (`1.2.0-dev`, build 13400, commit
  `e14727229`, Clang 22.1.8 Windows x86_64) at
  `C:\Users\MSI\qwen4-a3b-bench\llama-b13400\llama-server.exe`.
  CUDA 13 runtime DLLs (`cudart64_13.dll`, `cublas64_13.dll`, ...) live in
  `C:\Users\MSI\.unsloth\studio\unsloth_studio\Lib\site-packages\torch\lib`
  and must be prepended to `PATH`; without them b13400 has no CUDA backend and
  fails with `MoE cache requires a GPU backend`. `scripts\start_deepseek_v41.ps1`
  does this automatically.
- **Same GPU, other models (separate repo):** Qwen4/Swift Strata server on
  `127.0.0.1:18099` (`swift-mtp-opencode`, model
  `qwen4-35b-a3b-ukisai-gsq-rco-iq3_s`, ctx 262144), Basalt on `:18098`.
  Only one engine/model on the GPU at a time. Port `18097` belongs to this
  DeepSeek audit. Ports `8080`/`18080` are an unrelated WSL web app.
- **OpenCode:** the default remote model (`opencode-go/deepseek-v4.1-flash`)
  stays; no local DeepSeek option is configured. The local server on `:18097`
  is now the official ISTA-DAS-Coder (Strata 0.2.13), not the patched IQ3_XXS
  server and not the `:18099` Strata provider. Do not edit
  `C:\Users\MSI\.config\opencode\opencode.jsonc` unless the user asks. The
  Qwen4/Swift local options use Strata on `:18099`.
- **Strata official ISTA-DAS-Coder (tested 2026-12-19, currently running on
  `:18097`):** installed through the stock isolated Strata 0.2.13 setup
  (`setup.py --family deepseek41 --model ISTA-DAS-Coder --context 131072
  --vision yes --port 18097 --data-dir D:\Strata0213\data --models-dir
  D:\Strata0213\data\models --no-start --yes`) using the **signed official**
  `strata-dsv41` 0.1.59 engine package
  `D:\Strata0213\terminal\0.1.59\engine-dsv41\0.1.59-windows-x86_64-cuda-cuda13\strata-dsv41.exe`
  (96,864,256 bytes, sha256 `0bfe5db49424d345e6ff56d0f2e96b12c0db0cabe5312d6d33ed9b1f75cf7d06`,
  `--version` → `strata-dsv41 0.1.59 build 712fec6b4`), not the patched IQ3_XXS
  binary. Pack `D:\Strata0213\data\packs\deepseek-v4.1-flash-ista-das-coder`
  (25,784 tensors in 8 files, 2.5 MB metadata; Engram 2 layers × 24 hash
  columns, DSpark 3 blocks, vision tower 32 blocks / token 129264). Config
  `D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.json`
  (sha256 `94a0db29…ef4e3b74`), args `--max-context 131072 --eos 1 --vision on
  --dspark auto --dspark-conf 0.65 --reserve-mib 900`, model name
  `deepseek-v4.1-flash`, port 18097; startup 48.1 s; `--dspark auto` left
  DSpark unloaded (`draft_n=0`). Measured: decode 17.8 / 21.6 / 23.4 tok/s
  (mean 20.93, 3×128); prefill 92.9 tok/s @419, 289.4 @1,488; supplementary
  long prefill 780.0 @5,699 and 1,605.1 @22,541 (all four needle `48217`);
  six-problem thinking-off **1/6** (`{A:267,B:6,C:394,D:100,E:157,F:89}`),
  thinking-on **6/6** (`{A:401,B:4,C:269,D:385,E:115,F:89}`, 1,579 completion
  tokens, 3,275 reasoning chars, 69.62 s); thinking probe 17×23 `391` (2.04 s,
  61 chars, 21 tok); strict JSON valid (81 tok, 6.30 s); code `is_prime` 6/6
  (78 tok, 5.85 s); identity answered "I am Claude, developed by Anthropic."
  Engine log: CUDA0 weights 5.70 GB, experts 15.21 GB (1,730 of 7,680),
  caches 0.12 GB, 492 MiB free; CPU lane 5,950 experts (51.2 GB) all copied
  into RAM in 14.7 s, 24 threads; prompts in 4,096-token chunks; peak VRAM
  23,680 MiB / min free 459 MiB (desktop included), RAM peak 89.5 GiB used /
  38.2 GiB avail (suite 88.6 / 39.1); GPU power peak 447.2 W (long prefill),
  temp 66 °C. Start/stop: `scripts\strata-coder\start_strata_coder.ps1 -Run`
  / `stop_strata_coder.ps1` (PID file
  `D:\Strata0213\logs\strata-coder.pid`, stdout
  `strata-coder-stdout.log`); report `docs/engines/strata-coder.md`; raw
  `results/strata-coder-2026-12/` (+ engine log/config/setup log). Caveats:
  Coder keeps half the experts (192/384 per layer); general reasoning and
  identity weaker in the quick suite; only synthetic code check; vision on
  but untested; DSpark forced-on/parallel/NVMe-cold not tested; server was
  left running for the user (PID 25436 at last check). Stop Coder before
  starting patched IQ3_XXS or Swift `:18099`.
- **Strata (patched, unofficial — tested 2026-12-19):** current Strata
  0.2.33/0.2.34 no longer runs DeepSeek. An isolated **Strata 0.2.13** terminal
  lives in `D:\Strata0213` (via `STRATA_DATA_DIR`, `LOCALAPPDATA`, `APPDATA`
  overrides; global `%LOCALAPPDATA%\Strata` 0.2.33 untouched). The official
  `strata-dsv41` 0.1.59 rejected `UD-IQ3_XXS` because 30/40 layers mix low-bit
  gate/up with MXFP4 down. Source clone `D:\Strata0213\src\strata` is patched
  (`patches/strata-v0.2.13-mixed-mxfp4-down.patch`, 2 files, +102/−12) and
  rebuilt with VS 2022 BuildTools + CUDA 12.9 (`sm_89` only) to
  `D:\Strata0213\build-dsv41\strata-dsv41.exe` (30.4 MiB, sha256
  `b03bab8c…0c4439`, `strata-dsv41 0.1.59 build d2f096475`). Pack metadata
  `D:\Strata0213\packs\ud-iq3xxs` (4 MB, references the GGUF in place); config
  `D:\Strata0213\strata-deepseek-v41-iq3xxs.json`; OpenAI/Anthropic API on
  **`http://127.0.0.1:18097/v1`** (`deepseek-v4.1-flash`, `--vision off
  --dspark none --max-context 32768`). Measured: decode **5.3–6.5 tok/s**
  (mean 5.97, 3×128), prefill **16.5 tok/s @419 / 43.7 tok/s @1,488**, JSON
  valid, code 6/6, six-problem thinking-off 3/6, thinking probe 391; peak VRAM
  23,916 MiB, RAM peak 119.3 GiB used / 8.4 GiB avail. Engine log: CUDA0
  weights 8.44 GB, experts 12.67 GB (829/15,360), RAM store 89.8 GB (5,459
  slots; 71.6 GB preloaded in 35.1 s), CPU lane 14,531 experts. Start/stop:
  `scripts\strata-patch\start_strata_patched.ps1 -Run` /
  `stop_strata_patched.ps1`; report `docs/engines/strata-patch.md`; raw
  `results/strata-patched-2026-12/`. Caveats: unofficial patch, `sm_89` only,
  CUDA 12.9 DLL dir in `lib_dirs`, vision off, no DSpark, single slot, 32K;
  Strata's Python `strata launch` still rejects the model by name (start the
  old server directly from the config/helper).

## Measured results summary (2026-12-19, final config)

Config: `--load-mode auto --lazy-mode on -ot per_layer_token_embd.weight=CPU
-cmoe --moe-cache-mib 8192 --parallel 1 --threads 16 --threads-batch 16
--batch-size 2048 --ubatch-size 512 --ctx-size 32768 --jinja
--reasoning-format deepseek --cache-ram 0 --metrics -lv 4`, port 18097.

- Decode: **1.323 / 1.417 / 1.443 tok/s** (3 × 128 tokens, thinking off) →
  mean **1.394 tok/s**.
- Prefill + needle: **9.614 tok/s @419 tokens**, **16.842 tok/s @1,488
  tokens**; both retrieved `48217`.
- Smoke `DEEPSEEK_V41_OK`; identity "DeepSeek, developed by DeepSeek
  (深度求索)"; strict JSON valid; Python `is_prime` 6/6; six-problem thinking
  off **3/6** (`{A:400,B:5,C:779,D:385,E:115,F:89}`); thinking probe 17×23
  effort 75 returned `391` with 59 reasoning chars.
- Memory: loaded idle VRAM 23,101 MiB used / 1,038 free; suite peak 23,167 MiB
  used / 972 free; RAM loaded idle 100.9 GiB used / 26.8 avail; **peak 127.7
  GiB used / 0.0 avail** during thinking probe (near-OOM); llama WS peaked
  82.8 GiB then Windows trimmed it to 33.8 GiB. GPU power peak 119.3 W, avg
  util 12–37% per cell → storage/transfer bound, not compute bound.
- Engine log evidence: `CUDA0 MoE cache size = 8148.96 MiB for 213907.50 MiB
  of host experts`; `pinned 60952.50 of 213907.50 MiB of mmap'd weights`;
  `149.37 GiB of unpinned mmap'd host experts ... direct I/O on`;
  `moe_cache_reader ... direct I/O, 8 threads, 32 pinned slots of 2 MiB`;
  `CUDA0 model buffer 8053.24 MiB`; KV buffers 30+60+40 = 130 MiB at 32K;
  `compute buffer size 4725.76 MiB`.
- Tuning probes (single-sample, in `results/deepseek-2026-12/`): explicit
  `--load-mode mmap` decode 0.810 tok/s (64 tok) vs `auto` 1.325 tok/s (auto
  lets CUDA/Windows pin up to RAM/2−4 GiB of hot host experts: 60,952.5 MiB);
  `auto + moe 6144 + ubatch 1024` decode 1.068 tok/s (32 tok), prefill 9.664
  tok/s @419, VRAM 19,137 MiB / 5,002 free. Chosen config: auto + 8192 + ub
  512.

## Repository layout / where to look first

- `README.md` - overview, quant/results tables, quick start, portable config,
  live validation, caveats.
- `docs/full-audit.md` - full llama.cpp report (method, per-cell tables, log
  evidence, tuning probes, limitations, reproduction; moved via `git mv`).
- `docs/engines/strata-patch.md` - patched Strata 0.2.13 + `strata-dsv41`
  0.1.59 support for `UD-IQ3_XXS` (mixed low-bit/MXFP4 patch, build, benchmark
  vs llama.cpp, limits).
- `docs/engines/strata-coder.md` - official ISTA-DAS-Coder on stock Strata
  0.2.13 + signed `strata-dsv41` 0.1.59: setup, speed, memory, quality
  caveats.
- `docs/engines/comparison-matrix.md` - cross-engine support/readiness,
  performance, context curve, VRAM/RAM cliff matrix, fairness rules.
- `docs/engines/strata-bringup.md` - 5-part bring-up playbook with exact
  blocker errors, pinned toolchain, patch/build, model preparation, gate.
- `docs/engines/gsq-rco-iq1_m.md` - ISTA-DASLab GSQ-RCO `IQ1_M` report
  (2026-12-28): pinned revision, upstream build table, file sizes/hashes, fit
  rationale, dependency audit, launcher flags, measured quick-suite results
  and remaining measurement plan.
- `patches/README.md` - patch conventions/apply safety and index.
- `patches/strata-v0.2.13-mixed-mxfp4-down.patch` - engine source patch
  (`src/dsv41/ds4_model.cu`, `ds4_gguf.cu`) against Strata tag `v0.2.13`;
  +102/-12 lines.
- `LICENSE` - MIT for scripts/patches; CC BY 4.0 for reports/measurement data.
- `scripts/start_deepseek_v41.ps1` / `stop_deepseek_v41.ps1` - llama.cpp
  b13400 launcher/stopper on port 18097 (dry run by default, `-Run` starts);
  prepends CUDA 13 runtime dir; waits for log `model loaded` + `listening on`,
  `/health`, VRAM >= 5,000 MiB; writes `logs/<Label>.pid`, `-launch.json`,
  `-server.log`, `-server.err`.
- `scripts/bench_deepseek_v41.py` - SSE benchmark client: smoke, identity,
  decode, prefill+needle, six-problem, thinking probe, strict JSON, code task;
  per-cell GPU/RAM sampler; incremental JSON + flat CSV + samples CSV.
- `scripts/config.example.json` + `scripts/config-resolve.ps1` - portable config
  (copy example to `scripts/config.local.json`, gitignored; resolution CLI >
  env > config > actionable error).
- `scripts/run_cross_engine_eval.py` + `scripts/run_context_sweep.py` - unified
  correctness gate and calibrated 3-depth context sweep (stdlib Python).
- `scripts/strata-patch/` - `start_strata_patched.ps1` (dry run; `-Run` starts
  the isolated 0.2.13 patched-engine server on :18097) and
  `stop_strata_patched.ps1`; write `D:\Strata0213\logs\<Label>.pid`.
- `scripts/strata-coder/` - `start_strata_coder.ps1` (dry run; `-Run` starts
  and waits for `ready:` + models + VRAM >= 15,000 MiB) and
  `stop_strata_coder.ps1`; PID file `<StrataDir>\logs\strata-coder.pid`.
- `scripts/gsq-rco/` - `download_gsq_rco.ps1` (hf CLI downloader with exact
  byte-size disk check, `-Quant IQ1_M|IQ1_S|IQ2_XXS`, `-Vision`, `-Draft`,
  `-PlanOnly`), `start_gsq_rco.ps1` (dry run; `-Run` starts llama.cpp b13400
  with `--model <shard1> --ple <Engram>` on port 18097; label default
  `deepseek-v41-gsq-rco-iq1_m-32k`) and `stop_gsq_rco.ps1`. Validated
  2026-12-28 (download complete, server started, quick suite measured); flags
  are a carry-over from the UD-IQ3_XXS profile and not tuned for this quant.
- `results/deepseek-2026-12/` - existing llama.cpp suite/probes plus new live
  2026-12-20 harness outputs under `strata-coder/` (existing raw files
  untouched; never overwrite/delete old results; add timestamped descriptive
  files). The 2026-12-28 GSQ-RCO IQ1_M outputs live under `gsq-rco/`
  (smoke/suite JSON/CSV/samples, `cross-engine-eval-...json`,
  `context-sweep/` with sweep JSON/MD + copied server log/launch JSON/engine
  version).
- `results/strata-patched-2026-12/` - raw patched-Strata suite
  (`strata-suite-20261219-174931.{json,csv}` + `-samples.csv`).
- `results/strata-coder-2026-12/` - raw Coder suite, thinking-on six-problem,
  long-prefill, setup log, engine log and config evidence.
- `logs/` (gitignored) - `download-iq3_xxs.log`, launch JSONs, server
  `-server.err` logs (stdout `.log` normally empty; llama.cpp logs to stderr),
  PID files. Log paths in old raw JSONs still say
  `qwen4-...\logs\deepseek\...` because the test predates the repo split; the
  same files live here under `logs/`.
- `AGENTS.md` - workspace guide. Model files live outside the repo (never
  commit/delete them).

## Local server start/stop (Windows, llama.cpp / Strata 0.2.13)

- **One server at a time.** Before starting: `git status --short`, check port
  `18097` free, `nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader`
  (desktop idle ~1.1–1.9 GiB; Coder holds ~23.1 GiB VRAM + ~87 GiB RAM; Swift
  holds ~19 GiB VRAM). If the Swift server on `:18099` is needed by the user,
  verify it has no active requests before stopping it
  (`GET http://127.0.0.1:18099/v1/status` → `activity.in_flight`,
  `last_request_at`), stop only that server's process tree, then start
  DeepSeek. As of 2026-12-19 the **ISTA-DAS-Coder server is left running on
  `:18097` (PID 25436, port 18097, 128K, vision on)** and the Swift `:18099`
  server is stopped; do not kill Coder unless the user asks or you need the
  GPU for another server.
- **Start/stop Coder (official engine):**
  `.\scripts\strata-coder\start_strata_coder.ps1 -Run` (dry run without
  `-Run`) and `.\scripts\strata-coder\stop_strata_coder.ps1` (verifies PID
  file `D:\Strata0213\logs\strata-coder.pid`, config path and engine child;
  waits for port clear + idle VRAM). Startup ~48 s; server stdout log
  `D:\Strata0213\logs\strata-coder-stdout.log`; engine log
  `D:\Strata0213\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.log`.
  Do not start the patched IQ3_XXS script while Coder holds the port.
- **Patched IQ3_XXS (Strata 0.2.13):** stop Coder first, then
  `.\scripts\strata-patch\start_strata_patched.ps1 -Label strata-deepseek-v4.1-iq3xxs -Run`
  (dry run without `-Run`; writes `D:\Strata0213\logs\<Label>.pid` and
  `-stdout.log`/`-stderr.log`) and `stop_strata_patched.ps1 -Label ...` to
  stop. Startup ~45–60 s; RAM peak 119.3 GiB used; GPU experts 12.67 GB,
  RAM store 89.8 GB. Do not assume both servers can run simultaneously.
- **llama.cpp IQ3_XXS:** start with
  `.\scripts\start_deepseek_v41.ps1 -Label deepseek-v41-iq3xxs-32k -Port 18097
  -Context 32768 -MoeCacheMiB 8192 -Threads 16 -LoadMode auto -Run`
  (add `-ExtraArgs '-lv','4'` for loader/MoE-cache log evidence). Model load
  takes ~16–30 s. Ensure the start command is a short **foreground** call that
  returns once ready: do not leave the launcher as a background job that later
  exits, because the harness may reap the child process tree when that job
  ends (observed: server disappeared right after the background launcher
  exited). Wait for `READY pid=... vram_used=...`, then verify the server
  persists with `/health`.
- **Stop:** `.\scripts\stop_deepseek_v41.ps1 -Label deepseek-v41-iq3xxs-32k
  -Port 18097`. It checks the PID command line; then wait for port clear and
  VRAM back to desktop idle.
- **GSQ-RCO IQ1_M (prepared 2026-12-28; untested):** requires the downloaded
  shards 1-5 + Engram (`gsq_rco_dir`). Stop any other GPU server first (check
  `nvidia-smi` and ports; on 2026-12-28 port 18096 is held by the Mistral 5
  Nano / NemoChonk audit). Dry run then start:
  `.\scripts\gsq-rco\start_gsq_rco.ps1 -Quant IQ1_M -Context 32768 -Vision -Run`
  (default label `deepseek-v41-gsq-rco-iq1_m-32k`); stop with
  `.\scripts\gsq-rco\stop_gsq_rco.ps1 -Label deepseek-v41-gsq-rco-iq1_m-32k -Port 18097`.
  Do not run benchmarks until the download is complete and sizes match
  `docs/engines/gsq-rco-iq1_m.md` section 3.
- `/v1/status` does not exist on llama-server; use `/health`, `/props`,
  `/v1/models`, `/metrics` (only if `--metrics`). Server stdout log is empty;
  logs are in `logs\<Label>-server.err`. `/props` showed `total_slots=1`,
  `n_ctx=32768`, `build_info b13400-e14727229`, `modalities.vision=false`.
- `--moe-cache-mib auto` is rejected by b13400; pass an explicit value.
- Processing flags that matter: `--lazy-mode on` requires mmap; `--load-mode
  auto` still logs `(load_mode = mmap)` but enables Windows CUDA pinning of
  host experts (`-lm mmap` disables it, measured −39% decode). `-cmoe` keeps
  experts on host; `--cache-ram 0` + `cache_prompt:false` avoid prompt-prefix
  reuse (upstream Engram prefix-cache bug class, llama.cpp #30944).
- Do not run other memory-heavy apps alongside: thinking probes reached 0.0
  GiB RAM available on 128 GB.

## Live validation 2026-12-20 (new harnesses; scope <=32K, Strata only)

- User scope: DeepSeek-V4.1-Flash-1214 is memory-bound; use **Strata only**
  and context up to **32,768** tokens (official ISTA-DAS-Coder for speed,
  patched Strata 0.2.13 for higher-quality UD-IQ3_XXS; llama.cpp historical).
- Config: `scripts/config.example.json` -> `scripts/config.local.json`
  (gitignored); `scripts/config-resolve.ps1` used by all five PS helpers.
- Official Coder eval all pass: identity "I am Claude, developed by
  Anthropic.", 391, strict JSON, is_prime 6/6, 3x1024 decode 11.9/16.4/16.6
  tok/s (mean 14.97); raw `results/deepseek-2026-12/strata-coder/`.
- Calibrated sweep 4K/32K/64K (optional 64K extra): 3/3 OK, 3-depth needle
  all pass, cache_n=0; actual prompts 2,053/30,115/60,255; prefill 80.4/994.1/
  1,088.8 tok/s; filled decode 13.0/9.2/13.5 tok/s; warm TTFT 22.97/23.66/
  35.53 s; VRAM peak 23,483/656 MiB. 128K tier stopped/subject to <=32K scope;
  16K/128K/192K/256K not run. Raw:
  `results/deepseek-2026-12/strata-coder/context-sweep/context-sweep-20261220-020517.json`
  (+ copied server/engine/config evidence; note earlier `*.log` copied with
  `.txt` names).
- DeepSeek server stopped via `stop_strata_coder.ps1` (port 18097 clear,
  VRAM idle 885 MiB); sibling Muse Q4 server restored by Muse audit on
  `:18097` PID 63828 (17,827/6,312 MiB). No DeepSeek server left running.

## Context standard for all testing (updated 2026-12-19)

All new tests in the three audit repos (`qwen4-35b-a3b-rtx4090-audit`,
`deepseek-v4.1-flash-1214-rtx4090-audit`,
`muse-glimmer-1.5-30b-rtx4090-audit`) use one canonical context ladder and
reporting rule:

- **Canonical tiers (tokens):** `32,768` (32K fallback), `65,536` (64K),
  `131,072` (128K), `262,144` (256K); optional extension **`524,288` (512K)**
  only when the model/engine documents 512K+ support and VRAM/RAM fits with
  headroom.
- **Default test context:** use **262,144** wherever the model fits on this
  24 GB RTX 4090 with at least ~1 GiB VRAM free after load and the engine
  supports it. If it does not fit, use the highest canonical tier that fits,
  record the chosen tier and reason (`standard_context_tier`), and never
  silently downgrade context inside a comparison.
- **Long-context sweep:** every new model/engine validation must test the
  available canonical depths at approximately **64K, 128K and 256K actual
  prompt tokens** (512K only for a 524,288 config), using the same
  needle-in-a-haystack / code-QA prompt set and recording actual
  prompt/completion tokens. Configured `--max-context` is a cap, not a tested
  depth: record both.
- **Same context across arms:** all quants, engines, presets or settings in a
  comparison table or A/B must run at the same canonical context tier and the
  same KV/sampling settings. If one arm needs a lower tier to fit, split the
  table, label the difference, and do not call it single-variable.
- **Metadata/artifacts:** every launch config, raw JSON/CSV and report row
  records configured context, canonical tier, actual prompt tokens, KV type
  and max output. Historical results keep their original measured contexts and
  are not rewritten or relabelled.
- **Repo exceptions (measured/current):** `UD-IQ3_XXS` (llama.cpp b13400 and
  Strata patch) is memory-bound at the **32,768 fallback tier** (394.7 GB pack
  on 24 GB VRAM / 128 GB RAM, near-OOM); keep 32,768 and label it an explicit
  exception. Official ISTA-DAS-Coder runs at **131,072** in Strata 0.2.13.
  The Swift cross-reference server uses 262,144. Any future 262K/512K DeepSeek
  measurement must fit first, run as a separate labelled row, and never be
  mixed with the 32K IQ3_XXS or 131K Coder numbers.

## Benchmark protocol (for new measurements)

1. **One server at a time**; verify idle baseline VRAM/RAM and record it;
   stop newly started servers afterwards unless asked to leave running.
2. **Change one variable at a time** (e.g. `--load-mode`, MoE cache size,
   ubatch); keep prompts/sampling/flags otherwise identical; label probes as
   single-sample when they are.
3. **Throughput cells:** `cache_prompt:false`, put a unique random nonce in the
   prompt for cold cells, explicit sampling (`temp 1.0, top_p 1.0, top_k 0,
   min_p 0.0, seed 42` for throughput; six-problem uses 0.7/0.9/seed 42),
   record prompt/completion tokens, finish reason, server `timings` and client
   wall. On this PC full 368-token cells and 8K/32K prefills are very slow:
   the recorded suite used 128 tokens × 3 and 419/1,488-token prefills and
   documented the deviation; keep deviations explicit.
4. **Readiness:** log `model loaded` + `listening on http://127.0.0.1:<port>`,
   HTTP `/health` `status=ok`, VRAM threshold, 2 s pause. Do not use
   `/v1/models` alone.
5. **Cross-check engine logs** (`logs\<label>-server.err`): MoE cache size,
   pinned host experts, direct-I/O line, KV buffer size, `prompt eval time` /
   `eval time` (`tokens per second`), graph reservation. Remember llama.cpp
   writes these logs to stderr; stdout can be empty.
6. **VRAM/RAM:** sample `nvidia-smi` and process/system RAM at ~1 s during
   each cell (bench client does this, writes `*-samples.csv`), report peaks and
   whether figures include the desktop (~1.6–1.9 GiB). RAM used here is
   `total − available` (Windows), not model-attributable alone.
7. **Noise rule:** differences below 5% are noise; don't over-claim
   single-sample probes. **Failure honesty:** record FAIL with error text and
   last sampled VRAM/RAM; never fabricate numbers.

## Benchmark/report conventions

- Reports: keep `docs/full-audit.md` or add dated topic reports;
  include provenance/versions, method, tables, engine-log evidence, caveats,
  artifact paths. Keep README summary in sync with the report and raw JSON.
- New results go to `results/deepseek-2026-12/` (or a new dated directory),
  new timestamped filenames; raw JSON must parse as UTF-8 (use `utf-8-sig` when
  reading older files that may have BOM).
- Benchmark client usage: see report/README; `--tests` subsets are allowed for
  quick probes; `--reasoning-arms off` is the default for slow hosts;
  `--thinking-max-tokens` controls the short thinking probe. The client writes
  JSON/CSV incrementally and terminates on unhandled errors (fix stdout
  encoding or similar before long runs; `sys.stdout.reconfigure(utf-8,
  errors=replace)` is already included).
- PowerShell: `$ErrorActionPreference='Stop'`, dry run by default, `-Run` to
  start, parse with PowerShell's parser before commits.
- Python: `python -m py_compile` modified scripts; keep parsing deterministic.
- Verify flags against `llama-server --help` for the exact b13400 binary.
- Launch-server scripts from a short foreground shell; long benchmarks may run
  in the background, but remember the harness can kill a background job's
  child process tree when it ends.

## Pre-commit checks

1. Parse every `results/**/*.json` (accept UTF-8 BOM via `utf-8-sig`) and
   validate new CSV files.
2. Parse modified PowerShell files with the PowerShell parser.
3. `python -m py_compile` modified Python scripts.
4. Scan tracked `.md`, `.ps1`, `.py`, `.json`, `.csv`, `.txt` for residual
   Indonesian words (all tracked content English).
5. `git diff --check` (and `--cached --check`); ensure `logs/`, models, and
   gitignored artifacts are not staged.
6. Confirm `git status` shows only intended changes; commit on `main`, push to
   `origin main`; verify pushed hash with `git ls-remote origin main`.

## Git

- Branch `main`; remote `origin`
  (`https://github.com/adeism/deepseek-v4.1-flash-1214-rtx4090-audit.git`).
- **Always use GitHub account `adeism` for this repo.** Repo-local credential
  helper (`.git/gh-adeism-credential.ps1`, wired through repo-local
  `credential.https://github.com.helper`) requests a token with
  `gh auth token --user adeism`, so pushes authenticate as `adeism` even when
  the globally active account differs. Do not switch/rely on the active
  account.
- Commit messages in English, concise and descriptive. Do not force-push or
  rewrite published history. Do not stop/modify unrelated user processes or
  system/BIOS/RAM/display settings.

## Working efficiently in future conversations

- Start by reading this file, `docs/full-audit.md`, and the raw JSON;
  check `git status --short`, live endpoints (`:18097`/`:18099`), and
  `nvidia-smi` before assuming state.
- Do not re-run the full suite or re-download the model unless asked. Model
  download is ~1 h at ~112 MB/s; benchmarking the 128-token decode cell takes
  ~2 min per run on llama.cpp and ~30 s on the patched Strata server.
- Patched Strata server (`:18097`) may be left running for the user; it holds
  ~23.9 GiB VRAM, so the Swift/Qwen server on `:18099` must stay stopped while
  it runs. Check `/v1/models` on :18097 and `nvidia-smi` first; stop with
  `scripts\strata-patch\stop_strata_patched.ps1` before starting any other GPU
  server. D:\Strata0213 holds terminal 0.2.13, engine package, patched build,
  source clone, pack; global Strata 0.2.33 stays untouched. If a change to the
  patch is needed: edit `D:\Strata0213\src\strata\src\dsv41\*.cu`, run
  `D:\Strata0213\build_dsv41.bat` (CUDA 12.9, ~1 min incremental), then
  regenerate the patch with `git -C D:\Strata0213\src\strata diff`; verify
  with `tools/dsv41/smoke.py` before restarting the server (stop Swift first).
- Candidate next steps (unmeasured; only if user asks): tune
  `--moe-cache-mib` / `--load-mode none` (loader hint) / ubatch for `IQ1_M`
  with single-variable probes, test thinking-on six-problem and vision input,
  push context beyond 32,768 (needs a larger `--ctx-size` and fit check);
  optional DSpark draft for 1214 (`download_gsq_rco.ps1 -Draft`, 8.51 GB, not
  downloaded — will compete with the backbone for 24 GB VRAM). Never claim
  these are faster without measuring.
- Qwen4/Swift daily-driver audits and OpenCode config live in the sibling repo
  `D:\Github\qwen4-35b-a3b-rtx4090-audit`; this repo is for DeepSeek only.
