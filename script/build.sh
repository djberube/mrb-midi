#!/usr/bin/env bash
set -euo pipefail

OUT=dist/mrb_midi.rb

mkdir -p dist

# Concatenate src files in order, stripping require/require_relative lines
for f in src/*.rb; do
  grep -Ev '^\s*require(_relative)?\s' "$f"
  echo
done > "$OUT"

echo "Built $OUT"
