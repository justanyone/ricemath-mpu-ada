#!/usr/bin/env python3
"""Check optional BDD imports and feature paths without importing pytest.

Run with python3 -I tools/check_bdd.py [tests-directory]. This is a static
check of source dependencies, not an execution of Python or BDD scenarios.
"""

import argparse
import ast
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
EXTERNAL = sys.stdlib_module_names | {"pytest", "pytest_bdd"}


class Bindings(ast.NodeVisitor):
    """Collect module bindings, including reexports, without entering functions."""

    def __init__(self):
        self.names = set()

    def visit_FunctionDef(self, node):
        self.names.add(node.name)

    visit_AsyncFunctionDef = visit_FunctionDef
    visit_ClassDef = visit_FunctionDef

    def visit_Name(self, node):
        if isinstance(node.ctx, ast.Store):
            self.names.add(node.id)

    def visit_Import(self, node):
        self.names.update(alias.asname or alias.name.split(".")[0]
                          for alias in node.names)

    def visit_ImportFrom(self, node):
        self.names.update(alias.asname or alias.name for alias in node.names)


def check(tests):
    """Return checked bridge count and individual, file-qualified faults."""
    files = sorted(tests.glob("test_bdd_*.py"))
    files.append(tests / "bdd_steps.py")
    parsed = {}
    faults = []

    def fault(path, line, message):
        faults.append(f"{path.name}:{line}: {message}")

    def parse(path):
        if path not in parsed:
            try:
                tree = ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
            except (OSError, SyntaxError, UnicodeError) as error:
                fault(path, getattr(error, "lineno", 1),
                      f"{type(error).__name__}: {error}")
                parsed[path] = None
            else:
                parsed[path] = tree
        return parsed[path]

    visited = set()

    def inspect(path):
        if path in visited:
            return
        visited.add(path)
        tree = parse(path)
        if tree is None:
            return
        scenario_names = {"scenario": "scenario", "scenarios": "scenarios"}
        for node in ast.walk(tree):
            if isinstance(node, ast.ImportFrom) and node.module == "pytest_bdd":
                for alias in node.names:
                    if alias.name in scenario_names:
                        scenario_names[alias.asname or alias.name] = alias.name
            if isinstance(node, (ast.Import, ast.ImportFrom)):
                modules = ([alias.name for alias in node.names]
                           if isinstance(node, ast.Import) else [node.module or ""])
                for module in modules:
                    if module.split(".")[0] in EXTERNAL:
                        continue
                    local = tests / (module + ".py")
                    if not local.is_file():
                        fault(path, node.lineno, f"missing local module {module!r}")
                        continue
                    imported = parse(local)
                    if imported is not None and isinstance(node, ast.ImportFrom):
                        bindings = Bindings()
                        bindings.visit(imported)
                        for alias in node.names:
                            if alias.name != "*" and alias.name not in bindings.names:
                                fault(path, node.lineno,
                                      f"module {module!r} has no name {alias.name!r}")
                    inspect(local)
        for node in ast.walk(tree):
            if not isinstance(node, ast.Call):
                continue
            name = (scenario_names.get(node.func.id)
                    if isinstance(node.func, ast.Name)
                    else getattr(node.func, "attr", None))
            if name not in ("scenario", "scenarios"):
                continue
            paths = node.args[:1] if name == "scenario" else node.args
            for value in paths:
                if isinstance(value, ast.Constant) and isinstance(value.value, str):
                    if not (tests / value.value).is_file():
                        fault(path, node.lineno, f"missing feature {value.value!r}")

    for path in files:
        inspect(path)
    return len(files), faults


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tests", nargs="?", type=Path, default=ROOT / "tests")
    args = parser.parse_args()
    count, faults = check(args.tests)
    for fault in faults:
        print(fault)
    if faults:
        return 1
    print(f"Checked {count} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
