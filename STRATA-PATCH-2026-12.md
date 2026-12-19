# Patched Strata 0.2.13 on DeepSeek-V4.1-Flash-1214 `UD-IQ3_XXS` — mixed low-bit gate/up + MXFP4 down (2026-12-19)

**Result:** With a small C++/CUDA patch to Strata's DeepSeek engine
`strata-dsv41` and a local rebuild, the existing **Unsloth `UD-IQ3_XXS` 1214**
model now runs on **Strata 0.2.13** (the last Strata release that runs DeepSeek)
under the old terminal's OpenAI/Anthropic server on **port 18097**. Through that
server the model answered correctly and decoded **4.1–6.5 tok/s** on the test
suite (vs **1.32–1.44 tok/s** on llama.cpp b13400), with prefill
**16.5 tok/s @419 tokens** and **43.7 tok/s @1,488 tokens** (vs 9.61 / 16.84).
No official 2.00 bpw set or 257 GB download was needed; the 367.63 GiB
`UD-IQ3_XXS` set already on disk is used in place.

This is an **unofficial local patch**, not upstream Strata support. The current
Strata 0.2.33 (and latest 0.2.34) still refuse DeepSeek models; the patched
0.2.13 install is isolated in `D:\Strata0213` and the normal
`%LOCALAPPDATA%\Strata` 0.2.33 / Qwen4 setup was not changed.

## Why Strata rejected the model, and what was patched

Strata 0.2.13's Python setup/launcher does not know `UD-IQ3_XXS` as a
DeepSeek-V4.1 size (it only lists the official ISTA-DAS 1.75/2.00/2.25 sets,
ISTA-DAS Coder, and Unsloth's `UD-IQ1_S` / `UD-IQ1_M` / `UD-Q8_K_XL`), so
`strata launch --family deepseek41 --model-path <UD-IQ3_XXS>` refuses before
any engine work:

```text
this model type is not supported by the Strata engine (add it as a Custom model
API with llama-server instead); this is not a model size Strata knows
```

The UI/setup checks were bypassed with Strata's own packer
(`tools/dsv41/pack_gguf.py --model <UD-IQ3_XXS dir> --out D:\Strata0213\packs\ud-iq3xxs`),
which succeeded: 47,284 tensors in 7 files, 2 Engram layers × 24 hash columns,
pack metadata 4.0 MB (`ds4.txt`, `tensors.txt`, `engram.bin`, `tokenizer/`).
Running the unmodified `strata-dsv41` 0.1.59 engine on that pack then reached a
hard engine check:

```text
ds4: layers.0.ffn.experts.: gate / up / down of types IQ2_XS / IQ2_XS / MXFP4
(gate and up must match; MXFP4 does not mix with the others)
```

The tensor breakdown from the pack shows why: **30 of 40 layers** mix low-bit
gate/up with an **MXFP4 down** matrix; 10 layers are all low-bit; none are all
MXFP4.

| Layer pattern (gate / up / down) | Layers | Notes |
|---|---:|---|
| `IQ3_XXS / IQ3_XXS / MXFP4` | 10 | mixed |
| `Q3_K / Q3_K / MXFP4` | 10 | mixed |
| `IQ2_S / IQ2_S / MXFP4` | 5 | mixed |
| `IQ2_S / IQ2_S / Q3_K` | 5 | pure low-bit |
| `IQ3_XXS / IQ3_XXS / IQ3_S` | 4 | pure low-bit |
| `IQ2_XXS / IQ2_XXS / MXFP4` | 3 | mixed |
| `IQ2_XS / IQ2_XS / MXFP4` | 2 | mixed |
| `Q3_K / Q3_K / Q3_K` | 1 | pure low-bit |

The engine's MXFP4 path (`mx_experts`) only accepts all three roles MXFP4; the
general low-bit path (`ds4_iq.cu`, `DS4_IQ_SWITCH`) has kernels for
IQ2_XXS/IQ2_XS/IQ2_S/IQ3_XXS/IQ3_S/IQ4_XS/IQ1_S/IQ1_M/IQ4_NL/Q2_K…Q6_K, and
the CPU lane only supports pure low-bit or pure MXFP4 layers. No flag or config
switch changes this; it required code changes and a rebuild.

### Source changes (`patches/strata-v0.2.13-mixed-mxfp4-down.patch`)

Strata tag `v0.2.13` (commit `d2f096475817d4666c364c820b0ca830f751cfc5`),
2 files, +102 / −12 lines:

- `src/dsv41/ds4_model.cu`
  - `expert_layout_mx`: allow low-bit gate/up with `MXFP4` down (still requires
    gate == up and no MXFP4 gate/up mixed with others).
  - `lane_fmt_ok`: for a mixed layer, validate only the gate/up format with
    `iq_cpu_fmt(tg, tg, ...)` and the `E * 4` activation row budget.
  - New `cpu_experts_mixed`: gate/up through the low-bit CPU lane
    (`iq_cpu_quant` + `iq_cpu_gate_up`), down through `gg::mx_quant` +
    `gg::mx_rows` on the MXFP4 down tensor; output row base `+ r0` (same as the
    pure-MX path).
  - `cpu_experts_mx` dispatches mixed layers to `cpu_experts_mixed`.
- `src/dsv41/ds4_gguf.cu`
  - `iq_args`: accept `ia.td == kTypeMXFP4` when `ia.tg` is a supported low-bit
    type (block checks use 32 values for the MXFP4 down).
  - `moe_down`, `win_experts`: `down_mx = mx_experts || expert_type(lay, 2) ==
    kTypeMXFP4`; gate/up use the low-bit kernels, the down matrix uses the
    existing MXFP4 `DownK` kernels and `q8_quant` for `h`; mixed layers keep
    `iq_act_quant` for `x` and `iq::gate_up`.
  - `set_down`: route mixed layers through the existing MXFP4 light/tile down
    path (`iq::light_down` + `SetK` `mx_set_*`), while `set_gate_up` keeps the
    low-bit set path (now passing the relaxed `iq_args`).

A first build passed model loading but produced gibberish in `smoke.py`
(`"The capital.? the language is,..English \"1\" in("`): the new CPU mixed path
had used `c_yd + slot*E + X*Eh` as the `mx_rows` output base while passing
`r0 - X*Eh`; the existing pure-MX path uses `c_yd + slot*E + r0`. After that
one-line fix (`+ r0`) the same smoke test returned
`The capital of France is Paris.` (12 tokens) and the full suite passed.

### Build

- Environment: VS 2022 BuildTools (MSVC 19.44.35207), CMake 3.28.1, Ninja,
  **CUDA 12.9.86** (the only toolkit installed locally; the shipped 0.1.59
  engine was built with CUDA 13.0). Vendored `third_party/strata-ggml`
  (ggml 0.24.0, commit d2f0964) was used, no external llama.cpp checkout.
- Configure: `-G Ninja -DCMAKE_BUILD_TYPE=Release -DSTRATA_ENABLE_CUDA=ON
  -DSTRATA_BUILD_TESTS=OFF -DSTRATA_BUILD_DSV41=ON -DSTRATA_PORTABLE=ON
  -DSTRATA_NATIVE_EXPERTS=ON -DCMAKE_CUDA_ARCHITECTURES=89-real
  -DCMAKE_CUDA_COMPILER=<CUDA 12.9>/bin/nvcc.exe`.
- Build time: first build **5 min 33 s** (17:33:38 → 17:39:11); incremental
  rebuild after the CPU output-base fix ~1 min (17:44:45).
- Output: `D:\Strata0213\build-dsv41\strata-dsv41.exe`, 31,919,616 bytes
  (30.4 MiB), sha256
  `b03bab8c078b1b9dc0ee795e5853abcac6a914adf1d3ff0efa339bfdce0c4439`,
  `--version` → `strata-dsv41 0.1.59 build d2f096475`. Architecture 89-real
  only (RTX 4090); it will not run on sm_86/sm_120 cards.
- The isolated Strata 0.2.13 terminal (0.1.59) and the signed official engine
  package (`strata-dsv41-0.1.59-windows-x86_64-cuda-cuda13`, 403 MB) were
  installed earlier under `D:\Strata0213` with `STRATA_DATA_DIR` /
  `LOCALAPPDATA` / `APPDATA` overrides; the server config points `exe` at the
  patched build above.

### Server configuration (running on port 18097)

Config (`D:\Strata0213\strata-deepseek-v41-iq3xxs.json`, generated by
`scripts/strata-patch/start_strata_patched.ps1`):

```json
{
  "exe": "D:\\Strata0213\\build-dsv41\\strata-dsv41.exe",
  "args": ["--pack", "D:\\Strata0213\\packs\\ud-iq3xxs", "--max-context", "32768",
           "--eos", "1", "--vision", "off", "--dspark", "none", "--gpus", "0"],
  "cwd": "D:\\Strata0213\\terminal\\current",
  "tokenizer": "D:\\Strata0213\\packs\\ud-iq3xxs\\tokenizer",
  "model_name": "deepseek-v4.1-flash",
  "arch": "deepseek41",
  "log": "D:\\Strata0213\\logs\\strata-deepseek-v41-iq3xxs.log",
  "lib_dirs": ["C:\\Program Files\\NVIDIA GPU Computing Toolkit\\CUDA\\v12.9\\bin"],
  "port": 18097,
  "host": "127.0.0.1",
  "engine_ready_s": 3600
}
```

Started with:
`D:\Strata0213\terminal\current\python\python.exe serve\server.py --engine strata --config <config> --port 18097 --host 127.0.0.1`
from `D:\Strata0213\terminal\current` with the isolated environment variables.
Startup takes about **45–60 s** to `ready:` (the engine preloads 71.6 GB of RAM
store for 35.1 s, plus model init). The server exposes
`http://127.0.0.1:18097/v1` (`/v1/chat/completions`, `/v1/models`,
`/v1/messages`) and a local web page at `/`.

## Measured results — patched Strata 0.2.13 vs llama.cpp b13400

Same model files (`UD-IQ3_XXS`), same bench client
(`scripts/bench_deepseek_v41.py`), same cell definitions and sampling as the
llama.cpp suite (`results/deepseek-2026-12/deepseek-v41-iq3xxs-b13400-20261219-162917.json`).
This is a **cross-engine comparison on the same GGUF**, not a controlled A/B of
engines (Strata uses its own pack/engine cache strategy). Raw patched-Strata
JSON: `results/strata-patched-2026-12/strata-suite-20261219-174931.json`
(+ `.csv`, `-samples.csv`; suite ran 17:49:31–17:54:03).

| Cell | llama.cpp b13400 | Patched Strata 0.2.13 (`strata-dsv41` 0.1.59) | Ratio |
|---|---:|---:|---:|
| Smoke (15/8 tok, thinking off) | OK `DEEPSEEK_V41_OK`, 14.31 s | OK `DEEPSEEK_V41_OK`, **4.06 s** | 3.5× faster wall |
| Identity (19/17 tok) | "I am DeepSeek, developed by DeepSeek (深度求索).", 21.78 s | same answer, **6.20 s** | 3.5× faster wall |
| Decode run 1 (128 tok) | 1.323 tok/s, 123.73 s | **5.3 tok/s**, 33.38 s | 4.0× |
| Decode run 2 (128 tok) | 1.417 tok/s, 116.68 s | **6.5 tok/s**, 28.21 s | 4.6× |
| Decode run 3 (128 tok) | 1.443 tok/s, 115.47 s | **6.1 tok/s**, 29.78 s | 4.2× |
| Decode mean (n=3) | **1.394 tok/s** | **5.967 tok/s** | **4.3×** |
| Prefill + needle, 419 tokens | 9.614 tok/s, 45.96 s, `48217` ✓ | **16.5 tok/s**, 26.20 s, `48217` ✓ | 1.72× |
| Prefill + needle, 1,488 tokens | 16.842 tok/s, 90.28 s, `48217` ✓ | **43.7 tok/s**, 34.57 s, `48217` ✓ | 2.59× |
| Six-problem, thinking off | 3/6 (D, E, F), 37 tok, 71.18 s, decode 1.365 tok/s | 3/6 (D, E, F), 37 tok, 32.95 s, decode 3.7 tok/s | 2.2× faster wall |
| Thinking probe 17×23, effort 75 | `391` ✓, 21 tok, 59 reasoning chars, 76.54 s | `391` ✓, 20 tok, 57 reasoning chars, 17.50 s | 4.4× faster wall |
| Strict JSON, thinking off | valid, 82 tok, 93.84 s, decode 1.320 tok/s | valid, 82 tok, 29.64 s, decode 5.5 tok/s | 3.2× faster wall |
| Code `is_prime`, thinking off | 6/6, 78 tok, 81.45 s, decode 1.362 tok/s | 6/6, 101 tok, 28.80 s, decode 5.3 tok/s | 2.8× faster wall |
| Peak board VRAM | 23,167 MiB (free min 972) | 23,916 MiB (free min 223) | uses all VRAM |
| Peak RAM used / min avail | 127.7 GiB / 0.0 GiB | 119.3 GiB / 8.4 GiB | more headroom |
| GPU power peak | 119.3 W | 110.2 W | — |

Notes:
- The six-problem thinking-off answers differ between engines (Strata:
  `{"A":467,"B":5,"C":152,"D":385,"E":115,"F":89}`; llama.cpp:
  `{"A":400,"B":5,"C":779,"D":385,"E":115,"F":89}`); both score 3/6.
- The thinking probe used `chat_template_kwargs {"reasoning_effort": 75}`;
  JSON/code/smoke/identity/decode/prefill used `enable_thinking:false`.
- Strata server `timings` are reported the same way as llama.cpp's; client wall
  clock matches them.

### Engine log evidence (patched Strata server)

From `D:\Strata0213\logs\strata-deepseek-v41-iq3xxs.log`:

```text
[strata] 2026-12-19 17:47:16 engine started: D:\Strata0213\build-dsv41\strata-dsv41.exe --serve --pack D:\Strata0213\packs\ud-iq3xxs --max-context 32768 --eos 1 --vision off --dspark none --gpus 0
ds4: RAM store: 101.8 GB of RAM free after the GPU's weights: store sized 89.8 GB, not 95.8
ds4: RAM store: up to 5459 slots of 16.4 MB (89.8 GB), policy 0, 8 reader threads, unbuffered reads
ds4: RAM store: 5459 of the profile's hottest experts read in (71.6 GB) in 35.1 s
ds4: prompt path: the chunked pass from 96 tokens, windows of 16 below
ds4: CUDA0 layers [0, 39] + head: weights 8.44 GB, experts 12.67 GB (829 of 15360 in VRAM), caches 0.03 GB, 156 MiB free
ds4: 14531 routed experts on the CPU lane (212.6 GB, in place in the model's files), 24 threads
maya ds4 serve: prompt 43 tokens = 0 reused + 43 read in 10365 ms (4.1 tok/s), 22 generated in 4322 ms (5.09 tok/s); CPU lane 56.8% of the experts
```

The engine holds 8.44 GB dense weights and 12.67 GB of expert blobs in the
24 GB card (829 of 15,360 experts; each `UD-IQ3_XXS` expert blob is 16.4 MB),
89.8 GB in the RAM store (5,459 slots; 71.6 GB preloaded at start), and serves
the remaining experts in place from the NVMe GGUF files through the CPU lane.
The official 2.00 bpw set has smaller expert blobs and would fit many more in
VRAM/RAM; this run shows what the existing 3-bit `UD-IQ3_XXS` model does with
the patch.

## Limitations and caveats

- **Unofficial local patch:** only `v0.2.13` source, only the mixed
  low-bit-gate/up + MXFP4-down pattern, only tested with this one
  `UD-IQ3_XXS` pack on the RTX 4090. Other mixed combinations (MXFP4 gate/up,
  MXFP4 down with trellis gate/up, multi-GPU/NH > 1, Metal/HIP) were not
  tested. The engine's own Python `strata launch` still rejects the model by
  name; the server is started directly from the generated config/patched exe.
- **Toolchain:** built with CUDA 12.9.86 for `sm_89` only because CUDA 13.0 is
  not installed; the shipped official engine binary remains untouched in
  `D:\Strata0213\terminal\current\engine-dsv41`. CUDA 12.9 runtime DLLs
  (`lib_dirs`) are required by the patched exe.
- **Old Strata terminal:** 0.2.13 is the last release that runs DeepSeek;
  current Strata 0.2.33 (installed normally) and latest 0.2.34 still refuse
  DeepSeek. The patched install is isolated in `D:\Strata0213`; the normal
  `%LOCALAPPDATA%\Strata` 0.2.33 and Qwen4 setup are unchanged.
- **Disabled features:** `--vision off` (pack was built without the 0.9 GB
  mmproj vision tower) and `--dspark none` (the 7.43 GB DSpark drafter was not
  downloaded); single slot; 32K context only; no multi-request/parallel test.
- **Benchmark deviations** (same as the earlier llama.cpp suite): 128-token
  decode ×3 instead of 368; prefill prompts 419 and 1,488 tokens instead of
  8K/32K; six-problem thinking-off only plus a short thinking-on probe. 5%
  noise rule applies; single-run cells are indicative.
- **Power/state:** desktop idle VRAM was ~1.3–1.8 GiB during this run; Strata
  occupies the rest (223 MiB free at suite end). Swift server on `:18099` was
  stopped while the DeepSeek Strata server ran; do not run two GPU servers at
  once.

## Artifacts and reproduction

Tracked in this repo:

- `patches/strata-v0.2.13-mixed-mxfp4-down.patch` — full `git diff` (2 files,
  +102/−12) against Strata tag `v0.2.13`.
- `scripts/strata-patch/start_strata_patched.ps1` — dry-run by default;
  `-Run` generates the config, starts the isolated old terminal server on
  `:18097` and waits for `/v1/models`.
- `scripts/strata-patch/stop_strata_patched.ps1` — verifies PID/command line
  and stops the server plus its `strata-dsv41.exe` child.
- `results/strata-patched-2026-12/strata-suite-20261219-174931.{json,csv}` and
  `-samples.csv` — raw patched-Strata suite.
- `results/deepseek-2026-12/deepseek-v41-iq3xxs-b13400-20261219-162917.json` —
  llama.cpp baseline used for the comparison.

Outside the repo (not committed): `D:\Strata0213\` (~640 MB downloads,
1.5 GB build tree, 4 MB pack metadata), the patched executable
`D:\Strata0213\build-dsv41\strata-dsv41.exe`, the source clone
`D:\Strata0213\src\strata`, and the model at
`D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS`.

Reproduce:

```powershell
# build (VS 2022 BuildTools + CUDA 12.9; vendored ggml, no external llama.cpp)
git clone --depth 1 --branch v0.2.13 https://github.com/Niko1221/Strata.git D:\Strata0213\src\strata
# apply patches/strata-v0.2.13-mixed-mxfp4-down.patch (git apply)
# configure/build per the report (cmake options above), output D:\Strata0213\build-dsv41\strata-dsv41.exe
# make the pack if missing:
D:\Strata0213\terminal\current\python\python.exe D:\Strata0213\terminal\current\tools\dsv41\pack_gguf.py `
  --model D:\llm-models\DeepSeek-V4.1-Flash-1214-GGUF\UD-IQ3_XXS --out D:\Strata0213\packs\ud-iq3xxs

# start / stop the patched server (dry run first, then -Run)
.\scripts\strata-patch\start_strata_patched.ps1 -Run
$srv = Invoke-RestMethod 'http://127.0.0.1:18097/v1/models'
# benchmark
D:\Strata0213\terminal\current\python\python.exe scripts\bench_deepseek_v41.py `
  --url http://127.0.0.1:18097 --model deepseek-v4.1-flash `
  --config D:\Strata0213\strata-deepseek-v41-iq3xxs.json `
  --server-log D:\Strata0213\logs\strata-deepseek-v41-iq3xxs.log `
  --tests smoke,identity,decode,prefill,reasoning,thinking,json,code `
  --decode-reps 3 --decode-max-tokens 128 --prefill-targets 512 2048 `
  --reasoning-arms off --thinking-max-tokens 512 `
  --out results\strata-patched-2026-12\strata-suite-<timestamp>.json
.\scripts\strata-patch\stop_strata_patched.ps1
```

State at the end of this test (2026-12-19): patched Strata DeepSeek server was
left **running on `http://127.0.0.1:18097`** (PID 56116, model
`deepseek-v4.1-flash`, 32K context, VRAM ~23.9 GiB); the Swift/Qwen server on
`:18099` was stopped. Stop the patched server with
`scripts\strata-patch\stop_strata_patched.ps1` and restart Swift with
`..\qwen4-35b-a3b-rtx4090-audit\scripts\swift\start_strata_swift.ps1 -Label
swift-mtp-opencode -MaxContext 262144 -Run` when switching back.
