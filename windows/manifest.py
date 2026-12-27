"""Writes update.json, which DynoShell reads to find out about a new version. usage: manifest.py <DynoShell.exe> <update.json>
The notes are those of docs/RELEASES.md; its newest version has to be the one in windows/VERSION."""
import hashlib
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def plain(text):
    """Markdown to the lines the Updates page shows."""
    text = re.sub(r"\n +(?=\S)", " ", text)  # a line that goes on
    text = re.sub(r"\[([^]]*)\]\([^)]*\)", r"\1", text).replace("**", "").replace("`", "")
    return "\n".join(line for line in text.splitlines() if line.startswith("- "))


def versions(text):
    parts = re.split(r"(?m)^## (\d[\d.]*) - (\d{4}-\d\d-\d\d).*$", text)
    # Only what is good news: "Known problems" are fixed by the next one.
    return [{"version": number, "date": date, "notes": plain(re.split(r"(?m)^### Known problem", body)[0])}
            for number, date, body in zip(parts[1::3], parts[2::3], parts[3::3])]


def manifest(program):
    version = (HERE / "VERSION").read_text(encoding="utf-8").strip()
    known = versions((HERE.parent / "docs" / "RELEASES.md").read_text(encoding="utf-8"))
    if known[0]["version"] != version or not known[0]["notes"]:
        raise SystemExit(f"windows/VERSION is {version}, but the newest in docs/RELEASES.md is {known[0]['version']}")
    if f"in {version}\n" not in (HERE / "RELEASE.md").read_text(encoding="utf-8"):
        raise SystemExit(f"windows/RELEASE.md says nothing about {version}")
    data = Path(program).read_bytes()
    return {"version": version, "date": known[0]["date"], "size": len(data), "sha256": hashlib.sha256(data).hexdigest(), "versions": known}


if __name__ == "__main__":
    Path(sys.argv[2]).write_text(json.dumps(manifest(sys.argv[1]), ensure_ascii=False, indent=1), encoding="utf-8")
    print(Path(sys.argv[2]).read_text(encoding="utf-8")[:1500])
