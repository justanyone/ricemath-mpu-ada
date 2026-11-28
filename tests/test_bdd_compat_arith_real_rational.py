"""Acceptance tests; build arith_real_rational_runner with the tests Alire crate.

Use PYTHONDONTWRITEBYTECODE=1 pytest -p no:cacheprovider to avoid source artifacts.
Existing replay bridges import test_bdd_powers, which is absent in this checkout;
this bridge uses the same checked-runner/AUnit-verdict convention directly.
"""

import re
import subprocess
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
bdd.scenarios("features/compat_arith_real_rational.feature")
ROOT = Path(__file__).resolve().parents[1]
FUNCTIONS = {
    "arith": {"inverse_totient_count", "ramanujan_tau_bigint", "hclassno"},
    "real": {"chebyshev_theta", "chebyshev_psi", "nth_prime_approx",
             "prime_count_approx"},
    "rational": {"convergents_list"},
}


# Justification: the standard test_runner does not implement name filtering.
@bdd.given("the checked arithmetic real and rational runner", target_fixture="runner")
def checked_runner():
    runner = ROOT / "tests/bin/arith_real_rational_runner"
    assert runner.is_file(), "Build arith_real_rational_runner.adb in tests/ first"
    return runner


@pytest.fixture(scope="module")
def replay_cache():
    return {}


def run_inventories(runner, replay_cache, units):
    for unit in units:
        if unit not in replay_cache:
            start = time.monotonic()
            result = subprocess.run(
                ["nice", "-n", "10", str(runner),
                 f"Compat_{unit.title()} : leftover inventory"],
                cwd=ROOT / "tests", capture_output=True, text=True,
                timeout=59, check=False,
            )
            replay_cache[unit] = result, time.monotonic() - start
    return {unit: replay_cache[unit] for unit in units}


# Justification: isolate the ten positive hclassno rows and native totient/tau rows.
@bdd.when("the arithmetic leftover inventory runs", target_fixture="inventories")
def arithmetic(runner, replay_cache):
    return run_inventories(runner, replay_cache, ["arith"])


# Justification: real approximations and coefficient lists share a packet criterion.
@bdd.when("the real and rational leftover inventories run", target_fixture="inventories")
def real_rational(runner, replay_cache):
    return run_inventories(runner, replay_cache, ["real", "rational"])


# Justification: cached runs measure the combined added test time without repetition.
@bdd.when("all three leftover inventories run", target_fixture="inventories")
def all_inventories(runner, replay_cache):
    return run_inventories(runner, replay_cache, FUNCTIONS)


# Justification: count immutable fixture rows independently of Ada's inventory totals.
@bdd.then("every arithmetic real and rational row is accounted for")
def accounted(inventories):
    for unit, (result, elapsed) in inventories.items():
        output = result.stdout + result.stderr
        assert result.returncode == 0, output
        for verdict in ("Total Tests Run:   1", "Successful Tests:  1",
                        "Failed Assertions: 0", "Unexpected Errors: 0"):
            assert verdict in output, output
        reports = re.findall(
            rf"^replay compat_{unit} replayed=(\d+) skipped=(\d+)$",
            output, re.MULTILINE,
        )
        assert len(reports) == 1, output
        replayed, skipped = map(int, reports[0])
        total = sum(
            row.split("\t", 1)[0] in FUNCTIONS[unit]
            for row in (ROOT / f"tests/fixtures/{unit}.tsv").read_text().splitlines()
        )
        assert replayed + skipped == total, output
        assert (replayed, skipped) == {
            "arith": (189, 68), "real": (255, 17), "rational": (24, 2),
        }[unit], output
        assert elapsed < 60


# Justification: enforce the packet's aggregate runtime bound across the three units.
@bdd.then("the inventories finish within the combined time budget")
def combined_time(inventories):
    assert sum(elapsed for _, elapsed in inventories.values()) < 60


# Justification: verify the real gate exercises these existing registered suites.
@bdd.then("the gate includes the registered arithmetic real and rational suites")
def gate_integration():
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    for unit in ("Arith", "Real", "Rational"):
        assert f"Result.Add_Test (Compat_{unit}.Suite);" in suites
    gate = (ROOT / "tools/gate.sh").read_text()
    assert "./bin/test_runner" in gate and "== gate: green" in gate
