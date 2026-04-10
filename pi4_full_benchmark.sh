#!/usr/bin/env bash
set -euo pipefail

# Pi 4 baseline profile runner with visible progress and logs.
# Usage:
#   bash ~/Desktop/pi4_full_benchmark.sh
# Optional env overrides:
#   BITNET_RIG=~/bitnet-rig
#   MATRIX="2:64:64:3 4:64:64:3 2:256:128:3 4:256:128:3"

: "${BITNET_RIG:=$HOME/bitnet-rig}"
BITNET_SRC="$BITNET_RIG/src/BitNet"
MODEL="${BITNET_MODEL:-$BITNET_RIG/models/BitNet-b1.58-2B-4T/ggml-model-i2_s.gguf}"
BENCH_PY="$BITNET_SRC/utils/e2e_benchmark.py"
LOG_DIR="$BITNET_RIG/logs"
MATRIX="${MATRIX:-2:64:64:3 4:64:64:3 2:256:128:3 4:256:128:3}"

mkdir -p "$LOG_DIR"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
RUN_DIR="$LOG_DIR/baseline-profile-$TS"
SUMMARY_CSV="$LOG_DIR/baseline-profile-$TS.csv"
mkdir -p "$RUN_DIR"

if [[ ! -f "$BENCH_PY" ]]; then
  echo "Missing benchmark script: $BENCH_PY" >&2
  exit 1
fi
if [[ ! -f "$MODEL" ]]; then
  echo "Missing model: $MODEL" >&2
  exit 1
fi

echo "threads,n_prompt,n_token,repetitions,pp_tps,pp_std,tg_tps,tg_std,exit_code,log_file" > "$SUMMARY_CSV"

read -r -a CASES <<< "$MATRIX"
TOTAL="${#CASES[@]}"

bar() {
  local done="$1"
  local total="$2"
  local width=30
  local filled=$(( done * width / total ))
  local empty=$(( width - filled ))
  printf "["
  printf "%0.s#" $(seq 1 "$filled")
  printf "%0.s-" $(seq 1 "$empty")
  printf "] %d/%d" "$done" "$total"
}

extract_metric() {
  local kind="$1"
  local file="$2"
  # POSIX-safe extraction for busybox/mawk environments.
  grep -E "\\|[[:space:]]*${kind}[[:space:]]*\\|" "$file" | head -n 1 | \
    sed -E 's/.*\|[[:space:]]*([0-9.]+)[[:space:]]*±[[:space:]]*([0-9.]+)[[:space:]]*\|.*/\1 ± \2/'
}

echo "Starting Pi4 full baseline profile"
echo "Rig:   $BITNET_RIG"
echo "Model: $MODEL"
echo "Logs:  $RUN_DIR"
echo

idx=0
for c in "${CASES[@]}"; do
  idx=$((idx + 1))
  IFS=":" read -r THREADS NPROMPT NTOKEN REPS <<< "$c"
  CASE_ID="t${THREADS}-p${NPROMPT}-n${NTOKEN}-r${REPS}"
  LOG_FILE="$RUN_DIR/$CASE_ID.log"

  printf "\n"
  bar "$idx" "$TOTAL"
  printf "  -> case %s\n" "$CASE_ID"
  echo "Command: python3 $BENCH_PY -m $MODEL -n $NTOKEN -t $THREADS -p $NPROMPT -r $REPS"

  set +e
  python3 "$BENCH_PY" -m "$MODEL" -n "$NTOKEN" -t "$THREADS" -p "$NPROMPT" -r "$REPS" 2>&1 | tee "$LOG_FILE"
  EXIT_CODE="${PIPESTATUS[0]}"
  set -e

  PP="$(extract_metric "pp$NPROMPT" "$LOG_FILE" || true)"
  TG="$(extract_metric "tg$NTOKEN" "$LOG_FILE" || true)"

  PP_TPS=""
  PP_STD=""
  TG_TPS=""
  TG_STD=""
  if [[ -n "$PP" ]]; then
    PP_TPS="$(awk -F'±' '{gsub(/[ \t]/,"",$1); print $1}' <<< "$PP")"
    PP_STD="$(awk -F'±' '{gsub(/[ \t]/,"",$2); print $2}' <<< "$PP")"
  fi
  if [[ -n "$TG" ]]; then
    TG_TPS="$(awk -F'±' '{gsub(/[ \t]/,"",$1); print $1}' <<< "$TG")"
    TG_STD="$(awk -F'±' '{gsub(/[ \t]/,"",$2); print $2}' <<< "$TG")"
  fi

  echo "$THREADS,$NPROMPT,$NTOKEN,$REPS,$PP_TPS,$PP_STD,$TG_TPS,$TG_STD,$EXIT_CODE,$LOG_FILE" >> "$SUMMARY_CSV"
done

echo
echo "Finished baseline profile."
echo "Summary CSV: $SUMMARY_CSV"
echo "Raw logs:    $RUN_DIR"
echo
echo "Summary table:"
column -s, -t < "$SUMMARY_CSV" || cat "$SUMMARY_CSV"
