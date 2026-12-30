"""Rules of the Rivendell town (MAPEDIT.1527, 2026-12-24), read from the shipped hand layer data/overlays/layout_hand.json:

  a bridge deck is not much longer than the water under it;
  an ordinary way between a hand-placed room and any other room of one town frame meets in place and in height (side by
  side on one storey, one storey apart one over the other, or where their floors meet on the hillside the town states),
  held to the ceiling of tests/rivendell_ways_ratchet.json, which only falls.

    python3 -m unittest tests.test_rivendell_town_rules
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared.grid import CELL_UNITS  # noqa: E402
from bake.ways.ground_plan import OPEN_STEP  # noqa: E402
from tools import hand_exits_meet as meet  # noqa: E402

TOWN_FRAMES = ("space:rivendell-2", "space:the-path-over-the-bruinen")
DECK_OVER_WATER = 1.5
RATCHET = os.path.join(ROOT, "tests", "rivendell_ways_ratchet.json")
BRIDGES = os.path.join(ROOT, "data", "props", "bridges.json")


def town_spots(rooms, layer, members, with_cells=False):
    lines = layer.get("rooms", {})
    found = {}
    for room in rooms.values():
        here = meet.spot(room, lines.get(room.key), members)
        if here is None or len(here.frames) != 1 or next(iter(here.frames)) not in TOWN_FRAMES:
            continue
        if here.held is not None:
            found[room.id] = (next(iter(here.frames)), here.held)
        elif with_cells and here.moved is not None:
            found[room.id] = (next(iter(here.frames)), here.moved)
    return found


def ordinary_gaps(rooms, layer, members):
    """Every exit, level or up and down, between a hand-placed room of a town frame and any other room of the same frame
    (one with no line stands on its map cell) whose two places do not meet: side by side on one storey, or one storey apart
    one over the other."""
    spots = town_spots(rooms, layer, members, True)
    held = set(town_spots(rooms, layer, members))
    hills = meet.hills_of(layer, rooms)
    found = set()
    for room in rooms.values():
        if room.id not in spots:
            continue
        for direction, targets in room.exits:
            if direction not in meet.LEVEL and direction not in meet.VERTICAL:
                continue
            for target in targets:
                if target not in spots or spots[target][0] != spots[room.id][0]:
                    continue
                if room.id not in held and target not in held:
                    continue
                if not meet.drawn_meet(room.id, target, frozenset({spots[room.id][0]}), spots[room.id][1], spots[target][1], direction, hills):
                    found.add(meet.pair(room, rooms[target], direction))
    return sorted(found, key=lambda item: (int(item[0]), int(item[1]), item[2]))


def named(gap):
    return "%s %s %s" % (gap[0], gap[2], gap[1])


def deck_over_water(rooms, layer, members, bridges, not_decks):
    spots = town_spots(rooms, layer, members)
    by_key = {room.key: room.id for room in rooms.values()}
    spans = [by_key[key] for key, row in bridges.items() if row.get("role") == "span" and key in by_key]
    unders = [by_key[key] for key, row in not_decks.items() if row.get("why") == "under" and key in by_key]
    found = []
    for span in spans:
        if span not in spots:
            continue
        frame, deck = spots[span]
        along_x = deck.w >= deck.h
        water = 0.0
        for under in unders:
            if under in spots and spots[under][0] == frame:
                wet = spots[under][1]
                if abs(wet.storey - deck.storey) <= 0.5 and meet.overlap(deck.west(), deck.east(), wet.west(), wet.east()) > 0 \
                        and meet.overlap(deck.south(), deck.north(), wet.south(), wet.north()) > 0:
                    water += wet.w if along_x else wet.h
        length = deck.w if along_x else deck.h
        if water and length > DECK_OVER_WATER * water + 1e-6:
            found.append((span, length, water))
    return found


def box_room(id, key, x, y, **exits):
    return meet.Room(str(id), key, x, y, 0, tuple((direction, (str(to),)) for direction, to in exits.items()))


def line(at, size, frame="space:rivendell-2"):
    return {"local": {"at": list(at), "space": frame, "origin": "hand"}, "size": {"cells": list(size)}}


class MadeTown(unittest.TestCase):
    def test_a_long_deck_over_a_short_water_is_found(self):
        rooms = {"1": box_room(1, "mm:1", 0, 0), "2": box_room(2, "mm:2", 0, 1)}
        bridges, not_decks = {"mm:1": {"role": "span"}}, {"mm:2": {"why": "under"}}
        members = {}
        layer = {"rooms": {"mm:1": line([0, 0, -2], [1, 4]), "mm:2": line([0, -1.5, -2], [1, 1])}}
        self.assertEqual(deck_over_water(rooms, layer, members, bridges, not_decks), [("1", 4.0, 1.0)])
        layer["rooms"]["mm:1"] = line([0, 0, -2], [1, 1])
        layer["rooms"]["mm:2"] = line([0, 0, -2], [1, 1])
        self.assertEqual(deck_over_water(rooms, layer, members, bridges, not_decks), [])

    def test_a_way_across_a_gap_or_a_storey_is_found(self):
        rooms = {"1": box_room(1, "mm:1", 0, 0, east=2), "2": box_room(2, "mm:2", 1, 0, west=1)}
        layer = {"rooms": {"mm:1": line([0, 0, -2], [1, 1]), "mm:2": line([1, 0, -2], [1, 1])}}
        self.assertEqual(ordinary_gaps(rooms, layer, {}), [])
        layer["rooms"]["mm:2"] = line([2, 0, -2], [1, 1])
        self.assertEqual(ordinary_gaps(rooms, layer, {}), [("1", "2", "east")])
        layer["rooms"]["mm:2"] = line([1, 0, -1], [1, 1])
        self.assertEqual(ordinary_gaps(rooms, layer, {}), [("1", "2", "east")])


class ShippedTown(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms = meet.map_rooms()
        cls.layer = meet.load_layer()
        cls.members = meet.space_members()

    def test_a_bridge_deck_is_not_much_longer_than_its_water(self):
        with open(BRIDGES) as handle:
            table = json.load(handle)
        self.assertEqual(deck_over_water(self.rooms, self.layer, self.members, table["rooms"], table["not_decks"]), [])

    def test_southern_trails_descend_without_a_step_to_the_flat_bridge_landing(self):
        hill = meet.hills_of(self.layer, self.rooms)["space:rivendell-2"]
        spots = town_spots(self.rooms, self.layer, self.members)
        for upper, lower in (("7996", "7995"), ("7995", "7997"), ("17786", "7993"), ("7994", "7998")):
            with self.subTest(upper=upper, lower=lower):
                a, b = spots[upper][1], spots[lower][1]
                self.assertEqual(a.north(), b.south())
                self.assertEqual(a.x, b.x)
                seam = hill.floor(upper, a.x, a.north())
                self.assertAlmostEqual(seam, hill.floor(lower, b.x, b.south()))
                drop = hill.floor(upper, a.x, a.y) - hill.floor(lower, b.x, b.y)
                grade = drop / ((b.y - a.y) * 16.0)
                self.assertGreater(grade, 0.175)
                self.assertLessEqual(grade, 0.5)
                self.assertGreater(hill.floor(upper, a.x, a.y), seam)
                self.assertGreater(seam, hill.floor(lower, b.x, b.y))
        bank = spots["7998"][1]
        for y in (bank.y, bank.north()):
            self.assertAlmostEqual(hill.floor("7998", bank.x, y), 0.0)

    def test_western_pine_trails_climb_at_the_crossing(self):
        hill = meet.hills_of(self.layer, self.rooms)["space:rivendell-2"]
        spots = town_spots(self.rooms, self.layer, self.members)
        for lower, upper in (("8002", "7999"), ("8044", "8003")):
            with self.subTest(lower=lower, upper=upper):
                a, b = spots[lower][1], spots[upper][1]
                self.assertEqual(a.west(), b.east())
                x, y = meet.line_between(a, b, "west")
                seam = hill.floor(lower, x, y)
                self.assertAlmostEqual(seam, hill.floor(upper, x, y))
                foot = hill.floor(lower, x + OPEN_STEP / CELL_UNITS, y)
                head = hill.floor(upper, x - OPEN_STEP / CELL_UNITS, y)
                self.assertLessEqual(foot, seam)
                self.assertGreater(head, seam)
                if lower == "8044":
                    self.assertLess(foot, seam, "Root steps must climb on the approach too")

    def test_ordinary_ways_of_the_town_meet_in_place_and_height(self):
        with open(RATCHET) as handle:
            ceiling = json.load(handle)
        gaps = [named(gap) for gap in ordinary_gaps(self.rooms, self.layer, self.members)]
        unseen = ceiling["not_seen_by_the_test"]
        self.assertLessEqual(len(gaps) + len(unseen), ceiling["gaps"], "ordinary ways of Rivendell that do not meet: %s" % gaps)
        self.assertEqual([gap for gap in gaps if gap not in ceiling["pairs"]], [], "a way not named in the ratchet")


if __name__ == "__main__":
    unittest.main()
