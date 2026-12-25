"""pytest-bdd checks for the release documentation, the offline link checker and the release metadata.

The checks read README.md, docs/ and alire.toml, run tools/check_links.py on a few temporary files, and run
tools/release_check.sh only on temporary manifests that fail in its metadata step, before any git or alr
step. No check uses the network or builds the crate. Every test finishes in well under a minute.
"""
import re
import subprocess
import sys
import tomllib
from pathlib import Path

import pytest

pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
from pytest_bdd import given, scenarios, then, when

ROOT = Path(__file__).resolve().parent.parent
README = ROOT / "README.md"
CONTRIBUTING = ROOT / "docs" / "CONTRIBUTING.md"
MIGRATION = ROOT / "docs" / "migrating-from-perl.md"
LINKS = ROOT / "tools" / "check_links.py"
RELEASE = ROOT / "tools" / "release_check.sh"
MANIFEST = ROOT / "alire.toml"

# Owner decision of 2026-12-09 (the description order is superseded).
ORDER = ["Installation", "Usage", "Features", "Verification", "Running tests", "Contributing", "License"]
SUPERSEDED = ["Features", "Installation", "Usage"]

# Root files that exist before this task.
ROOT_FILES_BEFORE = {
    ".gitattributes", ".gitignore", "AGENTS.md", "CHANGELOG.md", "CLAUDE.md", "NOTICE", "PLAN.md",
    "README.md", "STATUS.md", "alire.toml", "math_prime_util.gpr",
}

# Text that the README must contain, as the packet requires.
REQUIRED_README = [
    "[![Alire](", "[![License: MIT](", "[![CI](",
    "| Function | Purpose | Complexity |",
    "alr with math_prime_util\n", 'math_prime_util = "^1.0.0"', "Ada2022",
    "### From a checkout", "--use=", "### Manual installation",
    "```ada\nwith Ada.Text_IO;", "-- Expected output",
    "docs/guide/index.md", "justanyone.github.io/ricemath-mpu-ada", "github.com/justanyone/math-prime-util",
    "sh tools/prove.sh", "docs/CONTRIBUTING.md", "docs/migrating-from-perl.md",
]
OBSOLETE_README = ["0.1.0-dev", "not released", "work in progress", "development release"]

# Facts of the pre-change README and the repository evidence that must stay (numbers, benchmark rows, credit).
KEPT_FACTS = [
    "An Ada port of Perl's [Math::Prime::Util]",
    "| Tests run and passed | 710 |",
    "| Fixture files | 45 |",
    "| Fixture rows | 286980 |",
    "| STATUS.md functions done | 427 of 428",
    "| SPARK proof | not measured |",
    "| Statement and decision coverage | not measured |",
    "trillian, GNAT 16.1.0, release profile, 2026-11-28",
    "| is_prime | 0.541383022 | 0.809909280 | 0.668 |",
    "| bpsw | 0.152676330 | 0.122482685 | 1.247 |",
    "| next_prime | 4.512025693 | 0.343788493 | 13.124 |",
    "| prime_count_1e10 | 0.046746757 | 0.006445639 | 7.252 |",
    "| prime_count_1e12 | 0.526662383 | 0.101196995 | 5.204 |",
    "| nth_prime | 0.078267417 | 0.011462225 | 6.828 |",
    "| factor_semiprime | 16.553533868 | 10.978746398 | 1.508 |",
    "| factor_small | 0.029619948 | 0.025009623 | 1.184 |",
    "The performance goal is within 1.5x of the C",
    "MIT. See [LICENSE-MIT](docs/LICENSE-MIT) and [NOTICE](NOTICE).",
    "This port derives from Math::Prime::Util by Dana Jacobsen",
    "permitted by its author (asked 2026-10-21, given 2026-11-02)",
    "The upstream reference copy retains its own licence.",
]

METADATA_MESSAGES = {
    "overlong": "description has 73 characters",
    "missing": "missing or empty: long-description",
    "short-example": "long-description example has 6 lines",
    "website": "website must be the GitHub repository",
}

scenarios("features/release_documentation.feature")


def headings_of(text):
    """Return the level-two headings of a Markdown text, outside fenced code."""
    fenced = False
    found = []
    for line in text.splitlines():
        if line.startswith("```"):
            fenced = not fenced
            continue
        if not fenced and line.startswith("## "):
            found.append(line[3:].strip())
    return found


def run_links(*paths):
    """Run tools/check_links.py with the given files, or with its defaults."""
    return subprocess.run([sys.executable, "-I", str(LINKS), *map(str, paths)],
                          capture_output=True, text=True, timeout=30, check=False)


def run_metadata(directory, text):
    """Run the metadata step on a manifest in a temporary directory; the step fails before any git or alr call."""
    directory.mkdir(parents=True, exist_ok=True)
    (directory / "alire.toml").write_text(text, encoding="utf-8")
    env = {"PATH": "/usr/bin:/bin", "HOME": str(directory), "TMPDIR": str(directory),
           "MPUADA_REPO": str(directory)}
    return subprocess.run(["sh", str(RELEASE)], capture_output=True, text=True, env=env,
                          timeout=30, check=False)


# Justification: no shared step reads the README section order from a decision record.
@given("the owner decision of 2026-12-09 on the README section order", target_fixture="order")
def owner_order():
    return {"wanted": ORDER, "superseded": SUPERSEDED}


# Justification: no shared step lists the level-two headings of a README.
@when("the README.md top-level section headings are checked", target_fixture="headings")
def readme_headings():
    return headings_of(README.read_text(encoding="utf-8"))


# Justification: the order check is specific to the README owner decision.
@then("they appear in the order Installation, Usage, Features, Verification, Running tests, Contributing, License, and the superseded description order is not used")
def order_then(order, headings):
    assert headings == order["wanted"], headings
    assert headings[:3] != order["superseded"], headings


# Justification: no shared step names the release README as its subject.
@given("the release README.md", target_fixture="readme")
def release_readme():
    return README.read_text(encoding="utf-8")


# Justification: no shared step checks a README for a list of required fragments.
@when("its sections, badges, feature tables, install forms and usage example are checked",
      target_fixture="readme_fragments")
def readme_fragments(readme):
    return {"missing": [item for item in REQUIRED_README if item not in readme],
            "obsolete": [item for item in OBSOLETE_README if item in readme]}


# Justification: the required-fragment list is specific to this release README.
@then("it contains every requested section, badge, feature table column, install form, Ada2022 note, runnable usage example, expected-output comment and cross-link, with no development-release wording")
def readme_fragments_then(readme_fragments):
    assert not readme_fragments["missing"], readme_fragments["missing"]
    assert not readme_fragments["obsolete"], readme_fragments["obsolete"]


# Justification: the kept-fact list is specific to the pre-change README evidence.
@given("the pre-change README and the repository evidence", target_fixture="kept")
def pre_change_evidence():
    return list(KEPT_FACTS)


# Justification: the comparison is specific to the list of kept facts.
@when("every still-true fact, measured number, benchmark row, licence text and credit is compared", target_fixture="lost")
def compare_kept(kept):
    text = README.read_text(encoding="utf-8")
    return [fact for fact in kept if fact not in text]


# Justification: the retained-fact check is specific to the kept-fact list.
@then("each one is retained in README.md")
def kept_then(lost):
    assert not lost, lost


# Justification: no shared step loads the two new contributor and migration pages.
@given("docs/CONTRIBUTING.md and docs/migrating-from-perl.md", target_fixture="pages")
def contribution_pages():
    return {"contributing": CONTRIBUTING.read_text(encoding="utf-8"),
            "migration": MIGRATION.read_text(encoding="utf-8")}


# Justification: no shared step checks contents of the two new pages.
@when("their contents are checked")
def check_pages_content(pages):
    assert pages["contributing"] and pages["migration"]


# Justification: the coverage list is specific to the contributor and migration pages.
@then("they cover the gate, fixtures, adding functions, MPU-to-Ada naming, undef and croak mappings, a ten-line side-by-side example, and navigation through docs/guide/index.md")
def pages_then(pages):
    contributing, migration = pages["contributing"], pages["migration"]
    for phrase in ("tools/gate.sh", "tests/fixtures", "## Adding a function", "guide/index.md"):
        assert phrase in contributing, phrase
    for phrase in ("## Naming rules", "undef", "croak", "guide/index.md"):
        assert phrase in migration, phrase
    blocks = re.findall(r"```(perl|ada)\n(.*?)```", migration.split("## Side by side", 1)[1], re.S)
    assert {language for language, _ in blocks} == {"perl", "ada"}, blocks
    for language, body in blocks:
        assert len(body.rstrip("\n").splitlines()) == 10, (language, body)


# Justification: no shared step names the offline link check inputs.
@given("README.md and docs/guide/*.md", target_fixture="link_sources")
def link_sources():
    return [README, *sorted((ROOT / "docs" / "guide").glob("*.md"))]


# Justification: no shared step runs the offline link checker with its defaults.
@when("tools/check_links.py runs without network access", target_fixture="default_run")
def run_default_links(link_sources):
    return run_links()


# Justification: the offline check asserts the checker's own defaults and imports.
@then("every relative link and anchor resolves")
def default_links_then(default_run, link_sources):
    assert default_run.returncode == 0, default_run.stdout + default_run.stderr
    source = LINKS.read_text(encoding="utf-8")
    assert "urllib" not in source and "socket" not in source and "http.client" not in source
    assert all(path.is_file() for path in link_sources)


# Justification: the fixtures for broken and valid destinations are specific to the link checker.
@given("temporary Markdown fixtures with a missing file, a missing anchor and valid relative links and anchors", target_fixture="fixtures")
def link_fixtures(tmp_path):
    (tmp_path / "b.md").write_text("# Present\n", encoding="utf-8")
    (tmp_path / "broken.md").write_text("[gone](missing.md)\n[anchor](b.md#absent)\n", encoding="utf-8")
    (tmp_path / "good.md").write_text(
        "# Good\n[ok](b.md)\n[anchor](b.md#present)\n[self](#good)\n[web](https://example.invalid/page)\n",
        encoding="utf-8")
    return tmp_path


# Justification: no shared step runs the link checker on a pair of fixture files.
@when("tools/check_links.py runs on them", target_fixture="fixture_runs")
def run_fixture_links(fixtures):
    return {"broken": run_links(fixtures / "broken.md"),
            "good": run_links(fixtures / "good.md", fixtures / "b.md")}


# Justification: the assertions name the broken and the valid destinations of these fixtures.
@then("it rejects both broken destinations and accepts the valid destinations without fetching external URLs")
def fixture_links_then(fixture_runs):
    broken = fixture_runs["broken"]
    assert broken.returncode == 1, broken.stdout
    assert "missing file 'missing.md'" in broken.stdout, broken.stdout
    assert "missing anchor 'b.md#absent'" in broken.stdout, broken.stdout
    good = fixture_runs["good"]
    assert good.returncode == 0, good.stdout + good.stderr


# Justification: no shared step names the release manifest.
@given("alire.toml", target_fixture="manifest")
def release_manifest(tmp_path):
    text = MANIFEST.read_text(encoding="utf-8")
    return {"text": text, "data": tomllib.loads(text), "tmp": tmp_path}


# Justification: the variants are specific to the release metadata limits.
@when("the metadata step of tools/release_check.sh runs on it and on invalid variants", target_fixture="metadata_runs")
def run_metadata_variants(manifest):
    text = manifest["text"]
    variants = {
        "overlong": re.sub(r'(?m)^description = ".*"', 'description = "' + "x" * 73 + '"', text),
        "missing": re.sub(r"(?s)long-description = (\"\"\"|''').*?\1\n", "", text),
        "short-example": text.replace("    end Run;", "    end Run;\n    -- extra", 1),
        "website": re.sub(r'(?m)^website = .*', 'website = "https://example.org/x"', text),
    }
    return {name: run_metadata(manifest["tmp"] / name, body) for name, body in variants.items()}


# Justification: the limit checks are specific to the release metadata of this crate.
@then("the description is at most 72 characters, the long description meets its limits, and missing or boundary-invalid metadata fails")
def metadata_then(manifest, metadata_runs):
    for name, message in METADATA_MESSAGES.items():
        result = metadata_runs[name]
        assert result.returncode == 1, (name, result.stdout)
        assert message in result.stdout, (name, result.stdout)
    data = manifest["data"]
    assert len(data["description"]) <= 72, len(data["description"])
    long_text = data["long-description"]
    assert len(long_text) < 16384, len(long_text)
    for phrase in ("Features", "Example:", "docs/guide/index.md"):
        assert phrase in long_text, phrase
    lines = long_text.splitlines()
    start = lines.index("Example:") + 1
    while not lines[start].strip():
        start += 1
    block = []
    while lines[start].startswith("    ") and lines[start].strip():
        block.append(lines[start])
        start += 1
    assert len(block) == 5, block
    assert data["website"].startswith("https://github.com/"), data["website"]


# Justification: no shared step lists the root entries and test modules of this change.
@given("the integrated changes", target_fixture="scope")
def integrated_scope():
    return {"root": {p.name for p in ROOT.iterdir() if p.is_file() and p.name != ".git"},
            "tests": sorted(p.name for p in (ROOT / "tests").glob("test_bdd_release_documentation*.py"))}


# Justification: no shared step runs the scope checks for this change.
@when("scope checks run")
def scope_checks(scope):
    assert scope["root"], "repository root is empty"


# Justification: the scope assertions are specific to the release documentation change.
@then("no root file is added, no Petri change is introduced, and the release documentation module is the only new test module")
def scope_then(scope):
    added = scope["root"] - ROOT_FILES_BEFORE
    assert not added, f"new root files: {sorted(added)}"
    assert not any("petri" in name.lower() for name in scope["root"])
    assert scope["tests"] == ["test_bdd_release_documentation.py"], scope["tests"]


# Justification: release documentation must cover each public spec declaration, including generics.
@given("the public Ada package specifications", target_fixture="public_specs")
def public_specs():
    return sorted((ROOT / "src").glob("*.ads"))


# Justification: reproduce the public-comment inventory used by tools/docs.sh without building documentation.
@when("their adjacent public subprogram comments are checked", target_fixture="undocumented")
def undocumented(public_specs):
    missing = []
    for path in public_specs:
        text = path.read_text(encoding="utf-8")
        if re.search(r"^private package ", text, re.MULTILINE):
            continue
        previous = ""
        for number, line in enumerate(text.splitlines(), 1):
            if re.match(r"\s*(function|procedure) ", line) and not previous.lstrip().startswith("--"):
                missing.append(f"{path.name}:{number}")
            if line.strip():
                previous = line
    return missing


# Justification: no shared step asserts complete public Ada comment coverage.
def all_public_documented(undocumented):
    assert not undocumented, "undocumented public subprograms: " + ", ".join(undocumented)


# Justification: reproduce GNATdoc discovery when its executable is on PATH but the compiler is only in Alire.
def docs_environment(tmp_path):
    import os

    fake_bin = tmp_path / "bin"
    fake_bin.mkdir()
    scripts = {
        "alr": '#!/bin/sh\n[ "$1" = -n ] && shift\n[ "$1" = exec ] || exit 2\nshift\n'
               '[ "$1" = -- ] && shift\nexport DOCS_COMPILER_READY=1\nexec "$@"\n',
        "gnatdoc": '#!/bin/sh\n[ "$DOCS_COMPILER_READY" = 1 ] || exit 1\n',
    }
    for name, contents in scripts.items():
        path = fake_bin / name
        path.write_text(contents, encoding="utf-8")
        path.chmod(0o755)
    env = os.environ | {"PATH": f"{fake_bin}:/usr/bin:/bin", "HOME": str(tmp_path),
                        "TMPDIR": str(tmp_path)}
    return subprocess.run(["sh", str(ROOT / "tools/docs.sh")], env=env,
                          capture_output=True, text=True, timeout=30, check=False)


# Justification: assert both tool execution and comment inventory for the compiler-discovery regression.
def docs_environment_passes(docs_run):
    assert docs_run.returncode == 0, docs_run.stdout + docs_run.stderr
    assert "docs: undocumented public subprograms: 0" in docs_run.stdout
    assert "docs: gnatdoc warnings: 0" in docs_run.stdout


# Register callable steps explicitly so static checks see their use.
then("no public subprogram is undocumented")(all_public_documented)
when("GNATdoc requires the Alire compiler environment", target_fixture="docs_run")(docs_environment)
then("the documentation script succeeds with zero undocumented subprograms")(docs_environment_passes)
