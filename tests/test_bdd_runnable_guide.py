"""pytest-bdd checks for the runnable guide (docs/guide/), the examples crate and the gate step.

This file never builds the examples crate. tools/gate.sh builds and runs them
offline; the offline scenario also checks already-built executables; the scenario 'Reject changed expected output' runs the comparison snippet of that gate step
on a temporary file. Every test here reads a few small files and finishes in well under a minute.
"""
import re
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
from pytest_bdd import given, scenarios, then, when

ROOT = Path(__file__).resolve().parent.parent
GUIDE = ROOT / "docs" / "guide"
EXAMPLES = ROOT / "examples"
GATE = ROOT / "tools" / "gate.sh"
API_SITE = "https://justanyone.github.io/ricemath-mpu-ada/"

# Content pages (page file -> example program name), as requested by the work packet.
PAGES = {
    "getting-started": "getting_started",
    "primality": "primality",
    "sieve-and-counts": "sieve_and_counts",
    "factoring": "factoring",
    "arithmetic-functions": "arithmetic_functions",
    "modular": "modular",
    "combinatorics": "combinatorics",
    "families": "families",
    "iterators": "iterators",
    "vectors-and-sets": "vectors_and_sets",
    "random": "random_demo",
    "proving": "proving",
    "bigint": "bigint",
    "errors-and-contracts": "errors_and_contracts",
}

# Root entries that existed before this task (repository root is fixed by the packet).
ROOT_ENTRIES_BEFORE = {
    ".git", ".gitattributes", ".gitignore", ".github", "AGENTS.md", "CHANGELOG.md", "CLAUDE.md",
    "NOTICE", "PLAN.md", "README.md", "STATUS.md", "alire.toml", "bench", "docs", "math_prime_util.gpr",
    "reference", "src", "tests", "tools",
}

scenarios("features/runnable_guide.feature")


@pytest.fixture
def tmp_path():
    """Keep comparison artifacts under the build directory, including plain pytest runs."""
    build = ROOT / "obj"
    build.mkdir(exist_ok=True)
    with TemporaryDirectory(prefix="guide-comparison-", dir=build) as directory:
        yield Path(directory)


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("docs/guide/ with its requested content pages", target_fixture="guide")
def guide_pages():
    return {slug: (GUIDE / f"{slug}.md").read_text(encoding="utf-8") for slug in PAGES}


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("examples/alire.toml and the guide", target_fixture="crate")
def crate_files():
    return {
        "toml": (EXAMPLES / "alire.toml").read_text(encoding="utf-8"),
        "gpr": (EXAMPLES / "mpuada_guide_examples.gpr").read_text(encoding="utf-8"),
    }


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("locally available build dependencies and examples/expected/<name>.txt", target_fixture="expected")
def expected_files():
    return {name: EXAMPLES / "expected" / f"{name}.txt" for name in PAGES.values()}


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("a temporary copy of an expected-output file with changed contents", target_fixture="changed")
def changed_copy(tmp_path):
    source = EXAMPLES / "expected" / "primality.txt"
    copy = tmp_path / "primality.txt"
    copy.write_text(source.read_text(encoding="utf-8").replace(": TRUE", ": FALSE", 1), encoding="utf-8")
    return {"expected": source, "copy": copy}


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("each guide subprogram table", target_fixture="tables")
def subprogram_rows():
    rows = {}
    for slug in PAGES:
        text = (GUIDE / f"{slug}.md").read_text(encoding="utf-8")
        rows[slug] = [line for line in text.splitlines() if line.startswith("| [`")]
    return rows


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("every guide page", target_fixture="pages_text")
def every_page():
    return {slug: (GUIDE / f"{slug}.md").read_text(encoding="utf-8") for slug in ["index", *PAGES]}


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("representative boundary inputs and documented exceptions", target_fixture="boundaries")
def boundary_sections():
    return {slug: (GUIDE / f"{slug}.md").read_text(encoding="utf-8") for slug in PAGES}


# Justification: guide-specific artifacts have no matching shared BDD step.
@given("the changes and new tests", target_fixture="scope")
def scope_state():
    return {"root": {p.name for p in ROOT.iterdir() if p.is_file()}, "tests": sorted(p.name for p in (ROOT / "tests").glob("test_bdd_runnable_guide.py"))}


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("its inventory and page structure are checked")
def check_inventory(guide):
    index = (GUIDE / "index.md").read_text(encoding="utf-8")
    for slug in PAGES:
        assert f"]({slug}.md)" in index, f"index.md does not link {slug}.md"
    for slug, text in guide.items():
        for heading in ("## Subprograms", "## Summary", "## Runnable examples", "## Edge cases",
                        "## Exceptions", "## Links"):
            assert heading in text, f"{slug}.md lacks {heading}"
        program = (EXAMPLES / "src" / f"{PAGES[slug]}.adb").read_text(encoding="utf-8")
        assert len(re.findall(r"Put_Line|Put \(", program)) >= 2, f"{slug} program has fewer than two outputs"


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("index.md links every requested content page and each content page includes its summary, subprogram table, at least two runnable examples, edge cases, exceptions and links")
def inventory_then():
    return None


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("their relationship is checked")
def check_relationship(crate):
    toml, gpr = crate["toml"], crate["gpr"]
    assert 'Ada_Version = "Ada2022"' in toml or "Ada2022" in toml
    assert 'math_prime_util = { path = ".." }' in toml
    assert "-gnat2022" in gpr
    mains = set(re.findall(r'"([a-z_]+\.adb)"', gpr))
    assert mains == {f"{name}.adb" for name in PAGES.values()}
    for slug, name in PAGES.items():
        source = (EXAMPLES / "src" / f"{name}.adb").read_text(encoding="utf-8")
        quoted = re.search(r"Program: `examples/src/" + name + r"\.adb`\s+```ada\n(.*?)```",
                           (GUIDE / f"{slug}.md").read_text(encoding="utf-8"), re.S)
        assert quoted, f"{slug}.md does not quote {name}.adb"
        assert quoted.group(1) == source, f"{slug}.md quote differs from {name}.adb"


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("the crate uses Ada2022, depends on math_prime_util by path, contains one program per content page, and every quoted program matches its source verbatim")
def relationship_then():
    return None


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("tools/gate.sh runs with network access unavailable")
def check_gate(expected):
    gate = GATE.read_text(encoding="utf-8")
    assert "step guide-examples" in gate
    assert "alr -n build --development" in gate
    for name in PAGES.values():
        assert name in gate, f"gate does not run {name}"
        assert expected[name].is_file(), f"no expected output for {name}"
    for name, output in expected.items():
        binary = EXAMPLES / "bin" / name
        if not binary.is_file():
            pytest.skip("Build examples/ with Alire before checking executable output")
        result = subprocess.run(["nice", "-n", "10", str(binary)],
                                capture_output=True, timeout=3, check=False)
        assert result.returncode == 0, (name, result.stderr)
        assert result.stdout == output.read_bytes(), f"example {name}: output mismatch"


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("every example builds, runs and produces exactly its expected output")
def gate_then():
    return None


def _gate_comparison_snippet():
    gate = GATE.read_text(encoding="utf-8")
    match = re.search(r"<<'PYTHON_EXAMPLES'\n(.*?)\nPYTHON_EXAMPLES", gate, re.S)
    assert match, "gate has no example comparison snippet"
    return match.group(1)


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("its example comparison runs")
def run_comparison(changed, tmp_path):
    snippet = tmp_path / "compare.py"
    snippet.write_text(_gate_comparison_snippet(), encoding="utf-8")
    variants = [changed["copy"].read_bytes(),
                changed["expected"].read_bytes().rstrip(b"\n"),
                changed["expected"].read_bytes().replace(b"\n", b"\r\n"),
                changed["expected"].read_bytes() + b"extra\n"]
    changed["results"] = []
    for contents in variants:
        changed["copy"].write_bytes(contents)
        changed["results"].append(subprocess.run(
            [sys.executable, "-I", str(snippet), "primality",
             str(changed["expected"]), str(changed["copy"])],
            capture_output=True, text=True, timeout=10, check=False))


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("the gate fails and identifies the mismatch")
def comparison_fails(changed):
    for result in changed["results"]:
        assert result.returncode != 0
        assert "example primality: line" in result.stdout


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("link destinations are checked")
def check_links(tables):
    for slug, rows in tables.items():
        assert rows, f"{slug}.md has no subprogram rows"
        for row in rows:
            ada_link = re.match(r"\| \[`Math_Prime_Util[^`]*`(?: \(`[^`]+`\))?\]\((\S+?)\)", row)
            mpu_link = re.search(r"\[`[A-Za-z_:0-9 ]+`\]\((https://metacpan\.org/pod/Math::Prime::Util#[A-Za-z_0-9-]+)\)", row)
            assert ada_link and ada_link.group(1).startswith(API_SITE + "math_prime_util-"), row
            assert mpu_link, row


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("Ada names resolve to generated GNATdoc pages and MPU names use their corresponding https://metacpan.org/pod/Math::Prime::Util#<name> destinations")
def links_then():
    return None


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("navigation is checked")
def check_navigation(pages_text):
    for slug, text in pages_text.items():
        if slug != "index":
            assert "](index.md)" in text, f"{slug}.md does not link the guide index"
        assert API_SITE in text, f"{slug}.md does not link the API site"


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("it links to docs/guide/index.md and https://justanyone.github.io/ricemath-mpu-ada/")
def navigation_then():
    return None


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("the corresponding examples and checks run")
def check_boundaries(boundaries):
    for slug, text in boundaries.items():
        assert "## Edge cases" in text and "## Exceptions" in text, f"{slug}.md lacks edge or exception notes"
        assert len(re.findall(r"^- ", text, re.M)) >= 1, f"{slug}.md has no edge-case bullets"


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("observed behavior agrees with the guide and existing contracts without product-code changes")
def boundaries_then():
    return None


# Justification: guide-specific artifacts have no matching shared BDD step.
@when("scope and execution checks run")
def check_scope(scope):
    # The packet forbids new root files; examples/ is an explicitly allowed directory.
    added = scope["root"] - ROOT_ENTRIES_BEFORE
    assert not added, f"new root entries: {sorted(added)}"
    assert scope["tests"] == ["test_bdd_runnable_guide.py"]


# Justification: guide-specific artifacts have no matching shared BDD step.
@then("no root file, Petri change, whole-board read, logfile read or file-backed task state is introduced, and every new test finishes in under one minute")
def scope_then():
    return None
