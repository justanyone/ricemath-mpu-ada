#!/usr/bin/env python3
"""Bounded Ada body mutations: python3 -I tools/mutate.py Math_Prime_Util.Int --max 10.

No dependencies, backups, or persistent execution state. Survivor reports go to
stdout. Noncompiling mutants are excluded; test timeouts count as kills.
Each mutant shares a 120-second budget across both builds and all selected suites.
The nearest existing Compat/Prop family selects tests (including parent suites
for internal child units). Units without such suites are rejected before writing.

Run on an idle checkout: builds and other writers must not run alongside
mutation. SIGINT/SIGTERM restore source; SIGKILL cannot be handled by any process.
"""

import argparse
from collections import namedtuple
import os
from pathlib import Path
import re
import signal
import subprocess
import time

ROOT = Path(__file__).resolve().parent.parent
LIMIT = 120
Swap = namedtuple("Swap", "start end line column before after")
# Consume entire Ada tokens, including ignored comments, strings and characters.
TOKEN = re.compile(
    r'--[^\r\n]*|"(?:[^"\r\n]|"")*"|\'(?:[^\r\n]|\'\')\'|'
    r'[A-Za-z][A-Za-z_0-9]*|'
    r'[0-9][0-9_]*(?:#[0-9A-Fa-f_]+(?:\.[0-9A-Fa-f_]+)?#'
    r'|\.(?!\.)[0-9][0-9_]*)?(?:[Ee][+-]?[0-9][0-9_]*)?|'
    r'=>|>=|<=|/=|:=|\*\*|<>|\.\.|\S'
)


def find_swaps(source):
    """Yield single-token swaps with one-based lines and byte columns (Latin-1)."""
    tokens = list(TOKEN.finditer(source))
    pairs = {"+": "-", "-": "+", "<": "<=", "<=": "<",
             "=": "/=", "/=": "=", "and": "or", "or": "and"}
    skip = set()
    for index, token in enumerate(tokens):
        if index in skip:
            continue
        before = token.group()
        lower = before.lower()
        end = token.end()
        replacements = []
        if lower in pairs:
            after = pairs[lower]
            # Preserve short-circuit validity rather than generating "or then".
            if lower in ("and", "or") and index + 1 < len(tokens):
                following = tokens[index + 1]
                keyword = "then" if lower == "and" else "else"
                if (following.group().lower() == keyword
                        and source[end:following.start()].isspace()):
                    after += " else" if lower == "and" else " then"
                    end = following.end()
                    before = source[token.start():end]
                    skip.add(index + 1)
            replacements = [after]
        elif before[0].isdigit():
            replacements = [f"({before} + 1)", f"({before} - 1)"]
        for after in replacements:
            start = token.start()
            yield Swap(start, end, source.count("\n", 0, start) + 1,
                       start - source.rfind("\n", 0, start), before, after)


def resolve_unit(root, unit):
    """Resolve a library unit and its nearest existing compat/property suites."""
    identifier = r"[a-z](?:[a-z0-9]|_(?=[a-z0-9]))*"
    name = unit.lower()
    if not re.fullmatch(identifier + r"(?:\." + identifier + r")*", name):
        raise ValueError("expected an Ada unit name, not a path")
    if not name.startswith("math_prime_util."):
        raise ValueError("expected a child of Math_Prime_Util")
    body = root / "src" / (name.replace(".", "-") + ".adb")
    if not body.is_file() or body.is_symlink():
        raise ValueError(f"missing regular unit body: {body}")
    parts = name.split(".")[1:]
    aliases = {"digit_operations": "digits", "random_primes": "random",
               "intmont": "primality"}
    while parts:
        # Nested packages sometimes have a dedicated leaf suite (Arith.Totients).
        for candidate in dict.fromkeys(("_".join(parts), parts[-1])):
            family = aliases.get(candidate, candidate)
            suites = [prefix + "_" + family.title() for prefix in ("Compat", "Prop")
                      if (root / "tests" / "src" /
                          (prefix.lower() + "_" + family + ".adb")).is_file()]
            if suites:
                return body, suites
        parts.pop()
    raise ValueError(f"no package test suites found for {unit}")


def command(argv, cwd, timeout):
    """Run in a process group; reap the entire build/test tree on interruption."""
    process = subprocess.Popen(argv, cwd=cwd, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, text=True,
                               start_new_session=True)
    try:
        output, _ = process.communicate(timeout=timeout)
        return subprocess.CompletedProcess(argv, process.returncode, output)
    except BaseException:
        # Catch for cleanup only: never swallow an interrupt or command failure.
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.communicate()
        raise


def passed(result):
    """AUnit must report nonempty, complete success as well as exit zero."""
    labels = ("Total Tests Run", "Successful Tests", "Failed Assertions",
              "Unexpected Errors")
    counts = []
    for label in labels:
        values = re.findall(r"^" + label + r":\s*(\d+)\s*$",
                            result.stdout, re.MULTILINE)
        if len(values) != 1:
            return False
        counts.append(int(values[0]))
    total, success, failures, errors = counts
    return (result.returncode == 0 and total > 0 and total == success
            and failures == errors == 0)


def attempt(root, body, original, swap, suites, run=command,
            clock=time.monotonic):
    """Mutate only this body, share one deadline, and always restore exact bytes."""
    deadline = clock() + LIMIT

    def execute(argv, directory):
        remaining = deadline - clock()
        if remaining <= 0:
            raise subprocess.TimeoutExpired(argv, LIMIT)
        return run(["nice", "-n", "10", *argv], cwd=directory,
                   timeout=remaining)

    try:
        source = original.decode("latin-1")
        body.write_bytes((source[:swap.start] + swap.after
                          + source[swap.end:]).encode("latin-1"))
        if execute(["alr", "-n", "build", "--development"], root).returncode:
            return "noncompiling"
        if execute(["alr", "-n", "build"], root / "tests").returncode:
            return "noncompiling"
        for suite in suites:
            result = execute([str(root / "tests" / "bin" / "test_runner"),
                              suite], root / "tests")
            if not passed(result):
                return "killed"
        return "survived"
    except subprocess.TimeoutExpired:
        return "timed-out"
    finally:
        body.write_bytes(original)


def mutate(root, unit, maximum=None, run=command, clock=time.monotonic,
           report=print):
    """Report each attempt and a score excluding noncompiling mutants.

    Timeouts count as kills (bounded test failure). Missing/empty AUnit summaries
    also fail closed; they can never be reported as survivors.
    """
    body, suites = resolve_unit(root, unit)
    original = body.read_bytes()
    counts = dict.fromkeys(("survived", "killed", "noncompiling", "timed-out"), 0)
    for index, swap in enumerate(find_swaps(original.decode("latin-1"))):
        if maximum is not None and index >= maximum:
            break
        outcome = attempt(root, body, original, swap, suites, run, clock)
        counts[outcome] += 1
        report(f"{outcome}: {body.relative_to(root)}:{swap.line}:{swap.column} "
               f"{swap.before!r} -> {swap.after!r}")
    scored = counts["survived"] + counts["killed"] + counts["timed-out"]
    killed = counts["killed"] + counts["timed-out"]
    score = f"{100 * killed / scored:.1f}%" if scored else "n/a"
    report(f"Mutation score: {killed}/{scored} ({score}); "
           f"noncompiling excluded: {counts['noncompiling']}")
    return counts


def interrupted(_signum, _frame):
    """Turn termination into a normal Python unwind through restoration."""
    raise KeyboardInterrupt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("unit", help="Ada unit, e.g. Math_Prime_Util.Int")
    parser.add_argument("--max", type=int, dest="maximum",
                        help="maximum attempted mutants (default: all)")
    args = parser.parse_args()
    if args.maximum is not None and args.maximum < 0:
        parser.error("--max must be nonnegative")
    previous = signal.signal(signal.SIGTERM, interrupted)
    try:
        mutate(ROOT, args.unit, args.maximum)
    except (ValueError, OSError) as error:
        parser.exit(2, f"mutate: {error}\n")
    except KeyboardInterrupt:
        parser.exit(130, "mutate: interrupted; original source restored\n")
    finally:
        signal.signal(signal.SIGTERM, previous)


if __name__ == "__main__":
    main()
