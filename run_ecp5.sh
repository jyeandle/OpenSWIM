#!/bin/sh
# Experimental fabric evaluation only; no verified socket pin assignments.
set -eu
cd "$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
for tool in ghdl yosys nextpnr-ecp5; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Missing tool: $tool" >&2; exit 127; }
done
seed=${ECP5_SEED:-1}
speed=${ECP5_SPEED:-8}
case "$speed" in 6|7|8) ;; *) echo "Invalid ECP5_SPEED" >&2; exit 2;; esac
programmable=${ECP5_PROGRAMMABLE_MFM:-false}
case "$programmable" in true|false) ;; *) echo "Invalid ECP5_PROGRAMMABLE_MFM" >&2; exit 2;; esac
host_q3=${ECP5_HOST_Q3:-false}
case "$host_q3" in true|false) ;; *) echo "Invalid ECP5_HOST_Q3" >&2; exit 2;; esac
native_ism=${ECP5_NATIVE_ISM_Q3:-$host_q3}
case "$native_ism" in true|false) ;; *) echo "Invalid ECP5_NATIVE_ISM_Q3" >&2; exit 2;; esac
target=${ECP5_TARGET:-swim_top}
case "$target" in swim_top|swim_q3_host_prototype|swim_q3_decoder_bridge) ;; *) echo "Invalid ECP5_TARGET" >&2; exit 2;; esac
early=${ECP5_EARLY_DELIVERY:-false}
case "$early" in true|false) ;; *) echo "Invalid ECP5_EARLY_DELIVERY" >&2; exit 2;; esac
direct=${ECP5_DIRECT_DELIVERY:-false}
case "$direct" in true|false) ;; *) echo "Invalid ECP5_DIRECT_DELIVERY" >&2; exit 2;; esac
guard=${ECP5_GUARD_CYCLES:-4}
case "$guard" in 1|2|3|4) ;; *) echo "Invalid ECP5_GUARD_CYCLES" >&2; exit 2;; esac
mkdir -p ecp5-results
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
while IFS= read -r f; do
  ghdl -a --std=08 --workdir="$work" "$f"
done < rtl.f
if [ "$target" = swim_top ]; then
  ghdl --synth --std=08 --workdir="$work" --out=verilog -gPROGRAMMABLE_MFM="$programmable" -gEXPERIMENTAL_DIRECT_Q3="$host_q3" -gNATIVE_ISM_Q3_MODE="$native_ism" "$target" > "ecp5-results/$target.v"
elif [ "$target" = swim_q3_host_prototype ]; then
  ghdl --synth --std=08 --workdir="$work" --out=verilog -gEARLY_DELIVERY="$early" -gDIRECT_DELIVERY="$direct" -gGUARD_CYCLES="$guard" "$target" > "ecp5-results/$target.v"
else
  ghdl --synth --std=08 --workdir="$work" --out=verilog "$target" > "ecp5-results/$target.v"
fi
yosys -Q -l ecp5-results/yosys.log -p "read_verilog ecp5-results/$target.v; synth_ecp5 -top $target -json ecp5-results/$target.json; stat"
set --
if [ "$target" != swim_top ] || [ "$host_q3" = true ]; then
  set -- --pre-pack "$PWD/ecp5_q3_clocks.py"
fi
nextpnr-ecp5 "$@" --seed "$seed" --25k --package CABGA256 --speed "$speed" --freq 96 --json "ecp5-results/$target.json" --lpf-allow-unconstrained --report ecp5-results/timing.json --log ecp5-results/nextpnr.log
echo ECP5_EVALUATION_PASS
