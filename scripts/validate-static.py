#!/usr/bin/env python3
"""Dependency-free static checks for the DynoShell source tree.

This is not a replacement for qmllint or a Quickshell runtime test.
"""
from __future__ import annotations

import functools
import hashlib
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []
warnings: list[str] = []

@functools.lru_cache(maxsize=None)     # the same files are asked for again and again
def strip_comments_and_strings(source: str) -> str:
    pattern = re.compile(
        r"""//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'"""
    )

    return pattern.sub(
        lambda match: "".join(
            "\n" if char == "\n" else " "
            for char in match.group()
        ),
        source,
    )

def project_files(pattern: str) -> list[Path]:
    # tests/ holds Quickshell stubs for the harness, windows/ the ones for
    # Windows and its built copy; they are not shell source.
    return sorted(p for p in ROOT.rglob(pattern) if not {'tests', 'windows'}.intersection(p.relative_to(ROOT).parts[:-1][:1]))

qml_files = project_files('*.qml')
js_files = project_files('*.js')
svg_files = sorted((ROOT / 'assets').rglob('*.svg'))

# 1. Validate relative QML imports.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for match in re.finditer(r'^\s*import\s+["\']([^"\']+)["\'](?:\s+as\s+\w+)?', text, re.M):
        target = (path.parent / match.group(1)).resolve()
        if not target.exists():
            errors.append(f'{path.relative_to(ROOT)}: missing relative import {match.group(1)}')

# 2. Validate SVG XML.
for path in svg_files:
    try:
        ET.parse(path)
    except ET.ParseError as exc:
        errors.append(f'{path.relative_to(ROOT)}: invalid SVG XML: {exc}')

# 3. Check duplicate QML ids within each component.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    ids = re.findall(r'\bid\s*:\s*([A-Za-z_]\w*)', text)
    seen: set[str] = set()
    duplicates: set[str] = set()
    for item in ids:
        if item in seen:
            duplicates.add(item)
        seen.add(item)
    if duplicates:
        errors.append(f'{path.relative_to(ROOT)}: duplicate ids: {", ".join(sorted(duplicates))}')

# 4. Check duplicate IslandSettings property/function declarations.
settings_path = ROOT / 'IslandSettings.qml'
settings_text = settings_path.read_text(encoding='utf-8', errors='replace')
setting_names = re.findall(
    r'^\s*(?:readonly\s+)?property\s+\w+\s+([A-Za-z_]\w*)\s*:',
    settings_text,
    re.M,
)
function_names = re.findall(r'^\s*function\s+([A-Za-z_]\w*)\s*\(', settings_text, re.M)
for label, names in [('property', setting_names), ('function', function_names)]:
    seen: set[str] = set()
    duplicates: set[str] = set()
    for item in names:
        if item in seen:
            duplicates.add(item)
        seen.add(item)
    if duplicates:
        errors.append(f'IslandSettings.qml: duplicate {label}s: {", ".join(sorted(duplicates))}')

# 5. Verify settings member references against declarations.
known_settings = set(setting_names) | set(function_names)

for path in qml_files:
    raw_text = path.read_text(
        encoding="utf-8",
        errors="replace"
    )

    code = strip_comments_and_strings(raw_text)

    for match in re.finditer(
        r'\b(?:root\.|controller\.)?settings\.([A-Za-z_]\w*)',
        code
    ):
        member = match.group(1)

        if member not in known_settings:
            errors.append(
                f'{path.relative_to(ROOT)}: '
                f'unknown settings member {member}'
            )

# 6. Verify explicitly referenced static SVG paths.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for match in re.finditer(r'Qt\.resolvedUrl\(\s*["\']([^"\']+\.svg)["\']\s*\)', text):
        target = (path.parent / match.group(1)).resolve()
        if not target.exists():
            errors.append(f'{path.relative_to(ROOT)}: missing SVG {match.group(1)}')

icon_root = ROOT / 'assets' / 'icons'

# 7. Icons are drawn once in white and tinted by AdaptiveIcon, so a second
# light-mode copy would only drift out of step with the first.
if (icon_root / 'light').exists():
    errors.append('assets/icons/light/: icons are tinted at runtime; remove the light copies')

# 8. Popup geometry: every popup of the Island has a viewport that is given
# that same popup, and a height comes from the surface minus the popup's own
# margin, never from an inset that follows the width.
layer_text = (ROOT / 'components' / 'island' / 'IslandPopupLayer.qml').read_text(encoding='utf-8', errors='replace')
viewport_text = (ROOT / 'components' / 'island' / 'PopupViewport.qml').read_text(encoding='utf-8', errors='replace')
island_text = (ROOT / 'components' / 'Island.qml').read_text(encoding='utf-8', errors='replace')
if not re.search(r'height\s*:\s*Math\.max\(\s*0\s*,\s*surfaceItem\.height\s*-\s*y\s*-\s*popup\.outerInset\s*\)', viewport_text):
    errors.append('PopupViewport.qml: height must be the surface height minus y and the popup\'s outerInset')
island_popups = re.findall(r'^    readonly property IslandPopup (\w+)Popup: IslandPopup \{(.*?)^    \}', island_text, re.M | re.S)
if len(island_popups) < 8:
    errors.append('Island.qml: cannot find its popups')
for popup, body in island_popups:
    if not re.search(r'^\s*outerInset\s*:\s*settings\.\w+OuterInset$', body, re.M):
        errors.append(f'Island.qml: {popup}Popup needs its own outerInset from the settings')
    if not re.search(rf'\b{popup}Popup\b', island_text[island_text.index('readonly property var popups: ['):][:400]):
        errors.append(f'Island.qml: {popup}Popup is not in the list of popups')
    start = layer_text.find(f'id: {popup}Viewport')
    if start < 0:
        errors.append(f'IslandPopupLayer.qml: missing {popup}Viewport')
        continue
    next_item = layer_text.find('\n    // =================================', start)
    block = layer_text[start: next_item if next_item >= 0 else len(layer_text)]
    if not re.search(rf'^        popup\s*:\s*controller\.{popup}Popup$', block, re.M):
        errors.append(f'IslandPopupLayer.qml: {popup}Viewport is not given {popup}Popup')
    if re.search(r'^        height\s*:', block, re.M):
        errors.append(f'IslandPopupLayer.qml: {popup}Viewport overrides the height PopupViewport computes')

# 9. Keep process execution out of visual QML components.
for path in qml_files:
    if 'components' not in path.parts or 'services' in path.parts:
        continue
    text = path.read_text(encoding='utf-8', errors='replace')
    if re.search(r'\b(?:Process|Command)\s*\{|\.startDetached\s*\(|Quickshell\.execDetached\s*\(|\.execute\s*\(\s*\)', text):
        errors.append(f'{path.relative_to(ROOT)}: OS/process execution belongs in a service, not a visual component')

# 10. Validate dynamic icon helper calls against the built-in assets.
icon_helper_roots = {
    'generalIconSource': ROOT / 'assets' / 'icons',
    'inputIconSource': ROOT / 'assets' / 'icons' / 'input',
    'controlCentreAssetIconSource': ROOT / 'assets' / 'icons' / 'control-centre',
}
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for helper, icon_root in icon_helper_roots.items():
        for match in re.finditer(rf'\b{helper}\(\s*[\"\']([^\"\']+)[\"\']\s*\)', text):
            icon_name = match.group(1)
            dark_asset = icon_root / f'{icon_name}.svg'
            if not dark_asset.is_file():
                errors.append(f'{path.relative_to(ROOT)}: {helper}(\"{icon_name}\") has no SVG asset')

# 11. Keep command output bounded while streaming.
command_service_path = ROOT / 'components' / 'services' / 'CommandManager.qml'
command_service_text = command_service_path.read_text(encoding='utf-8', errors='replace')
if 'SplitParser' not in command_service_text:
    errors.append('CommandManager.qml: command output should be consumed with SplitParser')
if 'maximumOutputLength' not in command_service_text or 'appendOutput' not in command_service_text:
    errors.append('CommandManager.qml: bounded output retention is missing')
if 'StdioCollector' in command_service_text:
    errors.append('CommandManager.qml: StdioCollector buffers the full command output; use SplitParser')

# 12. Ensure global command/application services are composed once.
shell_text = (ROOT / 'shell.qml').read_text(encoding='utf-8', errors='replace')
for component in ("CommandManager", "ApplicationManager", "SystemActionsManager", "CapabilityManager"):
    count = len(re.findall(rf'\b{component}\s*\{{', shell_text))
    if count != 1:
        errors.append(f'shell.qml: expected exactly one {component}, found {count}')

# 13. Parse project JavaScript files with Node after removing QML library directives.
node = shutil.which('node')
if node:
    for path in js_files:
        text = path.read_text(encoding='utf-8', errors='replace')
        text = re.sub(r'^\s*\.(?:pragma|import)\b.*$', '', text, flags=re.M)
        with tempfile.NamedTemporaryFile('w', suffix='.js', encoding='utf-8', delete=False) as temp:
            temp.write(text)
            temp_path = Path(temp.name)
        try:
            result = subprocess.run([node, '--check', str(temp_path)], capture_output=True, text=True)
            if result.returncode != 0:
                errors.append(f'{path.relative_to(ROOT)}: JavaScript syntax error: {result.stderr.strip()}')
        finally:
            temp_path.unlink(missing_ok=True)
else:
    warnings.append('Node.js not found; JavaScript syntax checks skipped.')

# 14. OS logo catalogue and files must agree, and logos must be self-contained.
logo_dir = ROOT / 'assets' / 'os-logos'
catalog_text = (ROOT / 'components' / 'data' / 'OsLogoCatalog.js').read_text(encoding='utf-8', errors='replace')
catalog_ids = re.findall(r'^\s*\[\s*"([^"]+)"\s*,\s*"[^"]*"\s*\]', catalog_text, re.M)
default_match = re.search(r'var\s+DEFAULT_ID\s*=\s*"([^"]+)"', catalog_text)
logo_files = {p.stem for p in logo_dir.glob('*.svg')}

if not catalog_ids:
    errors.append('OsLogoCatalog.js: no logo rows found')
if len(set(catalog_ids)) != len(catalog_ids):
    errors.append('OsLogoCatalog.js: duplicate logo ids')
if not default_match or default_match.group(1) not in catalog_ids:
    errors.append('OsLogoCatalog.js: DEFAULT_ID is not a catalogued logo')
for missing in sorted(set(catalog_ids) - logo_files):
    errors.append(f'assets/os-logos/{missing}.svg: listed in OsLogoCatalog.js but missing')
for orphan in sorted(logo_files - set(catalog_ids)):
    errors.append(f'assets/os-logos/{orphan}.svg: not listed in OsLogoCatalog.js (orphan file)')
for path in sorted(logo_dir.glob('*.svg')):
    svg_text = path.read_text(encoding='utf-8', errors='replace')
    # Only data: URIs and in-document fragments are allowed; anything else would
    # make the logo depend on files outside the tree.
    for ref in re.findall(r'(?:xlink:)?href\s*=\s*["\']([^"\']+)["\']', svg_text):
        if not (ref.startswith('#') or ref.startswith('data:')):
            errors.append(f'{path.relative_to(ROOT)}: external reference {ref[:60]!r}')

# 15. Every component under components/ must be used by some other QML file.
qml_sources = {path: path.read_text(encoding='utf-8', errors='replace') for path in qml_files}
qml_words = {path: set(re.findall(r'\w+', strip_comments_and_strings(text))) for path, text in qml_sources.items()}
for path in qml_files:
    if path.parent == ROOT:
        continue  # shell.qml / IslandSettings.qml are entry points
    if not any(path.stem in words for other, words in qml_words.items() if other != path):
        errors.append(f'{path.relative_to(ROOT)}: component is never instantiated (orphan file)')

# 16. No duplicate import lines inside one QML file.
for path, text in qml_sources.items():
    imports = [m.group(0).strip() for m in re.finditer(r'^\s*import\s+.+$', text, re.M)]
    for item in sorted({i for i in imports if imports.count(i) > 1}):
        errors.append(f'{path.relative_to(ROOT)}: duplicate import: {item}')

# 16b. An overlay that is positioned by x/y/anchors must not be a child of a layout (Column, Row,
#      Flow, Grid): the layout re-positions it as an ordinary item. (The notification list's edge
#      fade used to sit inside its Column, so it was laid out under the list and never covered it.)
LAYOUT_PARENTS = {'Column', 'Row', 'Flow', 'Grid', 'ColumnLayout', 'RowLayout', 'GridLayout'}
OVERLAYS = {'ScrollEdgeMask'}
for path, text in qml_sources.items():
    clean = strip_comments_and_strings(text)
    for match in re.finditer(r'\b(' + '|'.join(OVERLAYS) + r')\s*\{', clean):
        depth, i = 0, match.start() - 1
        while i >= 0:
            if clean[i] == '}':
                depth += 1
            elif clean[i] == '{':
                if depth == 0:
                    break
                depth -= 1
            i -= 1
        parent = re.findall(r'(\w+)\s*$', clean[:i])
        if parent and parent[0] in LAYOUT_PARENTS:
            line = clean[:match.start()].count('\n') + 1
            errors.append(f'{path.relative_to(ROOT)}:{line}: {match.group(1)} is a child of a {parent[0]} '
                          '(the layout would move it); put it next to the layout instead')

# 16c. Palette colours are hex strings. Reading .r/.g/.b from a `const` that holds one gives undefined,
#      so Qt.rgba(base.r, ...) is black whatever the theme (the notification centre and banner panels
#      were black in light mode). Convert through a typed `color` property first.
for path, text in qml_sources.items():
    clean = strip_comments_and_strings(text)
    for match in re.finditer(r'\b(?:const|var|let)\s+(\w+)\s*=\s*[^;{}]*popupColors', clean):
        name = match.group(1)
        if re.search(r'\b' + name + r'\.(?:r|g|b|a)\b', clean[match.end():match.end() + 400]):
            line = clean[:match.start()].count('\n') + 1
            errors.append(f'{path.relative_to(ROOT)}:{line}: "{name}" holds a palette colour (a hex string); '
                          f'{name}.r/.g/.b are undefined. Use a `readonly property color` instead')

# 16d. GitHub workflow files must be valid YAML. A plain (unquoted) scalar that contains ": " is a syntax
#      error, and GitHub then runs no job at all (the CI file once had `- name: Tests (strict: ...)`).
#      The standard library has no YAML parser, so the usual mistake is checked directly.
for workflow in sorted((ROOT / '.github').glob('**/*.yml')) + sorted((ROOT / '.github').glob('**/*.yaml')):
    for number, line in enumerate(workflow.read_text().splitlines(), 1):
        match = re.match(r'^\s*(?:- )?[\w-]+:\s+([^\s"\'|>&*!\[{#][^#]*)$', line)
        if match and ': ' in match.group(1):
            errors.append(f'{workflow.relative_to(ROOT)}:{number}: unquoted value contains ": " (invalid YAML); '
                          'put the value in double quotes')
        if '\t' in line[:len(line) - len(line.lstrip())]:
            errors.append(f'{workflow.relative_to(ROOT)}:{number}: tab used for indentation (invalid YAML)')

# 17. Network I/O belongs in services, like process execution does (check 9).
#     (WeatherPopup used to be an exception; it now reads from WeatherManager.)
network_allowlist: set[str] = set()
for path, text in qml_sources.items():
    if 'components' not in path.parts or 'services' in path.parts:
        continue
    if re.search(r'\bXMLHttpRequest\b|\bfetch\s*\(', strip_comments_and_strings(text)):
        relative = path.relative_to(ROOT).as_posix()
        message = f'{relative}: network I/O belongs in a service, not a visual component'
        (warnings if relative in network_allowlist else errors).append(message)

# 18. Warn about icon assets that no code refers to (reserved ones are listed here).
reserved_icons = {
    # Assets for features that exist as service code but have no UI yet.
    'control-centre/clear-all',
}
code_strings: set[str] = set()
for path in [*qml_files, *js_files]:
    source = path.read_text(encoding='utf-8', errors='replace')
    for double, single in re.findall(r'"([^"\n]*)"|\'([^\'\n]*)\'', source):
        code_strings.add(double or single)

icons_dir = ROOT / 'assets' / 'icons'      # (icon_root is re-bound by check 10's loop)
for icon in sorted(icons_dir.rglob('*.svg')):
    relative = icon.relative_to(icons_dir)
    if relative.parts[0] == 'light':
        continue
    key = relative.with_suffix('').as_posix()          # e.g. control-centre/wifi
    name = relative.stem
    used = any(
        s in (name, key, name + '.svg', key + '.svg') or s.endswith('/' + key) or s.endswith('/' + name + '.svg')
        for s in code_strings
    )
    if not used and key not in reserved_icons:
        warnings.append(f'assets/icons/{key}.svg: never referenced by code')
for key in sorted(reserved_icons):
    if not (icons_dir / f'{key}.svg').is_file():
        warnings.append(f'reserved icon {key}.svg no longer exists; update reserved_icons in validate-static.py')

# 19. Guard against re-vendoring large third-party trees.
# 10 MiB since R61: the packed icon styles (about 0.8 MiB of SVG text) are built in.
# 11 MiB since R63: DynoShell's own sound packs (about 0.9 MiB of OGG, assets/sounds/) are built in.
# 24 MiB since R66: 24 stereo ringtones (about 5.1 MiB), 24 more sound packs (about
# 20.3 MiB) and 60 alert sounds (about 0.9 MiB), all made by scripts/make-sounds.py.
BUDGET_BYTES = 24 * 1024 * 1024
# Caches and local notes are not part of the source.
SKIPPED_PARTS = {'.git', '__pycache__', '.afk', 'dist', 'build'}
# The two videos the README links to have a limit of their own.
VIDEOS, VIDEO_BUDGET_BYTES = ROOT / 'docs' / 'videos', 32 * 1024 * 1024
total_bytes = sum(p.stat().st_size for p in ROOT.rglob('*')
                  if p.is_file() and not SKIPPED_PARTS.intersection(p.parts) and p.parent != VIDEOS)
video_bytes = sum(p.stat().st_size for p in VIDEOS.glob('*'))
if video_bytes > VIDEO_BUDGET_BYTES:
    errors.append(f'docs/videos is {video_bytes / 1048576:.1f} MiB (budget {VIDEO_BUDGET_BYTES // 1048576} MiB)')
if total_bytes > BUDGET_BYTES:
    errors.append(
        f'source tree is {total_bytes / 1048576:.1f} MiB (budget {BUDGET_BYTES // 1048576} MiB); '
        'did a third-party asset tree get vendored again?'
    )

# 21. DynoShell's own shaders are used as the .qsb built from them, and Qt says
# little when one is missing or old: the shape is simply not drawn right.
shaders_dir = ROOT / 'assets' / 'ui-shaders'
sums_file = shaders_dir / 'built-from.txt'
built_from = {}
if sums_file.is_file():
    built_from = {name: digest for digest, name in (line.split() for line in sums_file.read_text(encoding='utf-8').splitlines() if line.strip())}
for shader in sorted(shaders_dir.glob('*.frag')):
    if not shader.with_name(shader.name + '.qsb').is_file():
        errors.append(f'assets/ui-shaders/{shader.name}: not built; run scripts/build-shaders.sh')
    elif built_from.get(shader.name) != hashlib.sha256(shader.read_bytes()).hexdigest():
        errors.append(f'assets/ui-shaders/{shader.name}: changed since its .qsb was built; run scripts/build-shaders.sh')

# 22. ConfigSchema.js must describe exactly the JsonAdapter in shell.qml
# (names, types, defaults); every preference then has validation, reset and
# profile support in one place.
shell_source = (ROOT / 'shell.qml').read_text(encoding='utf-8')
adapter_block = shell_source[shell_source.index('JsonAdapter {'):]
adapter = {}
for kind, name, default in re.findall(
        r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', adapter_block, re.M):
    adapter[name] = (kind, default)

schema_source = (ROOT / 'components' / 'data' / 'ConfigSchema.js').read_text(encoding='utf-8')
schema = {}
for name, kind, default in re.findall(
        r'\{\s*k:\s*"(\w+)",\s*t:\s*"(\w+)",\s*d:\s*("(?:[^"\\]|\\.)*"|[-\d.]+|true|false)', schema_source):
    schema[name] = (kind, default)

def _same_default(a: str, b: str) -> bool:
    try:
        return float(a) == float(b)
    except ValueError:
        return a == b

for name, (kind, default) in adapter.items():
    if name == 'schemaVersion':
        continue
    if name not in schema:
        errors.append(f'shell.qml preference {name} is missing from ConfigSchema.js')
    elif schema[name][0] != kind:
        errors.append(f'{name}: type {kind} in shell.qml but {schema[name][0]} in ConfigSchema.js')
    elif not _same_default(default, schema[name][1]):
        errors.append(f'{name}: default {default} in shell.qml but {schema[name][1]} in ConfigSchema.js')

for name in schema:
    if name not in adapter:
        errors.append(f'ConfigSchema.js entry {name} has no property in the shell.qml JsonAdapter')

# 13a. pactl translates its output; the services that parse it must run it
# with LC_ALL=C, or the microphone dot and the live volume stop updating on a
# non-English system (R53).
for name in ('PactlEvents', 'PrivacyManager', 'AudioDevicesManager', 'SystemLevelsManager'):
    text = (ROOT / 'components' / 'services' / f'{name}.qml').read_text(encoding='utf-8')
    blocks = re.split(r'\b(?:Process|Command) \{', text)[1:]
    for index, block in enumerate(blocks, 1):
        if 'LC_ALL: "C"' not in block[:400]:
            errors.append(f'{name}.qml: Process #{index} does not set LC_ALL=C for its parsed output')

# 23. Documentation parity: every service and every harness scenario must be
# described, so docs do not drift from the code on later updates.
architecture_doc = (ROOT / 'docs' / 'ARCHITECTURE.md').read_text(encoding='utf-8')
for service in sorted((ROOT / 'components' / 'services').glob('*.qml')):
    if service.stem not in architecture_doc:
        errors.append(f'docs/ARCHITECTURE.md does not mention {service.stem}')

testing_doc = (ROOT / 'docs' / 'TESTING.md').read_text(encoding='utf-8')
for unit_test in sorted((ROOT / 'tests' / 'unit').glob('*.test.cjs')):
    # Documented by the module it tests: "config-store" -> ConfigStore.
    module = ''.join(part.capitalize() for part in unit_test.name.removesuffix('.test.cjs').split('-'))
    if module not in testing_doc and unit_test.name not in testing_doc:
        warnings.append(f'docs/TESTING.md does not mention {module}')

# 24. Text from outside the project (notifications, SSIDs, media titles,
# clipboard, command output) must never be parsed as rich text: every Text
# item declares its textFormat.
for qml_file in sorted(ROOT.rglob('*.qml')):
    if 'tests' in qml_file.relative_to(ROOT).parts:
        continue
    source_text = qml_file.read_text(encoding='utf-8')
    for opening in re.finditer(r'^[ \t]*Text \{[ \t]*$', source_text, re.M):
        depth, index = 1, opening.end()
        while index < len(source_text) and depth > 0:
            depth += {'{': 1, '}': -1}.get(source_text[index], 0)
            index += 1
        if 'textFormat' not in source_text[opening.end():index]:
            line_number = source_text.count('\n', 0, opening.start()) + 1
            errors.append(f'{qml_file.relative_to(ROOT)}:{line_number}: Text without an explicit textFormat (use Text.PlainText)')

print(f'Project: {ROOT}')
print(f'QML files: {len(qml_files)}')
print(f'JavaScript files: {len(js_files)}')
print(f'SVG assets: {len(svg_files)}')
print(f'IslandSettings properties: {len(setting_names)}')
print(f'OS logos: {len(catalog_ids)}')
print(f'Tree size: {total_bytes / 1048576:.1f} MiB')

# 15b. External programs: CapabilityManager, scripts/check-dependencies.sh and
# docs/COMPATIBILITY.md must name the same set, so the three cannot drift.
capability_text = (ROOT / 'components/services/CapabilityManager.qml').read_text(encoding='utf-8')
capability_names = set(re.findall(r'\{\s*name:\s*"([^"]+)"', capability_text))
deps_text = (ROOT / 'scripts/check-dependencies.sh').read_text(encoding='utf-8')
deps_names = set(re.findall(r'^check_command\s+(\S+)\s', deps_text, flags=re.M))
# `qs` is required (not detectable from inside the shell); qmllint is development-only.
deps_names -= {'qs', 'qmllint'}
if capability_names != deps_names:
    errors.append(
        'CapabilityManager.qml and scripts/check-dependencies.sh differ: '
        + ', '.join(sorted(capability_names ^ deps_names)))
compat_text = (ROOT / 'docs/COMPATIBILITY.md').read_text(encoding='utf-8')
for name in sorted(capability_names | deps_names):
    if f'`{name}`' not in compat_text:
        errors.append(f'docs/COMPATIBILITY.md does not list `{name}`')


# 25. A function or value asked of a JavaScript module must exist there: QML
# and JavaScript notice it only when the line runs, which may be a rare one
# (R75). A module that is imported and not used is left over from a change.
IMPORT_JS = re.compile(r'^\s*\.?import\s+"([^"]+\.js)"\s+as\s+(\w+)', re.M)
module_names = {
    path.resolve(): set(re.findall(r'^(?:function\*?|var|let|const)\s+(\w+)', path.read_text(encoding='utf-8'), re.M))
    for path in js_files
}
for path in qml_files + js_files:
    source = path.read_text(encoding='utf-8')
    code = re.sub(r'(^|\s)//.*$', '', IMPORT_JS.sub('', source), flags=re.M)
    for file, alias in IMPORT_JS.findall(source):
        module = (path.parent / file).resolve()
        if module not in module_names:
            errors.append(f'{path.relative_to(ROOT)}: imports {file}, which does not exist')
            continue
        asked = set(re.findall(rf'(?<![\w.]){alias}\.(\w+)', code))
        for name in sorted(asked - module_names[module]):
            errors.append(f'{path.relative_to(ROOT)}: {alias}.{name} does not exist in {module.name}')
        if not asked:
            errors.append(f'{path.relative_to(ROOT)}: {alias} is imported but not used')

# 26. The network, Bluetooth, battery, players, login and the sound server are
# asked in components/services only (CONTRIBUTING.md). The tray pill shows the
# tray's own items, so it reads them itself.
for path in qml_files:
    name = path.relative_to(ROOT).as_posix()
    if name.startswith(('components/services/', 'tests/')) or name == 'components/tray/SystemTrayPill.qml':
        continue
    for module in re.findall(r'^import (Quickshell\.(?:Networking|Bluetooth|Services\.\w+))', path.read_text(encoding='utf-8'), re.M):
        errors.append(f'{name}: imports {module}, which belongs in components/services')

if warnings:
    for warning in warnings:
        print(f'WARN: {warning}')

if errors:
    for error in errors:
        print(f'ERROR: {error}')
    print(f'Static validation failed: {len(errors)} issue(s).')
    sys.exit(1)

print('Static validation passed.')
print('Note: this does not parse or execute QML; run qmllint/qs on the target system.')

