"""FIX.491: one owner per bridge. The deck is the only drawer of a bridge; a bridge model is one of the deck's looks, named
by the bridge catalogue (data/props/bridges.json, a room's `model`; BridgeModel, PropLooks.bridge_model()), never a prop
of its own beside the deck. The Last Bridge (5549) and Durin's Bridge (34275) were drawn twice: the generic deck and a
model stood by a hand line on the room under the bridge or the bridge room itself.

  - every catalogue `model` names an installed piece (data/props/imported_pieces.json) of a straight deck (role span);
  - no prop kind of the rules (data/props/rules.json) stands a bridge model: a piece the catalogue names, or any
    imported piece named a bridge (the rope deck's model is the deck's own look already);
  - no hand line of any overlay names such a kind or piece, so no room's bridge (its own or the one over it) is drawn by a
    model and the generic deck both: the count of such rooms is 0.
  - no room lists two decks (a bridge, a drawbridge, a crossing of bridges) across the overlays' readings and hand lists (FEAT.120,
    the Great Causeway): the count is 0; whatever a map lists, MapProps draws one deck a room (DeckShape.one_deck()).

    python3 -m unittest tests.test_bridge_one_owner
"""
import glob
import json
import os
import re
import unittest
from types import SimpleNamespace
from unittest import mock

from bake.room_rules.room_facts import presentation
from bake.ways import deck_ends, ground_anchor, ground_passage, way_lean

ROOT = os.path.join(os.path.dirname(__file__), "..")
BRIDGE = re.compile(r"\bbridge\b", re.I)
# The rope deck's model, which RopeBridgeModel stands as the built rope deck's look (MapProps.place()).
DECK_LOOKS = {"single_rope_bridge_long"}
RULES_FIXTURE = "tests/fixtures/parity/way_rules.json"


def load(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return json.load(handle)


def pieces_of(node):
    """Every piece a rule kind names (`piece`, `any`, `built` is a procedural shape and not a piece)."""
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "piece" and isinstance(value, str):
                yield value
            elif key == "any" and isinstance(value, list):
                yield from (v for v in value if isinstance(v, str))
            else:
                yield from pieces_of(value)
    elif isinstance(node, list):
        for value in node:
            yield from pieces_of(value)


## A deck's kind (DeckShape.DECKS), its look and side after it.
DECK = re.compile(r"^(?:bridge|bridge_cross|drawbridge)(?=$|[:@])")


def room_entries(node):
    """(room key, the props it adds or a hand lists) of every room entry in an overlay."""
    if isinstance(node, dict):
        for key, value in node.items():
            if isinstance(value, dict):
                props = [p for p in value.get("add", []) if isinstance(p, str)]
                props += [str(i.get("prop", "")) for i in value.get("hand", []) if isinstance(i, dict)]
                if props:
                    yield key, props
            if isinstance(value, (dict, list)):
                yield from room_entries(value)
    elif isinstance(node, list):
        for value in node:
            yield from room_entries(value)


def hand_items(node):
    """(room key, item) of every `hand` list in an overlay."""
    if isinstance(node, dict):
        for key, value in node.items():
            if isinstance(value, dict) and isinstance(value.get("hand"), list):
                for item in value["hand"]:
                    if isinstance(item, dict):
                        yield key, item
            if isinstance(value, (dict, list)):
                yield from hand_items(value)
    elif isinstance(node, list):
        for value in node:
            yield from hand_items(value)


CORNER_MODELS = {"ks2_dwarven_causeway_corner", "dwarven_causeway_bend", "dwarven_causeway_tee"}


class BridgeOneOwnerTest(unittest.TestCase):
    def setUp(self):
        self.catalogue = load("data/props/bridges.json")["rooms"]
        self.imported = load("data/props/imported_pieces.json")["pieces"]
        rules = load("data/props/rules.json")
        self.kinds = rules.get("kinds", rules)
        named = {str(room["model"]) for room in self.catalogue.values() if room.get("model")}
        self.models = named | {piece for piece in self.imported
                               if piece not in DECK_LOOKS and BRIDGE.search(piece.replace("_", " "))}
        self.model_kinds = {kind for kind, spec in self.kinds.items() if isinstance(spec, dict)
                            and set(pieces_of(spec)) & self.models}

    def test_catalogue_models_are_installed_straight_decks(self):
        bad = ["%s (%s): %s" % (key, room.get("name"), room["model"]) for key, room in self.catalogue.items()
               if room.get("model") and (room["model"] not in self.imported
                or room.get("role") != ("junction" if room["model"] in CORNER_MODELS else "span"))]
        self.assertEqual(bad, [], "a catalogue model names no installed piece, or a deck that is not a straight span (a corner piece: a junction)")

    def test_model_fit_is_a_slight_fit_with_its_reason(self):
        # MAPEDIT.1147: a room's model may be fitted to its crossing (BridgeCatalogue.FIT_SCALE, FIT_YAW): a uniform scale near its
        # installed size and a small turn off the crossing, never a corner piece's, always with the reason (`model_fit`).
        bad = []
        for key, room in self.catalogue.items():
            fitted = [name for name in ("model_scale", "model_yaw") if name in room]
            if not fitted:
                continue
            scale, yaw = float(room.get("model_scale", 1.0)), float(room.get("model_yaw", 0.0))
            if not room.get("model") or room["model"] in CORNER_MODELS or not str(room.get("model_fit", "")).strip() \
                    or not 0.5 <= scale <= 1.5 or abs(yaw) > 30.0:
                bad.append("%s (%s): %s" % (key, room.get("name"), {name: room[name] for name in fitted}))
        self.assertEqual(bad, [], "a model's fit is a scale 0.5-1.5 and a turn of 30 degrees at most, on a straight model, with its reason")

    def test_no_rule_kind_stands_a_bridge_model(self):
        self.assertEqual(sorted(self.model_kinds), [],
                         "a bridge model is the deck's look (bridges.json `model`), never a prop kind of its own")

    def test_no_hand_line_stands_a_bridge_model(self):
        both = []
        for path in sorted(glob.glob(os.path.join(ROOT, "data/overlays/*.json"))):
            for key, item in hand_items(load(os.path.relpath(path, ROOT))):
                prop = str(item.get("prop", "")).split(":")[0].split("@")[0]
                if prop in self.model_kinds or prop in self.models:
                    both.append("%s %s: %s" % (os.path.basename(path), key, prop))
        self.assertEqual(both, [], "rooms whose bridge a model and the generic deck both draw: %d" % len(both))


    def test_no_room_lists_two_decks(self):
        listed = {}
        for path in sorted(glob.glob(os.path.join(ROOT, "data/overlays/*.json"))):
            for key, entry in room_entries(load(os.path.relpath(path, ROOT))):
                for prop in entry:
                    if DECK.match(prop):
                        listed.setdefault(key, []).append("%s %s" % (os.path.basename(path), prop))
        two = ["%s: %s" % (key, ", ".join(props)) for key, props in sorted(listed.items()) if len(props) > 1]
        self.assertEqual(two, [], "rooms listing two decks: %d" % len(two))


class Catalogue:
    def __init__(self, rooms):
        self.rooms = rooms

    def field(self, rid, name, fallback=""):
        return self.rooms.get(rid, {}).get(name, fallback)

    def exits_of(self, rid):
        return {d: {"to": t} for d, t in self.rooms.get(rid, {}).get("exits", {}).items()}

    def entry_targets(self, entry):
        return [entry["to"]] if entry.get("to") else []

    def targets(self, rid, direction):
        found = self.rooms.get(rid, {}).get("exits", {}).get(direction)
        return [found] if found else []


class Laid:
    def __init__(self, under):
        self.under = under

    def under_bridge(self, rid):
        return str(self.under[rid][0]) if rid in self.under else ""


def world_of(rooms):
    return SimpleNamespace(catalogue=Catalogue(rooms), overlay=object(), sky=SimpleNamespace(indoor=lambda rid: bool(rooms[rid].get("indoor"))),
                           resolve=lambda rid: {"waterfront": rooms[rid].get("waterfront", {})},
                           floors=SimpleNamespace(water_terrain=lambda rid: rooms[rid].get("terrain", "")))


def height_of(spec):
    kind, args = spec["kind"], spec["args"]
    if kind == "flat":
        return lambda x, z: args[0]
    if kind == "linear":
        return lambda x, z: args[0] + args[1] * x + args[2] * z
    if kind == "step_x":
        return lambda x, z: args[2] if x >= args[0] else args[1]
    if kind == "step_z":
        return lambda x, z: args[2] if z >= args[0] else args[1]
    if kind == "kink":
        return lambda x, z: args[2] + args[1] * (x - args[0]) if x < args[0] else args[2]
    if kind == "ramp_x":
        return lambda x, z: args[2] if x <= args[0] else args[3] if x >= args[1] else args[2] + (args[3] - args[2]) * (x - args[0]) / (args[1] - args[0])
    raise ValueError(kind)


class DeckLand:
    def __init__(self, case):
        self.rooms = {}
        self.case = case
        self.height = height_of(case["height"])

    def rect_of(self, rid):
        return tuple(self.case["rects"][rid])

    def under_bridge(self, rid):
        return self.case["deck"] if self.case["spans"] and rid == self.case["under"] else ""

    def stand_height(self, rid):
        return self.case["stand"][rid]

    def land_holds(self, rid):
        return self.case["held"]

    def at(self, x, z):
        return self.height(x, z)

    def reach_level(self, rid):
        return float("nan") if self.case["level"] is None else self.case["level"]


def ladder_of(case):
    world = world_of({case["under"]: {"terrain": "WATER" if case["water"] else "FIELD"}})
    found = deck_ends.deck_ladder(DeckLand(case), world, case["deck"], case["under"], case["side"], case["aside"])
    return {key: list(value) if isinstance(value, tuple) else value for key, value in found.items()}


def support_of(case):
    land = DeckLand(dict(case, spans=True, held=True, height={"kind": "flat", "args": [0.0]}, deck="", under=""))
    return json.loads(json.dumps(ground_anchor.ground_support(land, case["rid"], case["way"])))


def the_side_passage_question_is_left_out(rid, direction, anchor):
    return ""


def lean_of(case):
    result = json.loads(json.dumps(case["result"]))
    far = case["far"]
    stub = case.get("stub", {})
    modelled = case.get("modelled", [])
    refit = stub.get("refit")

    def plate_fitted(rid, anchor):
        return dict(anchor, **refit) if refit else anchor

    ctx = SimpleNamespace(laid=SimpleNamespace(rooms={}, frame_of=lambda rid: "", cell_of=lambda rid: (0, 0, 0)),
                          w=world_of({"a": {}}), land=None, shell=set(), far=lambda rid, direction: far.get(direction, ""),
                          way_up_of=lambda rid, other: json.loads(json.dumps(case["column"])), depths=lambda rid: [0.5] * 4, frame=lambda rid: way_lean.rs.UNIT,
                          modelled=lambda rid, direction: direction in modelled, hand_stairwell=lambda rid, direction: False, plate_fitted=plate_fitted,
                          in_passage=the_side_passage_question_is_left_out, on_doorway=lambda rid, direction, anchor: "")
    with mock.patch.object(way_lean, "face_sides", return_value=stub.get("faces", [False] * 4)), \
            mock.patch.object(presentation, "stands_aloft", return_value=bool(stub.get("aloft", False))):
        way_lean.lean(ctx, "a", result, {}, [False] * 4)
    return json.loads(json.dumps(result))


def agree(got, want):
    if isinstance(want, dict):
        return isinstance(got, dict) and set(got) == set(want) and all(agree(got[key], want[key]) for key in want)
    if isinstance(want, (list, tuple)):
        return isinstance(got, (list, tuple)) and len(got) == len(want) and all(agree(a, b) for a, b in zip(got, want, strict=True))
    if isinstance(want, (int, float)) and not isinstance(want, bool):
        return isinstance(got, (int, float)) and abs(float(got) - float(want)) < 1e-3
    return got == want


class WayRulesParity(unittest.TestCase):
    """The found tool's way rules (WayRules, tools/found_gd/ways/way_rules.gd) answer what the bake answers: the same file is read by
    tests/way_rules_smoke.gd. The bake owns the answer (ADR 0408)."""

    @classmethod
    def setUpClass(cls):
        cls.cases = load(RULES_FIXTURE)

    def test_the_deck_of_a_pair(self):
        for case in self.cases["decks"]:
            with self.subTest(case["name"]):
                world = world_of(case["rooms"])
                laid = Laid(case["under"])
                self.assertEqual(deck_ends.deck_of(world, laid, case["rid"], case["far"], case["direction"]), case["deck"])
                self.assertEqual(deck_ends.bridged(laid, case["rid"], case["far"]), case["bridged"])

    def test_the_fixture_holds_a_bridge_a_waterfront_deck_and_pairs_without_one(self):
        decks = {case["name"]: case for case in self.cases["decks"]}
        self.assertTrue(any(case["bridged"] for case in decks.values()))
        self.assertTrue(any(case["deck"] and not case["bridged"] for case in decks.values()))
        self.assertTrue(any(not case["deck"] for case in decks.values()))

    def test_a_side_passage_climbs_through_a_piece(self):
        self.assertEqual(sorted(case["through"] for case in self.cases["climbs"]), [False, False, True])
        for case in self.cases["climbs"]:
            with self.subTest(case["name"]):
                way = {key: tuple(value) for key, value in case["way"].items()}
                self.assertEqual(ground_passage.climbs_through(way, tuple(case["box"]), case["floor"], case["radius"]),
                                 case["through"])

    def test_the_side_a_waterfront_deck_runs_out_to(self):
        for case in self.cases["run_out"]:
            with self.subTest(case["name"]):
                world = world_of({"d": {"waterfront": {"kind": "pier", "water_sides": case["water_sides"]}}})
                point = tuple(case["point"]) if case["point"] else None
                self.assertEqual(deck_ends.run_out(world, "d", point), case["side"])

    def test_a_climb_with_nothing_to_lean_on_stands_free(self):
        for case in self.cases["stand_free"]:
            with self.subTest(case["name"]):
                self.assertEqual(way_lean.stand_free(case["anchor"]), case["free"])
                self.assertNotIn("climbed", case["free"])
                self.assertEqual(case["free"]["way"], case["anchor"]["way"])

    def test_the_ladder_of_a_deck(self):
        for case in self.cases["ladders"]:
            with self.subTest(case["name"]):
                self.assertTrue(agree(ladder_of(case), case["ladder"]), (ladder_of(case), case["ladder"]))

    def test_the_fixture_holds_every_way_a_deck_ladder_ends(self):
        found = {case["name"]: case["ladder"] for case in self.cases["ladders"]}
        ladders = [ladder for ladder in found.values() if ladder]
        self.assertTrue(any(not ladder["pier"] and not ladder.get("base") for ladder in ladders), "a ladder to a bank")
        self.assertTrue(any(ladder["pier"] and not ladder.get("base") for ladder in ladders), "a ladder to the water")
        self.assertTrue(any("base" in ladder for ladder in ladders), "a ladder with a base")
        self.assertTrue(any(not ladder for ladder in found.values()), "a deck with no ladder")
        spanning = [case for case in self.cases["ladders"] if case["spans"] and case["ladder"]]
        ended = [case for case in self.cases["ladders"] if not case["spans"] and case["ladder"]]
        self.assertTrue(spanning and ended, "a bridge's ladder and a pier's end ladder")

    def test_a_bank_past_a_high_bank_or_a_steep_one_is_the_one_taken(self):
        found = {case["name"]: case for case in self.cases["ladders"]}
        near = found["a bank past a high bank is the low one"]["ladder"]["head"][0]
        high = found["a high bank is the lowest of the banks"]["ladder"]["head"][0]
        steep = found["a steep bank is passed for a gentle one"]["ladder"]["head"][0]
        self.assertGreater(near, 4.0)
        self.assertGreater(high, near)
        self.assertGreater(steep, 2.0)

    def test_the_way_a_climb_is_held(self):
        for case in self.cases["lean"]:
            with self.subTest(case["name"]):
                self.assertTrue(agree(lean_of(case), case["after"]), (lean_of(case), case["after"]))

    def test_the_support_line_of_a_deck_ladder_ends_at_its_base_else_its_foot(self):
        for case in self.cases["supports"]:
            with self.subTest(case["name"]):
                self.assertTrue(agree(support_of(case), case["support"]), (support_of(case), case["support"]))
        based = [case for case in self.cases["supports"] if "base" in case["way"]["deck_ladder"]]
        footed = [case for case in self.cases["supports"] if "base" not in case["way"]["deck_ladder"]]
        self.assertTrue(based and footed, "a ladder with a base and one without")
        for case in based:
            self.assertAlmostEqual(case["support"]["line"][1][2], case["way"]["deck_ladder"]["base"][1], delta=0.011)
        for case in footed:
            self.assertAlmostEqual(case["support"]["line"][1][2], case["way"]["deck_ladder"]["foot"][1], delta=0.011)

    def test_a_pier_spot_is_taken_before_a_high_bank(self):
        found = {case["name"]: case["ladder"] for case in self.cases["ladders"]}
        self.assertTrue(found["a pier spot is taken before a high bank"]["pier"])

    def test_the_fixture_holds_a_hung_a_shared_a_swapped_and_a_free_climb(self):
        after = {case["name"]: case["after"] for case in self.cases["lean"]}
        kinds = {anchor.get("support", {}).get("kind", "") for result in after.values() for anchor in result.values()}
        self.assertTrue({"hang", "none", "hand", "model", "face", "tree"} <= kinds)
        self.assertTrue(any(anchor.get("support", {}).get("column") for result in after.values() for anchor in result.values()))
        self.assertTrue(any("climbed" in anchor for result in after.values() for anchor in result.values()))


if __name__ == "__main__":
    unittest.main()
