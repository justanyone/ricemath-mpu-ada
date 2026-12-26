"""BDD bridge to the checked Ada Big.Predicates compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_predicates.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_predicates.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-predicates.ads"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Is_Almost_Prime", "Is_Cyclic", "Is_Fundamental", "Is_Omega_Prime",
    "Is_Perfect_Number", "Is_Perfect_Power", "Is_Powerfree", "Is_Powerful",
    "Is_Practical", "Is_Prime_Power", "Is_Rough", "Is_Semiprime",
    "Is_Smooth", "Is_Sum_Of_Squares", "Is_Totient",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big predicates test case of the shared runner.
@when("the Big predicates suite runs", target_fixture="completed")
def run_predicates(runner):
    return run_case(runner, "Big predicates")
def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the predicates change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-primality.ads",
         "src/math_prime_util-big-primality.adb",
         "src/math_prime_util-big-factor.ads",
         "src/math_prime_util-big-factor.adb",
         "src/math_prime_util-big-functions.ads",
         "src/math_prime_util-big-functions.adb",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 15 names in the specification.
@then("the specification declares all 15 predicate operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 15
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=2679 skipped=0 and they sum to 2679")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_predicates replayed=2679 skipped=0"], lines
    assert 2679 + 0 == 2679
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_predicates.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_predicates.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 2679
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 2_679;" in source
    assert 'Fixture_Support.Load ("bigint_predicates")' in source
# Justification: criterion 3 bounds each compat unit run to one minute.
@then("the three Big compat units each pass within one minute")
def within_minute(runner):
    total = 0.0
    for name, tests in (("Big factor", 4), ("Big functions", 2),
                        ("Big predicates", 2)):
        start = time.monotonic()
        assert_passed(run_case(runner, name), tests)
        seconds = time.monotonic() - start
        print(f"compat unit {name} seconds={seconds:.1f}")
        assert seconds < 60
        total += seconds
    print(f"compat units combined seconds={total:.1f}")
# Justification: the foundation files stay unchanged and registration is additive.
@then("the foundation, primality and factor files and the predicates suite registration keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Predicates;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Predicates.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or GMP text is added by the predicates files")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp", re.I)
    for name in ("src/math_prime_util-big-predicates.ads",
                 "src/math_prime_util-big-predicates.adb",
                 "tests/src/compat_big_predicates.ads",
                 "tests/src/compat_big_predicates.adb"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
