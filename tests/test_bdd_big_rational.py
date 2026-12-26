"""BDD bridge to the checked Ada Big.Rational compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_rational.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_rational.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-rational.ads"
BODY = foundation.ROOT / "src/math_prime_util-big-rational.adb"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Calkin_Wilf_N", "Contfrac", "Convergents", "Farey_Rank",
    "From_Contfrac", "Next_Calkin_Wilf", "Next_Farey", "Next_Stern_Brocot",
    "Nth_Calkin_Wilf", "Nth_Stern_Brocot", "Nth_Stern_Diatomic",
    "Stern_Brocot_N",
)
OWN_FILES = (
    "src/math_prime_util-big-rational.ads",
    "src/math_prime_util-big-rational.adb",
    "tests/src/compat_big_rational.ads",
    "tests/src/compat_big_rational.adb",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big rational"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big rational test case of the shared runner.
@when("the Big rational suite runs", target_fixture="completed")
def run_rational(runner):
    return run_case(runner)
# Justification: criterion 6 times the same case with a monotonic clock.
@when("the Big rational suite is timed", target_fixture="timed")
def run_timed(runner):
    start = time.monotonic()
    completed = run_case(runner)
    seconds = time.monotonic() - start
    print(f"compat unit Big rational seconds={seconds:.1f}")
    return completed, seconds
def assert_passed(completed, tests=3):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the rational change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-primality.ads",
         "src/math_prime_util-big-primality.adb",
         "src/math_prime_util-big-factor.ads",
         "src/math_prime_util-big-factor.adb",
         "src/math_prime_util-big-functions.ads",
         "src/math_prime_util-big-functions.adb",
         "src/math_prime_util-big-predicates.ads",
         "src/math_prime_util-big-predicates.adb",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 12 names in the specification.
@then("the specification declares all 12 rational operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 12
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Ada.Numerics.Big_Numbers.Big_Integers" not in spec
# Justification: the protected files must stay unchanged by this row.
@then("the foundation, primality, factor, functions and predicates files keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
# Justification: criterion 2 needs the three tests of the unit to pass.
@then("the three rational tests pass")
def three_pass(completed):
    assert_passed(completed)
# Justification: the replay output must name the table that was replayed.
@then("the replay output names the 44 rows of bigint_rational.tsv")
def names_rows(completed):
    output = completed.stdout + completed.stderr
    assert "replay compat_big_rational replayed=44 skipped=0" in output
    assert "bigint_rational" in UNIT.read_text()
# Justification: criterion 3 counts the farey_rank rows of the one-integer table.
@then("the farey rank replay covers the 72 rows of bigint_oneint.tsv")
def farey_rows(completed):
    output = assert_passed(completed)
    assert "farey_rank oneint rows= 72" in output, output
    text = (FIXTURES / "bigint_oneint.tsv").read_text().splitlines()
    rows = [x for x in text if x.startswith("farey_rank\t")]
    assert len(rows) == 72
    assert "Farey_Rows : constant := 72;" in UNIT.read_text()
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=44 skipped=0 and they sum to 44")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_rational replayed=44 skipped=0"], lines
    assert 44 + 0 == 44
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_rational.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_rational.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 44
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 44;" in source
    assert 'Fixture_Support.Load ("bigint_rational")' in source
# Justification: criterion 5 needs the registration to be one added pair of lines.
@then("the suite registration is additive and present once")
def registration(scope):
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Rational;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Rational.Suite);") == 1
    assert scope.stdout == ""
# Justification: the gate builds with warnings as errors; here no hiding is allowed.
@then("no warning suppression is used by the rational files")
def no_suppression():
    pattern = re.compile(r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)", re.I)
    for name in OWN_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name
# Justification: criterion 6 bounds the test case to one minute.
@then("each rational test unit passes within one minute")
def within_minute(timed):
    completed, seconds = timed
    assert_passed(completed)
    assert seconds < 60
# Justification: criterion 6 demands a one-line justification for each step.
@then("every step of the rational bridge has a justification comment")
def justified():
    lines = (foundation.ROOT / "tests/test_bdd_big_rational.py").read_text().splitlines()
    steps = [i for i, x in enumerate(lines)
             if re.match(r"@(when|then)\(", x) or re.match(r"given\(", x)]
    assert len(steps) >= 10
    for i in steps:
        assert lines[i - 1].startswith("# Justification: "), lines[i]
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, state file or forbidden library text is added by the rational files")
def no_forbidden(scope):
    pattern = re.compile("g" + "mp|pragma Unref" + "erenced", re.I)
    for name in OWN_FILES + ("tests/features/big_rational.feature",
                             "tests/test_bdd_big_rational.py"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
    assert scope.stdout == ""
