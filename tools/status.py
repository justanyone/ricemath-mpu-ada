#!/usr/bin/env python3
"""Update STATUS.md function ticks from Ada declarations in src/.

Run from any directory with ``python3 -I tools/status.py``.
Use ``--output obj/STATUS.md`` to generate a build artifact without updating
the tracked file; add ``--check`` to check that artifact without writing.
"""

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATUS = ROOT / "STATUS.md"
SOURCE = ROOT / "src"
FUNCTIONS_HEADING = "## Functions"
STATUS_ROW = re.compile(
    r"^(?P<prefix>- \[)(?P<tick>[ x-])(?P<middle>\] `(?P<mpu>[^`]+)` -> `)"
    r"(?P<name>[^`]+)(?P<suffix>`.*)$"
)
DECLARATION = re.compile(
    r"\b(?:function|procedure)\s+([A-Za-z][A-Za-z0-9_]*)\b",
    re.IGNORECASE,
)


def public_subprograms(source: Path) -> set[str]:
    """Return names in spec visible parts, ignoring strings and comments."""
    names: set[str] = set()
    for spec in source.rglob("*.ads"):
        contents = spec.read_text(encoding="utf-8")
        contents = re.sub(r'"(?:[^"\n]|"")*"|--[^\n]*', "", contents)
        # Private type declarations do not start the package private part.
        contents = re.split(r"\bprivate\b(?!\s*(?:;|with\b))", contents, maxsplit=1,
                            flags=re.IGNORECASE)[0]
        names.update(match.group(1).casefold()
                     for match in DECLARATION.finditer(contents))
    return names


def render(status: Path, source: Path) -> tuple[str, list[str]]:
    """Render ticks in memory; reject invalid or non-428 function lists."""
    lines = status.read_bytes().decode("utf-8").splitlines(keepends=True)
    declared = public_subprograms(source)
    try:
        start = next(i for i, line in enumerate(lines)
                     if line.rstrip("\r\n") == FUNCTIONS_HEADING) + 1
    except StopIteration:
        raise ValueError(f"missing {FUNCTIONS_HEADING!r} heading") from None

    changed: list[str] = []
    count = 0
    for index in range(start, len(lines)):
        line = lines[index]
        ending = "\n" if line.endswith("\n") else ""
        content = line[:-1] if ending else line
        if content.endswith("\r"):
            content, ending = content[:-1], "\r\n"
        match = STATUS_ROW.match(content)
        if match is None:
            if content.strip():
                raise ValueError(f"invalid function row at line {index + 1}: "
                                 f"{content!r}")
            continue
        count += 1
        if match.group("tick") == "-":
            continue
        tick = "x" if match.group("name").casefold() in declared else " "
        if tick != match.group("tick"):
            lines[index] = (match.group("prefix") + tick
                            + match.group("middle") + match.group("name")
                            + match.group("suffix") + ending)
            changed.append(match.group("mpu"))
    if count != 428:
        raise ValueError(f"expected 428 function rows, found {count}")
    return "".join(lines), changed


def regenerate(status: Path = STATUS, source: Path = SOURCE) -> bool:
    """Update ticks, returning whether changed; reject invalid lists first."""
    rendered, changed = render(status, source)
    if changed:
        status.write_text(rendered, encoding="utf-8")
    return bool(changed)


def main(argv=None, status: Path = STATUS, source: Path = SOURCE) -> int:
    """Check without writing, or regenerate; report invalid input as exit 1."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="report stale ticks without changing STATUS.md")
    parser.add_argument("--output", type=Path,
                        help="generate or check this copy of STATUS.md")
    args = parser.parse_args(argv)
    try:
        if args.check:
            _, changed = render(args.output if args.output is not None else status,
                                source)
            if changed:
                print("status: stale ticks: " + ", ".join(changed))
                return 1
        elif args.output is not None:
            rendered, _ = render(status, source)
            args.output.write_text(rendered, encoding="utf-8")
        else:
            regenerate(status, source)
    except (OSError, ValueError) as error:
        print(f"status: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
