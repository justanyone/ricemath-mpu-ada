"""BDD checks for docs/bigint-coverage.md; standard library only, no Ada build."""

import re
import subprocess
import sys
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")

ROOT = Path(__file__).resolve().parent.parent
GROUPS = ("Configuration", "Real_Result", "Native_Range", "Collection_Index", "Native_Only")
bdd.scenarios("features/bigint_coverage_record.feature")


def record_text():
    """Return the text of the record."""
    return (ROOT / "docs" / "bigint-coverage.md").read_text(encoding="utf-8")


def record_rows():
    """Return the cells of each export line, with backticks removed."""
    return [[cell.strip().strip("`") for cell in line.strip("| \n").split(" | ")]
            for line in record_text().splitlines() if line.startswith("| `")]


def export_list():
    """Return all export names, read as the top of the record says."""
    util = (ROOT / "reference/mpu/lib/Math/Prime/Util.pm").read_text(encoding="utf-8")
    main = re.search(r"our @EXPORT_OK =\s*qw\((.*?)\);", util, re.S).group(1).split()
    appended = re.search(r"push @EXPORT_OK, \(qw/(.*?)/\);", util).group(1).split()
    return sorted(set(main + appended), key=lambda name: (name.lower(), name))


def totals():
    """Return the totals of the top as a dict: name after "Total " to number."""
    top = record_text().split("| MPU export |")[0]
    return {k: int(v) for k, v in re.findall(r"^- Total ([\w ]+): (\d+)$", top, re.M)}


def declared(full_name):
    """Return True when the function or procedure is declared in its package file."""
    package, _, name = full_name.rpartition(".")
    path = ROOT / "src" / ("math_prime_util-" + "-".join(package.split(".")[1:]).lower() + ".ads")
    spec = path.read_text(encoding="utf-8").lower() if path.is_file() else ""
    return re.search(r"\b(function|procedure)\s+" + re.escape(name.lower()) + r"\b", spec) is not None


def fixture_files(name):
    """Return the fixture file names that have a row whose first field is the name."""
    return {path.name for path in (ROOT / "tests" / "fixtures").glob("*.tsv")
            if any(line.split("\t")[0] == name
                   for line in path.read_text(encoding="utf-8").splitlines())}


def top_names_source():
    """Check that the top names the list file and both variables."""
    top = record_text().split("| MPU export |")[0]
    for word in ("reference/mpu/lib/Math/Prime/Util.pm", "@EXPORT_OK", "push @EXPORT_OK"):
        assert word in top, word


def top_defines_groups():
    """Check that the top defines each reason group once as a list item."""
    top = record_text().split("| MPU export |")[0]
    for group in GROUPS:
        assert len(re.findall(r"^- \*\*" + group + r"\*\*:", top, re.M)) == 1, group


def lines_equal_exports():
    """Check one line for each export of the list, in order, and no other line."""
    names = [row[0] for row in record_rows()]
    assert len(names) > 400
    assert names == export_list()


def functions_declared():
    """Check that each native and each Big function of each line is declared."""
    bad = [row[0] for row in record_rows()
           if not declared(row[1]) or (not row[2].startswith("reason: ") and not declared(row[2]))]
    assert bad == []


def reason_groups():
    """Check that each line without a Big function names one group."""
    bad = [row[0] for row in record_rows()
           if row[2].startswith("reason: ") and row[2][len("reason: "):] not in GROUPS]
    assert bad == []


def fixtures_have_rows():
    """Check that the fixture cell equals the files that have rows of the export."""
    bad = [row[0] for row in record_rows()
           if (set() if row[3] == "none" else set(row[3].replace("`", "").split(", ")))
           != fixture_files(row[0])]
    assert bad == []


def totals_equal_counts():
    """Check each total against the counted lines: exports, Big form, each group."""
    rows = record_rows()
    want = {"exports": len(rows), "with a Big form": sum(not r[2].startswith("reason: ") for r in rows)}
    want.update({g: sum(r[2] == "reason: " + g for r in rows) for g in GROUPS})
    got = totals()
    assert got == want


def totals_add_up():
    """Check that the Big form total and the group totals sum to the export total."""
    got = totals()
    assert got["with a Big form"] + sum(got[g] for g in GROUPS) == got["exports"]


def run_tool(*options):
    """Run the tool with plain python3 -I and return the finished process."""
    return subprocess.run([sys.executable, "-I", str(ROOT / "tools" / "check_bigint_coverage.py"), *options],
                          capture_output=True, text=True, check=False)


def tool_passes_on_record():
    """Check that the tool ends with exit code 0 and prints the totals of the record."""
    done = run_tool()
    assert done.returncode == 0, done.stdout
    assert f"exports: {totals()['exports']}" in done.stdout
    assert all(f"{group}: " in done.stdout for group in GROUPS)


def tool_self_test_passes():
    """Check that the self-test finds the three faults and ends with exit code 0."""
    done = run_tool("--self-test")
    assert done.returncode == 0, done.stdout
    assert done.stdout.count(": found") == 3 and "NOT FOUND" not in done.stdout


def gate_step_runs_tool():
    """Check that one gate step runs the tool on the record and then with --self-test."""
    gate = (ROOT / "tools" / "gate.sh").read_text(encoding="utf-8")
    step = gate.split("step bigint-coverage\n")[1].split("step ")[0]
    commands = [line.split("python3 -I ")[1] for line in step.splitlines() if "python3 -I" in line]
    assert commands == ["tools/check_bigint_coverage.py", "tools/check_bigint_coverage.py --self-test"]


# Justification: the record file is the subject of every scenario.
bdd.given("the coverage record docs/bigint-coverage.md", target_fixture="record")(record_text)
# Justification: read the export list the way the top of the record says.
bdd.given("the export list read from reference/mpu/lib/Math/Prime/Util.pm", target_fixture="exports")(export_list)
# Justification: criterion 1, the source of the list.
bdd.then("its top names the export list file and the two variables that give the list")(top_names_source)
# Justification: criterion 1, the reason groups.
bdd.then("its top defines the five reason groups")(top_defines_groups)
# Justification: criterion 1, the lines equal the whole export list.
bdd.then("the export lines equal the whole export list in lower-case order")(lines_equal_exports)
# Justification: criterion 3, each Ada name is declared.
bdd.then("each Ada function of each line is declared in a file src/*.ads")(functions_declared)
# Justification: criterion 3, a line without a Big form names a group.
bdd.then("each line without a Big function names one reason group of the top")(reason_groups)
# Justification: criterion 3, the fixture files have rows of the export.
bdd.then("each fixture file of each line has rows of the export")(fixtures_have_rows)
# Justification: criterion 3, each total equals its count.
bdd.then("each total of its top equals the count of its lines")(totals_equal_counts)
# Justification: criterion 3, the sum of the totals equals the number of exports.
bdd.then("the totals add up to the number of exports")(totals_add_up)
# Justification: criterion 1, the tool passes on the record.
bdd.then("the tool tools/check_bigint_coverage.py ends with exit code 0 and prints the totals")(tool_passes_on_record)
# Justification: criterion 2, the self-test finds each of the three faults.
bdd.then("the self-test of the tool ends with exit code 0 after it found three faults")(tool_self_test_passes)
# Justification: criterion 5, the gate has the new step.
bdd.then("tools/gate.sh has one step that runs the tool and then its self-test")(gate_step_runs_tool)
