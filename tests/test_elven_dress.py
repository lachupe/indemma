# reads: world
import collections
import gzip
import json
import math
import unittest
from pathlib import Path

from bake.room_rules import wall_kits
from tools.house_lab import block_roof as B
from tools.house_lab import elven_dress as D
from tools.house_lab import elven_fitted, elven_roofs, part_mesh

ROOT = Path(__file__).resolve().parents[1]
LOOKS = elven_roofs.read(elven_roofs.LOOKS_PATH)
PARTS = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
ROOFS = elven_roofs.read(elven_roofs.OUT_PATH)
EDGES = ROOT / "data" / "world" / "edges.json.gz"
RIVENDELL, HAVENS = "space:rivendell-2", "space:the-grey-havens"
SHAPE = elven_roofs.shape_of(LOOKS, LOOKS["places"][RIVENDELL]["shape"])
PROFILE = B.Profile(**SHAPE["profile"])
LOOK = elven_roofs.finish_of(LOOKS, SHAPE, "weathered_shingle")
NEAR_MOST, MIDDLE_MOST, FAR_OVER_ROOF = 20000, 20000 / 3, 1500
SPEC = {part: spec for spec in PARTS.values() for part in spec.get("takes", [])}
OWN_WALL, *LATER_WALLS = LOOK["dress"]["arcade"]["walls"]
OWN_WALLS = frozenset((side, OWN_WALL) for side in B.SIDES)
MESHES: dict[str, tuple[int, int]] = {}


def way(room: str, side: str, at: list[float], **said) -> dict:
    return {"faces": {"a": {"room": room, "dir": side, "exit": True, "window": {"at": at}, **said}}}


def dressed(gables: tuple[str, ...], fronts=(), name: str = "one", walls=OWN_WALLS, backed=frozenset(), **said) -> list[dict]:
    cover = B.Cover(B.Cell("1", 0, 0, *said.pop("size", (1.0, 1.0))), (), gables, said.pop("over", tuple(B.SIDES)), (), **said)
    return D.rows_of(cover, PROFILE, LOOK, wearer=D.Wearer(name, tuple(fronts), walls, backed))


def opened(rows: list[dict]) -> set[str]:
    return {row["key"].removeprefix("deck/") for row in rows if row["part"] == "gable_deck"}


def reach_of(row: dict) -> float:
    yaw, roll = math.radians(row["yaw"]), math.radians(row.get("roll", 0.0))
    corners = row.get("points") or [[sx * row["size"][0] / 2, sy * row["size"][1] / 2, sz * row["size"][2] / 2] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    if not row.get("points"):
        corners = [[x * math.cos(roll) - y * math.sin(roll), x * math.sin(roll) + y * math.cos(roll), z] for x, y, z in corners]
    out = 0.0
    for x, _, z in corners:
        across = row["origin"][0] + x * math.cos(yaw) + z * math.sin(yaw), row["origin"][2] - x * math.sin(yaw) + z * math.cos(yaw)
        out = max(out, abs(across[0]), abs(across[1]))
    return out - B.CELL_UNITS / 2


def places(frame: str) -> list[tuple[str, dict]]:
    return [(room, plan) for section in ("roofs", "homes") for room, plan in ROOFS[section].items() if plan["frame"] == frame and plan["placements"]]


def cost(rows: list[dict]) -> tuple[int, int, int]:
    near = middle = far = 0
    for row in rows:
        drawn = sum(len(face) - 2 for face in row.get("faces", [])) or 12
        modelled = row["part"] in SPEC and row["shape"] != "hull"
        near += made(SPEC[row["part"]]["files"][0])[0] if modelled else drawn
        middle += made(SPEC[row["part"]]["files"][0])[1] if modelled else drawn
        far += made(SPEC[row["part"]]["files"][0])[1] if row["shape"] == "anchor" else drawn
    return near, middle, far


def made(file: str) -> tuple[int, int]:
    if file not in MESHES:
        mesh = part_mesh.read(ROOT / "assets" / "house_parts" / f"{file}.glb")
        MESHES[file] = part_mesh.triangles(mesh), part_mesh.bold(mesh)
    return MESHES[file]


class ElvenDress(unittest.TestCase):
    def test_chimney_foot_follows_distance_across_the_ridge(self):
        place = LOOKS["places"][RIVENDELL]
        local = elven_roofs.looks_for(LOOKS, place)
        shape = elven_roofs.shape_for(local, place, D.worn(place, ""), "")
        profile = B.Profile(**shape["profile"])
        for size, across in (((8, 16), 1), ((16, 8), 3), ((8, 8), 3)):
            with self.subTest(size=size):
                foot = dict(part="chimney_foot", layer="roof", material="stone", origin=[-1, 0, -3])
                rows = elven_fitted.dress("1", size, {"place": RIVENDELL}, [foot])
                self.assertEqual(rows[0]["origin"], [-1, round(profile.height(across, 4), 4), -3])

    def test_a_rooms_roof_takes_precedence_over_the_town_covering(self):
        names = elven_roofs.Names({"1": "bridge", "2": "slate", "3": "house"})
        place = {"shape": "broad", "wears": {"white_tile": "weathered_shingle"}, "own": {"bridge": "white_tile", "slate": ""}}
        for stated in ("white_tile", "weathered_shingle"):
            for room, look in (("1", "white_tile"), ("2", ""), ("3", "weathered_shingle")):
                self.assertEqual(names.covering(place, room, stated), look)
                shape = elven_roofs.shape_for(LOOKS, place, look, "")
                self.assertEqual(shape, SHAPE if look == "weathered_shingle" else elven_roofs.shape_of(LOOKS))

    def test_valley_inlay_follows_the_tracery_and_sits_on_the_visible_beam_face(self):
        local = elven_roofs.looks_for(LOOKS, LOOKS["places"][RIVENDELL])
        look = elven_roofs.finish_of(local, SHAPE, "weathered_shingle")
        colours = set()
        for motif, design in look["dress"]["motifs"].items():
            chosen = {**look, "dress": {**look["dress"], "tracery": [motif]}}
            for side, (dx, dz) in B.SIDES.items():
                wearer = D.Wearer("house", (D.Front(side, 0.0),), OWN_WALLS)
                for over in (tuple(B.SIDES), ()):
                    cover = B.Cover(B.Cell("1", 0, 0), (), (side,), over, ())
                    rows = D.rows_of(cover, PROFILE, chosen, wearer=wearer)
                    beam, = [r for r in rows if r["part"] == "gable_tie"]
                    face = dx * beam["origin"][0] + dz * beam["origin"][2] + beam["size"][2] / 2
                    relief = [r for r in rows if r["part"] == "gable_inlay"]
                    self.assertTrue(relief)
                    self.assertIn(motif, {r["part"] for r in rows})
                    self.assertEqual({r["colour"] for r in relief}, {design["inlay"]})
                    colours.add(beam["colour"])
                    for row in relief:
                        depths = [dx * (row["origin"][0] + x) + dz * (row["origin"][2] + z) for x, _, z in row["points"]]
                        self.assertLess(min(depths), face)
                        self.assertGreater(max(depths), face)
                        self.assertEqual(row["role"], "cutaway")
                        self.assertGreater(row["origin"][1] - row["size"][1] / 2, PROFILE.wall_top)
        self.assertGreater(len(colours), 1)
        self.assertFalse(any(row["part"] == "gable_inlay" for row in dressed(("south",), [D.Front("south", 0.0)])))

    def test_only_a_whole_cell_wears_a_post_on_top(self):
        for size, posts in (((1.0, 1.0), 1), ((1.0, 0.5), 0), ((0.5, 1.0), 0), ((0.5, 0.5), 0)):
            self.assertEqual(sum(row["key"] == "finial/top" for row in dressed((), size=size)), posts, size)

    def test_a_gable_opens_only_over_a_way_out_everyone_sees(self):
        way_out = D.fronts_of([way("1", "south", [0.0, -8.0])])["1"]
        self.assertEqual(opened(dressed(("north", "south"), way_out)), {"south"})
        self.assertEqual(opened(dressed(("north", "south"))), set())
        self.assertEqual(opened(dressed(("east", "west"), way_out)), set())

    def test_a_hidden_way_leaves_the_same_gable_as_no_way(self):
        hidden = D.fronts_of([way("1", "south", [0.0, -8.0], secret=True)])
        self.assertEqual(hidden, {})
        self.assertEqual(dressed(("north", "south"), hidden.get("1", ())), dressed(("north", "south")))
        self.assertEqual(set(D.fronts_of([way("1", "south", [0.0, -8.0], secret=True, covered=False)])), {"1"})

    def test_a_gable_stays_shut_at_a_neighbour_a_higher_floor_and_over_part_of_a_cell(self):
        way_out = [D.Front("south", 0.0)]
        gables = ("north", "south")
        self.assertEqual(opened(dressed(gables, way_out, over=("north", "east", "west"))), set())
        self.assertEqual(opened(dressed(gables, way_out, met=("south",))), set())
        self.assertEqual(opened(dressed(gables, way_out, size=(0.5, 1.0))), set())

    def test_a_gable_against_a_neighbour_is_dressed_and_has_no_window(self):
        def of(rows: list[dict], part: str) -> list[str]:
            return [row["key"] for row in rows if row["part"].startswith(part) and "south" in row["key"]]

        closed = {"over": ("north", "east", "west")}
        rows = dressed(("north", "south"), **closed)
        self.assertTrue(of(rows, "verge_board") and of(rows, "gable_tie") and of(rows, "gable_tracery"))
        self.assertFalse(of(rows, "look_window") + of(rows, "gable_light"))
        self.assertEqual(rows, dressed(("north", "south"), [D.Front("south", 0.0)], **closed))
        backed = dressed(("north", "south"), backed=frozenset({"south"}), **closed)
        self.assertFalse(of(backed, "gable_tie") + of(backed, "gable_tracery"))

    def test_an_open_gable_stands_on_the_houses_own_ground(self):
        rows = dressed(("north", "south"), [D.Front("south", 0.0)])
        for row in rows:
            if row["part"] in ("gable_deck", "gable_post", "gable_rail", "gable_tie", "leaf_column", "front_arch"):
                self.assertLess(row["origin"][2] + row["size"][2] / 2, B.CELL_UNITS / 2 + LOOK["dress"]["narrow"]["verge"], row["key"])
                self.assertLess(abs(row["origin"][0]) + row["size"][0] / 2, B.CELL_UNITS / 2 + 0.1, row["key"])
        kept = [row for row in rows if row["part"] == "gable" and row["key"].startswith("back/south")]
        self.assertTrue(kept and all(row["origin"][2] < B.CELL_UNITS / 2 - 1.0 for row in kept))

    def test_the_front_arches_leave_the_door_free(self):
        rows = dressed(("north", "south"), [D.Front("south", 0.0)])
        for row in rows:
            if row["part"] in ("leaf_column", "front_arch"):
                self.assertGreater(abs(row["origin"][0]) - row["size"][0] / 2, 1.7, row["key"])
        aside = dressed(("north", "south"), [D.Front("south", 4.0)])
        self.assertFalse([row for row in aside if row["part"] in ("leaf_column", "front_arch")])
        self.assertEqual(opened(aside), {"south"})

    def test_every_front_arch_springs_from_a_column(self):
        rows = dressed(("north", "south"), [D.Front("south", 0.0)])
        stands = [row["origin"][0] for row in rows if row["part"] == "leaf_column"]
        ends = [row["origin"][0] + hand * row["size"][0] / 2 for row in rows if row["part"] == "front_arch" for hand in (-1, 1)]
        self.assertTrue(ends and all(min(abs(end - stand) for stand in stands) < 0.13 for end in ends))

    def test_a_wall_of_planks_or_grey_stone_gets_no_leaf_columns(self):
        kits = D.walls_of([{"a": "1", "dir_a": "south", "kit_a": {"kit": "mannish"}, "b": "2", "dir_b": "north", "kit_b": {"kit": OWN_WALL}}])
        self.assertEqual(kits, {"1": {("south", "mannish")}, "2": {("north", OWN_WALL)}})
        for walls in (frozenset(), kits["1"], frozenset({("north", OWN_WALL)})):
            rows = dressed(("north", "south"), [D.Front("south", 0.0)], walls=walls)
            self.assertFalse([row for row in rows if row["part"] in ("leaf_column", "front_arch")])
            self.assertEqual(opened(rows), {"south"})

    def test_leaf_columns_stay_when_the_bake_names_the_places_own_wall(self):
        self.assertIn(wall_kits.placed_kits([RIVENDELL])["elven_house"], LATER_WALLS)
        for wall in LATER_WALLS:
            rows = dressed(("north", "south"), [D.Front("south", 0.0)], walls=frozenset({("south", wall)}))
            self.assertEqual(rows, dressed(("north", "south"), [D.Front("south", 0.0)]))

    def test_no_strut_stands_before_the_middle_of_a_wall(self):
        for row in dressed(("east", "west")):
            if row["part"] == "strut" and row["key"].startswith(("strut/north", "strut/south")):
                self.assertGreater(abs(row["origin"][0]), 3.0)

    def test_two_houses_close_together_draw_their_eaves_in(self):
        def row(x: float) -> list:
            return [x, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed"]

        cells, narrow = [B.Cell("1", 0.5, 0.5)], LOOK["dress"]["narrow"]
        self.assertEqual(D.reach_of({"1": row(0.0), "2": row(1.2)}, cells, PROFILE, narrow).eave, narrow["eave"])
        self.assertEqual(D.reach_of({"1": row(0.0), "2": row(1.5)}, cells, PROFILE, narrow), PROFILE)
        self.assertEqual(D.reach_of({"1": row(0.0), "2": row(1.0)}, cells, PROFILE, narrow), PROFILE)

    def test_every_dressed_part_fits_its_model(self):
        for room, plan in places(RIVENDELL) + places(HAVENS):
            for row in plan["placements"]:
                if row["part"] in SPEC and row["shape"] == "profile":
                    low, high = SPEC[row["part"]]["size"]
                    self.assertTrue(all(a - 1e-3 <= v <= b + 1e-3 for a, v, b in zip(low, row["size"], high, strict=True)), (room, row["key"], row["size"]))

    def test_dressed_houses_keep_to_their_triangles(self):
        plain = {"roof_plane", "gable", "hip_run", "valley_run", "look_eave", "eave_corner", "verge_board", "look_window", "eave_run", "gable_light", "glass_frame", "glass_pane"}
        for room, plan in places(RIVENDELL) + places(HAVENS):
            near, middle, _ = cost(plan["placements"])
            self.assertLessEqual(near, NEAR_MOST, room)
            self.assertLessEqual(middle, MIDDLE_MOST, room)
            *_, far = cost([row for row in plan["placements"] if row["part"] not in plain])
            self.assertLessEqual(far, FAR_OVER_ROOF, room)

    def test_the_houses_of_rivendell_differ(self):
        kinds = collections.Counter()
        for _room, plan in places(RIVENDELL):
            rows = plan["placements"]
            parts = sorted({row["part"] for row in rows if row["part"].startswith(("crest_", "finial_", "gable_tracery"))})
            tone = next(row["colour"] for row in rows if row["part"] == "roof_plane") if parts else ""
            kinds[(*parts, tone)] += bool(parts)
        self.assertGreater(len(kinds), 12)
        self.assertLess(max(kinds.values()), sum(kinds.values()) / 4)

    def test_the_grey_havens_keep_their_own_look(self):
        place = elven_roofs.place_of(LOOKS, HAVENS)
        local = elven_roofs.looks_for(LOOKS, place)
        shape = elven_roofs.shape_for(local, place, "", "")
        self.assertEqual(shape, LOOKS["shapes"]["gentle"])
        profile = B.Profile(**shape["profile"])
        cover = B.Cover(B.Cell("1", 0, 0), (), ("north", "south"), tuple(B.SIDES), ())
        wall = wall_kits.placed_kits([HAVENS])["elven_house"]
        front = (D.Front("south", 0.0),)
        for covering in ("", "white_tile"):
            finish = elven_roofs.finish_of(local, shape, covering)
            self.assertEqual(finish["covering"], LOOKS["looks"][covering]["covering"])
            for kit in (wall, "rivendell_house", "wood"):
                wearer = D.Wearer("harbour", front, frozenset({("south", kit)}))
                rows = D.rows_of(cover, profile, finish, wearer=wearer)
                parts = {row["part"] for row in rows}
                self.assertEqual(opened(rows), {"south"})
                self.assertTrue({"crest_wave", "finial_knot", "gable_light", "look_eave", "gable_lantern"} <= parts)
                self.assertEqual("front_arch" in parts, kit == wall)
                self.assertEqual("leaf_column" in parts, kit == wall)
                for row in rows:
                    self.assertLessEqual(reach_of(row), profile.eave + 1e-6, row["key"])

    def test_havens_use_the_coastal_parts_under_their_own_roofs(self):
        worn = {row["part"] for _room, plan in places(HAVENS) for row in plan["placements"]}
        self.assertTrue({"crest_wave", "finial_knot", "gable_light", "look_eave"} <= worn)
        self.assertFalse(worn & {"look_window", "eave_run", "crest_bud", "finial_bud"})

    @unittest.skipUnless(EDGES.exists(), "no baked world")
    def test_no_open_gable_of_the_map_tells_of_a_hidden_way(self):
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            ways = list(json.load(handle)["sides"]["rows"].values())
        seen = D.fronts_of(ways)
        found = 0
        for room, plan in places(RIVENDELL) + places(HAVENS):
            for rows in (plan["placements"], *(other["placements"] for other in plan.get("alone", []) if "placements" in other)):
                for side in opened(rows):
                    found += 1
                    self.assertIn(side, {front.side for front in seen.get(room, ())}, room)
        self.assertGreater(found, 0)

    def test_a_block_wears_one_dress(self):
        blocks = collections.defaultdict(set)
        for _room, plan in places(RIVENDELL):
            for row in plan["placements"]:
                if row["part"].startswith("crest_") or row["part"] == "roof_plane":
                    blocks[plan["block"], row["part"].startswith("crest_")].add((row["part"], row.get("colour")))
        self.assertTrue(all(len(worn) == 1 for worn in blocks.values()), {key: worn for key, worn in blocks.items() if len(worn) > 1})

    def test_a_dressed_lid_ends_within_its_eave(self):
        for gables in ((), ("north", "south"), ("east", "west")):
            for fronts in ((), [D.Front("south", 0.0)]):
                for row in dressed(gables, fronts):
                    self.assertLessEqual(reach_of(row), PROFILE.eave + 1e-6, (gables, row["key"]))
        for _room, plan in places(RIVENDELL):
            if plan["size"] == [1.0, 1.0] and "without" not in plan and plan["block"] in ROOFS["roofs"]:
                for row in plan["placements"]:
                    self.assertLessEqual(reach_of(row), PROFILE.eave + 1e-6, (plan["block"], row["key"]))


if __name__ == "__main__":
    unittest.main()
