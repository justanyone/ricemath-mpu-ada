"""BDD bridge to the checked Ada Big.Families sieve depth unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from bdd_steps import powers_runner, run_selected
ROOT = Path(__file__).resolve().parents[1]
bdd.scenarios("features/big_sieve_depth.feature")
UNIT = ROOT / "tests/src/compat_big_sieve_depth.adb"
SPEC = ROOT / "src/math_prime_util-big-families.ads"
BODY = ROOT / "src/math_prime_util-big-families.adb"
UNITS = ("Big sieve depth", "Big families")
NEW_FILES = (
    "src/math_prime_util-big-families.ads",
    "src/math_prime_util-big-families.adb",
    "tests/src/compat_big_sieve_depth.ads",
    "tests/src/compat_big_sieve_depth.adb",
)
# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Big foundation runner", target_fixture="runner")(powers_runner)
# Justification: run only the Big sieve depth test case of the shared runner.
def run_case(runner):
    return run_selected(runner, "Big sieve depth")
def assert_passed(completed, tests=3):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        [
            "git",
            "diff",
            "--",
            "src/math_prime_util-big.ads",
            "tests/src/big_fixture_support.ads",
            "tests/src/compat_big_families.adb",
            "alire.toml",
            "alire.lock",
            "tests/alire.toml",
            "tests/alire.lock",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
        timeout=5,
        check=True,
    )
# Justification: the contract is read from the specification text.
def contract(scope):
    spec = SPEC.read_text()
    assert "Max_Depth" not in spec
    assert "Fits_U64 (Depth)" in spec
    assert "SPARK_Mode => Off" in spec
# Justification: the checked Ada suite holds the proof of every result.
def suite_passes(completed):
    output = assert_passed(completed)
    assert "depth 2**25 kept=" in output, output
    assert "depth 16000000 kept=" in output, output
    source = UNIT.read_text()
    assert "Sv.Primes (U64 (Depth))" in source
    assert "X mod P = 0" in source
    assert "Big (2) ** 100" in source
# Justification: the body reads primes in chunks and holds no Depth sized array.
def chunked(scope):
    body = BODY.read_text()
    assert "Math_Prime_Util.Sieve.Primes (Low, High)" in body
    assert "Prime_Chunk" in body
    start = body.index("function Sieve_Range")
    end = body.index("end Sieve_Range;")
    assert "Small_Primes" not in body[start:end]
    assert "Max_Depth" not in body
# Justification: each unit is bounded to one minute and prints its time.
def units_within_minute(runner):
    for unit in UNITS:
        start = time.monotonic()
        assert_passed(run_selected(runner, unit), 3 if unit == UNITS[0] else 2)
        seconds = time.monotonic() - start
        print(f"compat unit {unit} seconds={seconds:.1f}")
        assert seconds < 60
# Justification: the foundation files stay unchanged and registration is additive.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Sieve_Depth;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Sieve_Depth.Suite);") == 1
# Justification: inspect only the files of this change for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "gm" + "p",
        re.IGNORECASE,
    )
    for name in NEW_FILES:
        text = (ROOT / name).read_text()
        assert not pattern.search(text), name
bdd.when("the Big sieve depth suite runs", target_fixture="completed")(run_case)
bdd.when("the sieve depth change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then(
    "the specification no longer limits the depth to Max_Depth and requires a 64-bit depth"
)(contract)
bdd.then(
    "the three depth checks pass and each result is proved with Big_Integer division by native primes"
)(suite_passes)
bdd.then("Sieve_Range takes the primes from the native sieve in chunks")(chunked)
bdd.then("the sieve depth unit and the families unit each pass within one minute")(
    units_within_minute
)
bdd.then(
    "the foundation files and the suite registration keep their authorized scope"
)(scope_files)
bdd.then(
    "no dependency, warning suppression or foreign big number library text is added by the depth change"
)(no_forbidden)
