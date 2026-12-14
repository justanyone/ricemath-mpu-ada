#!/usr/bin/env python3
"""Offline check of relative links and anchors in Markdown documents.

Run with python3 -I tools/check_links.py [file ...]. With no arguments it checks README.md,
docs/*.md and docs/guide/*.md. For every inline link or image whose destination is relative,
the target file must exist, and a #fragment must match a heading (GitHub slug rules) or an
explicit <a id="..."> or <a name="..."> anchor of the target file. External destinations
(http, https, mailto and other schemes) are skipped: nothing is fetched and no network is used.
Exit 0 when every relative destination resolves, 1 when any does not, 2 for an unreadable file.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GLOBS = ("README.md", "docs/*.md", "docs/guide/*.md")

LINK = re.compile(r"!?\[[^\]]*\]\(\s*<?([^)\s>]*)>?(?:\s+\"[^\"]*\")?\s*\)")
SCHEME = re.compile(r"^[A-Za-z][A-Za-z0-9+.-]*:")
HEADING = re.compile(r"^#{1,6}\s+(.*?)\s*#*\s*$")
EXPLICIT_ANCHOR = re.compile(r"<a\s+[^>]*?(?:id|name)=[\"']([^\"']+)[\"']", re.I)


def slug(heading):
    """GitHub heading anchor: lower case, punctuation removed, spaces become hyphens."""
    text = re.sub(r"`", "", heading).strip().lower()
    return re.sub(r"[^\w\- ]", "", text).replace(" ", "-")


def prose_lines(text):
    """Yield (line number, line) outside fenced code blocks."""
    fenced = False
    for number, line in enumerate(text.splitlines(), 1):
        if line.lstrip().startswith(("```", "~~~")):
            fenced = not fenced
            continue
        if not fenced:
            yield number, line


def anchors_of(text):
    found = set()
    for _, line in prose_lines(text):
        heading = HEADING.match(line)
        if heading:
            found.add(slug(heading.group(1)))
        found.update(EXPLICIT_ANCHOR.findall(line))
    return found


def check_file(path, cache):
    """Return a list of 'file:line: message' problems for one Markdown file."""
    problems = []
    text = path.read_text(encoding="utf-8")
    for number, line in prose_lines(text):
        for match in LINK.finditer(line):
            destination = match.group(1)
            if not destination or SCHEME.match(destination) or destination.startswith("//"):
                continue
            file_part, _, fragment = destination.partition("#")
            if file_part:
                target = (path.parent / file_part).resolve()
                if not target.exists():
                    problems.append(f"{path}:{number}: missing file {destination!r}")
                    continue
            else:
                target = path.resolve()
            if fragment:
                if target.is_dir() or target.suffix.lower() != ".md":
                    continue
                if target not in cache:
                    cache[target] = anchors_of(target.read_text(encoding="utf-8"))
                if fragment not in cache[target]:
                    problems.append(f"{path}:{number}: missing anchor {destination!r}")
    return problems


def default_files(root):
    files = []
    for pattern in DEFAULT_GLOBS:
        files.extend(sorted(root.glob(pattern)))
    return files


def main(argv=None):
    arguments = sys.argv[1:] if argv is None else argv
    files = [Path(item).resolve() for item in arguments] if arguments else default_files(ROOT)
    cache = {}
    problems = []
    for path in files:
        try:
            problems.extend(check_file(path, cache))
        except (OSError, UnicodeError) as error:
            print(f"{path}: unreadable: {error}")
            return 2
    for problem in problems:
        print(problem)
    if problems:
        return 1
    print(f"Checked {len(files)} Markdown files: every relative link and anchor resolves")
    return 0


if __name__ == "__main__":
    sys.exit(main())
