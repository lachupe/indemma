#!/usr/bin/env python3
"""One-off (FEAT.109, 2026-10-24): the positions of the retired generated layers written into the hand layer.

    ./run.sh --headless --script data/world/readings/retired/dump_layers.gd -- --out=$SCRATCH/pandora_v4.json
    python3 data/world/readings/retired/apply_into_hand.py $SCRATCH/pandora_v4.json [--dry]

The dump is pandora.json, readings_ways.json and pandora_surface.json read as a load read them (schema 4, the space ids
of today) and merged in MapOverlay.DEFAULTS' order (the ways reading over Pandora, the surface over both). Every field
of a room or a space they set goes into data/overlays/layout_hand.json as an ordinary line of it, ONLY where the hand
layer does not set that field already (the user, 2026-10-24: "Where there is newer hand layer, do not apply"); a keyed
field (`boundaries`, `place`, `portals` ...) side by side. A field a shipped layer over them sets
(readings_places_over.json, relief_climbs.json, relief_scale.json) is left out: theirs resolved, and still does. A line
with `evidence` keeps it behind "from Pandora 2015 (pandora.json, retired 2026-10-24): " (or the ways reading's item);
the bare values (elevation, region, masonry, sky, ways ...) are named in the room's `note`; a space's in its `note`.
`origin` stays what the layer said ("pandora", "reading", "hand"): code reads it (storeys, the bake's story).
Kept as the record of the move; it is not run again.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import place_by_hand  # noqa: E402

KEYED = ("boundaries", "door_leaves", "door_looks", "side_kinds", "place", "fingerprints", "portals")
ABOVE = ("readings_places_over.json", "relief_climbs.json", "relief_scale.json")
DAY = "retired 2026-10-24"


def origin_text(layer, value):
    if layer == "readings_ways.json":
        found = re.search(r"readings:moria-ways: (?:slope )?([A-Z]+\d+)", value.get("evidence", "") if isinstance(value, dict) else "")
        return "from ways reading %s (readings_ways.json, %s)" % (found.group(1) if found else "", DAY) if found \
            else "from the ways reading (readings_ways.json, %s)" % DAY
    if layer == "pandora_surface.json":
        return "from Pandora 2015 (pandora_surface.json, %s)" % DAY
    return "from Pandora 2015 (pandora.json, %s)" % DAY


def source_of(layers, group, key, field):
    """The layer whose value of `field` resolved: the last that sets it."""
    for name in ("pandora_surface.json", "readings_ways.json", "pandora.json"):
        if field in layers[name][group].get(key, {}):
            return name
    return "pandora.json"


def stamped(value, origin):
    if isinstance(value, dict) and isinstance(value.get("evidence"), str):
        value = dict(value)
        value["evidence"] = "%s: %s" % (origin, value["evidence"])
    return value


def main():
    dump = json.load(open(sys.argv[1]))
    dry = "--dry" in sys.argv
    merged, layers = dump["merged"], dump["layers"]
    hand_path = os.path.join(ROOT, "data", "overlays", "layout_hand.json")
    hand = json.load(open(hand_path))
    above = {}
    for name in ABOVE:
        above[name] = json.load(open(os.path.join(ROOT, "data", "overlays", name))).get("rooms", {})
    # A room another shipped layer (or the hand) gives a `note` keeps that note as it resolves: the provenance of bare values
    # goes into a hand note only where none other says one (a note is what a prop's evidence shows, MapOverlay.evidence_of()).
    noted = set()
    for name in sorted(os.listdir(os.path.join(ROOT, "data", "overlays"))):
        if name.endswith(".json") and name not in ("layout_hand.json", "found.json"):
            rooms = json.load(open(os.path.join(ROOT, "data", "overlays", name))).get("rooms") or {}
            noted.update(k for k, v in rooms.items() if isinstance(v, dict) and "note" in v)
    counts = {"rooms": 0, "notes_left_to_another_layer": 0, "room_fields": 0, "room_skipped_hand": 0, "room_skipped_above": 0, "spaces": 0,
              "space_fields": 0, "space_skipped_hand": 0, "space_skipped_equal": 0, "room_skipped_equal": 0}
    differ = []
    for group in ("rooms", "spaces"):
        unit = "room" if group == "rooms" else "space"
        for key in sorted(merged[group]):
            entry = merged[group][key]
            mine = hand[group].get(key, {})
            new = dict(mine)
            named = {}
            for field in sorted(entry):
                value = entry[field]
                layer = source_of(layers, group, key, field)
                own = layers[layer][group].get(key, {})
                origin = origin_text(layer, value if isinstance(value, dict) and "evidence" in value else own.get("local", own.get("position", {})))
                if group == "rooms" and any(field in above[name].get(key, {}) for name in ABOVE):
                    counts["room_skipped_above"] += 1
                    continue
                if field == "note":
                    continue  # written below, with the provenance
                if field in KEYED and isinstance(value, dict):
                    side = dict(mine.get(field, {}))
                    for part in sorted(value):
                        if part in side:
                            counts[unit + ("_skipped_equal" if side[part] == value[part] else "_skipped_hand")] += 1
                            if side[part] != value[part]:
                                differ.append((key, field + "." + part))
                            continue
                        side[part] = stamped(value[part], origin)
                        counts[unit + "_fields"] += 1
                        named.setdefault(origin, []).append(field + "." + part)
                    new[field] = side
                    continue
                if field == "local" and group == "rooms" and key not in hand["spaces"].get(value.get("space"), {}).get("rooms", [key]):
                    # The hand took the room out of that space (the Zaugurz Outpost's 8624, MAPEDIT.55): no place in it.
                    counts["room_skipped_hand"] += 1
                    differ.append((key, "local (not in the hand's space)"))
                    continue
                if field == "local" and isinstance(mine.get("local"), dict) and "at" not in mine["local"] \
                        and mine["local"].get("space") == value.get("space"):
                    # The hand named the space alone (a size made there): the place is not the hand's.
                    new["local"] = stamped(value, origin)
                    counts[unit + "_fields"] += 1
                    continue
                if field in mine:
                    same = mine[field] == value or (isinstance(mine[field], dict) and isinstance(value, dict)
                        and mine[field].get("at") == value.get("at") and mine[field].get("cells") == value.get("cells")
                        and mine[field].get("space") == value.get("space"))
                    counts[unit + ("_skipped_equal" if same else "_skipped_hand")] += 1
                    if not same:
                        differ.append((key, field))
                    continue
                new[field] = stamped(value, origin)
                counts[unit + "_fields"] += 1
                if not (isinstance(value, dict) and "evidence" in value):
                    named.setdefault(origin, []).append(field)
            said = entry.get("note")
            if said is not None and "note" not in mine and not (group == "rooms" and any("note" in above[n].get(key, {}) for n in ABOVE)):
                named.setdefault(origin_text(source_of(layers, group, key, "note"), {}), [])
            if group == "rooms" and said is None and (key in noted or "note" in mine) and named:
                counts["notes_left_to_another_layer"] += 1
                named = {}
            if named or (said is not None and "note" not in mine):
                parts = ["%s%s" % (origin, (": " + ", ".join(fields)) if fields else "") for origin, fields in sorted(named.items())]
                text = "; ".join(parts)
                if said is not None and "note" not in mine:
                    # A room's note as it resolved, word for word (a prop shows it as its evidence); a space's with its origin.
                    if group == "rooms":
                        text = said
                    else:
                        text = "%s -- %s" % (text, said) if text else "%s: %s" % (origin_text("pandora.json", {}), said)
                    counts[unit + "_fields"] += 1
                if "note" in mine:
                    counts["notes_left_to_another_layer"] += 1
                elif text:
                    new["note"] = text
            if new != mine:
                hand[group][key] = new
                counts[group] += 1
    for line in differ:
        print("hand differs, hand kept: %s %s" % line)
    print(json.dumps(counts))
    if not dry:
        place_by_hand.write_layer(hand)


if __name__ == "__main__":
    main()
