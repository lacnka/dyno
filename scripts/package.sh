#!/usr/bin/env bash
# Build a release archive from the git tree (or the working tree without git).
#
#   scripts/package.sh [output-dir]      default: ./dist
#
# The archive is reproducible: files are sorted, owners and times are fixed
# (SOURCE_DATE_EPOCH, default = the last commit time, else 0). A SHA-256 file is
# written next to it. In a git checkout only the files git holds are packed, so a
# stray folder (an old copy, a build) never ends up in a release. Preferences
# (settings.json), caches and .git are never included. Run scripts/run-tests.sh
# --strict first.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/dist}"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
NAME="dynoshell-$VERSION"

if [[ -z "$VERSION" ]]; then
    echo "VERSION is empty" >&2
    exit 1
fi

# Git is asked only when this folder is its own checkout: inside another git folder (an unpacked release in a
# projects repository) git lists nothing here, which made an empty archive (R67).
OWN_GIT=0
if [[ "$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)" == "$(cd "$ROOT" && pwd -P)" ]]; then OWN_GIT=1; fi

if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
    SOURCE_DATE_EPOCH=0
    if [[ "$OWN_GIT" == 1 ]]; then SOURCE_DATE_EPOCH="$(git -C "$ROOT" log -1 --format=%ct 2>/dev/null || echo 0)"; fi
fi

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
ARCHIVE="$OUT/$NAME.tar.xz"

cd "$ROOT"
(
    if [[ "$OWN_GIT" == 1 ]]; then
        git ls-files -z --cached
    else
        find . -type f -not -path './.git/*' -not -path './dist/*' -print0 | sed -z 's|^\./||'
    fi
) | grep -zv -e '^docs/images/' -e '^settings\.json$' -e '\.tar\.xz$' -e '\.sha256$' -e '__pycache__' -e '\.pyc$' \
    | LC_ALL=C sort -z \
    | tar --null --no-recursion -T - --transform "s|^|$NAME/|" \
          --owner=0 --group=0 --numeric-owner \
          --mtime="@$SOURCE_DATE_EPOCH" --format=gnu \
          -cf - \
    | xz -9e -T1 > "$ARCHIVE"

( cd "$OUT" && sha256sum "$NAME.tar.xz" > "$NAME.tar.xz.sha256" )

echo "$ARCHIVE"
cat "$OUT/$NAME.tar.xz.sha256"
