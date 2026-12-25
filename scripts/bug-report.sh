#!/usr/bin/env bash
# Writes one text file about this computer and the DynoShell that runs on it,
# to send along with a bug report. usage: bug-report.sh [--quiet] [FILE]
#
# It only reads: nothing is installed, changed or sent. For about fifteen
# seconds it opens each popup of a running DynoShell once, because many
# problems only show in the log then (--quiet leaves that out).
#
# Never in the file: passwords, clipboard, notifications, window titles, the
# contents of your files. Your name, home folder, computer name, networks,
# addresses and serial numbers are replaced by words in <brackets>.
#
# It works without the rest of DynoShell, also as  ... | bash
#
# The lines given to `look` are for the bash that runs them, not for this one.
# shellcheck disable=SC2016
set -u
export LC_ALL=C.UTF-8

CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
SHELL_DIR="$CONFIG/quickshell/dynoshell"

# =================================
# WHAT IS HIDDEN
# =================================

HIDE=()
WITH=()
hide() {    # hide WORD REPLACEMENT; shorter words would hit half the report
    [ "${#1}" -ge 3 ] && { HIDE+=("$1"); WITH+=("$2"); }
}

# hide_each REPLACEMENT COMMAND...: every line that the command answers
hide_each() {
    local word with=$1
    shift
    command -v "$1" >/dev/null 2>&1 || return 0
    while IFS= read -r word; do
        case $word in "Wired connection "*|"--") ;; *) hide "$word" "$with" ;; esac
    done < <(timeout -k 1 6 "$@" 2>/dev/null)
}

what_to_hide() {
    hide "$HOME" "~"
    hide_each "<name>" bash -c 'getent passwd "$(id -u)" | cut -d: -f5 | cut -d, -f1'
    hide_each "<network>" nmcli -e no -g NAME connection show
    hide_each "<network>" nmcli -e no -g SSID device wifi list --rescan no
    hide_each "<bluetooth device>" bash -c 'bluetoothctl devices | cut -d" " -f3-'
    hide_each "<serial>" bash -c 'hyprctl monitors all | sed -n "s/^[[:space:]]*serial: //p"'
    hide_each "<place>" python3 -I -c 'import json, sys
place = json.load(open(sys.argv[1], encoding="utf-8")).get("weatherLocationName", "")
print(place, *place.split(","), sep="\n")' "$CONFIG/dynoshell/settings.json"
    hide "$(id -un 2>/dev/null)" "<user>"
    hide "$(uname -n 2>/dev/null)" "<computer>"
}

private() {
    local line i
    while IFS= read -r line || [ -n "$line" ]; do
        for ((i = 0; i < ${#HIDE[@]}; i++)); do line=${line//"${HIDE[i]}"/"${WITH[i]}"}; done
        printf '%s\n' "$line"
    done | sed -E \
        -e 's/\x1b\[[0-9;]*[A-Za-z]//g' \
        -e 's/([0-9A-Fa-f]{2}[:_-]){5}[0-9A-Fa-f]{2}/<address>/g' \
        -e 's/\b[0-9]{1,3}(\.[0-9]{1,3}){3}\b/<address>/g' \
        -e 's/\b([0-9a-fA-F]{1,4}:){3,7}[0-9a-fA-F]{1,4}\b/<address>/g' \
        -e 's/[A-Za-z0-9._%+-]+@([A-Za-z0-9-]+\.)+[A-Za-z]{2,}/<mail>/g' \
        -e 's/(usb-[A-Za-z0-9_.]+_)[0-9A-Fa-f]{6,}/\1<serial>/g' \
        -e 's/((serial|Serial|SERIAL)[A-Za-z ]*"?[:=] *"?)[^", ]+/\1<serial>/g' \
        -e 's/(password|passwd|psk|token|secret)([=:] *)[^ ]+/\1\2<hidden>/Ig' \
        | cut -c1-400
}

# =================================
# HOW IT IS WRITTEN
# =================================

part() { printf '\n## %s\n' "$1"; }

# show [-n LINES] COMMAND...: the command, its answer and, when it failed, how.
show() {
    local lines=60 text status
    if [ "$1" = -n ]; then lines=$2; shift 2; fi
    printf '\n$ %s\n' "$*"
    if ! command -v "$1" >/dev/null 2>&1; then echo "(not installed)"; return; fi
    text=$(timeout -k 1 8 "$@" 2>&1 </dev/null)
    status=$?
    head -n "$lines" <<<"$text"
    [ "$status" = 0 ] || echo "(exit $status)"
}

# The same for a line of shell.
look() {
    local lines=60
    if [ "$1" = -n ]; then lines=$2; shift 2; fi
    printf '\n$ %s\n' "$1"
    timeout -k 1 8 bash -c "$1" 2>&1 </dev/null | head -n "$lines"
}

ipc() { timeout -k 1 4 qs -c dynoshell ipc call "$@" 2>&1 </dev/null; }

log() {
    printf '\n$ qs log -c dynoshell (%s)\n' "$1"
    timeout -k 1 8 qs log -c dynoshell -t "$2" 2>&1 </dev/null
}

# =================================
# THE REPORT
# =================================

system() {
    part "System"
    look '. /etc/os-release; echo "$PRETTY_NAME"; uname -srm; nproc; free -m | sed -n 2p; uptime'
    look 'lspci 2>/dev/null | grep -iE "vga|3d|display"; cat /sys/class/drm/card*/device/uevent 2>/dev/null | grep DRIVER'
    look 'for v in LANG LC_TIME LC_NUMERIC XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP DESKTOP_SESSION WAYLAND_DISPLAY QT_QPA_PLATFORM QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE QT_WAYLAND_DISABLE_WINDOWDECORATION QT_SCALE_FACTOR QT_AUTO_SCREEN_SCALE_FACTOR QSG_RHI_BACKEND QSG_RENDER_LOOP GTK_IM_MODULE QT_IM_MODULE XMODIFIERS LIBVA_DRIVER_NAME GBM_BACKEND __GLX_VENDOR_LIBRARY_NAME HYPRLAND_CONFIG; do printf "%s=%s\n" "$v" "${!v-(unset)}"; done; [ -n "${HYPRLAND_INSTANCE_SIGNATURE-}" ] && echo "inside Hyprland"'
    if command -v pacman >/dev/null 2>&1; then
        look 'for p in quickshell quickshell-git hyprland hyprland-git hyprshutdown hyprlock hypridle uwsm qt6-base qt6-declarative qt6-wayland qt6-5compat mesa nvidia-utils pipewire wireplumber mako cliphist wl-clipboard grim slurp wf-recorder brightnessctl ddcutil playerctl networkmanager bluez upower power-profiles-daemon tuned-ppd fcitx5 xdg-desktop-portal xdg-desktop-portal-hyprland hyprsunset; do pacman -Q "$p" 2>/dev/null; done'
    fi
    look 'ps -eo pid,ppid,etimes,pcpu,rss,comm --sort=pid | grep -E "COMMAND|qs$|quickshell|Hyprland|hypr|uwsm|mako|dunst|swaync|waybar|eww|ags|swww|awww|fcitx|ibus|wl-paste|cliphist|pactl|dbus-monitor|udevadm|playerctl|nm-applet|blueman|polkit|portal|wireplumber|pipewire"'
    look 'systemctl --user --failed --no-legend --no-pager'
}

dynoshell() {
    part "DynoShell"
    look "cat '$SHELL_DIR/VERSION'; readlink -f '$SHELL_DIR'; ls -la '$CONFIG/dynoshell' '$CONFIG/quickshell' 2>/dev/null"
    show -n 12 qs --version
    show qs list --all
    show -n 60 qs -c dynoshell ipc show
    [ -f "$SHELL_DIR/scripts/dynoshell-update" ] && show -n 40 python3 -I "$SHELL_DIR/scripts/dynoshell-update" --status
    [ -f "$SHELL_DIR/scripts/hyprland-config.sh" ] && show -n 40 sh "$SHELL_DIR/scripts/hyprland-config.sh" status
    [ -f "$SHELL_DIR/scripts/check-dependencies.sh" ] && look -n 90 "bash '$SHELL_DIR/scripts/check-dependencies.sh' | grep -v '^FOUND'"
    settings
}

# Numbers and switches as they are; of a text only its length, unless it is a
# plain word or a colour. Lists (reminders, rules, profiles) only by their size.
settings() {
    printf '\nSettings that are not the default:\n'
    command -v python3 >/dev/null 2>&1 || { echo "(python3 is not installed)"; return; }
    timeout -k 1 8 python3 -I - "$CONFIG/dynoshell/settings.json" "$SHELL_DIR/components/data/ConfigSchema.js" <<'PYTHON' 2>&1
import json, re, sys
try:
    settings = json.load(open(sys.argv[1], encoding="utf-8"))
except (OSError, ValueError) as problem:
    sys.exit(f"(not readable: {type(problem).__name__})")
defaults = {}
try:
    schema = open(sys.argv[2], encoding="utf-8").read()
    for key, value in re.findall(r'\{ k: "(\w+)", t: "\w+", d: ("(?:[^"\\]|\\.)*"|[-\w.]+)', schema):
        defaults[key] = json.loads(value)
except (OSError, ValueError):
    pass
for key, value in sorted(settings.items()):
    if key in defaults and defaults[key] == value:
        continue
    if isinstance(value, (bool, int, float)):
        shown = json.dumps(value)
    elif not isinstance(value, str):
        shown = f"({type(value).__name__})"
    elif key.endswith("Json"):
        try:
            shown = f"(list of {len(json.loads(value or '[]'))})"
        except (ValueError, TypeError):
            shown = "(not valid JSON)"
    elif re.fullmatch(r"#[0-9A-Fa-f]{6}|[a-z][a-z0-9-]{0,24}|", value) and not re.search("(?i)name|location|path|folder|user|city|country|app$|font", key):
        shown = json.dumps(value)
    else:
        shown = f"(text of {len(value)} characters)"
    print(f"{key} = {shown}" + ("" if key in defaults or not defaults else "   (unknown to this version)"))
PYTHON
}

hyprland() {
    part "Hyprland"
    show -n 8 hyprctl version
    show -n 30 hyprctl configerrors
    show -n 120 hyprctl monitors all
    show -n 20 hyprctl plugin list
    look -n 60 'hyprctl layers | grep -E "Monitor|Layer level|namespace" | sed -E "s/pid: [0-9]+//"'
    look -n 60 'hyprctl devices | grep -vE "^\s*$"'
    look 'hyprctl binds | grep -c "^bind"; hyprctl -j clients | grep -c "\"address\""'
    look 'for o in general:layout general:gaps_in general:border_size decoration:rounding decoration:blur:enabled animations:enabled input:kb_layout input:kb_variant input:kb_options input:follow_mouse misc:vrr misc:focus_on_activate; do printf "%s " "$o"; hyprctl getoption "$o" | tr "\n" " "; echo; done'
    look "ls -la '$CONFIG/hypr' | tail -n +2; grep -c . '$CONFIG'/hypr/hyprland.* 2>/dev/null; grep -n -i 'dynoshell\|quickshell' '$CONFIG'/hypr/hyprland.* 2>/dev/null"
}

services() {
    part "Notifications, clipboard"
    look 'busctl --user --no-pager status org.freedesktop.Notifications | grep -E "^(PID|Comm|Exe)"'
    show makoctl mode
    look '{ makoctl list -j || makoctl list; } 2>/dev/null | head -c 100000 | grep -o "\"[a-z_-]*\":" | sort | uniq -c'
    look "ls -la '$CONFIG/mako' 2>/dev/null; grep -c . '$CONFIG/mako/config' 2>/dev/null; grep -n '^\[' '$CONFIG/mako/config' 2>/dev/null"
    look 'cliphist version 2>&1 | head -3; cliphist list 2>/dev/null | wc -l'

    part "Sound"
    look 'pactl info | grep -E "^(Server Name|Server Version|Default)"'
    look 'pactl list short sinks; echo; pactl list short sources; echo; pactl list short source-outputs; echo; pactl list short sink-inputs'
    look -n 90 'pactl list cards | grep -E "^Card|Name:|Active Profile|sinks: |\(type: "'
    show wpctl get-volume @DEFAULT_AUDIO_SINK@
    show wpctl get-volume @DEFAULT_AUDIO_SOURCE@

    part "Screen, power, network"
    look 'brightnessctl -m -l 2>&1'
    look 'ddcutil --version 2>&1 | head -1; timeout 7 ddcutil detect --brief 2>&1 | grep -viE "serial"'
    look 'for d in /sys/class/power_supply/*; do [ -e "$d" ] || continue; printf "%s:" "${d##*/}"; for f in type scope online status capacity; do [ -r "$d/$f" ] && printf " %s=%s" "$f" "$(cat "$d/$f")"; done; echo; done'
    show powerprofilesctl list
    look 'loginctl show-session "${XDG_SESSION_ID:-$(loginctl show-user "$(id -u)" -p Display --value)}" -p Type -p Class -p State -p LockedHint -p IdleHint -p Service -p Seat'
    look 'nmcli --version; nmcli -t general status; nmcli -t -f TYPE,STATE device; nmcli radio'
    look 'bluetoothctl show 2>/dev/null | grep -E "Powered|Discoverable|Pairable"; rfkill 2>/dev/null'
    look 'fc-match sans-serif; fc-match Inter; fc-match monospace; fc-match emoji; fc-list | wc -l'
}

problems() {
    part "Crashes and warnings"
    look 'coredumpctl --no-pager --no-legend list 2>/dev/null | grep -iE "quickshell|/qs|hyprland|mako|pipewire" | tail -n 12'
    look "ls -la '$CACHE/hyprland' 2>/dev/null | tail -n 12; ls -la '$CACHE/quickshell' '$CACHE/quickshell/crashes' 2>/dev/null | tail -n 14"
    look -n 100 'journalctl --user -b -p warning --no-pager -o short-monotonic 2>/dev/null | grep -iE "quickshell|\bqs\[|mako|hypr|portal|pipewire|wireplumber|uwsm" | tail -n 100'
}

# Each popup once, as a person would open it.
tour() {
    local popup
    part "Each popup opened once"
    if ! ipc lock isLocked >/dev/null; then echo "(DynoShell does not answer)"; return; fi
    if [ "$(ipc lock isLocked)" = true ]; then echo "(the screen is locked)"; return; fi
    ipc island close
    for popup in dashboard spotlight calendar weather power input control-centre notifications; do
        echo "-- $popup"
        ipc island toggle "$popup"
        sleep 1.4
        ipc island toggle "$popup"
        sleep 0.3
    done
    ipc island close
    timeout 3 ps -o pid,etimes,pcpu,rss,comm -C qs,quickshell,.quickshell-wrapped 2>/dev/null
}

report() {
    printf 'DynoShell report\n'
    system
    dynoshell
    hyprland
    services
    problems
    if command -v qs >/dev/null 2>&1; then
        part "DynoShell's log"
        [ "$TOUR" = 1 ] && tour
        log "the newest lines" 500
    fi
    printf '\n## End\n'
}

main() {
    local argument out="$HOME/dynoshell-report.txt"
    TOUR=1
    for argument in "$@"; do
        case $argument in
            --quiet) TOUR=0 ;;
            -h|--help) sed -n '2,14s/^# \{0,1\}//p' "$0"; return 0 ;;
            -*) echo "unknown option: $argument" >&2; return 2 ;;
            *) out=$argument ;;
        esac
    done

    echo "Reading (up to a minute)..." >&2
    [ "$TOUR" = 1 ] && echo "The popups open and close by themselves. Please do not click until it is done." >&2
    what_to_hide
    umask 077
    if ! report | private > "$out"; then
        echo "The report could not be written to $out" >&2
        return 1
    fi
    echo "Done. The report is in $out" >&2
    echo "Read it if you like, then send that file." >&2
}

# (Not from the pipe: a program that reads its input would swallow the rest of
# this script when it is run as  ... | bash)
main "$@" </dev/null
