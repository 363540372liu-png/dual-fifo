#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/diagnostics.py
python3 scripts/regress.py --waves build/waves
python3 scripts/diagnostics.py --compare --out build/compare-directed
python3 scripts/regress.py --compare --out build/compare-random
bash scripts/ppa_pair.sh
