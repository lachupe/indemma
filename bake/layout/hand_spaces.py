"""The hand's spaces as a load merges them (OverlayMerge.load_files, MapOverlay.spaces()): each shipped layer's `spaces` section, an older
layer's read through the space id table (SpaceSchema.translate_ids, spaces_from_v3), its keys bound to this map (OverlayKeys.bind_spaces)
and laid over the layers before field by field (MapOverlay.merge_patch)."""
from __future__ import annotations

import copy
import os

from bake.shared import paths
from bake.shared.grid import CELL_UNITS
from bake.shared.common import PROJECT
from bake.inputs.overlay_defaults import DEFAULTS
from bake.layout.found_spaces import bound_key, space_keys
from bake.room_rules.room_facts.overlay import SCHEMA, _map_space_id, merge_patch

IDS = "data/overlays/space_ids.json"
MAIN_WAY = "front"
OFFSET = "offset"
INSTANCE = "instance"
LEGEND_HOME = "legendhome"
LOOK_NONE = "none"
LOOK_DOOR = "door"
LOOK_MODEL = "model"
SKIPPED = ("anchor", "entrances", "footprint", "outside", "stands", "portals")
ENTRANCE_FIELDS = (("icon", "icon"), ("model", "model"), ("evidence", "evidence"), ("size", "sized"), ("front", "sized_front"),
                   ("sink", "sink"), ("at", "at"), ("facing", "facing"))


def id_table(project=PROJECT):
    parsed = paths.read_json(os.path.join(project, IDS), missing_ok=True, default={})
    return parsed["ids"] if isinstance(parsed, dict) and isinstance(parsed.get("ids"), dict) else {}


def translate_ids(spaces, table):
    if not table:
        return spaces
    renamed = {}
    for sid, entry in spaces.items():
        if isinstance(entry, dict):
            if isinstance(entry.get("parent"), str) and entry["parent"] in table:
                entry["parent"] = table[entry["parent"]]
            if isinstance(entry.get("taken_by"), list):
                entry["taken_by"] = [table.get(o, o) if isinstance(o, str) else o for o in entry["taken_by"]]
        now = str(table.get(sid, sid))
        if isinstance(renamed.get(now), dict) and isinstance(entry, dict):
            renamed[now].update(entry)
        else:
            renamed[now] = entry
    return renamed


def entrance_display(entrance):
    if "display" in entrance:
        return str(entrance["display"])
    if "icon" in entrance or "model" in entrance:
        return "portal"
    return "rule" if "at" in entrance or "facing" in entrance else "plain"


def way_key(room, direction):
    return "%s %s" % (room, direction)


def space_to_v4(record, front):
    out = {}
    portals = copy.deepcopy(record["portals"]) if isinstance(record.get("portals"), dict) else {}
    front_portal = copy.deepcopy(portals[front]) if isinstance(portals.get(front), dict) else {}
    for field, value in record.items():
        if field in SKIPPED:
            continue
        if field == "display":
            display = str(value)
            if display == "portal":
                out["display"] = INSTANCE
            elif display == LEGEND_HOME:
                out["display"] = INSTANCE
                front_portal["look"] = LOOK_DOOR
            else:
                out["display"] = value
            continue
        out[field] = copy.deepcopy(value)
    footprint = record["footprint"] if isinstance(record.get("footprint"), dict) else {}
    if "at" in footprint:
        front_portal[OFFSET] = list(footprint["at"])
    if "size" in footprint:
        front_portal["size"] = [float(footprint["size"][0]) / CELL_UNITS, float(footprint["size"][1]) / CELL_UNITS]
    if "facing" in footprint:
        front_portal["facing"] = footprint["facing"]
    if footprint.get("own"):
        front_portal["own"] = True
    if str(record.get("outside", "")) == "none":
        front_portal["look"] = LOOK_NONE
    if str(record.get("stands", "")) == "anchor":
        front_portal["stands"] = "room"
    for said in record.get("entrances", []):
        if not isinstance(said, dict):
            continue
        display = entrance_display(said)
        portal = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
        for given, kept in ENTRANCE_FIELDS:
            if given in said:
                portal[kept] = said[given]
        portals[way_key(str(said.get("room", "")), str(said.get("side", "")))] = portal
    if front and front != MAIN_WAY:
        out["front"] = front
    if front_portal:
        portals[front] = front_portal
    if portals:
        out["portals"] = portals
    return out


def spaces_from_v3(spaces):
    for sid in list(spaces):
        if not isinstance(spaces[sid], dict):
            continue
        record = copy.deepcopy(spaces[sid])
        if "outsides" in record:
            ways = record["entrances"] if isinstance(record.get("entrances"), list) else []
            if isinstance(record["outsides"], list):
                ways.extend(record["outsides"])
            record["entrances"] = ways
            del record["outsides"]
        anchor = record["anchor"] if isinstance(record.get("anchor"), dict) else {}
        front = ""
        if anchor and str(anchor.get("room", "")) and str(anchor.get("side", "")):
            front = way_key(str(anchor["room"]), str(anchor["side"]))
        for entrance in record.get("entrances", []):
            if isinstance(entrance, dict):
                entrance.pop("footprint", None)
        out = space_to_v4(record, front or MAIN_WAY)
        if isinstance(anchor.get("to"), str) and front:
            out["into"] = anchor["to"]
        spaces[sid] = out
    return spaces


def bind_spaces(spaces, catalogue):
    translate = lambda key: bound_key(catalogue, key)
    space = lambda sid: _map_space_id(sid, translate)
    bound, ranks = {}, {}
    for key, value in spaces.items():
        entry = space_keys(value, translate)
        if isinstance(entry.get("parent"), str) and entry["parent"]:
            entry["parent"] = space(entry["parent"])
        target = space(key)
        rank = 1 if target == key else 0
        if target not in bound:
            bound[target] = entry
            ranks[target] = rank
        elif rank > ranks[target]:
            bound[target].update(entry)
            ranks[target] = rank
        else:
            entry.update(bound[target])
            bound[target] = entry
    return bound


def layer_spaces(raw, table):
    spaces = copy.deepcopy(raw.get("spaces") or {})
    schema = int(raw.get("schema", raw.get("schema_version", 0)) or 0)
    if schema < SCHEMA:
        spaces = spaces_from_v3(translate_ids(spaces, table))
    return spaces


def read(catalogue, project=PROJECT, layers=DEFAULTS):
    table = id_table(project)
    merged = {}
    for rel in layers:
        raw = paths.read_json(os.path.join(project, rel))
        if "found" in raw:
            continue
        for key, patch in bind_spaces(layer_spaces(raw, table), catalogue).items():
            existing = copy.deepcopy(merged.get(key, {}))
            merge_patch(existing, patch)
            merged[key] = existing
    return merged
