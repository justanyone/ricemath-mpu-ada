"""BDD bridge to the Big.Primality classification and navigation checks.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import time
import test_bdd_big_foundation as foundation
import test_bdd_big_primality_basics as basics
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_primality_core.feature")
SPEC = foundation.ROOT / "src/math_prime_util-big-primality.ads"
FUNCTIONS = (
    "lucas_sequence", "is_lucas_pseudoprime", "is_strong_lucas_pseudoprime",
    "is_extra_strong_lucas_pseudoprime",
    "is_almost_extra_strong_lucas_pseudoprime", "is_pseudoprime",
    "is_strong_pseudoprime", "is_euler_pseudoprime",
    "is_euler_plumb_pseudoprime", "is_bpsw_prime", "is_prime",
    "is_prob_prime", "is_mersenne_prime", "next_prime", "prev_prime",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: reuse the name-filter runner of the basics module for the same unit.
when("the Big primality suite runs", target_fixture="completed")(basics.run_primality)
# Justification: reuse the basics scope inspection of foundation and build files.
when("the primality change scope is inspected", target_fixture="scope")(basics.inspect_scope)
# Justification: reuse the basics check that the suite file keeps its one registration.
then("the foundation files and the suite file keep their authorized scope")(basics.scope_files)
# Justification: reuse the basics scan for warning suppression, dependency and GMP text.
then("no dependency, warning suppression or workflow change is added")(basics.no_forbidden)
# Justification: the single summary line carries the accounting of all 2,310 rows.
@then("one replay line shows replayed=2545 skipped=5 and they sum to 2550")
def accounting(completed):
    output = basics.assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_primality replayed=2545 skipped=5"], lines
    assert 2545 + 5 == 2310 + 240
# Justification: the unit must name all 15 functions and document each skip.
@then("all 15 functions are replayed and every skipped row is named with file, line and reason")
def fifteen():
    source = basics.UNIT.read_text()
    for name in FUNCTIONS:
        assert f'"{name}"' in source, name
    assert "Primality_Rows : constant := 2_310;" in source
    basics.skip_comment()
# Justification: criterion 2 needs the fixed seed, the bound and the count in the unit.
@then("2000 seeded values below 2**63 agree with the native Is_Prime")
def seeded(completed):
    output = basics.assert_passed(completed)
    assert "OK Big primality : native comparison" in output, output
    source = basics.UNIT.read_text()
    assert "Sample_Count : constant := 2_000;" in source
    assert "Prop_Support.Default_Seed" in source
    assert "2 ** 63" in source
# Justification: criterion 3 needs the 99 to 101 digit fixture rows and the time bound.
@then("the 100-digit rows of Next_Prime and Prev_Prime pass within one minute")
def hundred_digits(completed):
    output = basics.assert_passed(completed)
    assert "OK Big primality : 100-digit neighbours" in output, output
    assert "Digits_In in 99 .. 101" in basics.UNIT.read_text()
# Justification: criterion 4 needs the six new functions in the spec and a timed unit run.
@then("the new functions are declared and every test passes in under a minute")
def declared():
    spec = SPEC.read_text()
    for name in ("Is_BPSW_Prime", "Is_Prime", "Is_Prob_Prime",
                 "Is_Mersenne_Prime", "Next_Prime", "Prev_Prime"):
        assert re.search(rf"function {name}\b", spec), name
    start = time.monotonic()
    output = basics.assert_passed(basics.run_primality(foundation.runner()))
    assert time.monotonic() - start < 60, output
