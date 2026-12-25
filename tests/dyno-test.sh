#!/usr/bin/env bash
# `dyno`, run in a temporary home with fake programs: what it starts, which keys
# it takes, and that it leaves ~/.config/hypr alone. With a real Hyprland on the
# PATH (HYPRLAND_BIN) its config is also checked by that one.
set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf -- "$WORK"' EXIT
FAILED=0
CASES=0

check() { # check <label> <command...>
    local label=$1
    shift
    CASES=$((CASES + 1))
    if ! "$@" >/dev/null 2>&1; then echo "FAIL: $label"; FAILED=1; fi
}
# shellcheck disable=SC2317  # called by check
no() { ! "$@"; }

mkdir -p "$WORK/bin" "$WORK/home/.config/hypr" "$WORK/run"
LOG="$WORK/log"

fake() { cat > "$WORK/bin/$1"; chmod +x "$WORK/bin/$1"; }
fake qs <<'SH'
#!/bin/sh
echo "qs $*" >> "$LOG"
SH
fake start-hyprland <<'SH'
#!/bin/sh
echo "start-hyprland $*" >> "$LOG"
SH
fake Hyprland <<'SH'
#!/bin/sh
echo "Hyprland ${VERSION:-0.57.2} built from branch"
SH
fake hyprctl <<'SH'
#!/bin/sh
echo "hyprctl $*" >> "$LOG"
case $1 in
    version) echo "Hyprland 0.57.2" ;;
    eval) if [ "$KIND" = lua ]; then echo ok; else echo "eval is only supported with the lua config manager"; fi ;;
    binds) printf 'bind\n\tmodmask: 64\n\tsubmap: \n\tkey: SPACE\n\tdispatcher: exec\n\nbind\n\tmodmask: 65\n\tkey: C\n\nbind\n\tmodmask: 64\n\tkey: D\n\tdescription: DynoShell: dashboard\n' ;;
    keyword) echo ok ;;
esac
SH

run() { # run <VAR=value...> -- <dyno arguments...>
    local vars=()
    while [[ $1 != -- ]]; do vars+=("$1"); shift; done
    shift
    : > "$LOG"
    env -i PATH="$WORK/bin:/usr/bin:/bin" HOME="$WORK/home" LOG="$LOG" XDG_RUNTIME_DIR="$WORK/run" "${vars[@]}" \
        bash "$ROOT/dyno" "$@" > "$WORK/out" 2>&1
}

CONF="$WORK/home/.config/hypr/hyprland.conf"
printf 'input {\n    kb_layout = de\n}\nmonitor = DP-1, 2560x1440@144, 0x0, 1\n' > "$CONF"
cp "$CONF" "$WORK/before"
SESSION="$WORK/home/.local/state/dynoshell/session.lua"

# A text console: Hyprland starts with the config that comes along.
run A=1 -- ; code=$?
check "session: ends well" test "$code" = 0
check "session: Hyprland gets the config" grep -qxF "start-hyprland -- --config $SESSION" "$LOG"
check "session: starts this folder" grep -qF "qs -p \\\"$ROOT\\\" --no-duplicate" "$SESSION"
check "session: the config from before is read" grep -q 'kb_layout = de' "$WORK/home/.local/state/dynoshell/hyprland-config/old"
check "session: hyprland.conf is as it was" cmp "$CONF" "$WORK/before"
check "session: no hyprland.lua was written" no test -e "$WORK/home/.config/hypr/hyprland.lua"

# DynoShell has copied it; the next start does not bring it back.
rm "$WORK/home/.local/state/dynoshell/hyprland-config/old"
run A=1 --
check "session: read only once" no test -e "$WORK/home/.local/state/dynoshell/hyprland-config/old"

if [[ -n "${HYPRLAND_BIN:-}" ]]; then
    env -i PATH=/usr/bin:/bin HOME="$WORK/home" XDG_RUNTIME_DIR="$WORK/run" "$HYPRLAND_BIN" --i-am-really-stupid \
        --verify-config --config "$SESSION" > "$WORK/verify" 2>&1
    check "session: the real Hyprland accepts it" grep -q 'config ok' "$WORK/verify"
fi

# That Hyprland knows its config as DynoShell's own, and there is nothing to go back to.
mkdir -p "$WORK/run/hypr/sig" "$WORK/proc/42"
echo 42 > "$WORK/run/hypr/sig/hyprland.lock"
printf 'Hyprland\0--config\0%s\0' "$SESSION" > "$WORK/proc/42/cmdline"
: > "$WORK/proc/42/environ"
config() {
    env -i PATH="$WORK/bin:/usr/bin:/bin" HOME="$WORK/home" LOG="$LOG" XDG_RUNTIME_DIR="$WORK/run" KIND=lua \
        HYPRLAND_INSTANCE_SIGNATURE=sig DYNOSHELL_PROC="$WORK/proc" sh "$ROOT/scripts/hyprland-config.sh" "$@"
}
config status > "$WORK/status"
check "in the session: own" grep -qx 'own=yes' "$WORK/status"
check "in the session: not a foreign config" grep -qx 'explicit=' "$WORK/status"
check "in the session: loaded" grep -qx 'loaded=yes' "$WORK/status"
check "in the session: nothing to put back" no config back
check "in the session: the file stays" test -f "$SESSION"

# Beside a hyprland.conf: the shell and the free keys.
run KIND=conf HYPRLAND_INSTANCE_SIGNATURE=sig --
check "conf: the shell starts" grep -qxF "qs -p $ROOT --no-duplicate --daemonize" "$LOG"
check "conf: a taken key stays" no grep -q 'keyword bindd SUPER, space' "$LOG"
check "conf: and that is said" grep -q 'SUPER + space is used' "$WORK/out"
check "conf: its own key from before is no news" no grep -Eq 'dashboard' "$LOG" "$WORK/out"
check "conf: the same key with Shift does not count" grep -qF "keyword bindd SUPER, C, DynoShell: control-centre, exec, qs -p '$ROOT' ipc call island toggle control-centre" "$LOG"

# Beside a Lua config DynoShell hands its shortcuts over by itself.
run KIND=lua HYPRLAND_INSTANCE_SIGNATURE=sig --
check "lua: no keys from here" no grep -q 'keyword' "$LOG"

# What it says no to.
check "another desktop" no run WAYLAND_DISPLAY=wayland-0 --
check "another desktop: why" grep -q 'Hyprland only' "$WORK/out"
check "too old" no run VERSION=0.54.3 --
check "too old: why" grep -q '0.54.3' "$WORK/out"
rm "$WORK/bin/qs"
check "no Quickshell" no run A=1 --
check "no Quickshell: why" grep -q 'Not installed: qs' "$WORK/out"
check "unknown word" no run A=1 -- dance

if [[ $FAILED == 0 ]]; then echo "dyno tests passed ($CASES cases)."; fi
exit "$FAILED"
