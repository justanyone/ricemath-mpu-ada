"""BDD checks for the wide random replay and its published inventory."""
import re
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
import bdd_steps as shared

bdd.scenarios("features/big_wide_random.feature")
# Justification: register shared runner and verdict steps for this feature.
bdd.given("the compiled powers test runner", target_fixture="powers_runner")(shared.powers_runner)
bdd.then("the selected AUnit test passes within one minute")(shared.selected_test_passes)
ROOT = Path(__file__).resolve().parent.parent


# Justification: exercise the third replay through the shared checked AUnit runner.
def replay(powers_runner):
    return shared.run_selected(powers_runner, "Big native wide : 464 wide random rows")


bdd.when("the wide random replay runs", target_fixture="result")(replay)

# Justification: the summary must account for all 506 rows, including typed skips.
def replay_counts(result):
    assert "replay compat_big_native_wide_3 replayed=464 skipped=42" in result.stdout


bdd.then("the wide random replay accounts for every selected row")(replay_counts)

# Justification: document validation needs the committed inventory text.
def record():
    return (ROOT / "docs/bigint-coverage.md").read_text()


bdd.given("the bigint coverage record", target_fixture="record")(record)

# Justification: count actual table rows instead of relying on stated totals.
def rows(record):
    return [line.split(" | ") for line in record.splitlines()
            if line.startswith("| `")]


bdd.when("its export rows are counted", target_fixture="rows")(rows)

# Justification: compare against the read-only oracle to catch omissions and duplicates.
def exports(record, rows):
    oracle = (ROOT / "reference/mpu/lib/Math/Prime/Util.pm").read_text()
    main = re.search(r"our @EXPORT_OK\s*=\s*qw\((.*?)\);", oracle, re.DOTALL)
    appended = re.search(r"push @EXPORT_OK, \(qw/(.*?)/\)", oracle, re.DOTALL)
    assert main is not None and appended is not None
    names = main[1].split() + appended[1].split()
    actual = [row[0].removeprefix("| `").removesuffix("`") for row in rows]
    assert len(actual) == len(set(actual)) == 416
    assert set(actual) == set(names)
    for row in rows:
        assert row[1].startswith("`Math_Prime_Util.")
        if row[2].startswith("— "):
            assert "**" + row[2][2:] + "**:" in record
        else:
            assert row[2].startswith("`Math_Prime_Util.")
        assert row[3].strip(" |")


bdd.then("all 416 oracle exports have a Big form or a defined reason")(exports)

# Justification: compare documentation with branch specs and immutable fixture data.
def inventory():
    readme = (ROOT / "README.md").read_text()
    specs = list((ROOT / "src").glob("math_prime_util-big-*.ads"))
    packages = []
    for spec in specs:
        package = re.search(r"package Math_Prime_Util\.(Big\.[\w.]+)", spec.read_text())
        assert package is not None, spec
        packages.append(package[1])
    fixtures = list((ROOT / "tests/fixtures").glob("*.tsv"))
    count = sum(bool(line.strip()) and not line.startswith("#")
                for path in fixtures for line in path.read_text().splitlines())
    return readme, packages, len(fixtures), count


bdd.when("the README API and fixture numbers are checked", target_fixture="inventory")(inventory)

# Justification: prevent the README from reverting to the old fixture and package counts.
def readme_inventory(inventory):
    readme, packages, files, rows = inventory
    assert files == 45
    assert rows == 286980
    assert f"| Fixture files | {files} (44 arithmetic/random + 1 configuration) |" in readme
    assert f"| Fixture rows | {rows} (286958 arithmetic/random + 22 configuration) |" in readme
    for package in packages:
        assert f"| `{package}` |" in readme

bdd.then("every Big child and all 44 fixture files are documented")(readme_inventory)
