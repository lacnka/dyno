#!/bin/sh
# Brings DynoShell's title bars into the running Hyprland (TitleBarManager.qml).
#   titlebars.sh up [again]   builds them when needed and loads them
#   titlebars.sh down         takes the bars away; the plugin stays, and does nothing
#
# `up` says what it is doing, one word per line, and ends with "ready" or with
# "problem <kind> <details>":
#   building, loading, ready
#   problem build <exit code of build.sh>   problem load <what Hyprland said>
#   problem crashed                          problem hyprland
#   problem login (an older plugin that must stay until the session ends)
#
# Nothing is loaded again after a crash that the title bars may have had a part
# in, until a person asks for it (`again`): otherwise a login could crash for ever.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
state=${XDG_STATE_HOME:-$HOME/.local/state}/dynoshell/titlebars
session=${HYPRLAND_INSTANCE_SIGNATURE:-none}
wanted=$(cat "$here/VERSION")
settle=${DYNOSHELL_TITLEBARS_SETTLE:-30}

# One value of a JSON object with one value per line, or a short one.
value() { sed -n 's/.*"'"$1"'": *"\([^"]*\)".*/\1/p' | head -n 1; }

# hyprctl fails when Hyprland is too busy to answer (loading a plugin makes it
# draw everything again): the question is asked again.
ask() {
    tries=0
    until answer=$(hyprctl "$@" 2>/dev/null); do
        tries=$((tries + 1))
        [ $tries -lt 6 ] || return 1
        sleep 1
    done
    printf '%s\n' "$answer"
}
running() { ask dynotitlebars state; }

# DynoShell stops this script when title bars are turned off meanwhile. A shell
# notices only between two commands, so the long ones run beside it.
child=
trap '[ -z "$child" ] || kill "$child" 2>/dev/null; left && rm -f "$state/trying"; exit 1' TERM INT HUP
beside() {
    "$@" &
    child=$!
    wait "$child"
    set -- $?
    child=
    return "$1"
}

# This session ended the ordinary way (a logout): Hyprland takes its lock file
# away first thing, and leaves it when it crashes.
sessions=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr
lock=$sessions/$session/hyprland.lock
[ -e "$lock" ] || lock=
left() { [ -n "$lock" ] && [ ! -e "$lock" ]; }

problem() { echo "problem $*"; exit 1; }

# Hyprland ended soon after the bars were loaded, or its report of a crash has
# them in the list of what was running.
crashed() {
    if [ -f "$state/trying" ] && [ "$(cat "$state/trying")" != "$session" ]; then
        # Logged out and in again within the half minute: that session's folder
        # is still there, and its lock file is not.
        last=$sessions/$(cat "$state/trying")
        [ -d "$last" ] && [ ! -e "$last/hyprland.lock" ] || return 0
        rm -f "$state/trying"
    fi
    [ -f "$state/loaded" ] || return 1
    find "${XDG_CACHE_HOME:-$HOME/.cache}/hyprland" -maxdepth 1 -name 'hyprlandCrashReport*.txt' -newer "$state/loaded" -exec \
        awk '/^Backtrace:/ { on = 1 } /^Log tail:/ { on = 0 } on && /dynoshell\/titlebars\/.*titlebars\.so/ { found = 1 } END { exit !found }' {} \; -print 2>/dev/null | grep -q .
}

build() {
    echo building
    rm -f "$dir/titlebars.so"
    beside nice -n 19 sh "$here/build.sh" "$dir" "$abi" > "$state/build.log" 2>&1
    code=$?
    [ $code -eq 0 ] || problem build $code
}

load() {
    echo loading
    printf '%s\n' "$session" > "$state/trying"
    printf '%s\n' "$session" > "$state/loaded"
    # hyprctl fails when Hyprland did not answer, at a busy login say: that is no
    # refusal, and no reason to build again.
    for _ in 1 2 3; do
        said=$(hyprctl plugin load "$dir/titlebars.so" 2>&1)
        answered=$?
        [ "$(running | value version)" = "$wanted" ] && return 0
        [ $answered -ne 0 ] || break
    done
    rm -f "$state/trying"
    return 1
}

up() {
    mkdir -p "$state" || problem load "cannot write to $state"

    info=$(ask version -j)
    abi=$(printf '%s\n' "$info" | value abiHash)
    [ -n "$abi" ] || abi=$(printf '%s\n' "$info" | value commit)
    [ -n "$abi" ] || problem hyprland

    now=$(running)
    if [ "$(printf '%s\n' "$now" | value version)" = "$wanted" ]; then
        echo ready
        settled
        return
    fi

    if [ "${1:-}" = again ]; then
        rm -f "$state/trying" "$state/loaded"
    elif crashed; then
        problem crashed
    fi

    # Bars of another DynoShell version.
    path=$(printf '%s\n' "$now" | value path)
    # Up to version 4 they could stay on a window that was out of sight (an app
    # in the tray, say) when they were taken out, and Hyprland before 0.57 would
    # crash as soon as that window came back: these stay until the next login.
    if [ -n "$path" ] && [ "$(printf '%s\n' "$now" | value version | tr -dc 0-9)" -lt 5 ] 2> /dev/null; then
        case "$(printf '%s\n' "$info" | value version)" in 0.55*|0.56*) problem login ;; esac
    fi
    # Off first: what the bars still wanted to do is done before their code goes.
    [ -z "$path" ] || { hyprctl dynotitlebars off; hyprctl plugin unload "$path"; } > /dev/null 2>&1

    dir=$state/$(printf '%s' "$abi" | tr -c 'A-Za-z0-9._-' '_')-$wanted
    fresh=no
    [ -s "$dir/titlebars.so" ] || { build; fresh=yes; }
    # A library of Hyprland may have changed without a new number.
    load || { [ $fresh = no ] && build && load; } || problem load "$said"

    echo ready

    # Built for other versions: not needed any more.
    for old in "$state"/*/titlebars.so; do
        [ "$old" = "$dir/titlebars.so" ] || [ ! -f "$old" ] || rm -rf -- "${old%/titlebars.so}"
    done

    settled
}

# Half a minute without a crash: the next start may load them by itself.
settled() {
    [ -f "$state/trying" ] || return 0
    beside sleep "$settle"
    left || [ -n "$(running | value version)" ] || return 0
    rm -f "$state/trying"
}

# Hyprland that still answers has not crashed.
down() {
    [ -z "$(ask dynotitlebars off)" ] || rm -f "$state/trying"
}

case "${1:-}" in
    up) up "${2:-}" ;;
    down) down; exit 0 ;;
    *) echo "usage: titlebars.sh up [again] | down" >&2; exit 2 ;;
esac
