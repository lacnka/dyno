#!/usr/bin/env bash
# Reports which external programs DynoShell can use. Detection only: it never
# installs packages or changes system files.
#
# "required" tools stop the shell from launching; every other tool only disables
# the feature listed next to it.
set -u

MISSING_REQUIRED=0

check_command() {
    local name="$1" required="$2" feature="$3"
    if command -v "$name" >/dev/null 2>&1; then
        printf 'FOUND    %-16s %s\n' "$name" "$(command -v "$name")"
    elif [[ "$required" == "required" ]]; then
        printf 'MISSING  %-16s required: %s\n' "$name" "$feature"
        MISSING_REQUIRED=1
    else
        printf 'OPTIONAL %-16s not found: %s\n' "$name" "$feature"
    fi
}

printf 'DynoShell dependency report\n'
printf '=============================\n'

printf '\nCore\n'
check_command qs         required "Quickshell launches the shell"

printf '\nCompositor (Hyprland)\n'
check_command hyprctl    optional "keyboard layout indicator, input device detection"
check_command hyprlock   optional "Control Centre > Lock"
check_command hyprshutdown optional "Control Centre > Log out (disabled until installed)"

printf '\nSystem actions\n'
check_command systemctl  optional "Control Centre > Shut down / Restart, lock screen > Sleep"
check_command getent     optional "full name on the DynoShell lock screen"
check_command systemd-inhibit optional "Control Centre > Caffeine"
check_command lspci      optional "GPU line in System Dashboard"

printf '\nNotifications (Mako)\n'
check_command makoctl    optional "notification list, dismiss and Do Not Disturb"
check_command dbus-monitor optional "live notification updates"

printf '\nClipboard and input\n'
check_command wl-paste   optional "clipboard history capture"
check_command wl-copy    optional "clipboard / screenshot copy"
check_command cliphist   optional "clipboard history in the Input popup"

printf '\nCapture\n'
check_command grim       optional "Control Centre > Screenshot"
check_command wf-recorder optional "Control Centre > Screen recording"
check_command pactl      optional "screen recording with microphone"
check_command pw-play    optional "ringtones and sounds (PipeWire)"
check_command paplay     optional "ringtones and sounds without PipeWire"

printf '\nVolume and brightness\n'
check_command wpctl      optional "Control Centre volume slider (PipeWire/WirePlumber)"
check_command brightnessctl optional "Control Centre brightness slider and brightness keys (built-in panel)"
check_command playerctl  optional "play, pause and track keys (Settings > Keyboard > Shortcuts)"
check_command ddcutil optional "Control Centre brightness slider and brightness keys (external monitors, DDC/CI)"

printf '\nUpdates\n'
check_command python3    optional "Settings > Updates and dynoshell-update"
check_command git        optional "updates from the main branch"

printf '\nOptional integrations\n'
check_command localsend  optional "Control Centre > LocalSend"
check_command qmllint    optional "development only: static QML checks"

printf '\nIcon theme\n'
# shell.qml pins "MacTahoe-blue" for tray/application icons. This is a SYSTEM
# icon theme and is not bundled (OS logos are bundled in assets/os-logos).
theme_found=0
for dir in "${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/share/icons; do
    if [[ -d "$dir/MacTahoe-blue" ]]; then
        printf 'FOUND    %-16s %s\n' "MacTahoe-blue" "$dir/MacTahoe-blue"
        theme_found=1
        break
    fi
done
if [[ "$theme_found" == 0 ]]; then
    printf 'OPTIONAL %-16s not found: system-tray and application icons may not resolve (install it or change the pragma in shell.qml)\n' "MacTahoe-blue"
fi

if command -v qs >/dev/null 2>&1; then
    printf '\nQuickshell version:\n'
    qs --version 2>&1 | head -n 3 || true
fi

printf '\nThis script only detects dependencies. It does not install packages or change system files.\n'
exit "$MISSING_REQUIRED"
