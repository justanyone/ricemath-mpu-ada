#!/bin/sh
# Merge gate: everything a head must pass before it merges into the dev branch.
# Library build in the development profile (style checks, contracts on, warnings),
# release build, tests build and run, status tests, generation and freshness check, and the unit
# tests of tools/prove.sh and tools/cover.sh (run with stand-in tools). The gate does not call
# tools/prove.sh or tools/cover.sh: a verification script joins the gate only after its
# standalone run with the real tool is green, and GNATprove and GNATcoverage are not installed.
# Exit 0 = green; the first red step stops the run.
# The tests step is red when the runner exits non-zero, or when its summary shows a
# failed test or no summary (tools/gate_verdict.sh).
# Keep this file and .github/workflows/ci.yml in step (same steps, same switches).
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
set -e
step() { echo "== gate: $*"; }
. ./tools/gate_verdict.sh
step bdd-check-tests; nice -n 10 python3 -I tools/test_check_bdd.py
step bdd-check;       nice -n 10 python3 -I tools/check_bdd.py
step wall-clock-check
nice -n 10 python3 -I - <<'PYTHON'
from decimal import Decimal
from pathlib import Path
import re
import sys

literal = re.compile(
    r"<\s*([0-9][0-9_]*(?:\.[0-9][0-9_]*)?(?:[eE][+-]?[0-9][0-9_]*)?)"
)
failed = False
for path in sorted(Path("tests/src").rglob("*")):
    if not path.is_file():
        continue
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if "To_Duration" not in line:
            continue
        if any(Decimal(match.group(1).replace("_", "")) < 60
               for match in literal.finditer(line)):
            print(f"{path}:{number}: {line.strip()}")
            failed = True
sys.exit(1 if failed else 0)
PYTHON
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
step bigint-coverage
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/check_bigint_coverage.py
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/check_bigint_coverage.py --self-test
step prove-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_prove.py
step cover-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_cover.py
echo "== gate: green"
