from __future__ import annotations

import argparse
import json
import math
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.side_pieces.side_kits import LINING_DEPTH, LOOK_WALL_DEPTH, across_box, doorway_fit, module_depth, whole_file
from tools.house_lab import part_mesh as M

KITS = "data/props/wall_kits.json"
OPENINGS = "data/doorway_openings.json"
TALL = 4.15
MODULE = 4.0
APART = 18.0
ROW = 30.0
STRETCH = 1.02
LOOKS = ("earth", "timber", "rough")
SWUNG = math.radians(100.0)
STATIONS = (("bree", "bree_house"), ("bree-board", "bree_board"), ("old-stone", "old_stone"), ("fornost", "fornost_house"),
            ("fornost-ruined", "fornost_ruined"), ("tharbad", "tharbad_house"), ("orc-logs", "orc_logs"), ("orc-stone", "orc_stone"),
            ("edhil-ruin", "elven_edhil_ruined"))
ROOMS = (("room-post", "bree_house"), ("room-old-stone", "old_stone"), ("room-old-stone-worn", "old_stone_ruined"),
         ("room-fornost", "fornost_house"), ("room-fornost-worn", "fornost_ruined"))
LATER = (("hewn", "cut_rock", "wall_detail"), ("stone-leaf", "cut_stone", "wall"), ("earth", "earth", "wall"),
         ("timber-gate", "timber", "wall"), ("rough-gate", "rough", "wall"), ("iron-gate", "iron", "wall"), ("lorien", "lorien_guard", "wall_detail"))
LATER_ROOMS = (("room-hewn", "cut_rock"), ("room-earth", "earth"), ("room-lorien", "lorien_guard"))


class Scene:
    def __init__(self):
        with open(KITS, encoding="utf-8") as handle:
            said = json.load(handle)
        self.kits = said["kits"]
        self.lent(said["leaves"], {row["file"].rsplit("/", 2)[-2]: row for row in said["plain_leaves"]})
        with open(OPENINGS, encoding="utf-8") as handle:
            self.openings = json.load(handle)["openings"]
        self.pieces = []
        self.views = []
        self.held = {}

    def lent(self, leaves, plain):
        earth = {name: "../house_parts/earth_walls/" + name.replace("_", "-") for name in ("wall", "wall_half", "gate")}
        self.kits["earth"] = {"files": earth, "own_leaf": plain["mannish"]}
        for look, wall, gate in (("timber", "bree/board-wall", "timber/gate"), ("rough", "old_stone/wall", "old_stone/gate")):
            files = {"wall": "../house_parts/" + wall, "wall_half": "../house_parts/%s-half" % wall, "gate": "../house_parts/" + gate}
            self.kits[look] = {"files": files, "own_leaf": leaves["timber_gate"]}
        self.kits["cut_stone"] = dict(self.kits["cut_rock"], own_leaf=leaves["plain_stone"])
        self.kits["cut_rock"] = dict(self.kits["cut_rock"], own_leaf=leaves["plain"])
        self.kits["iron"] = dict(self.kits["old_stone"], own_leaf=leaves["iron_gate"])

    def bounds(self, file):
        if file not in self.held:
            self.held[file] = [[float(v) for v in end] for end in M.bounds(M.read(os.path.join("assets", file + ".glb")))]
        return self.held[file]

    def file(self, kit, part):
        return os.path.normpath(os.path.join("wallkits", self.kits[kit]["files"][part]))

    def put(self, file, at, turn=0.0, scale=(1.0, 1.0, 1.0), mid=(0.0, 0.0, 0.0), mirror=False, finish=None):
        row = {"file": file, "at": [round(v, 4) for v in at], "turn": round(turn, 4), "mid": [round(v, 4) for v in mid],
               "scale": [round(v, 4) for v in scale]}
        if mirror:
            row["mirror"] = True
        if finish:
            row["finish"] = finish
        self.pieces.append(row)

    def corner(self, kit, x, z):
        file = self.file(kit, "corner")
        low, high = self.bounds(file)
        self.put(file, (x - (low[0] + high[0]) / 2, 0.0, z - (low[2] + high[2]) / 2))

    def depth(self, file):
        return -self.bounds(file)[0][2]

    def scale_across(self, file, look):
        return LOOK_WALL_DEPTH if look else module_depth(file.removeprefix("wallkits/"))

    def wall(self, file, at, turn, look=False):
        self.put(file, at, turn, (STRETCH, 1.0, self.scale_across(file, look)))
        if look or not whole_file(file.removeprefix("wallkits/")):
            self.put(file, at, turn + math.pi, (STRETCH, 1.0, LINING_DEPTH / self.depth(file)))

    def pillar(self, kit, x, z):
        parts = self.kits[kit].get("pillar_parts")
        if not parts:
            return
        files = {name: os.path.normpath(os.path.join("wallkits", parts[name])) for name in ("foot", "shaft", "head")}
        foot, shaft, head = (self.bounds(files[name])[1][1] for name in ("foot", "shaft", "head"))
        self.put(files["foot"], (x, 0.0, z))
        self.put(files["shaft"], (x, foot, z), scale=(1.0, (TALL - foot - head) / shaft, 1.0))
        self.put(files["head"], (x, TALL - head, z))

    def gate_fit(self, kit, wall):
        gate = self.file(kit, "gate").removeprefix("wallkits/").removeprefix("../")
        near = self.depth(wall) * self.scale_across(wall, kit in LOOKS)
        far = near if not (kit in LOOKS) and whole_file(wall.removeprefix("wallkits/")) else LINING_DEPTH
        scale = doorway_fit(gate, near, far)[0]
        return scale, (near - far) / 2.0 - sum(across_box(gate)) / 2.0 * scale

    def leaves(self, kit, x, z, angle, deepness, aside):
        own = self.kits[kit]["own_leaf"]
        file = os.path.normpath(os.path.join("wallkits", own["file"]))
        gate = self.file(kit, "gate")
        opening = self.openings[gate.removeprefix("wallkits/").removeprefix("../")]
        half, high, deep = opening["width"] / 2, opening["height"], opening["depth"] / 2 * deepness
        low, top = self.bounds(file)
        wide, tall = top[0] - low[0], top[1] - low[1]
        wider = (2 * half / own["size"][0]) / (high / own["size"][1])
        count = 2 if own["pair"] or abs(math.log(wider * 0.5)) < abs(math.log(wider)) else 1
        across, up = 2 * half / (wide * count), high / tall
        stretch = (across, up, min(across, up))
        offset = (-top[0], -low[1], -low[2])
        for index in range(count):
            left = index == 1
            hinge = wide * across * (1.0 if count == 2 else 0.5)
            mid = [s * v for s, v in zip(stretch, offset, strict=True)]
            if left:
                mid[0] = -mid[0]
            self.put(file, (x + (-hinge if left else hinge), 0.0, z + aside - deep), angle if left else -angle, stretch, mid, left, own.get("finish"))

    def station(self, name, kit, x, z, angle, walls):
        deepness, aside = self.gate_fit(kit, walls[0])
        self.put(self.file(kit, "gate"), (x, 0.0, z + aside), scale=(1.0, 1.0, deepness))
        for side, file in zip((-1.0, 1.0), walls, strict=True):
            self.wall(file, (x + side * MODULE, 0.0, z), math.pi, kit in LOOKS)
        for side in (-1.0, 1.0):
            if "corner" in self.kits[kit]["files"]:
                self.corner(kit, x + side * 1.5 * MODULE, z)
        self.leaves(kit, x, z, angle, deepness, aside)
        self.pillar(kit, x + 4.6, z + 1.8)
        aside = 3.5 if angle else 0.0
        self.view(name, x + aside, z + 11.5, (x, 1.9, z))

    def view(self, name, eye_x, eye_z, to, sun=0.0, lift=0.3):
        self.views.append("%s:%g,%g,%g,%g,%g,%g,%g" % (name, eye_x, eye_z, *to, sun, lift))

    def stations(self):
        for row, (name, kit) in enumerate(STATIONS):
            z = -ROW * row
            wall, half = self.file(kit, "wall"), self.file(kit, "wall_half")
            if name == "edhil-ruin":
                folder = os.path.dirname(wall)
                self.station(name + "-closed", kit, 0.0, z, 0.0, (wall, folder + "/ruin-wall-window"))
                self.station(name + "-open", kit, APART, z, SWUNG, (folder + "/ruin-wall-broken", self.file("rivendell_house", "wall")))
                self.wall(half, (APART + 9.0, 0.0, z), math.pi)
            else:
                self.station(name + "-closed", kit, 0.0, z, 0.0, (wall, wall))
                self.station(name + "-open", kit, APART, z, SWUNG, (wall, half if name.startswith("orc") else wall))
            self.view(name + "-corner", 9.5, z + 4.0, (6.0, 2.0, z - 0.3), 40.0)

    def box(self, kit, wall, x, z):
        for side in (-2.0, 2.0):
            self.wall(wall, (x + side, 0.0, z - MODULE), math.pi, kit in LOOKS)
            self.wall(wall, (x - MODULE, 0.0, z + side), -math.pi / 2, kit in LOOKS)
            self.wall(wall, (x + MODULE, 0.0, z + side), math.pi / 2, kit in LOOKS)

    def rooms(self):
        z = -ROW * len(STATIONS)
        for index, (name, kit) in enumerate(ROOMS):
            x = APART * index
            wall = self.file(kit, "wall")
            self.box(kit, wall, x, z)
            for sx in (-1.0, 1.0):
                if "corner" in self.kits[kit]["files"]:
                    self.corner(kit, x + sx * MODULE, z - MODULE)
                for pz in (-1.8, 1.2):
                    self.pillar(kit, x + sx * 1.9, z + pz)
            self.view(name, x, z + 7.5, (x, 1.9, z - 1.5), 25.0, 0.5)
            self.view(name + "-near", x + 0.2, z + 3.4, (x - 1.9, 2.0, z + 0.9), 25.0, 0.0)

    def battlements(self):
        z = -ROW * (len(STATIONS) + 1)
        files = ["house_parts/%s/%s" % (stone, name) for stone in ("old_stone", "rivendell") for name in ("battlement", "battlement-ruined")]
        for index, file in enumerate(files):
            x = 10.0 * index
            for side in (-2.0, 2.0):
                self.put(file, (x + side, 0.0, z))
        self.view("battlements", 15.0, z + 16.0, (15.0, 0.8, z), 25.0)
        for index, name in ((0, "battlement-old-stone"), (2, "battlement-elven"), (3, "battlement-elven-ruined")):
            x = 10.0 * index
            self.view(name, x + 2.0, z + 3.8, (x, 0.7, z), 35.0, 0.0)
        top = z - ROW
        wall = self.file("rivendell_house", "wall")
        for k, name in enumerate(("battlement", "battlement", "battlement-ruined")):
            self.wall(wall, (MODULE * k, 0.0, top), math.pi)
            body = (self.depth(wall) * self.scale_across(wall, False) - LINING_DEPTH) / 2
            self.put("house_parts/rivendell/" + name, (MODULE * k, TALL, top + body), scale=(STRETCH, 1.0, 1.0))
        self.view("battlement-on-wall", 9.0, top + 12.0, (4.0, 4.0, top), 25.0)

    def later(self):
        first = len(STATIONS) + 4
        for row, (name, kit, beside) in enumerate(LATER):
            z = -ROW * (first + row)
            walls = (self.file(kit, "wall"), self.file(kit, beside if beside in self.kits[kit]["files"] else "wall"))
            self.station(name + "-closed", kit, 0.0, z, 0.0, walls)
            self.station(name + "-open", kit, APART, z, SWUNG, walls)
            self.view(name + "-near", 1.6, z + 5.2, (0.0, 1.6, z - 0.3), 25.0, 0.0)
        z = -ROW * (first + len(LATER))
        for index, (name, kit) in enumerate(LATER_ROOMS):
            x = APART * index
            wall = self.file(kit, "wall")
            self.box(kit, wall, x, z)
            for sx in (-1.0, 1.0):
                if "corner" in self.kits[kit]["files"]:
                    self.corner(kit, x + sx * MODULE, z - MODULE)
                for pz in (-1.8, 1.2):
                    self.pillar(kit, x + sx * 1.9, z + pz)
            self.view(name, x, z + 7.5, (x, 1.9, z - 1.5), 25.0, 0.5)
            self.view(name + "-near", x + 0.2, z + 3.4, (x - 1.9, 2.0, z - 1.0), 25.0, 0.0)
        z = -ROW * (first + len(LATER) + 1)
        stone = "house_parts/earth_walls/"
        for k, name in enumerate(("wall", "wall-roots", "wall-half")):
            x = (0.0, MODULE, 1.75 * MODULE)[k]
            self.wall(stone + name, (x, 0.0, z), math.pi, True)
            self.wall(stone + ("wall-half-course" if name == "wall-half" else "wall-course"), (x, TALL, z), math.pi, True)
        self.view("earth-raised", 6.0, z + 14.0, (3.0, 4.0, z), 25.0)
        self.view("earth-roots", MODULE + 1.0, z + 4.5, (MODULE, 2.2, z), 35.0, 0.0)

    def document(self):
        self.stations()
        self.rooms()
        self.battlements()
        self.later()
        lows = [min(row["at"][axis] for row in self.pieces) - 30.0 for axis in (0, 2)]
        highs = [max(row["at"][axis] for row in self.pieces) + 40.0 for axis in (0, 2)]
        step = 4.0
        x, z = ([low, step, int((high - low) / step) + 2] for low, high in zip(lows, highs, strict=True))
        flat = [0] * (x[2] * z[2])
        return {"land": {"x": x, "z": z, "height": flat, "soil": flat}, "pieces": self.pieces, "views": self.views}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene ring_view.gd draws of the new house parts (docs/current/house-parts.md)")
    parser.add_argument("--out", default="tools/house_lab/missing_parts_view.json")
    args = parser.parse_args()
    doc = Scene().document()
    with open(args.out, "w", encoding="utf-8") as handle:
        handle.write(json.dumps(doc, separators=(",", ":")) + "\n")
    print("missing_parts_view: %d pieces, %d views" % (len(doc["pieces"]), len(doc["views"])))


if __name__ == "__main__":
    main()
