#!/bin/sh
# Apps that draw their own title bar (GNOME and other GTK apps) get their
# buttons where DynoShell's title bars have them, and in the same colours.
#   gtk.sh on <button layout> <css for GTK 3> <css for GTK 4>
#   gtk.sh off
#
# What was there before is kept in DynoShell's state folder and comes back with
# `off`. The colours are in a file of their own; gtk.css only gets one line that
# reads it, so nothing a person or a theme wrote there is changed.
#
# The side is said twice: GNOME's setting, which GTK 3 reads itself and GTK 4
# only through a desktop portal, and settings.ini for GTK 4 without one.
set -u

state=${XDG_STATE_HOME:-$HOME/.local/state}/dynoshell/gtk
config=${XDG_CONFIG_HOME:-$HOME/.config}
schema=org.gnome.desktop.wm.preferences
own=dynoshell-titlebar.css
line="@import url(\"$own\"); /* DynoShell title bars */"

# Written beside it first, so that an app never reads half a file.
put() { printf '%s\n' "$2" > "$1.dynoshell-new" && mv -f "$1.dynoshell-new" "$1"; }

layout() { gsettings get $schema button-layout 2>/dev/null | sed "s/^'//; s/'\$//"; }

buttons_on() {
    now=$(layout) || return 0
    [ -n "$now" ] || return 0
    [ "$now" = "$1" ] && return 0
    # Ours from before (another side was chosen) is not what the person had.
    if [ ! -f "$state/layout" ] || [ "$now" != "$(cat "$state/layout-ours" 2>/dev/null)" ]; then
        put "$state/layout" "$now"
    fi
    put "$state/layout-ours" "$1"
    gsettings set $schema button-layout "$1" 2>/dev/null
}

buttons_off() {
    [ -f "$state/layout" ] || return 0
    # Changed by someone since: then that is what they want.
    if [ "$(layout)" = "$(cat "$state/layout-ours" 2>/dev/null)" ]; then
        gsettings set $schema button-layout "$(cat "$state/layout")" 2>/dev/null
    fi
    rm -f "$state/layout" "$state/layout-ours"
}

key='gtk-decoration-layout'

ini_line() { grep "^[[:space:]]*${key}[[:space:]]*=" "$1" 2>/dev/null | tail -n 1; }
ini_value() { ini_line "$1" | sed 's/^[^=]*=[[:space:]]*//'; }

# Puts this line in the place of the one that is there, or right under
# [Settings]. An empty one takes it out.
ini_put() {
    awk -v key="$key" -v line="$2" '
        $0 ~ "^[[:space:]]*" key "[[:space:]]*=" { if (line != "" && !done) print line; done = 1; next }
        { print }
        END { if (line != "" && !done) exit 3 }' "$1" > "$1.dynoshell-new" \
        || awk -v line="$2" '
            { print }
            !done && /^[[:space:]]*\[Settings\][[:space:]]*$/ { print line; done = 1 }
            END { if (!done) print "[Settings]\n" line }' "$1" > "$1.dynoshell-new" \
        || return 1
    mv -f "$1.dynoshell-new" "$1"
}

ini_on() {
    for gtk in gtk-3.0 gtk-4.0; do
        file=$config/$gtk/settings.ini
        # A link belongs to a tool that keeps the files of the home folder.
        [ -L "$file" ] && continue
        [ "$(ini_value "$file")" = "$1" ] && continue
        mkdir -p "$config/$gtk" 2>/dev/null || continue
        [ -w "$config/$gtk" ] || continue
        if [ ! -e "$file" ]; then
            put "$state/$gtk-ini" "new file"
            put "$file" "[Settings]"
        elif [ ! -f "$state/$gtk-ini" ] || [ "$(ini_value "$file")" != "$(cat "$state/$gtk-ini-ours" 2>/dev/null)" ]; then
            put "$state/$gtk-ini" "was:$(ini_line "$file")"
        fi
        ini_put "$file" "$key=$1"
        put "$state/$gtk-ini-ours" "$1"
    done
}

ini_off() {
    for gtk in gtk-3.0 gtk-4.0; do
        [ -f "$state/$gtk-ini" ] || continue
        file=$config/$gtk/settings.ini
        was=$(cat "$state/$gtk-ini")
        # Changed by someone since: then that is what they want.
        if [ -f "$file" ] && [ ! -L "$file" ] && [ "$(ini_value "$file")" = "$(cat "$state/$gtk-ini-ours" 2>/dev/null)" ]; then
            case $was in was:*) ini_put "$file" "${was#was:}";; *) ini_put "$file" "";; esac
            # Made here, and nothing else was written into it since.
            [ "$was" = "new file" ] && [ "$(cat "$file")" = "[Settings]" ] && rm -f "$file"
        fi
        rm -f "$state/$gtk-ini" "$state/$gtk-ini-ours"
    done
}

colours_on() {
    for gtk in gtk-3.0 gtk-4.0; do
        folder=$config/$gtk
        file=$folder/gtk.css
        mkdir -p "$folder" 2>/dev/null || continue
        [ -w "$folder" ] || continue
        case $gtk in *3.0) put "$folder/$own" "$1";; *) put "$folder/$own" "$2";; esac

        # A link to a theme's file: read that file instead of writing into it.
        if [ -L "$file" ]; then
            link=$(readlink "$file")
            whole=$(readlink -f "$file")
            put "$state/$gtk-link" "$link"
            rm -f "$file"
            put "$file" "$line
@import url(\"file://$whole\");"
        elif [ ! -e "$file" ]; then
            put "$file" "$line"
        elif ! grep -qF "$own" "$file"; then
            # Imports have to come first.
            { printf '%s\n' "$line"; cat "$file"; } > "$file.dynoshell-new" && mv -f "$file.dynoshell-new" "$file"
        fi
    done
}

colours_off() {
    for gtk in gtk-3.0 gtk-4.0; do
        file=$config/$gtk/gtk.css
        if [ -f "$file" ] && [ ! -L "$file" ] && grep -qF "$own" "$file"; then
            if [ -f "$state/$gtk-link" ]; then
                rm -f "$file"
                ln -s "$(cat "$state/$gtk-link")" "$file"
            else
                # `grep` finds nothing when that line was all there was.
                grep -vF "$own" "$file" > "$file.dynoshell-new"
                if [ -s "$file.dynoshell-new" ]; then
                    mv -f "$file.dynoshell-new" "$file"
                else
                    rm -f "$file.dynoshell-new" "$file"
                fi
            fi
        fi
        rm -f "$state/$gtk-link" "$config/$gtk/$own"
    done
}

case "${1:-}" in
    on)
        mkdir -p "$state" || exit 1
        ini_on "${2:?usage: gtk.sh on <button layout> <css> <css>}"
        buttons_on "$2"
        colours_on "${3:-}" "${4:-}"
        ;;
    off)
        [ -d "$state" ] || exit 0
        ini_off
        buttons_off
        colours_off
        rmdir "$state" 2>/dev/null
        ;;
    *)
        echo "usage: gtk.sh on <button layout> <css for GTK 3> <css for GTK 4> | off" >&2
        exit 2
        ;;
esac
exit 0
