"""Exercise seeded Ada laws using the existing bounded AUnit bridge."""

import os
import subprocess
import time
from pathlib import Path

import pytest

pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from pytest_bdd import given, parsers, scenarios, then, when
from test_bdd_powers import powers_runner, run_selected, selected_test_passes

scenarios("features/prop_support_vec.feature")

# Justification: reuse the powers bridge locally without loading its module as a plugin.
given("the compiled powers test runner", target_fixture="powers_runner")(powers_runner)

then("the selected AUnit test passes within one minute")(selected_test_passes)


def vector_check(runner, name):
    return run_selected(runner, f"Prop_Vec seed 20261020 : {name}")


# Justification: reuse the native bridge for the shared generator's self-checks.
def run_vector_check(powers_runner, name):
    return vector_check(powers_runner, name)


when(parsers.parse("the vector check {name} runs"), target_fixture="result")(run_vector_check)


# Justification: verify environment parsing in isolated processes without global state.
def check_counts(powers_runner):
    results = []
    for setting, expected in (
        (None, 200),
        ("3", 3),
        ("0", 200),
        ("-1", 200),
        ("nonnumeric", 200),
        ("", 200),
        ("999999999999999999999", 200),
    ):
        env = os.environ.copy()
        env.pop("MPUADA_PROP_CASES", None)
        if setting is not None:
            env["MPUADA_PROP_CASES"] = setting
        result = subprocess.run(
            [
                "nice",
                "-n",
                "10",
                str(powers_runner),
                "Prop_Vec seed 20261020 : diagnostics",
            ],
            cwd=powers_runner.parent.parent,
            env=env,
            capture_output=True,
            text=True,
            timeout=8,
            check=False,
        )
        results.append((result, expected))
    return results


when("case counts and assertion diagnostics are checked", target_fixture="counts")(check_counts)


# Justification: assert both actual case-count values and caught AUnit diagnostics.
def counts_pass(counts):
    for result, expected in counts:
        selected_test_passes(result)
        assert f"property cases {expected}\n" in result.stdout


then("each case count and diagnostic check passes")(counts_pass)


# Justification: select each set operation and standard-sort comparison separately.
def reference_laws(powers_runner):
    return [
        vector_check(powers_runner, name)
        for name in ("union", "intersection", "minus", "delta", "sort")
    ]


when("the vector reference laws run", target_fixture="results")(reference_laws)


# Justification: expose empty, overflow, slice and predicate checks in one scenario.
def boundary_laws(powers_runner):
    return [
        vector_check(powers_runner, name)
        for name in ("boundaries", "windows", "predicates")
    ]


when("the vector boundary laws run", target_fixture="results")(boundary_laws)


# Justification: validate every selected native law using the shared summary checks.
def laws_pass(results):
    for result in results:
        selected_test_passes(result)


then("all selected vector laws pass")(laws_pass)


# Justification: time suite discovery and all ten registrations as one bounded run.
def vector_suite(powers_runner):
    start = time.monotonic()
    result = run_selected(powers_runner, "Prop_Vec seed 20261020")
    return result, time.monotonic() - start


when("the vector suite runs", target_fixture="suite_result")(vector_suite)


# Justification: observe discovery of eight vector laws and two support checks.
def suite_passes(suite_result):
    result, elapsed = suite_result
    assert elapsed < 60
    assert result.returncode == 0, result.stderr
    for name in (
        "union",
        "intersection",
        "minus",
        "delta",
        "sort",
        "boundaries",
        "windows",
        "predicates",
        "generator",
        "diagnostics",
    ):
        assert f"OK Prop_Vec seed 20261020 : {name}" in result.stdout, result.stdout
    for summary in (
        "Total Tests Run:   10",
        "Successful Tests:  10",
        "Failed Assertions: 0",
        "Unexpected Errors: 0",
    ):
        assert summary in result.stdout, result.stdout
    root = Path(__file__).resolve().parents[1]
    registration = (root / "tests/src/all_suites.adb").read_text()
    assert registration.count("with Prop_Vec;") == 1
    assert registration.count("Result.Add_Test (Prop_Vec.Suite);") == 1


then("eight vector laws and support checks pass within one minute")(suite_passes)
