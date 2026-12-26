"""BDD checks for the Alire manifest, its test action and the STATUS.md release checklist."""
import os
import re
import subprocess
import tomllib
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
# The parent head of this row; the checklist check compares against it when it is in the history.
PARENT = os.environ.get("MPUADA_ALIRE_BASE", "e808d040a62f8abeb389711066d670f818cf3ecf")
# The tested majors are the installed GNAT toolchains on the verification host (alr -n toolchain, 2026-11-28).
TESTED_MAJORS = [16]
CHECKLIST_LINE = "`alr build` clean with the release profile; `alr test` green"
bdd.scenarios("features/alire_release.feature")
def read(name):
    return (ROOT / name).read_text(encoding="utf-8")
def files():
    return {"manifest": tomllib.loads(read("alire.toml")), "plan": read("PLAN.md"), "status": read("STATUS.md")}
bdd.given("the Alire manifest, PLAN.md and STATUS.md of the repository", target_fixture="repo")(files)
# New step: reads the gnat dependency of the manifest.
def read_gnat(repo):
    deps = {name: spec for entry in repo["manifest"].get("depends-on", []) for name, spec in entry.items()}
    return {**repo, "gnat": deps.get("gnat")}
bdd.when("the gnat dependency and the tested toolchains are read", target_fixture="repo")(read_gnat)
# New step: the bound is ">=N" with N the oldest tested major, and PLAN.md says which majors were tested.
def bound_matches(repo):
    match = re.fullmatch(r">=\s*(\d+)", repo["gnat"] or "")
    assert match, repo["gnat"]
    assert int(match.group(1)) == min(TESTED_MAJORS)
    plan = repo["plan"]
    assert '[[depends-on]] gnat = ">=%d"' % min(TESTED_MAJORS) in plan
    assert "GNAT 16 is the only tested major" in plan
bdd.then("the lower bound equals the oldest tested major and PLAN.md records it")(bound_matches)
# New step: reads the test action of the manifest.
def read_actions(repo):
    actions = [a for a in repo["manifest"].get("actions", []) if a.get("type") == "test"]
    return {**repo, "actions": actions}
bdd.when("the Alire test action and the offline result are read", target_fixture="repo")(read_actions)
# New step: one test action runs tools/test.sh and the script exists; PLAN.md has the result and the limit.
def action_runs_script(repo):
    assert len(repo["actions"]) == 1, repo["actions"]
    action = repo["actions"][0]
    assert action["command"] == ["tools/test.sh"]
    assert (ROOT / action.get("directory", ".") / action["command"][0]).is_file()
    plan = repo["plan"]
    assert "alr -n test" in plan and "alr -n build --release" in plan
    assert "ended successfully" in plan and "Limit:" in plan
bdd.then("the action runs tools/test.sh and PLAN.md records the result of alr -n test")(action_runs_script)
# New step: STATUS.md of the parent head, when it is in this history.
def read_parent_status():
    probe = subprocess.run(["git", "-C", str(ROOT), "show", PARENT + ":STATUS.md"],
                           capture_output=True, text=True, check=False)
    return {"status": read("STATUS.md"), "before": probe.stdout if probe.returncode == 0 else None}
bdd.when("the release checklist is compared with the parent head", target_fixture="repo")(read_parent_status)
# New step: changed lines differ by checkbox characters only, the item is true, the function list is kept.
def checklist_rule(repo):
    now = repo["status"].splitlines()
    lines = [line for line in now if CHECKLIST_LINE in line]
    assert len(lines) == 1
    assert lines[0].startswith(("- [ ] ", "- [x] "))
    assert sum(1 for line in now if line.startswith("- [") and "->" in line) == 428
    assert (ROOT / "tools/test.sh").is_file()
    if lines[0].startswith("- [x] "):
        assert "ended successfully" in read("PLAN.md")
    before = repo["before"]
    if before is None:
        return
    old = before.splitlines()
    assert len(old) == len(now)
    changed = [(a, b) for a, b in zip(old, now) if a != b]
    assert len(changed) <= 2, changed
    for a, b in changed:
        assert CHECKLIST_LINE in b
        assert re.sub(r"^- \[.\]", "- [ ]", a) == re.sub(r"^- \[.\]", "- [ ]", b)
bdd.then("only checkbox characters differ on the release build and test lines and the function list is kept")(
    checklist_rule)
