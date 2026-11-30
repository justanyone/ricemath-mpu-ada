"""Regression checks for literal timing guards and measured range spans."""

import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")

ROOT = Path(__file__).resolve().parents[1]
bdd.scenarios("features/wall_clock_guard.feature")


# Justification: source-check mutations must run off-tree without building Ada.
def gate_tree(limit):
    build = ROOT / "obj"
    build.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=build) as folder:
        root = Path(folder)
        (root / "tools").mkdir()
        (root / "tests/src/nested").mkdir(parents=True)
        shutil.copy2(ROOT / "tools/gate.sh", root / "tools/gate.sh")
        (root / "tools/gate_verdict.sh").write_text("")
        for name in ("test_check_bdd.py", "check_bdd.py", "test_gate_parts.py"):
            (root / "tools" / name).write_text("")
        # A sentinel stops accepted sources at the first build, without Alire.
        gate = root / "tools/gate.sh"
        gate.write_text(gate.read_text().replace(
            "nice -n 10 alr -n build --development", "exit 42"))
        source = root / "tests/src/nested/timing.adb"
        source.write_text(
            "-- isolated source\n"
            f'Assert (To_Duration (Clock - Start) < {limit}, "budget");\n'
            f'Assert (To_Duration (Clock - Start) < {limit}, "second budget");\n'
            'Assert (Value < 5.0, "not a clock");\n'
            'Assert (To_Duration (Clock - Start) < Hang_Guard_Seconds, "guard");\n'
        )
        yield root


# Justification: exercise the actual gate prefix and keep each invocation bounded.
def check_gate(gate_tree):
    return subprocess.run(["sh", "tools/gate.sh"], cwd=gate_tree,
                          capture_output=True, text=True, timeout=10, check=False)


# Justification: require both rejection and every diagnostic, or arrival at the build.
def guard_verdict(gate_result, verdict):
    output = gate_result.stdout + gate_result.stderr
    assert gate_result.returncode == (1 if verdict == "rejected" else 42), output
    for line in (2, 3):
        diagnostic = f"tests/src/nested/timing.adb:{line}:"
        assert (diagnostic in output) == (verdict == "rejected"), output
    assert ("== gate: build-development" in output) == (verdict == "accepted")


# Reuse the shared runner locator after the optional BDD dependency is available.
def compiled_runner():
    from aunit_support import powers_runner

    return powers_runner()


# Justification: run precisely the three routines containing the five measured spans.
def run_spans(powers_runner):
    from aunit_support import run_selected

    return [run_selected(powers_runner, name) for name in (
        "Compat_Ranges : family boundaries",
        "Compat_Ranges_Combinat : combinatorial boundaries",
        "Compat_Ranges_Rational : farey boundaries",
    )]


# Justification: validate the observable output, including the multiword budget name.
def measured_spans(span_results):
    from aunit_support import selected_test_passes

    for result in span_results:
        selected_test_passes(result)
    output = "\n".join(result.stdout for result in span_results)
    measures = re.findall(r"^budget (.+) (\d+\.\d{3})$", output, re.MULTILINE)
    assert sorted(name for name, _ in measures) == sorted((
        "approximation", "semiprime", "wide class number", "rank", "farey")), output


bdd.given(
    bdd.parsers.parse("an isolated gate tree with a wall-clock limit of {limit}"),
    target_fixture="gate_tree",
)(gate_tree)
bdd.when("the gate checks the isolated test sources", target_fixture="gate_result")(
    check_gate
)
bdd.then(
    bdd.parsers.parse("the source check is {verdict} and reports offending lines")
)(guard_verdict)
bdd.given("the compiled powers test runner", target_fixture="powers_runner")(
    compiled_runner
)
bdd.when("the range boundary spans run", target_fixture="span_results")(run_spans)
bdd.then("all five budgets print seconds with three decimals")(measured_spans)
