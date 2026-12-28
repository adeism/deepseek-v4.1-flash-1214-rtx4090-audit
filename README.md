# DeepSeek-V4.1-Flash-1214 on one RTX 4090 + 128 GB RAM — measured feasibility and quant audit

Audit of **DeepSeek-V4.1-Flash-1214** (`unsloth/DeepSeek-V4.1-Flash-1214-GGUF`,
`UD-IQ3_XXS`, 394.7 GB, 7 shards) running locally on an RTX 4090 24 GB with
128 GB DDR5 and an i9-13900K under Windows 11. Every number here was measured
on this machine unless marked upstream.

> **Update 2026-12-28 — ISTA-DASLab GSQ-RCO `IQ1_M` measured (llama.cpp quick suite).**
> The `UD-IQ3_XXS` folder was deleted on 2026-12-28 at the user's direction to
> free disk space (D: free went from 39.22 GiB to 406.84 GiB), and the
> **ISTA-DASLab GSQ-RCO `IQ1_M`** build (`ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF`,
> revision `02631ea947c2548e52b520d72a8fe63d43804bf5`; 121.04 GB backbone in 5
> shards + shared 110.60 GB Engram loaded with `--ple` + 0.52 GB mmproj Q8_0 =
> 232.15 GB download) was fetched to `D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\`
> (all 7 files size-verified; D: free 190.63 GiB) and measured on llama.cpp
> b13400: decode **5.155 / 5.029 / 5.655 tok/s** (mean **5.28**, 3 × 128
> tokens), prefill **26.70 / 54.35 tok/s** at 419 / 1,488 tokens (needle
> `48217` ✓), six-problem thinking-off **2/6**, thinking probe `391` ✓, strict
> JSON valid, `is_prime` 6/6, identity "I'm Claude, developed by Anthropic.";
> peak VRAM 19,020 MiB, peak RAM 112.27 GiB used / 15.42 GiB available. This is
> ~3.8× the `UD-IQ3_XXS` llama.cpp decode (1.39 tok/s mean) and below the
> official ISTA-DAS-Coder on Strata 0.2.13 (20.93 tok/s mean). Cross-engine
> correctness gate: **all checks passed** (identity, `391`, strict JSON,
> `is_prime` 6/6; 3 × max 1024-token decode **5.23 / 5.63 / 6.07 tok/s**, mean
> 5.65, 408/449/549 completion tokens, finish `stop`). Calibrated 4K/32K
> context sweep: **both tiers OK, 3-depth multi-needle all PASS** (4K: 2,052
> prompt tokens, cold prefill 57.77 tok/s / 35.55 s TTFT, filled decode 4.22
> tok/s; 32K: 30,281 tokens = 92.41%, prefill 97.79 tok/s / 309.72 s TTFT,
> filled decode 4.94 tok/s, warm +864 token append 30.75 s TTFT; VRAM peak
> 19,020 MiB / 5,119 MiB free). The `UD-IQ3_XXS` and Coder numbers below were
> measured before the deletion and remain the historical record. Details:
> [docs/engines/gsq-rco-iq1_m.md](docs/engines/gsq-rco-iq1_m.md).

**Verdict:** `UD-IQ3_XXS` is the highest-quality DeepSeek-V4.1-Flash-1214 quant
whose documented memory footprint fits this PC, and it **loads and answers
correctly** on llama.cpp b13400. On llama.cpp it is **not interactive**: decode
is **1.32–1.44 tok/s** (mean 1.39, 3 runs) and prefill is **9.6–16.8 tok/s**,
because 209 GiB of host experts must stream from RAM/NVMe while only 8.1 GiB
of VRAM cache and 61.0 GiB of pinned RAM experts are fast. A short thinking-on
probe pushed RAM to 127.7 GiB used (0.0 GiB available). **Patched Strata
0.2.13** (`strata-dsv41` 0.1.59, rebuilt locally for mixed low-bit + MXFP4
experts) improves this to **5.3–6.5 tok/s decode** and **16.5–43.7 tok/s
prefill** on the same model (see
[docs/engines/strata-patch.md](docs/engines/strata-patch.md)) — still slow for long
agent runs, but usable for short chats/tests.

**Official ISTA-DAS-Coder** (`ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF`,
`IQ2_XXS`, 192 of 384 experts/layer, 191.67 GB / 178.51 GiB on disk) installs
through the **stock Strata 0.2.13 setup** and runs on the **signed official
`strata-dsv41` 0.1.59 engine with no patch**: decode **17.8–23.4 tok/s**
(mean **20.93**, 3 × 128 tokens), prefill **92.9 / 289.4 tok/s** at
419 / 1,488 tokens and **780.0 / 1,605.1 tok/s** at 5,699 / 22,541 tokens
(all needle checks returned `48217`). All 7,680 experts fit in VRAM + RAM
(1,730 experts / 15.21 GB on GPU, 5,950 / 51.2 GB copied into RAM in 14.7 s);
peak RAM 89.5 GiB used / 38.2 GiB available, peak VRAM 23,680 MiB. Quality
is a trade-off: six-problem thinking-off **1/6** (vs 3/6 for `UD-IQ3_XXS`),
thinking-on **6/6** in 69.62 s; the identity prompt answered "I am Claude,
developed by Anthropic."; strict JSON valid, synthetic `is_prime` 6/6. See
[docs/engines/strata-coder.md](docs/engines/strata-coder.md).

Full reports: [docs/full-audit.md](docs/full-audit.md)
(llama.cpp), [docs/engines/strata-patch.md](docs/engines/strata-patch.md) (patched
Strata) and [docs/engines/strata-coder.md](docs/engines/strata-coder.md) (official
ISTA-DAS-Coder). Cross-engine matrix: [docs/engines/comparison-matrix.md](docs/engines/comparison-matrix.md);
bring-up playbook: [docs/engines/strata-bringup.md](docs/engines/strata-bringup.md);
patch index: [patches/README.md](patches/README.md).

## Machine state at measurement

- RTX 4090 24,564 MiB (driver 616.92); **display on the RTX 4090**
  1920×1080@60 (Intel UHD 770 idle), desktop idle VRAM ~1.6–1.9 GiB.
- 4×32 GB Corsair DDR5-5200 running at **4000 MT/s** (not the 5200 audit
  baseline; user plans to restore 5200 + iGPU later).
- i9-13900K 24C/32T, 127.7 GiB visible RAM, Windows 11 build 26200.
- Model revision `d84dcdef7b153330554f89c54070152486b12b8f` (2026-12-15).
- Engine: llama.cpp **b13400** (`1.2.0-dev`, commit `e14727229`, Clang 22.1.8
  Windows x86_64), CUDA 13 runtime DLLs from the Unsloth torch package.

## Quant choice

| Quant | Download | Docs RAM+VRAM | Upstream top-1 / KLD | Decision |
|---|---:|---:|---|---|
| `UD-IQ1_S` | 233.0 GB | ~64 GB | 88.51% / 0.1609 | Rejected (quality); untested |
| `UD-IQ1_M` | 250.4 GB | ~64 GB | 91.03% / 0.1033 | Rejected (quality); untested |
| `UD-IQ2_XXS` | 300.5 GB | ~92 GB | 92.93% / 0.0635 | Not selected; untested |
| `UD-Q2_K_XL` | 334.8 GB | ~92 GB | 94.52% / 0.0369 | Not selected; untested |
| **`UD-IQ3_XXS`** | **394.7 GB** | **~92 GB** | **95.98% / 0.0200** | **Selected and tested** |
| `UD-IQ3_S` | 423.6 GB | ~128 GB | 97.02% / 0.0102 | Rejected (~128 GB at RAM limit); untested |
| `UD-Q3_K_XL` | 491.2 GB | ~128 GB | 97.60% / 0.0066 | Rejected (disk + RAM); untested |

Upstream quality figures are Unsloth's published numbers and were not
re-verified here. `UD-IQ3_XXS` downloaded 14:55–15:53 (58 min 41 s, ~112 MB/s)
into `<MODELS_DIR>\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\` (367.63 GiB;
D: free 130.6 GiB right after download).

## Measured results (final config)

llama.cpp b13400, `--load-mode auto --lazy-mode on -ot
per_layer_token_embd.weight=CPU -cmoe --moe-cache-mib 8192 --parallel 1
--ctx-size 32768`, port `18097`, `--cache-ram 0`, `cache_prompt:false`.

| Cell | Prompt / completion | Prefill / TTFT | Decode | Wall | Result |
|---|---|---|---|---|---|
| Smoke (thinking off) | 15 / 8 | 10.11 s (1.48 tok/s) | 1.668 tok/s | 14.31 s | OK `DEEPSEEK_V41_OK` |
| Identity | 19 / 17 | 10.72 s (1.77 tok/s) | 1.447 tok/s | 21.78 s | DeepSeek, developed by DeepSeek |
| Decode ×3 (128 tok) | 48/47/48 / 128 | 27.78/27.07/27.45 s | **1.323 / 1.417 / 1.443 tok/s** | 123.73 / 116.68 / 115.47 s | finish length |
| Prefill + needle | 419 / 3 | 43.58 s (**9.614 tok/s**) | 0.842 tok/s | 45.96 s | `48217` ✓ |
| Prefill + needle | 1,488 / 3 | 88.36 s (**16.842 tok/s**) | 1.044 tok/s | 90.28 s | `48217` ✓ |
| Six-problem, thinking off | 239 / 37 | 44.81 s (5.33 tok/s) | 1.365 tok/s | 71.18 s | **3/6** (D, E, F) |
| Thinking probe 17×23, effort 75 | 48 / 21 | 62.24 s (0.77 tok/s) | 1.398 tok/s | 76.54 s | `391` ✓, 59 reasoning chars |
| Strict JSON, thinking off | 72 / 82 | 32.46 s (2.22 tok/s) | 1.320 tok/s | 93.84 s | valid 3-object array ✓ |
| Code `is_prime`, thinking off | 41 / 78 | 24.90 s (1.65 tok/s) | 1.362 tok/s | 81.45 s | **6/6** test cases ✓ |

- Peak VRAM **23,167 MiB** (min free 972 MiB; desktop included); peak RAM
  **127.7 GiB used / 0.0 GiB available** during the thinking probe, after which
  Windows trimmed llama-server's working set from 82.8 GiB to 33.8 GiB.
- GPU power peaked at **119.3 W**, average utilisation 12–37% per cell →
  bottleneck is expert storage/transfer, not GPU compute.
- Engine log: `CUDA0 MoE cache size = 8148.96 MiB for 213907.50 MiB of host
  experts`; `pinned 60952.50 of 213907.50 MiB of mmap'd weights`;
  `149.37 GiB of unpinned mmap'd host experts ... direct I/O on` (8 threads);
  KV buffers only 30+60+40 = 130 MiB at 32K context.
- Tuning probes (single-sample, see report): explicit `--load-mode mmap`
  0.810 tok/s decode vs `auto` 1.325 tok/s (auto pins ~61 GiB in RAM);
  `ubatch 1024 + moe cache 6144` 1.068 tok/s decode, 9.664 tok/s prefill.

## Patched Strata 0.2.13 (2026-12-19)

Strata 0.2.13 (the last release that runs DeepSeek) rejects
`UD-IQ3_XXS`: its Python setup does not know the size, and the unmodified
`strata-dsv41` engine rejects the pack because 30 of 40 layers mix low-bit
gate/up (`IQ2_XS`, `IQ2_XXS`, `IQ2_S`, `IQ3_XXS`, `Q3_K`) with an **MXFP4
down** matrix. A local C++/CUDA patch (`patches/strata-v0.2.13-mixed-mxfp4-down.patch`,
+102/−12 lines in `ds4_model.cu` and `ds4_gguf.cu`) adds mixed-layer support
on GPU and CPU lane; built with VS 2022 BuildTools + CUDA 12.9 for `sm_89`
(RTX 4090), it runs under the isolated 0.2.13 terminal in `<STRATA_DIR>` and
serves OpenAI/Anthropic API on **port 18097**.

| Cell | llama.cpp b13400 | Patched Strata 0.2.13 | Notes |
|---|---:|---:|---|
| Decode, 128 tok ×3 | 1.32–1.44 tok/s | **5.3 / 6.5 / 6.1 tok/s** (mean 5.97) | 4.3× mean |
| Prefill + needle | 9.61 / 16.84 tok/s @419 / @1,488 | **16.5 / 43.7 tok/s** | both retrieve `48217` |
| Six-problem, thinking off | 3/6 | 3/6 | different wrong answers |
| Thinking probe 17×23 | `391` ✓ | `391` ✓ | effort 75 |
| JSON / code | valid / 6/6 | valid / 6/6 | thinking off |
| Peak VRAM / RAM | 23,167 MiB / 127.7 GiB used | 23,916 MiB / 119.3 GiB used | free VRAM 223 MiB |

Details, engine log, build and limitations:
[docs/engines/strata-patch.md](docs/engines/strata-patch.md). Start/stop helpers:
`scripts\strata-patch\start_strata_patched.ps1` (dry run; `-Run` starts) and
`scripts\strata-patch\stop_strata_patched.ps1`. Raw results:
`results/strata-patched-2026-12/`. This is an unofficial local patch on an old
Strata terminal; current Strata 0.2.33/0.2.34 still do not run DeepSeek.

## Official ISTA-DAS-Coder on Strata 0.2.13 (2026-12-19)

No patch is needed for the official pruned Coder set. The stock 0.2.13 setup
installed `ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF` revision
`0b1d5da5734d76375bdad4e72af85a420fde7af7` (5 shards + 103.00 GiB Engram +
7.43 GiB DSpark + 0.91 GiB mmproj = 178.51 GiB on D:) and the **signed
official** `strata-dsv41` 0.1.59 engine (`build 712fec6b4`, not the patched
IQ3_XXS build) prepared its 25,784-tensor pack and passed the setup smoke test.
Config: 131,072 context, `--vision on`, `--dspark auto` (engine left DSpark
unloaded), `--reserve-mib 900`, model name `deepseek-v4.1-flash`, port 18097.
Server startup took **48.1 s**.

| Cell | `UD-IQ3_XXS` patched Strata | ISTA-DAS-Coder official Strata |
|---|---:|---:|
| Decode, 128 tok ×3 | 5.3 / 6.5 / 6.1 tok/s (mean 5.97) | **17.8 / 21.6 / 23.4 tok/s (mean 20.93)** |
| Prefill + needle @419 / @1,488 | 16.5 / 43.7 tok/s | **92.9 / 289.4 tok/s** |
| Long prefill + needle | not run | **780.0 tok/s @5,699; 1,605.1 tok/s @22,541** |
| Six-problem, thinking off | 3/6 | **1/6** |
| Six-problem, thinking on | not run | **6/6** (69.62 s, 1,579 completion tokens) |
| Thinking probe 17×23 | `391` ✓ | `391` ✓ (2.04 s) |
| Strict JSON / `is_prime` | valid / 6/6 | valid / 6/6 |
| Peak VRAM / RAM | 23,916 MiB / 119.3 GiB used | **23,680 MiB / 89.5 GiB used (38.2 GiB avail)** |

Engine log: `1730 of 7680` experts in VRAM (15.21 GB) plus 5.70 GB dense
weights; `5950 of the CPU lane's 5950 experts copied into RAM (51.2 GB) in
14.7 s`; 24 CPU threads; prompts in 4,096-token chunks. Only the 110.6 GB
Engram table stays on NVMe. Quality caveats: the Coder variant keeps half the
experts per layer; six-problem thinking-off dropped to 1/6, and the identity
reply was "I am Claude, developed by Anthropic."; the code check is only a
synthetic `is_prime` function. Vision was enabled but not exercised; DSpark
was not loaded (`draft_n=0` all runs). Details, raw log evidence, limitations
and reproduction: [docs/engines/strata-coder.md](docs/engines/strata-coder.md); raw
results `results/strata-coder-2026-12/`; helpers
`scripts/strata-coder/start_strata_coder.ps1` and `stop_strata_coder.ps1`.
The server was left running on `http://127.0.0.1:18097` (PID 25436).

## ISTA-DASLab GSQ-RCO IQ1_M on llama.cpp (measured 2026-12-28, quick suite)

The previous `UD-IQ3_XXS` quant (394.7 GB, 233.5 GB non-Engram) was
memory-bound on this PC (llama.cpp 1.39 tok/s decode, near-OOM RAM). The GSQ-RCO
repo offers smaller non-uniform builds of the same base model; the shared Engram
table (110.60 GB) is stored once and loaded with `--ple`.

Upstream model-card numbers (not re-measured here; GB = 10^9 bytes):

| Build | bpw | Backbone | Engram (shared) | Total download | Upstream task avg / recovery | Fit on 24 GB VRAM + 128 GB RAM | Decision |
|---|---:|---:|---:|---:|---|---|---|
| `IQ1_S` | 1.50 | 103.84 GB | 110.60 GB | 214.44 GB | 92.81 / 98.9% | Most RAM headroom | Fallback |
| **`IQ1_M`** | **1.75** | **121.04 GB** | **110.60 GB** | **231.64 GB** | **94.00 / 100.2%** | About 20 GB VRAM + about 100 GB RAM after GPU offload; Engram mmap'd on NVMe | **Selected (prepared)** |
| `IQ2_XXS` | 2.00 | 138.81 GB | 110.60 GB | 249.40 GB | 93.52 / 99.7% | About 115+ GB would have to stay in RAM — too tight for 128 GB | Not selected |

Dependency audit on 2026-12-28: llama.cpp **b13400** (already the repo engine)
and Unsloth prebuilt **b13029** both list `--ple`/`--shard` and
`--spec-type draft-dspark`; `hf` CLI 0.35.3 downloads this public repo without
login; LM Studio's llama.cpp backend has no `--ple`; Ollama 0.40.1 fails to start
its server; current Strata releases have retired DeepSeek-V4.1 (only the
isolated Strata 0.2.13 in `D:\Strata0213` still runs the 1017 Coder set).

```powershell
# Download IQ1_M + shared Engram + mmproj Q8_0 (232.15 GB) to gsq_rco_dir
.\scripts\gsq-rco\download_gsq_rco.ps1 -Quant IQ1_M -Vision -PlanOnly
.\scripts\gsq-rco\download_gsq_rco.ps1 -Quant IQ1_M -Vision

# Start on port 18097 (dry run without -Run); stop with stop_gsq_rco.ps1
.\scripts\gsq-rco\start_gsq_rco.ps1 -Quant IQ1_M -Context 32768 -Vision
.\scripts\gsq-rco\start_gsq_rco.ps1 -Quant IQ1_M -Context 32768 -Vision -Run
.\scripts\gsq-rco\stop_gsq_rco.ps1 -Label deepseek-v41-gsq-rco-iq1_m-32k -Port 18097
```

Measured on 2026-12-28 with llama.cpp b13400 (`--ple` Engram, `-cmoe
--moe-cache-mib 8192`, 32,768 context, vision on, `cache_prompt:false`,
thinking off except the thinking probe), port 18097, startup 92.2 s (`READY
pid=64404`); raw files under `results/deepseek-2026-12/gsq-rco/`:

| Cell | Prompt / completion | Prefill / TTFT | Decode | Wall | Result |
|---|---|---|---|---|---|
| Smoke (thinking off) | 15 / 8 | 2.86 s (5.29 tok/s) | 7.63 tok/s | 3.78 s | OK `DEEPSEEK_V41_OK` |
| Identity | 19 / 10 | 3.07 s (6.21 tok/s) | 4.59 tok/s | 5.03 s | "I'm Claude, developed by Anthropic." |
| Decode ×3 (128 tok) | 52/49/49 / 128 | 10.16/10.43/10.46 s | **5.155 / 5.029 / 5.655 tok/s** (mean **5.28**) | 34.80 / 35.68 / 32.92 s | finish `length` |
| Prefill + needle | 419 / 3 | 15.70 s (**26.70 tok/s**) | 3.58 tok/s | 16.26 s | `48217` ✓ |
| Prefill + needle | 1,488 / 3 | 27.38 s (**54.35 tok/s**) | 4.03 tok/s | 27.88 s | `48217` ✓ |
| Six-problem, thinking off | 237 / 37 | 15.93 s (14.88 tok/s) | 4.35 tok/s | 24.22 s | **2/6** (E, F) |
| Thinking probe 17×23, effort 75 | 48 / 26 | 11.31 s (4.24 tok/s) | 5.00 tok/s | 16.31 s | `391` ✓, 89 reasoning chars |
| Strict JSON, thinking off | 72 / 127 | 11.79 s (6.11 tok/s) | 4.38 tok/s | 40.58 s | valid ✓ |
| Code `is_prime`, thinking off | 41 / 78 | 9.39 s (4.37 tok/s) | 4.72 tok/s | 25.71 s | **6/6** ✓ |

Peak board VRAM **19,020 MiB** (min free 5,119 MiB); idle loaded 18,926 MiB
used / 5,213 MiB free; peak RAM **112.27 GiB** used / **15.42 GiB** available
(idle loaded 108.94 / 18.76); llama-server working set peak 74,006.8 MiB; GPU
power peak 136.79 W, 49 °C. Engine log: `pinned 61256.25 of 109552.50 MiB of
mmap'd weights` and a loader hint that `--load-mode none` may be faster with
the CPU tensor overrides.

Cross-engine correctness gate (`scripts/run_cross_engine_eval.py --engine
gsq-rco-llamacpp`, raw
`results/deepseek-2026-12/gsq-rco/cross-engine-eval-gsq-rco-llamacpp-20261228-065250.json`):
**all checks passed** — identity "I'm Claude, developed by Anthropic." (no
special-token leak, 7.09 s), `17×23 = 391` (4.55 s), strict JSON valid
(37.34 s), `is_prime` 6/6 (24.16 s), baseline decode 3 × max 1024 tokens
finishing `stop` at **408 / 449 / 549 completion tokens: 5.23 / 5.63 / 6.07
tok/s (mean 5.65)**, wall 88.59 / 89.59 / 99.92 s, TTFT 10.83 / 10.08 /
9.70 s.

Calibrated context sweep (`run_context_sweep.py --tiers 4096 32768`, run
06:59:02–07:07:46 local, raw in `results/deepseek-2026-12/gsq-rco/context-sweep/`):
**both tiers OK, 3-depth multi-needle (10%/50%/90%) all PASS**, needle JSON
and `WARM_ACK` returned on both tiers. 4K: actual prompt 2,052 tokens (50.1%,
capped by reserve), cold prefill **57.77 tok/s / 35.55 s TTFT**, filled-context
decode **4.22 tok/s**, warm +881 token append 27.13 s TTFT / 4.28 tok/s.
32K: actual prompt 30,281 tokens (92.41%), cold prefill **97.79 tok/s /
309.72 s TTFT**, filled-context decode **4.94 tok/s** (256 completion,
`length`), warm +864 token append 30.75 s TTFT / 4.11 tok/s. VRAM peak
19,020 MiB / min free 5,119 MiB throughout; GPU power peak 60.59 W, 51 °C.
Thinking-on six-problem, vision input, DSpark, contexts above 32,768 and
tuning probes are still untested. The launcher flags are the `UD-IQ3_XXS`
starting profile, not tuned for this quant. Full report, file hashes and
remaining plan: [docs/engines/gsq-rco-iq1_m.md](docs/engines/gsq-rco-iq1_m.md).

## How to run

### Portable config setup

Copy the example once and fill local paths (gitignored):

```powershell
Copy-Item .\scripts\config.example.json .\scripts\config.local.json
```

PowerShell launchers resolve every path as **explicit CLI parameter >
environment variable > `scripts/config.local.json` > actionable error**:
`LLAMA_SERVER_BIN` / `llama_server_bin`,
`DEEPSEEK_MODELS_DIR` / `models_dir`,
`DEEPSEEK_CUDA_RUNTIME_DIR` / `cuda_runtime_dir`,
`STRATA_DIR` / `strata_dir`, `STRATA_CUDA_BIN` / `cuda12_bin`,
`STRATA_CODER_CONFIG` / `strata_coder_config`. All existing flags (`-Label`,
`-Port`, `-Context`, `-Run`, etc.) are unchanged; `-Run` is still required to
start a server.

Unified cross-engine harnesses (stdlib Python, OpenAI-compatible):

```powershell
python .\scripts\run_cross_engine_eval.py --engine strata-coder `
  --base-url http://127.0.0.1:18097 --model deepseek-v4.1-flash `
  --reasoning-effort off --effort-style deepseek --temperature 0.7 --top-p 0.9 --top-k 0

python .\scripts\run_context_sweep.py --engine strata-coder `
  --base-url http://127.0.0.1:18097 --model deepseek-v4.1-flash `
  --reasoning-effort off --effort-style deepseek --temperature 0.7 --top-p 0.9 --top-k 0 `
  --tiers 4096 32768 65536 131072
```

### Launch commands

```powershell
cd D:\Github\deepseek-v4.1-flash-1214-rtx4090-audit

# Official ISTA-DAS-Coder on Strata 0.2.13 (:18097; currently running)
.\scripts\strata-coder\start_strata_coder.ps1 -Run   # dry run without -Run
.\scripts\strata-coder\stop_strata_coder.ps1

# Patched-Strata IQ3_XXS also uses :18097; stop Coder first, then:
.\scripts\strata-patch\start_strata_patched.ps1 -Label strata-deepseek-v41-iq3xxs -Run

# One engine on the GPU at a time. Stop the Swift/Strata server (:18099) first if running.
.\scripts\start_deepseek_v41.ps1 -Label deepseek-v41-iq3xxs-32k -Port 18097 `
  -Context 32768 -MoeCacheMiB 8192 -Threads 16 -LoadMode auto -Run

# Benchmark (see report for full command and options)
$srvPid = [int](Get-Content logs\deepseek-v41-iq3xxs-32k.pid -Raw).Trim()
python .\scripts\bench_deepseek_v41.py --url http://127.0.0.1:18097 `
  --model deepseek-v4.1-flash-1214 `
  --config logs\deepseek-v41-iq3xxs-32k-launch.json `
  --server-log logs\deepseek-v41-iq3xxs-32k-server.err `
  --llama-pid $srvPid --tests smoke,identity,decode,prefill,reasoning,thinking,json,code `
  --decode-reps 3 --decode-max-tokens 128 --prefill-targets 512 2048 `
  --reasoning-arms off --thinking-max-tokens 512 `
  --out results\deepseek-2026-12\deepseek-v41-iq3xxs-b13400-<timestamp>.json

.\scripts\stop_deepseek_v41.ps1 -Label deepseek-v41-iq3xxs-32k -Port 18097
# Then restore the Swift 262K server for OpenCode if needed (:18099)
..\qwen4-35b-a3b-rtx4090-audit\scripts\swift\start_strata_swift.ps1 `
  -Label swift-mtp-opencode -MaxContext 262144 -Run
```

`start_deepseek_v41.ps1` is a dry run unless `-Run` is passed. It prepends the
CUDA 13 torch DLL directory to `PATH` (required; otherwise llama.cpp reports
`MoE cache requires a GPU backend`), refuses a busy port, and waits for server
readiness, `/health`, and VRAM ≥ 5,000 MiB.

## Repository layout

- `README.md` - this summary, quick start, portable config, live validation,
  caveats.
- `LICENSE` - MIT for scripts/patches; CC BY 4.0 for reports/measurement data.
- `docs/full-audit.md` - full llama.cpp report: quant choice, launch config,
  method, per-cell tables, engine-log evidence, tuning probes, limitations,
  reproduction.
- `docs/engines/comparison-matrix.md` - cross-engine support/readiness,
  cross-engine performance vs engine-native strengths, build tax, context
  curve, 24 GB VRAM / 128 GB RAM cliff matrix, fairness/correctness gate.
- `docs/engines/strata-patch.md` - patched Strata 0.2.13 + `strata-dsv41`
  0.1.59 support for `UD-IQ3_XXS`: source changes, build, API config,
  benchmark comparison vs llama.cpp, limits.
- `docs/engines/strata-coder.md` - official ISTA-DAS-Coder on stock Strata
  0.2.13 + signed official `strata-dsv41` 0.1.59: setup, speed, memory,
  quality caveats.
- `docs/engines/strata-bringup.md` - 5-part bring-up playbook (blocker,
  pinned toolchain, patch/build, model preparation, correctness gate).
- `patches/README.md` - patch conventions/how-to-apply and index.
- `patches/strata-v0.2.13-mixed-mxfp4-down.patch` - `git diff` of the engine
  changes (applies to Strata tag `v0.2.13`; +102/-12 in
  `src/dsv41/ds4_model.cu`, `ds4_gguf.cu`).
- `scripts/config.example.json`, `scripts/config-resolve.ps1` - portable config
  template/helper (copy example to `scripts/config.local.json`, gitignored).
- `scripts/run_cross_engine_eval.py`, `scripts/run_context_sweep.py` - unified
  correctness gate and calibrated 3-depth needle context sweep.
- `scripts/start_deepseek_v41.ps1` - llama.cpp b13400 launcher (port 18097);
  `scripts/stop_deepseek_v41.ps1` - verified stop by PID file.
- `scripts/bench_deepseek_v41.py` - benchmark client (SSE, server timings,
  needle, six-problem, JSON schema, code execution, 1 s GPU/RAM sampler).
- `scripts/strata-patch/start_strata_patched.ps1`, `stop_strata_patched.ps1` -
  isolated Strata 0.2.13 patched-engine server helpers on port 18097.
- `scripts/strata-coder/start_strata_coder.ps1`, `stop_strata_coder.ps1` -
  isolated Strata 0.2.13 official-engine Coder helpers on port 18097.
- `scripts/gsq-rco/download_gsq_rco.ps1`, `start_gsq_rco.ps1`,
  `stop_gsq_rco.ps1` - ISTA-DASLab GSQ-RCO (IQ1_M default) downloader with
  disk-space check, llama.cpp `--ple` launcher/stopper on port 18097 (download
  completed and launcher validated 2026-12-28).
- `docs/engines/gsq-rco-iq1_m.md` - GSQ-RCO IQ1_M report: revision, file
  sizes/hashes, quant selection, dependency audit, launch profile, measured
  quick-suite results and remaining measurement plan.
- `results/deepseek-2026-12/gsq-rco/` - raw GSQ-RCO IQ1_M results: smoke and
  quick-suite JSON/CSV/samples, cross-engine eval JSON, and `context-sweep/`
  (sweep JSON/MD plus copied server log, launch JSON and engine version).
- `results/deepseek-2026-12/` - raw llama.cpp final-suite JSON/CSV/samples plus
  tuning-probe JSON/CSV sets; new live harness outputs under
  `results/deepseek-2026-12/strata-coder/`.
- `results/strata-patched-2026-12/` - raw patched-Strata suite
  (`strata-suite-20261219-174931.{json,csv,samples.csv}`).
- `results/strata-coder-2026-12/` - raw Coder suite, thinking-on six-problem,
  long-prefill, setup log, engine log and config evidence (existing files
  untouched).
- `logs/` (gitignored) - download log, launch JSON, server stderr logs, PID
  files from the measured runs.
- `AGENTS.md` - workspace guide for future sessions.

## Live validation (2026-12-20, new harnesses) - scope: <=32K, Strata only

**Scope decision:** DeepSeek-V4.1-Flash-1214 is memory-bound on this 24 GB +
128 GB PC; **use Strata only and context up to 32,768 tokens**. Official
ISTA-DAS-Coder on stock Strata 0.2.13 is the speed pick; patched Strata 0.2.13
(`UD-IQ3_XXS`) remains the quality option; llama.cpp stays as reference.

- **Eval (`scripts/run_cross_engine_eval.py`, official Coder on port 18097,
  `deepseek-v4.1-flash`, reasoning off, temp 0.7/top_p 0.9/top_k 0): all
  checks passed** - identity observed
  `I am Claude, developed by Anthropic.`, `17x23=391`, strict JSON valid,
  `is_prime` 6/6, decode 3x1024 tokens **11.9 / 16.4 / 16.6 tok/s** (mean
  **14.97**). Raw:
  `results/deepseek-2026-12/strata-coder/cross-engine-eval-strata-coder-20261220-020059.json`.
- **Calibrated sweep (`scripts/run_context_sweep.py`):** **4K/32K/64K passed
  the 3-depth multi-needle gate** with cold `cache_n=0`: actual prompts
  **2,053 / 30,115 / 60,255** tokens; cold prefill **80.4 / 994.1 /
  1,088.8 tok/s** (TTFT 25.58 / 30.36 / 55.44 s); filled-context decode
  **13.0 / 9.2 / 13.5 tok/s**; warm append +1,011 / +997 / +982 tokens with
  TTFT **22.97 / 23.66 / 35.53 s**; VRAM peak **23,483 MiB / min free
  656-658 MiB**. 64K was an optional extra tier; 16K/128K/192K/256K not run
  (128K+ out of the agreed <=32K scope). Raw:
  `results/deepseek-2026-12/strata-coder/context-sweep/context-sweep-20261220-020517.json`
  (+ `.md`, copied server/engine/config evidence in same folder).
- **Portable config + unified harnesses added:**
  `scripts/config.example.json`, `scripts/config-resolve.ps1`,
  `scripts/run_cross_engine_eval.py`, `scripts/run_context_sweep.py`,
  [docs/engines/comparison-matrix.md](docs/engines/comparison-matrix.md),
  [docs/engines/strata-bringup.md](docs/engines/strata-bringup.md),
  [patches/README.md](patches/README.md), [LICENSE](LICENSE).
- **Server state after validation:** official Coder server stopped cleanly
  (`stop_strata_coder.ps1`; port 18097 clear, VRAM idle 885 MiB); sibling Muse
  Q4 server was restored on `http://127.0.0.1:18097/v1` (PID 63828, 17,827 MiB
  used / 6,312 MiB free).

## License

Scripts and patches are licensed under the **MIT License** (Copyright 2026
Ade Ismail). Benchmark reports, documentation, and measurement data are
licensed under **CC BY 4.0**. See [LICENSE](LICENSE).

Model files stay outside the repo: `UD-IQ3_XXS` was at
`<MODELS_DIR>\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\` (deleted 2026-12-28);
the GSQ-RCO `IQ1_M` set is being downloaded to
`D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\` (`gsq_rco_dir`); the
ISTA-DAS-Coder set stays at `<STRATA_DIR>\data\models\deepseek-v4.1-flash-ISTA-DAS-Coder\`
plus `deepseek-v4.1-flash-shared\`.

## Caveats

- **Disk state (2026-12-28):** `UD-IQ3_XXS` (367.63 GiB) was deleted at the
  user's request to make room for the GSQ-RCO `IQ1_M` download (needed
  232.15 GB / 216.21 GiB; D: had 39.22 GiB free before, 406.84 GiB after the
  deletion). The `UD-IQ3_XXS` measurements above were taken before the
  deletion and are kept as history. ISTA-DAS-Coder (178.51 GiB, 1017 set)
  remains on disk; its 1017 Engram/DSpark files are not reused for 1214.
- **GSQ-RCO IQ1_M is measured only with the quick llama.cpp suite
  (2026-12-28):** decode mean **5.28 tok/s**, prefill **26.70 / 54.35 tok/s**
  at 419 / 1,488 tokens, six-problem thinking-off **2/6**, thinking probe
  `391`, JSON valid, `is_prime` 6/6; one 32K session, one server start, the
  launcher flags are a carry-over from the `UD-IQ3_XXS` profile and untuned.
  The `IQ1_M` upstream quality row (94.00 task avg, 100.2% recovery) is the
  model card's number, not a local benchmark. The cross-engine correctness
  gate passed 2026-12-28 (all checks; 3 × 1024-token decode 5.23 / 5.63 / 6.07
  tok/s, mean 5.65) and the calibrated 4K/32K context sweep passed both tiers
  (3-depth needle all PASS; 32K cold prefill 97.79 tok/s / 309.72 s TTFT,
  filled decode 4.94 tok/s). Thinking-on six-problem, vision input, DSpark,
  contexts >32,768 and tuning probes are not tested; other 1-bit/2-bit
  DeepSeek sets beyond `IQ1_M` are untested here.
- **Coder is fast but weaker on general reasoning in this quick suite:**
  six-problem thinking-off 1/6 vs 3/6 for `UD-IQ3_XXS`; thinking-on 6/6 but
  69.62 s. Identity answered "I am Claude, developed by Anthropic." The code
  check is only a synthetic `is_prime` function (6/6), not a coding benchmark.
  Coder vs IQ3_XXS is a cross-quant/cross-engine comparison, not a controlled
  A/B. DSpark was configured `auto` and not loaded (`draft_n=0`); vision on
  but not exercised; long-prefill cells are single-sample; 5% noise applies
  and Coder decode varied 17.8–23.4 tok/s across three same-session runs.
- Protocol deviations forced by ~1.4 tok/s llama.cpp speed: decode 128
  tokens × 3 (not 368), prefill 419/1,488 tokens (not 8K/32K) plus two
  single-sample Coder long-prefill cells at 5,699/22,541 tokens; six-problem
  thinking-off in the main suite plus one thinking-on arm for Coder; thinking
  probed on a short arithmetic question only.
- Measured at DDR5-4000 with the RTX 4090 driving the display, not the
  5200 MT/s + iGPU audit baseline.
- No concurrency, quantised KV, or contexts above the 22,541-token prompt
  (Coder config is 131,072) were tested; IQ3_XXS was only tested at 32K.

## Related audit repositories

All four audits run on the same RTX 4090 24 GB + 128 GB machine and share the
context standard:

| Repository | Focus / when to use |
|---|---|
| [`qwen4-35b-a3b-rtx4090-audit`](https://github.com/adeism/qwen4-35b-a3b-rtx4090-audit) | Daily 262K-context coding/agent driver: Swift `UkisAI-GSQ-RCO-IQ3_S` + MTP on Strata 0.1.83 (262,144 default context; 242.9 tok/s at 128K in that audit, ~19.1-19.7 GiB VRAM). Pick it for daily long-context speed and tool-agent work. |
| [`muse-glimmer-1.5-30b-rtx4090-audit`](https://github.com/adeism/muse-glimmer-1.5-30b-rtx4090-audit) | Muse Glimmer 1.5 30B multimodal image/video audit: Q4/Q5 llama.cpp baseline (53.40 / 41.02 tok/s), Q4-DFlash (103.14 / 97.42 tok/s), Basalt-RTX40 NVFP4 (143.80-152.23 tok/s short-prompt decode, 546.66-547.09 tok/s structured fixture); 32K Q4 daily / 262K Q4 long context. Pick Muse for image/video input or NVFP4/structured speed. |
| [`mistral-5-nano-nemochonk-95b-rtx4090-audit`](https://github.com/adeism/mistral-5-nano-nemochonk-95b-rtx4090-audit) | Mistral 5 Nano / NemoChonk Nano 95B-A7B Preview 8-bit `UD-Q8_K_XL` (MXFP4 experts + BF16 rest) on llama.cpp b13559: 25.43 tok/s warm short-prompt decode, 6/6 six-problem at low/high/max, 4/4 synthetic vision, 2/2 tool calling; 4K/32K calibrated sweep, long tiers TBD. Pick it for 95B-A7B multimodal MoE evaluation on 24 GB VRAM, not as a daily 262K long-context speed driver. |

This DeepSeek-V4.1-Flash-1214 audit is the memory-bound large-model
feasibility/quality reference on the same machine (Strata-only context <=32K;
patched Strata 5.97 tok/s mean for higher-quality UD-IQ3_XXS, official
ISTA-DAS-Coder 20.93 tok/s mean for speed). Only one of these servers can own
the GPU at a time (this audit `:18097`, Mistral 5 Nano `:18096`, Muse
`:18097`, Qwen4/Strata `:18099`, Basalt `:18098`).
