"""BDD checks for the verification record, the gate wiring and the standing guardrails."""
import importlib.util
import os
import re
import subprocess
import time
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
# The parent head of this row; the diff checks compare against it when it is in the history.
PARENT = os.environ.get("MPUADA_VERIFY_BASE", "d2d526a50277eae6f6aba75ebb4edfcce47c0898")
bdd.scenarios("features/verification_gate.feature")
def load(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / f"tools/{name}.py")
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
def record():
    return (ROOT / "docs/verification.md").read_text(encoding="utf-8")
def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=False)
def changed_paths():
    """Paths changed since the parent head (empty list when MPUADA_VERIFY_BASE is not set or the parent is not in this history)."""
    if "MPUADA_VERIFY_BASE" not in os.environ:
        return []
    if git("cat-file", "-e", PARENT + "^{commit}").returncode != 0:
        return []
    names = git("diff", "--name-only", PARENT).stdout.split()
    return names + git("ls-files", "--others", "--exclude-standard").stdout.split()
def gate_text():
    return (ROOT / "tools/gate.sh").read_text(encoding="utf-8")
def gate_calls_scripts(text):
    return [line for line in text.splitlines()
            if not line.lstrip().startswith("#") and re.search(r"tools/(prove|cover)\.sh", line)]
def count_diagnostics(path):
    text = Path(path).read_text(encoding="utf-8", errors="replace")
    return sum(1 for line in text.splitlines() if "warning:" in line or "(style)" in line)
# Reused: the record text, as in test_bdd_verification_proof.py.
bdd.given("the verification record docs/verification.md", target_fixture="text")(record)
def record_has_discovery(text):
    for command in ("command -v gnatprove gnatcov", "alr -n search gnatprove",
                    "alr -n search gnatcov", "alire/releases", "alire/toolchains"):
        assert command in text
bdd.then("it lists each tool discovery command with its output")(record_has_discovery)
# New step: the evidence parts that scenario one names are checked as text of the record.
def record_has_evidence(text):
    assert re.search(r"\b2026-11-28\b", text)
    for version in ("alr 2.1.1", "GNAT 16.1.0", "GPRBUILD 26.0.0"):
        assert version in text
    assert "sh tools/prove.sh" in text and "sh tools/cover.sh" in text
    assert "tool missing: gnatprove" in text and "tool missing: gnatcov" in text
    assert "No real proof and no real coverage was measured" in text
    assert "not measured" in text.lower()
bdd.then("it holds the date, the tool versions, the invocation commands and the not measured statement")(
    record_has_evidence)
# New step: reads PLAN.md and tools/gate.sh, the two files scenario two judges.
def read_plan_and_gate():
    return {"plan": (ROOT / "PLAN.md").read_text(encoding="utf-8"), "gate": gate_text()}
bdd.when("the missing verification tools are checked in PLAN.md and tools/gate.sh",
         target_fixture="files")(read_plan_and_gate)
# New step: each VERIFY entry of a missing tool must carry the dated finding.
def plan_has_findings(files):
    plan = files["plan"]
    entries = [i for i, line in enumerate(plan.splitlines())
               if "VERIFY" in line and ("gnatprove" in line or "gnatcov" in line)]
    assert entries, "PLAN.md has no VERIFY entry for gnatprove or gnatcov"
    lines = plan.splitlines()
    for index in entries:
        block = " ".join(lines[index:index + 4])
        assert "Finding 2026-11-28" in block, lines[index]
        assert "tool missing" in block and "not installed" in block
    # Each VERIFY entry has its own finding; other sections of PLAN.md may hold more.
    assert plan.count("Finding 2026-11-28") >= len(entries)
bdd.then("PLAN.md records the finding at each VERIFY entry for the missing tool")(plan_has_findings)
# New step: the gate omits both scripts, while keeping the stand-in unit test steps.
def gate_omits_scripts(files):
    assert gate_calls_scripts(files["gate"]) == []
    for kept in ("step prove-tests", "step cover-tests", "tools/test_prove.py", "tools/test_cover.py"):
        assert kept in files["gate"]
    assert "step prove\n" not in files["gate"] and "step cover\n" not in files["gate"]
bdd.then("tools/gate.sh does not call tools/prove.sh or tools/cover.sh")(gate_omits_scripts)
# New step: reads the gate script and, when given, a saved full gate output (a full gate run takes minutes).
def read_gate_and_output():
    saved = os.environ.get("MPUADA_GATE_OUTPUT")
    return {"gate": gate_text(), "output": Path(saved).read_text(encoding="utf-8") if saved else None}
bdd.when("the gate script and its saved output are read", target_fixture="files")(read_gate_and_output)
# New step: no script ran green standalone, so none may be called; a saved output must end green.
def gate_rule(files):
    assert gate_calls_scripts(files["gate"]) == []
    assert files["gate"].rstrip().endswith('echo "== gate: green"')
    output = files["output"]
    if output is not None:
        assert output.rstrip().splitlines()[-1] == "== gate: green"
        assert "gate: prove skipped" not in output and "gate: cover skipped" not in output
bdd.then("the gate calls only scripts whose standalone run was green and ends with the green line")(gate_rule)
# New step: collects the changed paths and the diagnostics counts of the saved gate outputs.
def read_changes():
    parent = os.environ.get("MPUADA_GATE_PARENT_OUTPUT")
    saved = os.environ.get("MPUADA_GATE_OUTPUT")
    return {"paths": changed_paths(),
            "now": count_diagnostics(saved) if saved else None,
            "before": count_diagnostics(parent) if parent else None}
bdd.when("the changed paths and the gate output are read", target_fixture="changes")(read_changes)
# New step: Ada sources unchanged, no suppression pragma in the sources, no new diagnostics lines.
def library_preserved(changes):
    # The diff since a parent head holds the work of one row only when the caller names that
    # head: without MPUADA_VERIFY_BASE the paths list is empty and only the pragma search runs.
    assert not [p for p in changes["paths"] if p.endswith((".ads", ".adb", ".gpr", ".toml"))], changes["paths"]
    pattern = re.compile(r"pragma\s+(Suppress|Warnings)\b", re.IGNORECASE)
    for folder in ("src", "tests/src"):
        for path in (ROOT / folder).rglob("*.ad[sb]"):
            assert not pattern.search(path.read_text(encoding="utf-8", errors="replace")), path
    if changes["now"] is not None and changes["before"] is not None:
        assert changes["now"] <= changes["before"], changes
bdd.then("no Ada source file changed and no warning or suppression pragma was added")(library_preserved)
# New step: times the two stand-in suites, the slowest part of the verification BDD files.
def run_suites():
    started = time.monotonic()
    import unittest
    prove, cover = load("test_prove"), load("test_cover")
    result = unittest.TextTestRunner(stream=open(os.devnull, "w")).run(
        unittest.TestSuite([unittest.defaultTestLoader.loadTestsFromModule(prove),
                            unittest.defaultTestLoader.loadTestsFromModule(cover)]))
    return {"ok": result.wasSuccessful(), "seconds": time.monotonic() - started, "paths": changed_paths()}
bdd.when("the verification suites run with stand-in tools", target_fixture="suites")(run_suites)
# New step: duration under 60 seconds, and no changed path that names a board or a Petri net.
def guardrails(suites):
    assert suites["ok"]
    assert suites["seconds"] < 60, suites["seconds"]
    for path in suites["paths"]:
        assert not re.search(r"board|petri", path, re.IGNORECASE), path
bdd.then("they finish in under one minute and no board read or Petri net path changed")(guardrails)
