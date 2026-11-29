#!/bin/sh
# Merge gate: everything a head must pass before it merges into the dev branch.
# Library build in the development profile (style checks, contracts on, warnings),
# release build, tests build and run, status tests, generation and freshness check, and the unit
# tests of tools/prove.sh and tools/cover.sh (run with stand-in tools), and the pytest-bdd step
# (the pytest files of tests/ against the built tests crate; the step prints one line and does
# not run when python3 cannot import pytest and pytest_bdd, or when a pytest test started this
# gate; it installs and downloads nothing). The gate does not call
# tools/prove.sh or tools/cover.sh: a verification script joins the gate only after its
# standalone run with the real tool is green, and GNATprove and GNATcoverage are not installed.
# Exit 0 = green; the first red step stops the run.
# The tests step (tools/gate_tests_run.sh) runs the runner as MPUADA_GATE_PARTS parallel
# parts (default 4; 1 runs it one time). It is red when a part exits non-zero, when the
# summary of a part shows a failed test or no summary (tools/gate_verdict.sh), or when the
# parts ran another number of tests than `test_runner --list-parts N` lists. Its unit tests
# (tools/test_gate_parts.py, with a stand-in runner) run before the builds.
# Keep this file and .github/workflows/ci.yml in step (same steps, same switches).
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
set -e
# MPUADA_GATE_RUNNING marks a running gate. A gate that a pytest test starts finds it set, and its
# pytest-bdd step does not start pytest again.
gate_nested="${MPUADA_GATE_RUNNING:-}"
export MPUADA_GATE_RUNNING=1
step() { echo "== gate: $*"; }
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
step gate-parts-tests
PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -I tools/test_gate_parts.py
step build-development; nice -n 10 alr -n build --development
step build-release;     nice -n 10 alr -n build --release
step tests-build;       (cd tests && nice -n 10 alr -n build)
# tools/gate_tests_run.sh starts ./bin/test_runner in tests/ as the parts.
step tests-run;        sh tools/gate_tests_run.sh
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
step pytest-bdd
if [ -n "$gate_nested" ]; then
  echo "pytest-bdd skipped: this gate was started by a pytest test"
elif ! python3 -c "import pytest, pytest_bdd" >/dev/null 2>&1; then
  echo "pytest-bdd skipped: python3 cannot import pytest and pytest_bdd"
else
  pytest_base=$(mktemp -d "${TMPDIR:-/tmp}/mpuada-pytest.XXXXXX") || exit 2
  pytest_start=$(date +%s)
  rc=0
  PYTHONDONTWRITEBYTECODE=1 nice -n 10 python3 -m pytest tests -q -rfEs -p no:cacheprovider \
    --tb=short --basetemp="$pytest_base/run" || rc=$?
  rm -rf "$pytest_base"
  echo "pytest-bdd seconds: $(( $(date +%s) - pytest_start ))"
  if [ "$rc" -ne 0 ]; then
    echo "== gate: red: pytest exit $rc"
    exit 1
  fi
fi
echo "== gate: green"
