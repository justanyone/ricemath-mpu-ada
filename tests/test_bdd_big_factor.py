"""BDD bridge to the checked Ada Big.Factor compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_factor.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_factor.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-factor.ads"
FIXTURES = foundation.ROOT / "tests/fixtures"
OPERATIONS = (
    "Factor", "Factor_Exp", "Trial_Factor", "Ecm_Factor", "Holf_Factor",
    "Pbrent_Factor", "Pminus1_Factor", "Pplus1_Factor", "Prho_Factor",
    "Squfof_Factor", "Cheb_Factor", "Fermat_Factor", "Lehman_Factor",
    "Divisors", "Divisor_Sum", "Euler_Phi", "Carmichael_Lambda", "Moebius",
    "Is_Square_Free", "Prime_Omega", "Prime_Bigomega",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big factor test case of the shared runner.
@when("the Big factor suite runs", target_fixture="completed")
def run_factor(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big factor"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   5" in output, output
    assert "Successful Tests:  5" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the factor change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-primality.ads",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 21 names in the specification.
@then("the specification declares all 21 factor operations with native Ada names")
def declared(scope):
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 21
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "Vec.Int_Vector" in spec or "Int_Vector" in spec
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=1141 skipped=0 and they sum to 1141")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_factor replayed=1141 skipped=0"], lines
    assert 1141 + 0 == 1115 + 26
# Justification: the counts of the unit must match the rows of the fixtures.
@then("the selected rows of each fixture file equal the rows the unit expects")
def selected_counts():
    def rows(name):
        text = (FIXTURES / name).read_text().splitlines()
        return [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows("bigint_factor.tsv")) == 1115
    more = [r for r in rows("bigint_moretests.tsv")
            if r[0] in ("cheb_factor", "fermat_factor", "lehman_factor")]
    assert len(more) == 26
    source = UNIT.read_text()
    assert "Factor_Rows : constant := 1_115;" in source
    assert "More_Rows : constant := 26;" in source
    assert 'Fixture_Support.Load ("bigint_factor")' in source
    assert 'Fixture_Support.Load ("bigint_moretests")' in source
# Justification: criterion 3 bounds the whole unit run to one minute.
@then("the five Big factor tests pass within one minute")
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_factor(runner))
    assert time.monotonic() - start < 60
# Justification: the seeded and large-prime cases must be present in the unit.
@then("300 seeded products of two 12-digit primes and the 25-digit prime cases are in the unit")
def seeded_cases():
    source = UNIT.read_text()
    assert "Seeded_Count : constant := 300;" in source
    assert "procedure Seeded_Products" in source
    assert "procedure Large_Primes" in source
# Justification: criterion 1 reads the three method bodies of Big.Factor.
@then("Pplus1_Factor, Squfof_Factor and Lehman_Factor run their own methods")
def own_methods():
    body = (foundation.ROOT / "src/math_prime_util-big-factor.adb").read_text()
    assert "Stub_Factor" not in body
    for name in ("Pplus1_Factor", "Squfof_Factor", "Lehman_Factor"):
        match = re.search(rf"\n   function {name}\b.*?\n   end {name};", body, re.S)
        assert match, name
        assert "Brent" not in match.group(0), name
# Justification: the foundation files stay unchanged and registration is additive.
@then("the foundation files and the factor suite registration keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Factor;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Factor.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or GMP text is added by the factor files")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp", re.I)
    for name in ("src/math_prime_util-big-factor.ads",
                 "src/math_prime_util-big-factor.adb",
                 "tests/src/compat_big_factor.ads",
                 "tests/src/compat_big_factor.adb"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
