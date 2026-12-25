#!/usr/bin/env python3
"""Lints every QML file of the shell with qmllint (shipped with PySide6) and fails on a member
or type of the shell's OWN components that does not exist. usage: own_types_lint_test.py [--python PY]

Why: in QML a misspelled property (island.popupOpenX) silently reads as `undefined`, with no
error at run time, so a test that only watches for warnings cannot see it. qmllint knows the
shell's own components and reports such a name. Quickshell's types are unknown to a stock Qt,
so warnings about them are ignored here; the shell start test covers those by running."""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]


def find_qmllint(python: str) -> str | None:
    beside = Path(python).parent / "pyside6-qmllint"
    if beside.exists():
        return str(beside)
    for name in ("pyside6-qmllint", "qmllint6", "qmllint"):
        found = shutil.which(name)
        if found:
            return found
    return None


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    qmllint = find_qmllint(args.python)
    if qmllint is None:
        print("SKIPPED: qmllint not found (it comes with PySide6).")
        return 0

    files = sorted(str(p.relative_to(PROJECT)) for p in PROJECT.rglob("*.qml")
                   if not p.relative_to(PROJECT).parts[0] in ("tests", ".git"))
    # Components built on a Quickshell type (LockSurface is a WlSessionLockSurface) cannot be
    # resolved by a stock qmllint; the shell start test loads them instead.
    quickshell_types = {p.stem for p in (HERE / "stubs").rglob("*.qml")}
    own = set()
    for f in files:
        root = re.search(r"^([A-Z]\w*)\s*\{", (PROJECT / f).read_text(), re.M)
        if not (root and root.group(1) in quickshell_types):
            own.add(Path(f).stem)

    proc = subprocess.run([qmllint, "-I", str(HERE / "stubs"), *files], cwd=PROJECT,
                          capture_output=True, text=True, timeout=300)
    output = proc.stdout + proc.stderr

    problems = []
    for line in output.splitlines():
        # Warning: shell.qml:1093:23: Member "x" not found on type "Island" [missing-property]
        member = re.search(r'^(?:Warning|Error): (\S+?):(\d+):\d+: Member "(\w+)" not found on type "(\w+)"', line)
        if member and member.group(4) in own:
            problems.append(f"{member.group(1)}:{member.group(2)}: {member.group(4)} has no member \"{member.group(3)}\"")
        unresolved = re.search(r'^(?:Warning|Error): (\S+?):(\d+):\d+: Type (\w+) is used but it is not resolved', line)
        if unresolved and unresolved.group(3) in own:
            problems.append(f"{unresolved.group(1)}:{unresolved.group(2)}: type {unresolved.group(3)} does not load")
        syntax = re.search(r'^Error: (\S+?):(\d+):\d+: .*\[syntax\]', line)
        if syntax:
            problems.append(f"{syntax.group(1)}:{syntax.group(2)}: syntax error")

    if problems:
        print(f"FAIL own-types-lint: {len(problems)} problem(s) in {len(files)} files")
        for problem in problems:
            print("  - " + problem)
        return 1

    print(f"ok   own-types-lint: {len(files)} files, no unknown member of the shell's own types")
    return 0


if __name__ == "__main__":
    sys.exit(main())
