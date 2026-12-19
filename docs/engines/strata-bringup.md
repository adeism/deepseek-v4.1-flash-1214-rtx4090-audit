# Strata Bring-Up Playbook — DeepSeek-V4.1-Flash-1214 on RTX 4090 (`sm_89`)

**Status:** Two valid paths exist, both tested 2026-12-19:
- **Official ISTA-DAS-Coder (`IQ2_XXS`, pruned 192/384 experts):** stock
  Strata 0.2.13 setup + signed official `strata-dsv41` 0.1.59 engine, **no
  patch** — fastest tested path (mean 20.93 tok/s decode).
- **`UD-IQ3_XXS` (Unsloth, 394.7 GB):** **unofficial local patch**
  (`patches/strata-v0.2.13-mixed-mxfp4-down.patch`) + local rebuild of
  `strata-dsv41` 0.1.59 for mixed low-bit gate/up + MXFP4 down experts;
  slower (mean 5.97 tok/s) but passed the quick quality suite better than Coder
  thinking-off (3/6 vs 1/6).

Current Strata releases (0.2.33 / 0.2.34) still refuse DeepSeek models; the
isolated Strata 0.2.13 terminal used here lives in `<STRATA_DIR>` and does
not touch the normal 0.2.33 install. Full reports:
[comparison-matrix.md](comparison-matrix.md),
[strata-patch.md](strata-patch.md), [strata-coder.md](strata-coder.md).

## 1. Upstream Blocker

**For `UD-IQ3_XXS` on unmodified Strata 0.2.13:**

1. Setup/launcher refuses the model size:
   ```text
   this model type is not supported by the Strata engine (add it as a Custom
   model API with llama-server instead); this is not a model size Strata knows
   ```
   Worked around with Strata's own packer:
   `tools/dsv41/pack_gguf.py --model <UD-IQ3_XXS dir> --out <STRATA_DIR>\packs\ud-iq3xxs`
   (47,284 tensors in 7 files; metadata 4.0 MB).
2. Unmodified `strata-dsv41` 0.1.59 engine then rejects the pack:
   ```text
   ds4: layers.0.ffn.experts.: gate / up / down of types IQ2_XS / IQ2_XS / MXFP4
   (gate and up must match; MXFP4 does not mix with the others)
   ```
   30 of 40 layers mix low-bit gate/up with an MXFP4 down matrix (10 mixed
   IQ3_XXS/IQ3_XXS/MXFP4, 10 Q3_K/Q3_K/MXFP4, 5 IQ2_S/IQ2_S/MXFP4, 3
   IQ2_XXS/IQ2_XXS/MXFP4, 2 IQ2_XS/IQ2_XS/MXFP4); 10 layers are pure low-bit,
   none pure MXFP4. No config switch changes this; a source patch + rebuild is
   required.

**For the official ISTA-DAS-Coder set:** no blocker — stock Strata 0.2.13
setup installed the model and the signed official `strata-dsv41` 0.1.59 engine
prepared and served it; DSpark stayed unloaded (`--dspark auto`, `draft_n=0`).

**For llama.cpp b13400:** not blocked; `UD-IQ3_XXS` loads and answers, but
host-expert streaming makes it very slow (decode 1.323-1.443 tok/s); `--moe-cache-mib auto`
is rejected (pass explicit value).

## 2. Pinned Base Commit and Toolchain

| Field | Value |
|---|---|
| Strata patched IQ3_XXS | Strata tag `v0.2.13` commit `d2f096475817d4666c364c820b0ca830f751cfc5`; VS 2022 BuildTools MSVC 19.44.35207, CMake 3.28.1, Ninja, **CUDA 12.9.86**, vendored `third_party/strata-ggml` (ggml 0.24.0, commit `d2f0964`) |
| Patched engine binary | `<STRATA_DIR>\build-dsv41\strata-dsv41.exe`, 31,919,616 bytes (30.4 MiB), sha256 `b03bab8c078b1b9dc0ee795e5853abcac6a914adf1d3ff0efa339bfdce0c4439`, `--version` -> `strata-dsv41 0.1.59 build d2f096475`, architecture `89-real` only (RTX 4090) |
| Official Coder engine | Signed official `strata-dsv41` 0.1.59 build `712fec6b4`, `<STRATA_DIR>\terminal\0.1.59\engine-dsv41\0.1.59-windows-x86_64-cuda-cuda13\strata-dsv41.exe`, 96,864,256 bytes, sha256 `0bfe5db49424d345e6ff56d0f2e96b12c0db0cabe5312d6d33ed9b1f75cf7d06` |
| llama.cpp | b13400 (`1.2.0-dev`, build 13400, commit `e14727229`, Clang 22.1.8, Windows x86_64); CUDA 13 runtime DLLs from Unsloth torch package required on PATH |
| Python / runtime | Isolated Strata 0.2.13 terminal (0.1.59) in `<STRATA_DIR>` (via `STRATA_DATA_DIR`/`LOCALAPPDATA`/`APPDATA` overrides); global Strata 0.2.33 untouched |
| Model revisions | Unsloth `UD-IQ3_XXS` revision `d84dcdef7b153330554f89c54070152486b12b8f`; ISTA-DAS-Coder `0b1d5da5734d76375bdad4e72af85a420fde7af7` |
| Hardware state | RTX 4090 24 GB, i9-13900K, 128 GB DDR5-4000, display on RTX 4090, Windows 11 (see `AGENTS.md`) |

## 3. Minimal Patch and Build Commands

**Patch:** `../../patches/strata-v0.2.13-mixed-mxfp4-down.patch` (2 files,
+102/-12 lines; apply with `git apply --check` then `git apply` against Strata
`v0.2.13`).

**Build command (RTX 4090 `sm_89`; from [strata-patch.md](strata-patch.md)):**

```powershell
cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DSTRATA_ENABLE_CUDA=ON `
  -DSTRATA_BUILD_TESTS=OFF -DSTRATA_BUILD_DSV41=ON -DSTRATA_PORTABLE=ON `
  -DSTRATA_NATIVE_EXPERTS=ON -DCMAKE_CUDA_ARCHITECTURES=89-real `
  -DCMAKE_CUDA_COMPILER=<CUDA 12.9>\bin\nvcc.exe
# first build: 5 min 33 s; incremental fix rebuild: ~1 min
```

First build produced gibberish in `smoke.py` due to CPU mixed-path output base
(`+ slot*E + X*Eh` vs `+ r0`); one-line fix (`+ r0`) restored
`The capital of France is Paris.` and full suite passed. Output binary as in
Section 2 (sm_89-only).

**Official Coder helper (no patch):** `scripts/strata-coder/start_strata_coder.ps1 -Run`
/ `stop_strata_coder.ps1`; config
`<STRATA_DIR>\terminal\0.1.59\strata-deepseek-v4.1-flash-ista-das-coder.json`
(131,072 context, `--vision on`, `--dspark auto`, `--reserve-mib 900`, port
18097); startup 48.1 s.

**Patched IQ3_XXS helper:** `scripts/strata-patch/start_strata_patched.ps1
-Run` / `stop_strata_patched.ps1`; config
`<STRATA_DIR>\strata-deepseek-v41-iq3xxs.json` (32,768 context, vision off,
`--dspark none`, CUDA 12.9 bin lib_dirs, port 18097); startup 45-60 s.

**llama.cpp helper:** `scripts/start_deepseek_v41.ps1 -Run` (b13400, port
18097, `--load-mode auto`, `--moe-cache-mib 8192`, `--ubatch-size 512`,
`-cmoe`, `--cache-ram 0`); `stop_deepseek_v41.ps1` verifies PID then stops.

## 4. Model Preparation and Conversion

- **`UD-IQ3_XXS`:** 394.7 GB / 367.63 GiB in 7 shards; 233.5 GB non-Engram
  weights + 161.3 GB Q6_K Engram table (shard 7). For patched Strata, pack with
  `tools/dsv41/pack_gguf.py` (47,284 tensors; metadata 4.0 MB; original GGUFs
  referenced in place). llama.cpp uses the GGUF shards directly.
- **ISTA-DAS-Coder:** 191.67 GB / 178.51 GiB total — 5 IQ2_XXS model shards
  (67.17 GiB) + shared Engram 103.00 GiB + DSpark 7.43 GiB + mmproj 0.91 GiB;
  stock setup prepared 25,784-tensor pack in
  `<STRATA_DIR>\data\packs\deepseek-v4.1-flash-ista-das-coder` and passed
  setup smoke; DSpark was not loaded.
- **Runtime memory:** llama.cpp 8.1 GiB VRAM MoE cache + 61.0 GiB pinned RAM
  experts + 149.37 GiB unpinned mmap direct I/O; patched Strata 8.44 GB GPU
  weights + 12.67 GB experts + 89.8 GB RAM store (71.6 GB preloaded in 35.1 s);
  Coder 5.70 GB weights + 15.21 GB experts in VRAM (1,730/7,680) + 51.2 GB CPU
  lane copied into RAM in 14.7 s + 110.6 GB Engram on NVMe.

## 5. Mandatory Correctness and Context Gate Checklist

- [x] **Chat template / identity sanity:** llama.cpp observed
      `DeepSeek, developed by DeepSeek` (raw reply includes non-ASCII script);
      patched Strata same answer; Coder observed
      `I am Claude, developed by Anthropic.` (recorded, not a blocker).
- [x] **Reasoning probe `17×23 = 391`:** llama.cpp `391` at effort 75
      (59 reasoning chars); patched Strata `391` (57 chars); Coder `391`
      (61 chars, 2.04 s).
- [x] **Strict JSON + code execution:** strict 3-object array valid and
      `is_prime` 6/6 on llama.cpp, patched Strata, and official Coder.
- [x] **Six-problem suite:** thinking-off llama.cpp 3/6 (D,E,F), patched
      Strata 3/6 (D,E,F), Coder 1/6 (F only); Coder thinking-on 6/6 (69.62 s,
      1,579 completion tokens, 3,275 reasoning chars).
- [x] **Calibrated 3-depth multi-needle sweep:** live official-Coder run
      4K/32K (+optional 64K) passed 10%/50%/90% all-3; actual prompts
      2,053/30,115/60,255, cold `cache_n=0`; raw
      `results/deepseek-2026-12/strata-coder/context-sweep/context-sweep-20261220-020517.json`;
      historical single-depth `48217` checks remain in the reports. Scope
      decision: context up to 32,768, Strata only; 128K+ not run.
- [x] **VRAM/RAM logged:** peak VRAM 23,167 MiB llama / 23,916 MiB patched /
      23,680 MiB Coder; peak RAM 127.7 / 119.3 / 89.5 GiB used respectively.
- [ ] **Re-verify after any change** (context cap, KV quantization, vision,
      DSpark on, concurrency): run `run_cross_engine_eval.py` and
      `run_context_sweep.py`, save new timestamped JSON under `results/`, and
      do not overwrite old measurements.
