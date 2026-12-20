"""Rank scenery mentioned on room cards' Missing lines. Run python3 tools/missing_scenery.py."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from bake.shared import keys, mapxml, world_io
from tools.room_record_checks import singular


DIRECTION = re.compile(r"\b(?:north|east|south|west|up|down)\b")
EFFECT = re.compile(r"\b(?:light|heavy|thick|thin|sparse|dense) (?:everywhere|ground|ceiling)$")
OMIT = set("a an and as at built by dark dim dull everywhere far from gloomy ground here in into it light near none of on open or other over side the through to with".split())
COMPOUNDS = ("cliff top", "cliff foot", "valley floor", "river bank", "pier pillar")


def nouns(label):
    text = re.sub(r"\([^)]*\)", "", label.lower()).split(" drawn as ")[0].strip()
    if "→" in text:
        text = text.split("→", 1)[0].strip()
    if EFFECT.search(text):
        return set()
    text = DIRECTION.sub(" ", text)
    found = set()
    for part in re.split(r"\s+(?:and|or)\s+|[,;/]", text):
        phrase = re.split(r"\b(?:of|at|with|on|by|in|into|from|through|over|under|along|beside|behind|above|below)\b", part)[0]
        words = re.findall(r"[^\W\d_]+", phrase)
        if not words or words[-1] in OMIT:
            continue
        words[-1] = singular(words[-1])
        compound = " ".join(words[-2:])
        found.add(compound if compound in COMPOUNDS else words[-1])
    return found


def census(rooms):
    hits, disagreements = defaultdict(set), defaultdict(set)
    for key, card in rooms.items():
        for label in card.get("m", []):
            for noun in nouns(label):
                hits[noun].add(key)
                if "(DISAGREE)" in label:
                    disagreements[noun].add(key)
    return [(noun, hits[noun], disagreements[noun]) for noun in sorted(hits, key=lambda n: (-len(hits[n]), n))]


def registry_status(noun, kinds):
    key = noun.replace(" ", "_")
    seen = set()
    while key in kinds and key not in seen:
        seen.add(key)
        row = kinds[key]
        if row["decision"] != "alias":
            return row["decision"] + (" / " + row["queue"] if row.get("queue") else "")
        key = row["to"]
    return "unmatched"


def report(notes, ids, kinds, inspect, water):
    rooms = notes["rooms"]
    ranked = census(rooms)
    yield "# Missing scenery by room"
    yield ""
    yield f"The room notes snapshot `{notes['made']}` has {sum(bool(c.get('m')) for c in rooms.values()):,} cards with a Missing line."
    yield "Each room counts once per noun. The disagreement column counts rooms where the card says something different was drawn."
    yield "Nouns are estimates from phrase endings. Effect labels and placeholders are filtered. Registry matches use exact names and aliases."
    yield "A mention can describe terrain, a view, a placement problem or an asset gap. An unmatched noun alone does not establish a missing model."
    for title, rows in (("Most frequent nouns", ranked[:50]),
                        ("Registry entries awaiting models", [r for r in ranked if registry_status(r[0], kinds) == "none / models"][:50])):
        yield ""
        yield "## " + title
        yield ""
        yield "| Noun | Rooms | Disagreements | Registry decision | Example rooms |"
        yield "|---|---:|---:|---|---|"
        for noun, hits, wrong in rows:
            examples = sorted((ids.get(k, k) for k in hits), key=lambda x: (not x.isdigit(), len(x), x))[:5]
            yield f"| {noun} | {len(hits)} | {len(wrong)} | {registry_status(noun, kinds)} | {', '.join(examples)} |"
    yield ""
    yield "## Water cross-check"
    yield ""
    yield "A room assigned a baked water reach can still mention a different water feature. These overlaps warrant a check of the card logic."
    yield ""
    yield "| Noun | Rooms | Already assigned a water reach |"
    yield "|---|---:|---:|"
    for noun, hits, wrong in ranked:
        if noun in {"river", "stream", "brook", "pond", "lake", "pool", "spring"}:
            yield f"| {noun} | {len(hits)} | {sum(ids.get(k) in water for k in hits)} |"
    if inspect:
        yield ""
        yield "## Checked cards"
        yield ""
        by_id = {i: k for k, i in ids.items()}
        for i in inspect:
            key = by_id[i]
            labels = rooms.get(key, {}).get("m", [])
            yield f"- {i} ({key}) — {', '.join(labels) or 'No Missing line'}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--world", type=Path, default=ROOT / "data/world")
    parser.add_argument("--map", default=mapxml.default_map())
    parser.add_argument("--inspect", nargs="*", default=[])
    args = parser.parse_args()
    world = world_io.as_folder(args.world)
    notes = world.parsed("room_notes.json.gz")
    kinds = json.loads((ROOT / "data/props/registry.json").read_text(encoding="utf-8"))["kinds"]
    ids = {key: str(i) for i, key in keys.overlay_keys(mapxml.read_map(args.map)).items()}
    unknown = set(args.inspect) - set(ids.values())
    if unknown:
        parser.error("Unknown map rooms " + ", ".join(sorted(unknown)))
    print("\n".join(report(notes, ids, kinds, args.inspect, world.parsed("water.json")["rooms"])))


if __name__ == "__main__":
    main()
