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


def git(repo, *args):
    """Run git in the repository and return its stdout; a failing git call fails the test."""
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True,
                          check=True, timeout=30).stdout


def commit_all(repo, message):
    """Commit every change in the repository."""
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", message)


def write_stub(repo, name, code):
    """Write a gate stub that exits with the given code."""
    stub = repo / "tools" / name
    stub.write_text("#!/bin/sh\nexit %d\n" % code, encoding="utf-8")


def make_repo(tmp_path, manifest_version="1.0.0"):
    """Create a repository on main with a clean commit, the tool, green stubs and a 1.0.0 CHANGELOG section."""
    repo = tmp_path / "repo"
    (repo / "tools").mkdir(parents=True)
    subprocess.run(["git", "init", "-q", "-b", "main", str(repo)], check=True, timeout=30)
    git(repo, "config", "user.name", "Test Owner")
    git(repo, "config", "user.email", "owner@example.invalid")
    git(repo, "config", "commit.gpgsign", "false")
    git(repo, "config", "tag.gpgsign", "false")
    (repo / "alire.toml").write_text('name = "math_prime_util"\nversion = "%s"\n' % manifest_version,
                                     encoding="utf-8")
    (repo / "CHANGELOG.md").write_text(CHANGELOG, encoding="utf-8")
    shutil.copy(TAG_TOOL, repo / "tools" / "tag_release.sh")
    write_stub(repo, "gate.sh", 0)
    write_stub(repo, "release_check.sh", 0)
    commit_all(repo, "Prepare the repository")
    return repo


def run_tag(repo, version="1.0.0"):
    """Run tools/tag_release.sh VERSION inside the repository."""
    env = {"PATH": os.environ["PATH"], "HOME": str(repo.parent), "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_TERMINAL_PROMPT": "0"}
    return subprocess.run(["sh", str(repo / "tools" / "tag_release.sh"), version], cwd=str(repo),
                          capture_output=True, text=True, env=env, timeout=60, check=False)


def tag_names(repo):
    """Return the names of all tags in the repository."""
    return git(repo, "tag", "-l").split()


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


def test_refuses_when_tag_exists_and_moves_nothing(tmp_path):
    repo = make_repo(tmp_path)
    git(repo, "tag", "-a", "v1.0.0", "-m", "earlier")
    tagged = git(repo, "rev-parse", "v1.0.0^{commit}").strip()
    git(repo, "commit", "-q", "--allow-empty", "-m", "Later commit")
    head = git(repo, "rev-parse", "HEAD").strip()
    assert head != tagged
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "exists" in result.stderr
    assert git(repo, "rev-parse", "v1.0.0^{commit}").strip() == tagged
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_on_manifest_version_mismatch(tmp_path):
    repo = make_repo(tmp_path, manifest_version="0.9.0")
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "alire.toml version is '0.9.0'" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_on_dirty_tree(tmp_path):
    repo = make_repo(tmp_path)
    head = git(repo, "rev-parse", "HEAD").strip()
    (repo / "scratch.txt").write_text("not committed\n", encoding="utf-8")
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "not clean" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_when_head_is_not_main(tmp_path):
    repo = make_repo(tmp_path)
    git(repo, "checkout", "-q", "-b", "dev-mpuada-001")
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "not main" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_when_gate_is_red(tmp_path):
    repo = make_repo(tmp_path)
    write_stub(repo, "gate.sh", 1)
    commit_all(repo, "Red gate stub")
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "gate.sh is red" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_when_release_check_is_red(tmp_path):
    repo = make_repo(tmp_path)
    write_stub(repo, "release_check.sh", 1)
    commit_all(repo, "Red release check stub")
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "release_check.sh v1.0.0 is red" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


def test_refuses_without_a_changelog_section(tmp_path):
    repo = make_repo(tmp_path)
    (repo / "CHANGELOG.md").write_text("# Changelog\n## [Unreleased]\n- Nothing.\n", encoding="utf-8")
    commit_all(repo, "Drop the 1.0.0 section")
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "no [1.0.0] section" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head


@pytest.mark.parametrize("argument", ["v1.0.0", "1.0", "1.0.0-rc1", ""])
def test_refuses_a_malformed_version_argument(tmp_path, argument):
    repo = make_repo(tmp_path)
    head = git(repo, "rev-parse", "HEAD").strip()
    result = run_tag(repo, argument)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "MAJOR.MINOR.PATCH" in result.stderr
    assert tag_names(repo) == []
    assert git(repo, "rev-parse", "HEAD").strip() == head
