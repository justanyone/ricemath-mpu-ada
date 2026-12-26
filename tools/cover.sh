#!/bin/sh
# Coverage: instrument the library sources with GNATcoverage, run the instrumented
# tests/bin/test_runner and report statement and decision coverage per package.
# Thresholds (fixed): statement >= 95 percent, decision >= 90 percent, per package.
# Exempted lines (pragma Annotate (Xcov, Exempt_On, "reason")) are left out of both counts.
# Exit 0 = every package meets both thresholds; 1 = a package is below a threshold, the
# test run failed or no source was reported; 2 = GNATcoverage is not installed (prints
# "tool missing: gnatcov"; no download).
# Overrides for tests: COVER_OUT (output folder, default obj/cover), COVER_RUNNER (test runner).
# Per-package numbers are line based: a source line counts as covered (+), partly covered (!)
# or not covered (-) in the gnatcov xcov report. Statement = (+ and !) over all; decision = (+) over all.
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
STMT_MIN=95
DEC_MIN=90
if command -v gnatcov >/dev/null 2>&1; then
  run=""
elif command -v alr >/dev/null 2>&1 \
  && alr -n exec -- sh -c "command -v gnatcov" >/dev/null 2>&1; then
  run="alr -n exec --"
else
  echo "tool missing: gnatcov"
  exit 2
fi
out=${COVER_OUT:-obj/cover}
runner=${COVER_RUNNER:-tests/bin/test_runner}
gpr=tests/math_prime_util_tests.gpr
mkdir -p "$out" || exit 2
# Old reports must not leak into this run.
find "$out" -maxdepth 1 \( -name "*.xcov" -o -name "*.srctrace" \) -delete
log="$out/cover.log"
fail() {
  tail -n 20 "$log"
  echo "cover: red ($1)"
  exit 1
}
echo "cover: instrument"
# shellcheck disable=SC2086
$run nice -n 10 gnatcov instrument -P "$gpr" --level=stmt+decision \
  --projects=math_prime_util >"$log" 2>&1 || fail "gnatcov instrument failed"
echo "cover: build instrumented tests"
# shellcheck disable=SC2086
$run nice -n 10 gprbuild -P "$gpr" -p --src-subdirs=gnatcov-instr \
  --implicit-with=gnatcov_rts >>"$log" 2>&1 || fail "instrumented build failed"
echo "cover: run instrumented tests"
trace="$(pwd)/$out/test_runner.srctrace"
GNATCOV_TRACE_FILE="$trace" "$runner" >>"$log" 2>&1 || fail "instrumented test run failed"
echo "cover: coverage report"
# shellcheck disable=SC2086
$run nice -n 10 gnatcov coverage -P "$gpr" --level=stmt+decision \
  --projects=math_prime_util --annotate=xcov --output-dir="$out" \
  "$trace" >>"$log" 2>&1 || fail "gnatcov coverage failed"
report=$(for f in "$out"/*.xcov; do
  [ -f "$f" ] || continue
  awk -v f="$(basename "$f" .xcov)" '
    $2 ~ /^[+!-]:$/ { n[$2]++ }
    END { sub(/\.ad[sb]$/, "", f); print f, n["+:"] + 0, n["!:"] + 0, n["-:"] + 0 }' "$f"
done | awk '{ c[$1] += $2; p[$1] += $3; m[$1] += $4 }
  END { for (k in c) print k, c[k], p[k], m[k] }' | sort)
if [ -z "$report" ]; then
  echo "cover: no package reported"
  exit 1
fi
summary="$out/summary.txt"
echo "$report" | while read -r pkg c p m; do
  total=$((c + p + m))
  [ "$total" -gt 0 ] || continue
  s=$(( (c + p) * 100 / total ))
  d=$(( c * 100 / total ))
  line="cover: $pkg statement $s% decision $d%"
  if [ "$s" -lt "$STMT_MIN" ] || [ "$d" -lt "$DEC_MIN" ]; then
    line="$line BELOW THRESHOLD"
  fi
  echo "$line"
done >"$summary"
cat "$summary"
if [ ! -s "$summary" ]; then
  echo "cover: no package reported"
  exit 1
fi
if grep -q "BELOW THRESHOLD" "$summary"; then
  echo "cover: red (a package is below statement $STMT_MIN% or decision $DEC_MIN%)"
  exit 1
fi
echo "cover: green"
