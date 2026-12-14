"""Layer 3 of the layout: the space rules found.json stores (SpaceRulesLoad.for_load's stored branch, tools/found_gd/layout/space_rules_load.gd:
FoundLayer.check against RulesHash.stamp, from_found / as_rules, unheld_entries, fingerprint_of) as the SpaceRules object the layout
reads. The other branches (no found layer, layers or rules changed under it, a live edit) run the space rules themselves, which this
port does not hold: they raise NotStored, saying what to run."""
from __future__ import annotations

import copy
import hashlib

from bake.layout_py import rule_settings
from bake.layout_py.space_ids import is_rejected
from bake.layout_py.space_schema import hand_picks_rooms
from bake.layout_py.godot_values import GodotObject, PackedInt32Array, PackedStringArray, godot_str

STATED_SECTIONS = ("terrain", "regions", "areas", "rooms")
STATED_FIELDS = ("sky", "environment", "building", "region")


class NotStored(RuntimeError):
    pass


def space_rules(settings):
    """SpaceRules.new(null, null): no catalogue, the built-in settings."""
    empty_ints, empty_strings = PackedInt32Array, PackedStringArray
    return GodotObject("SpaceRules", {
        "found_state": {}, "adopted": {}, "unheld": [], "_apart_ids": {}, "_apart_stored": {}, "_apart_listed": {}, "_own_ids": {},
        "apart_by_stored_id": [], "entries": {}, "census": {}, "dropped": [], "elapsed_ms": 0.0, "source": "", "key": "", "_rooms": {},
        "_cells": {}, "_stated": {}, "_ids": empty_strings(), "_index": {}, "_x": empty_ints(), "_y": empty_ints(), "_z": empty_ints(),
        "_terrain": empty_strings(), "_area": empty_strings(), "_name": empty_strings(), "_out_start": empty_ints(),
        "_out_from": empty_ints(), "_out_to": empty_ints(), "_out_dir": b"", "_out_flags": b"", "_out_door": empty_strings(),
        "_out_long": b"", "_in_start": empty_ints(), "_in_exit": empty_ints(), "_sky": b"", "_sky_rule": None, "_text": {}, "_re": {},
        "settings": settings, "_kinds": None, "_frame": empty_ints(), "_frame_parent": {}, "_frame_rule": {}, "_frame_rooms": {},
        "_piece": empty_ints(), "_frame_flags": {}, "_world": -1, "_spaces": [], "_space_of_frame": {}, "_owner": empty_ints()})


def check(found, stamps, rules_hash):
    """Whether the found layer `found` (its view) was made by the code's rules, by its `stamps` (found_layer.stamps())."""
    if not isinstance(found.get("found"), dict):
        return {"state": "missing", "why": "no found layer"}
    made_by = str(stamps.get("rules", ""))
    if rules_hash and made_by != rules_hash:
        return {"state": "rules changed", "why": "made by rules %s, the code's are %s" % (made_by[:12], rules_hash[:12])}
    return {"state": "fresh", "why": ""}


def stated_text(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, float):
        return godot_str(value)
    return str(value)


def fingerprint_of(data):
    lines = []
    for section in STATED_SECTIONS:
        for name, patch in (data.get(section) or {}).items():
            if not isinstance(patch, dict):
                continue
            for field in STATED_FIELDS:
                if field in patch:
                    lines.append("%s|%s|%s=%s" % (section, name, field, stated_text(patch[field])))
    lines.sort()
    return hashlib.md5("|".join(lines).encode("utf-8")).hexdigest()[:12]


def present(keys, rooms):
    return [key for key in keys if isinstance(key, str) and key in rooms] if isinstance(keys, list) else []


def as_rules(found, rooms):
    entries, dropped, counts = {}, [], {}
    spaces = found.get("spaces", {})
    for space in sorted(spaces):
        stored = spaces[space]
        members = present(stored.get("rooms", []), rooms)
        if not members:
            dropped.append({"rule": str(stored.get("rule", "")), "rooms": len(stored.get("rooms", [])), "name": str(stored.get("name", "")),
                            "reason": "none of its stored rooms is in this map"})
            continue
        entry = copy.deepcopy(stored)
        entry.pop("rooms", None)
        entry.pop("parent", None)
        entry["members"] = members
        entry["own"] = present(stored.get("own", members), rooms)
        entry["origin"] = "rule"
        entry["parent_id"] = str(stored.get("parent", ""))
        entries[str(space)] = entry
        label = "%s %s" % (entry.get("rule", ""), "hidden" if not str(entry.get("front", "")) else str(entry.get("icon", "")))
        counts[label] = counts.get(label, 0) + 1
    census = {"found": counts, "spaces": len(entries), "header": copy.deepcopy(found.get("found", {}))}
    return entries, census, dropped


def from_found(found, rooms, settings):
    read, census, dropped = as_rules(found, rooms)
    first = {}
    for space, entry in read.items():
        for field in ("members", "own"):
            entry[field] = sorted((str(room) for room in entry.get(field, [])), key=int)
        own = entry["own"]
        first[space] = int(own[0]) if own else -1
        entry["depth"] = int(entry.get("depth", 0))
        if isinstance(entry.get("skies"), dict):
            entry["skies"] = {word: int(count) for word, count in entry["skies"].items()}
        kinds = entry.get("flags", [])
        notes = list(entry.get("notes", []))
        reasons = notes[len(notes) - len(kinds):] if len(kinds) <= len(notes) else []
        flags = []
        for n, kind in enumerate(kinds):
            kind = str(kind)
            note = str(reasons[n]) if n < len(reasons) else ""
            flags.append({"kind": kind, "reason": note[len(kind) + 2:] if note.startswith(kind + ": ") else note})
        entry["flags"] = flags
        entry["notes"] = notes[:len(notes) - len(reasons)]
        for field in ("name", "icon", "name_by", "kind"):
            entry.setdefault(field, "")
        entry.pop("rule_id", None)
    order = sorted(read, key=lambda space: (read[space]["depth"], first[space], space))
    rules = space_rules(settings)
    rules.props["source"] = "found"
    rules.props["census"] = census
    rules.props["dropped"] = dropped
    rules.props["entries"] = {space: read[space] for space in order}
    return rules






def unheld_entries(data, entries):
    wanted = [str(space) for space, entry in (data.get("spaces") or {}).items()
              if isinstance(entry, dict) and space not in entries and not is_rejected(entry) and not hand_picks_rooms(entry)]
    return sorted(wanted)


def unheld_text(wanted):
    if not wanted:
        return ""
    one = len(wanted) == 1
    return ("%d hand space entr%s name%s a space the rules no longer find, and %s ignored: %s; point %s at the space that holds its rooms now, "
            "or turn %s down (\"state\": \"rejected\"), in the layer that states %s"
            % (len(wanted), "y" if one else "ies", "s" if one else "", "is" if one else "are", ", ".join(wanted), "it" if one else "each",
               "it" if one else "them", "it" if one else "them"))


def joined(parts):
    return "; ".join(part for part in parts if part.strip())


def for_load(catalogue, overlay, settings, project):
    """SpaceRulesLoad.for_load() where found.json's spaces stand for this map: its SpaceRules, found_state "stored" (or "rules
    changed" with a warning); NotStored where the space rules would have to run."""
    found = overlay.props["found"]
    stamps = overlay.props["_found_stamps"]
    said = check(found, stamps, rule_settings.stamp(settings, project))
    state = said["state"]
    if state == "missing":
        raise NotStored("no found layer: the space rules would run (run tools/found.gd)")
    layers = stamps.get("layers", {}) if isinstance(stamps.get("layers"), dict) else {}
    made_with = str(layers.get("rule_inputs", ""))
    stored = from_found(found, catalogue.rooms, rule_settings.new())
    if not stored.props["entries"] and found.get("spaces"):
        raise NotStored("found.json's spaces bind in no room of this map")
    data = overlay.props["data"]
    wanted = unheld_entries(data, stored.props["entries"])
    stored.props["unheld"] = wanted
    if fingerprint_of(data) != made_with:
        raise NotStored("the shipped layers state a sky, environment, building or region otherwise than found.json was made with: "
                        "run tools/found.gd run")
    stored.props["found_state"] = {"state": "stored" if state == "fresh" else "rules changed",
                                   "why": joined([str(said["why"]), unheld_text(wanted)]),
                                   "warn": state != "fresh" or bool(wanted)}
    return stored
