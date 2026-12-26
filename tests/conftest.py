"""Shared pytest configuration for the pytest-bdd bridge files in this folder.

The scenarios in this folder check the built Ada tests crate: they start a main under
tests/bin or read what the build made. A plain checkout has no Ada build, so each test
of this folder is skipped there. tools/gate.sh builds the crate and runs the Ada test
mains itself; it does not run these pytest files.
"""
from pathlib import Path

import pytest

TESTS = Path(__file__).resolve().parent
RUNNER = TESTS / "bin" / "test_runner"


def pytest_collection_modifyitems(config, items):
    """Skip each test of this folder when the tests crate is not built."""
    if RUNNER.is_file():
        return
    skip = pytest.mark.skip(reason=f"Build the tests crate with Alire first: {RUNNER}")
    for item in items:
        if TESTS in Path(str(item.path)).resolve().parents:
            item.add_marker(skip)
