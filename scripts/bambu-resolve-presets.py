#!/usr/bin/env python3
"""Resolve Bambu Studio presets into flat JSON files the Bambu Studio CLI can load.

The CLI does not follow a preset's "inherits" chain, so a system preset loaded as-is
comes out with defaults instead of its real values (200 mm bed, PLA, 45 C plate).
This walks the chain (user presets first, then system) and writes the merged result.

Usage: bambu-resolve-presets.py <out_dir> [--machine NAME] [--process NAME] [--filament NAME]
Names default to the presets currently selected in Bambu Studio (BambuStudio.conf).
Prints the three output paths, one per line: machine, process, filament.
"""
import argparse
import glob
import json
import os
import sys


def bambu_dir():
    for d in (os.path.join(os.environ.get("APPDATA", ""), "BambuStudio"),
              os.path.expanduser("~/Library/Application Support/BambuStudio"),
              os.path.expanduser("~/.config/BambuStudio")):
        if os.path.isfile(os.path.join(d, "BambuStudio.conf")):
            return d
    sys.exit("BambuStudio.conf not found")


def selected_presets(root):
    text = open(os.path.join(root, "BambuStudio.conf"), encoding="utf-8").read()
    conf, _ = json.JSONDecoder().raw_decode(text)  # file has a trailing checksum line
    p = conf.get("presets", {})
    return p.get("machine"), p.get("process"), (p.get("filaments") or [None])[0]


def finder(root, cat):
    dirs = sorted(glob.glob(os.path.join(root, "user", "*", cat))) + \
           sorted(glob.glob(os.path.join(root, "user", "*", cat, "base"))) + \
           [os.path.join(root, "system", "BBL", cat)]

    def find(name):
        for d in dirs:
            p = os.path.join(d, name + ".json")
            if os.path.isfile(p):
                return p
        sys.exit(f"{cat} preset not found: {name}")
    return find


def resolve(find, name):
    d = json.load(open(find(name), encoding="utf-8"))
    parent = d.get("inherits")
    if parent:
        merged = resolve(find, parent)
        merged.update(d)
        d = merged
    return d


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out_dir")
    ap.add_argument("--machine")
    ap.add_argument("--process")
    ap.add_argument("--filament")
    a = ap.parse_args()
    root = bambu_dir()
    sel = selected_presets(root)
    names = (a.machine or sel[0], a.process or sel[1], a.filament or sel[2])
    os.makedirs(a.out_dir, exist_ok=True)
    for cat, name in zip(("machine", "process", "filament"), names):
        if not name:
            sys.exit(f"no {cat} preset given or selected in Bambu Studio")
        d = resolve(finder(root, cat), name)
        d.pop("inherits", None)
        d["name"] = name
        out = os.path.join(a.out_dir, cat + ".json")
        json.dump(d, open(out, "w", encoding="utf-8"), indent=1)
        print(out)


if __name__ == "__main__":
    main()
