# Raspberry Pi 4 Rig Status (de-case)

This document captures the current working state of the BitNet Raspberry Pi 4 rig, what has been validated, and how to continue safely.

## Host and Paths

- Host: `gan12003@de-case`
- Hardware/OS: Raspberry Pi 4 class, Debian Bookworm, kernel `6.12.47+rpt-rpi-v8`
- Rig root: `~/bitnet-rig`
- BitNet repo in rig: `~/bitnet-rig/src/BitNet`
- Model used: `~/bitnet-rig/models/BitNet-b1.58-2B-4T/ggml-model-i2_s.gguf`

## Current Repo State (Pi)

In `~/bitnet-rig/src/BitNet`, the working tree includes:

- `include/gemm-config.h` (modified)
- `src/ggml-bitnet-mad.cpp` (modified)
- `utils/e2e_benchmark.py` (modified)
- `include/bitnet-lut-kernels.h` (new)
- `include/kernel_config.ini` (new)
- `3rdparty/llama.cpp` (submodule modified)

Inside submodule `3rdparty/llama.cpp`, active changes include:

- `ggml/src/CMakeLists.txt` (ARM dotprod safety logic)
- `ggml/src/ggml-cpu-impl.h` (local modifications present)

## What Was Already Implemented

Rig orchestration scripts exist and are usable:

- `~/bitnet-rig/scripts/verify-rig.sh`
- `~/bitnet-rig/scripts/smoke.sh`
- `~/bitnet-rig/scripts/benchmark.sh`
- `~/bitnet-rig/scripts/patch-disable-arm-dotprod.py`

The scripts are aligned with Pi constraints:

- Smoke and benchmark write timestamped logs to `~/bitnet-rig/logs`.
- Benchmark supports shorter repetitions (`-r`) to make Pi runs practical.
- Dotprod handling avoids known Pi 4 illegal-instruction paths.

## Validation History Summary

- Earlier logs show prior `SIGILL` behavior during smoke runs.
- Later runs succeeded after ARM dotprod-safe behavior was applied.
- Fresh validation in this session succeeded:
  - `./scripts/verify-rig.sh` -> OK
  - `BITNET_N_PRED=8 ./scripts/smoke.sh` -> OK
  - `BITNET_N_TOKEN=8 BITNET_N_PROMPT=8 BITNET_BENCH_REPEATS=1 ./scripts/benchmark.sh` -> OK
- Example short benchmark result:
  - `pp8`: ~1.49 tokens/s
  - `tg8`: ~1.47 tokens/s

## Key Commands

SSH:

```bash
ssh gan12003@de-case
```

Sanity check:

```bash
cd ~/bitnet-rig
./scripts/verify-rig.sh
```

Quick smoke:

```bash
cd ~/bitnet-rig
BITNET_THREADS=4 BITNET_N_PRED=8 ./scripts/smoke.sh
```

Quick benchmark:

```bash
cd ~/bitnet-rig
BITNET_THREADS=4 BITNET_N_TOKEN=8 BITNET_N_PROMPT=8 BITNET_BENCH_REPEATS=1 ./scripts/benchmark.sh
```

Rebuild after source changes:

```bash
cd ~/bitnet-rig/src/BitNet/build
cmake --build . -j4
```

## Next Steps

1. Freeze structured behavior in `ai_local` to deterministic/rules-first on Pi (`command_json`, `classify_intent`).
2. Keep local model usage assistive-only (`summarize`, `explain_log`, helper text) with no execution authority.
3. Defer runtime/model branch work (Gemma3 support + single reduced gate retry) to a separate follow-up branch.

## Freeze Note (2026-04)

- Final two-candidate pass is complete:
  - `xLAM-1b-fc-r.Q4_K_M.gguf`: failed reduced structured-output gate (malformed JSON).
  - `google_functiongemma-270m-it-Q4_K_M.gguf`: blocked by runtime compatibility (`unknown model architecture: gemma3`).
- Candidate search is closed for now on Pi 4.
- Product path is fallback-first for structured flows, with local LLM limited to assistive tasks.

## Notes

- This rig folder (`~/bitnet-rig`) is a workspace root, not itself a git repo.
- The actual tracked source is `~/bitnet-rig/src/BitNet`.
- `de-case` is the reachable host; `s-case` timed out from this environment.
