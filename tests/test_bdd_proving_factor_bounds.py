"""BDD bridge to the checked Ada BLS3 and Pocklington tests; build tests/ first."""
import pytest
from test_bdd_proving_status import assert_passed, proving_runner, run_proving
# The optional Python bridge needs pytest-bdd; the Ada suite runs independently.
bdd = pytest.importorskip("pytest_bdd", reason="BDD bridge requires pytest-bdd")
bdd.scenarios("features/proving_factor_bounds.feature")
# Justification: reuse the status bridge's runner locator for the same Ada suite.
bdd.given("the checked proving status runner", target_fixture="runner")(
    proving_runner
)
# Justification: reuse the status bridge's one-minute bounded run of that suite.
bdd.when("the certificate status suite runs", target_fixture="completed")(
    run_proving
)
# Justification: the proving fixture proofs test replays every row with result 1.
bdd.then(
    "every U64 BLS3 and Pocklington fixture proof with result 1 is proven"
)(assert_passed)
# Justification: the failed proofs test replays every row with result 0.
bdd.then(
    "every well-formed proof that fails a bound or a witness is not proven"
)(assert_passed)
# Justification: the changed digits test checks Malformed and Not_Proven edits.
bdd.then("each changed-digit proof returns its expected status")(assert_passed)
