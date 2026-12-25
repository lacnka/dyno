#!/usr/bin/env bash
# DynoShell installer: copies the shell to ~/.config/quickshell/dynoshell and,
# only when you agree, makes it your Hyprland config (or prepares autostart) and
# prepares the Mako config.
#
# Nothing is deleted. An earlier install is moved to a timestamped backup, and
# your settings (~/.config/dynoshell) are never touched by an upgrade. Your
# Hyprland config stays yours unless you answer yes to that question (or pass
# --hyprland-config or --add-to-hyprland); a backup is kept either way.
#
# Run  scripts/install.sh --help  for the options.
set -euo pipefail

SOURCE_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$SOURCE_ROOT/VERSION" 2>/dev/null || true)"
VERSION="${VERSION:-unknown}"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET_PARENT="$CONFIG_HOME/quickshell"
TARGET="$TARGET_PARENT/dynoshell"
LEGACY_TARGET="$TARGET_PARENT/dynamic-island-lab"      # name used before DynoShell
USER_CONFIG="$CONFIG_HOME/dynoshell"                   # settings.json, profiles, exports
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/dynoshell/backups"
MAKO_CONFIG="$CONFIG_HOME/mako/config"
HYPR_CONFIG="$CONFIG_HOME/hypr/hyprland.lua"
AUTOSTART_FILE="$USER_CONFIG/autostart.lua"
CONFIG_SCRIPT="$TARGET/scripts/hyprland-config.sh"     # takes ~/.config/hypr/hyprland.lua over, and gives it back
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$BACKUP_ROOT/dynoshell-$STAMP-$$"

# Files that belong to development, not to an installed shell.
EXCLUDES=(--exclude=./.git --exclude=./.github --exclude=./tests --exclude=./docs/images --exclude=./settings.json
          --exclude='*.tar.xz' --exclude='*.sha256' --exclude=__pycache__ --exclude='*.pyc'
          --exclude=./scripts/run-tests.sh --exclude=./scripts/validate-static.py
          --exclude=./scripts/package.sh
          --exclude=./scripts/build-shaders.sh --exclude='./scripts/*.py' --exclude=./scripts/icon-map.json
          --exclude=./scripts/icon-styles --exclude=./scripts/icons-own
          --exclude=./dist --exclude=./.afk)     # release archives and working notes in a clone (R67)

AUTOSTART=ask      # ask | yes | no : write autostart.lua
MAKO=ask           # ask | yes | no : add the DynoShell sections to the Mako config
HYPR=ask           # ask | yes | no : add one dofile line to hyprland.lua
CONFIG=ask         # ask | yes | no : DynoShell becomes the Hyprland config (asked on a first install)
ASSUME_YES=0
DRY_RUN=0
COLOR=auto
ASCII=0

usage() {
    cat <<EOF
DynoShell $VERSION installer

Usage: scripts/install.sh [options]

  -y, --yes               do not ask; answer every question with its default
                          (files only, plus the options given below)
      --hyprland-config   Hyprland loads DynoShell's config instead of yours, which
                          is kept (Settings > Hyprland puts it back)
      --no-hyprland-config
                          keep your own Hyprland config; the options below prepare it
      --autostart         write $AUTOSTART_FILE (start with Hyprland)
      --no-autostart
      --mako              append the DynoShell sections to the Mako config (backup kept)
      --no-mako
      --add-to-hyprland   add one dofile line to hyprland.lua (backup kept)
      --no-hyprland
      --dry-run           show what would happen; change nothing
      --no-color          plain output
      --ascii             no box-drawing or Unicode symbols
  -h, --help
      --version
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -y|--yes) ASSUME_YES=1 ;;
        --hyprland-config) CONFIG=yes ;;
        --no-hyprland-config) CONFIG=no ;;
        --autostart) AUTOSTART=yes ;;
        --no-autostart) AUTOSTART=no ;;
        --mako) MAKO=yes ;;
        --no-mako) MAKO=no ;;
        --add-to-hyprland) HYPR=yes ;;
        --no-hyprland) HYPR=no ;;
        --dry-run) DRY_RUN=1 ;;
        --no-color) COLOR=never ;;
        --ascii) ASCII=1 ;;
        -h|--help) usage; exit 0 ;;
        --version) echo "$VERSION"; exit 0 ;;
        *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done

# ---------------------------------------------------------------------------
# Terminal graphics (colour only on a terminal; plain text otherwise)
# ---------------------------------------------------------------------------

INTERACTIVE=0
if [[ -t 0 && -t 1 && "$ASSUME_YES" == 0 ]]; then INTERACTIVE=1; fi

USE_COLOR=0
if [[ "$COLOR" != never && -z "${NO_COLOR:-}" && -t 1 && "${TERM:-dumb}" != dumb ]]; then
    USE_COLOR=1
fi

case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
    *UTF-8*|*utf8*|*UTF8*|*utf-8*) ;;
    *) ASCII=1 ;;
esac

c() { if [[ "$USE_COLOR" == 1 ]]; then printf '\033[38;5;%sm' "$1"; fi; }
bold() { if [[ "$USE_COLOR" == 1 ]]; then printf '\033[1m'; fi; }
dim() { if [[ "$USE_COLOR" == 1 ]]; then printf '\033[2m'; fi; }
reset() { if [[ "$USE_COLOR" == 1 ]]; then printf '\033[0m'; fi; }

if [[ "$ASCII" == 1 ]]; then
    SYM_OK="[ok]"; SYM_WARN="[!!]"; SYM_FAIL="[xx]"; SYM_ASK="[?]"
    BAR_FULL="#"; BAR_EMPTY="-"; BOX_H="-"; BOX_V="|"; BOX_TL="+"; BOX_TR="+"; BOX_BL="+"; BOX_BR="+"
    SPINNER=('|' '/' '-' "\\")
else
    SYM_OK="✔"; SYM_WARN="▲"; SYM_FAIL="✖"; SYM_ASK="?"
    BAR_FULL="█"; BAR_EMPTY="░"; BOX_H="─"; BOX_V="│"; BOX_TL="╭"; BOX_TR="╮"; BOX_BL="╰"; BOX_BR="╯"
    SPINNER=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
fi

repeat() { # repeat <string> <count>
    local out="" i
    for ((i = 0; i < $2; i++)); do out+="$1"; done
    printf '%s' "$out"
}

banner() {
    local colors=(39 38 44 43 49 48)
    local i=0 line
    local art=(
'  ____                  ____  _          _ _ '
' |  _ \ _   _ _ __   ___/ ___|| |__   ___| | |'
' | | | | | | | '"'"'_ \ / _ \___ \| '"'"'_ \ / _ \ | |'
' | |_| | |_| | | | | (_) |__) | | | |  __/ | |'
' |____/ \__, |_| |_|\___/____/|_| |_|\___|_|_|'
'        |___/                                 '
    )
    echo
    for line in "${art[@]}"; do
        printf '%s%s%s%s\n' "$(c "${colors[$i]}")" "$(bold)" "$line" "$(reset)"
        i=$((i + 1))
    done
    printf '  %s%sA Quickshell desktop shell for Hyprland%s   %sv%s%s\n\n' \
        "$(dim)" "$(c 250)" "$(reset)" "$(c 39)" "$VERSION" "$(reset)"
}

TOTAL_STEPS=5
CURRENT_STEP=0

progress() { # progress <done> <total>
    local width=30 done_count=$1 total=$2 filled
    filled=$((done_count * width / total))
    printf '  %s%s%s%s%s  %s%d%%%s\n' \
        "$(c 39)" "$(repeat "$BAR_FULL" "$filled")" "$(c 240)" \
        "$(repeat "$BAR_EMPTY" $((width - filled)))" "$(reset)" \
        "$(bold)" $((done_count * 100 / total)) "$(reset)"
}

step() { # step <title>
    CURRENT_STEP=$((CURRENT_STEP + 1))
    echo
    printf '%s%s[%d/%d]%s %s%s%s\n' "$(bold)" "$(c 39)" "$CURRENT_STEP" "$TOTAL_STEPS" "$(reset)" \
        "$(bold)" "$1" "$(reset)"
}

ok() { printf '  %s%s%s %s\n' "$(c 42)" "$SYM_OK" "$(reset)" "$1"; }
warn() { printf '  %s%s%s %s\n' "$(c 214)" "$SYM_WARN" "$(reset)" "$1"; }
fail() { printf '  %s%s%s %s\n' "$(c 196)" "$SYM_FAIL" "$(reset)" "$1" >&2; }
note() { printf '    %s%s%s\n' "$(dim)" "$1" "$(reset)"; }

box() { # box <line>...   (a rounded frame sized to the longest line)
    local width=0 line
    for line in "$@"; do if ((${#line} > width)); then width=${#line}; fi; done
    printf '  %s%s%s%s%s\n' "$(c 39)" "$BOX_TL" "$(repeat "$BOX_H" $((width + 2)))" "$BOX_TR" "$(reset)"
    for line in "$@"; do
        printf '  %s%s%s %s%*s %s%s%s\n' "$(c 39)" "$BOX_V" "$(reset)" "$line" \
            $((width - ${#line})) "" "$(c 39)" "$BOX_V" "$(reset)"
    done
    printf '  %s%s%s%s%s\n' "$(c 39)" "$BOX_BL" "$(repeat "$BOX_H" $((width + 2)))" "$BOX_BR" "$(reset)"
}

# ask <question> <default y|n> <mode yes|no|ask>  -> returns 0 for yes
ask() {
    local question=$1 default=$2 mode=$3 reply hint
    case "$mode" in
        yes) return 0 ;;
        no) return 1 ;;
    esac
    # Without a terminal (or with --yes) only what was asked for by an option
    # happens; nothing outside DynoShell's own directories changes by default.
    if [[ "$INTERACTIVE" == 0 ]]; then
        return 1
    fi
    if [[ "$default" == y ]]; then hint="[Y/n]"; else hint="[y/N]"; fi
    printf '  %s%s%s %s %s%s%s ' "$(c 214)" "$SYM_ASK" "$(reset)" "$question" "$(dim)" "$hint" "$(reset)"
    read -r reply || reply=""
    case "${reply:-$default}" in
        y|Y|yes|YES) return 0 ;;
        *) return 1 ;;
    esac
}

# run_with_spinner <message> <command...>
run_with_spinner() {
    local message=$1 pid frame=0 status=0
    shift
    if [[ "$USE_COLOR" == 0 ]]; then
        "$@" || status=$?
        return "$status"
    fi
    "$@" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        printf '\r  %s%s%s %s' "$(c 39)" "${SPINNER[$((frame % ${#SPINNER[@]}))]}" "$(reset)" "$message"
        frame=$((frame + 1))
        sleep 0.08
    done
    wait "$pid" || status=$?
    printf '\r\033[K'
    return "$status"
}

# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

check_requirements() {
    step "Checking your system"

    if ! command -v qs >/dev/null 2>&1; then
        fail "Quickshell (qs) was not found."
        note "Install a Quickshell build that matches your Qt version, then run this again."
        exit 1
    fi
    ok "Quickshell: $(command -v qs)"

    local line status name rest
    if [[ -f "$SOURCE_ROOT/scripts/check-dependencies.sh" ]]; then
        while IFS= read -r line; do
            status=${line%% *}
            rest=${line#* }
            rest=${rest#"${rest%%[![:space:]]*}"}
            name=${rest%% *}
            rest=${rest#"$name"}
            rest=${rest#"${rest%%[![:space:]]*}"}
            case "$name" in qs|qmllint) continue ;; esac   # qs was reported above; qmllint is for developers
            case "$status" in
                FOUND) printf '  %s%s%s %-16s %s%s%s\n' "$(c 42)" "$SYM_OK" "$(reset)" "$name" "$(dim)" "$rest" "$(reset)" ;;
                OPTIONAL) printf '  %s%s%s %-16s %s%s%s\n' "$(c 214)" "$SYM_WARN" "$(reset)" "$name" "$(dim)" "${rest#not found: }" "$(reset)" ;;
            esac
        done < <(bash "$SOURCE_ROOT/scripts/check-dependencies.sh" 2>/dev/null | grep -E '^(FOUND|OPTIONAL) ' || true)
        note "Missing optional programs only switch off the feature named next to them."
    fi

    if [[ -f "$HYPR_CONFIG" ]]; then
        ok "Hyprland Lua config: $HYPR_CONFIG"
    elif [[ -f "$CONFIG_HOME/hypr/hyprland.conf" ]]; then
        ok "Hyprland config: $CONFIG_HOME/hypr/hyprland.conf"
        note "DynoShell needs a Lua config (Hyprland 0.55 or newer). It brings its own; see step 3."
    else
        ok "No Hyprland config yet."
    fi
    progress "$CURRENT_STEP" "$TOTAL_STEPS"
}

copy_tree() { # copy_tree <destination>
    (cd "$SOURCE_ROOT" && tar -cf - "${EXCLUDES[@]}" .) | (cd "$1" && tar -xf -)
}

# ~/.local/bin/dynoshell-update points at the installed updater. A file of the
# same name that is not this link is left alone.
link_updater() {
    local bin="$HOME/.local/bin" link="$HOME/.local/bin/dynoshell-update"
    local want="$TARGET/scripts/dynoshell-update"
    [[ -f "$want" ]] || return 0
    if [[ -L "$link" && "$(readlink -- "$link")" == "$want" ]]; then return 0; fi
    if [[ -e "$link" || -L "$link" ]]; then
        warn "$link already exists and is not DynoShell's; left alone."
        return 0
    fi
    mkdir -p "$bin"
    ln -s -- "$want" "$link"
    ok "Updater: dynoshell-update (in $bin)"
}

FIRST_INSTALL=1
if [[ -e "$TARGET" ]]; then FIRST_INSTALL=0; fi

STAGING=""
cleanup() { if [[ -n "$STAGING" && -d "$STAGING" ]]; then rm -rf -- "$STAGING"; fi; }

install_files() {
    step "Installing the shell"
    local migrated=0

    if [[ "$DRY_RUN" == 1 ]]; then
        note "would copy $SOURCE_ROOT to $TARGET (tests and development files are left out)"
        if [[ -e "$TARGET" ]]; then note "would move the previous install to $BACKUP"; fi
        progress "$CURRENT_STEP" "$TOTAL_STEPS"
        return
    fi

    mkdir -p "$TARGET_PARENT" "$BACKUP_ROOT" "$USER_CONFIG"
    STAGING="$(mktemp -d "$TARGET_PARENT/.dynoshell-staging.XXXXXX")"
    trap cleanup EXIT

    if ! run_with_spinner "Copying files..." copy_tree "$STAGING"; then
        fail "Copying failed; nothing was changed."
        exit 1
    fi
    ok "Files copied ($(find "$STAGING" -type f | wc -l | tr -d ' ') files)"

    # Which commit this is, so the updater knows what is installed.
    local build="${DYNOSHELL_BUILD_COMMIT:-}"
    # Only this folder's own checkout: an unpacked release inside another git folder has no commit of its own (R67).
    if [[ -z "$build" && "$(git -C "$SOURCE_ROOT" rev-parse --show-toplevel 2>/dev/null)" == "$(cd -- "$SOURCE_ROOT" && pwd -P)" ]]; then
        build="$(git -C "$SOURCE_ROOT" rev-parse HEAD 2>/dev/null || true)"
    fi
    if [[ "$build" =~ ^[0-9a-f]{40}$ ]]; then printf '%s\n' "$build" > "$STAGING/BUILD"; fi

    # Preferences live in $USER_CONFIG/settings.json, outside the source tree, so an
    # upgrade never touches them. Older versions wrote settings.json next to
    # shell.qml; carry such a file over once (never overwrite an existing one).
    if [[ ! -f "$USER_CONFIG/settings.json" ]]; then
        local old
        for old in "$TARGET/settings.json" "$LEGACY_TARGET/settings.json"; do
            if [[ -f "$old" ]]; then
                cp -p -- "$old" "$USER_CONFIG/settings.json"
                migrated=1
                break
            fi
        done
    fi

    if [[ -e "$TARGET" ]]; then
        mv -- "$TARGET" "$BACKUP"
        ok "Previous install kept: $BACKUP"
        # The updater reads where the previous install went (for "Go back").
        if [[ -n "${DYNOSHELL_BACKUP_REPORT:-}" ]]; then printf '%s\n' "$BACKUP" > "$DYNOSHELL_BACKUP_REPORT"; fi
    fi

    if mv -- "$STAGING" "$TARGET"; then
        STAGING=""
        ok "Installed to $TARGET"
        if [[ "$migrated" == 1 ]]; then ok "Your old settings were carried over."; fi
        if [[ -f "$USER_CONFIG/settings.json" ]]; then note "Settings: $USER_CONFIG/settings.json (untouched)"; fi
        if [[ -e "$LEGACY_TARGET" ]]; then note "The old directory $LEGACY_TARGET is untouched; remove it when you are happy."; fi
        link_updater
    else
        if [[ -d "$BACKUP" && ! -e "$TARGET" ]]; then
            mv -- "$BACKUP" "$TARGET"
            fail "Install failed; the previous install was restored."
        fi
        exit 1
    fi
    progress "$CURRENT_STEP" "$TOTAL_STEPS"
}

AUTOSTART_WRITTEN=0
HYPR_EDITED=0
HYPR_LINE=""

# DynoShell as the Hyprland config: "" (no), already, done, or later (DynoShell
# does it as soon as it runs).
CONFIG_TAKEN=""

# value_of <key> <status text>: one line of `hyprland-config.sh status`.
value_of() { sed -n "s/^$1=//p" <<<"$2" | head -n 1; }

# Returns 0 when Hyprland loads DynoShell's config, so nothing else is needed for
# autostart and the shortcuts.
hyprland_config() {
    local script="$CONFIG_SCRIPT" status now message=""
    if [[ "$DRY_RUN" == 1 ]]; then script="$SOURCE_ROOT/scripts/hyprland-config.sh"; fi
    status="$(sh "$script" status 2>/dev/null || true)"
    now="$(value_of now "$status")"

    if [[ "$(value_of own "$status")" == yes ]]; then
        if [[ "$DRY_RUN" == 0 ]]; then sh "$script" refresh >/dev/null 2>&1 || true; fi
        CONFIG_TAKEN=already
        ok "Hyprland already loads DynoShell's config."
        return 0
    fi

    # An upgrade changes nothing here: Settings > Hyprland has the button.
    if [[ "$CONFIG" == ask && "$FIRST_INSTALL" == 0 ]]; then return 1; fi
    if [[ "$CONFIG" == ask && "$INTERACTIVE" == 1 ]]; then
        if [[ "$now" == none ]]; then
            note "DynoShell can set up Hyprland for you: windows, screens, shortcuts and what starts with it."
        else
            note "Hyprland then loads DynoShell's config and no longer yours. Your screens, keyboard"
            note "layout and environment variables are copied; shortcuts, look and rules start fresh."
            note "Your config is kept, and Settings > Hyprland puts it back at any time."
        fi
    fi
    if ! ask "Make DynoShell your Hyprland config?" y "$CONFIG"; then return 1; fi

    if [[ "$DRY_RUN" == 1 ]]; then
        note "would make Hyprland load DynoShell's config (the one you have is kept)"
        CONFIG_TAKEN="done"
        return 0
    fi

    # While Hyprland runs DynoShell does it, so that it can ask "Keep this?".
    if [[ "$(value_of provider "$status")" =~ ^(lua|silent)$ ]]; then
        if message="$(sh "$script" request 2>&1)"; then
            CONFIG_TAKEN=later
            ok "DynoShell does it when it starts, and then asks whether to keep it."
            return 0
        fi
    elif message="$(sh "$script" take 2>&1)"; then
        CONFIG_TAKEN="done"
        ok "Hyprland loads DynoShell's config from the next login."
        return 0
    fi
    warn "${message:-DynoShell could not become your Hyprland config.}"
    note "Your own config stays. Settings > Hyprland can do it later."
    return 1
}

write_autostart() {
    step "Hyprland: config, autostart and shortcuts"

    if [[ "$CONFIG" != no ]] && hyprland_config; then
        progress "$CURRENT_STEP" "$TOTAL_STEPS"
        return
    fi

    local keybinds="$USER_CONFIG/keybinds.lua"
    HYPR_LINE="dofile(\"$AUTOSTART_FILE\")"

    if ask "Write $AUTOSTART_FILE so DynoShell starts with Hyprland?" y "$AUTOSTART"; then
        if [[ "$DRY_RUN" == 1 ]]; then
            note "would write $AUTOSTART_FILE"
        else
            mkdir -p "$USER_CONFIG"
            local tmp
            tmp="$(mktemp "$USER_CONFIG/.autostart.XXXXXX")"
            cat > "$tmp" <<EOF
-- DynoShell: start with Hyprland and load the shortcuts saved by
-- Settings > Keyboard. Generated by scripts/install.sh $VERSION.
-- (Hyprland 0.55+ Lua API; check the names against the wiki for your version.)
hl.on("hyprland.start", function ()
    hl.exec_cmd("qs -c dynoshell --no-duplicate")
end)

-- keybinds.lua appears after you assign a shortcut; until then this is skipped.
pcall(dofile, "$keybinds")
EOF
            # An autostart.lua with other text (edited by hand) is kept as a backup first (R67).
            if [[ -f "$AUTOSTART_FILE" ]] && ! cmp -s -- "$tmp" "$AUTOSTART_FILE"; then
                mkdir -p "$BACKUP_ROOT"
                cp -p -- "$AUTOSTART_FILE" "$BACKUP_ROOT/autostart.lua.$STAMP-$$"
                note "Your previous autostart.lua was kept: $BACKUP_ROOT/autostart.lua.$STAMP-$$"
            fi
            mv -- "$tmp" "$AUTOSTART_FILE"
            ok "Wrote $AUTOSTART_FILE"
        fi
        AUTOSTART_WRITTEN=1
    else
        note "Skipped. Start it yourself with: qs -c dynoshell --no-duplicate"
    fi

    if [[ "$AUTOSTART_WRITTEN" == 1 && -f "$HYPR_CONFIG" ]]; then
        if grep -qF "$AUTOSTART_FILE" "$HYPR_CONFIG" 2>/dev/null; then
            ok "hyprland.lua already loads $AUTOSTART_FILE"
            HYPR_EDITED=1
        elif ask "Add this line to $HYPR_CONFIG? (a backup is kept)" n "$HYPR"; then
            if [[ "$DRY_RUN" == 1 ]]; then
                note "would append: $HYPR_LINE"
            else
                mkdir -p "$BACKUP_ROOT"
                cp -p -- "$HYPR_CONFIG" "$BACKUP_ROOT/hyprland.lua.$STAMP-$$"
                printf '\n-- Added by DynoShell\n%s\n' "$HYPR_LINE" >> "$HYPR_CONFIG"
                ok "Added to hyprland.lua (backup: $BACKUP_ROOT/hyprland.lua.$STAMP-$$)"
            fi
            HYPR_EDITED=1
        else
            note "hyprland.lua was not changed."
        fi
    fi
    progress "$CURRENT_STEP" "$TOTAL_STEPS"
}

mako_has_mode() { # mako_has_mode <mode>
    [[ -f "$MAKO_CONFIG" ]] && grep -Eq "^[[:space:]]*\[mode=$1\][[:space:]]*\$" "$MAKO_CONFIG"
}

MAKO_DONE=1

configure_mako() {
    step "Notifications (Mako)"

    local missing=() mode
    for mode in dynoshell do-not-disturb; do
        mako_has_mode "$mode" || missing+=("$mode")
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        ok "Mako config already has the DynoShell sections."
        progress "$CURRENT_STEP" "$TOTAL_STEPS"
        return
    fi

    if [[ "$MAKO" == ask ]] && ! command -v makoctl >/dev/null 2>&1; then
        ok "Mako is not installed and not needed: DynoShell receives the notifications itself."
        progress "$CURRENT_STEP" "$TOTAL_STEPS"
        return
    fi

    warn "Mako config lacks: ${missing[*]} - without it every notification shows twice."
    if ask "Append the missing sections to $MAKO_CONFIG? (a backup is kept)" y "$MAKO"; then
        if [[ "$DRY_RUN" == 1 ]]; then
            note "would append sections for: ${missing[*]}"
        else
            mkdir -p "$(dirname "$MAKO_CONFIG")"
            if [[ -s "$MAKO_CONFIG" ]]; then
                cp -p -- "$MAKO_CONFIG" "$MAKO_CONFIG.dynoshell-bak.$STAMP"
                ok "Backup: $MAKO_CONFIG.dynoshell-bak.$STAMP"
            fi
            {
                printf '\n# Added by DynoShell\n'
                for mode in "${missing[@]}"; do
                    printf '[mode=%s]\ninvisible=1\n\n' "$mode"
                done
            } >> "$MAKO_CONFIG"
            ok "Added: ${missing[*]}"
            if command -v makoctl >/dev/null 2>&1 && makoctl reload >/dev/null 2>&1; then
                ok "Mako reloaded."
            else
                note "Run  makoctl reload  (Mako is not running or makoctl failed)."
            fi
        fi
    else
        MAKO_DONE=0
        note "Skipped. Settings > Notifications can add it later."
    fi
    progress "$CURRENT_STEP" "$TOTAL_STEPS"
}

# DynoShell takes the Hyprland config over as soon as it runs, so it starts now.
start_now() {
    if [[ "$CONFIG_TAKEN" != later || "$DRY_RUN" == 1 ]]; then return; fi
    # One that runs already is told; an older one does not know the word.
    if qs -c dynoshell ipc call hyprland use >/dev/null 2>&1; then return; fi
    setsid qs -c dynoshell --no-duplicate >/dev/null 2>&1 </dev/null &
}

summary() {
    step "Done"
    progress "$TOTAL_STEPS" "$TOTAL_STEPS"
    echo
    if [[ "$DRY_RUN" == 1 ]]; then
        warn "Dry run: nothing was changed."
        return
    fi
    local lines=("DynoShell $VERSION is installed." "")
    if [[ "$CONFIG_TAKEN" == later ]]; then
        lines+=("Start:         DynoShell starts now")
    else
        lines+=("Start now:     qs -c dynoshell --no-duplicate")
    fi
    if [[ "$CONFIG_TAKEN" == later ]]; then
        lines+=("Hyprland:      answer \"Keep this?\" on your screen within 20 seconds")
        lines+=("Go back:       Settings > Hyprland")
    elif [[ -n "$CONFIG_TAKEN" ]]; then
        if [[ "$CONFIG_TAKEN" == already ]]; then
            lines+=("Hyprland:      loads DynoShell's config")
        else
            lines+=("Hyprland:      loads DynoShell's config from the next login")
        fi
        lines+=("Go back:       Settings > Hyprland, or in a text console:")
        lines+=("               sh $CONFIG_SCRIPT back")
    elif [[ "$AUTOSTART_WRITTEN" == 1 ]]; then
        if [[ "$HYPR_EDITED" == 1 ]]; then
            lines+=("Autostart:     enabled (loaded from hyprland.lua)")
        else
            lines+=("Autostart:     add this line to hyprland.lua:" "               $HYPR_LINE")
        fi
    else
        lines+=("Autostart:     not set up (run again with --autostart)")
    fi
    lines+=("Shortcuts:     Settings > Keyboard")
    if [[ "$MAKO_DONE" == 0 ]]; then lines+=("Notifications: Mako still draws a second banner until its config is updated"); fi
    lines+=("Remove:        scripts/uninstall.sh   (moves it to a backup)")
    box "${lines[@]}"
    echo
}

banner
if [[ "$DRY_RUN" == 1 ]]; then warn "Dry run: nothing will be changed."; fi
check_requirements
install_files
write_autostart
configure_mako
start_now
summary
