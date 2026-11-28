import re
import subprocess
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from test_bdd_powers import powers_runner, run_selected, selected_test_passes
bdd.scenarios("features/wide_factor.feature")
ROOT = Path(__file__).resolve().parent.parent
ROW = "MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH-2"
# Justification: reuse the existing checked runner locator for the wide tier.
bdd.given("the checked Ada wide primality runner is built",
      target_fixture="runner")(powers_runner)
# Justification: reuse bounded AUnit selection for each observable criterion.
bdd.when(bdd.parsers.parse('the wide test "{selection}" runs'),
     target_fixture="result")(run_selected)
# Justification: reuse the shared count and failure checks for each scenario.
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
