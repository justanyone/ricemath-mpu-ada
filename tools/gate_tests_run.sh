#!/bin/sh
# The tests-run step of tools/gate.sh: runs the AUnit runner of the tests crate as
# MPUADA_GATE_PARTS parts at the same time (default 4, 1 to 64) and gives one verdict.
# N > 1: `runner --list-parts N` first, then N processes `runner --part I N` at the same
# time (each with nice -n 10 and its own temporary output file). All parts are waited for,
# then each output is printed after a line `== gate: tests-run part I of N`.
# N = 1 starts the runner one time with no argument, as the gate did before the parts.
# Red (exit 1): a part exits non-zero, tools/gate_verdict.sh is red for the output of a
# part, or the tests that the parts ran do not add up to the routines that the list mode
# printed. A red part does not stop the other parts. The last line is
# `tests-run total: <run> run, <failed> failed, <errors> errors, parts N, seconds S`.
# MPUADA_GATE_RUNNER is the runner command (default ./bin/test_runner, started in tests/);
# tools/test_gate_parts.py sets it to a stand-in.
here=$(cd "$(dirname "$0")" && pwd) || exit 2
. "$here/gate_verdict.sh"
runner=${MPUADA_GATE_RUNNER:-./bin/test_runner}
parts=${MPUADA_GATE_PARTS:-4}
parts_ok=0
case $parts in
  0*|*[!0-9]*) ;;
  ?|??) [ "$parts" -le 64 ] && parts_ok=1 ;;
esac
if [ "$parts_ok" -ne 1 ]; then
  echo "== gate: red: MPUADA_GATE_PARTS must be a number from 1 to 64, not '$parts'"
  exit 1
fi
cd "$here/../tests" || exit 2
dir=$(mktemp -d "${TMPDIR:-/tmp}/mpuada-gate-parts.XXXXXX") || exit 2
start=$(date +%s)
listed=
if [ "$parts" -gt 1 ]; then
  rc=0
  "$runner" --list-parts "$parts" >"$dir/list" 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    cat "$dir/list"
    rm -rf "$dir"
    echo "== gate: red: test runner --list-parts $parts exit $rc"
    exit 1
  fi
  listed=$(grep -c '^[0-9][0-9]* ' "$dir/list")
  i=1
  while [ "$i" -le "$parts" ]; do
    nice -n 10 "$runner" --part "$i" "$parts" >"$dir/part$i" 2>&1 &
    eval "pid$i=\$!"
    i=$((i + 1))
  done
  i=1
  while [ "$i" -le "$parts" ]; do
    eval "pid=\$pid$i"
    rc=0
    wait "$pid" || rc=$?
    eval "rc$i=\$rc"
    i=$((i + 1))
  done
else
  rc1=0
  nice -n 10 "$runner" >"$dir/part1" 2>&1 || rc1=$?
fi
seconds=$(( $(date +%s) - start ))
red=0
run=0
failed=0
errors=0
i=1
while [ "$i" -le "$parts" ]; do
  out="$dir/part$i"
  echo "== gate: tests-run part $i of $parts"
  cat "$out"
  n=$(sed -n 's/^Total Tests Run: *\([0-9][0-9]*\)$/\1/p' "$out" | tail -n 1)
  f=$(sed -n 's/^Failed Assertions: *\([0-9][0-9]*\)$/\1/p' "$out" | tail -n 1)
  e=$(sed -n 's/^Unexpected Errors: *\([0-9][0-9]*\)$/\1/p' "$out" | tail -n 1)
  run=$((run + ${n:-0}))
  failed=$((failed + ${f:-0}))
  errors=$((errors + ${e:-0}))
  eval "rc=\$rc$i"
  if [ "$rc" -ne 0 ]; then
    echo "== gate: red: test runner part $i of $parts exit $rc"
    red=1
  elif ! gate_verdict "$out"; then
    red=1
  fi
  i=$((i + 1))
done
rm -rf "$dir"
echo "tests-run total: $run run, $failed failed, $errors errors, parts $parts, seconds $seconds"
if [ -n "$listed" ] && [ "$run" -ne "$listed" ]; then
  echo "== gate: red: the parts ran $run tests, --list-parts $parts listed $listed routines"
  red=1
fi
[ "$red" -eq 0 ] || exit 1
exit 0
