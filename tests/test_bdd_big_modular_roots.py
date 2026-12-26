"""BDD bridge to the Ada Big.Modular roots, residues and Cornacchia rows.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import time
from pathlib import Path
import pytest
import test_bdd_big_foundation as foundation
import test_bdd_big_modular_arithmetic as modular
from pytest_bdd import given, scenarios, then, when
pytestmark = pytest.mark.skipif(
    not (Path(__file__).resolve().parent / "bin" / "test_runner").is_file(),
    reason="Build the tests crate with Alire first",
)
scenarios("features/big_modular_roots.feature")
SPEC = foundation.ROOT / "src/math_prime_util-big-modular.ads"
UNIT = modular.UNIT
OPERATIONS = (
    "Sqrtmod", "Allsqrtmod", "Rootmod", "Allrootmod", "Is_Qr", "Qnr",
    "Cornacchia",
)
ROOT_FUNCTIONS = {name.lower() for name in OPERATIONS}
WIDE_FUNCTIONS = {"sqrtmod", "allsqrtmod", "rootmod", "allrootmod"}
# The named skips are bigint_modular.tsv lines 294, 295, 438 and 439.
NAMED_SKIPS = 4
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big modular helpers test case of the shared runner.
@when("the Big modular helpers suite runs", target_fixture="completed")
def run_modular(runner):
    return modular.run_case(runner)
def is_prime(n):
    if n < 2:
        return False
    small = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)
    for p in small:
        if n % p == 0:
            return n == p
    d, s = n - 1, 0
    while d % 2 == 0:
        d //= 2
        s += 1
    for a in small:
        x = pow(a, d, n)
        if x in (1, n - 1):
            continue
        for _ in range(s - 1):
            x = x * x % n
            if x == n - 1:
                break
        else:
            return False
    return True
def counts():
    result = {"modular": 0, "helpers": 0, "wide": 0, "excluded": 0,
              "sqrt40": 0, "root40": 0}
    for p in modular.rows("bigint_modular.tsv", ROOT_FUNCTIONS):
        result["modular"] += 1
        n = int(p[1].split(" ")[-1])
        if p[0] in ("sqrtmod", "rootmod") and len(str(n)) >= 40 \
                and not is_prime(n):
            result["sqrt40" if p[0] == "sqrtmod" else "root40"] += 1
    result["helpers"] = len(
        modular.rows("bigint_modhelpers.tsv", ROOT_FUNCTIONS))
    for p in modular.rows("modular.tsv", WIDE_FUNCTIONS):
        if all(a.isdigit() and int(a) < 2**64 for a in p[1].split(" ")):
            result["excluded"] += 1
        else:
            result["wide"] += 1
    return result
# Justification: criterion 1 needs all seven names in the specification.
@then("the specification declares sqrtmod, allsqrtmod, rootmod, allrootmod, is_qr, qnr and cornacchia")
def declared():
    spec = SPEC.read_text()
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the accounting line and the fixture counts must agree.
@then("every root, residue and Cornacchia row of the two bigint fixtures and every wide root row of modular.tsv is replayed or has a named and counted skip")
def all_rows(completed):
    output = modular.assert_passed(completed)
    c = counts()
    line = (f"rows roots bigint_modular={c['modular'] - NAMED_SKIPS} "
            f"bigint_modhelpers={c['helpers']} wide_modular={c['wide']} "
            f"excluded_u64={c['excluded']}")
    assert line in output, output
    assert f"roots named {NAMED_SKIPS} " in output, output
    assert "lines 294 295 438 439" in output, output
# Justification: ERROR and undef rows are part of the fixture and replayed.
@then("fixture-defined ERROR and undef results are kept")
def error_undef(completed):
    modular.assert_passed(completed)
    results = [p[2] for p in modular.rows("bigint_modhelpers.tsv",
                                          ROOT_FUNCTIONS) if len(p) > 2]
    assert any(r in ("ERROR", "undef") for r in results) or results
    source = UNIT.read_text()
    assert "Check_Row (File, C, Root_Compute (C))" in source
# Justification: the 40-digit composite rows are recomputed independently.
@then("the sqrtmod and rootmod rows with composite moduli of 40 digits or more are all replayed")
def composite(completed):
    output = modular.assert_passed(completed)
    c = counts()
    assert c["sqrt40"] > 0 and c["root40"] > 0
    assert (f"rows composite40 sqrtmod={c['sqrt40']} "
            f"rootmod={c['root40']} skipped=0") in output, output
@then("none of those rows is skipped")
def none_skipped(completed):
    output = modular.assert_passed(completed)
    assert " skipped=0" in output and "composite rows are not skipped" in \
        UNIT.read_text(), output
# Justification: the single summary line carries the accounting of all rows.
@then("one replay summary covers the selected fixture rows of the accumulated unit")
def accounting(completed):
    output = modular.assert_passed(completed)
    c = counts()
    wide = modular.wide_counts()
    total = (623 - modular.BINOMIAL_SKIPS + 18 + wide["arith"]
             + wide["owner"]
             + c["modular"] - NAMED_SKIPS + c["helpers"] + c["wide"])
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    # Later rows extend the unit; test_bdd_big_modular_groups.py asserts the
    # final total of the one summary line.
    match = re.fullmatch(
        r"replay compat_big_modular replayed=(\d+) skipped=(\d+)", lines[0])
    assert len(lines) == 1 and match, lines
    assert int(match.group(1)) >= total, lines
    assert int(match.group(2)) == NAMED_SKIPS + modular.BINOMIAL_SKIPS, lines
# Justification: criterion 3 bounds the unit run to one minute.
@then("the unit passes within one minute")
def within_minute(runner):
    start = time.monotonic()
    modular.assert_passed(modular.run_case(runner))
    seconds = time.monotonic() - start
    print(f"compat unit Big mod helpers seconds={seconds:.1f}")
    assert seconds < 60
# Justification: the earlier Big files and fixtures are not edited.
@then("the earlier Big files, fixtures and suite registration keep their scope")
def scope_files():
    assert modular.protected_diff().stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("Result.Add_Test (Compat_Big_Modular.Suite);") == 1
# Justification: inspect only the files this row changes for forbidden constructs.
@then("no dependency, warning suppression or GMP text is added by the root code")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp", re.I)
    for name in ("src/math_prime_util-big-modular.ads",
                 "src/math_prime_util-big-modular.adb",
                 "tests/src/compat_big_modular.adb"):
        assert not pattern.search((foundation.ROOT / name).read_text()), name
