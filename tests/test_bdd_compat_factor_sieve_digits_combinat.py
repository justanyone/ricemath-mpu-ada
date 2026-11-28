"""Acceptance bridge for the four counted, checked Ada fixture replays."""
from pathlib import Path
import re

from pytest_bdd import scenarios, then, when

# Reuse the existing runner location, timeout, and AUnit verdict definitions.
from test_bdd_powers import powers_runner, run_selected, selected_test_passes

scenarios("features/compat_factor_sieve_digits_combinat.feature")

FAMILIES = {
    "factor_classes": ("factor", {"powerfree_part", "squarefree_kernel",
                                  "divisors_count", "divisor_sum"}, 9),
    "sieve": ("sieve", {"is_prime", "primes_count_in_range", "sum_primes"}, 22),
    "digits": ("digits", {"logint", "powint"}, 95),
    "combinat": ("combinat", {"is_fundamental"}, 2),
}


def replay_units(runner, units):
    return [(unit, run_selected(runner, f"Compat_{unit.title()} : leftover inventory"))
            for unit in units]


# Justification: this selection isolates the four factor functions owned by this task.
@when("the factor leftovers run", target_fixture="inventories")
def factor_leftovers(powers_runner):
    return replay_units(powers_runner, ["factor_classes"])


# Justification: the sieve inventory includes the previously silent large-sum class.
@when("the sieve leftovers run", target_fixture="inventories")
def sieve_leftovers(powers_runner):
    return replay_units(powers_runner, ["sieve"])


# Justification: these two small inventories share one acceptance criterion.
@when("the digit and combinatorial leftovers run", target_fixture="inventories")
def small_leftovers(powers_runner):
    return replay_units(powers_runner, ["digits", "combinat"])


# Justification: exercise every affected suite through its normal registered routine.
@when("all four leftover inventories run", target_fixture="inventories")
def all_leftovers(powers_runner):
    return replay_units(powers_runner, FAMILIES)


# Justification: independently count immutable fixtures to detect missing replay branches.
@then("every selected leftover row is replayed or a named skip")
def accounted_rows(inventories):
    fixtures = Path(__file__).parent / "fixtures"
    for unit, result in inventories:
        selected_test_passes(result)
        family, functions, expected_skipped = FAMILIES[unit]
        total = sum(line.split("\t", 1)[0] in functions
                    for line in (fixtures / f"{family}.tsv").read_text().splitlines())
        reports = re.findall(
            rf"^replay compat_{unit} replayed=(\d+) skipped=(\d+)$",
            result.stdout, re.MULTILINE,
        )
        assert len(reports) == 1, result.stdout
        replayed, skipped = map(int, reports[0])
        assert replayed + skipped == total, result.stdout
        assert skipped == expected_skipped, result.stdout
