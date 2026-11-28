"""Behavior checks for tools/status.py; temporary inputs stay under obj/."""

import importlib.util
import tempfile
from pathlib import Path

import pytest
from pytest_bdd import given, parsers, scenarios, then, when

ROOT = Path(__file__).resolve().parent.parent
SPEC = importlib.util.spec_from_file_location("status", ROOT / "tools/status.py")
assert SPEC is not None and SPEC.loader is not None
status = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(status)
scenarios("features/status_check.feature")


@pytest.fixture
def workspace():
    build = ROOT / "obj"
    build.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=build) as directory:
        yield Path(directory)


# New step: no existing step builds isolated STATUS.md generator inputs.
@given(parsers.parse("a {condition} function status file"), target_fixture="input_file")
def status_input(workspace, condition):
    source = workspace / "src"
    source.mkdir()
    (source / "demo.ads").write_text(
        "package Demo is function Present return Boolean; "
        "private function Hidden return Boolean; end Demo;", encoding="utf-8")
    tick = " " if condition == "stale" else "x"
    text = f"## Functions\n- [{tick}] `present` -> `Present`\n"
    text += "".join(f"- [ ] `unused_{i}` -> `Unused_{i}`\n" for i in range(427))
    if condition == "damaged":
        text = "## Functions\n"
    path = workspace / "STATUS.md"
    path.write_text(text, encoding="utf-8")
    return path, source, text


# New step: no existing step invokes the status check API.
@when("the status checker runs in check mode", target_fixture="result")
def run_check(input_file, capsys):
    path, source, _ = input_file
    code = status.main(["--check"], path, source)
    captured = capsys.readouterr()
    return code, captured.out + captured.err


# New step: status checks must report failure without regenerating their input.
@then(parsers.parse("it exits with {code:d} and preserves the status file"))
def unchanged_status(input_file, result, code):
    assert result[0] == code
    assert input_file[0].read_text(encoding="utf-8") == input_file[2]


# New step: status diagnostics must identify stale names or damaged rows.
@then(parsers.re(r'its diagnostic contains "(?P<diagnostic>.*)"'))
def check_diagnostic(result, diagnostic):
    assert diagnostic in result[1]
