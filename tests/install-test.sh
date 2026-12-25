#!/usr/bin/env bash
# Installer sandbox test: install, upgrade, Mako/Hyprland edits and uninstall run
# against a temporary HOME with fake `qs` and `makoctl`. Nothing outside the
# temporary directory is read or written.
#
#   tests/install-test.sh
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
absent() { [[ ! -e "$1" ]]; }
contains() { grep -qF -- "$2" "$1"; }
lacks() { ! grep -qF -- "$2" "$1"; }
count_of() { grep -cF -- "$2" "$1" | grep -qx "$3"; }

new_home() { # new_home <name> : prints the HOME path
    local home="$WORK/$1/home"
    mkdir -p "$home" "$WORK/$1/bin"
    printf '#!/bin/sh\nexit 0\n' > "$WORK/$1/bin/qs"
    printf '#!/bin/sh\necho "$@" >> "%s/makoctl.log"\n' "$WORK/$1" > "$WORK/$1/bin/makoctl"
    chmod +x "$WORK/$1/bin/qs" "$WORK/$1/bin/makoctl"
    echo "$home"
}

# run_script <name> <script> <args...> : runs with the sandbox HOME, no terminal
run_script() {
    local name=$1 script=$2
    shift 2
    env -i HOME="$WORK/$name/home" PATH="$WORK/$name/bin:/usr/bin:/bin" LANG=C \
        bash "$ROOT/scripts/$script" "$@" </dev/null
}

# ---- fresh install, nothing asked for -------------------------------------
H=$(new_home fresh)
out=$(run_script fresh install.sh --yes --no-color 2>&1); status=$?
check "fresh install succeeds" test "$status" -eq 0
check "shell.qml installed" test -f "$H/.config/quickshell/dynoshell/shell.qml"
check "VERSION installed" test -f "$H/.config/quickshell/dynoshell/VERSION"
check "tests are not installed" absent "$H/.config/quickshell/dynoshell/tests"
check "run-tests.sh is not installed" absent "$H/.config/quickshell/dynoshell/scripts/run-tests.sh"
check "validator is not installed" absent "$H/.config/quickshell/dynoshell/scripts/validate-static.py"
check "the tools that make the icons and sounds are not installed (R75)" test -z "$(find "$H/.config/quickshell/dynoshell/scripts" -name '*.py' -o -name 'icon*' -o -name 'build-*')"
check "the scripts a person or the shell runs are installed" test -x "$H/.config/quickshell/dynoshell/scripts/bug-report.sh" -a -x "$H/.config/quickshell/dynoshell/scripts/dynoshell-update" -a -f "$H/.config/quickshell/dynoshell/scripts/hyprland-config.sh"
check "no .git in the install" absent "$H/.config/quickshell/dynoshell/.git"
check "uninstall script is installed" test -f "$H/.config/quickshell/dynoshell/scripts/uninstall.sh"
check "no autostart without being asked" absent "$H/.config/dynoshell/autostart.lua"
check "no mako config without being asked" absent "$H/.config/mako/config"
check "no hypr directory touched" absent "$H/.config/hypr"
check "output names the start command" grep -q 'qs -c dynoshell' <<<"$out"

# ---- dry run changes nothing ----------------------------------------------
H=$(new_home dry)
run_script dry install.sh --dry-run --autostart --mako --no-color >/dev/null 2>&1
check "dry run exits cleanly" test "$?" -eq 0
check "dry run creates nothing" test -z "$(find "$H" -mindepth 1 -print -quit)"

# ---- missing Quickshell ----------------------------------------------------
H=$(new_home noqs)
rm -f "$WORK/noqs/bin/qs"
out=$(run_script noqs install.sh --yes --no-color 2>&1); status=$?
check "missing qs stops the installer" test "$status" -eq 1
check "missing qs explains itself" grep -q 'Quickshell' <<<"$out"
check "missing qs creates no install" absent "$H/.config/quickshell/dynoshell"

# ---- upgrade: backup, settings kept ----------------------------------------
H=$(new_home upgrade)
mkdir -p "$H/.config/quickshell/dynoshell" "$H/.config/dynoshell"
echo OLD-INSTALL-MARKER > "$H/.config/quickshell/dynoshell/shell.qml"
echo '{"schemaVersion":2,"marker":"mine"}' > "$H/.config/dynoshell/settings.json"
run_script upgrade install.sh --yes --no-color >/dev/null 2>&1
check "upgrade succeeds" test "$?" -eq 0
check "new shell.qml is in place" lacks "$H/.config/quickshell/dynoshell/shell.qml" OLD-INSTALL-MARKER
backup=$(find "$H/.local/state/dynoshell/backups" -maxdepth 1 -name 'dynoshell-*' | head -1)
check "previous install was backed up" contains "$backup/shell.qml" OLD-INSTALL-MARKER
check "settings.json untouched" contains "$H/.config/dynoshell/settings.json" '"marker":"mine"'

# ---- settings from the old location are carried over once -----------------
H=$(new_home migrate)
mkdir -p "$H/.config/quickshell/dynamic-island-lab"
echo '{"legacy":true}' > "$H/.config/quickshell/dynamic-island-lab/settings.json"
run_script migrate install.sh --yes --no-color >/dev/null 2>&1
check "legacy settings carried over" contains "$H/.config/dynoshell/settings.json" legacy
check "legacy directory left alone" test -f "$H/.config/quickshell/dynamic-island-lab/settings.json"

# ---- Mako: backup, original kept, reload, idempotent -----------------------
H=$(new_home mako)
mkdir -p "$H/.config/mako"
printf 'font=monospace 10\n[mode=do-not-disturb]\ninvisible=0\n' > "$H/.config/mako/config"
run_script mako install.sh --yes --mako --no-color >/dev/null 2>&1
check "mako install succeeds" test "$?" -eq 0
check "mako config keeps the user's text" contains "$H/.config/mako/config" 'font=monospace 10'
check "mako config gets the dynoshell mode" contains "$H/.config/mako/config" '[mode=dynoshell]'
check "user's do-not-disturb section is not duplicated" count_of "$H/.config/mako/config" '[mode=do-not-disturb]' 1
check "mako backup exists" test -n "$(find "$H/.config/mako" -name 'config.dynoshell-bak.*' -print -quit)"
check "makoctl reload was called" contains "$WORK/mako/makoctl.log" reload
run_script mako install.sh --yes --mako --no-color >/dev/null 2>&1
check "second run adds nothing" count_of "$H/.config/mako/config" '[mode=dynoshell]' 1
check "second run makes no extra mako backup" test "$(find "$H/.config/mako" -name 'config.dynoshell-bak.*' | wc -l)" -eq 1

# ---- autostart and hyprland.lua -------------------------------------------
H=$(new_home hypr)
mkdir -p "$H/.config/hypr"
printf -- '-- my config\nhl.config({})\n' > "$H/.config/hypr/hyprland.lua"
before=$(sha256sum "$H/.config/hypr/hyprland.lua")
run_script hypr install.sh --yes --autostart --no-mako --no-color >/dev/null 2>&1
check "autostart.lua written" test -f "$H/.config/dynoshell/autostart.lua"
check "autostart starts the named config" contains "$H/.config/dynoshell/autostart.lua" 'qs -c dynoshell --no-duplicate'
check "autostart loads keybinds.lua safely" contains "$H/.config/dynoshell/autostart.lua" 'pcall(dofile, "'"$H"'/.config/dynoshell/keybinds.lua")'
check "hyprland.lua unchanged without consent" test "$(sha256sum "$H/.config/hypr/hyprland.lua")" = "$before"
run_script hypr install.sh --yes --autostart --add-to-hyprland --no-mako --no-color >/dev/null 2>&1
check "hyprland.lua keeps the user's text" contains "$H/.config/hypr/hyprland.lua" 'hl.config({})'
check "hyprland.lua gets one dofile line" count_of "$H/.config/hypr/hyprland.lua" 'autostart.lua' 1
check "hyprland.lua backup exists" test -n "$(find "$H/.local/state/dynoshell/backups" -name 'hyprland.lua.*' -print -quit)"
run_script hypr install.sh --yes --autostart --add-to-hyprland --no-mako --no-color >/dev/null 2>&1
check "hyprland.lua not edited twice" count_of "$H/.config/hypr/hyprland.lua" 'autostart.lua' 1
check "an unchanged autostart.lua makes no backup" test -z "$(find "$H/.local/state/dynoshell/backups" -name 'autostart.lua.*' -print -quit)"
# R67: an autostart.lua edited by hand is kept as a backup before it is written again.
printf -- '-- my own line\n' >> "$H/.config/dynoshell/autostart.lua"
run_script hypr install.sh --yes --autostart --no-mako --no-color >/dev/null 2>&1
check "an edited autostart.lua is backed up" contains "$(find "$H/.local/state/dynoshell/backups" -name 'autostart.lua.*' | head -1)" '-- my own line'
check "autostart.lua is written again" lacks "$H/.config/dynoshell/autostart.lua" '-- my own line'

# ---- XDG_CONFIG_HOME is honoured -------------------------------------------
H=$(new_home xdg)
env -i HOME="$H" XDG_CONFIG_HOME="$WORK/xdg/cfg" PATH="$WORK/xdg/bin:/usr/bin:/bin" LANG=C \
    bash "$ROOT/scripts/install.sh" --yes --autostart --no-color </dev/null >/dev/null 2>&1
check "install goes to XDG_CONFIG_HOME" test -f "$WORK/xdg/cfg/quickshell/dynoshell/shell.qml"
check "autostart goes to XDG_CONFIG_HOME" test -f "$WORK/xdg/cfg/dynoshell/autostart.lua"
check "nothing in ~/.config when XDG is set" absent "$H/.config"

# ---- R67: a copy inside another git folder ---------------------------------
# The parent's commit is not DynoShell's, and git lists nothing of the copy there.
PARENT="$WORK/parent"
mkdir -p "$PARENT"
git -C "$PARENT" init -q && git -C "$PARENT" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m parent
mkdir -p "$PARENT/dynoshell"
(cd "$ROOT" && tar --exclude=./.git --exclude=./dist -cf - .) | tar -xf - -C "$PARENT/dynoshell"
mkdir -p "$PARENT/dynoshell/dist" "$PARENT/dynoshell/.afk"
echo archive > "$PARENT/dynoshell/dist/old.txt" && echo notes > "$PARENT/dynoshell/.afk/notes.md"
H=$(new_home parent)
env -i HOME="$H" PATH="$WORK/parent/bin:/usr/bin:/bin" LANG=C bash "$PARENT/dynoshell/scripts/install.sh" --yes --no-color </dev/null >/dev/null 2>&1
check "install from a copy inside another git folder succeeds" test -f "$H/.config/quickshell/dynoshell/shell.qml"
check "release archives in a clone are not installed" absent "$H/.config/quickshell/dynoshell/dist"
check "working notes in a clone are not installed" absent "$H/.config/quickshell/dynoshell/.afk"
check "the other folder's commit is not recorded as the build" lacks "$H/.config/quickshell/dynoshell/BUILD" "$(git -C "$PARENT" rev-parse HEAD)"
MINI="$PARENT/mini"
mkdir -p "$MINI/scripts"
cp "$ROOT/scripts/package.sh" "$MINI/scripts/" && echo 9.9.9 > "$MINI/VERSION" && echo 'mini' > "$MINI/shell.qml"
bash "$MINI/scripts/package.sh" "$WORK/pkg" >/dev/null 2>&1
check "package from a copy inside another git folder packs its files" grep -qx 'dynoshell-9.9.9/shell.qml' <<<"$(tar -tJf "$WORK/pkg/dynoshell-9.9.9.tar.xz" 2>/dev/null)"

# ---- DynoShell as the Hyprland config (1.4.0) ------------------------------
# Answers the installer's questions in a real terminal (`script`), "" is Enter.
answer_script() { # answer_script <name> <answers> <script> <args...>
    local name=$1 answers=$2 file=$3
    shift 3
    # The answers wait in the terminal until they are read.
    printf '%b' "$answers" | env -i HOME="$WORK/$name/home" PATH="$WORK/$name/bin:/usr/bin:/bin" LANG=C TERM=dumb SHELL=/bin/bash \
        script -qec "bash '$ROOT/scripts/$file' $*" /dev/null
}
LOADER='dofile(DYNOSHELL_CONFIG .. "/hyprland.lua")'

H=$(new_home config)
mkdir -p "$H/.config/hypr"
echo '-- mine' > "$H/.config/hypr/hyprland.lua"
out=$(run_script config install.sh --yes --no-color 2>&1)
check "--yes alone keeps the person's Hyprland config" test "$(cat "$H/.config/hypr/hyprland.lua")" = '-- mine'
out=$(run_script config install.sh --yes --dry-run --hyprland-config --no-color 2>&1)
check "a dry run only says that it would take over" grep -q "would make Hyprland load DynoShell's config" <<<"$out"
check "a dry run leaves the Hyprland config" test "$(cat "$H/.config/hypr/hyprland.lua")" = '-- mine'
out=$(run_script config install.sh --yes --hyprland-config --no-color 2>&1); status=$?
check "--hyprland-config succeeds" test "$status" -eq 0
check "--hyprland-config: Hyprland loads DynoShell's config" contains "$H/.config/hypr/hyprland.lua" "$LOADER"
check "--hyprland-config: the base config is in place" cmp "$ROOT/config/hyprland.lua" "$H/.config/dynoshell/hyprland.lua"
check "--hyprland-config: no autostart.lua beside it" absent "$H/.config/dynoshell/autostart.lua"
check "--hyprland-config: the summary has the way back" grep -q 'hyprland-config.sh back' <<<"$out"
echo '-- old base' > "$H/.config/dynoshell/hyprland.lua"
echo '-- my lines' > "$H/.config/dynoshell/custom.lua"
out=$(run_script config install.sh --yes --no-autostart --no-mako --no-hyprland --no-color --ascii 2>&1)
check "an update writes DynoShell's part again" cmp "$ROOT/config/hyprland.lua" "$H/.config/dynoshell/hyprland.lua"
check "an update leaves custom.lua alone" test "$(cat "$H/.config/dynoshell/custom.lua")" = '-- my lines'
check "an update says that it is in use" grep -q "already loads DynoShell's config" <<<"$out"
out=$(run_script config uninstall.sh --yes 2>&1)
check "uninstall puts the config from before back" test "$(cat "$H/.config/hypr/hyprland.lua")" = '-- mine'
check "uninstall takes the updater command away" test ! -L "$H/.local/bin/dynoshell-update"
check "uninstall says so" grep -q 'loads your config from before again' <<<"$out"
check "uninstall leaves custom.lua" test "$(cat "$H/.config/dynoshell/custom.lua")" = '-- my lines'

# While Hyprland runs, DynoShell does it itself and asks "Keep this?".
H=$(new_home session)
mkdir -p "$H/.config/hypr"
echo '-- mine' > "$H/.config/hypr/hyprland.lua"
cat > "$WORK/session/bin/qs" <<EOF
#!/bin/sh
echo "\$@" >> "$WORK/session/qs.log"
[ "\$3" != ipc ]
EOF
cat > "$WORK/session/bin/hyprctl" <<'EOF'
#!/bin/sh
[ "$1" = eval ] && echo ok
exit 0
EOF
chmod +x "$WORK/session/bin/hyprctl"
HYPRLAND_RUNS=(HYPRLAND_INSTANCE_SIGNATURE=x XDG_RUNTIME_DIR="$WORK/session")
out=$(env -i "${HYPRLAND_RUNS[@]}" HOME="$H" PATH="$WORK/session/bin:/usr/bin:/bin" LANG=C bash "$ROOT/scripts/install.sh" --yes --hyprland-config --no-color </dev/null 2>&1)
check "in a session the config waits for DynoShell" test "$(cat "$H/.config/hypr/hyprland.lua")" = '-- mine'
check "in a session DynoShell is asked to do it" test -f "$H/.local/state/dynoshell/hyprland-config/request"
for _ in 1 2 3 4 5 6 7 8 9 10; do grep -q -- --no-duplicate "$WORK/session/qs.log" && break; sleep 0.2; done
check "in a session DynoShell is started" contains "$WORK/session/qs.log" '-c dynoshell --no-duplicate'
check "in a session the summary names the question" grep -q 'Keep this?' <<<"$out"

# The question of a first install, and an upgrade without it.
if command -v script >/dev/null 2>&1; then
    H=$(new_home enter)
    mkdir -p "$H/.config/hypr"
    echo 'monitor=,preferred,auto,1' > "$H/.config/hypr/hyprland.conf"
    out=$(answer_script enter '\nn\n' install.sh --no-color)
    check "a first install asks" grep -q 'Make DynoShell your Hyprland config?' <<<"$out"
    check "Enter means yes" contains "$H/.config/hypr/hyprland.lua" "$LOADER"
    check "hyprland.conf stays where it is" contains "$H/.config/hypr/hyprland.conf" 'monitor='
    check "with it there is no question about autostart" lacks <(echo "$out") 'autostart.lua so DynoShell starts'

    H=$(new_home refuse)
    mkdir -p "$H/.config/hypr"
    echo '-- mine' > "$H/.config/hypr/hyprland.lua"
    out=$(answer_script refuse 'n\nn\nn\n' install.sh --no-color)
    check "no keeps the person's config" test "$(cat "$H/.config/hypr/hyprland.lua")" = '-- mine'
    check "no goes on with the autostart question" grep -q 'autostart.lua so DynoShell starts' <<<"$out"
    out=$(answer_script refuse 'n\nn\n' install.sh --no-color)
    check "an upgrade does not ask again" lacks <(echo "$out") 'Make DynoShell your Hyprland config?'
fi

# ---- uninstall -------------------------------------------------------------
H=$(new_home fresh)       # installed above, settings dir exists
mkdir -p "$H/.config/dynoshell"
echo keep > "$H/.config/dynoshell/settings.json"
# Title bars were on (R71): the shell's own gtk.sh changed the GTK settings.
mkdir -p "$H/.config/gtk-3.0"
echo '/* mine */' > "$H/.config/gtk-3.0/gtk.css"
env -i HOME="$H" PATH="$WORK/fresh/bin:/usr/bin:/bin" sh "$H/.config/quickshell/dynoshell/plugins/titlebars/gtk.sh" on close,minimize,maximize: 'button { color: red; }' 'button { color: red; }' >/dev/null 2>&1
check "the title bar scripts are installed and work" grep -q dynoshell-titlebar "$H/.config/gtk-3.0/gtk.css"
out=$(run_script fresh uninstall.sh --yes 2>&1); status=$?
check "uninstall succeeds" test "$status" -eq 0
check "install directory moved away" absent "$H/.config/quickshell/dynoshell"
check "uninstall backup exists" test -f "$(find "$H/.local/state/dynoshell/backups" -maxdepth 1 -name 'dynoshell-uninstalled-*' | head -1)/shell.qml"
check "GTK apps look as before title bars" test "$(cat "$H/.config/gtk-3.0/gtk.css")" = '/* mine */'
check "settings are left in place" contains "$H/.config/dynoshell/settings.json" keep
check "uninstall explains the leftovers" grep -q 'Left in place on purpose' <<<"$out"
check "uninstall names the Mako recovery command" grep -q 'makoctl mode -r dynoshell' <<<"$out"
out=$(run_script fresh uninstall.sh --yes 2>&1)
check "second uninstall is a no-op" grep -q 'nothing to do' <<<"$out"
out=$(run_script fresh uninstall.sh 2>&1 </dev/null)
check "uninstall without --yes and without input does not delete" grep -q 'nothing to do' <<<"$out"

if [[ "$FAILED" -gt 0 ]]; then
    echo "install-test: $FAILED of $CHECKS checks failed"
    exit 1
fi
echo "install-test: all $CHECKS checks passed"
