"""The space rules' entries as found.json stores them (SpaceRulesLoad.from_found over OverlayKeys.bind_found): the layout's second
stage. The rules that find the spaces run in the found tool (tools/found.gd), never in a bake; the bake lays out what found.json holds."""
from __future__ import annotations

import copy

from bake.shared.keys import SERVER_PREFIX
from bake.room_rules.room_facts.overlay import _map_space_id, _stored_key

ROOM_LISTS = ("rooms", "add", "remove", "house_join")
ROOM_FIELDS = ("seed", "into")
BLANK = ("name", "icon", "name_by", "kind")


class NoFoundSpaces(ValueError):
    pass


def bound_key(catalogue, key):
    if not _stored_key(key):
        return key
    return catalogue.room_of_key(key) or key


def found_room(catalogue, key):
    if key.startswith(SERVER_PREFIX):
        return catalogue.server_ids.get(key[len(SERVER_PREFIX):], "") or key
    return bound_key(catalogue, key)


def _way(key):
    cut = key.rfind(" ")
    return (key[:cut], key[cut + 1:]) if cut > 0 else ("", "")


def space_keys(entry, room):
    result = copy.deepcopy(entry)
    for field in ROOM_LISTS:
        if isinstance(result.get(field), list):
            result[field] = [room(k) if isinstance(k, str) else k for k in result[field]]
    for field in ROOM_FIELDS:
        if isinstance(result.get(field), str):
            result[field] = room(result[field])
    if isinstance(result.get("front"), str) and result["front"]:
        at, direction = _way(result["front"])
        result["front"] = "%s %s" % (room(at), direction)
    if isinstance(result.get("portals"), dict):
        portals = {}
        for key, value in result["portals"].items():
            at, direction = _way(str(key))
            portals[str(key) if not at else "%s %s" % (room(at), direction)] = value
        result["portals"] = portals
    return result


def bind(spaces, catalogue):
    room = lambda key: found_room(catalogue, key)
    space = lambda sid: _map_space_id(sid, lambda part: bound_key(catalogue, part))
    bound = {}
    for sid, value in spaces.items():
        entry = space_keys(value, room)
        if isinstance(entry.get("own"), list):
            entry["own"] = [room(k) if isinstance(k, str) else k for k in entry["own"]]
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = space(entry["parent"])
        bound[space(sid)] = entry
    return bound


def present(keys, catalogue):
    return [k for k in keys if isinstance(k, str) and k in catalogue.rooms] if isinstance(keys, list) else []


def as_rules(spaces, catalogue):
    entries, dropped = {}, []
    for sid in sorted(spaces):
        stored = spaces[sid]
        members = present(stored.get("rooms", []), catalogue)
        if not members:
            dropped.append({"rule": str(stored.get("rule", "")), "rooms": len(stored.get("rooms", [])), "name": str(stored.get("name", "")),
                            "reason": "none of its stored rooms is in this map"})
            continue
        entry = copy.deepcopy(stored)
        entry.pop("rooms", None)
        entry.pop("parent", None)
        entry["members"] = members
        entry["own"] = present(stored.get("own", members), catalogue)
        entry["origin"] = "rule"
        entry["parent_id"] = str(stored.get("parent", ""))
        entries[sid] = entry
    return entries, dropped


def _entry(entry):
    for field in ("members", "own"):
        entry[field] = sorted(entry.get(field, []), key=int)
    entry.update(depth=int(entry.get("depth", 0)))
    if isinstance(entry.get("skies"), dict):
        entry["skies"] = {k: int(v) for k, v in entry["skies"].items()}
    kinds = entry.get("flags", [])
    notes = list(entry.get("notes", []))
    reasons = notes[len(notes) - len(kinds):] if len(kinds) <= len(notes) else []
    entry["flags"] = [{"kind": str(kind), "reason": _trim(str(reasons[n]) if n < len(reasons) else "", str(kind) + ": ")}
                      for n, kind in enumerate(kinds)]
    entry["notes"] = notes[:len(notes) - len(reasons)]
    for field in BLANK:
        entry.setdefault(field, "")
    entry.pop("rule_id", None)
    return entry


def _trim(text, prefix):
    return text[len(prefix):] if text.startswith(prefix) else text


def from_found(spaces, catalogue):
    entries, dropped = as_rules(bind(spaces, catalogue), catalogue)
    if not entries:
        raise NoFoundSpaces("found.json's spaces bind in no room of this map")
    for entry in entries.values():
        _entry(entry)
    first = {sid: int(e["own"][0]) if e["own"] else -1 for sid, e in entries.items()}
    order = sorted(entries, key=lambda sid: (entries[sid]["depth"], first[sid], sid))
    return {sid: entries[sid] for sid in order}, dropped
