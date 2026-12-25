#!/usr/bin/env python3
"""Runs the real dynoshell-update end to end in a temporary home folder, with a
local git repository standing in for GitHub and stand-in qs, hyprctl,
notify-send and busctl programs. Nothing outside the temporary folder is
touched.

Checked: an update on the main branch is found, downloaded, self-tested and
installed only on --apply; settings are backed up; "Go back" restores the
version before; a rewritten history is refused; a version that fails its
self-test is not offered; a version that does not report "started fine" is
rolled back by itself and not offered again; a stable release is accepted only
when its archive matches the published SHA-256; the daily check skips a
metered connection; downloads from anywhere but GitHub over HTTPS are refused.
usage: updater_test.py"""
from __future__ import annotations

import fcntl
import hashlib
import importlib.machinery
import importlib.util
import json
import os
import shutil
import tarfile
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
UPDATER = PROJECT / "scripts" / "dynoshell-update"

problems: list[str] = []
passed = 0


def check(label: str, ok: bool, detail: str = "") -> None:
    global passed
    if ok:
        passed += 1
    else:
        problems.append(label + (f" ({detail})" if detail else ""))


def sh(cmd, cwd=None, env=None, check_rc=True):
    proc = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True, timeout=900)
    if check_rc and proc.returncode != 0:
        raise RuntimeError(f"{cmd} failed: {proc.stdout[-800:]} {proc.stderr[-800:]}")
    return proc


def main() -> int:
    if not shutil.which("git"):
        print("SKIPPED: git is not installed.")
        return 0
    root = Path(tempfile.mkdtemp(prefix="updater-test-"))
    try:
        run_all(root)
    finally:
        shutil.rmtree(root, ignore_errors=True)
    total = passed + len(problems)
    print(f"{'FAIL' if problems else 'ok  '} updater: {passed}/{total} checks")
    for problem in problems[:15]:
        print("       - " + problem)
    return 1 if problems else 0


def run_all(root: Path) -> None:
    home = root / "home"
    bin_dir = root / "bin"
    work = root / "work"
    remote = root / "remote.git"
    for d in (home, bin_dir, work):
        d.mkdir()

    # Stand-ins. qs "runs" while a marker file exists; when CONFIRM is set the
    # started shell reports "started fine" like UpdateManager does.
    (bin_dir / "qs").write_text(f"""#!/bin/sh
echo "qs $*" >> {root}/qs.log
case "$1" in
  list) if [ -f {root}/running ]; then printf 'Instance abc:\n  Process ID: 42\n'
        else printf 'No running instances for "shell.qml"\nUse --all to list all instances.\n'; fi ;;
  kill) (sleep 0.7; rm -f {root}/running) >/dev/null 2>&1 & ;;
  -c) [ -f {root}/running ] && {{ echo "REFUSED" >> {root}/qs.log; exit 0; }}
      touch {root}/running
      if [ -f {root}/confirm ]; then HOME={home} {UPDATER} --confirm >/dev/null 2>&1; fi ;;
esac
exit 0
""")
    # hyprctl always exits with 0; what it prints tells whether Hyprland did it.
    (bin_dir / "hyprctl").write_text(f"""#!/bin/sh
echo "hyprctl $*" >> {root}/hyprctl.log
if [ -f {root}/hypr-ok ]; then echo ok; (qs -c dynoshell --no-duplicate) >/dev/null 2>&1 & else echo "error: no lua config"; fi
""")
    (bin_dir / "notify-send").write_text(f"#!/bin/sh\necho \"$*\" >> {root}/notify.log\n")
    (bin_dir / "busctl").write_text(f"#!/bin/sh\ncat {root}/metered 2>/dev/null || echo 'u 4'\n")
    for f in bin_dir.iterdir():
        f.chmod(0o755)

    env = dict(os.environ, HOME=str(home), PATH=f"{bin_dir}:{os.environ['PATH']}",
               XDG_CONFIG_HOME=str(home / ".config"), XDG_DATA_HOME=str(home / ".local/share"),
               XDG_STATE_HOME=str(home / ".local/state"),
               DYNOSHELL_UPDATE_TEST="1", DYNOSHELL_UPDATE_TEST_REMOTE=str(remote),
               DYNOSHELL_UPDATE_TEST_GRACE="3", GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
               GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")
    env.pop("XDG_RUNTIME_DIR", None)
    env.pop("WAYLAND_DISPLAY", None)

    # A copy of this project as "GitHub": tracked and new files (so work not yet committed is tested too).
    # From an extracted release archive (no .git) every file in the tree is the package.
    if (PROJECT / ".git").exists():
        files = sh(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=PROJECT).stdout
        names = files.split("\0")
    else:
        names = [str(p.relative_to(PROJECT)) for p in sorted(PROJECT.rglob("*"))
                 if p.is_file() and "__pycache__" not in p.parts]
    for name in names:
        if not name or name.startswith("docs/images/"):
            continue
        src = PROJECT / name
        if src.is_file():
            dest = work / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dest)
    sh(["git", "init", "-q", "-b", "main"], cwd=work, env=env)
    sh(["git", "add", "-A"], cwd=work, env=env)
    sh(["git", "commit", "-qm", "A"], cwd=work, env=env)
    commit_a = sh(["git", "rev-parse", "HEAD"], cwd=work).stdout.strip()
    sh(["git", "clone", "-q", "--bare", str(work), str(remote)], env=env)
    sh(["git", "remote", "add", "origin", str(remote)], cwd=work, env=env)

    def update(*args, check_rc=False):
        proc = sh([sys.executable, "-I", str(UPDATER), *args, "--json"], env=env, check_rc=check_rc)
        try:
            return json.loads(proc.stdout.strip().splitlines()[-1]), proc
        except (ValueError, IndexError):
            return {}, proc

    def commit(message: str, change) -> str:
        change()
        sh(["git", "add", "-A"], cwd=work, env=env)
        sh(["git", "commit", "-qm", message], cwd=work, env=env)
        sh(["git", "push", "-qf", "origin", "main"], cwd=work, env=env)
        return sh(["git", "rev-parse", "HEAD"], cwd=work).stdout.strip()

    target = home / ".config/quickshell/dynoshell"
    settings = home / ".config/dynoshell"
    settings.mkdir(parents=True)
    (settings / "settings.json").write_text('{"accentThemeId": "ocean"}')

    # Install version A from the "clone" like a user would.
    sh(["bash", "scripts/install.sh", "--yes", "--no-color", "--ascii"], cwd=work, env=env)
    check("install records the commit", (target / "BUILD").read_text().strip() == commit_a)
    link = home / ".local/bin/dynoshell-update"
    check("install links dynoshell-update", link.is_symlink() and os.readlink(link) == str(target / "scripts/dynoshell-update"))

    state, _ = update("--channel", "main")
    check("nothing new on the same commit", state.get("result") == "up-to-date", str(state.get("problem")))

    # B: a normal update.
    commit_b = commit("B: a change", lambda: (work / "CHANGES-TEST.txt").write_text("b\n"))
    state, proc = update("--channel", "main")
    check("update found and ready", state.get("result") == "ready" and (state.get("available") or {}).get("commit") == commit_b,
          f"{state.get('result')} {state.get('problem')} {proc.stderr[-300:]}")
    check("what's new lists the change", "B: a change" in (state.get("available") or {}).get("notes", ""))
    check("nothing installed by a check", (target / "BUILD").read_text().strip() == commit_a)
    check("prepared copy passed the self-test", "passed" in ((state.get("prepared") or {}).get("selfTest", "")))

    state, proc = update("--apply", "--no-restart")
    check("apply installs B", (target / "BUILD").read_text().strip() == commit_b, f"{state.get('problem')} {proc.stderr[-300:]}")
    check("settings were backed up", bool(state.get("settingsBackup")) and
          (Path(state["settingsBackup"]) / "settings.json").read_text() == '{"accentThemeId": "ocean"}')
    check("settings untouched", (settings / "settings.json").read_text() == '{"accentThemeId": "ocean"}')
    check("previous version kept for Go back", [h["commit"] for h in state.get("history", [])] == [commit_a])
    check("waits for started fine", state.get("pending") is True)
    state, _ = update("--confirm")
    check("started fine clears the wait", state.get("pending") is False)

    # Go back.
    state, proc = update("--rollback", "1", "--no-restart")
    check("Go back restores A", (target / "BUILD").read_text().strip() == commit_a, f"{state.get('problem')} {proc.stderr[-200:]}")
    check("Go back can be undone", [h["commit"] for h in state.get("history", [])] == [commit_b])
    state, _ = update("--rollback", "1", "--no-restart")
    check("forward again to B", (target / "BUILD").read_text().strip() == commit_b)
    state, _ = update("--rollback", "1")
    state, _ = update("--rollback", "1")
    check("Go back starts no shell where none runs",
          (target / "BUILD").read_text().strip() == commit_b and " -c dynoshell --no" not in (root / "qs.log").read_text(),
          (root / "qs.log").read_text()[-200:])

    # A second updater while the first one works says so, and leaves the state to the first.
    with open(home / ".local/state/dynoshell/update/lock", "w") as held:
        fcntl.flock(held, fcntl.LOCK_EX)
        state, proc = update("--channel", "main")
    check("a second updater is refused", proc.returncode == 1 and "Another update is running" in state.get("problem", ""), str(state))
    state, _ = update("--status")
    check("... and that is no problem to remember", state.get("problem") == "", str(state.get("problem")))

    # R67: a Go back whose copy fails leaves the installed version in place (a fifo cannot be copied).
    history = json.loads((home / ".local/state/dynoshell/update/history.json").read_text())
    blocker = Path(history[0]["backup"]) / "blocker.fifo"
    os.mkfifo(blocker)
    state, proc = update("--rollback", "1", "--no-restart")
    blocker.unlink()
    check("a failed Go back keeps the installed version",
          (target / "shell.qml").is_file() and (target / "BUILD").read_text().strip() == commit_b,
          f"{state.get('problem')} {proc.stderr[-200:]}")
    check("a failed Go back says why", "Could not copy" in str(state.get("problem")), str(state.get("problem")))
    if not (target / "shell.qml").is_file():
        return      # nothing installed is left to test

    # A version that fails its self-test is not offered.
    def break_validation():
        (work / "docs/ARCHITECTURE.md").write_text("emptied\n")
    commit_c = commit("C: broken", break_validation)
    state, _ = update("--channel", "main")
    check("failed self-test is refused", state.get("result") == "problem" and "self-test" in state.get("problem", ""),
          str(state.get("problem")))
    check("nothing ready after a failed self-test", not state.get("prepared"))
    check("still on B", (target / "BUILD").read_text().strip() == commit_b)

    # D fixes it; the shell never reports "started fine": automatic rollback.
    def fix():
        sh(["git", "checkout", "-q", commit_b, "--", "docs/ARCHITECTURE.md"], cwd=work, env=env)
    commit_d = commit("D: fixed", fix)
    state, _ = update("--channel", "main")
    check("D ready", state.get("result") == "ready", str(state.get("problem")))
    (root / "running").touch()
    state, proc = update("--apply", "--restart", "now")
    check("D that never started is rolled back", (target / "BUILD").read_text().strip() == commit_b,
          f"{(target / 'BUILD').read_text().strip()[:7]} {state.get('problem')} {proc.stderr[-300:]}")
    final, _ = update("--status")
    check("the reason is kept", "did not start" in final.get("problem", ""), str(final.get("problem")))
    notices = (root / "notify.log").read_text() if (root / "notify.log").exists() else ""
    check("one notice explains why", notices.count("did not start") == 1, notices[-200:])
    qs_log = (root / "qs.log").read_text()
    check("shell restarted twice (new, then back), though Hyprland refuses to start it",
          qs_log.count("qs -c dynoshell") == 2 and "hyprctl eval" in (root / "hyprctl.log").read_text(), qs_log[-300:])
    check("the old shell is gone before the new one starts", "REFUSED" not in qs_log, qs_log[-300:])
    state, _ = update("--channel", "main")
    check("a version that failed to start is not offered again", state.get("result") == "skipped-failed",
          str(state.get("result")))

    # E: started fine this time.
    commit_e = commit("E: good", lambda: (work / "CHANGES-TEST.txt").write_text("e\n"))
    state, _ = update("--channel", "main")
    (root / "confirm").touch()
    (root / "hypr-ok").touch()
    before = (root / "qs.log").read_text().count("qs -c dynoshell")
    state, proc = update("--apply", "--restart", "now")
    check("a shell that Hyprland started is not started twice",
          (root / "qs.log").read_text().count("qs -c dynoshell") == before + 1, (root / "qs.log").read_text()[-300:])
    check("E that started fine stays", (target / "BUILD").read_text().strip() == commit_e and state.get("pending") is False,
          f"{state.get('problem')} {proc.stderr[-300:]}")
    check("Go back keeps at most 3 versions", len(state.get("history", [])) <= 3)

    # From a text console, with no shell and no session: nothing to wait for, so nothing to undo.
    commit_e2 = commit("E2: from a console", lambda: (work / "CHANGES-TEST.txt").write_text("e2\n"))
    update("--channel", "main")
    (root / "running").unlink()
    state, proc = update("--apply", "--restart", "now")
    check("an update from a text console stays and is confirmed at the next login",
          (target / "BUILD").read_text().strip() == commit_e2 and state.get("pending") is True and "next login" in proc.stderr,
          f"{state.get('problem')} {proc.stderr[-200:]}")
    update("--confirm")
    commit_e = commit_e2

    # A rewritten history is refused.
    commit("F: unrelated", lambda: (sh(["git", "reset", "-q", "--soft", commit_a], cwd=work, env=env),
                                    (work / "CHANGES-TEST.txt").write_text("rewritten\n")))
    state, _ = update("--channel", "main")
    check("rewritten history is refused", "rewritten" in state.get("problem", ""), str(state.get("problem")))
    check("still on E", (target / "BUILD").read_text().strip() == commit_e)

    # The daily check skips a metered connection and is not due twice a day.
    (root / "metered").write_text("u 1\n")
    state, _ = update("--auto")
    check("metered: the daily check waits", state.get("result") in ("skipped-metered", "not-due"), str(state.get("result")))
    (root / "metered").unlink()
    state, _ = update("--auto")
    check("checked today: not due again", state.get("result") == "not-due", str(state.get("result")))

    # Stable releases: an archive and its SHA-256.
    release = root / "release"
    release.mkdir()
    # A release bumps the version everywhere its own checks look: the VERSION file, the README's version
    # badge and the version Settings > About says is new.
    old = (work / "VERSION").read_text().strip()
    (work / "VERSION").write_text("9.0.0\n")
    readme = work / "README.md"
    readme.write_text(readme.read_text().replace(f"badge/version-{old}-", "badge/version-9.0.0-"))
    about = work / "components/settings/AboutInfo.js"
    about.write_text(about.read_text().replace(f'WHATS_NEW_VERSION = "{old}"', 'WHATS_NEW_VERSION = "9.0.0"'))
    sh(["git", "add", "-A"], cwd=work, env=env)
    sh(["git", "commit", "-qm", "9.0.0"], cwd=work, env=env)
    # Files git does not hold stay out, even a stray copy of the project with its own .git.
    stray = work / "old-copy"
    stray.mkdir()
    sh(["git", "init", "-q"], cwd=stray, env=env)
    (stray / "shell.qml").write_text("stray\n")
    (work / "stray.txt").write_text("stray\n")
    sh(["bash", "scripts/package.sh", str(release)], cwd=work, env=env)
    archive = release / "dynoshell-9.0.0.tar.xz"
    with tarfile.open(archive) as tar:
        packed = tar.getnames()
    check("package: only files git holds",
          not [n for n in packed if "old-copy" in n or "stray.txt" in n or "/.git/" in n or n.endswith("/.git")],
          str([n for n in packed if "old-copy" in n or "stray" in n or ".git/" in n][:5]))
    check("package: the project is in it", "dynoshell-9.0.0/shell.qml" in packed, str(len(packed)))
    shutil.rmtree(stray)
    (work / "stray.txt").unlink()
    sums = release / "dynoshell-9.0.0.tar.xz.sha256"
    releases = root / "releases.json"

    def publish(sha_file: Path):
        releases.write_text(json.dumps([{
            "tag_name": "v9.0.0", "draft": False, "prerelease": False, "body": "Big release",
            "published_at": "2026-12-21T00:00:00Z",
            "assets": [{"name": archive.name, "browser_download_url": archive.as_uri()},
                       {"name": sums.name, "browser_download_url": sha_file.as_uri()}]},
            {"tag_name": "v0.1.0", "draft": False, "assets": []}]))
    env["DYNOSHELL_UPDATE_TEST_RELEASES"] = releases.as_uri()

    bad = release / "bad.sha256"
    bad.write_text("0" * 64 + f"  {archive.name}\n")
    publish(bad)
    state, _ = update("--channel", "stable")
    check("a wrong SHA-256 is refused", "SHA-256" in state.get("problem", ""), str(state.get("problem")))
    check("nothing ready after a wrong SHA-256", not state.get("prepared"))
    check("matching archive hash", sums.read_text().split()[0] == hashlib.sha256(archive.read_bytes()).hexdigest())
    # R75: what the other channel had ready is gone as soon as this one is looked at, also without an answer.
    commit("G: ready on main", lambda: (sh(["git", "reset", "-q", "--soft", commit_e], cwd=work, env=env),
                                        (work / "CHANGES-TEST.txt").write_text("g\n")))
    state, _ = update("--channel", "main")
    was_ready = bool(state.get("prepared"))
    update("--apply", "--restart", "login")
    env["DYNOSHELL_UPDATE_TEST_RELEASES"] = (release / "no-such-file.json").as_uri()
    state, _ = update("--channel", "stable")
    env["DYNOSHELL_UPDATE_TEST_RELEASES"] = releases.as_uri()
    check("another channel drops what the last one had ready, and its wish for the next login",
          was_ready and state.get("result") == "problem" and not state.get("prepared") and not state.get("available")
          and state.get("installAtLogin") is False, f"{was_ready} {state}")

    publish(sums)
    state, proc = update("--channel", "stable")
    check("a matching release is ready", state.get("result") == "ready" and (state.get("available") or {}).get("version") == "9.0.0",
          f"{state.get('problem')} {proc.stderr[-300:]}")
    check("release notes are kept", (state.get("available") or {}).get("notes") == "Big release")
    state, _ = update("--apply", "--restart", "login")
    check("At next login waits", state.get("installAtLogin") is True and (target / "VERSION").read_text().strip() != "9.0.0")
    state, _ = update("--apply", "--restart", "never")
    check("... and can be taken back", state.get("installAtLogin") is False and bool(state.get("prepared"))
          and (target / "VERSION").read_text().strip() != "9.0.0", str(state))
    update("--apply", "--restart", "login")
    state, _ = update("--rollback", "1", "--no-restart")
    check("Go back forgets the wish for the next login", state.get("installAtLogin") is False, str(state))
    state, _ = update("--rollback", "1", "--no-restart")
    good = releases.read_text()
    releases.write_text("<html>Too many requests</html>")
    state, proc = update("--channel", "stable")
    check("an answer that is no JSON is a problem to show, not a crash",
          state.get("result") == "problem" and state.get("problem", "").startswith("The updater stopped:"), f"{state} {proc.stderr[-300:]}")
    releases.write_text(good)
    state, _ = update("--channel", "stable")
    check("... and the next check clears it", state.get("result") == "ready" and state.get("problem") == "", str(state.get("problem")))
    state, _ = update("--apply", "--no-restart")
    check("the release installs", (target / "VERSION").read_text().strip() == "9.0.0", str(state.get("problem")))

    # Only GitHub over HTTPS (outside test mode).
    sys.dont_write_bytecode = True
    loader = importlib.machinery.SourceFileLoader("dynoshell_update", str(UPDATER))
    spec = importlib.util.spec_from_loader("dynoshell_update", loader)
    module = importlib.util.module_from_spec(spec)
    saved = os.environ.pop("DYNOSHELL_UPDATE_TEST", None)
    try:
        loader.exec_module(module)
    finally:
        if saved is not None:
            os.environ["DYNOSHELL_UPDATE_TEST"] = saved
    for url, ok in (("https://github.com/falaaaaaaafel/dynoshell/releases/download/v1/a.tar.xz", True),
                    ("https://objects.githubusercontent.com/x", True),
                    ("http://github.com/x", False), ("https://example.com/x", False),
                    ("file:///tmp/x", False), ("https://github.com.evil.example/x", False)):
        try:
            module.check_url(url)
            accepted = True
        except module.UpdateError:
            accepted = False
        check(f"download rule for {url}", accepted == ok)
    check("main is fetched from the real repository", module.GIT_URL == "https://github.com/falaaaaaaafel/dynoshell.git")
    check("version order", module.version_key("1.2.10") > module.version_key("1.2.9")
          and module.version_key("1.0.0") > module.version_key("1.0.0-beta.2")
          and module.version_key("1.0.0-beta.10") > module.version_key("1.0.0-beta.2"))


if __name__ == "__main__":
    sys.exit(main())
