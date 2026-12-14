"""BDD bridge to the Ada tests of the native window sieves.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
from pathlib import Path

from pytest_bdd import given, parsers, scenarios, then, when

from bdd_steps import powers_runner, run_selected

scenarios("features/sieve_window.feature")

ROOT = Path(__file__).resolve().parents[1]
BODY = ROOT / "src/math_prime_util-sieve.adb"


# Justification: reuse the shared checked runner locator of the BDD bridges.
given("the compiled sieve window test runner", target_fixture="runner")(powers_runner)


# Justification: run only the one Ada routine of the scenario, bounded by run_selected.
@when(parsers.parse('the sieve window routine "{routine}" runs'),
      target_fixture="result")
def run_case(runner, routine):
    return run_selected(runner, f"Compat_Sieve : {routine}")


# Justification: the Ada routine holds the assertions; check its counted result.
@then("the selected sieve window routine passes")
def passes(result):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    for line in ("Total Tests Run:   1", "Successful Tests:  1",
                 "Failed Assertions: 0", "Unexpected Errors: 0"):
        assert line in output, output


# Justification: criteria 1 and 3 print the measured time of the slow input.
@then(parsers.parse('the output shows the measured time of "{label}"'))
def measured(result, label):
    pattern = re.escape(label) + r": \w+=\d+ seconds= *\d+\.\d+"
    assert re.search(pattern, result.stdout), result.stdout


def body(name):
    """Return the body text of one function of the sieve package."""
    source = BODY.read_text()
    match = re.search(rf"\n   function {name}\b.*?\n   is\n.*?\n   end {name};",
                      source, re.DOTALL)
    assert match, name
    return match.group(0)


# Justification: criterion 1 asks for crossing out, with chunked divisors above 10**7.
@then("Sieve_Range crosses out multiples in the window "
      "and holds no divisor list above depth 10**7")
def range_source():
    text = body("Sieve_Range")
    assert "Cross (Window, Base, Last" in text
    assert "Chunk_Primes (Lo, Hi, Roots, Chunk)" in text
    assert "Held_Depth : constant U64 := 10_000_000;" in BODY.read_text()
    assert "N mod P" not in text


# Justification: criterion 2 asks for a segment sieve, not the primes of the range.
@then("Sieve_Prime_Cluster sieves segments "
      "and makes no vector of all primes of the range")
def cluster_source():
    text = body("Sieve_Prime_Cluster")
    assert "Sieve_Cluster_Window (Low, Last, Offsets, Result)" in text
    assert "Primes (Low, Last)" not in text
