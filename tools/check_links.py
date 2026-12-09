#!/usr/bin/env python3
"""Offline check of relative Markdown links and anchors.

Run with python3 -I tools/check_links.py [files...]. With no file, it checks README.md and every
Markdown file under docs/. A link to http(s), mailto or another scheme is not fetched and not checked.
A relative destination must name an existing file or directory; a destination with '#anchor' into a
Markdown file must name a heading of that file (GitHub-style slug). Links inside fenced code are ignored.
Exit 0 = every relative link and anchor resolves, 1 = at least one does not, 2 = a file cannot be read.
"""

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINK = re.compile(r"\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)")
SCHEME = re.compile(r"^[A-Za-z][A-Za-z0-9+.-]*:")
HEADING = re.compile(r"^#{1,6}\s+(.*?)\s*#*\s*$")


def prose_lines(text):
    """Yield (line_number, line) for lines outside fenced code blocks."""
    fenced = False
    for number, line in enumerate(text.splitlines(), 1):
        if line.lstrip().startswith("```"):
            fenced = not fenced
            continue
        if not fenced:
            yield number, line


def slug(heading):
    """GitHub-style anchor: lower case, punctuation removed, spaces become hyphens."""
    text = re.sub(r"`([^`]*)`", r"\1", heading).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def anchors(path):
    found, seen = set(), {}
    for _, line in prose_lines(path.read_text(encoding="utf-8")):
        match = HEADING.match(line)
        if match:
            base = slug(match.group(1))
            count = seen.get(base, 0)
            found.add(base if count == 0 else f"{base}-{count}")
            seen[base] = count + 1
    return found


def check_file(source):
    """Return the faults of one Markdown file as printable lines."""
    faults = []
    for number, line in prose_lines(source.read_text(encoding="utf-8")):
        for match in LINK.finditer(line):
            dest = match.group(1)
            if dest.startswith("//") or SCHEME.match(dest):
                continue
            path_part, _, anchor = dest.partition("#")
            target = (source.parent / path_part).resolve() if path_part else source.resolve()
            if path_part and not target.exists():
                faults.append(f"{source}:{number}: broken link {dest!r}: no such file or directory")
                continue
            if anchor and target.is_file() and target.suffix == ".md" and anchor not in anchors(target):
                faults.append(f"{source}:{number}: missing anchor {dest!r}: no such heading in {target.name}")
    return faults


def default_files(root):
    return [root / "README.md", *sorted((root / "docs").rglob("*.md"))]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="*", type=Path, help="Markdown files to check")
    parser.add_argument("--root", type=Path, default=ROOT, help="repository root for the default files")
    args = parser.parse_args(argv)
    files = args.files or [path for path in default_files(args.root) if path.is_file()]
    faults = []
    for source in files:
        try:
            faults.extend(check_file(source))
        except (OSError, UnicodeError) as error:
            print(f"{source}: cannot read: {error}")
            return 2
    for fault in faults:
        print(fault)
    if faults:
        return 1
    print(f"links: {len(files)} files checked, every relative link and anchor resolves")
    return 0


if __name__ == "__main__":
    sys.exit(main())
