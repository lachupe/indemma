from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import hull, mended_roof, whole_houses, whole_plan, whole_record  # noqa: E402
from tools.house_lab.whole_plan import INSIDE_WINDOW, OUTSIDE_WINDOW, SIDES, NoPlan, Way  # noqa: E402

ROOM = "a made-up room"
TEXT = "A small hut of logs.\nThere is a small, round\nwindow beside the door, and no hearth."
DOOR = Way("east", 0.0, 2.0, 2.7, (0.0, 8.0, 2.0, 2.7))
SEEN = Way("east", 0.3, 1.2, 2.1, (0.0, 8.0, 1.2, 2.1))
LOOKS = {"kind": "hut", "size": "small", "state": "kept", "wall_material": "plank", "wall_colour": "8a6c50", "wall_pattern": "boards", "lining_material": "plank", "lining_colour": "8a7258",
         "tall": 3.4, "roof_form": "gable", "roof_cover": "shingle", "roof_pitch": 40, "roof_ends": "gable", "ridge": "along the door", "door": "house", "shutters": ""}
INSIDE = whole_plan.Body(5.2, 5.2, 5.2, 5.2)
LAND = whole_plan.Body(3.2, 3.2, 4.2, 4.2)


def form(**more) -> dict:
    made = {"key": "made-up"} | {name: {"is": value, "ours": "made up"} for name, value in LOOKS.items()} | {"not_shown": []}
    return made | {name: value if isinstance(value, dict) and "is" in value else {"is": value, "ours": "made up"} for name, value in more.items()}


def windows(asked: dict, **more) -> dict:
    return {"is": asked, "ours": "made up"} | more


def inside(said: dict) -> whole_plan.Laid:
    return whole_plan.laid(ROOM, said, INSIDE, "east", [DOOR], [], 3.4, INSIDE_WINDOW)


def outside(said: dict) -> whole_plan.Laid:
    return whole_plan.laid(ROOM, said, LAND, "east", [SEEN], [], 2.6, OUTSIDE_WINDOW, entered=False)


def panes(made: whole_plan.Laid) -> dict[str, list[dict]]:
    return {side: [row for row in rows if row["part"] == "blind_glass"] for side, rows in made.ground.items()}


def openings(made: whole_plan.Laid) -> dict[str, tuple[float, float]]:
    """The clear width and height of the first window of each side, from its lintel and its sill."""
    found = {}
    for side, rows in panes(made).items():
        if rows:
            bay = rows[0]["key"].rsplit("/", 1)[0]
            lintel, sill = (next(row for row in made.ground[side] if row["key"] == f"{bay}/{name}") for name in ("lintel", "sill"))
            found[side] = (lintel["size"][0], lintel["origin"][1] - lintel["size"][1] / 2 - sill["origin"][1] - sill["size"][1] / 2)
    return found


class Fields(unittest.TestCase):
    def refused(self, said: dict, *words: str, text=None) -> None:
        with self.assertRaises(NoPlan) as found:
            whole_record.checked(ROOM, said, text)
        for word in (ROOM, *words):
            self.assertIn(word, str(found.exception))

    def test_a_form_of_known_fields_and_values_is_taken(self):
        whole_record.checked(ROOM, form(windows=windows({"east": 1, "west": {"count": 2, "shape": "round"}}, shape="narrow")), lambda _: TEXT)
        for room, said in whole_plan.forms().items():
            with self.subTest(room=room):
                whole_record.checked(room, said)

    def test_what_no_house_can_be_built_from_is_refused_by_room_field_and_value(self):
        for more, words in (
            ({"windows": windows({"up": 1})}, ("windows.up", "1")),
            ({"windows": windows({"east": -1})}, ("windows.east", "-1")),
            ({"windows": windows({"east": 1.0})}, ("windows.east", "1.0")),
            ({"windows": windows({"east": True})}, ("windows.east", "True")),
            ({"windows": windows({"east": "one"})}, ("windows.east", "one")),
            ({"windows": windows({"east": {"shape": "round"}})}, ("windows.east", "None")),
            ({"windows": windows({"east": {"count": 1, "shape": "oval"}})}, ("windows.east.shape", "oval")),
            ({"windows": windows({"east": {"count": 1, "glass": "red"}})}, ("windows.east", "glass")),
            ({"windows": windows({"east": 1}, shape="oval")}, ("windows.shape", "oval")),
            ({"windows": windows({"east": 1}, at="left")}, ("windows", "at")),
            ({"windows": {"is": 1, "ours": "made up"}}, ("windows", "1")),
            ({"windows": windows({"east": 1}, shape="round"), "window_shape": "round"}, ("window_shape", "round")),
            ({"window_shape": "oval"}, ("window_shape", "oval")),
            ({"roof_cover": "plank"}, ("roof_cover", "plank")),
            ({"roof_cover": "moss"}, ("roof_cover", "moss")),
            ({"roof_cover": {"is": {"main": "plank", "patch": "brick"}, "ours": "made up"}}, ("roof_cover", "plank")),
            ({"roof_cover": {"is": {"main": "thatch", "patch": "brick"}, "ours": "made up"}}, ("roof_cover", "thatch")),
            ({"roof_cover": {"is": {"main": "shingle", "patch": "moss"}, "ours": "made up"}}, ("roof_cover", "moss")),
            ({"roof_cover": {"is": {"main": "shingle", "patch": "shingle"}, "ours": "made up"}}, ("roof_cover", "shingle")),
            ({"roof_cover": {"is": {"main": "shingle", "patch": []}, "ours": "made up"}}, ("roof_cover", "[]")),
            ({"roof_cover": {"is": {"main": "shingle"}, "ours": "made up"}}, ("roof_cover", "main")),
            ({"roof_cover": {"is": {"main": "shingle", "patch": "brick"}, "ours": "made up"}, "wall_pattern": "patched"}, ("roof_cover", "pasture")),
            ({"chimney": "up"}, ("chimney", "up")),
            ({"chimney": {"is": {"north": 1}, "ours": "made up"}}, ("chimney", "north")),
            ({"chimney": "north", "hearth": "north"}, ("chimney", "north", "hearth")),
            ({"hearth": "none"}, ("hearth", "none")),
            ({"wall_colour": "8A6C50"}, ("wall_colour", "8A6C50")),
            ({"tall": 0}, ("tall", "0")),
            ({"porch": "north"}, ("porch", "north")),
            ({"tall": {"is": 3.4}}, ("tall", "3.4", "reason")),
        ):
            with self.subTest(more=more):
                self.refused(form(**more), *words)

    def test_words_that_are_no_exact_quote_of_the_room_are_refused(self):
        def text_of(room):
            return {ROOM: TEXT, "next": "A shed of boards."}[room]
        for row in ({"is": "hut", "words": "small hut of logs"}, {"is": "hut", "elsewhere": {"room": "next", "words": "shed of boards"}}):
            whole_record.checked(ROOM, form(kind=row), text_of)
        whole_record.checked(ROOM, form(windows={"is": {"east": 1}, "shape": "round", "words": "a small, round window"}), text_of)
        self.refused(form(kind={"is": "hut", "words": "a hut of stone"}), "kind", "a hut of stone", text=text_of)
        self.refused(form(kind={"is": "hut", "words": "A Small Hut", "ours": "made up"}), "kind", text=text_of)
        self.refused(form(kind={"is": "hut", "words": "", "ours": "made up"}), "kind", text=text_of)
        self.refused(form(kind={"is": "hut", "elsewhere": {"room": "next", "words": "small hut"}}), "kind", "next", text=text_of)
        shed = {"room": "next", "words": "shed of boards"}
        whole_record.checked(ROOM, form(kind={"is": "hut", "words": "small hut", "elsewhere": shed}), text_of)
        self.refused(form(kind={"is": "hut", "words": "a stone tower", "elsewhere": shed}), "kind", "a stone tower", text=text_of)
        self.refused(form(kind={"is": "hut", "words": "small hut", "elsewhere": {"room": "next", "words": "a stone tower"}}), "kind", "a stone tower", "next", text=text_of)

    def test_a_verge_is_refused_past_the_kits_own_and_on_a_roof_without_gables(self):
        for bad in (0, 0.6, "narrow"):
            self.refused(form(roof_verge=bad), "roof_verge", repr(bad))
        self.refused(form(roof_verge=0.25, roof_ends="hip"), "roof_verge", "no gable")

    def test_a_quote_from_elsewhere_names_a_room_and_its_words(self):
        def text_of(room):
            return {ROOM: TEXT}[room]
        for bad in ({"room": ROOM}, {"words": "small hut"}, ROOM, {"room": ROOM, "words": "small hut", "why": "made up"}, {"room": 7, "words": "small hut"}):
            with self.subTest(elsewhere=bad):
                self.refused(form(kind={"is": "hut", "elsewhere": bad}), "kind.elsewhere", repr(bad), text=text_of)
        self.refused(form(kind={"is": "hut", "elsewhere": {"room": "nowhere", "words": "small hut"}}), "kind.elsewhere", "nowhere", text=text_of)
        self.refused(form(not_shown=[]) | {"not_shown": [{"words": "a cellar", "why": "made up"}]}, "not_shown", "a cellar", text=text_of)

    def test_the_command_refuses_a_form_before_it_builds_from_it(self):
        frames = {"space": {"rooms": {ROOM: [0.0, 0.0, 1.0, 1.0]}}}
        for said, words in ((form(kind={"is": "hut", "words": "a stone tower"}), "a stone tower"), (form(hearth="west", windows=windows({"west": 1})), "windows.west")):
            with self.subTest(words=words), mock.patch.dict(whole_plan.forms(), {ROOM: said}, clear=True), mock.patch.object(whole_plan, "shared", return_value=[]), self.assertRaisesRegex(whole_houses.NoHouse, f"{ROOM}.*{words}"):
                whole_houses.Site(frames, [], {}, {ROOM: {"text": TEXT}})


class Windows(unittest.TestCase):
    def test_each_side_has_the_windows_the_form_counts_and_a_side_left_out_has_none(self):
        asked = {"north": 2, "south": 0, "west": 1}
        for name, lay in (("inside", inside), ("outside", outside)):
            with self.subTest(name=name):
                self.assertEqual({side: len(rows) for side, rows in panes(lay(form(windows=windows(asked)))).items()}, {"north": 2, "south": 0, "west": 1, "east": 0})

    def test_no_windows_at_all_is_an_answer_of_its_own(self):
        for asked in ({}, dict.fromkeys(SIDES, 0)):
            self.assertFalse(any(panes(inside(form(windows=windows(asked)))).values()))
        self.assertTrue(any(panes(inside(form())).values()))

    def test_each_side_may_have_a_shape_of_its_own(self):
        said = form(windows=windows({"north": {"count": 1, "shape": "round"}, "south": 1, "west": {"count": 1, "shape": "square"}}, shape="narrow"))
        for lay, plain in ((inside, INSIDE_WINDOW), (outside, OUTSIDE_WINDOW)):
            made = lay(said)
            high = plain.head - plain.foot
            with self.subTest(plain=plain):
                self.assertEqual({side for side, rows in made.ground.items() if any(row["part"] == "round_casing" for row in rows)}, {"north"})
                for side, wanted in (("north", (plain.wide, high)), ("south", (round(plain.wide * 2 / 3, 2), high)), ("west", (plain.wide, plain.wide))):
                    for found, asked in zip(openings(made)[side], wanted, strict=True):
                        self.assertAlmostEqual(found, asked, places=3)

    def test_a_shape_changes_no_place_of_a_window_but_those_of_another_bay(self):
        kept = [shape for shape in whole_record.SHAPES if not whole_plan.RESIZED.get(shape, (1, 0))[1]]
        self.assertGreater(len(kept), 2)
        places = [[row["origin"][0] for row in panes(inside(form(windows=windows({"north": 2}, shape=shape))))["north"]] for shape in kept]
        self.assertTrue(all(found == places[0] for found in places))

    def test_a_stated_window_on_a_wall_already_taken_is_an_error_and_zero_is_not(self):
        for field in ("hearth", "shelves"):
            said = form(windows=windows({"west": 1}), **{field: "west"})
            with self.subTest(field=field), self.assertRaisesRegex(NoPlan, f"{ROOM}: windows.west is 1: the {field}"):
                whole_plan.asked_for(ROOM, said, ())
            with self.subTest(field=field), self.assertRaisesRegex(NoPlan, "windows.west"):
                whole_plan.windows_on(said, "west", "east", ())
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 0}), **{field: "west"}), ())
        with self.assertRaisesRegex(NoPlan, "next room"):
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 1})), ("west",))

    def test_without_a_record_a_taken_wall_still_has_none(self):
        self.assertEqual([whole_plan.windows_on(form(hearth="west"), side, "east", ("north",)) for side in ("west", "north", "south")], [0, 0, 1])

    def test_more_windows_than_a_wall_holds_are_refused_with_the_measure(self):
        with self.assertRaisesRegex(NoPlan, "at most 2"):
            whole_plan.asked_for(ROOM, form(windows=windows({"west": 3})), ())
        with self.assertRaisesRegex(NoPlan, r"8\.\d\d m between its corner posts.*5 windows of 2\.00 m"):
            whole_plan.spots(5, whole_plan.Body(5.0, 5.0, 5.0, 5.0)._replace(north=4.9), "west", [], [], INSIDE_WINDOW)
        with self.assertRaisesRegex(NoPlan, r"room for 2 windows beside its doorway: a window takes 1\.20 m, the wall is clear for [\d.]+ and [\d.]+ m"):
            whole_plan.spots(2, LAND._replace(north=2.0, south=2.0), "east", [SEEN], [], OUTSIDE_WINDOW, True)

    def test_windows_leave_the_doorway_where_it_is(self):
        bare, lit = (inside(form(windows=windows(asked))) for asked in ({}, {"east": 2, "west": 2}))
        frames = [[(row["origin"], row["size"]) for row in made.ground["east"] if row["part"] in ("door", "gate")] for made in (bare, lit)]
        self.assertTrue(frames[0])
        self.assertEqual(frames[0], frames[1])

    def test_each_face_of_a_log_wall_takes_the_colour_its_form_gives_its_logs(self):
        timber = {"wall_material": "log", "wall_pattern": "logs", "lining_material": "log"}
        for more, outer, inner in (({}, whole_plan.LOG_COLOUR, whole_plan.LOG_COLOUR), ({"wall_logs": "817f6f"}, "817f6f", whole_plan.LOG_COLOUR), ({"wall_logs": "817f6f", "lining_logs": "8a7c65"}, "817f6f", "8a7c65")):
            for made in (inside(form(**timber, **more)), outside(form(**timber, **more))):
                logs = [row for rows in made.ground.values() for row in rows if row["part"] == "vale_log"]
                within = {row["colour"] for row in logs if row["role"] == "interior" or "/reveal-" in row["key"]}
                self.assertEqual(({row["colour"] for row in logs if row["role"] != "interior" and "/reveal-" not in row["key"]}, within), ({outer}, {inner}))

    def test_a_stated_verge_narrows_the_roof_on_the_land_alone(self):
        def reach(made):
            return max(abs(row["origin"][2]) + row["size"][2] / 2 for row in made.roof)
        plain, said = form(), form(roof_verge=0.25)
        self.assertEqual(inside(said), inside(plain))
        self.assertAlmostEqual(reach(outside(plain)) - reach(outside(said)), 0.25)
        self.assertEqual(outside(form(roof_verge=0.5)), outside(plain))
        planes = [{(row["pitch"], row["material"], round(row["origin"][0], 3)) for row in outside(one).roof if row["part"] == "roof_plane"} for one in (plain, said)]
        self.assertEqual(*planes)
        self.assertEqual(outside(said).ground, outside(plain).ground)

    def test_a_colour_for_logs_is_refused_on_a_face_without_logs(self):
        for field in ("wall_logs", "lining_logs"):
            skin = field.partition("_")[0]
            with self.assertRaisesRegex(whole_record.NoPlan, f"{field} is '817f6f': {skin}_material is no log"):
                whole_record.checked("1", form(**{f"{skin}_material": "stone", field: "817f6f"}))

    def test_a_form_is_not_changed_by_building_from_it(self):
        said = form(windows=windows({"north": {"count": 1, "shape": "round"}}))
        before = copy.deepcopy(said)
        inside(said)
        self.assertEqual(said, before)


def slopes(made: whole_plan.Laid) -> list[tuple[str, list, float]]:
    """Each piece of the covering: its material, its outline seen from above and the height of its top at the middle of that outline."""
    found = []
    for row in made.roof:
        if row["part"] == "roof_plane":
            points = [[a + b for a, b in zip(point, row["origin"], strict=True)] for point in row["points"]]
            found.append((row["material"], hull.ccw(hull.plan([[round(v, 4) for v in point] for point in points])), points, row["faces"]))
    return found


def mix(main: str, patch: object, **more) -> dict:
    return form(roof_cover={"is": {"main": main, "patch": patch}, "ours": "made up"}, **more)


def mix_on(side: str, ridge: str) -> dict:
    return form(roof_cover={"is": {"main": "shingle", "patch": "light_shingle", "on": side}, "ours": "made up"}, ridge=ridge)


class Roofs(unittest.TestCase):
    def area(self, pieces: list, *materials: str) -> float:
        return sum(hull.area(plan) for material, plan, _, _ in pieces if not materials or material in materials)

    def test_patches_take_the_place_of_the_covering_and_close_with_it(self):
        for lay in (inside, outside):
            for more in ({}, {"roof_ends": "hip"}, {"roof_ends": "half"}, {"roof_form": "low", "roof_pitch": 25}, {"roof_form": "mono", "roof_pitch": 22, "roof_high": "west"}, {"ridge": "x"}):
                if "roof_high" in more:
                    more = more | {"ridge": "z"}
                plain, mended = (slopes(lay(said)) for said in (form(**more), mix("shingle", ["brick", "plank"], **more)))
                with self.subTest(lay=lay.__name__, more=more):
                    self.assertEqual({row[0] for row in mended}, {"shingle", "red_brick", "plank", mended_roof.JOINT_MATERIAL})
                    self.assertAlmostEqual(self.area(plain), self.area(mended), places=2)
                    for i, (_, one, _, _) in enumerate(mended):
                        for _, other, _, _ in mended[i + 1:]:
                            self.assertLess(abs(hull.area(met)) if len(met := hull.intersect(one, other)) > 2 else 0.0, 1e-2)
                    for material, outline, points, faces in mended:
                        x, z = (sum(point[axis] for point in outline) / len(outline) for axis in (0, 1))
                        under = [cut for _, _, held, sides in plain if (cut := hull.section(held, sides, x, z, 1e-6))]
                        (foot, top), (low, high) = hull.section(points, faces, x, z, 1e-6), max(under)
                        self.assertAlmostEqual(foot, low, places=3)
                        self.assertAlmostEqual(high - top, mended_roof.JOINT_DEEP if material == mended_roof.JOINT_MATERIAL else 0.0, places=3)

    def test_the_share_of_the_patches_is_the_same_in_the_room_and_on_the_land(self):
        wanted = sum((b - a) * (far - near) for a, b, near, far in mended_roof.SHARES)
        for lay in (inside, outside):
            pieces = slopes(lay(mix("slate", "brick")))
            self.assertAlmostEqual(self.area(pieces, "red_brick", mended_roof.JOINT_MATERIAL) / self.area(pieces), wanted, places=3)

    def test_a_sunk_joint_runs_all_round_every_patch(self):
        pieces = slopes(outside(mix("shingle", "brick")))
        across, along = ([point[axis] for _, plan, _, _ in pieces for point in plan] for axis in (0, 1))
        sides = [((b - a) * (max(along) - min(along)), (far - near) * max(across)) for a, b, near, far in mended_roof.SHARES]
        joint = mended_roof.JOINT
        self.assertAlmostEqual(self.area(pieces, "red_brick"), 2 * sum((wide - 2 * joint) * (deep - 2 * joint) for wide, deep in sides), places=2)
        self.assertAlmostEqual(self.area(pieces, mended_roof.JOINT_MATERIAL), 2 * sum(2 * joint * (wide + deep - 2 * joint) for wide, deep in sides), places=2)

    def test_one_section_of_one_slope_is_mended_in_a_lighter_shingle_and_no_other(self):
        for lay in (inside, outside):
            pieces = slopes(lay(mix_on("east", ridge="z")))
            new = [plan for material, plan, _, _ in pieces if material == "weathered_shingle"]
            self.assertEqual({row[0] for row in pieces}, {"shingle", "weathered_shingle", mended_roof.JOINT_MATERIAL})
            self.assertGreater(min(point[0] for plan in new for point in plan), 0.0)
            a, b, near, far = mended_roof.SECTION
            self.assertAlmostEqual(self.area(pieces, "weathered_shingle", mended_roof.JOINT_MATERIAL) / self.area(pieces), (b - a) * (far - near) / 2, places=3)

    def test_a_section_on_a_side_no_slope_falls_to_is_refused(self):
        with self.assertRaisesRegex(ValueError, "north"):
            inside(mix_on("north", ridge="z"))

    def test_the_eaves_and_the_ridge_stay_in_the_main_covering(self):
        made = inside(mix("tile", "plank"))
        pieces = slopes(made)
        for axis in (0, 1):
            edge = max(abs(point[axis]) for _, plan, _, _ in pieces for point in plan)
            self.assertLess(max(abs(point[axis]) for material, plan, _, _ in pieces if material == "plank" for point in plan), edge - 0.3)
        self.assertEqual([row for row in made.roof if row["part"] == "ridge"], [row for row in inside(form(roof_cover="tile")).roof if row["part"] == "ridge"])

    def test_a_mended_roof_may_be_holed_and_keeps_its_holes_open(self):
        plain, mended = (slopes(inside(said)) for said in (form(state="broken", roof_broken="holed1"), mix("shingle", "brick", state="broken", roof_broken="holed1")))
        self.assertAlmostEqual(self.area(plain), self.area(mended), places=2)
        self.assertGreater(self.area(mended, "red_brick"), 1.0)


class Chimneys(unittest.TestCase):
    FLUES = frozenset(("chimney", "chimney_cap", "chimney_pot", "chimney_foot", "home_chimney"))

    def parts(self, made: whole_plan.Laid) -> tuple[dict, dict, dict]:
        rows = [row for side in made.ground.values() for row in side] + made.roof
        return tuple(next(row for row in rows if row["part"] == part) for part in ("chimney_breast", "cold_stack", "cold_stack_cap"))

    def test_it_stands_against_the_wall_outside_and_rises_past_the_ridge(self):
        for lay, body in ((inside, INSIDE), (outside, LAND)):
            for side, (axis, sign, _) in SIDES.items():
                if side == "east":
                    continue
                made = lay(form(chimney=side))
                breast, stack, cap = self.parts(made)
                at = 0 if axis == "x" else 2
                with self.subTest(lay=lay.__name__, side=side):
                    self.assertIn(breast, made.ground[side])
                    near = breast["origin"][at] * sign - breast["size"][2] / 2
                    self.assertTrue(body.line(side) - 0.1 < near < body.line(side))
                    self.assertLess(breast["origin"][1] - breast["size"][1] / 2, -1.0)
                    self.assertAlmostEqual(breast["origin"][1] + breast["size"][1] / 2, stack["origin"][1] - stack["size"][1] / 2, places=3)
                    self.assertAlmostEqual(stack["origin"][1] + stack["size"][1] / 2, cap["origin"][1] - cap["size"][1] / 2, places=3)
                    ridge = max(row["origin"][1] + row["size"][1] / 2 for row in made.roof if row["part"] == "ridge")
                    self.assertGreater(stack["origin"][1] + stack["size"][1] / 2, ridge)
                    self.assertLess(breast["origin"][1] + breast["size"][1] / 2, min(row["origin"][1] - row["size"][1] / 2 for row in made.roof if row["part"] == "roof_plane"))
                    self.assertEqual((stack["layer"], stack["role"]), ("roof", "cutaway"))

    def test_lead_lies_round_the_stack_on_every_slope_it_meets(self):
        for lay in (inside, outside):
            for more in ({}, {"ridge": "x"}, {"roof_ends": "hip"}):
                made = lay(form(chimney="north", **more))
                _, stack, _ = self.parts(made)
                lead = [row for row in made.roof if row["part"] == "flashing"]
                with self.subTest(lay=lay.__name__, more=more):
                    self.assertTrue(lead)
                    near = [[(point[0] + row["origin"][0], point[2] + row["origin"][2]) for point in row["points"]] for row in lead]
                    west, east = (stack["origin"][0] + sign * stack["size"][0] / 2 for sign in (-1, 1))
                    self.assertTrue(any(max(x for x, _ in points) <= west + 1e-3 for points in near))
                    self.assertTrue(any(min(x for x, _ in points) >= east - 1e-3 for points in near))
                    self.assertTrue(any(min(z for _, z in points) >= stack["origin"][2] + stack["size"][2] / 2 - 1e-3 for points in near))
                    self.assertLess(max(row["origin"][1] + row["size"][1] / 2 for row in lead), stack["origin"][1] + stack["size"][1] / 2)

    def test_it_brings_no_hearth_flue_or_fire(self):
        made = inside(form(chimney="north"))
        rows = [row for side in made.ground.values() for row in side] + made.roof
        self.assertFalse(self.FLUES & {row["part"] for row in rows})
        self.assertEqual([row["part"] for row in inside(form(hearth="north")).roof if row["part"] in whole_plan.STACKS], ["chimney"])

    def test_the_house_is_otherwise_the_same(self):
        plain, built = (inside(form(windows=windows({"west": 1}), **more)) for more in ({}, {"chimney": "north"}))
        own = {"chimney_breast", "cold_stack", "cold_stack_cap", "flashing"}
        self.assertEqual(plain.ground, {side: [row for row in rows if row["part"] not in own] for side, rows in built.ground.items()})
        self.assertEqual(plain.roof, [row for row in built.roof if row["part"] not in own])

    def test_a_wall_that_cannot_hold_it_is_refused(self):
        with self.assertRaisesRegex(NoPlan, "chimney is 'east': a doorway"):
            inside(form(chimney="east"))
        with self.assertRaisesRegex(NoPlan, "chimney is 'north': a doorway"):
            whole_plan.laid(ROOM, form(chimney="north", windows=windows({})), INSIDE, "east", [DOOR], [DOOR._replace(side="north")], 3.4, INSIDE_WINDOW)
        with self.assertRaisesRegex(NoPlan, f"{ROOM}: chimney.*next room"):
            whole_plan.asked_for(ROOM, form(chimney="west"), ("west",))

    def test_a_stated_window_in_its_place_is_refused_and_one_beside_it_stands(self):
        beside = form(chimney="west", windows=windows({"west": 2}))
        self.assertEqual(len(panes(inside(beside))["west"]), 2)
        whole = INSIDE._replace(west=8.46, east=8.46, north=8.46, south=8.46)
        big = {name: value for name, value in form(chimney="west", windows=windows({"west": 1})).items() if name != "size"}
        with self.assertRaisesRegex(NoPlan, r"chimney is 'west': a stated window.*0\.00 m from its middle.*1\.60 m"):
            whole_plan.laid(ROOM, big, whole, "east", [DOOR], [], 4.0, INSIDE_WINDOW)

    def test_the_rule_leaves_its_wall_without_windows(self):
        self.assertEqual([whole_plan.windows_on(form(chimney="west"), side, "east", ()) for side in ("west", "north")], [0, 1])


if __name__ == "__main__":
    unittest.main()
