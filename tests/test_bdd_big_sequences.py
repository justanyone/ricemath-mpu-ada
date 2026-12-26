"""BDD bridge to the checked Ada Big.Sequences compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")

from bdd_steps import powers_runner, run_selected

ROOT = Path(__file__).resolve().parents[1]
bdd.scenarios("features/big_sequences.feature")
UNIT = ROOT / "tests/src/compat_big_sequences.adb"
SPEC = ROOT / "src/math_prime_util-big-sequences.ads"
FIXTURES = ROOT / "tests/fixtures"
OPERATIONS = (
    "Consecutive_Integer_Lcm",
    "Fibonacci",
    "Floor_Sum",
    "Frobenius_Number",
    "Lucas_Number",
    "Lucasu",
    "Lucasuv",
    "Lucasv",
    "Pn_Primorial",
    "Powersum",
    "Primorial",
)
GROUPS = {
    "consecutive_integer_lcm": 8,
    "fibonacci": 10,
    "floor_sum": 7,
    "frobenius_number": 10,
    "lucas_number": 10,
    "lucasu": 49,
    "lucasuv": 49,
    "lucasv": 49,
    "pn_primorial": 8,
    "powersum": 49,
    "primorial": 8,
    "vecprefixsum": 6,
    "vecprod": 6,
    "vecsum": 6,
}
VEC_GROUPS = ("vecprefixsum", "vecprod", "vecsum")
UNITS = ("Big families", "Big goldbach", "Big sequences")
NEW_FILES = (
    "src/math_prime_util-big-families.ads",
    "src/math_prime_util-big-families.adb",
    "src/math_prime_util-big-goldbach.ads",
    "src/math_prime_util-big-goldbach.adb",
    "src/math_prime_util-big-sequences.ads",
    "src/math_prime_util-big-sequences.adb",
    "tests/src/compat_big_families.adb",
    "tests/src/compat_big_goldbach.adb",
    "tests/src/compat_big_sequences.ads",
    "tests/src/compat_big_sequences.adb",
)


# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Big foundation runner", target_fixture="runner")(powers_runner)


# Justification: run only the Big sequences test case of the shared runner.
def run_case(runner):
    return run_selected(runner, "Big sequences")


def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


def fixture_rows():
    text = (FIXTURES / "bigint_sequences.tsv").read_text().splitlines()
    return [x.split("\t") for x in text if x and not x.startswith("#")]


# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        [
            "git",
            "diff",
            "--",
            "src/math_prime_util-big.ads",
            "tests/src/big_fixture_support.ads",
            "tests/src/compat_int.adb",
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


# Justification: criterion 1 needs all eleven operation names in the specification.
def declared():
    spec = SPEC.read_text()
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec


# Justification: the checked Ada suite holds the fixture comparison of every row.
def suite_passes(runner):
    return assert_passed(run_case(runner))


# Justification: the unit asserts the row count of each group while it replays.
def group_counts(completed):
    assert_passed(completed)
    rows = fixture_rows()
    for name, count in GROUPS.items():
        assert sum(1 for r in rows if r[0] == name) == count, name
    source = UNIT.read_text()
    for name, count in GROUPS.items():
        assert f'To_Unbounded_String ("{name}"), {count})' in source, name


# Justification: the Vec rows are replayed through the existing Vec big forms.
def vec_forms(completed):
    assert_passed(completed)
    source = UNIT.read_text()
    for call in ("Vec.Vecsum", "Vec.Vecprod", "Vec.Vecprefixsum"):
        assert f"Math_Prime_Util.{call} (Big_Args (C))" in source, call
    rows = fixture_rows()
    for name in VEC_GROUPS:
        assert sum(1 for r in rows if r[0] == name) == 6, name


# Justification: the single summary line carries the accounting of all rows.
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_sequences replayed=275 skipped=0"], lines


# Justification: the count of the unit must match the rows of the fixture.
def selected_counts():
    rows = fixture_rows()
    assert len(rows) == 275
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 275;" in source
    assert 'Fixture_Support.Load ("bigint_sequences")' in source


# Justification: each of the three units is bounded to one minute.
def units_within_minute(runner):
    for unit in UNITS:
        start = time.monotonic()
        assert_passed(run_selected(runner, unit))
        seconds = time.monotonic() - start
        print(f"compat unit {unit} seconds={seconds:.1f}")
        assert seconds < 60


# Justification: the foundation files stay unchanged and registration is additive.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    for unit in ("Big_Families", "Big_Goldbach", "Big_Sequences"):
        assert suites.count(f"with Compat_{unit};") == 1
        assert suites.count(f"Result.Add_Test (Compat_{unit}.Suite);") == 1


# Justification: inspect only the files of the three changes for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "gm" + "p",
        re.IGNORECASE,
    )
    for name in NEW_FILES:
        text = (ROOT / name).read_text()
        assert not pattern.search(text), name


bdd.when("the Big sequences suite runs", target_fixture="completed")(run_case)
bdd.when("the sequences change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then(
    "the specification declares all 11 sequence operations with native Ada names"
)(declared)
bdd.then(
    "every sequence group of bigint_sequences.tsv is replayed with its expected row count"
)(group_counts)
bdd.then(
    "the vecprefixsum, vecprod and vecsum rows are replayed through the Vec big forms"
)(vec_forms)
bdd.then("one replay line shows replayed=275 skipped=0 and they sum to 275")(accounting)
bdd.then("the rows of bigint_sequences.tsv equal the rows the unit expects")(selected_counts)
bdd.then("the families, goldbach and sequences units each pass within one minute")(
    units_within_minute
)
bdd.then(
    "the foundation files and the three suite registrations keep their authorized scope"
)(scope_files)
bdd.then(
    "no dependency, warning suppression or foreign big number library text is added by the three changes"
)(no_forbidden)
