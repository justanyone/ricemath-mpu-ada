"""BDD bridge to the checked Ada Big.Combinat compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_combinat.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_combinat.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-combinat.ads"
BODY = foundation.ROOT / "src/math_prime_util-big-combinat.adb"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Bell_Number", "Bernfrac", "Catalan_Number", "Falling_Factorial",
    "Fubini", "Harmfrac", "Multifactorial", "Numtoperm", "Partitions",
    "Partitionsq", "Permtonum", "Ramanujan_Tau", "Rising_Factorial",
    "Stirling", "Subfactorial",
)
OWN_FILES = (
    "src/math_prime_util-big-combinat.ads",
    "src/math_prime_util-big-combinat.adb",
    "tests/src/compat_big_combinat.ads",
    "tests/src/compat_big_combinat.adb",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big combinat test case of the shared runner.
@when("the Big combinat suite runs", target_fixture="completed")
def run_combinat(runner):
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(runner), "Big combinat"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
    done.seconds = time.monotonic() - start
    return done
# Justification: only the working diff against the index is available offline.
@when("the combinatorics change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 15 names in the specification.
@then("the specification declares all 15 combinatorics operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 15
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: neither protected specification may change.
@then("the protected foundation files are unchanged")
def protected(scope):
    assert scope.stdout == ""
# Justification: the runner output must show every test of the suite passed.
@then("both tests of the suite pass")
def both_pass(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=221 skipped=0 and they sum to 221")
def accounting(completed):
    lines = [x for x in completed.stdout.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_combinat replayed=221 skipped=0"], lines
    assert 221 + 0 == 221
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_combinat.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_combinat.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 221
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 221;" in source
    assert 'Fixture_Support.Load ("bigint_combinat")' in source
# Justification: criterion 4 forbids hidden warnings in the new files.
@then("the combinat files carry no warning suppression")
def no_suppression():
    pattern = re.compile(r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)", re.I)
    for name in OWN_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name
# Justification: registration in all_suites must be exactly the two added lines.
@then("the combinat suite is registered once in all_suites")
def registered():
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Combinat;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Combinat.Suite);") == 1
# Justification: criterion 5 bounds each new test run to one minute.
@then("the suite finishes within one minute")
def within_minute(completed):
    print(f"compat unit Big combinat seconds={completed.seconds:.1f}")
    assert completed.seconds < 60
# Justification: criterion 5 asks for a justification on every new step.
@then("every step definition of this module has a justification comment")
def justified():
    lines = (foundation.ROOT / "tests/test_bdd_big_combinat.py").read_text().splitlines()
    for number, line in enumerate(lines):
        if line.startswith(("@given", "@when", "@then", "given(")):
            assert lines[number - 1].startswith("# Justification:"), number
# Justification: criterion 6 forbids the GMP name and new dependencies.
@then("no GMP text or dependency is added by the combinat files")
def no_forbidden():
    for name in OWN_FILES:
        assert not re.search("gmp", (foundation.ROOT / name).read_text(), re.I), name
