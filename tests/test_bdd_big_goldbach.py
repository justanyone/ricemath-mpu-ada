"""BDD bridge to the checked Ada Big.Goldbach compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""

import re
import subprocess
import time
from pathlib import Path

from bdd_steps import built_runner, run_selected
from pytest_bdd import given, scenarios, then, when

ROOT = Path(__file__).resolve().parents[1]
scenarios("features/big_goldbach.feature")
UNIT = ROOT / "tests/src/compat_big_goldbach.adb"
SPEC = ROOT / "src/math_prime_util-big-goldbach.ads"
FIXTURES = ROOT / "tests/fixtures"
OPERATIONS = ("Goldbach_Pair_Count", "Goldbach_Pairs")
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(
    lambda: built_runner("test_runner")
)


def run_case(runner):
    return run_selected(runner, "Big goldbach")


# Justification: run only the Big goldbach test case of the shared runner.
def run_goldbach(runner):
    return run_case(runner)


def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        [
            "git",
            "diff",
            "--",
            "src/math_prime_util-big.ads",
            "tests/src/big_fixture_support.ads",
            "alire.toml",
            "alire.lock",
            "tests/alire.toml",
            "tests/alire.lock",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
        timeout=5,
        check=True,
    )


# Justification: criterion 1 needs both operation names in the specification.
def declared():
    spec = SPEC.read_text()
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec


# Justification: the checked Ada suite holds the fixture comparison of every row.
def suite_passes(runner):
    return assert_passed(run_case(runner))


# Justification: the single summary line carries the accounting of all rows.
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_goldbach replayed=78 skipped=0"], lines


# Justification: the count of the unit must match the rows of the fixture.
def selected_counts():
    text = (FIXTURES / "bigint_goldbach.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 78
    for func in ("goldbach_pair_count", "goldbach_pairs"):
        assert sum(1 for r in rows if r[0] == func) == 39
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 78;" in source
    assert 'Fixture_Support.Load ("bigint_goldbach")' in source


# Justification: criterion 3 bounds the goldbach unit run to one minute.
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_case(runner))
    seconds = time.monotonic() - start
    print(f"compat unit Big goldbach seconds={seconds:.1f}")
    assert seconds < 60


# Justification: the foundation files stay unchanged and registration is additive.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Goldbach;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Goldbach.Suite);") == 1
    for earlier in (
        "Compat_Big_Arith",
        "Compat_Big_Primality",
        "Compat_Big_Factor",
        "Compat_Big_Functions",
    ):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites


# Justification: inspect only the files this row adds for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "gm" + "p",
        re.IGNORECASE,
    )
    for name in (
        "src/math_prime_util-big-goldbach.ads",
        "src/math_prime_util-big-goldbach.adb",
        "tests/src/compat_big_goldbach.ads",
        "tests/src/compat_big_goldbach.adb",
    ):
        text = (ROOT / name).read_text()
        assert not pattern.search(text), name


when("the Big goldbach suite runs", target_fixture="completed")(run_goldbach)(
    assert_passed
)
when("the goldbach change scope is inspected", target_fixture="scope")(inspect_scope)
then(
    "the specification declares the pair count and the pairs operations with native Ada names"
)(declared)
then("the Big goldbach suite passes with the fixture results", target_fixture="passed")(
    suite_passes
)
then("one replay line shows replayed=78 skipped=0 and they sum to 78")(accounting)
then("the rows of bigint_goldbach.tsv equal the rows the unit expects")(selected_counts)
then("the Big goldbach unit passes within one minute")(within_minute)
then(
    "the foundation files and the goldbach suite registration keep their authorized scope"
)(scope_files)
then(
    "no dependency, warning suppression or foreign big number library text is added by the goldbach files"
)(no_forbidden)
