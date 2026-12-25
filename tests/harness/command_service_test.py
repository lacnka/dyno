#!/usr/bin/env python3
"""R67: a Spotlight command that never ends can be stopped.

Drives the real components/services/CommandManager.qml against FakeSystem: a command that never ends keeps
others out, stop() ends it with "Stopped.", stop() with nothing running does nothing, and the next command runs.
usage: command_service_test.py [--python PY]"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="command-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "CommandService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "30"],
            capture_output=True, text=True, timeout=90)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    got, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            got[record["name"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    checks = [
        ("forever-runs", lambda r: r["running"] and r["last"] == "forever"),
        ("second-is-refused", lambda r: r["running"] and r["error"] == "A command is already running."),
        ("stopped:returned", lambda r: r["value"] is True),
        ("stopped", lambda r: not r["running"] and r["error"] == "Stopped."),
        ("stop-when-idle-does-nothing:returned", lambda r: r["value"] is False),
        # (The stand-in does not stream output, so a finished command reads "Command completed.".)
        ("next-runs", lambda r: not r["running"] and r["error"] == "" and r["last"] == "echo hi" and r["output"] != ""),
        # CommandQueue: in order, a program that hangs is stopped, an answer that fails does not stop the queue.
        ("queue", lambda r: r["answers"] == [["one", 0, "one"], ["hangs", 124, "timed out"], ["three"], ["five", 0]]
            and not r["queueBusy"] and r["queueWaiting"] == 0),
        ("queue-later", lambda r: r["answers"][-1] == ["six", 0] and not r["queueBusy"]),
    ]
    problems = []
    for name, ok in checks:
        record = got.get(name)
        if record is None:
            problems.append(f"{name}: no result")
        elif not ok(record):
            problems.append(f"{name}: {json.dumps(record)}")
        else:
            print(f"ok   {name}")
    # The queue says in the log what went wrong, and nothing else warns.
    for said in ("[Test] Took too long and was stopped: prog", "[Test] The result of prog could not be used"):
        told = [w for w in warnings if said in w]
        if len(told) == 1:
            warnings.remove(told[0])
        else:
            problems.append(f"warning: expected once in the log: {said}")
    problems += [f"warning: {w}" for w in warnings]

    passed = len(checks) - len([p for p in problems if not p.startswith("warning")])
    for p in problems:
        print("FAIL " + p)
    if problems or proc.returncode != 0:
        if proc.returncode != 0:
            print(proc.stdout[-1500:] + proc.stderr[-1500:])
        print(f"command service: {passed}/{len(checks)} ok")
        return 1
    print(f"command service: {len(checks)}/{len(checks)} ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
