#!/usr/bin/env python3
"""Check docs/bigint-coverage.md against the export list, the specs and the fixtures.

Run from any directory with ``python3 -I tools/check_bigint_coverage.py``.
It prints the number of exports and the total of each group, or one message
``path:line: text`` for each fault and exit code 1. With ``--self-test`` it
makes faulty copies of the record in a temporary folder and exits 0 only when
it finds each fault.
"""

import argparse
import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RECORD = ROOT / "docs" / "bigint-coverage.md"
GROUPS = ("Configuration", "Real_Result", "Native_Range", "Collection_Index", "Native_Only")


def exports(root: Path):
    """Return the export names: the union of the two variables of Util.pm."""
    util = (root / "reference/mpu/lib/Math/Prime/Util.pm").read_text(encoding="utf-8")
    main = re.search(r"our @EXPORT_OK =\s*qw\((.*?)\);", util, re.S).group(1).split()
    appended = re.search(r"push @EXPORT_OK, \(qw/(.*?)/\);", util).group(1).split()
    return set(main + appended)


def declared(root: Path, full_name: str) -> bool:
    """Return True when a src/*.ads file of the package declares the function."""
    package, _, name = full_name.rpartition(".")
    parts = package.split(".")[1:]
    path = root / "src" / ("math_prime_util-" + "-".join(parts).lower() + ".ads"
                           if parts else "math_prime_util.ads")
    if not path.is_file():
        return False
    spec = re.sub(r'"(?:[^"\n]|"")*"|--[^\n]*', "", path.read_text(encoding="utf-8")).lower()
    return re.search(r"\b(function|procedure)\s+" + re.escape(name.lower()) + r"\b", spec) is not None


def fixture_rows(root: Path):
    """Return the map from export name to the set of fixture files that have its rows."""
    rows = {}
    for path in sorted((root / "tests" / "fixtures").glob("*.tsv")):
        for line in path.read_text(encoding="utf-8").splitlines():
            rows.setdefault(line.split("\t")[0], set()).add(path.name)
    return rows


def check(record: Path, root: Path = ROOT):
    """Return (messages, totals) for the record; one message for each fault."""
    lines = record.read_text(encoding="utf-8").splitlines()
    where = f"{record.name}:%d: "
    listed, messages, seen = exports(root), [], {}
    header = next((i for i, line in enumerate(lines, 1) if line.startswith("| MPU export |")), 0)
    files, fixtures = {p.name for p in (root / "tests" / "fixtures").glob("*")}, fixture_rows(root)
    counts = {"exports": 0, "with a Big form": 0, **{group: 0 for group in GROUPS}}
    for number, line in enumerate(lines, 1):
        if not line.startswith("| `"):
            continue
        cells = [cell.strip() for cell in line.strip("| ").split(" | ")]
        if len(cells) != 4:
            messages.append(where % number + f"expected 4 cells, found {len(cells)}")
            continue
        name, native, big, fixture = (cell.replace("`", "") for cell in cells)
        counts["exports"] += 1
        if name not in listed:
            messages.append(where % number + f"{name} is not in the export list")
        elif name in seen:
            messages.append(where % number + f"{name} has a second line (first at line {seen[name]})")
        seen.setdefault(name, number)
        if not declared(root, native):
            messages.append(where % number + f"{name}: no src/*.ads declares {native}")
        if not big.startswith("reason: "):
            counts["with a Big form"] += 1
            if not declared(root, big):
                messages.append(where % number + f"{name}: no src/*.ads declares {big}")
        elif big[len("reason: "):] in GROUPS:
            counts[big[len("reason: "):]] += 1
        else:
            messages.append(where % number + f"{name}: {big[len('reason: '):]!r} is no reason group")
        named = set() if fixture == "none" else set(fixture.split(", "))
        for file in sorted(named - files):
            messages.append(where % number + f"{name}: {file} is not in tests/fixtures")
        if named & files != fixtures.get(name, set()) and not named - files:
            messages.append(where % number + f"{name}: fixture files differ from the files with its rows")
    for name in sorted(listed - set(seen)):
        messages.append(where % header + f"export {name} has no line")
    top = {k: int(v) for k, v in re.findall(r"^- Total ([\w ]+): (\d+)$", "\n".join(lines), re.M)}
    for key, count in counts.items():
        if top.get(key) != count:
            messages.append(where % 1 + f"Total {key} is {top.get(key)}, counted {count}")
    return messages, counts


def self_test() -> int:
    """Make faulty copies of the record and check that each fault is found."""
    lines = RECORD.read_text(encoding="utf-8").splitlines(keepends=True)
    rows = [i for i, line in enumerate(lines) if line.startswith("| `")]
    first = rows[0]
    native = re.search(r"`(Math_Prime_Util\.[\w.]+)`", lines[first]).group(1)
    faults = {
        "export line removed": (lines[:first] + lines[first + 1:], None),
        "export line two times": (lines[:first + 1] + lines[first:], first + 2),
        "undeclared Ada function": (
            lines[:first] + [lines[first].replace(native, native + "_Missing_X", 1)]
            + lines[first + 1:], first + 1),
    }
    missed = 0
    with tempfile.TemporaryDirectory() as folder:
        for number, (name, (text, line)) in enumerate(faults.items()):
            copy = Path(folder) / f"fault{number}.md"
            copy.write_text("".join(text), encoding="utf-8")
            messages, _ = check(copy)
            found = bool(messages) and (line is None or any(
                f":{line}:" in message for message in messages))
            print(f"self-test: {name}: " + ("found" if found else "NOT FOUND"))
            for message in messages:
                print("  " + message)
            missed += not found
    return 1 if missed else 0


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true",
                        help="check that each of three faulty copies of the record is found")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    messages, totals = check(RECORD)
    for message in messages:
        print(message)
    if messages:
        return 1
    print(f"exports: {totals['exports']}")
    for name, count in totals.items():
        if name != "exports":
            print(f"{name}: {count}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
