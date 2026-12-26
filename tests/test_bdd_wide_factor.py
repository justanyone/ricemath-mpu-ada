import re
import subprocess
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
bdd.scenarios("features/wide_factor.feature")
ROOT = Path(__file__).resolve().parent.parent
ROW = "MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH-2"
def wide_factor_runner():
    runner = ROOT / "tests/bin/wide_factor_runner"
    assert runner.is_file(), "Build wide_factor_runner.adb through Alire first"
    return runner
def run_selected(runner, selection):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), selection],
        cwd=ROOT / "tests", capture_output=True, text=True, timeout=59,
        check=False,
    )
def selected_test_passes(result):
    assert result.returncode == 0, result.stdout + result.stderr
    for summary in ("Total Tests Run:   1", "Successful Tests:  1",
                    "Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in result.stdout, result.stdout
# Justification: the shared powers runner module was removed; locate the wide factor runner.
bdd.given("the checked Ada wide primality runner is built",
      target_fixture="runner")(wide_factor_runner)
# Justification: run one named AUnit test of Compat_Wide with a one-minute bound.
bdd.when(bdd.parsers.parse('the wide test "{selection}" runs'),
     target_fixture="result")(run_selected)
# Justification: AUnit's text runner reports failures in its summary lines.
bdd.then("the selected AUnit test passes within one minute")(selected_test_passes)
# Justification: only a spec and git history check can show the parent spec is unchanged.
@bdd.given("the factor spec is untouched by this task and the child spec is declared")
def spec_scope():
    child = (ROOT / "src/math_prime_util-factor-wide.ads").read_text()
    assert "package Math_Prime_Util.Factor.Wide is" in child
    assert "function Factor" in child
    assert "Max_Wide_Factors : constant := 127;" in child
    for field in ("Complete", "Count", "Value", "Cofactor"):
        assert re.search(rf"^\s+{field} : ", child, re.M), field
    log = subprocess.run(
        ["git", "log", "--format=%H", f"--grep={ROW}", "--",
         "src/math_prime_util-factor.ads"],
        cwd=ROOT, capture_output=True, text=True, check=False)
    if log.returncode != 0:
        pytest.skip("git history is not available")
    assert log.stdout.strip() == "", "the task commits touched the factor spec"
