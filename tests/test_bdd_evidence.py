"""Static checks of the recorded benchmark and mutation evidence in docs/."""
from pathlib import Path
import re
import subprocess
import sys
from pytest_bdd import given, scenarios, then, when
from mutation_steps import run_checks

# Public entry point discovered dynamically by pytest.
__all__ = ["pytest_plugins"]
pytest_plugins = ("mutation_steps",)
scenarios("features/benchmark_evidence.feature",
          "features/mutation_evidence.feature",
          "features/tooling_validation.feature")
ROOT = Path(__file__).resolve().parent.parent
COUNTS = {"is_prime": 1_000_000, "bpsw": 100_000, "next_prime": 100_000,
          "prime_count_1e10": 1, "prime_count_1e12": 1, "nth_prime": 1,
          "factor_semiprime": 20_000, "factor_small": 2_000}
def rows(text, columns):
    """Markdown table rows (without the separator) that have this many cells."""
    found = []
    for line in text.splitlines():
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        if line.startswith("|") and len(cells) == columns and not set(cells[0]) <= {"-", ":"}:
            found.append(cells)
    return found
def number(text, label):
    return int(re.search(label + r"\D*(\d+)", text).group(1))
# Justification: the evidence documents are plain text read once per scenario.
@given("the recorded evidence documents", target_fixture="docs")
def docs():
    return {name: (ROOT / "docs" / name).read_text()
            for name in ("performance.md", "mutation-testing.md")}
# Justification: the Ada run table has its own four-column layout to parse.
@when("the Ada run table is read", target_fixture="ada_run")
def ada_run(docs):
    section = docs["performance.md"].split("## Ada run")[1].split("\n## ")[0]
    return rows(section, 4)[1:]
# Justification: each workload must show name, count, seconds and checksum.
@then("every enumerated workload has its name, item count, seconds and checksum")
def complete_run(ada_run):
    assert [r[0] for r in ada_run] == list(COUNTS)
    for name, count, seconds, checksum in ada_run:
        assert int(count) == COUNTS[name] and float(seconds) > 0
        assert 0 <= int(checksum) < 1_000_000_007
# Justification: the comparison table has seven columns unlike the Ada run table.
@when("the comparison table is read", target_fixture="comparison")
def comparison(docs):
    section = docs["performance.md"].split("## Comparison")[1].split("\n## ")[0]
    return section, rows(section, 7)[1:]
# Justification: ratios must follow from the recorded seconds, not be typed freely.
@then("it has commands, host class, date, GNAT version, seconds and consistent ratios")
def comparison_ok(docs, comparison):
    text = docs["performance.md"]
    for needle in ("bench_main", "bench_perl.pl", "bench_vs_perl.sh --compare"):
        assert needle in text
    assert re.search(r"GNAT \d+\.\d+", text) and re.search(r"20\d\d-\d\d-\d\d", text)
    section, table = comparison
    assert [r[0] for r in table] == list(COUNTS)
    for _name, host, date, gnat, ada, perl, ratio in table:
        assert host and date and gnat.startswith("GNAT")
        assert abs(float(ada) / float(perl) - float(ratio)) <= 0.0006 * float(ratio) + 0.0006
# Justification: the mutation totals are one line each in the document.
@when("the mutation totals are read", target_fixture="totals")
def totals(docs):
    text = docs["mutation-testing.md"]
    keys = ("attempted", "noncompiling", "counted", "killed", "survived")
    return {k: number(text, r"(?im)^- " + k + r":") for k in keys}
# Justification: arithmetic of the totals must agree with the package name.
@then("the package is named and the totals add up")
def totals_ok(docs, totals):
    assert "Math_Prime_Util.Intmont" in docs["mutation-testing.md"]
    assert totals["attempted"] == totals["noncompiling"] + totals["counted"]
    assert totals["counted"] == totals["killed"] + totals["survived"]
# Justification: triage lines are the bullets that start with "survivor".
@when("the survivor triage lines are read", target_fixture="triage")
def triage(docs):
    return re.findall(r"(?m)^- survivor .*$", docs["mutation-testing.md"])
# Justification: one disposition per survivor, and added tests stay short.
@then("every survivor has one allowed disposition")
def triage_ok(docs, totals, triage):
    assert len(triage) == totals["survived"]
    for line in triage:
        assert len(re.findall(r": (equivalent|missing test|fixed by new test)\b", line)) == 1
        if "fixed by new test" in line:
            assert number(line, r"test is") < 20
# Justification: run the real isolated tool tests as a subprocess under -I.
@when("the mutation tool tests run isolated", target_fixture="mutation_result")
def tool_tests():
    result = subprocess.run([sys.executable, "-I", str(ROOT / "tools/test_mutate.py")],
                            capture_output=True, text=True, timeout=59)
    return result.returncode == 0, 0.0, result.stdout + result.stderr
# Justification: the gate runtime claim is a ratio of two recorded numbers.
@when("the gate runtimes are read", target_fixture="gate_times")
def gate_times(docs):
    text = docs["performance.md"]
    return number(text, r"(?m)^- Original gate seconds:"), number(text, r"(?m)^- Final gate seconds:")
# Justification: five percent is the owner limit on gate slowdown.
@then("the final gate takes at most five percent longer and runs no manual tool")
def gate_ok(gate_times):
    original, final = gate_times
    assert final <= original * 1.05
    gate = (ROOT / "tools/gate.sh").read_text()
    assert "bench" not in gate and "mutate" not in gate
# Justification: scan only files this work added for forbidden constructs.
@when("the added files are scanned", target_fixture="scanned")
def scanned():
    names = ["bench/src/bench_main.adb", "tools/mutate.py", "tools/bench_vs_perl.sh",
             "docs/performance.md", "docs/mutation-testing.md"]
    return {n: (ROOT / n).read_text() for n in names}
# Justification: owner guardrails are source-text rules, checked on the text.
@then("no suppression pragma or operational state file is present")
def guardrails(scanned):
    for name, text in scanned.items():
        code = text if not name.endswith(".md") else ""
        for forbidden in ("pragma Unreferenced", "pragma Warnings", "pragma Suppress"):
            assert forbidden not in code, (name, forbidden)
    assert not list((ROOT / "docs").glob("*.state")) and not (ROOT / "docs/state").exists()
