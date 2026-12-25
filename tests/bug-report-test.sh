#!/usr/bin/env bash
# scripts/bug-report.sh against a made-up computer full of private words: none
# of them may be in the report, what a bug hunt needs must be, and nothing but
# the report may be written.
#
#   tests/bug-report-test.sh
set -u

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf -- "$WORK"' EXIT

FAILED=0
CHECKS=0
check() { # check <description> <command...>
    local description=$1
    shift
    CHECKS=$((CHECKS + 1))
    if ! "$@" >/dev/null 2>&1; then
        echo "FAIL: $description"
        FAILED=$((FAILED + 1))
    fi
}
has() { grep -qF -- "$2" "$1"; }
lacks() { ! grep -qiF -- "$2" "$1"; }

HOME_DIR="$WORK/home/zebulonq"
BIN="$WORK/bin"
SHELL_DIR="$HOME_DIR/.config/quickshell/dynoshell"
mkdir -p "$HOME_DIR/.config/dynoshell" "$HOME_DIR/.config/hypr" "$HOME_DIR/.cache" "$SHELL_DIR/components/data" "$BIN"
cp "$ROOT/VERSION" "$SHELL_DIR/"
cp "$ROOT/components/data/ConfigSchema.js" "$SHELL_DIR/components/data/"

cat > "$HOME_DIR/.config/dynoshell/settings.json" <<'JSON'
{ "shadowBlur": 31, "appearanceMode": "light", "soundVolume": 70,
  "weatherLocationName": "Quagmireton, Freedonia", "wallpaperPath": "/home/zebulonq/Pictures/holiday.jpg",
  "terminalApp": "secretterm", "remindersJson": "[{\"text\":\"dentist\"},{\"text\":\"birthday\"}]",
  "accentThemeId": "ocean", "somethingOld": true }
JSON
printf 'exec-once = dynoshell\nmonitor = private-line\n' > "$HOME_DIR/.config/hypr/hyprland.lua"

fake() { # fake <name> : its lines come from stdin
    { echo '#!/bin/bash'; cat; } > "$BIN/$1"
    chmod +x "$BIN/$1"
}
fake id <<'SH'
case "$*" in *-un*) echo zebulonq ;; *) echo 4242 ;; esac
SH
fake getent <<'SH'
echo 'zebulonq:x:4242:4242:Zebulon Quux,,,:/home/zebulonq:/bin/fish'
SH
fake uname <<'SH'
case "$*" in -n) echo quuxbox ;; *) echo 'Linux 6.18-cachyos x86_64' ;; esac
SH
fake nmcli <<'SH'
cat >/dev/null     # reads its input, as bluetoothctl does
case "$*" in
    *NAME*) printf 'lo\nWired connection 1\nQuux Home: 5G\n' ;;
    *SSID*) printf 'Neighbour Net\n\n' ;;
    *) echo 'connected to Neighbour Net and Quux Home: 5G' ;;
esac
SH
fake bluetoothctl <<'SH'
cat >/dev/null
case "$*" in devices) echo 'Device AA:BB:CC:DD:EE:FF Zebbies Earbuds' ;; *) echo 'Powered: yes' ;; esac
SH
fake hyprctl <<'SH'
case "$*" in
    "monitors all") printf 'Monitor DP-1 (ID 0):\n\tdescription: Dell Inc. U2720Q 7XK9PQ2\n\tserial: 7XK9PQ2\n\tavailableModes: 3840x2160@59.94Hz\n\tscale: 1.25\n' ;;
    devices) printf 'Keyboard at 55:\n\tat-translated-set-2-keyboard\n' ;;
    configerrors) echo 'no errors' ;;
esac
SH
fake pactl <<'SH'
echo '51 bluez_output.AA_BB_CC_DD_EE_FF.1 PipeWire'
echo '52 alsa_input.usb-Logitech_G733_Headset_0123456789AB-00.mono PipeWire'
SH
fake cliphist <<'SH'
[ "$1" = list ] && printf '1\tclipboard-secret\n2\tother\n'
SH
fake makoctl <<'SH'
[ "$1" = list ] && echo '[{"app_name": "Chat", "summary": "message-secret", "body": "hello"}]'
SH
fake qs <<SH
echo "\$*" >> "$WORK/qs.log"
case "\$*" in
    *isLocked*) cat "$WORK/locked" ;;
    log*) echo 'WARN scene: TypeError at /home/zebulonq/.config/quickshell/dynoshell/shell.qml'
          echo 'mail zeb@quux.example from 192.168.178.23 and fe80:1:2:3:4:5:6:7, password=hunter2' ;;
    --version) echo 'quickshell 0.3.0' ;;
esac
SH
sed -i "s#/home/zebulonq#$HOME_DIR#g" "$BIN/getent" "$BIN/qs" "$HOME_DIR/.config/dynoshell/settings.json"
fake sleep </dev/null
echo false > "$WORK/locked"

run() { # run <output> <args...> : from a pipe, as people run it
    local out=$1
    shift
    env -i HOME="$HOME_DIR" PATH="$BIN:/usr/bin:/bin" SHELL_LEVEL=1 bash -s -- "$@" \
        < "$ROOT/scripts/bug-report.sh" > "$out" 2>&1
}

before=$(cd "$HOME_DIR" && find . -type f -exec sha256sum {} + | sort)
check "it runs from a pipe" run "$WORK/said"
REPORT="$HOME_DIR/dynoshell-report.txt"
check "the report is written" test -s "$REPORT"
check "the report has its end" has "$REPORT" "## End"
check "it is for its owner only" test "$(stat -c %a "$REPORT")" = 600
check "it says where the file is" has "$WORK/said" "$REPORT"
after=$(cd "$HOME_DIR" && find . -type f ! -name dynoshell-report.txt -exec sha256sum {} + | sort)
check "no other file is touched" test "$before" = "$after"

for word in zebulon quux "Neighbour Net" "Home: 5G" Earbuds 7XK9PQ2 AA:BB:CC AA_BB_CC 0123456789AB 192.168.178 fe80: zeb@ \
    Quagmireton Freedonia holiday.jpg secretterm dentist birthday clipboard-secret message-secret hunter2 private-line; do
    check "private: $word is not in the report" lacks "$REPORT" "$word"
done

check "a setting that was changed" has "$REPORT" 'shadowBlur = 31'
check "a choice that was changed" has "$REPORT" 'appearanceMode = "light"'
check "a list by its size" has "$REPORT" 'remindersJson = (list of 2)'
check "a text by its length" has "$REPORT" 'terminalApp = (text of 10 characters)'
check "a setting this version does not know" has "$REPORT" 'somethingOld = true   (unknown to this version)'
check "no setting that is the default" lacks "$REPORT" 'soundVolume'
check "the screen" has "$REPORT" 'Dell Inc. U2720Q <serial>'
check "the modes of the screen (no mail address)" has "$REPORT" '3840x2160@59.94Hz'
check "the sound devices" has "$REPORT" 'usb-Logitech_G733_Headset_<serial>-00'
check "the log" has "$REPORT" 'TypeError at ~/.config/quickshell/dynoshell/shell.qml'
check "a tool that is missing" has "$REPORT" '(not installed)'
check "the clipboard as a number" grep -qxE '2' "$REPORT"
for popup in dashboard spotlight calendar weather power input control-centre notifications; do
    check "popup $popup opens and closes" test "$(grep -cx -- "-c dynoshell ipc call island toggle $popup" "$WORK/qs.log")" = 2
done

: > "$WORK/qs.log"
check "--quiet with a file name" run "$WORK/said" --quiet "$WORK/other.txt"
check "the named file" has "$WORK/other.txt" "## End"
check "--quiet opens no popup" lacks "$WORK/qs.log" "toggle"

: > "$WORK/qs.log"
echo true > "$WORK/locked"
check "a locked screen" run "$WORK/said" "$WORK/other.txt"
check "a locked screen is left alone" lacks "$WORK/qs.log" "toggle"

run "$WORK/said" "$WORK/nowhere/at/all.txt"
check "a file that cannot be written is said" has "$WORK/said" "could not be written"
run "$WORK/said" --nonsense
check "an unknown option is said" has "$WORK/said" "unknown option"

echo "bug-report-test: $((CHECKS - FAILED))/$CHECKS checks passed"
[ "$FAILED" -eq 0 ]
