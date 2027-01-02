#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
mkdir -p synthesis-results
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
while IFS= read -r f; do
  ghdl -a --std=08 --workdir="$work" "$f"
done < rtl.f
failed=0
for config in fixed_write programmable_write; do
  case "$config" in
    fixed_write) write=true; prog=false;;
    programmable_write) write=true; prog=true;;
  esac
  echo "=== Synthesis: $config ==="
  if ghdl --synth --std=08 --workdir="$work" -gPROGRAMMABLE_MFM="$prog" swim_top > "synthesis-results/$config.vhd" 2> "synthesis-results/$config.log" && test -s "synthesis-results/$config.vhd"; then
    echo "SYNTHESIS_PASS $config"
  else
    echo "SYNTHESIS_FAIL $config"
    failed=1
  fi
  cat "synthesis-results/$config.log"
done
echo "=== Synthesis: board_write ==="
if ghdl --synth --std=08 --workdir="$work" swim_board > synthesis-results/board_write.vhd 2> synthesis-results/board_write.log && test -s synthesis-results/board_write.vhd; then
  echo "SYNTHESIS_PASS board_write"
else
  echo "SYNTHESIS_FAIL board_write"
  failed=1
fi
cat synthesis-results/board_write.log
exit "$failed"
