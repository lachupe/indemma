"""Block B5: the side closers census (tools/side_closers_census.py) on made-up rooms modelled on the proof rooms: a side with no exit is closed only
by what stands on its line where the room is drawn, never by a listing in side_pieces.bin's header. Rules of the classifier, not the map's numbers.

    python3 -m unittest tests.test_side_closers_census
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import side_closers_census as C  # noqa: E402

FRAME = "space:test-house"
NORTH_SOUTH, EAST_WEST = np.pi / 2, 0.0       # the yaw of a module laid along a west/east side, along a north/south one


def wall(key, x, y, yaw, frame=1, z=0.0, h=2.8, w=4.0, mesh=0, closes=True):
    return {"key": key, "x": x, "y": y, "yaw": yaw, "frame": frame, "z": z, "h": h, "w": w, "mesh": mesh, "closes": closes}


def run_along(key, side, rect, frame=1, z=0.0, shift=0.0):
    """Kit modules every 4 units along side `side` of rectangle (x, y, w, h) in cells, `shift` units off it."""
    x, y, w, h = rect
    out = []
    if side in ("west", "east"):
        at = (x if side == "west" else x + w) * C.CELL + shift
        for k in range(int(h * 4)):
            out.append(wall(key, at, (y + (k + 0.5) / 4) * C.CELL, NORTH_SOUTH, frame, z))
    else:
        at = (y if side == "south" else y + h) * C.CELL + shift
        for k in range(int(w * 4)):
            out.append(wall(key, (x + (k + 0.5) / 4) * C.CELL, at, EAST_WEST, frame, z))
    return out


def context(rooms, edges, pieces, held=None, shell=(), frames=("", FRAME), inside_only=None, over=None, grounds=None):
    """The census's context of made-up rooms; a face no edge of `edges` names is given an exit (a way out of the test)."""
    named = {"%s:%s" % (e[k], e["dir_" + k]) for e in edges for k in ("a", "b") if e.get(k)}
    edges = edges + [dict(way(r.id, d, "", ""), key="%s:%s|" % (r.id, d), b="") for r in rooms for d in C.SIDES if "%s:%s" % (r.id, d) not in named]
    keys = sorted({p["key"] for p in pieces} | {e["key"] for e in edges} | set(held or {}))
    head = {"frames": list(frames), "edges": keys, "meshes": ["kit:look/timber/wall", "rock"], "held": dict(held or {}),
            "city": [], "interface": [], "land": []}
    n = len(pieces)
    col = lambda name, dtype: np.array([p[name] for p in pieces], dtype) if n else np.zeros(0, dtype)  # noqa: E731
    cols = {"frame": col("frame", np.int32), "storey": np.zeros(n, np.int32), "x": col("x", float), "y": col("y", float), "z": col("z", float),
            "w": col("w", float), "h": col("h", float), "closes": col("closes", bool), "yaw": col("yaw", float),
            "edge": np.array([keys.index(p["key"]) for p in pieces], np.int64) if n else np.zeros(0, np.int64)}
    cols["linear"] = np.array([head["meshes"][p["mesh"]].startswith("kit:") for p in pieces], bool) if n else np.zeros(0, bool)
    cols["canopy"] = np.zeros(n, bool)
    by_id = {r.id: r for r in rooms}
    table = {"edges": edges}
    return {"table": table, "faces": C.faces_of(table), "pieces": C.Pieces(head, cols), "rooms": by_id, "grid": C.Grid(by_id),
            "shell": set(shell), "city": set(), "interface": set(), "land": set(), "plates": {}, "inside_only": dict(inside_only or {}),
            "over": dict(over or {}), "grounds": dict(grounds or {})}


def room(rid, rect, frame=FRAME, place=None, floor=0.0, sky="roofed", terrain="INDOORS", scale=1.0):
    return C.Room(rid, frame, place or frame or "world", rect, 0, floor, scale, sky, terrain, True, "room " + rid)


def closed(a, d):
    return {"a": a, "dir_a": d, "key": "%s:%s|" % (a, d), "kind": "closed", "kind_by": "no exit"}


def way(a, da, b, db):
    return {"a": a, "dir_a": da, "b": b, "dir_b": db, "key": "%s:%s|%s:%s" % (a, da, b, db), "kind": "opening", "exit_a": True, "exit_b": True}


def step(side, rise, face=True, surfaced=False, ground=None):
    record = {"ac": [{"face": face, "rise": rise, "ground": rise if ground is None else ground, "plinth": False} if d == side else {}
                     for d in C.SIDES]}
    return dict(record, S=True) if surfaced else record


def classes(ctx):
    out = {}
    for r in C.census(ctx)["rows"]:
        out.setdefault(r["class"], set()).add((r["room"], r["side"]))
    return out


class Rules(unittest.TestCase):
    def test_a_walled_room_lands_in_no_class(self):
        # 117080, the Pony's Lodging Foyer: every closed side has its own kit wall on its line.
        rect = (10.0, 10.0, 1.0, 1.0)
        edges = [closed("1", d) for d in ("west", "north", "east")] + [way("1", "south", "2", "north")]
        pieces = [p for d in ("west", "north", "east") for p in run_along("1:%s|" % d, d, rect)]
        ctx = context([room("1", rect), room("2", (10.0, 9.0, 1.0, 1.0))], edges, pieces)
        self.assertEqual(classes(ctx), {})
        self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "south")[0], "exit")

    def test_a_side_held_for_a_model_with_nothing_on_it_is_open(self):
        # 117079 east: held "model", no piece on the line; the north and south walls' modules at its corners do not close it.
        rect = (10.0, 10.0, 0.667, 1.0)
        edges = [closed("1", "east"), closed("1", "north"), closed("1", "south"), way("1", "west", "3", "east")]
        pieces = run_along("1:north|", "north", rect) + run_along("1:south|", "south", rect)
        pieces.append(wall("1:north|", (10.0 + 0.667) * C.CELL - 1.0, 11.0 * C.CELL, EAST_WEST))   # a module ending at the corner
        ctx = context([room("1", rect)], edges, pieces, held={"1:east|": "model"})
        verdict, found, notes = C.closers(ctx, ctx["rooms"]["1"], "east")
        self.assertEqual((verdict, notes.get("held")), ("open", "model"), found)
        self.assertEqual(classes(ctx), {"closed_no_closer": {("1", "east")}})

    def test_a_twin_closes_only_where_its_walls_are_shown_with_the_body(self):
        # 6169, the cellar realised on its house's cell 6168 at the same floor: 6168's walls are the "twin" the header names. They close the
        # cellar's sides where the client shows them with the body in the cellar (inside_only lists it), never where they show only in the house.
        rect = (10.0, 10.0, 1.0, 1.0)
        edges = [closed("9", d) for d in ("west", "east", "south")] + [closed("8", d) for d in ("west", "east", "south")]
        pieces = [p for d in ("west", "east", "south") for p in run_along("8:%s|" % d, d, rect, frame=0)]
        cellar = room("9", rect, frame="", place="space:the-cellar")
        house = room("8", rect, frame="", place="world")
        house.moved = False
        held = {"9:%s|" % d: "twin" for d in ("west", "east", "south")}
        apart = context([cellar, house], edges, pieces, held=held, inside_only={"8:%s|" % d: ["8"] for d in ("west", "east", "south")})
        got = classes(apart)
        self.assertEqual(got["closed_no_closer"], {("9", "west"), ("9", "east"), ("9", "south")})
        self.assertEqual(got["stacked"], {("9", "")})
        shown = context([cellar, house], edges, pieces, held=held, inside_only={"8:%s|" % d: ["8", "9"] for d in ("west", "east", "south")})
        self.assertNotIn("closed_no_closer", classes(shown))
        self.assertIn("twin", C.closers(shown, shown["rooms"]["9"], "west")[1])
        # ... and only where the house is drawn with the body in the cellar: a cellar is drawn alone (Storeys.shown_storeys(), the game's
        # 6169 under 6168 after s1128f: inside_only listed the cellar, the house's walls still never showed with the body in it)
        shown["storeys"] = {"9": ("space:the-cellar", -1), "8": ("space:the-cellar", 0)}
        self.assertEqual(classes(shown)["closed_no_closer"], {("9", "west"), ("9", "east"), ("9", "south")})

    def test_a_model_hold_closes_only_a_room_whose_model_stays_shown(self):
        # 117079 east, 15690: a model is taken off with the body inside its building; a model that is the room's inside (38004) stays.
        rect = (10.0, 10.0, 1.0, 1.0)
        for kind, verdict in (("building", "open"), ("portal", "open"), ("storey", "open"), ("inside", "closed")):
            ctx = context([room("1", rect)], [closed("1", "east")], [], held={"1:east|": "model"}, over={"1": kind})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], verdict, kind)

    def test_a_twin_of_the_same_place_closes_the_side(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect), room("2", (10.0, 10.0, 0.4, 1.0), floor=5.0)], [closed("1", "west")],
                      run_along("2:west|", "west", (10.0, 10.0, 0.4, 1.0)), held={"1:west|": "twin"})
        self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "west")[0], "closed")

    def test_walls_laid_for_another_rectangle_are_a_rect_mismatch(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        pieces = run_along("1:east|", "east", rect, shift=6.0)       # laid 6 units off the drawn line
        ctx = context([room("1", rect)], [closed("1", "east")], pieces)
        got = classes(ctx)
        self.assertIn(("1", "east"), got["rect_mismatch"])
        self.assertIn(("1", "east"), got["closed_no_closer"])

    def test_walls_under_a_raised_floor_are_a_rect_mismatch(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect, floor=3.5)], [closed("1", "east")], run_along("1:east|", "east", rect, z=0.0))
        self.assertIn(("1", "east"), classes(ctx)["rect_mismatch"])

    def test_open_air_is_counted_apart(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect, sky="open", terrain="FIELD")], [closed("1", "north")], [])
        self.assertEqual(classes(ctx), {"open_air": {("1", "north")}})

    def test_a_fall_is_counted_apart(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect)], [closed("1", "north")], [], held={"1:north|": "fall_air"})
        self.assertEqual(classes(ctx), {"fall_open": {("1", "north")}})

    def test_a_flush_floor_alone_leaves_a_built_side_open(self):
        ctx = context([room("1", (10.0, 10.0, 1.0, 1.0)), room("2", (11.0, 10.0, 1.0, 1.0))], [closed("1", "east")], [])
        self.assertEqual(classes(ctx), {"flush_only": {("1", "east")}})

    def test_a_higher_floor_across_closes_only_where_its_face_is_drawn(self):
        rooms = [room("1", (10.0, 10.0, 1.0, 1.0)), room("2", (11.0, 10.0, 1.0, 1.0), floor=C.FACE_STEP + 1.0)]
        for record, verdict in ((step("east", 4.0), "closed"), (step("east", 0.0, face=False, surfaced=True), "closed"),
                                (step("east", -2.4), "open"), (step("east", 4.0, face=False), "open"), ({}, "open")):
            ctx = context(rooms, [closed("1", "east")], [], grounds={"1": record})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], verdict, record)

    def test_a_face_closes_only_up_to_its_own_height(self):
        rooms = [room("1", (10.0, 10.0, 1.0, 1.0)), room("2", (11.0, 10.0, 1.0, 1.0), floor=4.9)]
        for ground, verdict in ((2.9, "open"), (4.9, "closed")):
            ctx = context(rooms, [closed("1", "east")], [], grounds={"1": step("east", ground)})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], verdict, ground)

    def test_no_face_shows_under_a_house(self):
        rooms = [room("1", (10.0, 10.0, 1.0, 1.0), sky="open"), room("2", (11.0, 10.0, 1.0, 1.0), floor=3.4)]
        for roofed, verdict in ((False, "closed"), (True, "open")):
            edge = dict(closed("1", "east"), b="2", dir_b="west", key="1:east|2:west", kit_a={"roofed": False}, kit_b={"roofed": roofed})
            ctx = context(rooms, [edge], [], grounds={"1": step("east", 3.4)})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], verdict, roofed)

    def test_an_undrawn_step_under_the_face_height_is_no_floor_going_on(self):
        rooms = [room("1", (10.0, 10.0, 1.0, 1.0)), room("2", (11.0, 10.0, 1.0, 1.0), floor=C.FACE_STEP - 0.1)]
        ctx = context(rooms, [closed("1", "east")], [], grounds={"1": step("east", -2.4)})
        self.assertEqual(classes(ctx)["closed_no_closer"], {("1", "east")})

    def test_the_higher_rooms_wall_closes_the_lower_side_only_over_a_drawn_face(self):
        high = C.FACE_STEP + 1.0
        rooms = [room("1", (10.0, 10.0, 1.0, 1.0)), room("2", (11.0, 10.0, 1.0, 1.0), floor=high)]
        wall_above = run_along("1:east|2:west", "east", (10.0, 10.0, 1.0, 1.0), z=high)
        edge = dict(closed("1", "east"), b="2", dir_b="west", key="1:east|2:west")
        for rise, verdict in ((high, "closed"), (-2.4, "open")):
            ctx = context(rooms, [edge], wall_above, grounds={"1": step("east", rise)})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], verdict, rise)

    def test_a_shell_room_is_closed_by_its_rock(self):
        ctx = context([room("1", (10.0, 10.0, 1.0, 1.0), sky="underground", terrain="CAVERN")], [closed("1", "east")], [], shell={"1"})
        self.assertEqual(classes(ctx), {})

    def test_a_short_wall_is_partly_closed(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect)], [closed("1", "east")], run_along("1:east|", "east", rect)[:1])
        self.assertEqual(classes(ctx), {"partly_closed": {("1", "east")}})

    def test_a_side_held_open_closes_only_where_the_table_states_why(self):
        # B5 step 5: a quay, a ferry's deck: the edge's closure says `open_by`, answered once; a side held unstated with no reason stays open
        rect = (10.0, 10.0, 1.0, 1.0)
        said = dict(closed("1", "west"), closure_a={"kind": "none", "open_by": "waterfront"})
        for edge, verdict in ((said, "closed"), (closed("1", "west"), "open")):
            ctx = context([room("1", rect)], [edge], [], held={"1:west|": "unstated"})
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "west")[0], verdict)
        ctx = context([room("1", rect)], [said], [], held={"1:west|": "unstated"})
        self.assertIn("stated_open", C.closers(ctx, ctx["rooms"]["1"], "west")[1])

    def test_a_bridge_decks_parapet_and_a_mouths_rock_close_their_side_only_as_held(self):
        rect = (10.0, 10.0, 1.0, 1.0)
        ctx = context([room("1", rect)], [closed("1", "east")], [], held={"1:east|": "bridge"})
        self.assertIn("bridge", C.closers(ctx, ctx["rooms"]["1"], "east")[1])
        none = context([room("1", rect)], [closed("1", "east")], [])
        self.assertEqual(C.closers(none, none["rooms"]["1"], "east")[0], "open")
        mouth = context([room("1", rect)], [closed("1", "east")], [], held={"1:east|": "mouth"})
        self.assertEqual(C.closers(mouth, mouth["rooms"]["1"], "east")[0], "open", "held mouth with no footprint under the line: nothing")
        mouth.update(mouth_laid={("1", "e"): {(0, 0)}}, box=(0.0, 0.0))          # a laid mouth's own face over this room's east side (side_small.under_mouth())
        self.assertIn("mouth", C.closers(mouth, mouth["rooms"]["1"], "east")[1])

    def test_the_frames_water_across_a_shore_side_closes_it(self):
        # 1665 north in the Grey Havens: the sea begins at the line; a side with dry land across stays what it was
        rect = (10.0, 10.0, 1.0, 1.0)

        class Land:
            west, north = 8.0, 14.0

            def __init__(self, wet_rows):
                self.water = np.zeros((8 * 8, 8 * 8), np.uint8)
                self.water[:wet_rows, :] = 1          # row 0 the north edge of the land: the north wet

        # the room's north line is at y = 11.0: row (14 - 11) * 8 = 24; the points across it are rows 23 and above
        for wet_rows, verdict in ((25, "closed"), (20, "open")):
            ctx = context([room("1", rect)], [closed("1", "north")], [])
            ctx["lands"] = {FRAME: Land(wet_rows)}
            self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "north")[0], verdict, wet_rows)

    def test_a_side_with_no_record(self):
        ctx = context([room("1", (10.0, 10.0, 1.0, 1.0))], [], [])
        ctx["faces"].pop("1:east")
        self.assertEqual(C.closers(ctx, ctx["rooms"]["1"], "east")[0], "no_record")


class Floating(unittest.TestCase):
    """The floating detector on made-up pieces and holes: rules, not the map's numbers."""

    def pieces(self, z):
        ctx = context([room("1", (0, 0, 1, 1), frame="")], [], [wall("1:north|", 8.0, 8.0, 0.0, frame=0, z=z) for _ in range(3)], frames=("",))
        return ctx["pieces"]

    def test_a_piece_over_land_and_floor_is_found(self):
        land = lambda x, y: 0.0       # noqa: E731
        self.assertEqual(sum(C.floating_pieces(self.pieces(5.0), {"1": 0.0}, land).values()), 3)
        self.assertEqual(sum(C.floating_pieces(self.pieces(4.0), {"1": 0.0}, land).values()), 0)       # under a storey: standing
        self.assertEqual(sum(C.floating_pieces(self.pieces(5.0), {"1": 3.0}, land).values()), 0)       # the room's floor is up there
        self.assertEqual(sum(C.floating_pieces(self.pieces(5.0), {"1": 0.0}, lambda x, y: 4.0).values()), 0)   # on a hill

    def test_a_hole_box_a_face_step_off_its_rooms_floor(self):
        rows = C.stand_in_masses({"a": [], "b": [], "c": [], "d": []}, {"a": (1, 1, 0), "b": (2, 1, 0), "c": (3, 1, 1), "d": (4, 1, 0)},
                                 {"a": 0.0, "b": 0.0, "c": 0.0, "d": 0.0}, lambda x, y: 4.0 if x == 1 else 1.0, lambda x, y, z: x == 4)
        self.assertEqual([(r["room"], r["rise"]) for r in rows], [("a", 4.0), ("b", 1.0)])      # c is an upper storey, d's cell is taken

    def test_both_band_readers_stay_callable(self):
        # A merge once left two `bands` functions in the module, the later one hiding the floating census's, so
        # `--floating` stopped with a TypeError and its bands (stand_in_mass_off_floor fails past 0) went unread.
        self.assertEqual(len(C.floating_bands([], [])), 2)
        self.assertEqual(len(C.bands({"closed_no_closer": 0})), 1)

    def test_a_room_drawn_elsewhere_leaves_no_box(self):
        # ADR 0187: a room the world draws off its cell (moved, or a miniature's realised) leaves no trace at its old cell
        rows = C.stand_in_masses({"a": [], "b": []}, {"a": (1, 1, 0), "b": (2, 1, 0)}, {"a": 0.0, "b": 0.0}, lambda x, y: 4.0,
                                 lambda x, y, z: False, lambda rid: rid == "a")
        self.assertEqual([r["room"] for r in rows], ["b"])


if __name__ == "__main__":
    unittest.main()
