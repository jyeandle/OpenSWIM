#!/bin/sh
set -eu
src=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$src"
command -v ghdl >/dev/null 2>&1 || { echo 'GHDL required (VHDL-2008)' >&2; exit 127; }
logs=${LOG_DIR:-"$src/regression-results"}
mkdir -p "$logs"
logs=$(cd "$logs" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'test,status\n' > "$logs/summary.csv"
ghdl --version > "$logs/version.log"
cat "$logs/version.log"
echo "OpenSWIM 0.49 diagnostic runner: debug analysis and warning backtraces"
sha256sum "$src/run_tests.sh"
if ! (while IFS= read -r f; do ghdl -a -g --std=08 --workdir="$work" "$src/$f" || exit 1; done < rtl.f) > "$logs/analysis.log" 2>&1; then
 cat "$logs/analysis.log"; exit 1
fi
failed=0
while IFS= read -r tb; do
 echo "=== $tb ==="
 echo "ghdl -r --std=08 $tb --assert-level=error --backtrace-severity=warning --stop-time=10ms"
 status=PASS
 if ! (cd "$work" && ghdl -a -g --std=08 --workdir="$work" "$src/$tb.vhd" && ghdl -e --std=08 --workdir="$work" "$tb" && ghdl -r --std=08 --workdir="$work" "$tb" --assert-level=error --backtrace-severity=warning --stop-time=10ms) > "$logs/$tb.log" 2>&1; then
  status=FAIL
 elif ! grep -q REGRESSION_PASS "$logs/$tb.log"; then
  status=INCOMPLETE
 fi
 cat "$logs/$tb.log"
 printf '%s,%s\n' "$tb" "$status" >> "$logs/summary.csv"
 if [ "$status" != PASS ]; then failed=1; fi
done < tests.f
# Experimental shorter guard candidates; report separately from baseline.
for early in false true; do
for guard in 1 2 3; do
 name="tb_q3_host_prototype_guard_${guard}_early_${early}"
 status=PASS
 if ! (cd "$work" && ghdl -r --std=08 --workdir="$work" tb_q3_host_prototype -gGUARD_CYCLES="$guard" -gEARLY_DELIVERY="$early" --assert-level=error --stop-time=10ms) > "$logs/$name.log" 2>&1; then
  status=FAIL
 elif ! grep -q REGRESSION_PASS "$logs/$name.log"; then
  status=INCOMPLETE
 fi
 cat "$logs/$name.log"
 printf '%s,%s\n' "$name" "$status" >> "$logs/summary.csv"
 echo "EXPERIMENTAL_GUARD_RESULT $guard $status early=$early"
done
done
name=tb_q3_cdc_early
status=PASS
if ! (cd "$work" && ghdl -r --std=08 --workdir="$work" tb_q3_cdc -gEARLY_DELIVERY=true --assert-level=error --stop-time=10ms) > "$logs/$name.log" 2>&1; then
 status=FAIL
elif ! grep -q REGRESSION_PASS "$logs/$name.log"; then
 status=INCOMPLETE
fi
cat "$logs/$name.log"
printf '%s,%s\n' "$name" "$status" >> "$logs/summary.csv"
echo "EXPERIMENTAL_CDC_EARLY_RESULT $status"
for guard in 1 2 3; do
 name="tb_q3_host_prototype_direct_${guard}"
 status=PASS
 if ! (cd "$work" && ghdl -r --std=08 --workdir="$work" tb_q3_host_prototype -gGUARD_CYCLES="$guard" -gDIRECT_DELIVERY=true --assert-level=error --stop-time=10ms) > "$logs/$name.log" 2>&1; then
  status=FAIL
 elif ! grep -q REGRESSION_PASS "$logs/$name.log"; then
  status=INCOMPLETE
 fi
 cat "$logs/$name.log"
 printf '%s,%s\n' "$name" "$status" >> "$logs/summary.csv"
 echo "EXPERIMENTAL_DIRECT_RESULT $guard $status"
done
name=tb_q3_cdc_direct
status=PASS
if ! (cd "$work" && ghdl -r --std=08 --workdir="$work" tb_q3_cdc -gDIRECT_DELIVERY=true --assert-level=error --stop-time=10ms) > "$logs/$name.log" 2>&1; then
 status=FAIL
elif ! grep -q REGRESSION_PASS "$logs/$name.log"; then
 status=INCOMPLETE
fi
cat "$logs/$name.log"
printf '%s,%s\n' "$name" "$status" >> "$logs/summary.csv"
echo "EXPERIMENTAL_CDC_DIRECT_RESULT $status"
exit "$failed"
