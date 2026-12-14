"""BDD bridge to the supplemental Big.Primality predicates and the replay.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import time
import test_bdd_big_foundation as foundation
import test_bdd_big_primality_basics as basics
import test_bdd_big_primality_core as core
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_primality_supplemental.feature")
SUPPLEMENTAL = {
    "is_chen_prime": "Is_Chen_Prime",
    "is_delicate_prime": "Is_Delicate_Prime",
    "is_frobenius_khashin_pseudoprime": "Is_Frobenius_Khashin_Pseudoprime",
    "is_frobenius_pseudoprime": "Is_Frobenius_Pseudoprime",
    "is_frobenius_underwood_pseudoprime": "Is_Frobenius_Underwood_Pseudoprime",
    "is_gaussian_prime": "Is_Gaussian_Prime",
    "is_perrin_pseudoprime": "Is_Perrin_Pseudoprime",
    "is_safe_prime": "Is_Safe_Prime",
}
FIXTURES = foundation.ROOT / "tests/fixtures"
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
# Justification: reuse the core step that checks the seeded native comparison.
then("2000 seeded values below 2**63 agree with the native Is_Prime")(core.seeded)
# Justification: reuse the basics check of the named skip comments.
then("every skipped row is named in a source comment with line and reason")(basics.skip_comment)
def fixture_rows(name):
    lines = (FIXTURES / name).read_text().splitlines()
    return [x.split("\t") for x in lines if x and not x.startswith("#")]
# Justification: criterion 1 needs the 15 earlier and 8 new names in the specification.
@then("the specification declares all 23 functions with native Ada names")
def declared_all(scope):
    spec = core.SPEC.read_text()
    names = list(SUPPLEMENTAL.values()) + [
        "Lucas_Sequence", "Is_Lucas_Pseudoprime",
        "Is_Strong_Lucas_Pseudoprime", "Is_Extra_Strong_Lucas_Pseudoprime",
        "Is_Almost_Extra_Strong_Lucas_Pseudoprime", "Is_Pseudoprime",
        "Is_Strong_Pseudoprime", "Is_Euler_Pseudoprime",
        "Is_Euler_Plumb_Pseudoprime", "Is_BPSW_Prime", "Is_Prime",
        "Is_Prob_Prime", "Is_Mersenne_Prime", "Next_Prime", "Prev_Prime",
    ]
    assert len(set(names)) == 23
    for name in names:
        assert re.search(rf"function {name}\b", spec), name
# Justification: criterion 2 needs every supplemental row replayed, none skipped.
@then("every row of the eight supplemental functions is replayed and none is skipped")
def supplemental_replayed(completed):
    output = basics.assert_passed(completed)
    assert "OK Big primality : complete fixtures" in output, output
    source = basics.UNIT.read_text()
    assert 'Fixture_Support.Load ("bigint_moretests")' in source
    for name in SUPPLEMENTAL:
        assert f'"{name}"' in source, name
    selected = [r for r in fixture_rows("bigint_moretests.tsv")
                if r[0] in SUPPLEMENTAL]
    assert len(selected) == 240
# Justification: criterion 3 reconciles the row counts of both fixture files.
@then("one replay line shows replayed=2545 skipped=5 and they sum to 2550")
def accounting(completed):
    output = basics.assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_primality replayed=2545 skipped=5"], lines
    assert 2545 + 5 == 2310 + 240
# Justification: the counts of the unit must match the rows of the fixture files.
@then("the selected rows of each fixture file equal the rows the unit expects")
def selected_counts():
    primality = fixture_rows("bigint_primality.tsv")
    assert len(primality) == 2310
    source = basics.UNIT.read_text()
    assert "Primality_Rows : constant := 2_310;" in source
    assert "Supplemental_Rows : constant := 240;" in source
# Justification: criterion 4 bounds the whole unit run to one minute.
@then("the Big primality tests pass within one minute")
def within_minute(runner):
    start = time.monotonic()
    basics.assert_passed(basics.run_primality(runner))
    assert time.monotonic() - start < 60
