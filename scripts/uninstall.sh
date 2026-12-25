#!/usr/bin/env bash
# Moves the installed shell to a backup. Nothing is deleted; the message at the
# end lists what this script deliberately leaves behind.
#
#   scripts/uninstall.sh          asks first
#   scripts/uninstall.sh --yes    does not ask
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET="$CONFIG_HOME/quickshell/dynoshell"
USER_CONFIG="$CONFIG_HOME/dynoshell"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/dynoshell/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$BACKUP_ROOT/dynoshell-uninstalled-$STAMP-$$"

case "${1:-}" in
    ""|--yes|-y) ;;
    -h|--help) sed -n '2,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
esac

if [[ ! -e "$TARGET" ]]; then
    echo "DynoShell is not installed at $TARGET; nothing to do."
    exit 0
fi

if [[ "${1:-}" != "--yes" && "${1:-}" != "-y" ]]; then
    printf 'Move %s to a backup? Your settings are kept. [y/N] ' "$TARGET"
    read -r answer || answer=""
    case "$answer" in
        y|Y|yes|YES) ;;
        *) echo "Cancelled."; exit 0 ;;
    esac
fi

# The title bars go from the open windows, and GTK apps get back the buttons and
# colours they had. Without these files nothing could do that afterwards.
if [[ -d "$STATE_HOME/dynoshell/titlebars" || -d "$STATE_HOME/dynoshell/gtk" ]]; then
    sh "$TARGET/plugins/titlebars/titlebars.sh" down || true
    sh "$TARGET/plugins/titlebars/gtk.sh" off || true
fi

# Hyprland gets the config from before back, or it would load one that starts a
# shell that is gone.
if [[ -f "$TARGET/scripts/hyprland-config.sh" ]]; then
    CONFIG_ANSWER="$(sh "$TARGET/scripts/hyprland-config.sh" back 2>&1 || true)"
    case "$CONFIG_ANSWER" in
        back)
            if [[ -e "$CONFIG_HOME/hypr/hyprland.lua" || -e "$CONFIG_HOME/hypr/hyprland.conf" ]]; then
                echo "Hyprland loads your config from before again."
            else
                echo "Hyprland no longer loads DynoShell's config. There was none before it."
            fi ;;
        "not ours"|"left alone") ;;
        *) echo "Your Hyprland config from before could not be put back: $CONFIG_ANSWER" >&2
           echo "Hyprland keeps DynoShell's config. It works without DynoShell; the backups are in $BACKUP_ROOT." >&2 ;;
    esac
fi

# The updater's command would point at nothing.
UPDATER_LINK="$HOME/.local/bin/dynoshell-update"
if [[ -L "$UPDATER_LINK" && "$(readlink -- "$UPDATER_LINK")" == "$TARGET/scripts/dynoshell-update" ]]; then
    rm -f -- "$UPDATER_LINK"
fi

mkdir -p "$BACKUP_ROOT"
mv -- "$TARGET" "$BACKUP"

echo "DynoShell moved to: $BACKUP"
echo
echo "Left in place on purpose (remove them by hand if you want them gone):"
echo "  - $USER_CONFIG   settings.json, profiles and the Lua files for Hyprland (custom.lua is yours)"
echo "  - the line that loads autostart.lua in $CONFIG_HOME/hypr/hyprland.lua (if you added it)"
echo "    Remove it, or Hyprland keeps trying to start DynoShell."
echo "  - the [mode=dynoshell] and [mode=do-not-disturb] sections in $CONFIG_HOME/mako/config"
echo "    They only hide Mako's banners while those modes are active; harmless without DynoShell."
echo "    If banners are missing right now, run:  makoctl mode -r dynoshell"
echo "  - the clipboard history that cliphist stored (cliphist wipe deletes it)"
echo "  - earlier install backups in $BACKUP_ROOT"
[[ ! -d "$STATE_HOME/dynoshell/titlebars" ]] || echo "  - the Hyprland plugin that was built here (title bars, faded colours) in $STATE_HOME/dynoshell/titlebars"
echo "Shortcuts already bound in the running Hyprland last until it is reloaded or restarted."
