from __future__ import annotations

import argparse
import json
import math
import os
import random
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
VIEW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "orc_camp_view.json")
PART = "house_parts/orc_camp/"
MODELS = {"orc_cauldron": "props/meshy-orcish/Cauldron_Black", "orc_junk_heap": "props/meshy-orcish/Junk_Heap_Loot", "single_bones_heap": "props/meshy-singles-b/Single_Bones_Heap",
          "orc_meat_rail": PART + "meat-rail", "orc_skull_pole": PART + "skull-pole"}
ROOM, STOREY, WALL = 16.0, 4.6, 4.15
STEP = 1.6
WEST, NORTH, WIDE, LONG = -152.0, -224.0, 191, 232
TONE = {"id": "mume:15320792", "region": "dol_guldur", "palette": "7a8270", "saturation": 0.15}
WOOD = ("tree_mirk", "tree_mirk_b", "tree_ancient_c", "tree_mirk_c", "tree_ancient")
WOOD_HIGH = (8.5, 12.5)
DEAD, DARTS, CLEAR, BAND = 0.15, 14, 1, 4
STRIP = (("m1121_bracken", 0.6, 1.0, 5), ("m1121_dock_weeds", 0.4, 0.7, 3), ("m1121_barrier_bramble", 0.8, 1.2, 1), ("rustic_thorn_bush_dry", 0.6, 1.3, 3), ("m1121_stump_cut", 0.4, 0.7, 2),
         ("m1121_stump_splintered", 0.6, 1.1, 2), ("made_roots_tangled", 0.35, 0.6, 2), ("m1121_log_fallen", 0.4, 0.6, 1))


def model_box(file):
    with open(os.path.join(ROOT, "assets", file + ".glb"), "rb") as handle:
        raw = handle.read()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    ends = [doc["accessors"][part["attributes"]["POSITION"]] for mesh in doc["meshes"] for part in mesh["primitives"]]
    return [min(end["min"][k] for end in ends) for k in range(3)], [max(end["max"][k] for end in ends) for k in range(3)]


def lids(rooms):
    top = {(room["at"][0], room["at"][1]): max(other["storey"] * STOREY + other["floor"] for other in rooms if other["at"] == room["at"]) for room in rooms}
    return [{"file": PART + "lid-single", "at": [room["at"][0], room["storey"] * STOREY + room["floor"] + WALL, room["at"][1]], "turn": 0.0, "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}
            for room in rooms if room["roof"] and room["storey"] * STOREY + room["floor"] == top[room["at"][0], room["at"][1]]]


def things(rooms, rng):
    pieces, growth = [], []
    for room in rooms:
        for thing in room["things"]:
            kind = thing["pieces"][rng.randrange(len(thing["pieces"]))]
            at = [round(room["at"][0] + thing["at"][0], 2), 0.0, round(room["at"][1] + thing["at"][1], 2)]
            turn = round(math.radians(thing["facing"]), 3)
            if kind not in MODELS:
                if thing["prop"] != "fence_run":
                    growth.append({"kind": kind, "at": at, "turn": turn, "height": thing["height"]})
                continue
            low, high = model_box(MODELS[kind])
            scale = round(thing["height"] / (high[1] - low[1]), 3)
            pieces.append({"file": MODELS[kind], "at": [at[0], round(-low[1] * scale, 3) if "orc_camp" not in MODELS[kind] else 0.0, at[2]], "turn": turn, "mid": [0.0, 0.0, 0.0], "scale": [scale] * 3})
    return pieces, growth


def cells_off(x, z, ground):
    return min(max(abs(x - a), abs(z - b)) for a, b in ground) / ROOM - 0.5


def wood(ground, way, rng):
    rows = []
    cells = {(round(a / ROOM), round((b - ground[0][1]) / ROOM)) for a, b in ground}
    reach = CLEAR + BAND
    for i in range(min(c[0] for c in cells) - reach, max(c[0] for c in cells) + reach + 1):
        for j in range(min(c[1] for c in cells) - reach, max(c[1] for c in cells) + reach + 1):
            far = min(max(abs(i - a), abs(j - b)) for a, b in cells)
            if far <= CLEAR or (i == 0 and j * ROOM + ground[0][1] > way):
                continue
            for _ in range(DARTS):
                x, z = (i + rng.uniform(-0.46, 0.46)) * ROOM, ground[0][1] + (j + rng.uniform(-0.46, 0.46)) * ROOM
                dead = rng.random() < DEAD
                kind = "tree_dead" if dead else WOOD[min(int(rng.random() ** 1.4 * len(WOOD)), len(WOOD) - 1)]
                rows.append({"kind": kind, "at": [round(x, 2), -0.4, round(z, 2)], "turn": round(rng.uniform(0, math.tau), 2), "height": round(rng.uniform(*WOOD_HIGH) * (0.7 if dead else 1.0), 2)})
    return rows


def strip(ground, walls, rng):
    rows, kinds = [], [row for row in STRIP for _ in range(row[3])]
    while len(rows) < 620:
        x, z = rng.uniform(-90.0, 90.0), rng.uniform(-160.0, 60.0)
        far = cells_off(x, z, ground)
        if (abs(x) < 4.5 and z > -4.0) or min(max(abs(x - a), abs(z - b)) for a, b in walls) < 11.5 or far > 1.3 or rng.random() > 0.25 + far * 0.6:
            continue
        kind, small, big, _ = kinds[rng.randrange(len(kinds))]
        rows.append({"kind": kind, "at": [round(x, 2), -0.04, round(z, 2)], "turn": round(rng.uniform(0, math.tau), 2), "height": round(rng.uniform(small, big), 2)})
    return rows


def smooth(value):
    value = min(1.0, max(0.0, value))
    return value * value * (3.0 - 2.0 * value)


def land(ground, yard, fires):
    height, litter, mud, ash = [], [], [], []
    for j in range(LONG):
        z = NORTH + STEP * j
        for i in range(WIDE):
            x = WEST + STEP * i
            far = cells_off(x, z, ground)
            inside = smooth(1.0 - cells_off(x, z, yard) / 0.35)
            patch = 0.5 + 0.5 * math.sin(x * 0.31 + 2.0 * math.sin(z * 0.17)) * math.sin(z * 0.27 + 1.7 * math.sin(x * 0.13))
            trail = smooth((5.0 - abs(x + 1.2 * math.sin(z / 9.0))) / 2.2) if z > -60.0 else 0.0
            fire = max(smooth(1.0 - (math.hypot(x - a, z - b) - 1.5) / 3.5) for a, b in fires)
            height.append(0 if far <= 0.0 else round(8.0 * patch * min(1.0, far)))
            mud.append(round(9 * max(0.9 * trail, inside * (0.35 + 0.5 * patch), 0.15)))
            litter.append(round(9 * (1.0 - 0.9 * trail) * max(smooth(far + 0.2), inside * 0.45 * (1.0 - patch))))
            ash.append(round(9 * max(fire, 0.25 * inside * patch, 0.3 * trail)))
    return {"x": [WEST, STEP, WIDE], "z": [NORTH, STEP, LONG], "height": height, "soil": [9] * len(height), "litter": litter, "mud": mud, "ash": ash}


def main():
    given = argparse.ArgumentParser(description="The orc camp's lab scene from its laid pieces and rooms")
    given.add_argument("laid", help="{pieces, rooms}: the frame's kit pieces and rooms in the scene's units, the gate at the origin")
    with open(given.parse_args().laid, encoding="utf-8") as handle:
        laid = json.load(handle)
    rng = random.Random(753)
    rooms = laid["rooms"]
    ground = [room["at"] for room in rooms if room["storey"] == 0]
    yard = [at for at in ground if at[1] < 0.0]
    pieces, growth = things(rooms, rng)
    fires = [(row["at"][0], row["at"][2]) for row in pieces if row["file"] == MODELS["orc_cauldron"]]
    leaves = [{"gate": "orc-camp", "at": [0.0, 0.0, 0.0], "turn": 0.0}]
    lights = [{"at": [a, 1.4, b], "range": 14.0, "energy": 5.0} for a, b in fires]
    lights += [{"at": [side * 3.6, 4.2, 2.2], "range": 15.0, "energy": 5.0} for side in (-1, 1)]
    lights += [{"at": [room["at"][0], STOREY + 2.2, room["at"][1]], "range": 12.0, "energy": 3.0} for room in rooms if room["storey"] == 1 and room["roof"]]
    decks = [{"at": [room["at"][0], STOREY, room["at"][1]]} for room in rooms if room["storey"] == 1]
    scene = {"origin": [0.0, 0.0], "pieces": laid["pieces"] + lids(rooms) + pieces, "decks": decks, "growth": wood(ground, 20.0, rng) + strip(ground, yard, rng) + growth, "tone": TONE,
             "leaves": leaves, "houses": [], "lights": lights, "land": land(ground, yard, fires)}
    with open(VIEW, "w", encoding="utf-8") as handle:
        json.dump(scene, handle, separators=(",", ":"))
    print("orc_camp_scene: %d pieces, %d decks, %d growth" % (len(scene["pieces"]), len(decks), len(scene["growth"])))


if __name__ == "__main__":
    main()
