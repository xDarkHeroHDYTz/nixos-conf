#!/usr/bin/env python3
import json
import os
import pathlib
import sys
import tempfile

LINE_UNION = {"dynamicFilteringString", "hostnameSwitchesString"}


def union_lines(declared, current):
    out = dict.fromkeys(
        line.strip()
        for source in (declared, current)
        for line in (source or "").split("\n")
        if line.strip()
    )
    return "\n".join(out) + ("\n" if out else "")


def merge(declared, current):
    out = dict(current)
    for key, value in declared.items():
        if key in LINE_UNION and isinstance(current.get(key), str):
            out[key] = union_lines(value, current[key])
        elif key == "selectedFilterLists" and isinstance(current.get(key), list):
            out[key] = list(current[key]) + [x for x in value if x not in current[key]]
        else:
            out[key] = value
    return out


def merge_profile(profile, declared):
    path = (
        pathlib.Path.home()
        / ".librewolf"
        / profile
        / "browser-extension-data"
        / "uBlock0@raymondhill.net"
        / "storage.js"
    )
    try:
        current = json.loads(path.read_text()) if path.exists() else {}
        if not isinstance(current, dict):
            raise ValueError("storage.js no es un objeto JSON")
    except Exception as error:
        print(f"ubo-merge: {profile}: archivo ilegible, no se toca ({error})")
        return
    merged = merge(declared, current)
    if merged == current:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=".storage.", suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as handle:
            json.dump(merged, handle, separators=(",", ":"))
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def main():
    if len(sys.argv) != 2:
        print(f"uso: {sys.argv[0]} <declared-json>", file=sys.stderr)
        return 2
    declared = json.loads(sys.argv[1])
    if not isinstance(declared, dict):
        raise ValueError("declared debe ser un objeto JSON")
    for profile, profile_declared in declared.items():
        merge_profile(profile, profile_declared)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
