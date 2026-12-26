"""Tests for tools/tag_release.sh in throwaway git repositories with stubbed gates.

Each test copies the tool into a temporary repository whose tools/gate.sh and tools/release_check.sh are stubs
(exit 0 unless a test makes them red). No test uses the network or builds the crate; each finishes in well under a
minute. Run with: python3 -m pytest tools/test_tag_release.py
"""
import os
import re
import shutil
import subprocess
from pathlib import Path

import pytest

TOOLS = Path(__file__).resolve().parent
TAG_TOOL = TOOLS / "tag_release.sh"

CHANGELOG = """# Changelog
## [Unreleased]
### Added
- Nothing yet.
## [1.0.0] - UNRELEASED
### Added
- The 428 functions of MPU 0.75, by area.
### Notes
- MIT licence.
[Unreleased]: https://example.invalid/compare/v1.0.0...HEAD
[1.0.0]: https://example.invalid/releases/tag/v1.0.0
"""

NO_SECTION = "# Changelog\n## [Unreleased]\n- Nothing.\n"


def git(repo, *args):
    """Run git in the repository and return its stdout; a failing git call fails the test."""
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True,
                          check=True, timeout=30).stdout


def make_repo(tmp_path, manifest_version="1.0.0", gate=0, check=0, changelog=CHANGELOG):
    """Create a clean repository on main with the tool, stubs that exit with the given codes and a CHANGELOG."""
    repo = tmp_path / "repo"
    (repo / "tools").mkdir(parents=True)
    subprocess.run(["git", "init", "-q", "-b", "main", str(repo)], check=True, timeout=30)
    git(repo, "config", "user.name", "Test Owner")
    git(repo, "config", "user.email", "owner@example.invalid")
    git(repo, "config", "commit.gpgsign", "false")
    git(repo, "config", "tag.gpgsign", "false")
    (repo / "alire.toml").write_text(f'name = "math_prime_util"\nversion = "{manifest_version}"\n',
                                     encoding="utf-8")
    (repo / "CHANGELOG.md").write_text(changelog, encoding="utf-8")
    shutil.copy(TAG_TOOL, repo / "tools" / "tag_release.sh")
    (repo / "tools" / "gate.sh").write_text(f"#!/bin/sh\nexit {gate}\n", encoding="utf-8")
    (repo / "tools" / "release_check.sh").write_text(f"#!/bin/sh\nexit {check}\n", encoding="utf-8")
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", "Prepare the repository")
    return repo


def run_tag(repo, version="1.0.0"):
    """Run tools/tag_release.sh VERSION inside the repository."""
    env = {"PATH": os.environ["PATH"], "HOME": str(repo.parent), "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_TERMINAL_PROMPT": "0"}
    return subprocess.run(["sh", str(repo / "tools" / "tag_release.sh"), version], cwd=str(repo),
                          capture_output=True, text=True, env=env, timeout=60, check=False)


def repo_state(repo):
    """Return HEAD and every tag with the object it points to, so a test can see whether anything moved."""
    return (git(repo, "rev-parse", "HEAD").strip(),
            git(repo, "for-each-ref", "--format=%(refname) %(objectname)", "refs/tags"))


def test_tags_checked_head_with_changelog_section(tmp_path):
    repo = make_repo(tmp_path)
    result = run_tag(repo)
    assert result.returncode == 0, result.stdout + result.stderr
    assert git(repo, "cat-file", "-t", "v1.0.0").strip() == "tag"
    assert git(repo, "rev-parse", "v1.0.0^{commit}").strip() == git(repo, "rev-parse", "HEAD").strip()
    assert git(repo, "log", "-1", "--format=%s").strip() == "Release 1.0.0"
    message = git(repo, "cat-file", "tag", "v1.0.0")
    assert "## [1.0.0] - " in message
    assert re.search(r"## \[1\.0\.0\] - \d{4}-\d{2}-\d{2}", message), message
    assert "The 428 functions of MPU 0.75, by area." in message
    assert "[Unreleased]" not in message
    changelog = (repo / "CHANGELOG.md").read_text(encoding="utf-8")
    assert "## [1.0.0] - UNRELEASED" not in changelog
    assert re.search(r"## \[1\.0\.0\] - \d{4}-\d{2}-\d{2}", changelog)


def test_push_commands_are_printed_and_not_run(tmp_path):
    repo = make_repo(tmp_path)
    result = run_tag(repo)
    assert result.returncode == 0, result.stdout + result.stderr
    assert "  git push origin main\n" in result.stdout
    assert "  git push origin v1.0.0\n" in result.stdout
    assert "not pushed" in result.stdout
    assert git(repo, "remote").strip() == ""


@pytest.mark.parametrize("case, version, expected", [
    pytest.param("tag-exists", "1.0.0", "exists", id="tag-exists"),
    pytest.param("mismatch", "1.0.0", "alire.toml version is '0.9.0'", id="version-mismatch"),
    pytest.param("dirty", "1.0.0", "not clean", id="dirty-tree"),
    pytest.param("not-main", "1.0.0", "not main", id="head-not-main"),
    pytest.param("gate-red", "1.0.0", "gate.sh is red", id="gate-red"),
    pytest.param("check-red", "1.0.0", "release_check.sh v1.0.0 is red", id="release-check-red"),
    pytest.param("no-section", "1.0.0", "no [1.0.0] section", id="no-changelog-section"),
    pytest.param("bad-version", "v1.0.0", "MAJOR.MINOR.PATCH", id="malformed-v-prefix"),
    pytest.param("bad-version", "1.0", "MAJOR.MINOR.PATCH", id="malformed-two-parts"),
    pytest.param("bad-version", "1.0.0-rc1", "MAJOR.MINOR.PATCH", id="malformed-prerelease"),
    pytest.param("bad-version", "", "MAJOR.MINOR.PATCH", id="malformed-empty"),
])
def test_refuses_and_moves_nothing(tmp_path, case, version, expected):
    repo = make_repo(tmp_path,
                     manifest_version="0.9.0" if case == "mismatch" else "1.0.0",
                     gate=1 if case == "gate-red" else 0,
                     check=1 if case == "check-red" else 0,
                     changelog=NO_SECTION if case == "no-section" else CHANGELOG)
    if case == "tag-exists":
        git(repo, "tag", "-a", "v1.0.0", "-m", "earlier")
        git(repo, "commit", "-q", "--allow-empty", "-m", "Later commit")
    elif case == "dirty":
        (repo / "scratch.txt").write_text("not committed\n", encoding="utf-8")
    elif case == "not-main":
        git(repo, "checkout", "-q", "-b", "dev-mpuada-001")
    before = repo_state(repo)
    result = run_tag(repo, version)
    assert result.returncode != 0, result.stdout + result.stderr
    assert expected in result.stderr
    assert repo_state(repo) == before
