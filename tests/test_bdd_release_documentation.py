"""BDD checks for the offline link checker, the release metadata limits and the contributor documents."""
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
bdd.scenarios("features/release_documentation.feature")

GIT_ENV = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.invalid", "GIT_COMMITTER_NAME": "t",
           "GIT_COMMITTER_EMAIL": "t@example.invalid", "GIT_CONFIG_GLOBAL": "/dev/null",
           "GIT_CONFIG_SYSTEM": "/dev/null"}
FAKE_ALR = "#!/bin/sh\nexit 0\n"
LONG_HEAD = ("## Features\n\n[guide](docs/guide/index.md)\n\n```ada\na\nb\nc\nd\ne\n```\n")


def link_check(*files):
    """Run tools/check_links.py with an empty environment, so no proxy or network setting is passed on."""
    env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin")}
    return subprocess.run([sys.executable, "-I", str(ROOT / "tools" / "check_links.py"), *map(str, files)],
                          capture_output=True, text=True, check=False, env=env, timeout=60)


# Scenario 1: fixtures with a missing file, a missing anchor and valid links.
def link_fixtures():
    folder = tempfile.TemporaryDirectory()
    base = Path(folder.name)
    (base / "sub").mkdir()
    (base / "sub" / "keep.txt").write_text("kept\n", encoding="utf-8")
    (base / "other.md").write_text("# Other\n\n## Target\n", encoding="utf-8")
    (base / "good.md").write_text("# Good\n\n## Install here\n\n[self](#good) [install](#install-here) "
                                  "[other](other.md#target) [dir](sub/) [web](https://example.invalid/x)\n",
                                  encoding="utf-8")
    (base / "bad.md").write_text("[missing](nowhere.md)\n[anchor](other.md#nope)\n", encoding="utf-8")
    return {"folder": folder, "base": base}


# Step text is new in this module; no existing definition creates temporary Markdown fixtures.
bdd.given("temporary Markdown fixtures with a missing file, a missing anchor and valid relative links and anchors",
          target_fixture="ctx")(link_fixtures)


def run_link_fixtures(ctx):
    base = ctx["base"]
    return {**ctx, "good": link_check(base / "good.md"), "bad": link_check(base / "bad.md")}


# New When wording for the checker run on fixtures; justified by the fixture scenario above.
bdd.when("tools/check_links.py runs on them", target_fixture="ctx")(run_link_fixtures)


def rejects_and_accepts(ctx):
    try:
        assert ctx["good"].returncode == 0, ctx["good"].stdout
        assert ctx["bad"].returncode == 1, ctx["bad"].stdout
        assert "nowhere.md" in ctx["bad"].stdout and "missing anchor" in ctx["bad"].stdout, ctx["bad"].stdout
        assert "example.invalid" not in ctx["bad"].stdout + ctx["good"].stdout
    finally:
        ctx["folder"].cleanup()


# New Then wording for the fixture assertions; justified by the fixture scenario above.
bdd.then("it rejects both broken destinations and accepts the valid destinations without fetching external URLs")(
    rejects_and_accepts)


# Scenario 2: the repository, checked offline through the gate.
def repository_files(): # new given: the repository files are the input of the default run
    return {"files": [ROOT / "README.md", *sorted((ROOT / "docs" / "guide").glob("*.md"))]}


bdd.given("README.md and docs/guide/*.md of the repository", target_fixture="ctx")(repository_files)


def run_default_check(ctx):
    return {**ctx, "result": link_check(), "gate": (ROOT / "tools" / "gate.sh").read_text(encoding="utf-8")}


bdd.when("tools/check_links.py runs through the gate offline", target_fixture="ctx")(run_default_check)


def every_link_resolves(ctx):
    assert ctx["result"].returncode == 0, ctx["result"].stdout
    assert "every relative link and anchor resolves" in ctx["result"].stdout
    assert "tools/check_links.py" in ctx["gate"]
    assert all(path.is_file() for path in ctx["files"])


bdd.then("every relative link and anchor resolves")(every_link_resolves)


# Scenario 3: metadata limits in a throwaway checkout with a stand-in alr.
def manifest_with(long_body=None, description=None, drop_long=False):
    text = (ROOT / "alire.toml").read_text(encoding="utf-8")
    if description is not None:
        text = re.sub(r'(?m)^description = ".*"$', 'description = "' + description + '"', text)
    if drop_long:
        text = re.sub(r'(?s)long-description = """.*?"""\n', "", text)
    elif long_body is not None:
        text = re.sub(r'(?s)long-description = """.*?"""\n', lambda _: 'long-description = """\n' + long_body + '"""\n', text)
    return text


def long_body(size):
    """A long-description body of exactly `size` characters with the required parts."""
    return LONG_HEAD + "x" * (size - len(LONG_HEAD))


def metadata_checkout():
    folder = tempfile.TemporaryDirectory()
    base = Path(folder.name)
    fake = base / "fakebin"
    fake.mkdir()
    tool = fake / "alr"
    tool.write_text(FAKE_ALR, encoding="utf-8")
    tool.chmod(tool.stat().st_mode | stat.S_IXUSR)
    return {"folder": folder, "base": base, "fake": fake}


# New given wording for the throwaway checkout with metadata variants; justified by the scenario above.
bdd.given("a clean throwaway checkout with valid manifest metadata and a stand-in alr", target_fixture="ctx")(
    metadata_checkout)


def run_release_metadata(ctx):
    base, fake = ctx["base"], ctx["fake"]
    cases = {
        "desc72": manifest_with(description="x" * 72),
        "desc73": manifest_with(description="x" * 73),
        "no_long": manifest_with(drop_long=True),
        "long16384": manifest_with(long_body=long_body(16384)),
        "long16383": manifest_with(long_body=long_body(16383)),
    }
    results = {}
    for name, text in cases.items():
        repo = base / name
        repo.mkdir()
        env = {**os.environ, **GIT_ENV, "PATH": f"{fake}:/usr/bin:/bin", "MPUADA_REPO": str(repo),
               "HOME": str(base), "TMPDIR": str(base)}
        subprocess.run(["git", "-C", str(repo), "init", "-q"], check=True, env=env)
        (repo / "alire.toml").write_text(text, encoding="utf-8")
        shutil.copy(ROOT / ".gitattributes", repo / ".gitattributes")
        (repo / "src").mkdir()
        (repo / "src" / "unit.ads").write_text("package Unit is end Unit;\n", encoding="utf-8")
        (repo / "tests" / "fixtures").mkdir(parents=True)
        (repo / "tests" / "fixtures" / "rows.tsv").write_text("1\t2\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(repo), "add", "-A"], check=True, env=env)
        subprocess.run(["git", "-C", str(repo), "commit", "-q", "-m", "tree"], check=True, env=env)
        results[name] = subprocess.run(["sh", str(ROOT / "tools" / "release_check.sh")], capture_output=True,
                                       text=True, check=False, env=env, timeout=120)
    return {**ctx, "results": results}


bdd.when("tools/release_check.sh metadata is checked with boundary and missing values", target_fixture="ctx")(
    run_release_metadata)


def metadata_limits(ctx):
    try:
        results = ctx["results"]
        assert results["desc72"].returncode == 0, results["desc72"].stdout
        assert results["desc73"].returncode == 1 and "description has 73 characters" in results["desc73"].stdout
        assert results["no_long"].returncode == 1 and "missing or empty: long-description" in results["no_long"].stdout
        assert results["long16384"].returncode == 1 and "16384 characters" in results["long16384"].stdout
        assert results["long16383"].returncode == 0, results["long16383"].stdout
    finally:
        ctx["folder"].cleanup()


# New Then wording for the metadata limits; justified by the scenario above.
bdd.then("a description of 72 characters passes and 73 fails, and long-description fails when missing or at 16384 characters and passes at 16383")(
    metadata_limits)


# Scenario 4: contributor and migration documents.
def contributor_docs():  # new given: the two documents are read as text
    return {"contributing": (ROOT / "docs" / "CONTRIBUTING.md").read_text(encoding="utf-8"),
            "migrate": (ROOT / "docs" / "migrating-from-perl.md").read_text(encoding="utf-8")}


bdd.given("docs/CONTRIBUTING.md and docs/migrating-from-perl.md", target_fixture="ctx")(contributor_docs)


def check_docs_content(ctx):
    return {**ctx, "checked": True}


bdd.when("their contents are checked", target_fixture="ctx")(check_docs_content)


def fenced_blocks(text, language):
    return re.findall(r"```" + language + r"\n(.*?)```", text, re.S)


def docs_cover_requirements(ctx):
    contributing, migrate = ctx["contributing"], ctx["migrate"]
    for heading in ("## The gate", "## Fixtures", "## Adding a function"):
        assert heading in contributing, heading
    assert "tools/gate.sh" in contributing and "tests/fixtures" in contributing
    assert "guide/index.md" in contributing and "guide/index.md" in migrate
    for phrase in ("Naming rules", "undef", "croak", "Ada_Case", "`is_prime` becomes `Is_Prime`"):
        assert phrase in migrate, phrase
    perl = fenced_blocks(migrate, "perl")
    ada = fenced_blocks(migrate, "ada")
    assert len(perl) == 1 and len(ada) == 1
    assert len(perl[0].rstrip("\n").splitlines()) == 10
    assert len(ada[0].rstrip("\n").splitlines()) == 10


bdd.then("they cover the gate, fixtures, adding functions, naming, undef and croak mappings, a ten-line example and navigation through docs/guide/index.md")(
    docs_cover_requirements)
