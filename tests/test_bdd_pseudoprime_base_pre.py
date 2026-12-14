"""BDD bridge to the Ada test of the pseudoprime base precondition.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
from pathlib import Path

from pytest_bdd import given, scenarios, then, when

from bdd_steps import powers_runner, run_selected

scenarios("features/pseudoprime_base_pre.feature")

ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "src/math_prime_util-primality.ads"
UNIT = ROOT / "tests/src/compat_primality.adb"
SELECTION = "Compat_Primality : pseudoprime base small n"


# Justification: reuse the shared checked runner locator of the BDD bridges.
given("the compiled pseudoprime test runner", target_fixture="runner")(powers_runner)


# Justification: run only the one Ada routine of this row, bounded by run_selected.
@when("the pseudoprime small-N base test runs", target_fixture="result")
def run_case(runner):
    return run_selected(runner, SELECTION)


# Justification: the Ada routine holds the assertions; check its counted result.
@then("the selected pseudoprime base test passes")
def passes(result):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    for line in ("Total Tests Run:   1", "Successful Tests:  1",
                 "Failed Assertions: 0", "Unexpected Errors: 0"):
        assert line in output, output


def declaration(name):
    """Return the specification text of one function up to its Post aspect."""
    spec = SPEC.read_text()
    match = re.search(rf"function {name}\b.*?Post =>", spec,
                      re.DOTALL | re.IGNORECASE)
    assert match, name
    return match.group(0)


# Justification: criterion 1 needs the small-N rule in the contracts and the checking loops.
@then("N in 0 .. 2 with base 0 or 1 gives no precondition failure "
      "and a true result only for N = 2")
def small_n():
    for name in ("Is_Pseudoprime", "Is_Euler_Pseudoprime",
                 "Is_Strong_Pseudoprime"):
        assert "N < 3" in declaration(name), name
    source = UNIT.read_text()
    assert "for N in U64 range 0 .. 2 loop" in source
    assert "Boolean'Pos (Is_Prime (N) = 2)" in source


# Justification: criterion 2 needs the even-N rule for exactly the euler and strong forms.
@then("N = 4 with base 1 gives False for Is_Euler_Pseudoprime "
      "and Is_Strong_Pseudoprime")
def even_n():
    assert "N mod 2 = 0" not in declaration("Is_Pseudoprime")
    for name in ("Is_Euler_Pseudoprime", "Is_Strong_Pseudoprime"):
        assert "N mod 2 = 0" in declaration(name), name
    assert 'Run_Base_Test (Fermat, 4, 1) = -1' in UNIT.read_text()


# Justification: criterion 3 needs the base rule kept for other N in all three forms.
@then("N = 9 with base 1 fails the precondition of all three functions")
def other_n():
    for name in ("Is_Pseudoprime", "Is_Euler_Pseudoprime",
                 "Is_Strong_Pseudoprime"):
        assert "A >= 2" in declaration(name), name
    assert "Run_Base_Test (K, 9, 1) = -1" in UNIT.read_text()
