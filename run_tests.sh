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
 limit=10ms
 if [ "$tb" = tb_iwm_top_receive ]; then limit=21ms; fi
 echo "=== $tb ==="
 echo "ghdl -r --std=08 $tb --assert-level=error --backtrace-severity=warning --stop-time="$limit""
 status=PASS
 if ! (cd "$work" && ghdl -a -g --std=08 --workdir="$work" "$src/$tb.vhd" && ghdl -e --std=08 --workdir="$work" "$tb" && ghdl -r --std=08 --workdir="$work" "$tb" --assert-level=error --backtrace-severity=warning --stop-time="$limit") > "$logs/$tb.log" 2>&1; then
  status=FAIL
 elif ! grep -q REGRESSION_PASS "$logs/$tb.log"; then
  status=INCOMPLETE
 fi
 cat "$logs/$tb.log"
 printf '%s,%s\n' "$tb" "$status" >> "$logs/summary.csv"
 if [ "$status" != PASS ]; then failed=1; fi
done < tests.f
exit "$failed"
