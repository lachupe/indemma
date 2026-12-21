"""Rank scenery mentioned on room cards' Missing lines. Run python3 tools/missing_scenery.py."""
import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.props import amounts, registry
from bake.shared import keys, mapxml, world_io
from bake.shared.paths import ROOT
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
    text = re.sub(r"\bpillars? of (?:a |the )?pier\b", "pier pillar", text)
    text = re.sub(r"\b(?:tangled|hanging|standing|lying|attached|covered|growing) (?=(?:in|on|from|by|over|into)\b)", "", text)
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
    row = registry.final(kinds, noun.replace(" ", "_"))
    if row is None:
        return "unmatched"
    return row["decision"] + (" / " + row["queue"] if row.get("queue") else "")


def model_candidates(items, kinds, ids):
    hits = defaultdict(set)
    for key, readings in items.items():
        if key not in ids:
            continue
        for item in readings.values():
            if item.get("fixed") != "fixed" or item.get("place") == "far" or item.get("verdict") == "mismap":
                continue
            kind = item["kind"].strip().lower().replace("-", "_").replace(" ", "_")
            row = registry.final(kinds, kind)
            if row and row["decision"] == "none" and row.get("queue") == "models":
                hits[kind].add(key)
    return sorted(hits.items(), key=lambda pair: (-len(pair[1]), pair[0]))


def examples(hits, ids):
    samples = sorted((ids.get(k, k) for k in hits), key=lambda x: (not x.isdigit(), len(x), x))[:5]
    return ", ".join(samples)


def report(notes, ids, kinds, inspect, water, readings):
    rooms = notes["rooms"]
    ranked = census(rooms)
    yield "# Missing scenery by room"
    yield ""
    yield f"The room notes snapshot `{notes['made']}` has {sum(bool(c.get('m')) for c in rooms.values()):,} cards with a Missing line."
    yield "Each room counts once per noun. The disagreement column counts rooms where the card says something different was drawn."
    yield "Nouns are estimates from phrase endings. Effect labels and placeholders are filtered. Registry matches use exact names and aliases."
    yield "A mention can describe terrain, a view, a placement problem or an asset gap. An unmatched noun alone does not establish a missing model."
    yield ""
    yield "## Most frequent nouns"
    yield ""
    yield "| Noun | Rooms | Disagreements | Registry decision for this word | Example rooms |"
    yield "|---|---:|---:|---|---|"
    for noun, hits, wrong in ranked[:50]:
        yield f"| {noun} | {len(hits)} | {len(wrong)} | {registry_status(noun, kinds)} | {examples(hits, ids)} |"
    yield ""
    yield "## Model candidates from the prop readings"
    yield ""
    yield "These counts use fixed objects in the map with a registry decision of `none` in the models queue. They exclude distant views and mismatches. Other systems or hand placements can still draw the object."
    yield ""
    yield "| Prop kind | Rooms | Example rooms |"
    yield "|---|---:|---|"
    for kind, hits in model_candidates(readings, kinds, ids)[:50]:
        yield f"| {kind} | {len(hits)} | {examples(hits, ids)} |"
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
    parser.add_argument("--world", type=Path, default=Path(ROOT) / "data/world")
    parser.add_argument("--map", default=mapxml.default_map())
    parser.add_argument("--inspect", nargs="*", default=[])
    args = parser.parse_args()
    world = world_io.as_folder(args.world)
    notes = world.parsed("room_notes.json.gz")
    kinds = registry.load()
    ids = {key: str(i) for i, key in keys.overlay_keys(mapxml.read_map(args.map)).items()}
    unknown = set(args.inspect) - set(ids.values())
    if unknown:
        parser.error("Unknown map rooms " + ", ".join(sorted(unknown)))
    print("\n".join(report(notes, ids, kinds, args.inspect, world.parsed("water.json")["rooms"], amounts.load_rr7())))


if __name__ == "__main__":
    main()
