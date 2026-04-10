#!/usr/bin/env bash
set -euo pipefail

XLAM_DIR="$HOME/bitnet-rig/models/candidates/xlam1b_fc_r"
FG_DIR="$HOME/bitnet-rig/models/candidates/functiongemma270m"
CLI="$HOME/bitnet-rig/src/BitNet/build/bin/llama-cli"
RUNNER="$HOME/deCase/scripts/run_ai_local_tokenizer_acceptance.py"
SCORER="$HOME/deCase/scripts/score_ai_local_tokenizer_acceptance.py"

download_xlam() {
  mkdir -p "$XLAM_DIR"
  python3 -u -c "
from huggingface_hub import hf_hub_download
import os
p = hf_hub_download(
    repo_id='Salesforce/xLAM-1b-fc-r-gguf',
    filename='xLAM-1b-fc-r.Q4_K_M.gguf',
    local_dir=os.path.expanduser('$XLAM_DIR'),
)
print('DOWNLOADED', p)
"
}

run_xlam_accept() {
  mkdir -p "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_xlam1b_fc_r"
  python3 -u "$RUNNER" \
    --cli "$CLI" \
    --model "$XLAM_DIR/xLAM-1b-fc-r.Q4_K_M.gguf" \
    --threads 4 --ctx 2048 --n-predict 32 --temp 0.1 --top-p 0.9 --seed 7 \
    --limit-command 5 --limit-classify 5 --limit-stop 0 \
    --output-dir "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_xlam1b_fc_r"
}

download_fg() {
  mkdir -p "$FG_DIR"
  python3 -u -c "
from huggingface_hub import hf_hub_download
import os
p = hf_hub_download(
    repo_id='bartowski/google_functiongemma-270m-it-GGUF',
    filename='google_functiongemma-270m-it-Q4_K_M.gguf',
    local_dir=os.path.expanduser('$FG_DIR'),
)
print('DOWNLOADED', p)
"
}

run_fg_accept() {
  mkdir -p "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_functiongemma270m"
  python3 -u "$RUNNER" \
    --cli "$CLI" \
    --model "$FG_DIR/google_functiongemma-270m-it-Q4_K_M.gguf" \
    --threads 4 --ctx 2048 --n-predict 32 --temp 0.1 --top-p 0.9 --seed 7 \
    --limit-command 5 --limit-classify 5 --limit-stop 0 \
    --output-dir "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_functiongemma270m"
}

score_one() {
  local raw="$1"
  if [[ -f "$raw" ]]; then
    python3 -u "$SCORER" "$raw"
  else
    echo "MISSING $raw" >&2
    return 1
  fi
}

case "${1:-all}" in
  xlam-download) download_xlam ;;
  xlam-run) run_xlam_accept ;;
  xlam-score) score_one "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_xlam1b_fc_r/raw_runs.json" ;;
  fg-download) download_fg ;;
  fg-run) run_fg_accept ;;
  fg-score) score_one "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_functiongemma270m/raw_runs.json" ;;
  all)
    download_xlam
    run_xlam_accept
    score_one "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_xlam1b_fc_r/raw_runs.json" || true
    download_fg
    run_fg_accept
    score_one "$HOME/bitnet-rig/logs/tokenizer_acceptance_smoke/run_candidate_functiongemma270m/raw_runs.json" || true
    ;;
  *)
    echo "usage: $0 {all|xlam-download|xlam-run|xlam-score|fg-download|fg-run|fg-score}" >&2
    exit 2
    ;;
esac
