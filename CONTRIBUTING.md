# Contributing to DynoShell

Thank you for helping. The automated tests run without a real desktop, so the most valuable contributions are **bug
reports from a real one** and **results of the [checklist](docs/TESTING.md#what-still-needs-a-real-desktop)**.

## Reporting a bug

Open an issue with the *Bug report* form. A good report has:

- the file that `bash ~/.config/quickshell/dynoshell/scripts/bug-report.sh` writes (versions, screens, changed settings
  and the log, without names, networks, places and addresses), made right after the problem;
- how DynoShell was started (installed copy or `qs -p`) and the exact steps;
- what you expected and what happened (a screenshot or a short recording helps a lot).

Do not paste your clipboard history or `settings.json` if it holds anything private (a weather location, for example).

## Proposing a change

For anything bigger than a small fix, open an issue first so the approach can be agreed. Keep a pull request to one
topic; the smaller the diff, the faster it is reviewed.

## Ground rules

These keep the shell stable and light. Details are in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

- **OS access lives in `components/services/` only** (processes, D-Bus, files). Visual components never run commands.
- **Pure logic goes into `.js` modules under `components/data/`, `components/layout/` or `components/theme/`** and gets a
  unit test in `tests/unit/`.
- **No permanent polling.** Use events; if a timer is unavoidable, stop it when nothing needs it.
- **Old settings files must stay valid.** A new preference needs a safe default, validation, and a test that loads an
  older file (see `ConfigSchema.js`).
- **Risky or experimental behaviour is off by default** behind a setting.
- **Hyprland is configured through its Lua API only** (`hyprland.lua`); do not rely on `hyprctl keyword`.
- Every user-visible string, comment and log message is in English.
- Never weaken, skip or delete a test to make a change pass.

## Running the checks

```sh
scripts/run-tests.sh            # static validator, unit tests, shell syntax, headless Qt tests, installer test
scripts/run-tests.sh --strict   # also fails when a check had to be skipped (CI uses this)
```

The headless Qt tests need Python with PySide6 (`QTPY=/path/to/python scripts/run-tests.sh`). These checks never start
Quickshell, so say in your pull request what you also tried on a live session. [docs/TESTING.md](docs/TESTING.md)
explains what each check proves.

## Commits and pull requests

- A short imperative subject, then a paragraph on *why* (the cause, not only the change).
- Update `CHANGELOG.md` and the docs a change touches.
- Fill in the pull request template: what changed, how it was tested (live, with mocks, or not tested), and any risk.

## Publishing a release

For the maintainer. `VERSION`, `CHANGELOG.md` and `docs/release-notes/X.Y.Z.md` are on `main`, CI is green, and the
[checklist](docs/TESTING.md#what-still-needs-a-real-desktop) passed. Then, with `gh` signed in to GitHub:

```sh
git checkout main && git pull --ff-only
scripts/package.sh dist
gh release create vX.Y.Z dist/dynoshell-X.Y.Z.tar.xz dist/dynoshell-X.Y.Z.tar.xz.sha256 --target main --title "DynoShell X.Y.Z" --notes-file docs/release-notes/X.Y.Z.md
```

The updater needs both files: it installs a release only when the archive matches its SHA-256.

## Licence

By contributing you agree that your work is licensed under GPL-3.0-or-later, like the rest of the project.
