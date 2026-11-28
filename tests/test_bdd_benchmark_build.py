"""Release build acceptance for the separate benchmark crate."""
import tomllib
from pytest_bdd import given, scenarios, then, when
from benchmark_support import ROOT, run

scenarios("features/benchmark_build.feature")


# Justification: benchmark pinning is distinct from native AUnit runner lookup.
@given("the benchmark crate pins its parent")
def parent_pin():
    manifest = tomllib.loads((ROOT / "bench/alire.toml").read_text())
    assert manifest["pins"] == [{"math_prime_util": {"path": ".."}}]
    assert manifest["build-profiles"]["math_prime_util"] == "release"


# Justification: a bounded Alire invocation proves the new crate can compile.
@when("the release benchmark is built", target_fixture="build_result")
def build():
    return run(["alr", "-n", "build", "--release"], cwd=ROOT / "bench", timeout=55)


# Justification: warnings in new code must fail even if the library has old warnings.
@then("the benchmark builds without new warnings")
def built(build_result):
    assert build_result.returncode == 0, build_result.stdout + build_result.stderr
    assert "bench_main.adb: warning" not in build_result.stderr
    assert "pragma Unreferenced" not in (ROOT / "bench/src/bench_main.adb").read_text()
    assert "pragma Suppress" not in (ROOT / "bench/src/bench_main.adb").read_text()
