#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=${PAIR_OUT:-build/ppa-pair}
mkdir -p "$out"
lib=$(realpath "${FIFO_LIB:?set FIFO_LIB to the Nangate45 typical Liberty}")
cat > "$out/diag_area.ys" <<YS
read_liberty -lib "$lib"
read_verilog rtl/fifo_bp_diag.v
synth -top fifo_bp_diag -flatten
dfflibmap -liberty "$lib"
abc -liberty "$lib" -constr constraints/nangate.abc
clean
check -assert
stat -liberty "$lib"
YS
yosys -Q -s "$out/diag_area.ys" > "$out/diag_area.log"
