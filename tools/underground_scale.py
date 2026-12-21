import argparse
import gzip
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.inputs import sky
from bake.shared import found_layer, map_seed, paths

ROOT = Path(paths.ROOT)

CLASSES = ("tight", "chamber", "hall", "great")
SIZES = {"small": "tight", "cramped": "tight", "medium": "chamber", "large": "hall", "vast": "great"}
PLACES = {
    "tight": ("crawlspace", "closet", "prison_cell", "niche", "alcove"),
    "chamber": ("chamber", "passage", "tunnel", "room", "cellar"),
    "hall": ("hall", "gate_hall", "throne_room", "colonnade", "amphitheatre", "arena", "ballroom"),
    "great": ("chasm", "abyss", "chasm_bottom"),
}
KIND = {word: size for size, words in PLACES.items() for word in words}
NOUN = r"(?:room|chamber|alcove|hall|cavern|cave|tunnel|passage(?:way)?|shaft|niche|grotto|vault)"
DIRECT = re.compile(r"\b(?:this|the|a|an|in a|in an|you (?:are|stand) in (?:a|an|the))\s+"
                    r"(?:small|tiny|cramped|narrow|vast|immense|enormous|huge|large|spacious)\s+" + NOUN + r"\b", re.I)
SCALE_WORDS = (
    ("tight", r"(?:small|tiny|cramped|narrow|low|confined)"),
    ("great", r"(?:vast|immense|enormous|huge|colossal)"),
    ("hall", r"(?:large|spacious|grand)"),
)
PHRASES = [(size, re.compile(r"\b" + adj + r"\s+(?:\w+\s+)?" + NOUN + r"\b", re.I))
           for size, adj in SCALE_WORDS]
HALL = re.compile(r"\b(?:hall|halls|colonnade|amphitheatre)\b", re.I)
CHASM = re.compile(r"^(?:(?:the|a|an) )?(?:(?:deep|great|vast|bottomless) )?(?:chasm|abyss)\b", re.I)
OPPOSITE = {"east": "west", "west": "east", "north": "south", "south": "north"}


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def place_readings(folder, keys):
    result = defaultdict(list)
    for path in sorted(folder.glob("*.jsonl.gz")):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            for line in handle:
                row = json.loads(line)
                if row["key"] not in keys:
                    continue
                for feature in row.get("features", []):
                    if feature[:2] in (["place", "kind"], ["place", "scale"]) and len(feature) >= 5:
                        _, field, value, basis, quote = feature[:5]
                        size = (SIZES if field == "scale" else KIND).get(value)
                        if size and basis in ("stated", "implied"):
                            result[row["key"]].append((field, value, basis, size, quote))
    return result


def joins(rooms, hints):
    by_id = {str(room.id): room for room in rooms.values()}
    open_sides = set()
    for rid, room in by_id.items():
        for way in room.exits:
            if way.dir not in OPPOSITE or way.door_name or way.door_flags or "DOOR" in way.flags:
                continue
            if len(way.to) == 1 and way.to[0] in by_id:
                open_sides.add((rid, way.dir, way.to[0]))
    neighbours = defaultdict(set)
    for rid, direction, other in open_sides:
        if (other, OPPOSITE[direction], rid) not in open_sides:
            continue
        a, b = by_id[rid], by_id[other]
        if a.coord()[2] != b.coord()[2]:
            continue
        hall = hints.get(a.key, {}).get("ceiling_hall")
        same_hall = hall and hall == hints.get(b.key, {}).get("ceiling_hall")
        name = a.first("name", "")
        if same_hall or (not hall and not hints.get(b.key, {}).get("ceiling_hall")
                         and name == b.first("name") and HALL.search(name)):
            neighbours[a.key].add(b.key)
    return neighbours


def evidence(room, reading, hint, neighbours, override):
    name = room.first("name", "")
    if override:
        yield "author", override, "low", room.key
    for field, value, basis, size, quote in reading:
        if field == "scale" and basis == "stated":
            yield "place.scale", size, "low", [value, quote]
    for size, pattern in PHRASES:
        if pattern.search(name):
            yield "name.size", size, "low", name
    if CHASM.search(name):
        yield "name.chasm", "great", "low", name
    if neighbours:
        yield "joined_hall", "hall", "medium", sorted(neighbours)
    if HALL.search(name):
        yield "name.hall", "hall", "medium", name
    for field, value, basis, size, quote in reading:
        if field == "scale" and basis == "implied":
            yield "place.scale", size, "medium", [value, quote]
    text = " ".join(room.first("description", "").split())
    match = DIRECT.match(text)
    if match:
        for size, pattern in PHRASES:
            if pattern.search(match.group()):
                yield "description", size, "medium", match.group()
    for field, value, basis, size, quote in reading:
        if field == "kind" and size != "chamber":
            yield "place.kind", size, "high" if basis == "implied" else "medium", [value, quote]
    if "ceiling_rise" in hint or hint.get("ceiling_unseen"):
        yield "ceiling", None, "high", hint.get("ceiling_hall") or "height only"


def report(rooms, readings, hints, overrides):
    neighbours = joins(rooms, hints)
    selected, unknowns = {}, {}
    sources, uncertainties, counts = Counter(), Counter(), Counter()
    for key, room in sorted(rooms.items()):
        override = overrides.get(key)
        if key in overrides and override not in CLASSES:
            raise ValueError(f"{key}: unknown scale class {override!r}")
        cues = list(evidence(room, readings.get(key, ()), hints.get(key, {}), neighbours[key], override))
        if not any(item[1] for item in cues):
            for field, value, basis, size, quote in readings.get(key, ()):
                if field == "kind" and size == "chamber":
                    cues.insert(0, ("place.kind", size, "high", [value, quote]))
                    break
        source, size, uncertainty, _ = cues[0] if cues else ("insufficient", None, "high", None)
        conflicts = sorted({value for _, value, _, _ in cues if value and value != size})
        if conflicts and not override:
            uncertainty = "high"
        row = {"id": room.id, "name": room.first("name"), "terrain": room.first("terrain"),
               "class": size, "source": source, "uncertainty": uncertainty, "conflicts": conflicts,
               "evidence": [{"source": origin, "class": value, "detail": detail}
                            for origin, value, _, detail in cues]}
        (selected if size else unknowns)[key] = row
        counts[size or "unknown"] += 1
        sources[source] += 1
        uncertainties[uncertainty] += 1
    return {"counts": {kind: counts[kind] for kind in (*CLASSES, "unknown")},
            "underground": len(rooms), "sources": dict(sources), "uncertainty": dict(uncertainties),
            "unused_overrides": sorted(overrides.keys() - rooms.keys()), "rooms": selected, "unknowns": unknowns}


def build_report(root=ROOT, overrides=None):
    data = root / "data"
    layers = data / "overlays"
    skies = sky.recorded(str(root / found_layer.REL))
    hints = defaultdict(dict)
    authored = {}
    for path in (layers / "readings_ceilings.json", layers / "readings.json",
                 layers / "layout_hand.json", data / "world_overlay.json"):
        for key, entry in read(path)["rooms"].items():
            if "sky" in entry:
                skies[key] = entry["sky"]
            if "scale_class" in entry:
                authored[key] = entry["scale_class"]
            hints[key].update({k: v for k, v in entry.items() if k.startswith("ceiling_")})
    authored.update(overrides or {})
    rooms = {room.key: room for room in map_seed.read(data / "map").rooms
             if sky.sky_of(room.key, room.first("terrain"), skies) == sky.UNDERGROUND}
    return report(rooms, place_readings(data / "world" / "readings", rooms), hints, authored)


def main():
    parser = argparse.ArgumentParser(description="Report underground scale evidence without changing the map.")
    parser.add_argument("--out", type=Path, help="Full JSON report, keyed by stable room key")
    parser.add_argument("--overrides", type=Path, help="JSON object mapping stable room keys to scale classes")
    args = parser.parse_args()
    result = build_report(overrides=read(args.overrides) if args.overrides else {})
    if args.out:
        args.out.write_text(json.dumps(result, indent=1, ensure_ascii=False, sort_keys=True) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in result.items() if k not in ("rooms", "unknowns")}, sort_keys=True))


if __name__ == "__main__":
    main()
