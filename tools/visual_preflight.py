"""Read-only preflight in an already imported Godot source tree, NOT a release gate.

Python 3.11+; run from the project root: python -B tools/visual_preflight.py [path/to/routes.tsv]
Optional routes are a sample from tests/live_art_routes.gd. Neither backup art nor
a dynamic name is classified as disposable by this check. No editor or exporter.
"""
import csv
import hashlib
import re
import sys
from fnmatch import fnmatchcase
from pathlib import Path


def check(ok, message):
    if not ok:
        raise SystemExit("FAIL: " + message)


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "md5").hexdigest()


def main(route_file=None):
    base = Path.cwd().resolve()
    preset = Path("export_presets.cfg").read_text("utf-8-sig").split("[preset.0.options]")[0]
    options = dict(re.findall(r'^(\w+)="([^"]*)"', preset, re.M))
    check(options["platform"] == "Windows Desktop" and options["export_filter"] == "all_resources",
          "recheck the Windows export scope")
    ignored = {s.strip() for s in options["exclude_filter"].split(",")}
    check({folder + "/*" for folder in ("captures", "tests", "tools", "dist", "docs")} <= ignored,
          "source-only directory no longer excluded")
    data = "data/baseline.json"
    check(any(fnmatchcase(data, pattern.strip()) for pattern in options["include_filter"].split(",")),
          "missing game data include")
    files = {}
    for folder in ("scenes", "assets", "ui", "scripts", "data"):
        for path in Path(folder).rglob("*"):
            if not path.is_file():
                continue
            key = path.as_posix()
            check(path.resolve().is_relative_to(base) and path.name != ".gdignore", key)
            check(not any(fnmatchcase(key, pattern) for pattern in ignored), "excluded: " + key)
            files[key] = path
    check(data in files, data)
    sources = [p for p in files.values() if p.suffix in {".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc"}]
    declared, literals, templates = {}, set(), set()
    for path in sources + [Path("project.godot"), Path("export_presets.cfg")]:
        text = path.read_text("utf-8-sig")
        for name in re.findall(r"^class_name\s+(\w+)", text, re.M):
            check(name not in declared, "duplicate class " + name)
            declared[name] = path.as_posix()
        for ref in re.findall(r"""["']\*?res://([^"'\n]+)["']""", text):
            if "%s" in ref or ref.endswith("/"):
                templates.add(ref)
                continue
            check(ref in files, f"{path}: unresolved literal {ref} (including case)")
            literals.add(ref)
    cache = Path(".godot/global_script_class_cache.cfg").read_text("utf-8-sig")
    loaded = dict(re.findall(r'"class": &"(\w+)",.*?"path": "res://([^"]+)"', cache, re.S))
    for name, rel in declared.items():
        check(loaded.get(name) == rel, "stale class-cache path: " + name)
    print(f"SOURCE {len(literals)} literal targets; {len(declared)} class paths; {len(templates)} dynamic formats/prefixes (not enumerated)")
    media = {name for name, p in files.items() if p.suffix in {".png", ".svg", ".wav"}}
    check(media and media == {k[:-7] for k in files if k.endswith(".import")}, "review changed import/source pairs or new formats")
    # This project uses one ctex/sample per file. Multiple GPU variants need another check.
    for key in sorted(media):
        raw = files[key + ".import"].read_text("utf-8-sig")
        paths = re.findall(r'^path="res://(\.godot/imported/[\w.-]+)"', raw, re.M)
        check(len(paths) == 1 and f'source_file="res://{key}"' in raw
              and f'dest_files=["res://{paths[0]}"]' in raw, "review import mapping: " + key)
        target = Path(paths[0])
        info = target.with_suffix(".md5")
        for path in (target, info):
            check(path.resolve().is_relative_to(base) and path.is_file(), "missing local cache: " + key)
        meta = info.read_text("utf-8-sig")
        check(f'source_md5="{digest(files[key])}"' in meta and f'dest_md5="{digest(target)}"' in meta,
              "stale source/import digest: " + key)
    print(f"CACHE {len(media)} matched media pairs, including fallbacks; not an active count")
    if route_file:
        used, sampled = set(), 0
        with Path(route_file).open(encoding="utf-8-sig", newline="") as f:
            for row in csv.DictReader(f, delimiter="\t"):
                sampled += bool(row["primary"])
                for field in ("primary", "other", "frame"):
                    for slot in filter(None, row[field].split("|")):
                        key = slot.split("@")[0].split(":")[-1]
                        check(key in media, f'{row["id"]}: {key} not imported')
                        used.add(key)
        check(sampled, "empty sample")
        print(f"ROUTES {sampled} rows; {len(used)} distinct sampled media files; no listed_png or old_evidence substitutions")
    print("PASS: source preflight only; no export, installation or visual approval")


if __name__ == "__main__":
    main(*sys.argv[1:])
