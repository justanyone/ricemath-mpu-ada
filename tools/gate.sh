#!/bin/sh
# Merge gate: everything a head must pass before it merges into the dev branch.
# Library build in the development profile (style checks, contracts on, warnings),
# release build, tests build and run, status tests, generation and freshness check, SPARK proof and coverage (each skipped when its tool is
# missing). Exit 0 = green; the first red step stops the run.
# The tests step is red when the runner exits non-zero, or when its summary shows a
# failed test or no summary (tools/gate_verdict.sh).
# Keep this file and .github/workflows/ci.yml in step (same steps, same switches).
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
set -e
step() { echo "== gate: $*"; }
. ./tools/gate_verdict.sh
step build-development; nice -n 10 alr -n build --development
step build-release;     nice -n 10 alr -n build --release
step tests-build;       (cd tests && nice -n 10 alr -n build)
step tests-run
out=$(mktemp "${TMPDIR:-/tmp}/mpuada-gate.XXXXXX") || exit 2
rc=0
(cd tests && ./bin/test_runner) >"$out" 2>&1 || rc=$?
cat "$out"
if [ "$rc" -ne 0 ]; then
  rm -f "$out"
  echo "== gate: red: test runner exit $rc"
  exit 1
fi
verdict=0
gate_verdict "$out" || verdict=$?
rm -f "$out"
[ "$verdict" -eq 0 ] || exit 1
step status-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_status.py
step status-generate
# The factory updates tracked STATUS.md after merge; validate a build copy here.
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/status.py --output obj/STATUS.md
step status-check
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/status.py --output obj/STATUS.md --check
step prove-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_prove.py
step prove
rc=0
sh tools/prove.sh || rc=$?
if [ "$rc" -eq 2 ]; then
  echo "== gate: prove skipped: tool not installed"
elif [ "$rc" -ne 0 ]; then
  echo "== gate: red: prove exit $rc"
  exit 1
fi
step cover-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_cover.py
step cover
rc=0
sh tools/cover.sh || rc=$?
if [ "$rc" -eq 2 ]; then
  echo "== gate: cover skipped: tool not installed"
elif [ "$rc" -ne 0 ]; then
  echo "== gate: red: cover exit $rc"
  exit 1
fi
echo "== gate: green"
