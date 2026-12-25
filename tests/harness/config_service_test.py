#!/usr/bin/env python3
"""Runs the real ConfigManager (validation, reset,
import/export, profiles) against a plain preferences object. usage: config_service_test.py [--python PY]"""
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
TOTAL = 15


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="config-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        schema = json.loads(subprocess.run(
            ["node", "-e",
             "const l=require(process.argv[1]);console.log(JSON.stringify(l(\"components/data/ConfigSchema.js\").SCHEMA))",
             str(PROJECT / "tests/unit/_load.cjs")],
            capture_output=True, text=True, check=True, cwd=PROJECT).stdout)
        kinds = {"bool": "bool", "int": "int", "real": "real", "string": "string"}
        props = "\n".join(
            f"        property {kinds[e['t']]} {e['k']}: {json.dumps(e['d'])}" for e in schema)
        (work / "Test.qml").write_text(
            (HERE / "ConfigService.qml.tmpl").read_text().replace("%%PROPS%%", props))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings, refused = {}, [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif "REFUSED " in line:
            refused.append(line.split("REFUSED ", 1)[1].strip())
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record[key] != want:
                problems.append(f"{step}: {key} = {record[key]!r}, expected {want!r}")

    expect("normalize-fixes-bad-file", topOffset=48, appearanceMode="dark", motionSpeed=1.15, schemaVersion=4, isError=False)
    expect("change-and-save-profile", profiles=["Work"], isError=False)
    expect("bad-profile-name-refused", profiles=["Work"], isError=True)
    # Reset restores defaults but keeps saved profiles.
    expect("reset-keeps-profiles", topOffset=15, appearanceMode="dark", location="Jakarta, Indonesia", profiles=["Work"])
    # Profiles hold layout/appearance, not the personal weather location.
    expect("apply-profile", topOffset=20, appearanceMode="light", location="Jakarta, Indonesia")
    expect("export", exportedValuesTopOffset=20, exportHasProfiles=False)
    expect("import-garbage", isError=True, topOffset=20)
    expect("import-valid", topOffset=30, dnd=True, isError=False, muted="[\"Slack\"]")
    expect("delete-profile", profiles=[])
    # A file without a version is migrated and backed up first.
    expect("legacy-file-without-version", schemaVersion=4, topOffset=48, backups=1, blocked=False)
    # A damaged or newer file is never rewritten: saving is blocked, a backup is requested.
    expect("unreadable-file", blocked=True, backups=1, isError=True)
    expect("newer-file-left-alone", blocked=True, backups=1, schemaVersion=99, topOffset=9999, isError=True)
    # R53: while the file is protected, a reset or import is refused with an
    # error instead of reporting success for changes that are never saved.
    expect("reset-refused-while-blocked", blocked=True, isError=True, topOffset=9999)
    expect("import-refused-while-blocked", blocked=True, isError=True, topOffset=9999)
    expect("first-run-is-current", schemaVersion=4, blocked=False)

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings if "[Config]" not in w]

    print(f"{'FAIL' if problems else 'ok  '} config-service: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
