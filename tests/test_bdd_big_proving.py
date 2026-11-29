"""BDD bridge to the Ada Big.Proving unit: proofs, certificates, verification.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time

from pytest_bdd import given, scenarios, then, when

import test_bdd_big_foundation as foundation
from bdd_steps import run_selected

scenarios("features/big_proving.feature")
ROOT = foundation.ROOT
SPEC = ROOT / "src/math_prime_util-big-proving.ads"
FIXTURE = ROOT / "tests/fixtures/bigint_proving.tsv"
FILES = (
    "src/math_prime_util-big-proving.ads",
    "src/math_prime_util-big-proving.adb",
    "tests/src/compat_big_proving.ads",
    "tests/src/compat_big_proving.adb",
    "tests/test_bdd_big_proving.py",
    "tests/features/big_proving.feature",
)
FUNCTIONS = (
    "Is_Aks_Prime", "Is_Provable_Prime", "Is_Provable_Prime_With_Cert",
    "Prime_Certificate", "Verify_Prime",
)
TESTS = 3


# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)


def run_case(runner):
    return run_selected(runner, "Big proving")


def passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {TESTS}" in output, output
    assert f"Successful Tests:  {TESTS}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


def fixture_rows():
    """Every data row of the fixture as (line number, function, args, result)."""
    rows = []
    for number, line in enumerate(FIXTURE.read_text().splitlines(), 1):
        if line and not line.startswith("#"):
            function, args, result = line.split("\t")
            rows.append((number, function, args.split(" "), result))
    return rows


def ecpp_lines():
    """Fixture lines of the certificates of an ECPP kind, found from the text."""
    return [n for n, f, args, _ in fixture_rows()
            if f == "verify_prime" and "Type~ECPP" in args[0]]


# Justification: run only the Big proving test case of the shared runner.
@when("the Big proving suite runs", target_fixture="completed")
def run_proving(runner):
    return run_case(runner)


# Justification: criterion 1 needs the five public names in the specification.
@then("the specification declares Is_Aks_Prime, Is_Provable_Prime, Is_Provable_Prime_With_Cert, Prime_Certificate and Verify_Prime")
def declared():
    spec = SPEC.read_text()
    for name in FUNCTIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Optional_Big" not in spec or "Undefined" in spec


# Justification: the native tier is the oracle for the numbers it can answer.
@then("the proving unit agrees with the native tier for every number up to 300")
def native_agreement(completed):
    output = passed(completed)
    assert "OK Big proving : native agreement" in output or \
        "native agreement" in output, output
    source = (ROOT / "tests/src/compat_big_proving.adb").read_text()
    assert "for N in 0 .. 300 loop" in source


# Justification: the Ada unit counts the kinds and statuses of the fixture.
@then("every certificate kind of the fixture is proven and every failing status occurs")
def kinds(completed):
    output = passed(completed)
    match = re.search(
        r"^kinds proven small=(\d+) bls3=(\d+) bls5=(\d+) bls15=(\d+) "
        r"pocklington=(\d+) lucas=(\d+)$", output, re.MULTILINE)
    assert match, output
    assert all(int(x) > 0 for x in match.groups()), match.groups()
    match = re.search(
        r"^statuses proven=(\d+) not_proven=(\d+) malformed=(\d+) "
        r"unsupported=(\d+) native_compared=(\d+)$", output, re.MULTILINE)
    assert match, output
    assert all(int(x) > 0 for x in match.groups()), match.groups()


# Justification: the ECPP rows are found from the fixture text, not from the unit.
@then("the certificates of an ECPP kind report Unsupported")
def ecpp_unsupported(completed):
    output = passed(completed)
    lines = ecpp_lines()
    assert lines, "the fixture holds ECPP certificates"
    skipped = [int(m.group(1)) for m in re.finditer(
        r"^skip bigint_proving\.tsv:(\d+) ECPP: .*status Unsupported checked$",
        output, re.MULTILINE)]
    assert skipped == lines, (skipped, lines)


# Justification: the accounting is recomputed from the fixture file itself.
@then("the compatibility unit accounts for all 273 rows of bigint_proving.tsv without a cap")
def accounted(completed):
    output = passed(completed)
    rows = fixture_rows()
    assert len(rows) == 273, len(rows)
    source = (ROOT / "tests/src/compat_big_proving.adb").read_text()
    assert "Expected_Rows : constant := 273;" in source
    assert "for I in 1 .. Natural (Cases.Length) loop" in source
    assert "Cases.Length) = Expected_Rows" in source
    assert "skip classes ECPP=" in output, output


# Justification: each named skip carries its path, line number and reason.
@then("every skip states its fixture path, line number and reason")
def skips(completed):
    output = passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("skip bigint_")]
    assert lines, output
    for line in lines:
        assert re.match(
            r"skip bigint_proving\.tsv:\d+ (ECPP|Bignum_Limit): \S", line), line
    source = (ROOT / "tests/src/compat_big_proving.adb").read_text()
    assert "Fixture_Name & \":\"" in source


# Justification: the single summary line carries the accounting of all rows.
@then("the single replay line reports the replayed and skipped totals")
def accounting(completed):
    output = passed(completed)
    summary = [x for x in output.splitlines() if x.startswith("replay ")]
    assert len(summary) == 1, summary
    match = re.fullmatch(
        r"replay compat_big_proving replayed=(\d+) skipped=(\d+)", summary[0])
    assert match, summary
    replayed, skipped = int(match.group(1)), int(match.group(2))
    assert replayed + skipped == 273
    named = re.findall(r"^skip bigint_proving\.tsv:", output, re.MULTILINE)
    assert len(named) == skipped, (len(named), skipped)
    assert skipped >= len(ecpp_lines())


# Justification: criterion 4 bounds the unit run to one minute and prints the time.
@then("the proving unit passes within one minute and prints its measured time")
def within_minute(runner):
    start = time.monotonic()
    output = passed(run_case(runner))
    seconds = time.monotonic() - start
    print(f"compat unit Big proving seconds={seconds:.1f}")
    assert re.search(r"^timing replay seconds=\d+$", output, re.MULTILINE), output
    assert seconds < 60


# Justification: the foundation files and fixtures are not edited and registration is additive.
@then("the foundation files, fixtures and suite registration keep their scope")
def scope_files():
    changed = subprocess.run(
        ["git", "diff", "--name-only", "--", "src/math_prime_util-big.ads",
         "tests/src/big_fixture_support.ads", "tests/src/big_fixture_support.adb",
         "tests/fixtures", "alire.toml", "alire.lock", "tests/alire.toml",
         "tests/alire.lock", "src/petri", "net"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=False)
    assert changed.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Proving;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Proving.Suite);") == 1


# Justification: inspect only the files this row adds for forbidden constructs.
@then("no warning suppression, big-number library or Petri net change is added by the proving code")
def no_forbidden():
    # The forbidden library name is assembled so that this file does not hold it.
    library = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + library,
        re.IGNORECASE)
    for name in FILES:
        assert not pattern.search((ROOT / name).read_text()), name
