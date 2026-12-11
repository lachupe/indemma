#!/usr/bin/env python3
"""Write avatar metadata without decoding or changing PNG pixel data."""
import json
import re
import struct
import zlib
from pathlib import Path

import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = Path(store_paths.ROOT)

def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)

def annotate(path, metadata):
    raw = path.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Not a PNG: {path}")
    result = bytearray(raw[:8])
    offset = 8
    keys = {"mume.avatar", "race", "sex", "class", "variation", "subrace", "style"}
    while offset < len(raw):
        length = struct.unpack(">I", raw[offset:offset + 4])[0]
        kind = raw[offset + 4:offset + 8]
        data = raw[offset + 8:offset + 8 + length]
        original = raw[offset:offset + 12 + length]
        offset += 12 + length
        if kind in (b"tEXt", b"iTXt") and data.split(b"\0", 1)[0].decode("latin1") in keys:
            continue
        if kind == b"IEND":
            values = {"mume.avatar": json.dumps(metadata, ensure_ascii=True)}
            values.update({key: str(metadata[key]) for key in keys - {"mume.avatar"}})
            for key, value in sorted(values.items()):
                result.extend(chunk(b"tEXt", key.encode("latin1") + b"\0" + value.encode("latin1")))
        result.extend(original)
    tmp = path.with_suffix(".metadata-tmp")
    tmp.write_bytes(result)
    tmp.replace(path)
    sidecar = path.with_suffix(".json")
    sidecar.write_text(json.dumps(metadata, indent=2) + "\n")

def main():
    plan = json.loads((ROOT / "assets/ui/avatars/prompts.json").read_text())
    entries = []
    for asset in plan["assets"]:
        if asset["status"] != "generated":
            continue
        metadata = {"schema": 1, "id": asset["id"], "race": asset["race"],
                    "subrace": asset.get("subrace", ""), "sex": asset["sex"],
                    "class": asset["class_id"], "variation": asset["variation"],
                    "style": asset.get("style", ""), "image": asset["path"]}
        if asset.get("body"):
            # The player body made from the same individual (FEAT.110): the profile picks this portrait with it.
            metadata["body"] = asset["body"]
        annotate(ROOT / asset["path"], metadata)
        entries.append(metadata)
    (ROOT / "assets/ui/avatars/index.json").write_text(json.dumps({"schema": 1, "avatars": entries}, indent=2) + "\n")
    delivered = {entry["image"] for entry in entries}
    legacy_count = 0
    for path in (ROOT / "assets/ui/avatars").rglob("*.png"):
        relative = path.relative_to(ROOT).as_posix()
        if relative in delivered:
            continue
        match = re.fullmatch(r"(?:(?:gentle|elvish|hardened)-)?(male|female)-(\d+)\.png", path.name)
        if not match:
            raise ValueError(f"Unclassified avatar: {path}")
        race, class_id = path.parts[-3:-1]
        annotate(path, {"schema": 1, "id": f"legacy--{race}--{class_id}--{path.stem}",
                        "race": race, "subrace": "zaugurz" if race == "zaugurz" else "",
                        "sex": match[1], "class": class_id, "variation": int(match[2]),
                        "style": "legacy", "image": relative, "catalogued": False})
        legacy_count += 1
    print(f"Annotated {len(entries)} catalogue PNGs and {legacy_count} retained earlier PNGs; wrote sidecars plus index.json")

if __name__ == "__main__":
    main()
