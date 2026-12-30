#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import functools
import glob
import gzip
import json
import math
import os
import re
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]

import house_census  # noqa: E402

from bake.layout_py.map_buildings import SIDES  # noqa: E402
from bake.room_rules import model_doors  # noqa: E402
from bake.room_rules.room_facts.look import CANVAS, LEATHER  # noqa: E402
from bake.room_rules.side_records.kit_house import RUIN_NAMES  # noqa: E402
from bake.shared import game_file  # noqa: E402
from bake.shared import paths as store_paths
from bake.tools import place_walls_census as walls  # noqa: E402

ROOT = store_paths.ROOT

KIT, OLD, MODEL, STAYS = "kit", "old", "model", "stays"
DRAWERS = {
    "kit_fitted": (KIT, "a registered plain or hobbit house plan drawn by MapRoof.build_turf_model"),
    "kit_crown": (KIT, "HouseKitCrown.build over a plot"),
    "kit_portal": (KIT, "HouseKitCrown.build_portal, one building in the land or a city's miniature"),
    "kit_street": (KIT, "HouseKitCrown.stand_house, sealed houses of the ring, plots and lanes"),
    "standing": (KIT, "sentry_box.gd, a hand-built house of boxes"),
    "roof_older": (OLD, "MapRoof lids over wall-kit rooms (Kenney, elven, stone)"),
    "hobbit_hill": (OLD, "Smial and SmialModel in place"),
    "icon_code": (OLD, "PortalIcon house, hut, cabin and town shapes built in code"),
    "icon_hobbit": (OLD, "PortalIcon hobbit homes without a named model"),
    "legend_home": (OLD, "LegendHouse, wall-kit walls under an older lid"),
    "rooms_small": (OLD, "a building's rooms drawn small in place, without a roof"),
    "roof_model": (MODEL, "a whole named model over the rooms (MapRoof.build_turf_model)"),
    "icon_model": (MODEL, "a whole model at the way in (PortalIcon.build_model, build_entrance)"),
    "row_model": (MODEL, "rows and lone houses beside the way (side_houses, props)"),
    "roof_stays": (STAYS, "orcish and troll places, forts, crypts, trees, tents under a lid"),
    "icon_stays": (STAYS, "the same at a way in"),
}
STAY_KINDS = {"tower", "crypt", "tree home", "hive", "tent", "dugout"}
STAY_PEOPLE = {"orcish", "orc", "trollish"}
BUILDING_ICONS = {"house", "hut", "chapel", "town", "village"}
FORT_ICONS = {"tower", "dark_tower"}
CONTAINERS = {"town", "village"}
HOUSE_PROPS = {"house", "hut", "barn", "stable"}
BATTLEMENT = ("battlement", "parapet", "crenel")



def dict_rows(table, only=None):
    starts, held = table["starts"], table["bytes"]
    return {key: game_file.decode(held[starts[at]:starts[at + 1]]) for key, at in table["index"].items() if only is None or key in only}


def outer_rows(kit):
    held = {}
    for path in [os.path.join(kit, "outer_crowns.json"), *sorted(glob.glob(os.path.join(kit, "outer", "*.json")))]:
        with open(path, encoding="utf-8") as handle:
            rows = json.load(handle)["spaces"]
        if held.keys() & rows.keys():
            raise ValueError("%s draws again %s" % (path, ", ".join(sorted(held.keys() & rows.keys()))))
        held |= rows
    return held


class Baked:
    def __init__(self, root=ROOT):
        world = os.path.join(root, "data", "world")
        self.kit = kit = os.path.join(root, "data", "house_kit")
        registered = self.read(os.path.join(root, "data", "model_doors.json"))["models"]
        self.fitted = {model for model in registered if model.startswith(model_doors.PLANS) and model.endswith(".json")
                       and os.path.isfile(os.path.join(root, model.removeprefix("res://")))}
        self.rooms = self.read(os.path.join(world, "rooms.json.gz"))["rooms"]
        edges = self.read(os.path.join(world, "edges.json.gz"))
        self.edges = edges["edges"]
        whole = self.read(os.path.join(kit, "whole_houses.json"))["houses"]
        self.plot_rooms = {room for plot in (*edges.get("plots", ()), *whole) for room in plot["rooms"]}
        seats = self.read(os.path.join(world, "mouth_seats.json"))
        self.fronts, self.entrances = seats["buildings"], seats["entrances"]
        tables = game_file.read_file(os.path.join(world, "layout.var"))["tables"]
        kept = dict_rows(tables["fields"], {"layout/buildings", "layout/frames", "layout/doors", "layout/space_facts", "layout/rects"})
        value = {name: next(iter(row.values())) for name, row in kept.items()}
        ids = {str(value[name]["@"]) for name in ("layout/frames", "layout/doors", "layout/rects")}
        objects = dict_rows(tables["objects"], ids)
        self.clusters = value["layout/buildings"]["clusters"]
        self.facts = value["layout/space_facts"]
        frames = objects[str(value["layout/frames"]["@"])]
        self.spaces, self.frame_of = frames["spaces"], frames["frame_of"]
        self.ways = objects[str(value["layout/doors"]["@"])]["front_ways"]
        self.drawn_in = objects[str(value["layout/rects"]["@"])]["realised"]
        self.bree = self.read(os.path.join(kit, "bree_crowns.json"))["crowns"]
        self.fornost = self.read(os.path.join(kit, "fornost_crowns.json"))["crowns"]
        self.room_crowns = self.read(os.path.join(kit, "beorn_crowns.json"))["crowns"]
        self.room_crowns.update(self.read(os.path.join(kit, "shack_crowns.json"))["crowns"])
        self.towers = self.read(os.path.join(kit, "tower_bodies.json"))["crowns"]
        for key, plan in self.read(os.path.join(kit, "shack_roofs.json"))["roofs"].items():
            row = edges["world"].get(key)
            if row and row[2:4] == plan["size"] and abs(row[5] - plan["tall"]) < 1e-6 and plan["placements"] and any(
                    cluster["rooms"] == [key] and cluster["anchor"] == key and not cluster["roof"].get("model_over")
                    and lidded(cluster, {key: plan}) for cluster in self.clusters.values()):
                self.room_crowns[key] = dict(plan, rooms=[key])
        for key, plan in self.read(os.path.join(kit, "roof_crowns.json"))["crowns"].items():
            if room_roof_fits(key, plan, self.clusters.get(key, {}), edges["frames"]):
                self.room_crowns[key] = plan
        self.outer = outer_rows(kit)
        self.plain_lids = self.read(os.path.join(kit, "plain_lids.json"))
        self.plain_frames = edges["frames"]
        sockets = self.read(os.path.join(world, "surface.json"))["sockets"]["list"]
        self.town_fronts = town_fronts(sockets, self.read(os.path.join(root, "data", "props", "imported_pieces.json"))["pieces"], root)
        self.plots = self.read(os.path.join(kit, "street_plots.json"))
        self.lanes = self.read(os.path.join(kit, "street_widths.json"))
        self.standing = self.read(os.path.join(kit, "standing.json"))
        head, record = walls.read_pieces(os.path.join(world, "side_pieces.bin"))
        self.ring = head["ring_houses"]
        self.pieces = collections.Counter(str(head["meshes"][at]) for at in record["mesh"])

    @functools.cached_property
    def lids(self):
        return self.read(os.path.join(self.kit, "elven_roofs.json"))["roofs"]

    @functools.cached_property
    def homes(self):
        return self.read(os.path.join(self.kit, "elven_roofs.json"))["homes"]

    @functools.cached_property
    def houses(self):
        return self.read(os.path.join(self.kit, "elven_roofs.json"))["houses"]

    @staticmethod
    def read(path):
        with (gzip.open(path, "rt", encoding="utf-8") if path.endswith(".gz") else open(path, encoding="utf-8")) as handle:
            return json.load(handle)

    def words(self, room):
        name, _, description = self.rooms[room]["text"].partition(" . ")
        return name, description


def building_type(world, rooms):
    words = [world.words(room) for room in rooms if room in world.rooms]
    named = house_census.kind_of([name for name, _ in words], [])
    return named if named != "other" else house_census.kind_of([], [text for _, text in words])


def named_type(world, rooms):
    return house_census.kind_of([world.words(room)[0] for room in rooms if room in world.rooms], [])


def ruined(world, rooms):
    return any(word in world.words(room)[0].split() for room in rooms if room in world.rooms for word in RUIN_NAMES)


FAMILIES = {
    "roofs": ("kit_crown", "kit_fitted", "roof_older", "hobbit_hill", "roof_model", "roof_stays"),
    "ways in": ("kit_portal", "icon_code", "icon_hobbit", "legend_home", "rooms_small", "icon_model", "icon_stays"),
    "streets": ("kit_street", "standing", "row_model"),
}


def drawn(cluster):
    capped = cluster.get("capped") or []
    return bool((cluster["roof"].get("house") or {}).get("model")) or len(capped) < len(cluster["cells"]) or not all(capped)


def room_roof_fits(key, plan, cluster, frames):
    roof = cluster.get("roof", {})
    if (cluster.get("anchor") != key or cluster.get("rooms") != [key] or len(cluster.get("cells", [])) != 1
            or any((cluster.get("capped") or [])[:1]) or roof.get("smial") or roof.get("model_over")
            or (roof.get("house") or {}).get("model") or plan["rooms"] != [key] or not plan["placements"]):
        return False
    rows = frames.get(plan["frame"], {}).get("rooms", {})
    own = rows.get(key)
    if not own or math.dist(own[2:4], plan["size"]) >= .002 or not math.isclose(own[6], plan["tall"], rel_tol=1e-5, abs_tol=1e-5):
        return False
    for side, neighbour in plan.get("beside", {}).items():
        other = rows.get(neighbour)
        if not other:
            return False
        step = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}[side]
        delta = [other[i] + other[i + 2] / 2 - own[i] - own[i + 2] / 2 for i in range(2)]
        shared = [step[i] * (own[i + 2] + other[i + 2]) / 2 for i in range(2)]
        if math.dist(delta, shared) >= .002:
            return False
    return True


def lidded(cluster, lids):
    capped = cluster.get("capped") or []
    under_sky = [room for i, room in enumerate(cluster["rooms"]) if i >= len(capped) or not capped[i]]
    return bool(under_sky) and all(room in lids for room in under_sky)


def crowned(cluster, world):
    return not modelled(cluster.get("roof", {})) and lidded(cluster, {room for plan in world.room_crowns.values() for room in plan["rooms"]})


def modelled(roof):
    return bool(roof.get("smial") or roof.get("model_over") or (roof.get("house") or {}).get("model"))


def plain_lidded(cluster, table, frames):
    roof = cluster.get("roof", {})
    key = next((table["of"][room] for room in cluster["rooms"] if room in table["of"]), None)
    if key is None or modelled(roof):
        return False
    plan = table["roofs"][key]
    rows = frames.get(plan["frame"], {}).get("rooms", {})
    base = rows.get(plan["block"])
    if not base:
        return False
    for room, own in plan["at"].items():
        held = rows.get(room)
        if room not in cluster["rooms"] or not held or math.dist(held[2:4], own[2:]) >= .002:
            return False
        if math.dist([held[i] + held[i + 2] / 2 - base[i] - base[i + 2] / 2 for i in range(2)], own[:2]) >= .002:
            return False
    return lidded(cluster, set(plan["at"]) | set(plan["bare"]))


def row(drawer, place, rooms, world, people, frame, cells=0, reason=""):
    return {"reason": reason, "drawer": drawer, "place": place, "rooms": rooms, "people": people or "unknown", "frame": str(frame), "type": building_type(world, rooms),
            "ruined": ruined(world, rooms), "cells": cells or len(rooms)}


def kit_rooms(world):
    kit = set(world.plot_rooms)
    for crowns in (world.bree, world.fornost, world.room_crowns):
        for anchor, crown in crowns.items():
            kit.update(crown["rooms"])
            if not crown.get("upper_rooms"):
                continue
            cluster = world.clusters.get(anchor, {})
            cells = dict(zip(cluster.get("rooms", ()), cluster.get("cells", ()), strict=True))
            if len(cells) != 2 or crown["rooms"] != [anchor] or anchor not in cells or not any(p["key"].startswith("s1/") for p in crown["placements"]):
                continue
            x, y, level = cells[anchor]
            for room in crown["upper_rooms"]:
                exits = world.rooms[room]["exits"]
                if world.rooms[room]["sky"] != "roofed" or str(exits.get("down", {}).get("target")) != anchor:
                    continue
                if any(exits.get(side, {}).get("target") for side in ("north", "east", "south", "west")):
                    continue
                if room in cells and tuple(cells[room]) == (x, y, level + 1):
                    kit.add(room)
    return kit


def tower_rooms(world):
    return {room for anchor, body in world.towers.items() if body.get("placements")
            for room in world.clusters.get(anchor, {}).get("rooms", ())}


def roofs(world):
    kit = kit_rooms(world) | tower_rooms(world)
    planned = {room for plan in world.outer.values() if plan.get("way") for room in plan["rooms"]}
    found = []
    for key, cluster in world.clusters.items():
        if not drawn(cluster):
            continue
        members = list(dict.fromkeys(cluster["rooms"]))
        roof = cluster["roof"]
        people = roof["culture_around"]
        frame = world.frame_of.get(key, "")
        whole = lidded(cluster, world.lids) or plain_lidded(cluster, world.plain_lids, world.plain_frames)
        for drawer, rooms in split(world, members, roof, people, kit | set(members) if whole else kit, planned):
            sites = {cell for room, cell in zip(cluster["rooms"], cluster["cells"], strict=False) if room in rooms}
            reason = roof_reason(world, rooms, roof, people) if drawer == "roof_stays" else ""
            found.append(row(drawer, rooms[0], rooms, world, people, frame, len(sites), reason))
    return found


def fitted_plan(world, roof):
    model = (roof.get("house") or {}).get("model")
    return bool(model and roof.get("model_over") and model in world.fitted)


def roof_reason(world, rooms, roof, people):
    reason = stay_reason(world, "", rooms, people)
    if reason or not all(world.rooms.get(room, {}).get("wall_look") in (CANVAS, LEATHER) for room in rooms):
        return reason
    for _, side, outside, _, inside in roof.get("ways", ()):
        if inside not in rooms or outside not in world.rooms:
            continue
        toward = SIDES[(side + 2) % 4]
        for sentence in re.split(r"[.!?]", world.words(outside)[1]):
            words = set(re.findall(r"\b\w+\b", sentence.lower()))
            if "tent" in words and words & house_census.COMPASS == {toward}:
                return "tent at the entrance with hide or canvas walls"
    return ""


def split(world, members, roof, people, kit, planned):
    owned = [room for room in members if room in kit]
    rest = [room for room in members if room not in kit]
    if owned:
        yield "kit_crown", owned
    if not rest:
        return
    if (roof.get("house") or {}).get("model"):
        yield ("kit_fitted" if fitted_plan(world, roof) else "roof_model"), rest
    elif roof["smial"]:
        yield "hobbit_hill", rest
    elif not planned.issuperset(rest) and roof_reason(world, rest, roof, people):
        yield "roof_stays", rest
    else:
        yield "roof_older", rest


def icons(world):
    found = []
    for space, record in world.spaces.items():
        way = world.ways.get(space) or {}
        rooms = [str(room) for room in record.get("claimed") or []] or [str(room) for room in record.get("members") or []]
        front = [str(way["to"])] if str(way.get("to", "")) in world.rooms else rooms[:1]
        facts = world.facts.get(space) or {}
        people = world.rooms[front[0]]["people"] if front and front[0] in world.rooms else ""
        inside = [room for room in rooms if room in world.rooms and world.rooms[room]["sky"] == "roofed"]
        drawer = icon_drawer(world, space, record, way, front, facts, people)
        if drawer:
            held = front if record.get("icon") in CONTAINERS else inside or front
            reason = stay_reason(world, str(record.get("icon")), front, people) if drawer == "icon_stays" else ""
            found.append(row(drawer, space, held, world, people, record.get("parent", ""), reason=reason))
    return found


def town_fronts(sockets, pieces, root):
    found = {}
    for row in sockets:
        if row.get("gem") != "instance_front" or not row.get("drawn") or not row.get("space"):
            continue
        if row.get("settlement"):
            found[row["space"]] = "kit_portal"
            continue
        piece = pieces.get(row.get("piece")) or {}
        path = piece.get("path", "")
        if path.startswith("res://assets/house_parts/small_towns/") and os.path.isfile(os.path.join(root, path.removeprefix("res://"))):
            found[row["space"]] = "icon_model"
    return found


def icon_drawer(world, space, record, way, front, facts, people):
    display, icon = str(record.get("display")), str(record.get("icon"))
    if display == "hidden" or not front or str(record.get("outside", "")) == "none":
        return ""
    if display == "legendhome":
        if not facts.get("lh"):
            return ""
        planned = space in world.outer or str((record.get("front") or {}).get("to", "")) in world.homes
        return "kit_portal" if planned else "legend_home"
    if way.get("dir") in ("up", "down"):
        return ""
    if space in world.town_fronts:
        return world.town_fronts[space]
    if space in world.outer:
        return "kit_portal"
    if icon not in BUILDING_ICONS | FORT_ICONS:
        return ""
    if display == "miniature":
        if record.get("model"):
            return "icon_model"
        if icon in CONTAINERS:
            return ""
        if roofed_by_kit(world, record):
            return "kit_portal"
        return "icon_stays" if stay_reason(world, icon, front, people) else "rooms_small"
    key = "%s:%s" % (way.get("room", ""), way.get("dir", ""))
    model = record.get("model") if record.get("model") != "built" else ""
    if model or (world.fronts.get(key) or {}).get("model"):
        return "icon_model"
    if facts.get("sm") or facts.get("hm"):
        return "icon_hobbit"
    if world.entrances.get(key):
        return "icon_model"
    return "icon_stays" if stay_reason(world, icon, front, people) else "icon_code"


def roofed_by_kit(world, record):
    frame = (record.get("drawn") or {}).get("frame")
    rooms = {str(room) for room in record.get("claimed") or []}
    held = [cluster for cluster in world.clusters.values() if drawn(cluster) and rooms & set(cluster["rooms"])]
    for cluster in held:
        if not rooms.issuperset(cluster["rooms"]):
            return False
        if fitted_plan(world, cluster["roof"]):
            if frame is None or any(world.drawn_in.get(room) != frame for room in cluster["rooms"]):
                return False
        elif not (lidded(cluster, world.lids) or plain_lidded(cluster, world.plain_lids, world.plain_frames) or crowned(cluster, world)):
            return False
    return bool(held) and all(world.lids[room]["frame"] == frame for room in rooms & world.lids.keys())


def stay_reason(world, icon, rooms, people):
    kind = named_type(world, rooms)
    return "people: " + people if people in STAY_PEOPLE else "drawn as: " + icon if icon in FORT_ICONS else "named: " + kind if kind in STAY_KINDS else ""


def streets(world):
    found = [{"drawer": "kit_street", "place": key} for key in list(world.ring) + list(world.plots)]
    found += [{"drawer": "kit_street", "place": room + ":" + side} for room, lane in world.lanes.items() for side in lane.get("fronts") or {}]
    found += [{"drawer": "standing", "place": path} for path in world.standing]
    for room, facts in world.rooms.items():
        for prop in facts["look"].get("baked_props") or []:
            if str(prop["prop"]).split(":")[0].split("@")[0] in HOUSE_PROPS:
                found.append({"drawer": "row_model", "place": "%s:%s" % (room, prop["prop"])})
    for mesh, count in world.pieces.items():
        if mesh.startswith("kit:town/meshy-"):
            found += [{"drawer": "row_model", "place": "%s#%d" % (mesh, at)} for at in range(count)]
    return [dict(row, reason="", rooms=[], people="", frame="", type="", ruined=False, cells=0) for row in found]


def wall_kits(world):
    faces = collections.defaultdict(collections.Counter)
    for edge in world.edges:
        for end, facts in (("a", edge.get("kit_a")), ("b", edge.get("kit_b"))):
            room = edge.get(end)
            if facts and room in world.rooms and world.rooms[room]["sky"] == "roofed":
                faces[room][str(facts.get("kit") or facts.get("masonry") or "")] += 1
    return collections.Counter(count.most_common(1)[0][0] for count in faces.values())


def census(world):
    return roofs(world) + icons(world) + streets(world)


def totals(rows):
    table = {name: {"places": 0, "rooms": 0} for name in DRAWERS}
    for each in rows:
        table[each["drawer"]]["places"] += 1
        table[each["drawer"]]["rooms"] += len(each["rooms"])
    return table


def shares(rows):
    found = {}
    for family, drawers in FAMILIES.items():
        counts = collections.Counter(DRAWERS[each["drawer"]][0] for each in rows if each["drawer"] in drawers)
        every = sum(counts.values()) or 1
        found[family] = {"old": 100.0 * counts[OLD] / every, "old_and_stays": 100.0 * (counts[OLD] + counts[STAYS]) / every}
    return found


def rooms_on(rows):
    found = {}
    for family, drawers in FAMILIES.items():
        for status in (OLD, STAYS):
            rooms = {room for each in rows if each["drawer"] in drawers and DRAWERS[each["drawer"]][0] == status for room in each["rooms"]}
            if rooms:
                found["%s, %s" % (family, status)] = rooms
    return found


def spans(rooms):
    runs = []
    for number in sorted(map(int, rooms)):
        if runs and runs[-1][1] == number - 1:
            runs[-1][1] = number
        else:
            runs.append([number, number])
    return " ".join("%d" % low if low == high else "%d-%d" % (low, high) for low, high in runs)


def spanned(text):
    ends = [(run.split("-")[0], run.split("-")[-1]) for run in text.split()]
    return {str(number) for low, high in ends for number in range(int(low), int(high) + 1)}


def risen(now, record):
    known = spanned(record["map"])
    held = {name: spanned(text) for name, text in record["rooms"].items()}
    allowed = {name: rooms | held.get(name.replace(STAYS, OLD), set()) for name, rooms in held.items()}
    return {name: sorted((rooms & known) - allowed.get(name, set()), key=int) for name, rooms in now.items() if (rooms & known) - allowed.get(name, set())}


def roofed_off_kit(world):
    kit = kit_rooms(world)
    kit |= {room for space in world.outer.values() if space.get("way") for room in space["rooms"]}
    return sorted((room for room, facts in world.rooms.items() if facts["sky"] == "roofed" and room not in kit), key=int)


def wanted_types(world, rows):
    houses = [each for each in rows if each["rooms"] and DRAWERS[each["drawer"]][0] in (OLD, MODEL)]
    tops = [room for room, facts in world.rooms.items() if facts["sky"] == "open" and any(word in facts["text"] for word in BATTLEMENT)]
    return {
        "ruined house": [each["place"] for each in houses if each["ruined"]],
        "barn, stable, farm": [each["place"] for each in houses if named_type(world, each["rooms"]) == "farm"],
        "house of several rooms": [each["place"] for each in houses if len(each["rooms"]) > 1],
        "one room of several cells": [each["place"] for each in houses if each["drawer"].startswith(("roof", "hobbit")) and len(each["rooms"]) == 1
                                      and each["cells"] > 1],
        "battlement top named in the words": sorted(tops, key=int),
    }


def report(world, rows):
    lines = ["drawer         status  places  rooms  draws"]
    for name, count in totals(rows).items():
        lines.append("%-14s %-6s %7d %6d  %s" % (name, DRAWERS[name][0], count["places"], count["rooms"], DRAWERS[name][1]))
    lines.append("roofed rooms: %d, off the kit: %d" % (sum(facts["sky"] == "roofed" for facts in world.rooms.values()), len(roofed_off_kit(world))))
    lines.append("wall kit of roofed rooms: " + ", ".join("%s %d" % item for item in wall_kits(world).most_common()))
    for family, share in shares(rows).items():
        lines.append("%s: old %.1f percent, old and stays %.1f percent" % (family, share["old"], share["old_and_stays"]))
    reasons = collections.Counter(each["reason"] for each in rows if DRAWERS[each["drawer"]][0] == STAYS)
    lines.append("stays because: " + ", ".join("%s %d" % item for item in reasons.most_common()))
    for name in ("people", "type", "frame"):
        for status in (OLD, MODEL):
            count = collections.Counter(each[name] for each in rows if DRAWERS[each["drawer"]][0] == status and each["rooms"])
            lines.append("%s, %s places: %s" % (status, name, ", ".join("%s %d" % (key or "the land", n) for key, n in count.most_common(16))))
    for name, places in wanted_types(world, rows).items():
        lines.append("%s: %d (%s)" % (name, len(places), ", ".join(places[:8])))
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description="Which code draws each house of the baked world, by rooms and places")
    parser.add_argument("--root", default=ROOT)
    parser.add_argument("--json", metavar="FILE", help="write every row")
    args = parser.parse_args()
    world = Baked(args.root)
    rows = census(world)
    print(report(world, rows))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(rows, handle, indent=1)


if __name__ == "__main__":
    main()
