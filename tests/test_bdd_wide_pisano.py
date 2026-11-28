import re
import subprocess
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from test_bdd_wide_factor import (
    run_selected, selected_test_passes, wide_factor_runner)
bdd.scenarios("features/wide_pisano.feature")
ROOT = Path(__file__).resolve().parent.parent
FIXTURES = ROOT / "tests/fixtures"
BASE_REF = "origin/dev-mpuada-001"
def fixture_rows(family, funcs):
    with open(FIXTURES / f"{family}.tsv") as handle:
        return [line for line in handle
                if line.split("\t", 1)[0] in funcs]
def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True,
                          text=True, check=False)
# Justification: reuse the wide factor runner locator; the shared powers module was removed.
bdd.given("the checked Ada wide primality runner is built",
      target_fixture="runner")(wide_factor_runner)
# Justification: reuse the bounded name-filtered AUnit selection of the wide factor module.
bdd.when(bdd.parsers.parse('the wide test "{selection}" runs'),
     target_fixture="result")(run_selected)
# Justification: reuse the summary-line check of the wide factor module.
bdd.then("the selected AUnit test passes within one minute")(selected_test_passes)
# Justification: the whole suite under the one-minute bound is the runtime criterion.
@bdd.when("the whole Compat_Wide suite runs", target_fixture="result")
def run_suite(runner):
    return run_selected(runner, "Compat_Wide")
# Justification: replay lines are only visible in the runner output, counted against the fixtures.
@bdd.then("the suite passes and every replay line accounts for its fixture rows")
def replay_lines(result):
    assert result.returncode == 0, result.stdout + result.stderr
    assert "Failed Assertions: 0" in result.stdout, result.stdout
    assert "Unexpected Errors: 0" in result.stdout, result.stdout
    pattern = re.compile(r"^replay (\w+) replayed=\s*(\d+) skipped=\s*(\d+)$", re.M)
    lines = {}
    for unit, replayed, skipped in pattern.findall(result.stdout):
        assert unit not in lines, f"two replay lines for {unit}"
        lines[unit] = int(replayed) + int(skipped)
    big = ("is_prime", "is_prob_prime", "is_bpsw_prime")
    assert lines.get("pisano_period") == len(fixture_rows("modular", ("pisano_period",)))
    assert lines.get("bigint_primality") == len(fixture_rows("bigint_primality", big))
    assert lines.get("factor") == 52
# Justification: only a diff against the base shows added-only suite lines and no warning pragmas.
@bdd.given("the suite registration and the changed sources are checked against the base")
def registration_diff():
    base = git("merge-base", "HEAD", BASE_REF)
    if base.returncode != 0:
        pytest.skip("the base branch is not available")
    start = base.stdout.strip()
    stat = git("diff", "--numstat", start, "--", "tests/src/all_suites.adb")
    for row in stat.stdout.splitlines():
        assert row.split("\t")[1] == "0", "all_suites.adb lost lines: " + row
    diff = git("diff", "-U0", start, "--", "src", "tests/src").stdout
    added = [line for line in diff.splitlines() if line.startswith("+")]
    for line in added:
        assert not re.search(r"pragma\s+(Unreferenced|Warnings)", line, re.I), line
# Justification: the gate is the only check that covers build warnings and the whole test run.
@bdd.when("the integrated gate runs", target_fixture="gate")
def run_gate():
    return subprocess.run(["tools/gate.sh"], cwd=ROOT, capture_output=True,
                          text=True, timeout=3300, check=False)
# Justification: the gate prints its verdict on the last line.
@bdd.then("the gate ends green")
def gate_green(gate):
    assert gate.returncode == 0, gate.stdout[-2000:] + gate.stderr[-2000:]
    assert gate.stdout.rstrip().splitlines()[-1] == "== gate: green"
