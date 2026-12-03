"""BDD scenarios for mocked mutation execution and byte-exact restoration."""

from pytest_bdd import scenarios, when
from mutation_steps import run_checks

# Public entry point discovered dynamically by pytest.
__all__ = ["pytest_plugins"]
pytest_plugins = ("mutation_steps",)

scenarios("features/mutation_execution.feature")


# Justification: prove command construction and unit selection without a build.
@when("the package-scoped mutation checks run", target_fixture="mutation_result")
def package_checks(mutation_checks):
    return run_checks(mutation_checks, [
        "ExecutionTests.test_package_scoped_commands_and_single_mutation",
        "ExecutionTests.test_resolution_and_invalid_units"])


# Justification: cover every exit stage and subprocess cleanup deterministically.
@when("the source restoration checks run", target_fixture="mutation_result")
def restoration_checks(mutation_checks):
    return run_checks(mutation_checks, [
        "ExecutionTests.test_restoration_on_all_outcomes_and_exceptions",
        "ExecutionTests.test_process_group_cleanup_on_timeout_and_interruption"])


# Justification: prevent AUnit failures or empty filters from becoming survivors.
@when("the outcome classification checks run", target_fixture="mutation_result")
def classification_checks(mutation_checks):
    return run_checks(mutation_checks, [
        "ExecutionTests.test_aunit_summary_fails_closed",
        "ExecutionTests.test_scoring_survivors_and_max"])


# Justification: verify the limit and shared deadline using a clock without waiting.
@when("the execution bound checks run", target_fixture="mutation_result")
def bound_checks(mutation_checks):
    return run_checks(mutation_checks, [
        "ExecutionTests.test_one_shared_deadline_and_expiry_without_waiting",
        "ExecutionTests.test_scoring_survivors_and_max"])


# Justification: keep mutation opt-in and reject invalid CLI bounds before any build.
@when("the mutation guardrail checks run", target_fixture="mutation_result")
def guardrail_checks(mutation_checks):
    return run_checks(mutation_checks, ["ExecutionTests.test_guardrails_and_cli"])
