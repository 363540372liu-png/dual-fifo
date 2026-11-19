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
    args=(--lib "$(realpath "$FIFO_LIB")" --abc-constraints "$root/constraints/nangate.abc" --nangate-reset-buffers)
    if [[ -n "${FIFO_STA:-}" ]]; then args+=(--sta "$(realpath "$(command -v "$FIFO_STA")")"); fi
fi
for design in base innovation; do
    source_dir=$root
    if [[ "$design" == base ]]; then source_dir=$work/base; fi
    (cd "$source_dir" && python3 scripts/synth.py --work "$work/net-$design" --out "$out/$design" "${args[@]}")
done
