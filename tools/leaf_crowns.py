import argparse
import hashlib
import json
import math
import re
import sys
from pathlib import Path

import leaf_sheets
import numpy as np
import texture_imports

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared import paths
from tools import level_error, wood_levels

ROOT = Path(paths.ROOT)
OUT = ROOT / "assets/props/leaf-crowns"
PROVENANCE = ROOT / "data/asset-provenance.json"
PACK = "leaf-crowns"
SPECIES = {
    "apple": "Orchard_Apple_Tree_B",
    "apple_a": "Orchard_Apple_Tree_A",
    "apple_c": "Orchard_Apple_Tree_C",
    "oak": "Tree_Broad_Oak",
    "ancient": "Tree_Ancient_Giant",
    "ash": "Tree_Ash",
    "beech": "Tree_Beech",
    "birch": "Tree_Birch",
    "elm": "Tree_Elm",
    "fir": "Tree_Fir",
    "holly": "Tree_Holly",
    "mirkwood": "Tree_Mirkwood_Oak",
    "pine": "Tree_Pine",
    "poplar": "Tree_Slender_Poplar",
    "willow": "Tree_Willow",
    "yew": "Tree_Yew",
    "young": "Tree_Young_Broadleaf",
    "young_fir": "Tree_Young_Fir",
}
LEVELS = ROOT / "src/runtime/rooms/nature_meshes.gd"
MIDDLE_PIXELS = float(re.search(r"^const LEVEL_PIXELS: Array\[float\] = \[([\d.]+)", LEVELS.read_text(), re.M)[1])
REACH = 2
RESTORE = {"apple": (0.893028, -0.559411), "oak": (-0.166381, 0.020799)}


def checked_packet(path, source):
    data = json.loads(path.read_text())
    texture = data["texture"]
    if "res://" + texture != source.removesuffix(".glb") + "_Image_0.jpg":
        raise ValueError(f"{path}: wrong bark texture {texture} for {source}")
    for part in ("wood", "leaves"):
        arrays = data[part]
        count = len(arrays["p"]) // 3
        indices = arrays["i"]
        if not indices or len(indices) % 3 or any(type(i) is not int or not 0 <= i < count for i in indices):
            raise ValueError(f"{path}: invalid {part} triangles")
        widths = {"p": 3, "n": 3, "uv": 2}
        if part == "leaves" or "c" in arrays:
            widths["c"] = 4
        for key, width in widths.items():
            values = arrays[key]
            if len(values) != count * width or not all(map(math.isfinite, values)):
                raise ValueError(f"{path}: invalid {part} {key}")
    return data


def arrays(part):
    return tuple(np.array(part[key]).reshape(-1, width) for key, width in (("p", 3), ("n", 3), ("uv", 2), ("i", 3)))


def middle_wood(near, authored):
    """The middle wood of a tree and its error in metres, on a tree `MIDDLE_PIXELS` high: the authored one where that is under
    a pixel and leaves no place of the near wood, such as the top, more than `REACH` pixels away, else one drawn so."""
    points, normals, uv, triangles = arrays(near["wood"])
    rough, _, _, other = arrays(authored["wood"])
    heights = np.concatenate([np.array(part["p"])[1::3] for part in (near["wood"], near["leaves"])])
    most = float(np.ptp(heights)) / MIDDLE_PIXELS
    reach = REACH * most
    error = level_error.between(points[triangles], rough[other], points[triangles], rough[other])
    if error <= most and level_error.farthest(points[triangles], rough[other]) <= reach:
        return authored["wood"], error
    return wood_levels.middle(points, normals, uv, triangles, most, reach)


def prepare(folder, keys):
    pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
    jobs = []
    woods = {}
    atlases = {}
    for key in keys:
        stem = SPECIES[key]
        entry, = [e for e in pieces.values() if Path(e.get("path", "")).stem == stem]
        source = entry["path"]
        near = folder / ("model" if key in RESTORE else key) / f"{key}.json"
        middle = "oak_mid2" if key == "oak" else f"{key}_mid"
        mid = folder / middle / f"{middle}.json"
        first, second = (checked_packet(path, source) for path in (near, mid))
        atlas = Path(first["atlas"]).name
        if not atlas.endswith(".png") or Path(second["atlas"]).name != atlas:
            raise ValueError(f"{key}: unmatched atlas")
        pixels = (near.parent / atlas).read_bytes()
        if atlases.setdefault(atlas, pixels) != pixels:
            raise ValueError(f"{key}: conflicting atlas {atlas}")
        for part in ("wood", "leaves"):
            if len(second[part]["i"]) >= len(first[part]["i"]):
                raise ValueError(f"{key}: {part} middle must have fewer indices than near")
        distant = folder / f"{key}_far" / f"{key}_far.json"
        if distant.exists():
            third = checked_packet(distant, source)
            if Path(third["atlas"]).name != atlas:
                raise ValueError(f"{key}: unmatched distant atlas")
        wood, error = middle_wood(first, second)
        if wood is None:
            raise ValueError(f"{key}: no wood with fewer triangles than near looks the same at {MIDDLE_PIXELS:.0f} pixels")
        shaped = folder / f"{key}_wood.json"
        woods[shaped] = {"wood": wood}
        x, z = RESTORE.get(key, (0, 0))
        jobs.append(dict(source=source, far=entry.get("lod", [""])[-1], atlas=atlas,
                         near=str(near), middle=str(mid), distant=str(distant) if distant.exists() else "",
                         wood=str(shaped), wood_error=error, x=x, z=z))
    OUT.mkdir(exist_ok=True, parents=True)
    for name, pixels in atlases.items():
        path = OUT / name
        if path.exists() and path.read_bytes() != pixels:
            raise ValueError(f"refusing to overwrite shared atlas {path}")
        if not path.exists():
            path.write_bytes(pixels)
        settings = path.with_suffix(".png.import")
        text = settings.read_text() if settings.exists() else texture_imports.IMPORT
        updated = texture_imports.rewrite(text, False, texture_imports.res_path(path), hq=True)
        if updated != text or not settings.exists():
            texture_imports.write_import(settings, updated)
    for path, packet in woods.items():
        path.write_text(json.dumps(packet) + "\n")
    (folder / "crowns-build.json").write_text(json.dumps(jobs, indent=2) + "\n")


def record(folder):
    jobs = json.loads((folder / "crowns-build.json").read_text())
    catalog = json.loads(PROVENANCE.read_text())
    packs = catalog["packs"]
    pack = next((p for p in packs if p["id"] == PACK), None)
    if pack is None:
        pack = dict(id=PACK, name="Indemma leaf crowns", author="Indemma, derived from the user's Meshy tree kits",
                    license="Original procedural atlases. Tree geometry derives from paid Meshy outputs, user checks licence before publication.",
                    redistribution_allowed=False, attribution_required=False, imported_formats=["res", "png"], added="2026-12-26",
                    notes=["Built by tools/leaf_crowns.py and tools/build_leaf_crowns.gd from authored crown pairs.",
                           "Original source and distance levels in data/props/imported_pieces.json. Existing GLBs and bark sheets retained."],
                    imported=OUT.relative_to(ROOT).as_posix(), files=[])
        packs.append(pack)
    files = {f["path"]: f for f in pack["files"]}
    for job in jobs:
        for path in (OUT / job["atlas"], OUT / (Path(job["source"]).stem + ".res")):
            name = path.relative_to(ROOT).as_posix()
            data = path.read_bytes()
            files[name] = dict(path=name, bytes=len(data), sha256=hashlib.sha256(data).hexdigest())
    pack["files"] = [files[key] for key in sorted(files)]
    PROVENANCE.write_text(json.dumps(catalog, indent="\t", ensure_ascii=False) + "\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("prepare", "record"))
    parser.add_argument("folder", type=Path)
    parser.add_argument("keys", nargs="*")
    args = parser.parse_args()
    folder = args.folder.resolve()
    if args.action == "prepare":
        if not args.keys or not set(args.keys) <= SPECIES.keys():
            parser.error("choose one or more of " + ", ".join(SPECIES))
        prepare(folder, args.keys)
        for job in json.loads((folder / "crowns-build.json").read_text()):
            print(leaf_sheets.told(Path(job["near"])), flush=True)
            count = len(json.loads(Path(job["wood"]).read_text())["wood"]["i"]) // 3
            print(f"{Path(job['near']).stem}: {count} middle wood triangles, {job['wood_error']:.4f} m from the near wood", flush=True)
    elif args.keys:
        parser.error("record uses the prepared build manifest")
    else:
        record(folder)


if __name__ == "__main__":
    main()
