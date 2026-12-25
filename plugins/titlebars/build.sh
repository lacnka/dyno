#!/bin/sh
# Builds the title bars for the Hyprland that is installed here.
#   build.sh <folder for the result> [<abiHash of the Hyprland that runs>]
# Needs g++ (15 or newer reads Hyprland's headers), pkg-config and the headers
# that come with the hyprland package. Exit codes DynoShell tells apart:
#   3 no compiler, 4 no Hyprland headers, or not those of other packages they read,
#   5 a Hyprland version it does not know,
#   6 the headers are of another Hyprland than the one that runs (it was updated).
set -eu

here=$(cd -- "$(dirname -- "$0")" && pwd)
out=${1:?usage: build.sh <folder> [<abiHash>]}
runs=${2:-}
cxx=${CXX:-g++}

for tool in "$cxx" pkg-config; do
    command -v "$tool" >/dev/null 2>&1 || { echo "$tool is missing" >&2; exit 3; }
done
pkg-config --exists hyprland pangocairo libdrm pixman-1 || { echo "the Hyprland headers are missing" >&2; exit 4; }

# Hyprland's own check (PluginAPI.hpp), before a minute of building: the commit
# and the versions of its libraries without the last number.
if [ -n "$runs" ]; then
    # shellcheck disable=SC2046  # the flags are several words
    built=$(printf '%s\n' '#include <hyprland/src/version.h>' \
        '@ GIT_COMMIT_HASH AQUAMARINE_VERSION HYPRUTILS_VERSION HYPRGRAPHICS_VERSION HYPRCURSOR_VERSION HYPRLANG_VERSION' \
        | "$cxx" -x c++ -E -P $(pkg-config --cflags hyprland) - 2>/dev/null | sed -n 's/^@ *//p' | tr -d '"' \
        | awk '{ for (i = 2; i <= NF; i++) sub(/\.[^.]*$/, "", $i); print $1 "_aq_" $2 "_hu_" $3 "_hg_" $4 "_hc_" $5 "_hlg_" $6 }')
    [ -z "$built" ] || [ "$built" = "$runs" ] || { echo "installed: $built, running: $runs" >&2; exit 6; }
fi

version=$(pkg-config --modversion hyprland)
case "$version" in
    0.55*) hypr=55 ;;
    0.56*) hypr=56 ;;
    0.57*) hypr=57 ;;
    *) echo "Hyprland $version is not supported" >&2; exit 5 ;;
esac

mkdir -p "$out"
work=$(mktemp -d "$out/.build.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM

release=$(cat "$here/VERSION")
# -fno-gnu-unique: without it the code stays in Hyprland after it was unloaded.
# shellcheck disable=SC2089  # the quotes around the version are for the compiler
flags="-std=c++26 -O2 -fPIC -fno-gnu-unique -Wall -Wno-narrowing -DDYNO_HYPR=$hypr -DDYNO_VERSION=\"$release\" $(pkg-config --cflags hyprland pangocairo libdrm pixman-1)"

for part in options paint fade titlebars; do
    # shellcheck disable=SC2086,SC2090
    "$cxx" $flags -c "$here/$part.cpp" -o "$work/$part.o" 2> "$work/$part.log" &
done
# `wait` alone always succeeds, so look at what was made.
wait
cat "$work"/*.log >&2
# Hyprland's headers read those of other packages (glslang).
! grep -q 'fatal error: .*: No such file' "$work"/*.log || { echo "a header is missing" >&2; exit 4; }
for part in options paint fade titlebars; do
    [ -s "$work/$part.o" ] || { echo "could not build $part" >&2; exit 1; }
done
# shellcheck disable=SC2046
"$cxx" -shared -o "$work/titlebars.so" "$work/options.o" "$work/paint.o" "$work/fade.o" "$work/titlebars.o" $(pkg-config --libs pangocairo)
mv -f "$work/titlebars.so" "$out/titlebars.so"
echo "$out/titlebars.so"
