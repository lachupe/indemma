"""The shipped hand and reading layers merged as the game's load merges them (MapOverlay.DEFAULTS through OverlayIO.merge_layer():
each layer read, its room keys bound to this map's ids, laid over the ones before, field by field). The found layer is kept apart
(`found`). What the hand said, no decision: the room's look is resolved in look.py."""
from __future__ import annotations

import copy
import os

from bake.shared import keys, outer_crowns
from bake.shared import found_layer, paths
from bake.shared.common import PROJECT
from bake.shared.overlay_defaults import DEFAULTS, FOUND, GROUPS, HAND, PROPS_AFTER
from bake.inputs.spaces import found_read

HOUSE_MODEL_BY_HAND = "house_model_by_hand"
SCHEMA_FIELDS = ("schema", "schema_version")
KEYED_FIELDS = ("boundaries", "door_leaves", "door_looks", "door_sizes", "doorway_kits", "wall_kits_by_side", "one_sided_doors", "side_kinds", "place", "fingerprints", "portals")
SCHEMA = 4


def empty():
    return {group: {} for group in GROUPS}


def _whole_or_float(value):
    snapped = round(value / 0.001) * 0.001
    return int(round(snapped)) if abs(snapped - round(snapped)) < 1e-9 else snapped


def convert_v2(candidate):
    for entry in (candidate.get("rooms") or {}).values():
        if not isinstance(entry, dict):
            continue
        size = entry.get("size")
        if not isinstance(size, dict) or not isinstance(size.get("cells"), list) or len(size["cells"]) != 2:
            continue
        cells = size["cells"]
        if not all(isinstance(c, (int, float)) for c in cells):
            continue
        shift = ((float(cells[0]) - 1.0) * 0.5, (float(cells[1]) - 1.0) * 0.5)
        if shift == (0.0, 0.0):
            continue
        position = entry.get("position")
        if isinstance(position, dict) and isinstance(position.get("at"), list) and len(position["at"]) >= 2 \
                and str(position.get("frame", "")) == str(size.get("frame", "")) \
                and all(isinstance(v, (int, float)) for v in position["at"][:2]):
            at = list(position["at"])
            at[0] = _whole_or_float(float(at[0]) + shift[0])
            at[1] = _whole_or_float(float(at[1]) + shift[1])
            position["at"] = at
        else:
            size["grow"] = "ne"
    candidate["schema"] = 3


_PLAIN = (str, int, float, bool, type(None))


def clone(value):
    t = type(value)
    if t is dict:
        return {k: clone(v) for k, v in value.items()}
    if t is list:
        return [clone(v) for v in value]
    return value if t in _PLAIN else copy.deepcopy(value)


def room_from_v3(entry):
    out = clone(entry)
    position = out.get("position")
    if isinstance(position, dict):
        frame = str(position.pop("frame", ""))
        if frame:
            local = {"space": frame}
            local.update(position)
            out["local"] = local
            del out["position"]
    size = out.get("size")
    if isinstance(size, dict):
        frame = str(size.pop("frame", ""))
        if frame:
            size["in"] = "local"
            if not isinstance(out.get("local"), dict):
                out["local"] = {"space": frame}
            elif str(out["local"].get("space", "")) != frame:
                size.pop("in", None)
                del out["size"]
    return out


def layer_read(doc):
    """What the rooms step reads of a shipped layer `doc` (the parsed file): its GROUPS and schema. One answer for read_layer() and
    for the bake's input sum of a layer it is the part of (manifest PART_SUMS)."""
    return {k: doc[k] for k in GROUPS + SCHEMA_FIELDS if k in doc}


def read_layer(path):
    if found_layer.is_found(path):
        return {"found": found_read(found_layer.load(path))}
    raw = paths.read_json(path)
    candidate = layer_read(raw)
    schema = int(candidate.get("schema", candidate.get("schema_version", 0)) or 0)
    if schema == 2:
        convert_v2(candidate)
        schema = 3
    if schema < SCHEMA:
        rooms = candidate.get("rooms") or {}
        for key in list(rooms):
            if isinstance(rooms[key], dict):
                rooms[key] = room_from_v3(rooms[key])
    return candidate


def _map_space_id(space, bind):
    cut = space.find(":")
    if cut <= 0:
        return space
    rest, suffix = space[cut + 1:], ""
    mark = rest.rfind("#")
    if mark >= 0 and rest[mark + 1:].lstrip("-").isdigit():
        rest, suffix = rest[:mark], rest[mark:]
    return space[:cut + 1] + ">".join(bind(part) for part in rest.split(">")) + suffix


def _stored_key(key):
    return ":" in key and not keys.server_id_of(key)


def withhold(candidate, fields):
    if not fields:
        return
    rooms = {}
    for key, line in (candidate.get("rooms") or {}).items():
        if isinstance(line, dict):
            line = {name: value for name, value in line.items() if name not in fields}
            if not line:
                continue
        rooms[key] = line
    candidate["rooms"] = rooms


def bind_rooms(candidate, catalogue, own=False):
    def bound_key(key):
        if not _stored_key(key):
            return key
        found = catalogue.room_of_key(key, own=True) if own else catalogue.room_of_key(key)
        return found or key

    bound, ranks = {}, {}
    for key, value in (candidate.get("rooms") or {}).items():
        entry = clone(value)
        server = keys.server_id_of(key)
        if server:
            rid = catalogue.room_of_key(key)
            target, gained, rank = (rid, server, 2) if rid else (key, "", 2)
        elif _stored_key(key):
            target = bound_key(key)
            gained = catalogue.rooms[target]["server_id"] if target != key and target in catalogue.rooms else ""
            rank = 0
        else:
            target, gained, rank = key, "", 1
        if gained:
            entry["server_id"] = gained
        local = entry.get("local")
        if isinstance(local, dict) and isinstance(local.get("space"), str):
            local["space"] = _map_space_id(local["space"], bound_key)
        if target not in bound:
            bound[target] = entry
            ranks[target] = rank
        elif rank > ranks[target]:
            bound[target].update(entry)
            ranks[target] = rank
        else:
            entry.update(bound[target])
            bound[target] = entry
    # The authoring layers still describe the miniature that stamps the land.
    # Its playable frame has one whole house, so no in-place model or fallback.
    for site in outer_crowns.land_plots().values():
        room = bound.get(site["room"])
        if room:
            if "house_model" in room and room["house_model"] not in site["replaces"]:
                raise ValueError(f"{site['room']}: competing whole house and in-place model {room['house_model']}")
            room.pop("house_model", None)
            room.pop("house_in_place", None)
    candidate["rooms"] = bound


def lay_room_over(under, patch):
    if isinstance(patch.get("local"), dict) and isinstance(under.get("local"), dict):
        if str(patch["local"].get("space", "")) == str(under["local"].get("space", "")):
            if "at" not in patch["local"]:
                return dict(patch, local=under["local"])
        elif "size" not in patch and isinstance(under.get("size"), dict) and str(under["size"].get("in", "")) == "local":
            del under["size"]
    return patch


def merge_patch(target, patch):
    over = clone(patch)
    for field in KEYED_FIELDS:
        if field not in over or not target.get(field):
            continue
        merged = clone(target[field])
        for key, said in (over[field] or {}).items():
            if field == "portals" and isinstance(said, dict) and isinstance(merged.get(key), dict):
                merged[key].update(said)
            else:
                merged[key] = said
        over[field] = merged
    target.update(over)


def layer(target, addition, groups=GROUPS):
    for group in groups:
        section = target[group]
        for key, value in (addition.get(group) or {}).items():
            if key not in section:
                section[key] = clone(value)
                continue
            existing = section[key]
            patch = lay_room_over(existing, value) if group == "rooms" else value
            merge_patch(existing, patch)


def region_in(data, rid, area):
    room = data["rooms"].get(rid)
    if isinstance(room, dict) and "region" in room:
        return str(room["region"])
    found = data["areas"].get(area)
    return str(found.get("region", "")) if isinstance(found, dict) else ""


def look_patches(data, rid, area, terrain):
    """The patches RoomLook.compose() lays for room `rid`, lowest first: its terrain's, its region's, its own (None where there is none)."""
    return data["terrain"].get(terrain), data["regions"].get(region_in(data, rid, area)), data["rooms"].get(rid)


def inherited(patches, fields=None):
    """The patches laid over each other as RoomLook.compose() lays them (merge_patch, lowest first); only `fields` of each when given."""
    result = {}
    for patch in patches:
        if isinstance(patch, dict):
            merge_patch(result, patch if fields is None else {field: patch[field] for field in fields if field in patch})
    return result


class Inheritance:
    """The fields `fields` of a room's look, laid through its terrain, region and own patch (RoomLook.compose()). The room's terrain is
    `terrain_of(rid)` (PlaceFloor.terrain_of()), asked only when some terrain patch states one of the fields, as only then can it
    change them."""

    def __init__(self, data, fields, area_of, terrain_of):
        self.data, self.fields, self.area_of, self.terrain_of = data, tuple(fields), area_of, terrain_of
        self.by_terrain = any(isinstance(patch, dict) and any(field in patch for field in self.fields) for patch in data["terrain"].values())
        self.memo = {}

    def of(self, rid):
        found = self.memo.get(rid)
        if found is None:
            terrain = self.terrain_of(rid) if self.by_terrain else None
            found = inherited(look_patches(self.data, rid, self.area_of(rid), terrain), self.fields)
            self.memo[rid] = found
        return found


def props_layer(props):
    """The props pieces as a layer: every room's entry but the ones that hold no prop and nothing else (OverlayIO drops those too)."""
    rooms = {key: entry for key, entry in props.items()
             if not (len(entry) == 1 and isinstance(entry.get("baked_props"), list) and not entry["baked_props"])}
    return {"schema": SCHEMA, "rooms": rooms}


class Overlay:
    def __init__(self, data, found):
        from bake.room_rules.room_facts.reads import Tracked
        data["rooms"] = Tracked(data["rooms"])
        self.data, self.found = data, found

    @classmethod
    def load(cls, catalogue, project=PROJECT, layers=DEFAULTS, props=None, withheld=()):
        """The layers laid over each other, lowest first. `props`: {overlay key: entry} of the props pieces (bake/props/kinds.py ROOM), laid in
        as the layer after PROPS_AFTER; None for none."""
        data, found = empty(), {}
        for rel in layers:
            candidate = read_layer(os.path.join(project, rel))
            if "found" in candidate:
                found = candidate["found"]
                continue
            withhold(candidate, withheld)
            bind_rooms(candidate, catalogue)
            layer(data, candidate)
            for rid, line in candidate["rooms"].items():
                if isinstance(line, dict) and "house_model" in line:
                    data["rooms"][rid][HOUSE_MODEL_BY_HAND] = rel == HAND
            if rel == PROPS_AFTER and props is not None:
                held = props_layer(props)
                bind_rooms(held, catalogue)
                layer(data, held)
        return cls(data, found)

    def rooms(self):
        return self.data["rooms"]

    def region_of(self, catalogue, rid):
        return region_in(self.data, rid, catalogue.field(rid, "area"))

    def town_edge(self, catalogue, rid):
        found = self.data["areas"].get(catalogue.field(rid, "area"))
        return str(found.get("town_edge", "")) if isinstance(found, dict) else ""

    def land_of(self, catalogue, rid):
        area = catalogue.field(rid, "area")
        region = self.region_of(catalogue, rid)
        own = self.data["areas"].get(area)
        found = self.data["regions"].get(region)
        land = dict(found.get("land") or {}) if isinstance(found, dict) else {}
        if isinstance(own, dict) and isinstance(own.get("land"), dict):
            land.update(own["land"])
        room = self.data["rooms"].get(rid)
        if isinstance(room, dict) and isinstance(room.get("land"), dict):
            land.update(room["land"])
        return land
