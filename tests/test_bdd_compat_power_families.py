"""Exercise the accounted Ada fixture replay through the existing BDD bridge."""

import re
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")

# Reuse the runner and AUnit verdict steps from the existing power feature.
from test_bdd_powers import run_selected

# Public entry points are discovered dynamically by pytest and pytest-bdd.
__all__ = ["power_inventory", "pytest_plugins", "replay_power_families"]

pytest_plugins = ("test_bdd_powers",)

bdd.scenarios("features/compat_power_families.feature")


# Justification: select the new accounted replay in the existing checked runner.
@bdd.when("I replay all requested power families", target_fixture="result")
def replay_power_families(powers_runner):
    return run_selected(powers_runner, "Compat_Powers : families replay")


# Justification: compare the native replay totals with an independent TSV inventory.
@bdd.then("every requested power fixture row is accounted for")
def power_inventory(result):
    functions = {
        "is_safe_prime", "is_chen_prime", "is_perfect_power",
        "next_perfect_power", "prev_perfect_power", "is_prime_power",
        "next_prime_power", "prev_prime_power", "is_prime_power_root",
        "prime_power_count", "perfect_power_count", "nth_perfect_power",
        "nth_prime_power", "prime_powers",
    }
    functions.update(
        f"{base}_{variant}"
        for base in ("nth_perfect_power", "nth_prime_power",
                     "perfect_power_count", "prime_power_count")
        for variant in ("approx", "lower", "upper")
    )
    fixture = Path(__file__).parent / "fixtures" / "families.tsv"
    inventory = dict.fromkeys(functions, 0)
    for row in fixture.read_text().splitlines():
        function = row.split("\t", 1)[0]
        if function in inventory:
            inventory[function] += 1
    assert all(inventory.values()), inventory
    summaries = re.findall(
        r"^replay Compat_Powers replayed=(\d+) skipped=(\d+)$",
        result.stdout, re.MULTILINE,
    )
    assert len(summaries) == 1, result.stdout
    replayed, skipped = map(int, summaries[0])
    assert replayed > 0
    assert replayed + skipped == sum(inventory.values())
