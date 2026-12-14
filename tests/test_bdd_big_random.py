"""BDD bridge to the Ada Big.Random unit: seeded integers and prime generators.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
from pytest_bdd import given, scenarios, then, when
import test_bdd_big_foundation as foundation
scenarios("features/big_random.feature")
ROOT = foundation.ROOT
SPEC = ROOT / "src/math_prime_util-big-random.ads"
BODY = ROOT / "src/math_prime_util-big-random.adb"
UNIT = ROOT / "tests/src/compat_big_random.adb"
FIXTURE = ROOT / "tests/fixtures/bigint_random.tsv"
FUNCTIONS = (
    "Miller_Rabin_Random", "Random_Factored_Integer", "Random_Nbit_Prime",
    "Random_Ndigit_Prime", "Random_Prime", "Random_Safe_Prime",
    "Random_Semiprime", "Random_Strong_Prime",
    "Random_Unrestricted_Semiprime", "Urandomb", "Urandomm", "Urandomr",
)
NAMED_SKIPS = (23,)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big random"],
        cwd=ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big random test case of the shared runner.
@when("the Big random suite runs", target_fixture="completed")
def run_random(runner):
    return run_case(runner)
def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
def fixture_rows():
    """Return every data row of the fixture as (line number, function, args, result)."""
    rows = []
    for number, line in enumerate(FIXTURE.read_text().splitlines(), 1):
        if line and not line.startswith("#"):
            parts = line.split("\t")
            rows.append((number, parts[0], parts[1].split(" "), parts[2:]))
    return rows
# Justification: criterion 1 needs the 12 functions of the fixture in the specification.
@then("the specification declares the 12 random functions of the fixture under their native names")
def declared():
    spec = SPEC.read_text()
    names = {r[1] for r in fixture_rows()}
    assert names == {n.lower() for n in FUNCTIONS}, names
    for name in FUNCTIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: a green run of both tests proves that a client compiles and calls the API.
@then("the suite passes with both of its tests")
def both_tests(completed):
    assert_passed(completed)
# Justification: the replay line counts the rows that were compared with the oracle.
@then("every replayed row of the random fixture equals its oracle value")
def replayed(completed):
    output = assert_passed(completed)
    rows = fixture_rows()
    assert len(rows) == 25, len(rows)
    wanted = len(rows) - len(NAMED_SKIPS)
    assert f"replayed={wanted} skipped={len(NAMED_SKIPS)}" in output, output
    assert "Check_Row (\"bigint_random.tsv\", C, Compute (C))" in UNIT.read_text()
# Justification: the source check keeps the one ChaCha stream of Math_Prime_Util.Random.
@then("the code reads its bytes from Math_Prime_Util.Random and holds no second generator")
def one_generator():
    body = BODY.read_text()
    spec = SPEC.read_text()
    assert "with Math_Prime_Util.Random;" in spec
    assert "R.Random_Bytes (G, Data)" in body
    assert "R.Urandomb (G, Bits, Native)" in body
    assert "R.Urandomm (G, To_U64 (N), Native)" in body
    for text in (body, spec):
        assert not re.search(r"chacha|quarter|rotate_left|csrand|irand",
                             text, re.IGNORECASE)
# Justification: criterion 3 needs the fixture inventory recomputed outside the Ada unit.
@then("the compatibility unit accounts for all 25 rows of the random fixture")
def accounted(completed):
    output = assert_passed(completed)
    rows = fixture_rows()
    assert len(rows) == 25, rows
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 25;" in source
    assert "count bigint_random.tsv replayed=24 skipped=1" in output, output
    assert "for C of Rows loop" in source
    assert output.count("replay compat_big_random ") == 1, output
# Justification: each named skip carries its path, line number and reason.
@then("every skip states its fixture path, line number and reason")
def skips(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(lines) == len(NAMED_SKIPS), lines
    for line, number in zip(lines, NAMED_SKIPS):
        assert line.startswith(f"skip bigint_random.tsv:{number} "), line
        assert "MPU075_PP_SAFE_INTERNAL" in line, line
    rows = {r[0]: r for r in fixture_rows()}
    for number in NAMED_SKIPS:
        assert rows[number][1] == "random_safe_prime"
        assert rows[number][3] == ["ERROR"], rows[number]
    source = UNIT.read_text()
    assert "Skip bigint_random.tsv:23 (MPU075_PP_SAFE_INTERNAL)" in source
# Justification: the count line of bigint_random.tsv carries N replayed and M skipped, and N + M is 25.
@then("the count line of the random fixture reports totals that add up to 25")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines()
             if x.startswith("count bigint_random.tsv ")]
    assert len(lines) == 1, lines
    match = re.fullmatch(
        r"count bigint_random.tsv replayed=(\d+) skipped=(\d+)", lines[0])
    assert match, lines
    assert int(match.group(1)) + int(match.group(2)) == 25, lines
# Justification: criterion 4 bounds the unit run to one minute and prints the time.
@then("the unit passes within one minute and prints its measured time")
def within_minute(runner):
    start = time.monotonic()
    completed = run_case(runner)
    seconds = time.monotonic() - start
    output = assert_passed(completed)
    print(f"compat unit Big random seconds={seconds:.1f}")
    assert re.search(r"^timing replay seconds=\s*\d+", output,
                     re.IGNORECASE | re.MULTILINE), output
    assert seconds < 60
# Justification: only the working diff against the index is available offline.
def protected_diff():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "tests/src/big_fixture_support.ads", "tests/fixtures",
         "alire.toml", "alire.lock", "tests/alire.toml", "tests/alire.lock",
         "src/petri", "net"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )
# Justification: the foundation files and fixtures stay unchanged and registration is additive.
@then("the earlier Big files, fixtures and suite registration keep their scope")
def scope_files():
    assert protected_diff().stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Random;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Random.Suite);") == 1
# Justification: inspect only the files this row changes for forbidden constructs.
@then("no warning suppression, big-number library text or Petri net change is added by the random code")
def no_forbidden():
    # The forbidden library name is assembled so that this file does not hold it.
    library = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + library,
        re.IGNORECASE)
    for name in ("src/math_prime_util-big-random.ads",
                 "src/math_prime_util-big-random.adb",
                 "tests/src/compat_big_random.ads",
                 "tests/src/compat_big_random.adb",
                 "tests/test_bdd_big_random.py",
                 "tests/features/big_random.feature"):
        assert not pattern.search((ROOT / name).read_text()), name
