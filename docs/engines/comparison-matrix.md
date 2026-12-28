# Cross-Engine Comparison Matrix — DeepSeek-V4.1-Flash-1214 on RTX 4090 (24 GB) + 128 GB RAM

This reference compares every measured engine/quant on this machine:
`llama.cpp` b13400 with Unsloth `UD-IQ3_XXS`, **patched Strata 0.2.13**
(unofficial mixed low-bit/MXFP4-down patch), and **official ISTA-DAS-Coder**
on stock Strata 0.2.13. Every number is copied from the measured reports in
this repository; upstream claims are not treated as local measurements.

Sources:

- [Full audit (llama.cpp UD-IQ3_XXS)](../full-audit.md)
- [Patched Strata 0.2.13 report](strata-patch.md)
- [Official ISTA-DAS-Coder report](strata-coder.md)
- [ISTA-DASLab GSQ-RCO IQ1_M preparation (pending, not measured)](gsq-rco-iq1_m.md)
- [Strata bring-up playbook](strata-bringup.md)
- [Patch index](../../patches/README.md)
- [README](../../README.md), [AGENTS](../../AGENTS.md)
- Raw results: `results/deepseek-2026-12/`, `results/strata-patched-2026-12/`,
  `results/strata-coder-2026-12/`
- Sibling audits on the same RTX 4090: [Qwen4-35B-A3B](https://github.com/adeism/qwen4-35b-a3b-rtx4090-audit), [Muse Glimmer 1.5 30B](https://github.com/adeism/muse-glimmer-1.5-30b-rtx4090-audit), [Mistral 5 Nano / NemoChonk 95B-A7B](https://github.com/adeism/mistral-5-nano-nemochonk-95b-rtx4090-audit)

**Recommended scope (2026-12-20):** DeepSeek-V4.1-Flash-1214 is memory-bound on this machine; **use Strata only and target context up to 32,768 tokens** (official ISTA-DAS-Coder on stock Strata 0.2.13 for speed; patched Strata 0.2.13 for the higher-quality `UD-IQ3_XXS`; llama.cpp is kept as historical reference).

---

## 1. Support and Readiness Matrix

| Dimension | `llama.cpp` b13400 | Patched `Strata` 0.2.13 (unofficial) | Official ISTA-DAS-Coder on stock `Strata` 0.2.13 |
|---|---|---|---|
| **Model support** | Unsloth `UD-IQ3_XXS` (`unsloth/DeepSeek-V4.1-Flash-1214-GGUF` rev `d84dcdef...`) loads and runs on prebuilt upstream b13400 (`1.2.0-dev`, build 13400, commit `e14727229`, Clang 22.1.8). `UD-IQ3_XXS` is 394.7 GB / 367.63 GiB (7 shards; 233.5 GB non-Engram + 161.3 GB Q6_K Engram table). | Same `UD-IQ3_XXS` model, packed with Strata's `tools/dsv41/pack_gguf.py` (47,284 tensors; 4.0 MB metadata) and served by locally patched `strata-dsv41` 0.1.59 (`build d2f096475`, `sm_89`-only) under isolated Strata 0.2.13 terminal in `<STRATA_DIR>`. **Unofficial local patch** (+102/-12 lines in `ds4_model.cu`, `ds4_gguf.cu`) adds low-bit gate/up + MXFP4 down support. | Official `ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-GGUF` rev `0b1d5da...`, `IQ2_XXS`, pruned to 192 of 384 experts/layer, 191.67 GB / 178.51 GiB (5 shards 67.17 GiB + Engram 103.00 GiB + DSpark 7.43 GiB + mmproj 0.91 GiB). Installed by stock Strata 0.2.13 setup; signed official `strata-dsv41` 0.1.59 engine (`build 712fec6b4`), **no patch**. Pack: `<STRATA_DIR>\data\packs\deepseek-v4.1-flash-ista-das-coder` (25,784 tensors). |
| **Quant/quality trade** | `UD-IQ3_XXS`: upstream top-1 95.98% / KLD 0.0200 (Unsloth; not re-verified). Six-problem thinking-off **3/6** (D, E, F wrong), thinking-on not run; JSON valid, `is_prime` 6/6, thinking `391`. | Same weights as llama.cpp column; six-problem thinking-off **3/6** (D, E, F), JSON valid, `is_prime` 6/6, thinking `391`; no thinking-on test. | `IQ2_XXS` pruned Coder: six-problem thinking-off **1/6** (F only), thinking-on **6/6** (69.62 s, 1,579 completion tokens, 3,275 reasoning chars); JSON valid, `is_prime` 6/6, thinking `391`. Cross-quant/cross-engine comparison, not controlled A/B. |
| **Vision (`mmproj`) & video** | `/props modalities.vision=false`; text-only tested. | `--vision off`; text-only. | Config `--vision on` with 0.91 GiB mmproj; **not exercised** in benchmark; video not tested. |
| **Speculative decoding / DSpark** | No DSpark tested; MTP? not used in final config. | `--dspark none`; no drafter. | `--dspark auto` in config, but engine left DSpark unloaded (`draft_n=0` in all runs); DSpark not tested. |
| **Max tested context** | Configured `--ctx-size 32768`; actual prompts tested 419 / 1,488 tokens (long context not feasible: 1.39 tok/s decode). | Configured `--max-context 32768`; actual prompts tested 419 / 1,488 tokens. | Configured `--max-context 131072`; actual prompts tested 419 / 1,488 / 5,699 / 22,541 tokens; no >22,541-token prompt tested, no 64K/128K actual prompt, 256K not tested (config is 131,072). |
| **Setup effort / prerequisites** | Prebuilt llama.cpp b13400; must prepend CUDA 13 runtime DLLs from Unsloth torch `lib` to PATH or server fails with `MoE cache requires a GPU backend`; `--moe-cache-mib auto` rejected (pass explicit value); flags `--load-mode auto --lazy-mode on -ot per_layer_token_embd.weight=CPU -cmoe --moe-cache-mib 8192 --parallel 1 --cache-ram 0`. ~16-30 s load. | High: apply patch, rebuild engine with VS 2022 BuildTools MSVC 19.44.35207, CMake 3.28.1, Ninja, CUDA 12.9.86 for `sm_89` (5 min 33 s first build + ~1 min fix); isolate Strata 0.2.13 terminal + CUDA 12.9 lib path; startup 45-60 s. Current Strata 0.2.33/0.2.34 still refuse DeepSeek. | Low: stock 0.2.13 setup + signed official engine, no patch; startup 48.1 s; server exposes OpenAI/Anthropic API on port 18097; needs ~89.5 GiB RAM peak, 23,680 MiB VRAM; uses isolated 0.2.13 terminal. |

---

## 2. Controlled vs Engine-Native Performance Matrix

### 2.1 What is actually controlled here

There is **no single-variable controlled engine A/B** in this repository.
The same `UD-IQ3_XXS` weights are compared across llama.cpp and patched Strata
(same model/prompt/suite, different engine, pack/container, CUDA runtime and
execution path — cross-engine, not one-variable). Patched Strata vs official
Coder changes both engine build and quant/model (different model set), so it is
**cross-quant/cross-engine indicative**. Noise rule: differences below 5% are
noise; several cells are single-sample at ~1-6 tok/s.

| Metric | `llama.cpp` b13400 `UD-IQ3_XXS` | Patched Strata 0.2.13 `UD-IQ3_XXS` | Official ISTA-DAS-Coder Strata 0.2.13 |
|---|---:|---:|---:|
| Decode 128 tok × 3 (tok/s) | **1.323 / 1.417 / 1.443** (mean **1.394**) | **5.3 / 6.5 / 6.1** (mean **5.97**) | **17.8 / 21.6 / 23.4** (mean **20.93**) |
| Prefill + needle @419 tokens | 9.614 tok/s (43.58 s), `48217` ✓ | 16.5 tok/s (26.20 s), `48217` ✓ | **92.9 tok/s** (4.52 s), `48217` ✓ |
| Prefill + needle @1,488 tokens | 16.842 tok/s (88.36 s), `48217` ✓ | 43.7 tok/s (34.57 s), `48217` ✓ | **289.4 tok/s** (5.15 s), `48217` ✓ |
| Long prefill + needle | not run | not run | **780.0 tok/s @5,699** (7.32 s); **1,605.1 tok/s @22,541** (14.11 s), `48217` ✓ |
| Six-problem, thinking off | 3/6 (D, E, F) | 3/6 (D, E, F) | 1/6 (F only) |
| Six-problem, thinking on | not run | not run | **6/6** (69.62 s, 1,579 completion tokens) |
| Thinking probe 17×23 (effort 75) | `391` ✓ (59 reasoning chars) | `391` ✓ (57 chars) | `391` ✓ (61 chars, 2.04 s) |
| Strict JSON / `is_prime` | valid / 6/6 | valid / 6/6 | valid / 6/6 |
| Peak board VRAM (min free) | 23,167 MiB (972 MiB) | 23,916 MiB (223 MiB) | **23,680 MiB (459 MiB)** |
| Peak RAM used (min available) | 127.7 GiB (0.0 GiB) | 119.3 GiB (8.4 GiB) | **89.5 GiB (38.2 GiB)** |
| GPU power peak | 119.3 W | 110.2 W | 447.2 W (long prefill) |
| Identity observed | "DeepSeek, developed by DeepSeek" (raw reply has non-ASCII script) | same answer | "I am Claude, developed by Anthropic." |

**Non-identical variables:** model weights/quant (llama/patched share
`UD-IQ3_XXS`; Coder uses pruned `IQ2_XXS` with 192/384 experts), engine and
kernel path (llama.cpp prebuilt vs patched Strata CUDA 12.9 `sm_89` build vs
signed official Strata 0.1.59), storage placement (llama.cpp 8.1 GiB VRAM MoE
cache + 61.0 GiB pinned RAM experts + 149.37 GiB unpinned mmap direct I/O;
patched Strata 8.44 GB GPU weights + 12.67 GB experts + 89.8 GB RAM store;
Coder 5.70 GB weights + 15.21 GB experts in VRAM (1,730/7,680) + 51.2 GB CPU
lane RAM + 110.6 GB Engram on NVMe), context caps (32K vs 32K vs 131K), and
vision/dspark settings.

### 2.2 Engine-native advantage

| Engine / config | Native strengths (measured) | Limitations observed |
|---|---|---|
| **llama.cpp b13400 + `UD-IQ3_XXS`** | Zero build tax; full model runs on 24 GB VRAM + 128 GB RAM; smoke/identity/JSON/`is_prime` 6/6/thinking `391` pass; quality-leaning `UD-IQ3_XXS` (six-problem 3/6 thinking-off vs Coder 1/6). | Decode **1.39 tok/s**, prefill **9.6 / 16.8 tok/s** @419/1,488; thinking probe peaked RAM **127.7 GiB used / 0.0 GiB avail** (near-OOM); `--load-mode auto` uses pageable expert memory (mmap decode 0.810 vs auto 1.325 tok/s); `--moe-cache-mib auto` rejected; CUDA 13 runtime PATH required. |
| **Patched Strata 0.2.13 + `UD-IQ3_XXS`** | **4.3× mean decode** vs llama.cpp (5.97 vs 1.39 tok/s), prefill **1.72× / 2.59×** @419/1,488, same quality (3/6, JSON, code 6/6, `391`), lower RAM peak (119.3 vs 127.7 GiB); official/unofficial patch is small (2 source files, +102/-12) and reproducible. | Unofficial patch, isolated old terminal, `sm_89`-only binary, CUDA 12.9 build; decode still only ~6 tok/s; VRAM nearly full (223 MiB free peak), startup 45-60 s, 89.8 GB RAM store preload; no thinking-on / long-context / vision / DSpark tests; current Strata 0.2.33/0.2.34 unsupported. |
| **Official ISTA-DAS-Coder on stock Strata 0.2.13** | **20.93 tok/s mean decode** (15× llama.cpp, 3.5× patched), prefill **92.9 / 289.4 / 780.0 / 1,605.1 tok/s** @419 / 1,488 / 5,699 / 22,541; lowest RAM peak **89.5 GiB** (38.2 GiB avail); stock setup, signed engine, 48.1 s startup; thinking-on six-problem **6/6**. | Pruned Coder `IQ2_XXS` quality weaker in quick suite: six-problem thinking-off **1/6** vs 3/6; identity replies "I am Claude, developed by Anthropic."; vision enabled but untested; DSpark unloaded (`draft_n=0`); cross-quant not controlled A/B; decode still slow for long agents; no >22,541-token prompt tested. |

### 2.3 Build tax vs gain

| Engine | Build tax | Gain | Verdict |
|---|---|---|---|
| **llama.cpp b13400** | Zero build (prebuilt), but slow host-expert streaming and near-OOM RAM at thinking probe | Only baseline for `UD-IQ3_XXS`; **not interactive** at 1.39 tok/s | Feasibility/quality reference only |
| **Patched Strata 0.2.13 (IQ3_XXS)** | **High** — local C++/CUDA patch + 5.5 min rebuild + isolated 0.2.13 terminal + `sm_89` only; unofficial | **4.3×** decode and **1.7-2.6×** prefill vs llama.cpp at same `UD-IQ3_XXS`, same quick quality | Worth it only if you specifically need the higher-quality `UD-IQ3_XXS` quant; not for general speed |
| **Official ISTA-DAS-Coder Strata** | **Low** — stock setup + signed official engine, no patch, but different pruned `IQ2_XXS` model | **15×** decode and **9.7-17.2×** prefill vs llama.cpp; 6/6 thinking-on; lowest RAM | **Best usable preset on this machine for interactive speed**, with quality/identity caveats |

---

## 3. Cross-Engine Context Curve Comparison (4K -> 256K)

Only short prompts were tested in the existing DeepSeek reports (the model is
memory-bound; llama.cpp decode 1.39 tok/s). Historical rows below show actual
prompt tokens from the reports; standardized calibrated sweeps at 4K-128K for
the official Coder config (max-context 131,072) are recorded below when run,
with remaining cells marked `TBD (Calibrated Sweep Pending)`.

| Context Tier | Target Fill (90-95%) | Engine / Config | Actual Prompt Tokens | Cold Prefill (tok/s & TTFT) | Filled-Context Decode (tok/s) | Warm Prefix + 1K Append (TTFT) | VRAM Peak / Free | Effective Context (3-Depth 10%/50%/90% & Multi-Needle) |
|---|---|---|---|---|---|---|---|---|
| <1K | historical single-needle @419 | `llama.cpp` b13400 `UD-IQ3_XXS` | 419 | 9.614 tok/s, 43.58 s | 0.842 (3 completion tokens; short cell) | N/A | 23,163 MiB | single needle `48217` ✓ |
| <2K | historical single-needle @1,488 | `llama.cpp` b13400 `UD-IQ3_XXS` | 1,488 | 16.842 tok/s, 88.36 s | 1.044 (3 completion tokens) | N/A | 23,167 MiB | single needle `48217` ✓ |
| <1K | historical single-needle @419 | Patched Strata 0.2.13 `UD-IQ3_XXS` | 419 | 16.5 tok/s, 26.20 s | not reported | N/A | 23,916 MiB peak (whole suite) | single needle `48217` ✓ |
| <2K | historical single-needle @1,488 | Patched Strata 0.2.13 `UD-IQ3_XXS` | 1,488 | 43.7 tok/s, 34.57 s | not reported | N/A | 23,916 MiB peak | single needle `48217` ✓ |
| <1K | historical single-needle @419 | Official Coder Strata 0.2.13 | 419 | 92.9 tok/s, 4.52 s | 41.4 (3 completion tokens) | N/A | 23,680 MiB peak | single needle `48217` ✓ |
| <2K | historical single-needle @1,488 | Official Coder Strata 0.2.13 | 1,488 | 289.4 tok/s, 5.15 s | 31.6 (3 completion tokens) | N/A | 23,680 MiB peak | single needle `48217` ✓ |
| ~6K | historical long prefill | Official Coder Strata 0.2.13 | 5,699 | 780.0 tok/s, 7.32 s | 48.9 (3 completion tokens) | N/A | 23,680 MiB peak | single needle `48217` ✓ |
| ~22K | historical long prefill | Official Coder Strata 0.2.13 | 22,541 | 1,605.1 tok/s, 14.11 s | 40.6 (3 completion tokens) | N/A | 23,680 MiB peak | single needle `48217` ✓ |
| 64K / 128K / 256K | — | all engines | 0 actual (not tested) | TBD (Calibrated Sweep Pending) | TBD | TBD | TBD | TBD |

### Calibrated sweep rows (`scripts/run_context_sweep.py`, live 2026-12-20)

**Scope decision (2026-12-20):** DeepSeek-V4.1-Flash-1214 on this 24 GB + 128 GB machine is memory-bound; the repository target is **context up to 32,768 tokens and Strata only** (official ISTA-DAS-Coder on stock Strata 0.2.13 is the fast pick; patched Strata 0.2.13 remains the quality option for `UD-IQ3_XXS`; llama.cpp data is kept as historical/reference). Live official-Coder sweep ran 4K/32K plus an optional 64K tier; 16K/128K/192K/256K were not run (128K+ out of the agreed scope; the Coder config cap is 131,072).

Live eval (`results/deepseek-2026-12/strata-coder/cross-engine-eval-strata-coder-20261220-020059.json`): all checks passed - identity observed `I am Claude, developed by Anthropic.`, `17x23=391`, strict JSON, `is_prime` 6/6, decode 3x1024 tokens **11.9 / 16.4 / 16.6 tok/s** (mean 14.97), reasoning off, temp 0.7/top_p 0.9/top_k 0.

| Context Tier | Target Fill (90-95%) | Engine / Config | Actual Prompt Tokens | Cold Prefill (tok/s & TTFT) | Filled-Context Decode (tok/s) | Warm Prefix + 1K Append (TTFT) | VRAM Peak / Free | Effective Context (3-Depth 10%/50%/90% & Multi-Needle) |
|---|---|---|---:|---|---|---|---|---|
| **4K** | 50.12% calibrated (`usage_fallback`, 2 attempts) | Official Coder Strata 0.2.13 | 2,053 | 80.4 tok/s, 25.58 s | 13.0 tok/s (58 completion, `stop`) | 22.97 s TTFT (+1011 tok), 11.1 tok/s | 23,483 / 656 MiB | 10%=PASS / 50%=PASS / 90%=PASS / all3=PASS |
| **32K** | 91.90% calibrated (`usage_fallback`, 2 attempts) | Official Coder Strata 0.2.13 | 30,115 | 994.1 tok/s, 30.36 s | 9.2 tok/s (256 completion, `length`) | 23.66 s TTFT (+997 tok), 11.3 tok/s | 23,483 / 656 MiB | 10%=PASS / 50%=PASS / 90%=PASS / all3=PASS |
| **64K** | 91.94% calibrated (`usage_fallback`, 2 attempts) | Official Coder Strata 0.2.13 | 60,255 | 1,088.8 tok/s, 55.44 s | 13.5 tok/s (58 completion, `stop`) | 35.53 s TTFT (+982 tok), 11.1 tok/s | 23,481 / 658 MiB | 10%=PASS / 50%=PASS / 90%=PASS / all3=PASS |
| **16K** | Out of scope (target <=32K) | Official Coder Strata 0.2.13 | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) |
| **128K** | Out of scope (target <=32K) | Official Coder Strata 0.2.13 | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) |
| **192K/256K** | Out of scope (target <=32K) | Official Coder Strata 0.2.13 | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) | TBD (Not Run) |

**Live sweep observations (official Coder, 131,072 configured cap):**

- 4K/32K/64K passed the 3-depth multi-needle gate (10%/50%/90%) with cold `cache_n=0`; actual prompts **2,053 / 30,115 / 60,255** tokens; 4K was reserve-clipped to 50.12% fill, 32K/64K at 91.90% / 91.94%.
- Cold prefill **80.4 / 994.1 / 1,088.8 tok/s** (TTFT 25.58 / 30.36 / 55.44 s); filled-context decode **13.0 / 9.2 / 13.5 tok/s**; warm append +1,011 / +997 / +982 tokens with TTFT **22.97 / 23.66 / 35.53 s** (warm cache_n 1,571 / 29,633 / 59,773 tokens).
- Set 0.7 temp/top_p 0.9/top_k 0, reasoning off, unique nonce per attempt; VRAM peak 23,483 MiB / min free 656-658 MiB (near ceiling). Raw: `results/deepseek-2026-12/strata-coder/context-sweep/context-sweep-20261220-020517.json` + `.md`, plus copied server/engine/config evidence in `results/deepseek-2026-12/strata-coder/`.

**Exact command used:**

```powershell
python scripts/run_context_sweep.py --engine strata-coder `
  --base-url http://127.0.0.1:18097 --model deepseek-v4.1-flash `
  --reasoning-effort off --effort-style deepseek --temperature 0.7 --top-p 0.9 --top-k 0 `
  --tiers 4096 32768 65536 131072 --out-dir results/deepseek-2026-12/strata-coder/context-sweep
```

The 128K tier was started separately and intentionally stopped once the scope decision (<=32K, Strata only) was confirmed; the 4K/32K/64K JSON remains the live evidence. 192K/256K are outside the Coder 131,072 config and the agreed target.
---

## 4. 24 GB VRAM / 128 GB RAM Cliff Probe Matrix

| Area | Measured fact / cliff | Status |
|---|---|---|
| Quant memory envelope | `UD-IQ3_XXS` 394.7 GB on disk but loadable on 24 GB VRAM + 128 GB RAM via expert streaming/cache; upstream docs RAM+VRAM ~92 GB; measured peaks: 127.7 GiB (llama thinking), 119.3 GiB (patched), 89.5 GiB (Coder). Higher quant sets `UD-IQ3_S` (~128 GB), `UD-Q3_K_XL` (491.2 GB) rejected/unfit. | Measured |
| llama.cpp load-mode cliff | Explicit `--load-mode mmap` 0.810 tok/s (64 tok) vs `auto` 1.325 tok/s; auto lets CUDA/Windows pin up to 60,952.5 MiB host experts; RAM used 53.3 GiB (mmap) vs 100.5 GiB (auto). `--load-mode auto` still logs `(load_mode = mmap)` but uses pinning. | Measured |
| llama.cpp MoE cache / ubatch tuning | `auto` + moe 6,144 MiB + ubatch 1024: decode 1.068 tok/s, prefill 9.664 tok/s @419, VRAM 19,137 MiB / 5,002 free; lower cache hurt decode. Chosen auto + 8,192 MiB + ubatch 512. `--moe-cache-mib auto` rejected by b13400. | Measured |
| llama.cpp CUDA runtime | Missing CUDA 13 DLL dir on PATH causes `MoE cache requires a GPU backend` (no CUDA backend); prepend torch `lib` directory. | Measured |
| Patched Strata memory | Peak VRAM 23,916 MiB / 223 MiB free; RAM 119.3 GiB used / 8.4 GiB avail; engine 8.44 GB GPU weights + 12.67 GB experts + 89.8 GB RAM store (71.6 GB preloaded 35.1 s); 14,531 CPU-lane experts. | Measured |
| Official Coder memory | Peak VRAM 23,680 MiB / 459 MiB free; RAM 89.5 GiB / 38.2 GiB avail; 1,730/7,680 experts in VRAM 15.21 GB + dense 5.70 GB; 5,950 CPU-lane experts copied 51.2 GB RAM in 14.7 s; 110.6 GB Engram on NVMe; 4,096-token chunks. | Measured |
| 128K configured context | Coder config allows 131,072; no actual prompt beyond 22,541 tested; patched/llama config 32,768. | Calibrated sweep pending |
| Vision / DSpark / concurrency | Coder vision on but unexercised; DSpark `auto` left unloaded (`draft_n=0`); patched/llama vision off; single-slot tested only. | `TBD (Pending Run)` |
| KV quantization / 256K | No quantized KV or >22,541-token prompt tested; 256K needs different config/hardware envelope. | `TBD (Pending Run)` |

---

## 5. Fair Comparison & Correctness Gate Rules

- **One server at a time** on the RTX 4090; stop Swift/Muse/other servers first, wait for port 18097 free and idle VRAM (<2 GiB desktop).
- **Pin provenance:** engine binary version/build/commit and patch file; model revision, quant, shard hashes; runtime PATH/DLL dir; sampling/temperature/top_p/top_k/seed; max context, actual prompt/completion tokens; think on/off and effort; DSpark/MTP state; GPU/RAM samples.
- **Never blur** allocated context vs actual prompt tokens, or short-answer cell decode vs filled-context decode. Existing DeepSeek cells used short prompts (419-22,541 tokens); long prompts at 64K/128K are pending.
- **Benchmark cells:** unique nonce, `cache_prompt:false` / `0 reused`, explicit sampling, SSE/client wall clock, server timings + logs, 5% noise threshold, single-sample cells labelled; save raw JSON/CSV under `results/` (new timestamped files; never overwrite existing results).
- **Mandatory correctness gate** for any new quant/engine/config (`scripts/run_cross_engine_eval.py` + `scripts/run_context_sweep.py`):
  - chat-template/identity sanity (record observed reply; identity can be Claude/DeepSeek — not a pass/fail requirement beyond no template leak)
  - `17×23 = 391` reasoning probe
  - strict JSON 3-object schema validation
  - `is_prime` Python code generation + 6-case local execution
  - baseline 3-run decode timing
  - 3-depth multi-needle (10%/50%/90%) calibrated context sweep + filled-context decode + warm prefix append
  - six-problem suite thinking off/on (`scripts/bench_deepseek_v41.py` or existing clients)
  - VRAM/RAM peak/min-free evidence and raw logs.
- **Report honestly:** note unofficial patch vs signed official; note pruned Coder quality caveats and identity; never compare patched/official Coder as controlled A/B without labelling quant/model differences.

---

## 6. New Arm — ISTA-DASLab GSQ-RCO IQ1_M on llama.cpp (measured 2026-12-28, quick suite)

**Status: measured with the llama.cpp quick suite; cross-engine correctness
gate passed 2026-12-28; calibrated 4K/32K context sweep passed both tiers
(3-depth multi-needle all PASS).** Kept separate from the tables above:
different quant and memory layout, not a controlled A/B. Raw:
`results/deepseek-2026-12/gsq-rco/`.

| Dimension | `llama.cpp` b13400 + ISTA-DASLab GSQ-RCO `IQ1_M` |
|---|---|
| **Model** | `ISTA-DASLab/DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF`, revision `02631ea947c2548e52b520d72a8fe63d43804bf5`. `IQ1_M` 1.75 bpw: 5 backbone shards 121.04 GB (112.72 GiB) + shared `Engram-IQ4_NL` 110.60 GB (103.00 GiB, `--ple`) + mmproj Q8_0 0.52 GB = 232.15 GB / 216.21 GiB. Downloaded and size-verified 2026-12-28; `D:\llm-models\DeepSeek-V4.1-Flash-1214-GSQ-RCO-GGUF\`. |
| **Upstream quality (model card, not local)** | Task avg 94.00 / recovery 100.2% of base (AIME25 99.17, GPQA-D 91.58, LCB v6 91.24). `IQ1_S` 92.81 / 98.9%; `IQ2_XXS` 93.52 / 99.7%. Upstream ran with BF16 Engram; not re-verified here. |
| **Measured speed (2026-12-28, 32K, vision on, b13400)** | Decode 128 tok ×3: **5.155 / 5.029 / 5.655 tok/s** (mean **5.28**); prefill **26.70 tok/s @419** (15.70 s TTFT) and **54.35 tok/s @1,488** (27.38 s TTFT), both needle `48217` ✓; startup 92.2 s. |
| **Measured quality (quick suite)** | Smoke `DEEPSEEK_V41_OK`; identity "I'm Claude, developed by Anthropic."; six-problem thinking-off **2/6** (`{A:466,B:6,C:223,D:100,E:115,F:89}`); thinking probe 17×23 effort 75 `391` ✓ (89 reasoning chars, 16.31 s); strict JSON valid; `is_prime` 6/6. |
| **Correctness gate (cross-engine eval, 2026-12-28)** | All checks passed: identity passed (no special-token leak, 7.09 s), `17×23 = 391` (4.55 s), strict JSON valid (37.34 s), `is_prime` 6/6 (24.16 s), baseline decode 3 × max 1024 tokens finish `stop` at 408 / 449 / 549 completion tokens: **5.23 / 5.63 / 6.07 tok/s (mean 5.65)**, wall 88.59 / 89.59 / 99.92 s, TTFT 10.83 / 10.08 / 9.70 s. Raw `cross-engine-eval-gsq-rco-llamacpp-20261228-065250.json`. |
| **Measured memory** | Peak VRAM **19,020 MiB** / min free 5,119 MiB; idle loaded 18,926 / 5,213. Peak RAM **112.27 GiB** used / min **15.42 GiB** available; idle loaded 108.94 / 18.76; llama WS peak 74,006.8 MiB. GPU power peak 136.79 W, 49 °C. Log: `pinned 61256.25 of 109552.50 MiB of mmap'd weights`; loader hints `--load-mode none`. |
| **Engine / helpers** | llama.cpp b13400 (`C:\Users\MSI\qwen4-a3b-bench\llama-b13400\llama-server.exe`, `--ple`/`--shard`) via `scripts/gsq-rco/start_gsq_rco.ps1`; flags carried over from the `UD-IQ3_XXS` profile (untuned). Port 18097, PID 64404 left running 2026-12-28. |
| **Historical note** | `UD-IQ3_XXS` deleted 2026-12-28 to free disk space (D: 39.22 → 406.84 GiB free; 190.63 GiB after the GSQ-RCO download); its measured rows above remain the historical record. ISTA-DAS-Coder (1017 set) untouched; 1017 Engram not used for 1214. |
| **Context curve (calibrated sweep, 2026-12-28)** | **4K tier** (actual prompt 2,052 tokens, 50.1% capped by reserve): cold prefill **57.77 tok/s / 35.55 s TTFT**, filled-context decode **4.22 tok/s**, warm +881 token append 27.13 s TTFT / 4.28 tok/s, 10%/50%/90% needle PASS. **32K tier** (actual prompt 30,281 tokens, 92.41%): cold prefill **97.79 tok/s / 309.72 s TTFT**, filled-context decode **4.94 tok/s** (256 completion, `length`), warm +864 token append 30.75 s TTFT / 4.11 tok/s, 10%/50%/90% needle PASS. VRAM 19,020 / 5,119 MiB throughout; GPU power peak 60.59 W, 51 °C; sweep duration 523.9 s. Raw `context-sweep/context-sweep-20261228-065902.json`. |
| **Pending** | Thinking-on six-problem, vision input, DSpark, contexts >32,768, quantised KV, tuning probes (`--load-mode none`, MoE cache, ubatch). |
