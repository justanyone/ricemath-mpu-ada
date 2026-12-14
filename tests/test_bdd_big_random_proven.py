"""BDD bridge to the Ada Big.Random unit: seeded proven-prime generators.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
from pytest_bdd import given, scenarios, then, when
import test_bdd_big_foundation as foundation
import test_bdd_big_random as ordinary
scenarios("features/big_random_proven.feature")
ROOT = foundation.ROOT
SPEC = ROOT / "src/math_prime_util-big-random.ads"
BODY = ROOT / "src/math_prime_util-big-random.adb"
UNIT = ROOT / "tests/src/compat_big_random.adb"
FIXTURES = (ROOT / "tests/fixtures/bigint_random.tsv",
            ROOT / "tests/fixtures/bigint_random_proven.tsv")
PROVEN = (
    "Random_Maurer_Prime", "Random_Maurer_Prime_With_Cert",
    "Random_Proven_Prime", "Random_Proven_Prime_With_Cert",
    "Random_Shawe_Taylor_Prime", "Random_Shawe_Taylor_Prime_With_Cert",
)
FUNCTIONS = ordinary.FUNCTIONS + PROVEN
ROWS = (25, 42)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: reuse the Big random run of the ordinary random bridge.
when("the Big random suite runs", target_fixture="completed")(ordinary.run_random)
# Justification: reuse the two-test pass check of the ordinary random bridge.
then("the suite passes with both of its tests")(ordinary.both_tests)
# Justification: reuse the source check of the one Math_Prime_Util.Random stream.
then("the code reads its bytes from Math_Prime_Util.Random and holds no second generator")(
    ordinary.one_generator)
# Justification: reuse the named-skip check; the proven fixture adds no skip.
then("every skip states its fixture path, line number and reason")(ordinary.skips)
# Justification: reuse the one-minute run with its printed time.
then("the unit passes within one minute and prints its measured time")(
    ordinary.within_minute)
# Justification: reuse the scope check of the foundation files, fixtures and registration.
then("the earlier Big files, fixtures and suite registration keep their scope")(
    ordinary.scope_files)
def rows(path):
    """Return every data row of a fixture as (line number, function, args, result)."""
    found = []
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if line and not line.startswith("#"):
            parts = line.split("\t")
            found.append((number, parts[0], parts[1].split(" "), parts[2:]))
    return found
# Justification: criterion 1 needs the 18 functions of both fixtures in the specification.
@then("the specification declares the 18 random functions of both fixtures under their native names")
def declared():
    spec = SPEC.read_text()
    names = {r[1] for path in FIXTURES for r in rows(path)}
    assert len(FUNCTIONS) == 18
    assert names == {n.lower() for n in FUNCTIONS}, names
    for name in FUNCTIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the count lines show that every row of both fixtures was compared.
@then("every replayed row of both random fixtures equals its oracle value")
def replayed(completed):
    output = ordinary.assert_passed(completed)
    assert "count bigint_random.tsv replayed=24 skipped=1" in output, output
    assert "count bigint_random_proven.tsv replayed=42 skipped=0" in output, output
    source = UNIT.read_text()
    assert 'Check_Row ("bigint_random_proven.tsv", C, Compute_Proven (C))' in source
# Justification: the fixture holds only the prime, so the unit verifies each certificate.
@then("every certificate row is verified by Big.Proving")
def certificates(completed):
    ordinary.assert_passed(completed)
    certified = [r for r in rows(FIXTURES[1]) if r[1].endswith("_with_cert")]
    assert len(certified) == 21, certified
    source = UNIT.read_text()
    assert "Math_Prime_Util.Big.Proving.Verify_Prime (Item.Certificate)" in source
    assert "if Certificate_Holds (Item, Kind) then Image (Item.Value)" in source
    body = BODY.read_text()
    assert "Bp.Verify_Prime (Text)" in body
    assert '"BLS3"' in body and '"Pocklington"' in body
# Justification: criterion 7 asks a source search for a second ChaCha implementation.
@then("only Math_Prime_Util.Random holds ChaCha code")
def one_chacha():
    holders = sorted(p.name for p in (ROOT / "src").glob("*.ad[sb]")
                     if re.search("chacha", p.read_text(), re.IGNORECASE))
    assert holders == ["math_prime_util-random.adb"], holders
# Justification: criterion 3 needs both fixture inventories recomputed outside the Ada unit.
@then("the compatibility unit accounts for all 25 and 42 rows of both random fixtures")
def accounted(completed):
    output = ordinary.assert_passed(completed)
    assert tuple(len(rows(path)) for path in FIXTURES) == ROWS
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 25;" in source
    assert "Proven_Rows : constant := 42;" in source
    assert "for C of Proven loop" in source
    assert output.count("replay compat_big_random ") == 1, output
# Justification: the single summary line carries N replayed and M skipped, and N + M is 67.
@then("the single replay line reports totals that add up to 67")
def accounting(completed):
    output = ordinary.assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert len(lines) == 1, lines
    match = re.fullmatch(
        r"replay compat_big_random replayed=(\d+) skipped=(\d+)", lines[0])
    assert match, lines
    assert int(match.group(1)) + int(match.group(2)) == 67, lines
    assert "Total_Rows : constant := Expected_Rows + Proven_Rows;" in UNIT.read_text()
# Justification: inspect the files this row changes for forbidden constructs and new crates.
@then("no warning suppression, big-number library text, new crate or Petri net change is added by the proven-prime code")
def no_forbidden():
    # The forbidden library name is assembled so that this file does not hold it.
    library = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + library,
        re.IGNORECASE)
    for name in ("src/math_prime_util-big-random.ads",
                 "src/math_prime_util-big-random.adb",
                 "src/math_prime_util-random_primes.ads",
                 "src/math_prime_util-random_primes.adb",
                 "tests/src/compat_big_random.adb",
                 "tests/test_bdd_big_random_proven.py",
                 "tests/features/big_random_proven.feature"):
        assert not pattern.search((ROOT / name).read_text()), name
    crates = sorted(str(p.relative_to(ROOT)) for p in ROOT.rglob("alire.toml")
                    if "alire" not in p.relative_to(ROOT).parts[:-1])
    assert crates == ["alire.toml", "bench/alire.toml", "tests/alire.toml"], crates
    assert ordinary.protected_diff().stdout == ""
