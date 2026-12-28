from __future__ import annotations

import argparse
import json
import os
import zlib

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.inputs import hand_layers
from bake.inputs import regions
from bake.shared import tile_pieces
from bake.shared.tile_pieces import digest_of

STEP = "land_inputs"
FILE = "land_inputs.bin"
FORMAT = "land_inputs"
VERSION = 3
TILE = 64
WORLD = ""
COUNTRY_INNER = 1.5
COUNTRY_REACH = 3.6
REGION_WHOLE = 2.0
REGION_REACH = 6
REGION_ROCK_TERRAINS = ("MOUNTAINS", "HILLS")
MARGIN = {"country": int(np.ceil(COUNTRY_REACH)), "rock": 2 * REGION_REACH, "owned": 0}
CELL_EDGE = 0.01
PALETTE = {
    "grass_color": "6a7357", "meadow_color": "6f7659", "brush_color": "646c55", "forest_color": "485c45",
    "marsh_color": "5d6752", "rock_color": "62625e", "high_rock_color": "83837d", "scree_color": "85806e", "snow_color": "d8d9d4",
    "shore_color": "89857f", "water_color": "3e4f57", "river_color": "212e2b", "road_color": "7b6f57",
    "deep_sea_color": "2f5372",
}
PALETTE_TERRAINS = {"grass_color": "FIELD", "brush_color": "BRUSH", "forest_color": "FOREST", "rock_color": "MOUNTAINS"}
MEADOW_TURN = (1.047, 1.026, 1.023)
MARSH_TURN = (1.08, 1.06, 0.89)
ROCK_HAND = os.path.join(PROJECT, "data", "overlays", "rock_hand.json")
LAYOUT_FIELDS = ("frames", "rects", "places", "_world_cells")
F32 = np.float32


class Box:
    def __init__(self, west, north, wide, deep):
        self.west, self.north, self.wide, self.deep = int(west), int(north), int(wide), int(deep)

    @classmethod
    def of(cls, box):
        return cls(box["west"], box["north"], box["east"] - box["west"] + 1, box["north"] - box["south"] + 1)

    def at(self, x, y):
        return x - self.west, self.north - y

    def grown(self, by):
        return Box(self.west - by, self.north + by, self.wide + 2 * by, self.deep + 2 * by)

    def holds(self, x, y):
        col, row = self.at(x, y)
        return 0 <= col < self.wide and 0 <= row < self.deep

    def key(self):
        return (self.west, self.north, self.wide, self.deep)


def html(hex_colour):
    text = str(hex_colour).lstrip("#")
    return tuple(F32(int(text[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


def to_byte(values):
    return np.clip(np.floor(np.asarray(values, np.float64) * 255.0 + 0.5), 0, 255).astype(np.uint8)


def pixel_byte(values):
    return np.clip(np.floor(np.asarray(values, np.float32).astype(np.float64) * 255.0), 0, 255).astype(np.uint8)


def smoothstep(edge0, edge1, x):
    t = np.clip((np.asarray(x, np.float64) - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def palette(overlay):
    result = {key: html(value) for key, value in PALETTE.items()}
    terrains = overlay.get("terrain") or {}
    for key, terrain in PALETTE_TERRAINS.items():
        patch = terrains.get(terrain) or {}
        if "ground_color" in patch:
            result[key] = html(patch["ground_color"])
    if "ground_color" in (terrains.get("FIELD") or {}):
        result["meadow_color"] = tuple(F32(c * F32(t)) for c, t in zip(result["grass_color"], MEADOW_TURN))
    if "ground_color" in (terrains.get("SHALLOW") or {}):
        result["marsh_color"] = tuple(F32(c * F32(t)) for c, t in zip(html(terrains["SHALLOW"]["ground_color"]), MARSH_TURN))
    return result


def country_kernel():
    reach = int(np.ceil(COUNTRY_REACH))
    d = np.arange(-reach, reach + 1)
    length = np.sqrt((d[None, :] * d[None, :] + d[:, None] * d[:, None]).astype(F32))
    return to_byte((1.0 - smoothstep(COUNTRY_INNER, COUNTRY_REACH, length.astype(np.float64))))


def country(rooms, box):
    kinds = np.zeros((box.deep, box.wide), np.uint8)
    mountains = []
    for room in rooms:
        if not box.holds(room["x"], room["y"]):
            continue
        col, row = box.at(room["x"], room["y"])
        if room["terrain"] == "MOUNTAINS":
            mountains.append((col, row))
            kinds[row, col] = 2
        elif kinds[row, col] == 0:
            kinds[row, col] = 1
    kernel = country_kernel()
    reach = kernel.shape[0] // 2
    values = np.zeros((box.deep, box.wide), np.uint8)
    for col, row in mountains:
        r0, r1, c0, c1 = max(row - reach, 0), min(row + reach + 1, box.deep), max(col - reach, 0), min(col + reach + 1, box.wide)
        part = kernel[r0 - row + reach:r1 - row + reach, c0 - col + reach:c1 - col + reach]
        here = values[r0:r1, c0:c1]
        np.copyto(here, np.maximum(here, part), where=kinds[r0:r1, c0:c1] != 1)
    return values


def land_rock(land, rock):
    own = html(land["rock"]) if "rock" in land else rock
    dip = F32(min(max(float(land.get("strata_dip", 1.0)) * 0.5, 0.0), 1.0))
    return np.array(list(own) + [dip], F32)


def range_cells(summits, box):
    out, seen = [], set()
    for summit in summits:
        at = summit.get("at") if isinstance(summit, dict) else None
        if not isinstance(at, list):
            continue
        cx, cy, radius = float(at[0]), float(at[1]), float(summit.get("radius", 0.0))
        for y in range(int(np.floor(cy - radius)), int(np.ceil(cy + radius)) + 1):
            for x in range(int(np.floor(cx - radius)), int(np.ceil(cx + radius)) + 1):
                col, row = box.at(x, y)
                if not box.holds(x, y) or float(np.hypot(F32(x - cx), F32(y - cy))) > radius or (row, col) in seen:
                    continue
                seen.add((row, col))
                out.append((row, col))
    return out


def spots_reaching(spots, box):
    return [s for s in spots if float(s["at"][0]) + float(s["reach"]) >= box.west and float(s["at"][0]) - float(s["reach"]) <= box.west + box.wide
            and float(s["at"][1]) - float(s["reach"]) <= box.north and float(s["at"][1]) + float(s["reach"]) >= box.north - box.deep]


def rock_said(rooms, ranges, spots, overlay):
    if any("rock" in regions.land_of_area(r["area"], overlay) for r in ranges):
        return True
    if any("rock" in room["land"] or "strata_dip" in room["land"] for room in rooms if room["terrain"] in REGION_ROCK_TERRAINS):
        return True
    return bool(spots)


def rock_start_order(room):
    return (-room["y"], room["x"], len(str(room["id"])), str(room["id"]))


def region_rock(rooms, ranges, spots, overlay, box, rock):
    lands = [np.array(list(rock) + [F32(0.5)], F32)]
    index = {}
    owner = np.full((box.deep, box.wide), -1, np.int32)
    distance = np.zeros((box.deep, box.wide), np.int32)
    queue = []

    def land_of(land):
        key = "%s|%s" % (land.get("rock", ""), land.get("strata_dip", ""))
        if key not in index:
            index[key] = len(lands)
            lands.append(land_rock(land, rock))
        return index[key]

    for range_ in ranges:
        land = regions.land_of_area(range_["area"], overlay)
        if "rock" not in land:
            continue
        which = land_of(land)
        for row, col in range_cells(range_["summits"], box):
            if owner[row, col] < 0:
                owner[row, col] = which
                queue.append((row, col))
    for room in sorted(rooms, key=rock_start_order):
        if room["terrain"] not in REGION_ROCK_TERRAINS or not box.holds(room["x"], room["y"]):
            continue
        col, row = box.at(room["x"], room["y"])
        if owner[row, col] >= 0:
            continue
        owner[row, col] = land_of(room["land"])
        queue.append((row, col))
    head = 0
    while head < len(queue):
        row, col = queue[head]
        head += 1
        step = distance[row, col]
        if step >= REGION_REACH:
            continue
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                ny, nx = row + dy, col + dx
                if (dx == 0 and dy == 0) or nx < 0 or ny < 0 or nx >= box.wide or ny >= box.deep or owner[ny, nx] >= 0:
                    continue
                owner[ny, nx] = owner[row, col]
                distance[ny, nx] = step + 1
                queue.append((ny, nx))
    neutral = lands[0]
    image = np.empty((box.deep, box.wide, 4), F32)
    image[:] = neutral
    table = np.array(lands, F32)
    coloured = owner > 0
    weight = (1.0 - smoothstep(REGION_WHOLE, float(REGION_REACH), distance.astype(np.float64))).astype(F32)
    mixed = neutral + (table[np.maximum(owner, 0)] - neutral) * weight[..., None]
    image[coloured] = mixed[coloured]
    out = pixel_byte(image)
    paint_spots(out, box, spots_reaching(spots, box))
    return out


def paint_spots(image, box, spots):
    for spot in spots:
        cx, cy = float(spot["at"][0]), float(spot["at"][1])
        whole, reach = float(spot["whole"]), float(spot["reach"])
        own = np.array(html(spot["rock"]), F32)
        for row in range(max(0, box.north - int(np.ceil(cy + reach))), min(box.deep, box.north - int(np.floor(cy - reach)) + 1)):
            for col in range(max(0, int(np.floor(cx - reach)) - box.west), min(box.wide, int(np.ceil(cx + reach)) - box.west + 1)):
                length = float(np.hypot(F32(box.west + col - cx), F32(box.north - row - cy)))
                weight = F32(1.0 - smoothstep(whole, reach, length))
                if weight <= 0.0:
                    continue
                was = image[row, col, :3].astype(F32) / F32(255.0)
                image[row, col, :3] = pixel_byte(was + (own - was) * weight)


def plate_cut(plates):
    whole, partial = set(), []
    for rid in sorted(plates):
        x0, y0, x1, y1 = plates[rid]
        low = (int(np.floor(x0 + 0.5 + 0.5)), int(np.floor(y0 + 0.5 + 0.5)))
        high = (int(np.floor(x1 - 0.5 + 0.5)), int(np.floor(y1 - 0.5 + 0.5)))
        if np.hypot(x0 - (low[0] - 0.5), y0 - (low[1] - 0.5)) >= CELL_EDGE or np.hypot(x1 - (high[0] + 0.5), y1 - (high[1] + 0.5)) >= CELL_EDGE:
            partial.append((float(x0), float(y0), float(x1), float(y1)))
            continue
        whole.update((x, y) for x in range(low[0], high[0] + 1) for y in range(low[1], high[1] + 1))
    return whole, partial


def owned_image(mask, whole, box):
    out = np.where(mask, 255, 0).astype(np.uint8)
    for x, y in whole:
        if box.holds(x, y):
            col, row = box.at(x, y)
            out[row, col] = 0
    return out


def tiles_of(box):
    return [(x, y) for y in range(0, box.deep, TILE) for x in range(0, box.wide, TILE)]


def tile_name(tile):
    return "%d_%d" % tile


def tile_box(box, tile):
    x, y = tile
    return Box(box.west + x, box.north - y, min(TILE, box.wide - x), min(TILE, box.deep - y))


def rooms_in(rooms, box):
    return [r for r in rooms if box.holds(r["x"], r["y"])]


def cut(array, box, part):
    col, row = part.west - box.west, box.north - part.north
    return array[row:row + part.deep, col:col + part.wide]


class Inputs:
    def __init__(self, box, rooms, overlay, ranges, spots, mask, plates, held=None):
        self.box, self.rooms, self.overlay, self.ranges, self.spots, self.mask, self.plates = box, rooms, overlay, ranges, spots, mask, plates
        self.held = {frame: sorted(rids, key=lambda rid: (len(rid), rid)) for frame, rids in sorted(dict(held or {}).items())}
        self.palette = palette(overlay)
        self.whole, self.partial = plate_cut(plates)
        self.said = rock_said(rooms, ranges, spots_reaching(spots, box), overlay)

    def ctx(self):
        return {"palette": digest_of(sorted(self.palette.items())), "ranges": digest_of(self.ranges), "spots": digest_of(self.spots),
                "box": digest_of(self.box.key()), "said": digest_of(self.said),
                "range_land": digest_of([sorted(regions.land_of_area(r["area"], self.overlay).items()) for r in self.ranges])}

    def reads(self, tile):
        part = tile_box(self.box, tile)
        reads = {}
        for name in ("country", "rock"):
            window = part.grown(MARGIN[name])
            reads[name] = digest_of([(r["x"], r["y"], r["terrain"], sorted(r["land"].items())) for r in rooms_in(self.rooms, window)])
        reads["mask"] = digest_of(cut(self.mask, self.box, part))
        reads["plates"] = digest_of(sorted(c for c in self.whole if part.holds(*c)))
        return reads

    def solve(self, tile):
        part = tile_box(self.box, tile)
        layers = []
        window = part.grown(MARGIN["country"])
        layers.append(cut(country(rooms_in(self.rooms, window), window), window, part))
        if self.said:
            window = part.grown(MARGIN["rock"])
            layers.append(cut(region_rock(rooms_in(self.rooms, window), self.ranges, self.spots, self.overlay, window,
                                          self.palette["rock_color"]), window, part).reshape(part.deep, part.wide * 4))
        layers.append(owned_image(cut(self.mask, self.box, part), self.whole, part))
        return b"".join(np.ascontiguousarray(layer).tobytes() for layer in layers)


def unpack(inputs, tile, data):
    part = tile_box(inputs.box, tile)
    n = part.deep * part.wide
    at, out = 0, {}
    out["country"] = np.frombuffer(data, np.uint8, n, at).reshape(part.deep, part.wide)
    at += n
    if inputs.said:
        out["rock"] = np.frombuffer(data, np.uint8, 4 * n, at).reshape(part.deep, part.wide, 4)
        at += 4 * n
    out["owned"] = np.frombuffer(data, np.uint8, n, at).reshape(part.deep, part.wide)
    return out


def build(inputs, store=None, say=print):
    tiles = tiles_of(inputs.box)
    names = {t: tile_name(t) for t in tiles}
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        dirty = record.plan([names[t] for t in tiles], ctx=inputs.ctx(), tile_in={names[t]: inputs.reads(t) for t in tiles})
        kept = record.kept_bytes([names[t] for t in tiles if names[t] not in dirty])
        todo = [t for t in tiles if names[t] not in kept]
        solved = {t: inputs.solve(t) for t in todo}
        say("  land inputs (pieces, %s): %s" % (STEP, tile_pieces.summary(record, {names[t] for t in todo}, [t for t in tiles if t not in solved])))
        outcomes = {names[t]: zlib.compress(solved[t], 6) for t in todo}
        outcomes.update({names[t]: None for t in tiles if t not in solved})
        record.finish(outcomes)
        pieces = {t: solved[t] if t in solved else zlib.decompress(kept[names[t]]) for t in tiles}
    finally:
        record.close()
    return assemble(inputs, pieces)


def assemble(inputs, pieces):
    box = inputs.box
    whole = {"country": np.zeros((box.deep, box.wide), np.uint8), "owned": np.zeros((box.deep, box.wide), np.uint8)}
    if inputs.said:
        whole["rock"] = np.zeros((box.deep, box.wide, 4), np.uint8)
    for tile, data in pieces.items():
        part = tile_box(box, tile)
        for name, layer in unpack(inputs, tile, data).items():
            cut(whole[name], box, part)[...] = layer
    return whole


def game_value(inputs, images):
    from bake.shared import game_file
    box = inputs.box
    return {
        "format": FORMAT, "version": game_file.Int(VERSION),
        "box": game_file.Rect(float(box.west), float(box.north), float(box.wide), float(box.deep)),
        "palette": {key: game_file.Colour(*[float(c) for c in value], 1.0) for key, value in sorted(inputs.palette.items())},
        "country": bytes(images["country"].tobytes()),
        "rock": bytes(images["rock"].tobytes()) if "rock" in images else b"",
        "owned": bytes(images["owned"].tobytes()),
        "plate_cuts": [game_file.Rect(x0, y0, x1 - x0, y1 - y0) for x0, y0, x1, y1 in inputs.partial],
        "held_rooms": {frame: list(rids) for frame, rids in inputs.held.items()},
    }


def file_bytes(inputs, images):
    from bake.shared import game_file, godot_bytes
    return godot_bytes.stored(game_file.encode(game_value(inputs, images), native=True))


def export(out_dir, inputs, images, say=print):
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, FILE), "wb") as handle:
        handle.write(file_bytes(inputs, images))
    say("  land inputs: %s (%d x %d cells, rock %s, %d plate cuts, %d held until their floor draws)" % (
        FILE, inputs.box.wide, inputs.box.deep, "yes" if inputs.said else "none", len(inputs.partial), sum(len(rids) for rids in inputs.held.values())))


def hand_reads():
    ranges, spots = [], []
    read = json.load(open(ROCK_HAND)) if os.path.exists(ROCK_HAND) else {}
    land = hand_layers.read("land")
    summits = {str(s.get("id", "")): {"at": s["at"], "radius": float(s.get("radius", 1.5))}
               for s in land.get("summits") or [] if isinstance(s, dict) and isinstance(s.get("at"), list) and len(s["at"]) == 2}
    for range_ in read.get("ranges") or []:
        if not isinstance(range_, dict) or not range_.get("area") or not isinstance(range_.get("summits"), list) \
                or not range_.get("reason") or not range_.get("author") or not range_.get("made"):
            continue
        mass = [summits[str(i)] for i in range_["summits"] if str(i) in summits]
        if mass:
            ranges.append({"area": str(range_["area"]), "summits": mass})
    for spot in read.get("spots") or []:
        if valid_spot(spot):
            spots.append(spot)
    return ranges, spots


def valid_spot(spot):
    if not isinstance(spot, dict):
        return False
    at, rock = spot.get("at"), str(spot.get("rock", ""))
    try:
        html(rock)
    except ValueError:
        return False
    return isinstance(at, list) and len(at) == 2 and len(rock.lstrip("#")) == 6 \
        and float(spot.get("reach", 0.0)) > float(spot.get("whole", 0.0)) and float(spot.get("whole", -1.0)) >= 0.0 \
        and bool(spot.get("reason")) and bool(spot.get("author")) and bool(spot.get("made"))


def world_rooms(layout, mm, keys, overlay):
    from bake.ground_owners import ground_owners
    from bake.inputs import room_reading as rr
    from bake.room_rules.room_facts import death_kind
    frames, rects, places = (ground_owners.plain(layout.get(n, {})) for n in ("frames", "rects", "places"))
    realised, frame_of, local = rects.get("realised", {}), frames.get("frame_of", {}), places.get("local", {})
    rooms = []
    for cell, ids in sorted(ground_owners.plain(layout["_world_cells"]).items()):
        for rid in sorted(ids, key=lambda i: (len(str(i)), str(i))):
            rid = str(rid)
            frame = realised[rid] if rid in realised else frame_of.get(rid, WORLD)
            room = mm.get(int(rid)) if rid.isdigit() else None
            if str(frame) != WORLD or room is None or death_kind.undrawn(rr.deathtrap(room), room.get("name"), room.get("desc")):
                continue
            x, y, z = local.get(rid, cell)
            if z != 0:
                continue
            key = keys.get(int(rid)) or ""
            rooms.append({"id": rid, "x": int(x), "y": int(y), "terrain": room["terrain"] or "FIELD",
                          "land": regions.land_of_room(room["area"] or "", key, overlay)})
    return rooms


def plates_of(owners):
    from bake.ground_owners import ground_owners
    plates, held = {}, {}
    laid = ground_owners.world_cells_laid(owners)
    for rid, (frame, storey, rect) in owners.rooms.items():
        if frame != WORLD:
            if frame in owners.frame_lands and ground_owners.drawn_when(owners, rid).startswith(ground_owners.FLOOR):
                held.setdefault(frame, []).append(rid)
            continue
        if storey != 0 or ground_owners.land_draws(owners, rid):
            continue
        if ground_owners.land_waits(owners, rid, laid):
            held.setdefault(WORLD, []).append(rid)
        else:
            plates[rid] = rect
    return plates, held


def read_inputs(input_dir, store, map_path):
    from bake.ground_owners import ground_owners
    from bake.layout import baked_layout
    from bake.shared import world_io
    from bake.inputs import room_reading as rr
    world = world_io.WorldFolder(input_dir)
    meta = world.json("world.json")
    box = Box.of(meta["box"])
    layout = baked_layout.read(store.reader(), LAYOUT_FIELDS)["layout"]
    mm = rr.load(map_path)
    keys, _ = rr.by_key(mm)
    overlay = regions.load()
    ranges, spots = hand_reads()
    mask = world_io.read_mask(world, meta["surface"]["mask"])
    plates, held = plates_of(ground_owners.read(input_dir, store))
    return Inputs(box, world_rooms(layout, mm, keys, overlay), overlay, ranges, spots, mask, plates, held)


def from_pieces(input_dir, store, map_path):
    inputs = read_inputs(input_dir, store, map_path)
    pieces = {}
    for tile in tiles_of(inputs.box):
        data = tile_pieces.read_piece(store.path, "%s.tile" % STEP, tile_name(tile))
        if data is None:
            raise RuntimeError("land inputs: no piece %s.tile %s in the store: the land_inputs step runs first" % (STEP, tile_name(tile)))
        pieces[tile] = zlib.decompress(data)
    return inputs, assemble(inputs, pieces)


def run(input_dir, out_dir, store=None, map_path=None, say=print):
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    store = store if store is not None else Store(store_path())
    inputs = read_inputs(input_dir, store, map_path or paths.map_path())
    export(out_dir, inputs, build(inputs, store, say), say)


def main(argv=None):
    parser = argparse.ArgumentParser(description="python3 -m bake.land_inputs.land_inputs --in=DIR --out=DIR: the land's inputs computed once in the bake: country, regions' rock, owned, palette")
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--map", default=None)
    args = parser.parse_args(argv)
    run(args.input_dir, args.out, map_path=args.map)


if __name__ == "__main__":
    main()
