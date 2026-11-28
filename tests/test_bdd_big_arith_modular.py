"""BDD bridge for Big.Arith; build the checked Ada tests before pytest."""

import subprocess
import time

from pytest_bdd import scenarios, then, when

# Reuse the foundation runner, source and backend guardrail step definitions.
from test_bdd_big_foundation import (
    ROOT, accounting as foundation_accounting, assert_passed,
    run_foundation, runner, sources,
)

scenarios("features/big_arith_modular.feature")


# Justification: reuse the checked runner with this family's name filter.
@when("the Big modular suite runs", target_fixture="completed")
def run_modular(runner):
    started = time.monotonic()
    result = subprocess.run(
        ["nice", "-n", "10", str(runner), "Big modular"],
        cwd=ROOT / "tests", capture_output=True, text=True, timeout=59,
        check=False,
    )
    assert time.monotonic() - started < 60
    assert_passed(result)
    return result


# Justification: compiled edge tests exercise the result types and contracts.
@then("the modular API and signed edge contracts pass")
def api(completed):
    assert_passed(completed)
    spec = (ROOT / "src/math_prime_util-big-arith.ads").read_text()
    for name in ("Addmod", "Mulmod", "Powmod", "Invmod", "Divmod",
                 "Gcd", "Lcm", "Gcdext", "Jacobi", "Kronecker"):
        assert f"function {name} (" in spec
    assert "D, X, Y : BI.Big_Integer;" in spec
    assert "return Optional_Big" in spec


# Justification: counters distinguish this subgroup from the full replay.
@then("all 130 modular rows pass")
def modular(completed):
    assert "replay big-modular replayed=130 skipped=0" in assert_passed(completed)


# Justification: counters and checked identities prove Euclidean coverage.
@then("all 105 Euclidean rows and boundary identities pass")
def euclidean(completed):
    assert "replay big-euclidean replayed=105 skipped=0" in assert_passed(completed)


# Justification: counters and checked domain edges prove symbol coverage.
@then("all 94 symbol rows and domain edges pass")
def symbols(completed):
    assert "replay big-symbols replayed=94 skipped=0" in assert_passed(completed)


# Justification: require the printed total and Ada's completeness assertion.
@then("exactly 329 arithmetic rows are replayed without skips")
def accounting(completed):
    assert "replay big-arith replayed=329 skipped=0" in assert_passed(completed)


# Justification: rerun importing foundation tests to detect helper regressions.
@then("modular tests and existing foundation helpers pass within one minute")
def integration(completed, runner):
    assert_passed(completed)
    foundation_accounting(run_foundation(runner))


# Justification: inspect changed paths without board access or state files.
@then("modular changes obey the authorized scope")
def authorized_scope():
    allowed = {
        "src/math_prime_util-big-arith.ads",
        "src/math_prime_util-big-arith.adb",
        "tests/src/compat_big_arith.adb",
        "tests/features/big_arith_modular.feature",
        "tests/test_bdd_big_arith_modular.py",
        "docs/worker-notes/demand-485f9be64a0b4944b9f529a67e76032b.md",
    }
    for args in (("diff", "--name-only", "HEAD"),
                 ("ls-files", "--others", "--exclude-standard")):
        result = subprocess.run(
            ["git", *args], cwd=ROOT, capture_output=True, text=True,
            timeout=5, check=True,
        )
        assert set(result.stdout.splitlines()) <= allowed, result.stdout


# Justification: check this backend while preserving unrelated existing comments.
@when("the modular backend scope is inspected", target_fixture="backend")
def modular_backend():
    return subprocess.run(
        ["rg", "-n", "-i", "gmp", "src/math_prime_util-big-arith.ads",
         "src/math_prime_util-big-arith.adb", "alire.toml", "tests/alire.toml"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=False,
    )


# Justification: enforce the dependency guardrail with the shared foundation check.
@then("the modular backend has no external dependency")
def standard_backend(backend):
    from test_bdd_big_foundation import scope

    scope(backend)
