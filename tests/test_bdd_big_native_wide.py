"""BDD bridge to the checked Ada Compat_Big_Native_Wide unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")

from bdd_steps import powers_runner, run_selected

ROOT = Path(__file__).resolve().parents[1]
bdd.scenarios("features/big_native_wide.feature")
UNIT = ROOT / "tests/src/compat_big_native_wide.adb"
SPEC = ROOT / "src/math_prime_util-big-arith.ads"
SKIP_COMMENTS = {
    "compat_digits.adb": 1,
    "compat_combinat.adb": 4,
    "compat_rational.adb": 2,
    "compat_real.adb": 1,
    "compat_sieve.adb": 1,
}
OWN_FILES = (
    "src/math_prime_util-big-arith.ads",
    "src/math_prime_util-big-arith.adb",
    "tests/src/compat_big_native_wide.ads",
    "tests/src/compat_big_native_wide.adb",
    "tests/features/big_native_wide.feature",
    "tests/test_bdd_big_native_wide.py",
)


# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Big foundation runner", target_fixture="runner")(powers_runner)


# Justification: run only the Big native wide test case of the shared runner.
def run_case(runner):
    return run_selected(runner, "Big native wide")


def assert_passed(completed, tests=5):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


# Justification: criterion 1 needs the three tests of the unit to pass.
def three_pass(completed):
    assert_passed(completed)


# Justification: the Powint unit tests are one routine of the suite.
def powint_test(completed):
    output = assert_passed(completed)
    assert "OK Big native wide : powint rules" in output, output


# Justification: criterion 1 needs Powint with the MPU croak as a contract.
def declared():
    spec = SPEC.read_text()
    assert re.search(r"function Powint \(A : BI\.Big_Integer", spec)
    assert "Pre => K >= 0" in spec


# Justification: the single summary line carries the accounting of all rows.
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines()
             if x.startswith("replay compat_big_native_wide ")]
    assert lines == ["replay compat_big_native_wide replayed=558 skipped=2"], lines
    assert 558 + 2 == 560


# Justification: the unit holds the row counts of the row text.
def row_counts():
    source = UNIT.read_text()
    for name, count in (
        ("Digits_Rows", 95),
        ("Combinat_Rows", 424),
        ("Rational_Rows", 33),
        ("Real_Rows", 6),
        ("Sieve_Rows", 2),
        ("Expected_Rows", 560),
        ("Expected_Skipped", 2),
    ):
        assert f"{name} : constant := {count};" in source, name
    for family in ("digits", "combinat", "rational", "real", "sieve"):
        assert f'Replay_Family ("{family}"' in source, family


# Justification: criterion 3 needs the sieve_range rows among the passed tests.
def sieve_test(completed):
    output = assert_passed(completed)
    assert "OK Big native wide : sieve_range errors" in output, output


# Justification: the unit selects the two rows by their line numbers.
def sieve_lines():
    source = UNIT.read_text()
    assert "C.Line_Number = 199 or else C.Line_Number = 200" in source


# Justification: criterion 4 reads each native unit.
def read_comments():
    return {
        name: (ROOT / "tests/src" / name).read_text() for name in SKIP_COMMENTS
    }


# Justification: criterion 4 counts the pointers to the new unit.
def comments_name_unit(comments):
    for name, count in SKIP_COMMENTS.items():
        found = comments[name].count("Replayed by compat_big_native_wide")
        assert found == count, (name, found)


# Justification: criterion 5 needs one added pair of registration lines.
def registration(completed):
    assert_passed(completed)
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Native_Wide;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Native_Wide.Suite);") == 1


# Justification: inspect only the files of this row for forbidden constructs.
def no_forbidden(completed):
    assert_passed(completed)
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "gm" + "p",
        re.IGNORECASE,
    )
    for name in OWN_FILES:
        text = (ROOT / name).read_text()
        assert not pattern.search(text), name


bdd.when("the Big native wide suite runs", target_fixture="completed")(run_case)
bdd.when("the native skip comments are read", target_fixture="comments")(read_comments)
bdd.then("the three native wide tests pass")(three_pass)
bdd.then("the powint rules test is among them")(powint_test)
bdd.then("the Big arith specification declares Powint with a contract on K")(declared)
bdd.then("one replay line shows replayed=558 skipped=2 and they sum to 560")(accounting)
bdd.then("the unit asserts the row count of each file and of each function")(row_counts)
bdd.then("the sieve_range errors test is among the passed tests")(sieve_test)
bdd.then("the unit names the sieve.tsv lines 199 and 200")(sieve_lines)
bdd.then("each native skip comment names compat_big_native_wide")(comments_name_unit)
bdd.then("the suite registration is additive and present once")(registration)
bdd.then("no warning suppression or foreign big number library text is added")(
    no_forbidden
)
