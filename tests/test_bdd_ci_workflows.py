"""BDD checks for the GitHub workflow files. No YAML reader is installed, so the files are read as text."""
import re
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
OLDEST = "16.1.0"  # the oldest tested GNAT, PLAN.md section 7 (CI facts)
VERIFICATION = {"prove": "tools/prove.sh", "cover": "tools/cover.sh", "docs": "tools/docs.sh"}
bdd.scenarios("features/ci_workflows.feature")
def read(name):
    return (ROOT / name).read_text(encoding="utf-8")
def jobs(text):
    """Map job id to its block of lines (two-space keys under the top-level jobs: line)."""
    body = text.split("\njobs:\n", 1)[1]
    found, name = {}, None
    for line in body.splitlines():
        match = re.fullmatch(r"  ([A-Za-z0-9_-]+):", line)
        if match:
            name = match.group(1)
            found[name] = []
        elif name:
            found[name].append(line)
    return found
def commands(block):
    return [line.split("run:", 1)[1].strip() for line in block if line.strip().startswith(("- run:", "run:"))]
def triggers(text):
    return text.split("\njobs:\n", 1)[0]
def repo():
    return {"ci": read(".github/workflows/ci.yml"), "plan": read("PLAN.md")}
bdd.given("the CI workflow and PLAN.md of the repository", target_fixture="ctx")(repo)
# Scenario 1
def read_jobs(ctx):
    return {**ctx, "jobs": jobs(ctx["ci"])}
bdd.when("job commands, toolchain selections and event conditions are read", target_fixture="ctx")(read_jobs)
def gate_job(ctx):
    block = "\n".join(ctx["jobs"]["gate"])
    assert "runs-on: ubuntu-latest" in block
    assert "gnat_native gprbuild" in block and "gnat_native=" not in block
    assert "actions/cache@" in block and "alire" in block and "unverified offline" in block
    assert commands(ctx["jobs"]["gate"])[-1] == "sh tools/gate.sh"
bdd.then("the gate job uses ubuntu-latest, the newest GNAT, an Alire cache step and sh tools/gate.sh")(gate_job)
def oldest_job(ctx):
    block = ctx["jobs"]["oldest-gnat"]
    cmds = commands(block)
    assert any(f"gnat_native={OLDEST}" in c for c in cmds)
    assert [c for c in cmds if c.startswith("alr -n build")] == ["alr -n build --release"]
    assert "GNAT 16 is the only tested major" in ctx["plan"] and "`gnat_native=16.1.0`" in ctx["plan"]
    assert "gate.sh" not in "\n".join(block)
bdd.then("the oldest-GNAT job uses the documented oldest version and only alr -n build --release builds")(oldest_job)
def platform_jobs(ctx):
    for name, runner in (("build-macos", "macos-latest"), ("build-windows", "windows-latest")):
        block = ctx["jobs"][name]
        assert f"    runs-on: {runner}" in block
        assert "    if: github.event_name == 'push'" in block
        assert commands(block)[-1] == "alr -n build --release"
    assert "if:" not in "\n".join(ctx["jobs"]["gate"] + ctx["jobs"]["oldest-gnat"])
    head = triggers(ctx["ci"])
    assert 'branches: [main, "dev-*"]' in head and "pull_request:" in head and head.count("push:") == 1
    assert "schedule" not in head and "workflow_dispatch" not in head
bdd.then("the macOS and Windows build jobs run only on push")(platform_jobs)
# Scenario 2
bdd.when("the prove, cover and docs jobs and the recorded tool results are read", target_fixture="ctx")(read_jobs)
def eligible_jobs(ctx):
    for name, script in VERIFICATION.items():
        assert (ROOT / script).is_file()
        if name not in ctx["jobs"]:
            continue
        block = ctx["jobs"][name]
        cmds = commands(block)
        call = [i for i, c in enumerate(cmds) if script in c]
        install = [i for i, c in enumerate(cmds) if c.startswith(("alr -n install", "alr -n with"))]
        assert call and install and install[0] < call[0], name
        assert "unverified offline" in "\n".join(block)
bdd.then("each job that exists installs its crate before its script and marks the step unverified offline")(
    eligible_jobs)
def omitted_jobs(ctx):
    left_out = ctx["plan"].split("Jobs left out:", 1)[1].split("\n", 1)[0]
    for name, script in VERIFICATION.items():
        if "tool missing" in read(script):  # the script itself records that the tool did not run
            assert name not in ctx["jobs"], name
            assert f"`{name}`" in left_out, name
bdd.then("a job whose tool did not run is omitted and PLAN.md names it")(omitted_jobs)
# Scenario 3
def nightly():
    return {"nightly": read(".github/workflows/nightly.yml"), "doc": read("docs/mutation-testing.md")}
bdd.given("the nightly workflow and docs/mutation-testing.md of the repository", target_fixture="ctx")(nightly)
def nightly_read(ctx):
    package = re.search(r"python3 -I tools/mutate\.py (\S+)", ctx["doc"]).group(1)
    return {**ctx, "package": package, "jobs": jobs(ctx["nightly"])}
bdd.when("the schedule, the mutation command and the upload step are read", target_fixture="ctx")(nightly_read)
def nightly_rules(ctx):
    head = triggers(ctx["nightly"])
    assert re.search(r'^on:\n  schedule:\n    - cron: "[^"]+"\n', head, re.M)
    assert "push:" not in head and "pull_request" not in head
    lines = [line for block in ctx["jobs"].values() for line in block]
    mutate = [c for c in commands(lines) if "tools/mutate.py" in c]
    assert ctx["package"] == "Math_Prime_Util.Intmont"
    assert len(mutate) == 1 and f"tools/mutate.py {ctx['package']} " in mutate[0]
    text = "\n".join(lines)
    assert "actions/upload-artifact@" in text and "unverified offline" in text
    assert "mutation-survivors.txt" in text and "name: mutation-survivors" in text
bdd.then("it has a schedule trigger, runs tools/mutate.py for the one documented package and uploads the survivors")(
    nightly_rules)
# Scenario 4
def gate_commands(ctx):
    return {**ctx, "jobs": jobs(ctx["ci"]), "nightly": read(".github/workflows/nightly.yml"),
            "gate": read("tools/gate.sh")}
bdd.when("the gate job commands and the publish references are read", target_fixture="ctx")(gate_commands)
def same_entry(ctx):
    assert commands(ctx["jobs"]["gate"]) == ["alr -n toolchain --select gnat_native gprbuild", "sh tools/gate.sh"]
    assert "alr -n build --release" in ctx["gate"] and "== gate: green" in ctx["gate"]
    for text in (ctx["ci"], ctx["nightly"], ctx["gate"]):
        assert "alr publish" not in text and "release_check" not in text and "MPUADA_PUBLISH_DRY" not in text
    assert "**CI facts**" in ctx["plan"]
bdd.then("the gate job adds no validation command, no workflow calls the publish dry run and PLAN.md records the CI facts")(
    same_entry)
