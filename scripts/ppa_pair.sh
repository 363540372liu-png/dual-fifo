#!/usr/bin/env bash
# Identical scripts, library and constraints in an isolated baseline source tree.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
out=$(realpath -m "${PAIR_OUT:-build/ppa-pair}")
work=$(mktemp -d "${TMPDIR:-/tmp}/fifo-ppa.XXXXXX")
mkdir -p "$work/base" "$out"
cp -r scripts constraints "$work/base/"
tar -xzf reference/fifo-base-v1.0-rtl.tar.gz -C "$work/base"
cp reference/BASE_COMMIT "$work/base/ARCHIVE_REVISION"
args=()
if [[ -n "${FIFO_LIB:-}" ]]; then
    cp "$FIFO_LIB" "$work/$(basename "$FIFO_LIB")"
    args=(--lib "$work/$(basename "$FIFO_LIB")" --abc-constraints "$root/constraints/nangate.abc" --nangate-reset-buffers)
    if [[ -n "${FIFO_STA:-}" ]]; then args+=(--sta "$(realpath "$(command -v "$FIFO_STA")")"); fi
fi
for design in base innovation; do
    source_dir=$root
    if [[ "$design" == base ]]; then source_dir=$work/base; fi
    mkdir -p "$out/$design"
    status=0
    (cd "$source_dir" && python3 scripts/synth.py --work "$work/net-$design" --out "$work/log-$design" "${args[@]}") || status=$?
    cp -r "$work/log-$design/." "$out/$design/"
    if (( status )); then exit "$status"; fi
done
if [[ -n "${FIFO_LIB:-}" ]]; then
    PAIR_OUT="$out" bash scripts/diag_area.sh
fi
