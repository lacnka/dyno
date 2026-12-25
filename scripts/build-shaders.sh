#!/usr/bin/env bash
# Builds the shaders of the shell's own drawing (assets/ui-shaders/*.frag) into
# the .qsb files Qt Quick loads. Needs qsb, from qt6-shadertools (Arch) or
# PySide6 (pyside6-qsb). Only for people who change a shader: the built files
# are part of DynoShell.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../assets/ui-shaders"

QSB="${QSB:-}"
for candidate in qsb /usr/lib/qt6/bin/qsb pyside6-qsb; do
    [[ -n "$QSB" ]] || QSB="$(command -v "$candidate" || true)"
done

if [[ -z "$QSB" ]]; then
    echo "qsb not found. Install qt6-shadertools, or set QSB to its path." >&2
    exit 1
fi

for source in *.frag; do
    # OpenGL (ES and desktop) and Vulkan: what Qt Quick uses on Linux.
    "$QSB" --glsl "100 es,300 es,120,150" -o "$source.qsb" "$source"
    echo "built $source.qsb"
done

# Which sources these were built from; validate-static.py compares it.
sha256sum -- *.frag > built-from.txt
