#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sha256sum --quiet -c FINAL_SOURCE_SHA256SUMS
out=${FINAL_OUT:-build/final}
case ${1:-all} in
  verification|all)
    python3 scripts/diagnostics.py --out "$out/directed"
    python3 scripts/regress.py --out "$out/regression" --waves "$out/waves"
    python3 scripts/diagnostics.py --compare --out "$out/d11-lockstep"
    python3 scripts/regress.py --compare --out "$out/random-lockstep" --waves "$out/random-lockstep"
    python3 scripts/burst_coverage.py "$out/random-lockstep" > "$out/random-lockstep/burst_coverage.json"
    ;;
  ppa) ;;
  *) exit 2 ;;
esac
if [[ ${1:-all} != verification ]]; then
    : "${FIFO_LIB:?set FIFO_LIB}" "${FIFO_STA:?set FIFO_STA}"
    PAIR_OUT="$out/ppa" bash scripts/ppa_pair.sh
fi
