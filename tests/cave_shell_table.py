"""A made-up map of two caves with the edge table, way records and found answers the cave shell's step reads, and the step run on it."""
import contextlib
import gzip
import json
import os
import re
import subprocess
import sys
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

HOLLOW, BURROW = "space:made-up-hollow", "space:made-up-burrow"
CHAMBER, RAMP, CUT, BEHIND, LAKE, SHORE = "900001", "900002", "900003", "900004", "900005", "900006"
DEN, SCRAPE = "900011", "900012"
WOOD, HILL = "900021", "900022"
FRAMES = (HOLLOW, BURROW)
FILES = ("cave_shell.bin", "play_zones_cave.json")

ROOMS = {
    CHAMBER: (HOLLOW, "An Immense Cavern", "CAVERN", (10, 10, 0), 0.0, "natural", "Stalagmites and pale flowstone fill this vast cavern of grey limestone."),
    RAMP: (HOLLOW, "Sloping Passage", "TUNNEL", (11, 10, 0), 0.5, "rough", "The tunnel slopes over broken slabs. Dirt and mud cover the floor."),
    CUT: (HOLLOW, "Straight Hall", "CAVERN", (11, 11, 0), 0.5, "finished", "Dwarven picks cut this hall from black basalt."),
    BEHIND: (HOLLOW, "Hidden Grotto", "CAVERN", (9, 10, 0), 0.0, "natural", "Clear crystal glitters on the walls."),
    LAKE: (HOLLOW, "Black Lake", "WATER", (10, 10, -1), 0.0, "natural", "Cold water fills the cave."),
    SHORE: (HOLLOW, "Dark Shore", "CAVERN", (11, 10, -1), 0.0, "natural", "Smooth stone runs down to the water."),
    DEN: (BURROW, "Troll Den", "CAVERN", (30, 30, 0), 0.0, "natural", "Gnawed bones lie on the earth floor of this large den."),
    SCRAPE: (BURROW, "Low Scrape", "TUNNEL", (31, 30, 0), 0.0, "rough", "Earth walls close in on a narrow scrape."),
    WOOD: ("", "A Quiet Wood", "FOREST", (10, 12, 0), 0.0, "", "Tall trees stand here."),
    HILL: ("", "A Bare Hill", "HILLS", (31, 31, 0), 0.0, "", "Short grass covers the hill."),
}
NO_SERVER = (BEHIND,)
CHAMBERS = (CHAMBER, CUT, DEN)
BACK = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}
WAYS = (
    (CHAMBER, "east", RAMP, {}),
    (RAMP, "north", CUT, {"door": "boulder"}),
    (CHAMBER, "west", BEHIND, {"door": "slab", "secret": True}),
    (SHORE, "west", LAKE, {}),
    (RAMP, "down", SHORE, {"way": "stairs"}),
    (CHAMBER, "up", WOOD, {"way": "climb"}),
    (CUT, "east", DEN, {"door": "heap", "secret": True}),
    (DEN, "east", SCRAPE, {}),
    (SCRAPE, "up", HILL, {"way": "ladder"}),
)
FACES = {"north": [0.0, 8.0], "south": [0.0, -8.0], "east": [8.0, 0.0], "west": [-8.0, 0.0]}


def server(k):
    return "" if k in NO_SERVER else str(990000000 + int(k))


def side_key(way):
    return "%s:%s|%s:%s" % (way[0], way[1], way[2], BACK[way[1]])


def edge_of(way):
    a, side, b, more = way
    secret = bool(more.get("secret"))
    row = {"a": a, "b": b, "dir_a": side, "dir_b": BACK[side], "exit_a": True, "exit_b": True, "key": side_key(way),
           "discovery": {"hidden": secret, "secret": secret}}
    if side in ("up", "down"):
        return dict(row, kind="vertical", passage="vertical", way_kind=more["way"])
    if "door" in more:
        return dict(row, kind="opening", passage="level", way_kind="door", door={"leaf": more["door"], "secret": secret})
    return dict(row, kind="open", passage="level")


def rows():
    out = {}
    for k, (frame, _name, terrain, (x, y, z), floor, _form, _words) in ROOMS.items():
        out.setdefault(frame, {})[k] = [x - 0.5, y - 0.5, 1.0, 1.0, z, floor, 1.0, "kkkk", "underground" if frame else "open", terrain, "", ""]
    return out


def edges():
    """The edge table: the frames' rows, every way, a door's leaf by face."""
    held = rows()
    doors = {"%s:%s" % (k, side): {"leaf": more["door"]} for a, d, b, more in WAYS if "door" in more for k, side in ((a, d), (b, BACK[d]))}
    return {"schema": 2, "frames": {frame: {"rooms": held[frame]} for frame in FRAMES}, "world": held[""], "edges": [edge_of(way) for way in WAYS], "doors": doors}


def end(way, far, at, facing, **more):
    return dict({"at": at, "facing": facing, "size": [2.2, 1.3], "way": way, "far": far, "placed_by": "default", "reach": 4.6, "floor_rise": 0.0,
                 "footprint_off": [-1.1, -0.65, 1.1, 0.65], "opening_off": [-1.4, -0.95, 1.4, 0.95], "arrow_off": [0.0, -0.9]}, **more)


def ways():
    """The way records: the ways up and down, one kept spot and one that follows its way up, and a side row a level way, framed at a door."""
    wall = {"kind": "face", "side": "north", "at": [0.0, 6.75], "normal": [0.0, -1.0]}
    ends = {CHAMBER: {"up": end("climb", WOOD, [0.0, 6.1], 180.0, support=wall)},
            RAMP: {"down": end("stairs", SHORE, [2.4, 2.9], 270.0, placed_by="linked", shell_linked=True)},
            SHORE: {"up": end("stairs", RAMP, [2.4, 2.9], 270.0)},
            SCRAPE: {"up": end("ladder", HILL, [0.0, 0.0], 180.0, keep_spot=True)}}
    sides = {}
    for way in WAYS:
        a, side, b, more = way
        if side in ("up", "down"):
            continue
        framed = "door" in more
        window = {"width": 2.7 if framed else 8.0, "height": 3.4, "depth": 1.2 if framed else 0.0}
        faces = {name: {"room": k, "far": far, "dir": d, "exit": True, "frame": ROOMS[k][0], "secret": bool(more.get("secret")), "window": dict(window, at=FACES[d])}
                 for name, k, far, d in (("a", a, b, side), ("b", b, a, BACK[side]))}
        sides[side_key(way)] = {"key": side_key(way), "drawer": "way_object", "kind": "door" if framed else "open", "faces": faces, "opening": {},
                                "frame": {"kind": "kit_gate" if framed else "none"}, "leaf": {"kind": "kit" if framed else "none"}}
    return {"schema": 1, "tool": "tests/cave_shell_table.py", "ends": ends, "sides": {"rows": sides, "schema": 1}}


def seed():
    """The map's rooms and exits as the seed holds them."""
    from bake.shared import map_seed
    made = []
    for k, (_frame, name, terrain, at, _floor, _form, words) in ROOMS.items():
        items = [("id", k), ("name", name), ("area", "the Troll Holes" if k in (DEN, SCRAPE) else "the Made-up Hills"), ("terrain", terrain),
                 ("coord", "%d %d %d" % at)]
        for a, side, b, more in WAYS:
            for own, d, far in ((a, side, b), (b, BACK[side], a)):
                if own == k:
                    flags = [("exitflag", "HIDDEN")] if more.get("secret") else []
                    items.append(("exit", map_seed.Exit(d, [("to", far)] + flags)))
        made.append(map_seed.Room(map_seed.room_key(k, server(k)), items + [("description", words)]))
    return map_seed.Seed([("type", "mmapper2xml"), ("version", "1.0.0"), ("position", "0 0 0")], made, [])


def found():
    """The found layer's answers for the caves: who draws each room, in what form, and which are chambers."""
    from bake.shared import map_seed
    keys = {k: map_seed.room_key(k, server(k)) for k in ROOMS}
    return {"schema": 1, "facts": {"masonry": {keys[k]: {"drawer": "shell", "finish": row[5], "hewn": row[5] != "natural"} for k, row in ROOMS.items() if row[0]},
                                   "chamber": [keys[k] for k in CHAMBERS]}}


def write_json(path, doc):
    with (gzip.open if path.endswith(".gz") else open)(path, "wt", encoding="utf-8") as handle:
        json.dump(doc, handle)
    return path


class Table:
    """The made-up map in `folder`."""

    def __init__(self, folder):
        from bake.shared import map_seed
        self.folder = folder
        self.map, self.found = os.path.join(folder, "map"), write_json(os.path.join(folder, "found.json"), found())
        map_seed.write(self.map, seed())
        write_json(os.path.join(folder, "ways.json.gz"), ways())
        self.write_edges(edges())

    def write_edges(self, table):
        self.edges = write_json(os.path.join(self.folder, "edges.json.gz"), table)

    def reading(self):
        return reading(self.map, self.found)

    def inputs(self, frame):
        """What the step hands frame_prep() of `frame`."""
        from bake.cave_shell import rooms, step
        with self.reading():
            return rooms.frame_inputs(frame, self.edges, None, step.PILOT)

    def environ(self, **env):
        return dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", PYTHONHASHSEED="0", MUME_MAP=self.map, MADE_UP_FOUND=self.found, **env)

    def python(self, code, *args):
        """What `code` prints, run in a process of its own."""
        return subprocess.run([sys.executable, "-c", code, *args], cwd=ROOT, check=True, capture_output=True, text=True, env=self.environ()).stdout

    def bake(self, name, frames=FRAMES, jobs=2, ways_store=None, ways_from=None, **env):
        """The step's command run on `frames`: (its files' bytes, (tasks read back, tasks baked) or None with no store)."""
        out = os.path.join(self.folder, name)
        os.makedirs(out, exist_ok=True)
        listed = write_json(os.path.join(self.folder, "frames.json"), list(frames))
        done = subprocess.run([sys.executable, "-m", "tests.cave_shell_table", "--out", out, "--frames", listed, "--edges", self.edges, "--jobs", str(jobs),
                               *(["--ways-store", ways_store] if ways_store else ["--ways-from", ways_from] if ways_from else ["--no-ways"])], cwd=ROOT, capture_output=True, text=True,
                              env=self.environ(BAKE_PIECE_WORKERS=str(jobs), **env))
        if done.returncode != 0:
            raise AssertionError("the step failed: " + done.stderr[-3000:])
        if "; %d workers," % jobs not in done.stdout:
            raise AssertionError("the step did not run %d workers: %s" % (jobs, done.stdout))
        counts = re.search(r"(\d+) tasks read back from the store, (\d+) baked", done.stdout)
        made = []
        for file in FILES:
            with open(os.path.join(out, file), "rb") as handle:
                made.append(handle.read())
        return made, counts and tuple(map(int, counts.groups()))


@contextlib.contextmanager
def reading(map_path, found_path):
    """The map, and the found layer's masonry and chambers, read from the made-up ones."""
    from bake.cave_shell import masonry
    with mock.patch.dict(os.environ, {"MUME_MAP": map_path}), mock.patch.object(masonry, "recorded", return_value=masonry.recorded(found_path)), \
            mock.patch.object(masonry, "recorded_chambers", return_value=masonry.recorded_chambers(found_path)):
        yield


if __name__ == "__main__":
    import runpy
    with reading(os.environ["MUME_MAP"], os.environ["MADE_UP_FOUND"]):
        runpy.run_module("bake.cave_shell.step", run_name="__main__", alter_sys=True)
