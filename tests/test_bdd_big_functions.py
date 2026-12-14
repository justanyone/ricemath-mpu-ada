"""BDD bridge to the checked Ada Big.Functions compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_functions.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_functions.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-functions.ads"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Abundance", "Aliquot_Sum", "Crootint", "Dedekind_Psi", "Exp_Mangoldt",
    "Inverse_Totient", "Jordan_Totient", "Liouville", "Powerfree_Part",
    "Prime_Signature", "Ramanujan_Sum", "Remove_Factors",
    "Remove_Factors_Exp", "Sopf", "Sopfr", "Squarefree_Kernel",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big functions test case of the shared runner.
@when("the Big functions suite runs", target_fixture="completed")
def run_functions(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big functions"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the functions change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-primality.ads",
         "src/math_prime_util-big-factor.ads",
         "src/math_prime_util-big-factor.adb",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 16 names in the specification.
@then("the specification declares all 16 arithmetic operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 16
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=197 skipped=0 and they sum to 197")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_functions replayed=197 skipped=0"], lines
    assert 197 + 0 == 197
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_functions.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_functions.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 197
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 197;" in source
    assert 'Fixture_Support.Load ("bigint_functions")' in source
# Justification: criterion 3 bounds the whole unit run to one minute.
@then("the two Big functions tests pass within one minute")
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_functions(runner))
    assert time.monotonic() - start < 60
# Justification: the foundation files stay unchanged and registration is additive.
@then("the foundation files and the functions suite registration keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Functions;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Functions.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or GMP text is added by the functions files")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp", re.I)
    for name in ("src/math_prime_util-big-functions.ads",
                 "src/math_prime_util-big-functions.adb",
                 "tests/src/compat_big_functions.ads",
                 "tests/src/compat_big_functions.adb"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
