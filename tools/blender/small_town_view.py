import argparse
import gzip
import json
import math
import os
import re
import subprocess
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house_parts_view as view  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT

IDS = """import json
from bake.shared import keys, mapxml
print(json.dumps(dict(keys.room_index({r.id: {"server": r.server} for r in mapxml.rooms_of("data/map")}))))"""
SOCKET = """import json, sys
from bake.inputs import hand_layers
from bake.sockets import gem_nodes, socket_bed, socket_fit
from tools import gem_fit
rows, (rooms, ids) = [r for r in hand_layers.gems(None) if r["id"] == sys.argv[1]], gem_fit.load_rooms()
sockets, _ = socket_bed.resolve(rows, ids, socket_bed.gem_pieces())
gem_nodes.give_levels(sockets, gem_fit.bed_floors())
socket_fit.give_hidden(sockets, gem_fit.map_rooms())
print(json.dumps(socket_bed.lay(rooms, {i: {"reach": 0.0} for i in rooms}, sockets, rivers=(), undo={}, beds={}, pt_of=None)[0]))"""
DRAWER = os.path.join(ROOT, "src", "runtime", "houses", "small_town.gd")


def numbers(path):
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    found = {name: float(value) for name, value in re.findall(r"^const (\w+): (?:float|int) = (-?[\d.]+)$", text, re.M)}
    return found, {name: re.findall(r'"(\w+)"', line) for name, line in re.findall(r"^const (TURF|FLECK|HOME_\w+)(.*)$", text, re.M)}


CELL = numbers(os.path.join(ROOT, "src", "shared", "core", "grid.gd"))[0]["SIZE"]
N, PAINT = numbers(DRAWER)
EDGE, APRON, STEP, SWEEPS, EASE, STEEP, RISE = N["EDGE"], N["APRON"], N["STEP"], int(N["SWEEPS"]), N["EASE"], N["STEEP"], N["RISE"]
FINEST, WIDEST, DOORSTEP, LIFT, SUNK = N["FINEST"], N["WIDEST"], N["DOORSTEP"], N["LIFT"], N["SUNK"]
LIP, CREST, STREET = N["LIP"], N["CREST"], N["STREET"]
HIGH_STREET, GATE_SHARE, ROAD_OUTSIDE = N["HIGH_STREET"], N["GATE_SHARE"], N["ROAD_OUTSIDE"]
EYE, REST_PITCH, REST_AWAY, REST_FOV, SEEN = 1.55, 0.8, 20.0 / (2.0 * math.tan(math.radians(20.0))), 40.0, 0.2
TURF, FLECK = PAINT["TURF"][0], PAINT["FLECK"][0]
HILL_STONE, HILL_RIM, HILL_LIGHT, HILL_DOORS = PAINT["HOME_STONE"][0], PAINT["HOME_RIM"][0], PAINT["HOME_LIGHT"][0], PAINT["HOME_DOORS"]


def srgb(code):
    return [int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def to_linear(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def from_linear(v):
    return v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055


def tone(doc, kind, painted):
    row = doc["materials"][kind]
    tint = [to_linear(v) for v in srgb(painted or row.get("tint") or ("ffffff" if "layer" in row else row["colour"]))]
    if "layer" not in row:
        return [from_linear(v) for v in tint]
    mean = [to_linear(v) for v in srgb(next(layer["mean"] for layer in doc["layers"] if layer["id"] == row["layer"]))]
    if painted:
        grain = (mean[0] * 0.299 + mean[1] * 0.587 + mean[2] * 0.114 + 0.78) / 2
        mean = [v + (grain - v) * row.get("coat", 0.0) for v in mean]
    return [from_linear(a * b) for a, b in zip(mean, tint, strict=False)]


def load(name):
    path = os.path.join(ROOT, name)
    with (gzip.open(path, "rt") if name.endswith(".gz") else open(path, encoding="utf-8")) as handle:
        return json.load(handle)


def floors(space, grade):
    frames = load("data/world/edges.json.gz")["frames"]
    rows = dict(frames[space]["rooms"])
    rows.update(frames.get("space:bree-taphouse", {}).get("rooms", {}))
    if grade:
        ids = json.loads(subprocess.run(["python3", "-c", IDS], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
        for key, entry in load("data/overlays/layout_hand.json")["rooms"].items():
            rid = ids.get(key)
            if rid in rows and isinstance(entry, dict) and entry.get("instance_grade"):
                rows[rid] = list(rows[rid])
                rows[rid][5] += entry["instance_grade"]
    return rows


class Town:
    def __init__(self, row, rows, facts, exits, crowns):
        self.plots, self.crowns = [], crowns
        owned = {room: anchor for anchor, crown in crowns.items() for room in crown["rooms"]}
        found = []
        for rid, r in rows.items():
            home = facts[rid]["home"] and r[8] == "roofed"
            kind = "home" if home else "house" if rid in owned else "open" if r[8] == "open" else ""
            if kind and r[4] == 0:
                found.append({"id": rid, "kind": kind, "floor": r[5], "x0": (r[0] - r[2] / 2) * CELL, "x1": (r[0] + r[2] / 2) * CELL,
                              "z0": (-r[1] - r[3] / 2) * CELL, "z1": (-r[1] + r[3] / 2) * CELL, "terrain": facts[rid]["floor_terrain"]})
        for plot in sorted(found, key=lambda each: (each["floor"], int(each["id"]))):
            if not any(min(plot["x1"], o["x1"]) - max(plot["x0"], o["x0"]) > 0.1 and min(plot["z1"], o["z1"]) - max(plot["z0"], o["z0"]) > 0.1 for o in self.plots):
                self.plots.append(plot)
        self.by = {plot["id"]: plot for plot in self.plots}
        ring, face = row["enclosure"]["lines"], row["enclosure"]["thick"] / 2
        low, high = (face - ring["west"], face - ring["north"]), (ring["east"] - face, ring["south"] - face)
        half = [(high[i] - low[i]) / 2 for i in (0, 1)]
        x0, x1 = min(p["x0"] for p in self.plots), max(p["x1"] for p in self.plots)
        z0, z1 = min(p["z0"] for p in self.plots), max(p["z1"] for p in self.plots)
        self.k = min(2 * half[0] / (x1 - x0), 2 * half[1] / (z1 - z0))
        self.centre = ((x0 + x1) / 2, (z0 + z1) / 2)
        self.base = min(p["floor"] for p in self.plots)
        self.rim = (self.centre[0] - half[0] / self.k, self.centre[0] + half[0] / self.k, self.centre[1] - half[1] / self.k, self.centre[1] + half[1] / self.k)
        self.heart = (self.rim[0] - low[0] / self.k, self.rim[2] - low[1] / self.k)
        for plot in self.plots:
            if plot["kind"] == "home":
                side = next(d for d, e in exits[plot["id"]].items() if d in ("north", "south", "east", "west"))
                plot["out"] = {"north": (0, -1), "south": (0, 1), "east": (1, 0), "west": (-1, 0)}[side]
        self.relax()
        self.roads = []
        for plot in self.plots:
            if plot["kind"] != "open":
                continue
            for side in ("north", "south", "east", "west"):
                for other in exits[plot["id"]].get(side, {}).get("targets", ()):
                    if other in self.by and self.by[other]["kind"] == "open" and int(other) > int(plot["id"]):
                        self.link(plot, self.by[other])
        self.mouths = []
        for gate in row["enclosure"]["gates"]:
            side, sign = gate["side"], 1 if gate["side"] == "east" else -1
            entry = next(p for p in self.plots if any(gate["room"] in e["targets"] for e in exits[p["id"]].values()))
            ex, ez = self.middle(entry)
            at, across = self.rim[1 if sign > 0 else 0], self.heart[1] - gate["offset"] / self.k
            turn = at - sign * min(10, abs(at - ex))
            self.road(at, across, turn, across, HIGH_STREET, True)
            self.road(turn, across, turn, ez, HIGH_STREET, True)
            self.road(turn, ez, ex, ez, HIGH_STREET, True)
            wide = row["enclosure"]["gate_width"] * GATE_SHARE / 2
            self.mouths.append((sign, -gate["offset"], ring[side], abs(at - self.heart[0]) * self.k, wide, HIGH_STREET * self.k / 2, False))
            gaps = [g for g in row["ditch"].get("gaps", ()) if g[0] == side and g[1] <= gate["offset"] <= g[2]]
            if side not in row["ditch"]["side"] or gaps:
                self.mouths.append((sign, -gate["offset"], row["half"][0], ring[side], ROAD_OUTSIDE / 2, wide, True))

    @staticmethod
    def middle(p):
        return (p["x0"] + p["x1"]) / 2, (p["z0"] + p["z1"]) / 2

    def road(self, ax, az, bx, bz, width, paved):
        w = width / 2
        self.roads.append((min(ax, bx) - w, max(ax, bx) + w, min(az, bz) - w, max(az, bz) + w, paved))

    def link(self, a, b):
        (ax, az), (bx, bz) = self.middle(a), self.middle(b)
        paved = a["terrain"] in ("CITY", "ROAD") and b["terrain"] in ("CITY", "ROAD")
        width = min(STREET, *(p["x1"] - p["x0"] for p in (a, b)), *(p["z1"] - p["z0"] for p in (a, b)))
        self.road(ax, az, bx, az, width, paved)
        self.road(bx, az, bx, bz, width, paved)

    def stand(self, floor, over=0.0):
        return (floor - self.base) * self.k * RISE + over * self.k * STEEP + LIFT

    def relax(self):
        x0, x1, z0, z1 = self.rim
        self.across, self.down = math.ceil((x1 - x0) / STEP), math.ceil((z1 - z0) / STEP)
        self.field = [SUNK] * ((self.across + 1) * (self.down + 1))
        free = []
        for j in range(1, self.down):
            for i in range(1, self.across):
                x, z = x0 + (x1 - x0) * i / self.across, z0 + (z1 - z0) * j / self.down
                on = [self.lie(p, x, z) for p in self.plots if p["x0"] <= x <= p["x1"] and p["z0"] <= z <= p["z1"]]
                at = j * (self.across + 1) + i
                if on:
                    self.field[at] = sum(on) / len(on)
                else:
                    free.append(at)
        wide = self.across + 1
        for _ in range(SWEEPS):
            for at in free:
                mean = (self.field[at - 1] + self.field[at + 1] + self.field[at - wide] + self.field[at + wide]) / 4
                self.field[at] += (mean - self.field[at]) * EASE

    def lie(self, p, x, z):
        behind = p["kind"] == "home" and self.depth(p, x, z)[0] > 0.5
        return self.stand(p["floor"], LIP if behind else 0.0)

    def lay(self, x, z):
        u = min(max((x - self.rim[0]) / (self.rim[1] - self.rim[0]), 0), 1) * self.across
        v = min(max((z - self.rim[2]) / (self.rim[3] - self.rim[2]), 0), 1) * self.down
        i, j = min(int(u), self.across - 1), min(int(v), self.down - 1)
        at, wide, u, v = j * (self.across + 1) + i, self.across + 1, u - i, v - j
        return (self.field[at] * (1 - u) + self.field[at + 1] * u) * (1 - v) + (self.field[at + wide] * (1 - u) + self.field[at + wide + 1] * u) * v

    def height(self, x, z):
        total = value = 0.0
        ground = self.lay(x, z)
        for p in self.plots:
            if p["kind"] == "open":
                continue
            nx, nz = min(max(x, p["x0"]), p["x1"]), min(max(z, p["z0"]), p["z1"])
            away = math.hypot(x - nx, z - nz)
            if away >= APRON:
                continue
            foot = self.stand(p["floor"])
            if p["kind"] == "home" and self.depth(p, x, z)[0] >= 0:
                foot = self.stand(p["floor"], self.dome(p, nx, nz))
            if away == 0:
                return foot
            near = min((APRON - away) / (APRON - DOORSTEP), 1)
            total, value = total + near, value + near * (foot * near + ground * (1 - near))
        return value / total if total else ground

    def depth(self, p, x, z):
        (mx, mz), (ox, oz) = self.middle(p), p["out"]
        deep, wide = ((p["x1"] - p["x0"]), (p["z1"] - p["z0"])) if ox else ((p["z1"] - p["z0"]), (p["x1"] - p["x0"]))
        return 0.5 - ((x - mx) * ox + (z - mz) * oz) / deep, 2 * ((x - mx) * oz + (z - mz) * ox) / wide

    def dome(self, p, x, z):
        t, u = self.depth(p, x, z)
        return (LIP + CREST * math.sin(math.pi * t)) * (1 - 0.7 * u ** 4)

    def at(self, x, y, z):
        return ((x - self.heart[0]) * self.k, y, (z - self.heart[1]) * self.k)

    def lines(self, axis):
        a, b = ("x0", "x1") if axis == 0 else ("z0", "z1")
        marks = [self.rim[axis * 2], self.rim[axis * 2 + 1]]
        for p in self.plots:
            if p["kind"] == "house":
                marks += [p[a], p[b]]
            if p["kind"] == "home":
                marks += [p[a] - EDGE, p[a] + EDGE, p[b] - EDGE, p[b] + EDGE]
                marks += [p[a] + (p[b] - p[a]) * t for t in (0.25, 0.5, 0.75)]
        for r in self.roads:
            marks += [r[axis * 2], r[axis * 2 + 1]]
        out = []
        for v in sorted(marks):
            if self.rim[axis * 2] <= v <= self.rim[axis * 2 + 1] and (not out or v - out[-1] > FINEST):
                parts = math.ceil((v - out[-1]) / WIDEST) if out else 1
                out += [out[-1] + (v - out[-1]) * t / parts for t in range(1, parts)] if out else []
                out.append(v)
        return out

    def trodden(self, x, z):
        return any(r[0] <= x <= r[1] and r[2] <= z <= r[3] for r in self.roads)

    @staticmethod
    def turf(x, z):
        wave = (math.sin(x * 0.11 + math.cos(z * 0.09) * 2) + 1) / 2
        return [a + (b - a) * wave for a, b in zip(srgb(TURF), srgb(FLECK), strict=False)]

    def ground(self, doc):
        xs, zs = self.lines(0), self.lines(1)
        points = [[self.at(x, max(self.height(x, z), LIFT if self.trodden(x, z) else SUNK), z) for x in xs] for z in zs]
        street, path = tone(doc, "rubble", "a39a8c"), tone(doc, "earth", "")
        houses = [p for p in self.plots if p["kind"] == "house"]
        out = []
        for j in range(len(zs) - 1):
            for i in range(len(xs) - 1):
                x, z = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
                if any(p["x0"] - 0.01 <= xs[i] and p["x1"] + 0.01 >= xs[i + 1] and p["z0"] - 0.01 <= zs[j] and p["z1"] + 0.01 >= zs[j + 1] for p in houses):
                    continue
                corners = [points[j + 1][i], points[j + 1][i + 1], points[j][i + 1], points[j][i]]
                on = [r for r in self.roads if r[0] < x < r[1] and r[2] < z < r[3]]
                if not on and all(p[1] <= 0 for p in corners):
                    continue
                paint = [street if any(r[4] for r in on) else path] * 4 if on else [self.turf(a, b) for a, b in ((xs[i], zs[j + 1]), (xs[i + 1], zs[j + 1]), (xs[i + 1], zs[j]), (xs[i], zs[j]))]
                out.append((paint, corners))
        for sign, z, far, near, wide, narrow, bare in self.mouths:
            corners = [(sign * far, LIFT, z + wide), (sign * far, LIFT, z - wide), (sign * near, LIFT, z - narrow), (sign * near, LIFT, z + narrow)]
            out.append(([path if bare else street] * 2 + [street] * 2, corners if sign > 0 else corners[1::-1] + corners[:1:-1]))
        return out

    def houses(self, doc):
        out, panes, self.owners = [], [], []
        for anchor, crown in self.crowns.items():
            if any(self.by.get(room, {}).get("kind") != "house" for room in crown["rooms"]):
                continue
            held, cells = [self.by[room] for room in crown["rooms"]], crown["offsets"]
            x0, z0 = min(p["x0"] for p in held), min(p["z0"] for p in held)
            low, top = min(c[0] for c in cells) - 0.5, max(c[1] for c in cells) + 0.5
            sx = (max(p["x1"] for p in held) - x0) / ((max(c[0] for c in cells) + 0.5 - low) * CELL)
            sz = (max(p["z1"] for p in held) - z0) / ((top - min(c[1] for c in cells) + 0.5) * CELL)
            x, z = x0 - low * CELL * sx, z0 + top * CELL * sz
            floor, tall = self.stand(self.by[anchor]["floor"]), self.k * STEEP
            shade = 1.0
            form = crown["small"]
            tones = [[v * shade for v in tone(doc, *paint)] for paint in form["paints"]]
            for face in form["faces"]:
                corners = [self.at(x + face[i] * sx, floor + face[i + 1] * tall, z + face[i + 2] * sz) for i in range(1, len(face), 3)]
                out.append((tones[face[0]], corners))
                self.owners.append(anchor)
            for px, py, pz, w, h, yaw in form["panes"]:
                c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
                panes.append(((0.16, 0.2, 0.24), [self.at(x + (px + c * a) * sx, floor + (py + b) * tall, z + (pz - s * a) * sz) for a, b in ((0, 0), (w, 0), (w, h), (0, h))]))
        return out, panes

    def homes(self):
        out = []
        for n, p in enumerate(q for q in self.plots if q["kind"] == "home"):
            (mx, mz), (ox, oz) = self.middle(p), p["out"]
            half = (p["x1"] - p["x0"] if ox else p["z1"] - p["z0"]) / 2
            base = (mx + ox * half, mz + oz * half)

            def spot(u, y, d, base=base, ox=ox, oz=oz, p=p):
                return self.at(base[0] + oz * u + ox * d, self.stand(p["floor"], y), base[1] - ox * u + oz * d)

            def disc(u, y, r, d, colour, low=0.0):
                ring = [spot(u + r * math.cos(t * math.tau / 12), max(low, y + r * math.sin(t * math.tau / 12)), d) for t in range(12)]
                out.append((colour, ring))
            arch = [spot(6.0 * math.cos(math.pi * t / 8), 3.9 * math.sin(math.pi * t / 8) ** 0.7, EDGE + 0.1) for t in range(9)]
            out.append((srgb(HILL_STONE), arch))
            disc(0, 1.6, 1.9, EDGE + 0.25, srgb(HILL_RIM), 0.0)
            disc(0, 1.5, 1.45, EDGE + 0.4, srgb(HILL_DOORS[n % 3]), 0.1)
            for u in (-3.8, 3.8):
                disc(u, 1.8, 0.95, EDGE + 0.25, srgb(HILL_RIM))
                disc(u, 1.8, 0.65, EDGE + 0.4, srgb(HILL_LIGHT))
        return out


def mesh(name, faces, scene, smooth=False):
    made = bpy.data.meshes.new(name)
    points, index = [], []
    for _, corners in faces:
        index.append(range(len(points), len(points) + len(corners)))
        points += [(x, -z, y) for x, y, z in corners]
    if smooth:
        spots = {}
        index = [[spots.setdefault(tuple(round(v, 5) for v in points[at]), len(spots)) for at in face] for face in index]
        points = list(spots)
    made.from_pydata(points, [], [list(each) for each in index])
    if smooth:
        made.shade_smooth()
    paint = made.color_attributes.new("paint", "FLOAT_COLOR", "CORNER")
    at = 0
    for colour, corners in faces:
        for own in colour if isinstance(colour[0], list) else [colour] * len(corners):
            paint.data[at].color = (*(to_linear(v) for v in own), 1)
            at += 1
    thing = bpy.data.objects.new(name, made)
    scene.collection.objects.link(thing)
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shade = material.node_tree.nodes.new("ShaderNodeVertexColor")
    shade.layer_name = "paint"
    body = material.node_tree.nodes["Principled BSDF"]
    body.inputs["Roughness"].default_value = 1.0
    material.node_tree.links.new(shade.outputs["Color"], body.inputs["Base Color"])
    made.materials.append(material)
    return sum(len(corners) - 2 for _, corners in faces)


def site(row, doc):
    ditch, points = row["ditch"], [2 * i - 31 for i in range(32)]

    def lies(x, y):
        for side in ditch["side"]:
            out, along = {"west": (-x, y), "east": (x, y), "south": (-y, x), "north": (y, x)}[side]
            if out == 7 and abs(along) <= 7 and not any(g[0] == side and g[1] <= along <= g[2] for g in ditch.get("gaps", ())):
                return -ditch["depth"]
        return 0.0
    out = []
    for x in points[:-1]:
        for y in points[:-1]:
            corners = [(a, lies(a, b), -b) for a, b in ((x, y), (x + 2, y), (x + 2, y + 2), (x, y + 2))]
            low = min(c[1] for c in corners)
            out.append((srgb("5a4c38" if low < 0 else TURF), corners))
    for lo, hi in ((-31, -row["half"][0]), (9, 31)):
        out.append((tone(doc, "earth", ""), [(lo, 0.02, 1.5), (hi, 0.02, 1.5), (hi, 0.02, -1.5), (lo, 0.02, -1.5)]))
    return out


def hedge(row):
    ring, wide = row["enclosure"], row["enclosure"]["thick"]
    tall, gate, lines = ring.get("height", 2.2), ring["gate_width"] / 2, ring["lines"]
    runs = [((-lines["west"], lines[s] * n), (lines["east"], lines[s] * n)) for s, n in (("north", 1), ("south", -1))]
    for side, sign in (("west", -1), ("east", 1)):
        x = lines[side] * sign
        runs += [((x, -lines["south"]), (x, -gate)), ((x, gate), (x, lines["north"]))]
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1)
    ball = bpy.context.object
    shape = ball.data
    for n, v in enumerate(shape.vertices):
        v.co *= 1 + 0.09 * math.sin(n * 7.1) + 0.06 * math.sin(n * 3.3)
    leaf = bpy.data.materials.new("hedge")
    leaf.use_nodes = True
    leaf.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*(to_linear(v) for v in srgb("3f6232")), 1)
    shape.materials.append(leaf)
    bpy.data.objects.remove(ball)
    count = 0
    for (ax, ay), (bx, by) in runs:
        length = math.hypot(bx - ax, by - ay)
        n = math.ceil(length / (wide / 1.5))
        for i in range(n):
            t = (i + 0.5) / n
            bush = bpy.data.objects.new("hedge", shape)
            bush.location = (ax + (bx - ax) * t, ay + (by - ay) * t, tall * 0.42)
            bush.scale = (wide * 0.56, wide * 0.56, tall * 0.55)
            bush.rotation_euler[2] = count * 2.4
            bpy.context.scene.collection.objects.link(bush)
            count += 1


def seen_from(eye, target, fov, size, town, houses):
    bpy.context.view_layer.update()
    graph, at, shown, every = bpy.context.evaluated_depsgraph_get(), Vector(eye), {}, {}
    ahead = (Vector(target) - at).normalized()
    right = ahead.cross(Vector((0.0, 0.0, 1.0))).normalized()
    over, tall = right.cross(ahead), math.tan(math.radians(fov) / 2)
    for anchor, (_, corners) in zip(town.owners, houses, strict=False):
        points = [Vector((x, -z, y)) for x, y, z in corners]
        middle = sum(points, Vector()) / len(points)
        area = sum(((points[i] - points[0]).cross(points[i + 1] - points[0])).length for i in range(1, len(points) - 1)) / 2
        normal = (points[1] - points[0]).cross(points[2] - points[0])
        if normal.dot(at - middle) <= 0:
            continue
        for point in [middle] + [middle.lerp(p, 0.8) for p in points]:
            ray = point - at
            every[anchor] = every.get(anchor, 0.0) + area
            deep = ray.dot(ahead)
            framed = deep > 0 and abs(ray.dot(over)) <= deep * tall and abs(ray.dot(right)) <= deep * tall * size[0] / size[1]
            hit, _, _, _, thing, _ = bpy.context.scene.ray_cast(graph, at, ray.normalized(), distance=ray.length - 0.08)
            shown[anchor] = shown.get(anchor, 0.0) + (area if framed and not hit else 0.0)
    return sum(1 for a in every if shown[a] / every[a] >= SEEN), len(set(town.owners))


def picture(eye, target, fov, out, size):
    view.studio((target[0], target[2], -target[1]), 1.0, 0.0, 0.0, out + ".part.png", (16, 16))
    os.remove(out + ".part.png")
    scene = bpy.context.scene
    lens = scene.camera
    lens.data.sensor_fit, lens.data.angle = "VERTICAL", math.radians(fov)
    lens.location = eye
    lens.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.abspath(out)
    bpy.ops.render.render(write_still=True)


def stand(piece, part):
    entry = load("data/props/imported_pieces.json")["pieces"][piece]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, entry["path"].removeprefix("res://")))
    fresh = [o for o in set(bpy.data.objects) - before if o.type == "MESH"]
    corners = [o.matrix_world @ Vector(c) for o in fresh for c in o.bound_box]
    low = [min(c[i] for c in corners) for i in range(3)]
    high = [max(c[i] for c in corners) for i in range(3)]
    k = part["scale"] * entry["height"] / (high[2] - low[2])
    move = Matrix.Translation((part["at"][0], part["at"][1], part.get("rise", 0))) @ Matrix.Rotation(math.radians(part.get("turn", 0) + 180), 4, "Z") @ \
        Matrix.Scale(k, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, -(low[1] + high[1]) / 2, -low[2]))
    for thing in fresh:
        thing.matrix_world = move @ thing.matrix_world


def main():
    parser = argparse.ArgumentParser(description="The small town of a gem from both roads and from above. A drawing aid: it plans the town a second time in "
                                     "Python, so its pictures and counts prove nothing about the game")
    parser.add_argument("--gem", default="gem.bree")
    parser.add_argument("--out", required=True)
    parser.add_argument("--row", help="a baked socket row (JSON) in place of the one the hand layer gives now")
    parser.add_argument("--baked-only", action="store_true", help="leave out the hand's grade that the bake at hand may not hold yet")
    parser.add_argument("--views", default="above,west,east,near")
    parser.add_argument("--size", default="1500x900")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if args.row:
        with open(args.row, encoding="utf-8") as handle:
            row = json.load(handle)
    else:
        row = json.loads(subprocess.run(["python3", "-c", SOCKET, args.gem], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
    doc = load("data/house_kit/materials.json")
    kits = (load(f"data/house_kit/{name}.json") for name in ("bree_crowns", "fornost_crowns"))
    crowns = next(kit["crowns"] for kit in kits if kit.get("space") == row["space"])
    facts = load("data/world/rooms.json.gz")["rooms"]
    rows = floors(row["space"], not args.baked_only)
    town = Town(row, rows, facts, {rid: facts[rid]["exits"] for rid in rows}, crowns)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    ground = mesh("ground", town.ground(doc), scene, True)
    houses, panes = town.houses(doc)
    counts = {"ground": ground, "houses": mesh("houses", houses, scene), "panes": mesh("panes", panes, scene), "homes": mesh("homes", town.homes(), scene)}
    mesh("site", site(row, doc), scene)
    hedge(row)
    for part in row["parts"]:
        if part["piece"].startswith(("entrance_", "single_")):
            stand(part["piece"], part)
    print("SMALL TOWN, a Python copy of the plan that proves nothing about the game:", json.dumps({"scale": round(town.k, 5), "triangles": counts, "plots": len(town.plots)}))
    size = tuple(int(v) for v in args.size.split("x"))
    looks = {"above": ((0, 0, 0), 11.5, 0, 52), "top": ((0, 0, 0), 11, 0, 88), "west": ((-1.0, 0.4, 0), 8.5, -72, 27), "south": ((0, 0.5, 0), 11, 0, 24), "east": ((1.0, 0.4, 0), 8.5, 72, 27), "near": ((0.6, 0.3, -2.0), 3.4, 20, 34),
             }
    for n, p in enumerate(p for p in town.plots if p["kind"] == "home"):
        (x, z), (ox, oz) = town.middle(p), p["out"]
        looks[f"home{n}"] = ((town.at(x, 0, z)[0], town.stand(p["floor"]) + 0.1, town.at(x, 0, z)[2]), 1.7, math.degrees(math.atan2(ox, oz)) + 20, 48)
    roads = {"117063": 16.0, "117097": -16.0} if args.gem == "gem.bree" else {}
    for room, x in roads.items():
        eye = (x, 0.0, EYE)
        looks[f"eye-{room}"] = (eye, (0.0, 0.0, 0.8), 50.0)
        print("SEEN", room, "eye", "%d of %d" % seen_from(*looks[f"eye-{room}"], size, town, houses))
        for turn in range(0, 360, 45):
            a = math.radians(turn)
            away = Vector((math.sin(a) * math.cos(REST_PITCH), -math.cos(a) * math.cos(REST_PITCH), math.sin(REST_PITCH))) * REST_AWAY
            orbit = (x + away[0], away[1], 0.4 + away[2])
            looks[f"orbit-{room}-{turn}"] = (orbit, (x, 0.0, 0.4), REST_FOV)
            print("SEEN", room, "orbit", turn, "%d of %d" % seen_from(*looks[f"orbit-{room}-{turn}"], size, town, houses))
    for name in args.views.split(","):
        if name.startswith(("eye-", "orbit-")):
            for lamp in [o for o in scene.objects if o.type == "LIGHT"]:
                bpy.data.objects.remove(lamp)
            picture(*looks[name], os.path.join(args.out, f"small-bree-{name}.png"), size)
            continue
        middle, span, turn, lift = looks[name]
        for lamp in [o for o in scene.objects if o.type == "LIGHT"]:
            bpy.data.objects.remove(lamp)
        view.studio(middle, span, math.radians(turn), math.radians(lift), os.path.join(args.out, f"small-bree-{name}.png"), size)


if __name__ == "__main__":
    main()
