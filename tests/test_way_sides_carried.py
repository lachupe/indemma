"""way.side (FIX.794, FIX.793 S3): every way through a side is decided once, by WaySides' rows() in the edge step (bake/steps/bake_edges.gd,
edges.json.gz "sides"), and the way records carry those rows unchanged into ways.json.gz "sides" for the game. The carried copy
never drifts: the two files of one bake hold the same rows, row for row. Checked on the bake folder (data/world) where both files hold the
section; a world baked before FIX.793 S3 has none to compare.

    python3 -m unittest tests.test_way_sides_carried
"""
# reads: world
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.room_rules import model_doors  # noqa: E402
from bake.ways import way_records  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
PROSE = ("by", "disagree")


def section(name):
    path = os.path.join(WORLD, name)
    if not os.path.exists(path):
        return None
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc.get("sides") if isinstance(doc, dict) else None


def gem_drawn(decided, carried):
    """Whether `carried` differs from `decided` only by the one drawer change the stages may write: a way_object row given to a ringed gem
    (bake/ways/way_records.py ring_gates(): drawer "model:gem:<space>" and by.drawer, socket_bed.gates_of()'s answer), or to a model whose own leaf
    is the way's door (set_walls(), FIX.934: drawer "model:<space>" and by.drawer MODEL_LEAF_BY, the table tools/model_doors.py measured)."""
    if decided.get("drawer") != "way_object" or not str(carried.get("drawer", "")).startswith("model:"):
        return False
    by = (carried.get("by") or {}).get("drawer")
    if not ((by == way_records.GEM_BY and str(carried["drawer"]).startswith(way_records.GEM_DRAWER)) or by == way_records.MODEL_LEAF_BY):
        return False
    strip = lambda r: {k: v for k, v in r.items() if k != "drawer" and k not in PROSE}  # noqa: E731
    return strip(decided) == strip(carried)


def yard_gated(decided, carried):
    """Whether `carried` differs from `decided` only by the side stage's field gate in a yard's low course (way_records.yard_gate(),
    MAPEDIT.1385): the leaf's kind, material, size and opening, the windows' and opening's height, and its by.leaf note."""
    if not str((carried.get("by") or {}).get("leaf", "")).endswith(way_records.YARD_GATE_BY):
        return False

    def strip(row):
        out = json.loads(json.dumps(row))
        for prose in PROSE:
            out.pop(prose, None)
        for field in ("kind", "material", "size", "opening", "per_face", "plain"):
            (out.get("leaf") or {}).pop(field, None)
        (out.get("opening") or {}).pop("height", None)
        for face in (out.get("faces") or {}).values():
            (face.get("window") or {}).pop("height", None)
        return out
    return strip(decided) == strip(carried)


def cut_of(decided):
    return not ((decided.get("opening") or {}).get("width") and decided.get("by", {}).get("window", "").startswith("the doorway piece"))


def plain(row):
    return {k: v for k, v in row.items() if k not in PROSE}


def shell_frames():
    from bake.tools import cave_shell_census
    path = os.path.join(WORLD, "cave_shell.bin")
    return set(cave_shell_census.ShellFile(path).frames) if os.path.exists(path) else set()


def free_framed(carried):
    return (carried.get("by") or {}).get("frame") == way_records.FREE_FRAME_BY


def unstaged(row, cut=None, shells=(), free=None):
    """`row` less the fields the side stage writes (bake/ways/way_records.py set_walls()): each face's `wall` and `window.depth`, and `leaf.hinge`
    (FIX.907, fact face.wall); for a way with no doorway piece the cut it made (FIX.922 slice 2, fact way.side_opening: the row's `opening`,
    each window's width and height, the leaf's size and opening). All else is carried unchanged."""
    out = json.loads(json.dumps(row))
    if cut is None:
        cut = cut_of(out)
    out.pop("opening", None)
    if isinstance(out.get("frame"), dict):
        out["frame"].pop("laid", None)
        if free_framed(out) if free is None else free:
            out["frame"] = {"kind": "none", "file": "", "piece": ""}
    out.get("by", {}).pop("frame", None)
    for face in (out.get("faces") or {}).values():
        face.pop("wall", None)
        face.pop("cover", None)
        face.pop("flanks", None)
        face.pop("model", None)         # FIX.934: the model a "model:" face stands in (set_walls())
        for field in ("depth",) + (("width", "height") if cut else ()):
            (face.get("window") or {}).pop(field, None)
        if face.get("frame") in shells and (face.get("window") or {}).get("at"):
            along = 1 if face.get("dir") in ("east", "west") else 0
            face["window"]["at"] = [None if i == along else face["window"]["at"][i] for i in (0, 1)]
    if isinstance(out.get("leaf"), dict):
        out["leaf"].pop("hinge", None)
        out["leaf"].pop("opening", None)
        if cut:
            out["leaf"].pop("size", None)
    return out


class Carried(unittest.TestCase):
    def test_the_game_reads_the_rows_the_edge_step_decided(self):
        decided, carried = section("edges.json.gz"), section("ways.json.gz")
        if decided is None or carried is None:
            self.skipTest("the bake folder holds no sides in both files yet (a world baked before FIX.793 S3)")
        self.assertEqual(decided.get("schema"), carried.get("schema"))
        a, b = way_records.sides({"sides": decided}), way_records.sides({"sides": carried})
        self.assertEqual(sorted(a), sorted(b), "the same edges have a row in both files")
        drifted = []
        shells = shell_frames()
        for key in a:
            cut, free = cut_of(a[key]), free_framed(b[key])
            decided, staged = unstaged(a[key], cut, shells, free), unstaged(b[key], cut, shells, free)
            if plain(decided) != plain(staged) and not gem_drawn(decided, staged) and not yard_gated(decided, staged):
                drifted.append(key)
        self.assertEqual(drifted, [], "rows changed between the edge step and the ways file: %s" % drifted[:5])

    def test_a_model_draws_a_door_inside_one_frame_only_where_its_face_has_a_leaf(self):
        carried = section("ways.json.gz")
        if carried is None:
            self.skipTest("no baked ways")
        bare = []
        for key, row in way_records.sides({"sides": carried}).items():
            faces, drawer = list(row["faces"].values()), str(row["drawer"])
            if "closed" not in row["states"] or not drawer.startswith("model:space:") or len(faces) != 2 or faces[0]["frame"] != faces[1]["frame"]:
                continue
            if not any(model_doors.own_leaf(face["model"]["file"], face["model"]["face"]) for face in faces if face.get("model")):
                bare.append(key)
        self.assertEqual(bare, [])

    def test_take_in_writes_only_a_ring_gates_drawer(self):
        # the Coordinator, 2026-12-03: socket_bed.gates_of() owns "a ring gate stands on this way"; take_in() writes only that answer
        row = {"drawer": "way_object", "by": {"drawer": "WayObject"}, "kind": "open", "faces": {
            "a": {"room": "1", "frame": "world"}, "b": {"room": "2", "frame": "space:g"}}}
        other = {"drawer": "model:space:h", "faces": {"a": {"room": "1", "frame": "world"}, "b": {"room": "3", "frame": "space:g"}}}
        doc = {"sides": {"schema": 1, "rows": {"1:south|2:north": json.loads(json.dumps(row)), "1:east|3:west": json.loads(json.dumps(other))}}}
        ring = [{"space": "space:g", "enclosure": {"kind": "palisade", "gates": [{"side": "north", "offset": 0.0, "room": "1"}]}},
                {"space": "space:g", "enclosure": {"kind": "hedge", "gates": [{"room": "1"}]}}]
        self.assertEqual(way_records.ring_gates(doc, ring), 1)
        got = doc["sides"]["rows"]["1:south|2:north"]
        self.assertEqual(got["drawer"], way_records.GEM_DRAWER + "space:g")
        self.assertTrue(gem_drawn(row, got), "only drawer and by.drawer changed")
        self.assertEqual(doc["sides"]["rows"]["1:east|3:west"], other, "a model's way stays its model's")

    def test_set_walls_writes_only_the_face_walls_and_the_seat(self):
        # FIX.907 (Fable, 2026-12-04): the side stage owns face.wall; set_walls() is its one writer into the rows
        row = {"key": "1:south|2:north", "drawer": "way_object", "kind": "door", "leaf": {"kind": "door", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {"a": {"room": "1", "wall": "kit", "window": {"at": [0.0, -8.0], "width": 1.2, "height": 2.2, "depth": 0.6}},
                         "b": {"room": "2", "wall": "kit", "window": {"at": [0.0, 8.0], "width": 1.2, "height": 2.2, "depth": 0.6}}}}
        doc = {"sides": {"schema": 1, "rows": {row["key"]: json.loads(json.dumps(row))}}}
        ans = {row["key"]: {"faces": {"a": {"wall": "none", "depth": 0.0}, "b": {"wall": "course:hedgerow", "depth": 0.6}}, "hinge": "b"}}
        self.assertEqual(way_records.set_walls(doc, ans), 1)
        got = doc["sides"]["rows"][row["key"]]
        self.assertEqual((got["faces"]["a"]["wall"], got["faces"]["b"]["wall"], got["leaf"]["hinge"]), ("none", "course:hedgerow", "b"))
        self.assertEqual(got["faces"]["a"]["window"]["depth"], 0.0)
        self.assertEqual(unstaged(got), unstaged(row), "nothing else of the row changes")
        self.assertEqual(way_records.set_walls(doc, ans), 0, "a second stamp changes nothing")
        for bad in ({"faces": {"a": {"wall": "stone", "depth": 0.6}}}, {"faces": {"a": {"wall": "kit", "depth": -1.0}}}, {"hinge": "c"},
                    {"faces": {"a": {"wall": "model:", "depth": 0.6}}}):
            with self.assertRaises(ValueError):
                way_records.set_walls(doc, {row["key"]: bad})

    def test_the_reader_takes_the_section(self):
        row = {"key": "1:north|3:south", "faces": {"a": {"room": "1", "window": {"at": [0.0, 8.0], "width": 1.2}}}}
        doc = {"sides": {"schema": 1, "rows": {row["key"]: row}}}
        self.assertEqual(way_records.sides(doc), {row["key"]: row})
        self.assertEqual(way_records.window_of(row, "1")["width"], 1.2)
        self.assertIsNone(way_records.window_of(row, "3"))
        self.assertEqual(way_records.sides({}), {})


if __name__ == "__main__":
    unittest.main()
