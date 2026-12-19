# Patches — Minimal Diffs for Custom Engine Bring-Up (DeepSeek-V4.1-Flash-1214)

This directory stores minimal, auditable source diffs required to make an
engine run DeepSeek-V4.1-Flash-1214 on the RTX 4090 (`sm_89`, Ada).

## Conventions

- **Naming:** `<engine>-<short-fix>-<base-commit-short>.patch` for new patches.
  The existing Strata patch predates this convention and is kept under its
  original name (`strata-v0.2.13-mixed-mxfp4-down.patch`) to preserve history
  and existing references.
- One logical fix per patch; never include binaries, models, logs, results, or
  generated files.
- Record base tag/commit, compiler/CUDA toolchain, target architecture
  (`sm_89`), and the measured evidence proving the patch is needed.
- **Generate** from an engine checkout at the pinned base:
  `git diff > patches/<engine>-<short-fix>-<base-commit-short>.patch`
  (or `git diff <base>..HEAD > ...`).
- **Apply safely:**
  `git apply --check patches/<file>.patch` then `git apply patches/<file>.patch`.

## Patch index

| Patch file | Engine / base | Change | Measured effect | Status / notes |
|---|---|---|---|---|
| `strata-v0.2.13-mixed-mxfp4-down.patch` | `Strata` tag `v0.2.13` (commit `d2f096475817d4666c364c820b0ca830f751cfc5`), `strata-dsv41` 0.1.59 | `src/dsv41/ds4_model.cu`, `src/dsv41/ds4_gguf.cu`: +102 / -12 lines to allow low-bit gate/up (`IQ2_XXS/IQ2_XS/IQ2_S/IQ3_XXS/Q3_K`) with an **MXFP4 down** tensor on GPU and CPU lane (still requires gate == up; no MXFP4 gate/up mixed with others) | Unmodified engine rejects `UD-IQ3_XXS` with `gate / up / down of types ... (gate and up must match; MXFP4 does not mix with the others)`; after patch+rebuild decode **4.1-6.5 tok/s** (mean 5.97 vs 1.39 llama.cpp), prefill 16.5 / 43.7 tok/s @419 / @1,488, full smoke pass | **Unofficial local patch**, `sm_89` only, CUDA 12.9.86 build; current Strata 0.2.33/0.2.34 still reject DeepSeek. Details: [strata-patch.md](../docs/engines/strata-patch.md). |
| — | `llama.cpp` b13400 | No patch | — | Prebuilt upstream release; `--moe-cache-mib auto` rejected (use explicit value). |
| — | `Strata` 0.2.13 official ISTA-DAS-Coder | No patch | — | Stock `setup.py` + signed official `strata-dsv41` 0.1.59 (`build 712fec6b4`) run the official pruned Coder set. See [strata-coder.md](../docs/engines/strata-coder.md). |
