"""BDD bridge to the ECPP certificate checks of the Ada Big.Proving unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time

from pytest_bdd import given, scenarios, then, when

import test_bdd_big_proving as proving

scenarios("features/big_verify_ecpp.feature")
ROOT = proving.ROOT
EC_SPEC = ROOT / "src/math_prime_util-big-proving-ec_affine.ads"
EC_BODY = ROOT / "src/math_prime_util-big-proving-ec_affine.adb"
BODY = ROOT / "src/math_prime_util-big-proving.adb"
FILES = (
    "src/math_prime_util-big-proving-ec_affine.ads",
    "src/math_prime_util-big-proving-ec_affine.adb",
    "src/math_prime_util-big-proving.ads",
    "src/math_prime_util-big-proving.adb",
    "tests/src/compat_big_proving.adb",
    "tests/test_bdd_big_verify_ecpp.py",
    "tests/features/big_verify_ecpp.feature",
)


# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(
    proving.foundation.runner)


# Justification: run only the Big proving test case of the shared runner.
@when("the Big proving suite runs", target_fixture="completed")
def run_proving(runner):
    return proving.run_case(runner)


def statuses(output):
    """The status of each hand-made certificate, by its printed name."""
    return dict(re.findall(r"^ecpp (.+) status=(\w+)$", output, re.MULTILINE))


# Justification: criterion 1 takes the ECPP rows and values from the fixture text.
@then("every ECPP and ECPP3 certificate of bigint_proving.tsv is replayed against its fixture value")
def ecpp_replayed(completed):
    output = proving.passed(completed)
    rows = [(n, result) for n, f, args, result in proving.fixture_rows()
            if f == "verify_prime" and "Type~ECPP" in args[0]]
    assert [n for n, _ in rows] == list(range(246, 260)), rows
    assert {result for _, result in rows} == {"0", "1"}, rows
    match = re.search(r" ecpp=(\d+) ecpp3=(\d+)$", output, re.MULTILINE)
    assert match, output
    proven = sum(1 for _, result in rows if result == "1")
    assert int(match.group(1)) + int(match.group(2)) == proven, (match, proven)


# Justification: criteria 1 and 6 need the summary line with no ECPP skip.
@then("the replay line accounts for 273 rows with no ECPP skip")
def accounted(completed):
    output = proving.passed(completed)
    match = re.search(
        r"^replay compat_big_proving replayed=(\d+) skipped=(\d+)$", output,
        re.MULTILINE)
    assert match, output
    replayed, skipped = int(match.group(1)), int(match.group(2))
    assert replayed + skipped == 273
    skipped_lines = {int(x) for x in re.findall(
        r"^skip bigint_proving\.tsv:(\d+) ", output, re.MULTILINE)}
    assert not skipped_lines & set(range(246, 260)), skipped_lines
    assert len(skipped_lines) == skipped


# Justification: criteria 2 and 3 are printed by the Ada unit for each changed field.
@then("a wrong Y, an M outside the Hasse interval and a Q that does not divide M give Not_Proven")
def not_proven(completed):
    found = statuses(proving.passed(completed))
    assert found.get("line 246 as given") == "PROVEN", found
    for name in ("wrong Y", "M above the interval", "M below the interval",
                 "Q does not divide M"):
        assert found.get(name) == "NOT_PROVEN", (name, found)


# Justification: criterion 4 is printed by the Ada unit for each changed field.
@then("a missing or repeated field Q gives Malformed")
def malformed(completed):
    found = statuses(proving.passed(completed))
    for name in ("Q missing", "Q repeated", "line 258 as ECPP4"):
        assert found.get(name) == "MALFORMED", (name, found)


# Justification: criterion 5 is printed by the Ada unit for the chain certificate.
@then("the chain of line 256 is proven and without its BLS5 step is not proven")
def chain(completed):
    found = statuses(proving.passed(completed))
    assert found.get("line 256 chain") == "PROVEN", found
    assert found.get("chain without BLS5") not in (None, "PROVEN"), found
    assert found.get("line 258 as given") == "PROVEN", found


# Justification: criterion 6 bounds the unit run to one minute and prints the time.
@then("the ECPP checks print their time and the unit passes within one minute")
def within_minute(runner):
    start = time.monotonic()
    output = proving.passed(proving.run_case(runner))
    seconds = time.monotonic() - start
    print(f"compat unit Big proving seconds={seconds:.1f}")
    assert re.search(r"^timing ecpp seconds=\d+$", output, re.MULTILINE), output
    assert seconds < 60


# Justification: work item 3 names a private child package on Big_Integers.
@then("the curve arithmetic is a private child of Big.Proving on standard big integers only")
def private_child():
    spec = EC_SPEC.read_text()
    assert re.search(
        r"^private package Math_Prime_Util\.Big\.Proving\.EC_Affine "
        r"with SPARK_Mode => Off", spec, re.MULTILINE), spec
    for text in (spec, EC_BODY.read_text()):
        for unit in re.findall(r"^with ([\w.]+);", text, re.MULTILINE):
            assert unit.startswith("Math_Prime_Util.Big"), unit
    assert "with Math_Prime_Util.Big.Proving.EC_Affine;" in BODY.read_text()


# Justification: inspect the scope and the files of this row for forbidden constructs.
@then("no fixture, foundation file, warning suppression, big-number library or Petri net change is added")
def guardrails():
    changed = subprocess.run(
        ["git", "diff", "--name-only", "--", "src/math_prime_util-big.ads",
         "tests/src/big_fixture_support.ads", "tests/fixtures", "alire.toml",
         "alire.lock", "tests/alire.toml", "tests/alire.lock", "src/petri",
         "net"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=False)
    assert changed.stdout == ""
    # The forbidden library name is assembled so that this file does not hold it.
    library = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + library,
        re.IGNORECASE)
    for name in FILES:
        assert not pattern.search((ROOT / name).read_text()), name
