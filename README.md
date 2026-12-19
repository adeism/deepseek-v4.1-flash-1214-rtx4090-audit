# DeepSeek-V4.1-Flash-1214 on one RTX 4090 + 128 GB RAM — measured feasibility and quant audit

Audit of **DeepSeek-V4.1-Flash-1214** (`unsloth/DeepSeek-V4.1-Flash-1214-GGUF`,
`UD-IQ3_XXS`, 394.7 GB, 7 shards) running locally on an RTX 4090 24 GB with
128 GB DDR5 and an i9-13900K under Windows 11. Every number here was measured
on this machine unless marked upstream.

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
[STRATA-PATCH-2026-12.md](STRATA-PATCH-2026-12.md)) — still slow for long
agent runs, but usable for short chats/tests.

Full reports: [DEEPSEEK-V41-FLASH-2026-12.md](DEEPSEEK-V41-FLASH-2026-12.md)
(llama.cpp) and [STRATA-PATCH-2026-12.md](STRATA-PATCH-2026-12.md)
(patched Strata).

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
into `D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\` (367.63 GiB;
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
(RTX 4090), it runs under the isolated 0.2.13 terminal in `D:\Strata0213` and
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
[STRATA-PATCH-2026-12.md](STRATA-PATCH-2026-12.md). Start/stop helpers:
`scripts\strata-patch\start_strata_patched.ps1` (dry run; `-Run` starts) and
`scripts\strata-patch\stop_strata_patched.ps1`. Raw results:
`results/strata-patched-2026-12/`. This is an unofficial local patch on an old
Strata terminal; current Strata 0.2.33/0.2.34 still do not run DeepSeek.

## How to run

```powershell
cd D:\Github\deepseek-v4.1-flash-1214-rtx4090-audit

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

- `README.md` — this summary and quick start.
- `DEEPSEEK-V41-FLASH-2026-12.md` — full report: quant choice, launch config,
  method, per-cell tables, engine-log evidence, tuning probes, limitations,
  reproduction.
- `scripts/start_deepseek_v41.ps1` — launcher (llama.cpp b13400, port 18097).
- `scripts/stop_deepseek_v41.ps1` — verified stop by PID file.
- `scripts/bench_deepseek_v41.py` — benchmark client (SSE, server timings,
  needle, six-problem, JSON schema, code execution, 1 s GPU/RAM sampler).
- `STRATA-PATCH-2026-12.md` — patched Strata 0.2.13 support for the mixed
  low-bit + MXFP4 `UD-IQ3_XXS` pack: source changes, build, API config,
  benchmark comparison vs llama.cpp, limitations.
- `patches/strata-v0.2.13-mixed-mxfp4-down.patch` — `git diff` of the engine
  changes (applies to Strata tag `v0.2.13`).
- `scripts/strata-patch/start_strata_patched.ps1`, `stop_strata_patched.ps1` —
  isolated Strata 0.2.13 server helpers on port 18097.
- `results/deepseek-2026-12/` — raw llama.cpp final-suite JSON/CSV/samples plus
  tuning-probe JSON/CSV sets.
- `results/strata-patched-2026-12/` — raw patched-Strata suite
  (`strata-suite-20261219-174931.{json,csv,samples.csv}`).
- `logs/` (gitignored) — download log, launch JSON, server stderr logs, PID
  files from the measured runs.
- `AGENTS.md` — workspace guide for future sessions.

Model files stay outside the repo at
`D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS\`.

## Caveats

- Only `UD-IQ3_XXS` was downloaded and measured. A faster 1-bit/2-bit quant
  would need deleting the 367.63 GiB set first (D: cannot hold two) and has
  lower upstream quality; untested here.
- Protocol deviations forced by ~1.4 tok/s speed: decode 128 tokens × 3 (not
  368), prefill 419/1,488 tokens (not 8K/32K), six-problem thinking-off only,
  thinking-on probed on a short arithmetic question only.
- Measured at DDR5-4000 with the RTX 4090 driving the display, not the
  5200 MT/s + iGPU audit baseline.
- No DSpark/MTP drafter, concurrency, quantised KV, or contexts above 32K
  were tested.

## Related repositories

- Qwen4-35B-A3B audit (daily driver, Swift + MTP on Strata):
  <https://github.com/adeism/qwen4-35b-a3b-rtx4090-audit>
