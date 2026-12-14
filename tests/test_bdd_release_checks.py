"""BDD checks for the release archive rules and the offline release check (stand-in alr, throwaway repositories)."""
import os
import re
import shutil
import stat
import subprocess
import tempfile
import tomllib
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
LIMIT = 5_000_000
bdd.scenarios("features/release_checks.feature")
# The stand-in writes its arguments to a file; FAKE_BUILD_RC makes the build step fail.
FAKE_ALR = """#!/bin/sh
printf "%s\n" "$*" >> "$FAKE_ARGS"
case "$*" in
  *build*) exit "${FAKE_BUILD_RC:-0}" ;;
esac
exit 0
"""
GIT_ENV = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.invalid", "GIT_COMMITTER_NAME": "t",
           "GIT_COMMITTER_EMAIL": "t@example.invalid", "GIT_CONFIG_GLOBAL": "/dev/null",
           "GIT_CONFIG_SYSTEM": "/dev/null"}
def git(repo, *args):
    env = {**os.environ, **GIT_ENV}
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=True, env=env)
def scratch():
    build = ROOT / "obj"
    build.mkdir(exist_ok=True)
    folder = tempfile.TemporaryDirectory(dir=build)
    return folder, Path(folder.name)
def make_repo(base, name="repo", reference=False, fixtures=True, attributes=True, blob=0, manifest=None):
    """A committed throwaway repository whose tag, if a test needs one, is made inside it only."""
    repo = base / name
    repo.mkdir()
    git(repo, "init", "-q")
    shutil.copy(ROOT / "alire.toml", repo / "alire.toml")
    if manifest is not None:
        (repo / "alire.toml").write_text(manifest, encoding="utf-8")
    if attributes:
        shutil.copy(ROOT / ".gitattributes", repo / ".gitattributes")
    (repo / "src").mkdir()
    (repo / "src" / "unit.ads").write_text("package Unit is end Unit;\n", encoding="utf-8")
    if fixtures:
        (repo / "tests" / "fixtures").mkdir(parents=True)
        (repo / "tests" / "fixtures" / "rows.tsv").write_text("1\t2\n", encoding="utf-8")
    if reference:
        (repo / "reference" / "mpu").mkdir(parents=True)
        (repo / "reference" / "mpu" / "README").write_text("vendored\n", encoding="utf-8")
    if blob:
        (repo / "blob.bin").write_bytes(os.urandom(blob))
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", "tree")
    return repo
def run_tool(script, repo, *args, base, extra=None, with_fake=False):
    env = {"PATH": "/usr/bin:/bin", "HOME": str(base), "TMPDIR": str(base), "MPUADA_REPO": str(repo), **GIT_ENV}
    if with_fake:
        fake_bin = base / "fakebin"
        if not fake_bin.exists():
            fake_bin.mkdir()
            tool = fake_bin / "alr"
            tool.write_text(FAKE_ALR, encoding="utf-8")
            tool.chmod(tool.stat().st_mode | stat.S_IXUSR)
        env["PATH"] = f"{fake_bin}:/usr/bin:/bin"
        env["FAKE_ARGS"] = str(base / "args")
    env.update(extra or {})
    return subprocess.run(["sh", str(ROOT / "tools" / script), *args], env=env, capture_output=True, text=True,
                          check=False)
def calls(base):
    path = base / "args"
    return path.read_text(encoding="utf-8").splitlines() if path.exists() else []
def reset_calls(base):
    (base / "args").unlink(missing_ok=True)
# Scenario 1
def tree_with_rule():
    assert "reference/ export-ignore" in (ROOT / ".gitattributes").read_text(encoding="utf-8").splitlines()
    return {}
bdd.given("a committed tree with the reference export rule", target_fixture="ctx")(tree_with_rule)
def archive_head(ctx):
    result = subprocess.run(["sh", str(ROOT / "tools/check_archive.sh"), "HEAD"], capture_output=True, text=True,
                            check=False, env={**os.environ, "MPUADA_REPO": str(ROOT)})
    return {**ctx, "result": result}
bdd.when("tools/check_archive.sh archives HEAD and lists it", target_fixture="ctx")(archive_head)
def archive_passes(ctx):
    result = ctx["result"]
    assert result.returncode == 0, result.stdout
    size = int(re.search(r"size (\d+) bytes", result.stdout).group(1))
    assert 0 < size <= LIMIT
    assert "reference/ paths: 0" in result.stdout
bdd.then("it prints the size in bytes, finds no reference path and passes within the limit")(archive_passes)
def archive_fails(ctx):
    folder, base = scratch()
    try:
        good = run_tool("check_archive.sh", make_repo(base, "good"), base=base)
        assert good.returncode == 0, good.stdout
        with_ref = run_tool("check_archive.sh", make_repo(base, "ref", reference=True, attributes=False), base=base)
        assert with_ref.returncode == 1 and "reference/ is in the archive" in with_ref.stdout, with_ref.stdout
        no_fix = run_tool("check_archive.sh", make_repo(base, "nofix", fixtures=False), base=base)
        assert no_fix.returncode == 1 and "tests/fixtures is not in the archive" in no_fix.stdout, no_fix.stdout
        big = run_tool("check_archive.sh", make_repo(base, "big", blob=6000), base=base,
                       extra={"MPUADA_ARCHIVE_LIMIT": "5000"})
        assert big.returncode == 1 and "size above the limit" in big.stdout, big.stdout
        small = run_tool("check_archive.sh", make_repo(base, "small", blob=6000), base=base,
                         extra={"MPUADA_ARCHIVE_LIMIT": "50000"})
        assert small.returncode == 0, small.stdout
    finally:
        folder.cleanup()
bdd.then("it fails for an archive with a reference entry, one without fixtures and one above the limit")(archive_fails)
# Scenario 2
def inputs():
    return {"attributes": (ROOT / ".gitattributes").read_text(encoding="utf-8"),
            "plan": (ROOT / "PLAN.md").read_text(encoding="utf-8")}
bdd.given(".gitattributes, the archive listing and PLAN.md of the repository", target_fixture="ctx")(inputs)
def inspect_archive(ctx):
    listing = subprocess.run(f"git -C {ROOT} archive --format=tar.gz HEAD | tar -tz", shell=True, capture_output=True,
                             text=True, check=True).stdout.splitlines()
    size = int(subprocess.run(f"git -C {ROOT} archive --format=tar.gz HEAD | wc -c", shell=True,
                              capture_output=True, text=True, check=True).stdout)
    return {**ctx, "listing": listing, "size": size}
bdd.when("the release archive is inspected", target_fixture="ctx")(inspect_archive)
def rules_and_record(ctx):
    assert "tests/src/all_suites.adb merge=union" in ctx["attributes"].splitlines()
    assert "reference/ export-ignore" in ctx["attributes"].splitlines()
    assert not [p for p in ctx["listing"] if p.startswith("reference/")]
    assert any(p.startswith("tests/fixtures/") and p.endswith(".tsv") for p in ctx["listing"])
    plan = ctx["plan"]
    assert "`reference/ export-ignore`" in plan and "`tests/fixtures` ships" in plan
    recorded = int(re.search(r"is ([\d,]+) bytes \(2\.2 MB\)", plan).group(1).replace(",", ""))
    assert abs(ctx["size"] - recorded) <= recorded // 4, (ctx["size"], recorded)
bdd.then("the all_suites merge rule remains, the fixtures ship and PLAN.md records the rule, the decision and the size")(
    rules_and_record)
# Scenarios 3 and 4
def checkout():
    folder, base = scratch()
    repo = make_repo(base)
    return {"folder": folder, "base": base, "repo": repo}
bdd.given("a clean throwaway checkout with valid manifest metadata and a stand-in alr", target_fixture="ctx")(checkout)
def run_plain(ctx):
    base, repo = ctx["base"], ctx["repo"]
    version = tomllib.loads((repo / "alire.toml").read_text(encoding="utf-8"))["version"]
    git(repo, "tag", f"v{version}")  # a tag in the throwaway repository only
    ctx["version"] = version
    ctx["plain"] = run_tool("release_check.sh", repo, base=base, with_fake=True)
    ctx["plain_calls"] = calls(base)
    reset_calls(base)
    ctx["tagged"] = run_tool("release_check.sh", repo, f"v{version}", base=base, with_fake=True)
    ctx["tagged_calls"] = calls(base)
    reset_calls(base)
    return ctx
bdd.when("tools/release_check.sh runs with no tag or a matching tag", target_fixture="ctx")(run_plain)
def passes(ctx):
    try:
        for key in ("plain", "tagged"):
            assert ctx[key].returncode == 0, ctx[key].stdout
            assert "== release: green" in ctx[key].stdout
            assert "archive: green" in ctx[key].stdout
        assert ctx["plain_calls"] == ["-n build --release"] and ctx["tagged_calls"] == ["-n build --release"]
    except AssertionError:
        ctx["folder"].cleanup()
        raise
bdd.then("it passes after the stand-in builds with alr -n build --release")(passes)
def manifest_text(repo):
    return (repo / "alire.toml").read_text(encoding="utf-8")
def fails_for_each(ctx):
    base, repo = ctx["base"], ctx["repo"]
    good = manifest_text(repo)
    try:
        def fails(name, text, *args, **kw):
            result = run_tool("release_check.sh", kw.pop("repo", repo), *args, base=base, with_fake=True, **kw)
            assert result.returncode == 1 and text in result.stdout, (name, result.stdout)
            assert not calls(base) or name in ("build", "archive"), (name, calls(base))
            reset_calls(base)
        def commit(text, name):
            clone = make_repo(base, name, manifest=text)
            return clone
        long_desc = re.sub(r'description = ".*"', 'description = "' + "x" * 73 + '"', good)
        fails("overlong", "description has 73 characters", repo=commit(long_desc, "long"))
        missing = re.sub(r'(?m)^website = .*\n', "", good)
        fails("missing", "missing or empty: website", repo=commit(missing, "miss"))
        empty = re.sub(r'(?m)^maintainers-logins = .*', "maintainers-logins = []", good)
        fails("empty", "missing or empty: maintainers-logins", repo=commit(empty, "empty"))
        fails("tag", "does not match version", "v9.9.9")
        (repo / "untracked.txt").write_text("dirty\n", encoding="utf-8")
        fails("dirty", "worktree is not clean")
        (repo / "untracked.txt").unlink()
        fails("build", "alr -n build --release failed", extra={"FAKE_BUILD_RC": "1"})
        no_fix = make_repo(base, "nofix", fixtures=False)
        fails("archive", "archive check failed", repo=no_fix)
        # A tag that exists but points at an older commit.
        git(repo, "tag", f"v{ctx['version']}-old")
        stale = make_repo(base, "stale")
        git(stale, "tag", f"v{ctx['version']}")
        (stale / "more.txt").write_text("more\n", encoding="utf-8")
        git(stale, "add", "-A")
        git(stale, "commit", "-q", "-m", "more")
        fails("tag-head", "does not point at HEAD", f"v{ctx['version']}", repo=stale)
    finally:
        ctx["folder"].cleanup()
bdd.then("it fails for bad metadata, a mismatched tag, a dirty worktree, a failed build and a failed archive check")(
    fails_for_each)
def run_modes(ctx):
    base, repo = ctx["base"], ctx["repo"]
    results = {}
    for label, extra in (("unset", {}), ("zero", {"MPUADA_PUBLISH_DRY": "0"}), ("true", {"MPUADA_PUBLISH_DRY": "true"}),
                         ("empty", {"MPUADA_PUBLISH_DRY": ""}), ("one", {"MPUADA_PUBLISH_DRY": "1"})):
        result = run_tool("release_check.sh", repo, base=base, with_fake=True, extra=extra)
        results[label] = (result.returncode, calls(base))
        reset_calls(base)
    return {**ctx, "results": results}
bdd.when("tools/release_check.sh runs with the publish opt-in unset, set to another value and set to 1",
         target_fixture="ctx")(run_modes)
def publish_rule(ctx):
    try:
        for label in ("unset", "zero", "true", "empty"):
            code, seen = ctx["results"][label]
            assert code == 0 and seen == ["-n build --release"], (label, seen)
        code, seen = ctx["results"]["one"]
        assert code == 0 and seen == ["-n build --release", "publish --skip-submit"], seen
        for forbidden in (ROOT / ".github/workflows/ci.yml", ROOT / "tools/gate.sh"):
            text = forbidden.read_text(encoding="utf-8")
            assert "alr publish" not in text and "release_check" not in text, forbidden
        assert "alr publish --help" in (ROOT / "PLAN.md").read_text(encoding="utf-8")
        assert "--skip-submit" in (ROOT / "PLAN.md").read_text(encoding="utf-8")
    finally:
        ctx["folder"].cleanup()
bdd.then("publish is called only with MPUADA_PUBLISH_DRY=1 and then with --skip-submit")(publish_rule)
