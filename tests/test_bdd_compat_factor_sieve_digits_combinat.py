"""Acceptance bridge for the four counted, checked Ada fixture replays."""

import importlib
import re
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
# Reuse the existing runner location, timeout, and AUnit verdict definitions.
powers = importlib.import_module("test_bdd_powers")

bdd.scenarios("features/compat_factor_sieve_digits_combinat.feature")

FAMILIES = {
    "factor_classes": (
        "factor",
        {"powerfree_part", "squarefree_kernel", "divisors_count", "divisor_sum"},
        9,
    ),
    "sieve": ("sieve", {"is_prime", "primes_count_in_range", "sum_primes"}, 22),
    "digits": ("digits", {"logint", "powint"}, 95),
    "combinat": ("combinat", {"is_fundamental"}, 2),
}


def replay_units(runner, units):
    return [
        (
            unit,
            powers.run_selected(runner, f"Compat_{unit.title()} : leftover inventory"),
        )
        for unit in units
    ]


# Justification: this selection isolates the four factor functions owned by this task.
def factor_leftovers(powers_runner):
    return replay_units(powers_runner, ["factor_classes"])


# Justification: the sieve inventory includes the previously silent large-sum class.
def sieve_leftovers(powers_runner):
    return replay_units(powers_runner, ["sieve"])


# Justification: these two small inventories share one acceptance criterion.
def small_leftovers(powers_runner):
    return replay_units(powers_runner, ["digits", "combinat"])


# Justification: exercise every affected suite through its normal registered routine.
def all_leftovers(powers_runner):
    return replay_units(powers_runner, FAMILIES)


# Justification: independently count immutable fixtures to detect missing replay branches.
def accounted_rows(inventories):
    fixtures = Path(__file__).parent / "fixtures"
    for unit, result in inventories:
        powers.selected_test_passes(result)
        family, functions, expected_skipped = FAMILIES[unit]
        total = sum(
            line.split("\t", 1)[0] in functions
            for line in (fixtures / f"{family}.tsv").read_text().splitlines()
        )
        reports = re.findall(
            rf"^replay compat_{unit} replayed=(\d+) skipped=(\d+)$",
            result.stdout,
            re.MULTILINE,
        )
        assert len(reports) == 1, result.stdout
        replayed, skipped = map(int, reports[0])
        assert replayed + skipped == total, result.stdout
        assert skipped == expected_skipped, result.stdout


# Reuse the existing Given step, registering it in this module's fixture namespace.
bdd.given("the compiled powers test runner", target_fixture="powers_runner")(
    powers.powers_runner
)
bdd.when("the factor leftovers run", target_fixture="inventories")(factor_leftovers)
bdd.when("the sieve leftovers run", target_fixture="inventories")(sieve_leftovers)
bdd.when("the digit and combinatorial leftovers run", target_fixture="inventories")(
    small_leftovers
)
bdd.when("all four leftover inventories run", target_fixture="inventories")(
    all_leftovers
)
bdd.then("every selected leftover row is replayed or a named skip")(accounted_rows)
