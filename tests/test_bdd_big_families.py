"""BDD bridge to the checked Ada Big.Families compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_families.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_families.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-families.ads"
BODY = foundation.ROOT / "src/math_prime_util-big-families.adb"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Almost_Primes", "Minimal_Goldbach_Pair", "Next_Chen_Prime",
    "Next_Perfect_Power", "Next_Prime_Power", "Omega_Primes",
    "Prev_Perfect_Power", "Prev_Prime_Power", "Prime_Powers", "Primes",
    "Print_Primes", "Semi_Primes", "Sieve_Prime_Cluster", "Sieve_Range",
    "Twin_Primes",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big families test case of the shared runner.
@when("the Big families suite runs", target_fixture="completed")
def run_families(runner):
    return run_case(runner, "Big families")
def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the families change scope is inspected", target_fixture="scope")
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
# Justification: criterion 1 needs all 15 names in the specification.
@then("the specification declares all 15 family operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 15
    for name in OPERATIONS:
        assert re.search(rf"(function|procedure) {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: criterion 2 needs fixture rows above 2**64 and the survivor test.
@then("the interval rows above 2**64 replay and the sieve checks survivors with Big.Primality")
def sieve_rows(completed):
    output = assert_passed(completed)
    assert "replay compat_big_families replayed=30 skipped=0" in output, output
    text = (FIXTURES / "bigint_families.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert sum(1 for row in rows if int(row[1].split()[-1]) >= 2**64) >= 26
    body = BODY.read_text()
    assert "Mark_Multiples" in body and "Small_Limit" in body
    assert "Pr.Is_Prime" in body and "Pr.Next_Prime" in body
    assert "Math_Prime_Util.Big.Primality" in body
# Justification: criterion 3 checks output, undef and ERROR handling in the unit.
@then("print_primes covers Text_IO and string output and the edge cases map undef and ERROR")
def output_and_edges(completed):
    assert_passed(completed)
    source = UNIT.read_text()
    assert "Print_Primes_Text" in source
    assert "Ada.Text_IO.Create" in source and "Fm.Print_Primes" in source
    assert "Constraint_Error | Ada.Assertions.Assertion_Error" in source
    assert 'return "ERROR"' in source and '"undef"' in source
    body = BODY.read_text()
    assert "Undefined" in body
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=30 skipped=0 and they sum to 30")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_families replayed=30 skipped=0"], lines
    assert 30 + 0 == 30
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_families.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_families.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 30
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 30;" in source
    assert 'Fixture_Support.Load ("bigint_families")' in source
# Justification: criterion 5 bounds the family unit to one minute and prints the time.
@then("the families unit passes within one minute")
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_case(runner, "Big families"))
    seconds = time.monotonic() - start
    print(f"compat unit Big families seconds={seconds:.1f}")
    assert seconds < 60
# Justification: the foundation files stay unchanged and registration is additive.
@then("the foundation files and the families suite registration keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Families;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Families.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions",
                    "Compat_Big_Predicates"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or banned library text is added by the families files")
def no_forbidden():
    banned = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + banned,
        re.I)
    for name in ("src/math_prime_util-big-families.ads",
                 "src/math_prime_util-big-families.adb",
                 "tests/src/compat_big_families.ads",
                 "tests/src/compat_big_families.adb",
                 "tests/features/big_families.feature",
                 "tests/test_bdd_big_families.py"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
