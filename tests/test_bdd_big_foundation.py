"""BDD bridge to the checked Ada foundation tests; build tests/ first.

Run with PYTHONDONTWRITEBYTECODE=1 and pytest -p no:cacheprovider to keep
Python test artifacts out of the source tree.
"""

import subprocess
from pathlib import Path

from pytest_bdd import given, scenarios, then, when

from test_bdd_arith import built_runner

scenarios("features/big_foundation.feature")
ROOT = Path(__file__).resolve().parents[1]


# Justification: foundation source scenarios inspect the same public contract.
@given("the Big foundation sources", target_fixture="sources")
def sources():
    return (ROOT / "src/math_prime_util-big.ads").read_text()


# Justification: reuse the existing checked runner locator for this family.
@given("the checked Big foundation runner", target_fixture="runner")
def runner():
    return built_runner("powers_runner")


# Justification: the existing name-filter runner bounds this family to four tests.
@when("the Big foundation suite runs", target_fixture="completed")
def run_foundation(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big foundation"],
        cwd=ROOT / "tests", capture_output=True, text=True, timeout=59,
        check=False,
    )


def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   4" in output, output
    assert "Successful Tests:  4" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


# Justification: each behavioral scenario verifies the same checked Ada suite.
for step in (
    "strict decimal parsing and canonical formatting pass",
    "native conversion boundary checks pass",
    "arbitrary precision fixture and error checks pass",
):
    then(step)(assert_passed)


# Justification: output is observable in addition to the Ada accounting assertions.
@then("replay counts are printed and invalid totals are rejected")
def accounting(completed):
    assert "replay big-foundation replayed=2 skipped=1" in assert_passed(completed)


# Justification: this scenario checks architecture documentation, not arithmetic.
@when("the public API and design contract are inspected")
def inspect_api(sources):
    for name in ("BI", "Value", "Image", "Optional_Big", "Undefined"):
        assert name in sources
    assert sources.count("function To_Big (") == 3
    for kind in ("U64", "U128", "I128"):
        assert f"Pre => Fits_{kind} (N)" in sources


# Justification: the documented exceptions are part of the public design contract.
@then("the shared types, conversions, and family rules are documented")
def design(sources):
    for term in (
        "modhelpers", "random_proven", "moretests", "oneint",
        "Digit_Operations.Bigints", "without Big or width suffixes",
        "Vec.Int_Vector", "Constraint_Error", "Math_Prime_Util.Errors",
    ):
        assert term in sources
    assert "new Ada.Containers.Vectors" not in sources


# Justification: integration checks use indexed local paths and no board access.
@when("foundation integration is inspected", target_fixture="integration")
def integration():
    return (ROOT / "tests/src/all_suites.adb").read_text()


# Justification: require only the two authorized suite additions in registration.
@then("suite registration is additive and protected sources are unchanged")
def registration(integration):
    assert integration.count("with Compat_Big_Arith;") == 1
    assert integration.count("Result.Add_Test (Compat_Big_Arith.Suite);") == 1
    result = subprocess.run(
        ["git", "diff", "--", "tests/src/fixture_support.ads",
         "tests/src/compat_digits.adb"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )
    assert result.stdout == ""


# Justification: inspect precisely the authorized foundation backend files.
@when("the foundation scope is inspected", target_fixture="backend")
def backend():
    return subprocess.run(
        ["rg", "-n", "-i", "gmp", "src", "alire.toml", "tests/alire.toml"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=False,
    )


# Justification: an empty backend search and unchanged manifests prove this scope.
@then("the foundation uses the standard backend without dependency changes")
def scope(backend):
    assert backend.returncode == 1, backend.stdout + backend.stderr
    result = subprocess.run(
        ["git", "diff", "--", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )
    assert result.stdout == ""
