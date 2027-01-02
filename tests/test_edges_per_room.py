import copy
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import edges_per_room as tool  # noqa: E402
from bake.edges import edge_pieces
from bake.room_rules import wall_kits  # noqa: E402
from bake.edges import per_room, queued, records, transform_edges  # noqa: E402
from bake.shared import code_ran, piece_runner, pool_size, store  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod, reads  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402
from bake.room_rules.room_facts.catalogue import OFFSETS, OPPOSITE, SIDES  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402
from tests import way_kinds  # noqa: E402

CAVE = "cave"
LONG = 30
FAR = 6


def street(length=LONG, wide=2):
    spec = {}
    for x in range(length):
        for y in range(wide):
            spec[str(1 + x * wide + y)] = {"cell": (x, y, 0), "terrain": "FIELD", "words": "", "name": "", "ways": {}, "doors": {}, "hand": {}, "people": ""}
    linked(spec)
    return spec


def linked(spec, only=None):
    at = {tuple(room["cell"]): rid for rid, room in spec.items()}
    for rid, room in spec.items():
        x, y, z = room["cell"]
        for side, (dx, dy, _dz) in enumerate(OFFSETS):
            other = at.get((x + dx, y + dy, z))
            if other and only in (None, rid, other):
                room["ways"][SIDES[side]] = other
    return spec


def town(length=LONG):
    spec = street(length)
    for rid, room in spec.items():
        x, y, _z = room["cell"]
        if y == 1 and x % 3 == 0:
            room.update(terrain="INDOORS", name="A Stone Hall", words="The hall is built of dressed stone.", people="dwarven" if x % 6 == 0 else "mannish")
            room["doors"]["south"] = "door"
            for direction in ("west", "east"):
                other = room["ways"].pop(direction, "")
                if other:
                    spec[other]["ways"].pop(OPPOSITE[direction], None)
        if y == 0 and x % 5 == 2:
            room.update(terrain="CITY", name="A Paved Lane")
        if y == 1 and x % 7 == 5:
            room.update(terrain="WATER", name="A Pond", words="A still pond lies here.")
    return spec


def inputs_of(spec, frames=None):
    at = {tuple(room["cell"]): rid for rid, room in spec.items()}
    rooms, pieces, people, hand = {}, {}, {}, {}
    for rid, room in spec.items():
        x, y, z = room["cell"]
        exits = {}
        for direction, to in room["ways"].items():
            door = room["doors"].get(direction, "")
            exits[direction] = {"outgoing": [to] if to else [], "flags": ["EXIT", "DOOR"] if door else ["EXIT"],
                                "door_flags": list(room.get("door_flags", {}).get(direction, ())), "door_name": door}
        rooms[rid] = {"room_id": rid, "server_id": "", "name": room["name"], "fields": {"terrain": [room["terrain"]], "description": [room["words"]]},
                      "exits": exits, "coord": (x, y, z), "key": "mm:" + rid}
        frame = (frames or {}).get(rid, WORLD)
        beside = [[at[(x + dx, y + dy, z)]] if (x + dx, y + dy, z) in at else [] for dx, dy, _dz in OFFSETS]
        pieces[rid] = {"frame": frame, "space": frame, "cell": [x, y, z], "centre": [x, y], "size": [1.0, 1.0], "beside": beside,
                       "edge_rooms": [[list(rooms)] for rooms in beside], "ways": way_kinds.of_exits(exits)}
        if room["people"]:
            people[rid] = [room["people"], "room"]
        if room["hand"]:
            hand[rid] = room["hand"]
    data = overlay_mod.empty()
    data["rooms"] = hand
    spaces = {frame: {"space": frame, "display": "instance", "has_display": True, "icon": "", "family": "enclosed",
                      "members": sorted(rid for rid, held in (frames or {}).items() if held == frame), "front": "", "claimed": [], "has_claimed": False,
                      "front_way": {"room": "", "to": "", "dir": ""}, "footprints": []} for frame in set((frames or {}).values())}
    return tool.Inputs(rooms, data, {}, people, pieces, spaces)


def room(cell, terrain="FIELD", **more):
    return dict({"cell": cell, "terrain": terrain, "words": "", "name": "", "ways": {}, "doors": {}, "hand": {}, "people": ""}, **more)


def edited(spec, change):
    after = copy.deepcopy(spec)
    change(after)
    return after


def steps_between(spec, one, other):
    a, b = spec[one]["cell"], spec[other]["cell"]
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]))


def readers(base, key):
    return {reader[len("mm:"):] for (kind, reader), read in base.pieces.items()
            if kind == per_room.READS and not reader.startswith((per_room.FRAME_READS, per_room.RECORD_READS)) and key in read}


def on_room(run, rid):
    return {edge for kind, edge in run.pieces if kind == "edge" and "mm:" + rid in per_room.rooms_of_edge(edge)}


def read_by(base, edge):
    return base.pieces.get((per_room.READS, per_room.RECORD_READS + edge))


def record_readers(base, token):
    return {key[len(per_room.RECORD_READS):] for (kind, key), read in base.pieces.items()
            if kind == per_room.READS and key.startswith(per_room.RECORD_READS) and token in read}


def setUpModule():
    small = mock.patch.object(per_room.plots, "every_look_worn")
    small.start()
    unittest.addModuleCleanup(small.stop)


class AnEdit(unittest.TestCase):
    def runs(self, spec, change, frames=None, frames_after=None, shape=lambda inputs: inputs, said=None):
        before = shape(inputs_of(spec, frames))
        after_spec = edited(spec, change)
        after = shape(inputs_of(after_spec, frames if frames_after is None else frames_after))
        base = per_room.run(tool.step_of(before))
        only, whole, step = tool.only_and_whole(base, before, after, said)
        self.assertEqual(tool.differing(only, whole), [])
        self.assertEqual(edge_pieces.text(per_room.table_of(step, only.pieces)), edge_pieces.text(per_room.table_of(step, whole.pieces)))
        self.woken_for_a_reason(base, only, whole)
        return base, only, whole, after_spec

    def woken_for_a_reason(self, base, only, whole):
        still = facts_of(whole)
        self.assertLessEqual(moved_facts(base, whole), said_moved(only), "a fact's value moved and its token did not")
        self.assertFalse([token for token in said_moved(only) - moved_facts(base, whole) if token in still], "a fact whose value stayed was said to have moved")
        rooms = {token for token in only.tokens if (per_room.KEPT, token) in whole.pieces or (per_room.KEPT, token) in base.pieces}
        for edge in only.records:
            read = read_by(base, edge)
            self.assertTrue(read is None or rooms.intersection(per_room.rooms_of_edge(edge)) or only.tokens.intersection(read),
                            "the record %s was decided and read no changed token" % edge)
        for edge in {key for kind, key in whole.pieces if kind == "edge"} - only.records:
            self.assertFalse(rooms.intersection(per_room.rooms_of_edge(edge)), "the record %s has a face on a changed room and slept" % edge)

    def sleeps_far_from(self, spec, only, rooms):
        for rid in spec:
            if all(steps_between(spec, rid, near) > FAR for near in rooms if near in spec):
                self.assertNotIn(rid, only.rooms, "room %s is %d steps or more from the edit and was decided" % (rid, FAR))
        self.assertLess(len(only.rooms), len(spec))
        self.assertLess(len(only.records), only.counts()["records_held"])

    def woken_by_a_token(self, base, only, changed_rooms):
        for rid in only.rooms:
            read = base.pieces.get((per_room.READS, "mm:" + rid))
            self.assertTrue(read is None or rid in changed_rooms or only.tokens.intersection(read), "room %s was decided and read no changed token" % rid)


def pocket():
    spec = {str(1 + x): room((x, 0, 0), "CAVERN" if x in (0, 5) else "CITY", name="A Cave" if x in (0, 5) else "A Sunken Court") for x in range(6)}
    for x in range(8, 20):
        spec[str(1 + x)] = room((x, 0, 0))
    return linked(spec)


def halls(walls):
    return linked({str(1 + x): room((x, 0, 0), "INDOORS", name="A Hall", hand={"materials": {"walls": of}}) for x, of in enumerate(walls)})


def across(base, rid):
    key = "mm:" + rid
    return {other[len("mm:"):] for kind, edge in base.pieces if kind == "edge" and key in per_room.rooms_of_edge(edge) for other in per_room.rooms_of_edge(edge)}


def fact(run, rid, name):
    return run.pieces[(per_room.FACTS, "mm:" + rid)][name]


def facts_of(run):
    return {reads.fact_token(key, name): edge_pieces.text(held[0]) for (kind, key), found in run.pieces.items() if kind == per_room.FACTS
            for name, held in found.items()}


def moved_facts(base, whole):
    before, after = facts_of(base), facts_of(whole)
    return {token for token in before if token in after and before[token] != after[token]}


def said_moved(only):
    return {token for token in only.tokens if token.startswith(per_room.FACT_TOKENS)}


class ADerivedFact(AnEdit):
    def test_a_room_of_a_rock_pocket_edited_wakes_no_reader_of_the_sky_it_left_as_it_was(self):
        spec = pocket()
        base, only, whole, _after = self.runs(spec, lambda s: s["3"].update(words="Moss grows between the flagstones."))
        self.assertEqual(fact(base, "5", "sky")[0], "underground")
        self.assertIn("mm:3", fact(base, "5", "sky")[1], "the pocket's flood from room 5 did not read room 3: the map tests nothing")
        self.assertTrue(record_readers(base, reads.fact_token("mm:5", "look_sky")), "no record reads the sky over room 5: the map tests nothing")
        self.assertEqual(fact(whole, "5", "sky"), fact(base, "5", "sky"))
        self.assertFalse(moved_facts(base, whole))
        self.assertFalse(said_moved(only))
        self.assertEqual(only.records, on_room(whole, "3"))
        self.assertLessEqual(only.rooms, across(base, "3"))
        self.assertNotIn("5", only.rooms)

    def test_a_pocket_opened_to_the_sky_wakes_the_readers_of_the_skies_that_moved(self):
        spec = pocket()
        base, only, whole, _after = self.runs(spec, lambda s: s["6"].update(terrain="FIELD", name="A Meadow"))
        self.assertEqual((fact(base, "2", "sky")[0], fact(whole, "2", "sky")[0]), ("underground", "open"))
        moved = moved_facts(base, whole)
        self.assertIn(reads.fact_token("mm:2", "sky"), moved)
        self.assertLessEqual(moved, said_moved(only))
        still = facts_of(whole)
        self.assertFalse([token for token in said_moved(only) - moved if token in still], "a fact whose value stayed was said to have moved")
        sky_of_2 = record_readers(base, reads.fact_token("mm:2", "look_sky"))
        self.assertTrue(sky_of_2 - on_room(base, "6"), "no record away from room 6 reads the sky over room 2: the map tests nothing")
        for edge in sky_of_2 - on_room(base, "6"):
            self.assertNotIn("mm:6", read_by(base, edge), "%s reads room 6 itself: only the sky should reach it" % edge)
        self.assertEqual(only.records, on_room(whole, "6") | {edge for token in said_moved(only) for edge in record_readers(base, token)})
        self.assertLessEqual(sky_of_2, only.records)
        self.woken_by_a_token(base, only, {"6"})
        self.assertFalse([edge for edge in only.records for x in range(10, 20) if "mm:%d" % (1 + x) in per_room.rooms_of_edge(edge)])

    def test_a_fact_is_decided_again_only_when_something_it_read_changed(self):
        spec = pocket()
        _base, only, _whole, _after = self.runs(spec, lambda s: s["15"].update(words="A lark sings."))
        self.assertFalse([token for token in tool.step_of(inputs_of(spec)).facts.held])
        before = inputs_of(spec)
        base = per_room.run(tool.step_of(before))
        after = inputs_of(edited(spec, lambda s: s["15"].update(words="A lark sings.")))
        step = tool.step_of(after)
        per_room.run(step, base.pieces, tool.changed(before, after))
        self.assertFalse([token for token in step.facts.held if token.startswith(reads.fact_token("3", ""))], "a fact of the pocket was decided again for an edit far from it")
        self.assertLess(only.facts, base.facts)

    def test_a_fact_no_unit_reads_any_more_is_not_kept(self):
        spec = pocket()
        base, only, _whole, _after = self.runs(spec, lambda s: [s.pop(rid) for rid in ("1", "2", "3", "4", "5", "6")] and None)
        self.assertIn((per_room.FACTS, "mm:3"), base.pieces)
        self.assertFalse([key for kind, key in only.pieces if kind == per_room.FACTS and key in ("mm:%d" % n for n in range(1, 7))])

    def votes_on(self, walls, rid, wall):
        spec = halls(walls)
        in_cave = dict.fromkeys(spec, CAVE)
        base, only, whole, _after = self.runs(spec, lambda s: s[rid]["hand"].update(materials={"walls": wall}), in_cave)
        voted = reads.fact_token("mm:1", "wall_vote.worked.0")
        self.assertIn("mm:" + rid, fact(base, "1", "wall_vote.worked.0")[1])
        self.assertTrue(record_readers(base, voted) - on_room(base, rid), "no edge away from room %s reads the vote: the map tests nothing" % rid)
        return base, only, whole, voted

    def test_a_vote_that_tips_its_group_wakes_every_edge_that_wears_it(self):
        base, only, whole, voted = self.votes_on(["rough_stone"] * 5 + ["earth"] * 4, "5", "earth")
        self.assertEqual((fact(base, "1", "wall_vote.worked.0")[0], fact(whole, "1", "wall_vote.worked.0")[0]), ("1", "5"))
        self.assertIn(voted, said_moved(only))
        self.assertLessEqual(record_readers(base, voted), only.records)

    def test_a_vote_that_tips_nothing_wakes_only_what_reads_its_room(self):
        base, only, whole, voted = self.votes_on(["rough_stone"] * 6 + ["earth"] * 3, "6", "earth")
        self.assertEqual((fact(base, "1", "wall_vote.worked.0")[0], fact(whole, "1", "wall_vote.worked.0")[0]), ("1", "1"))
        self.assertNotIn(voted, only.tokens)
        near = {edge for kind, edge in base.pieces if kind == "edge" and "mm:6" in read_by(base, edge)}
        self.assertEqual(only.records, near | on_room(whole, "6"))
        self.assertTrue(record_readers(base, voted) - only.records)

    def test_the_hewn_rooms_of_a_group_vote_apart_from_its_worked_rooms(self):
        spec = halls(["rough_stone"] * 3 + ["earth", "earth", "rough_stone"])
        for rid in ("4", "5", "6"):
            spec[rid]["hand"]["hewn"] = True
        base, only, whole, _after = self.runs(spec, lambda s: s["5"]["hand"].update(materials={"walls": "rough_stone"}), dict.fromkeys(spec, CAVE))
        worked, hewn = "wall_vote.worked.0", "wall_vote.worked.1"
        self.assertEqual([(fact(run, "1", worked)[0], fact(run, "1", hewn)[0]) for run in (base, whole)], [("1", "4"), ("1", "5")])
        self.assertEqual(said_moved(only), {reads.fact_token("mm:1", hewn)})

    def test_a_vote_moved_by_the_people_of_one_room_of_a_house_wakes_every_edge_that_wears_it(self):
        spec = linked({str(1 + x): room((x, 0, 0), "INDOORS", name="A Hall", people=people)
                       for x, people in enumerate(("mannish", "mannish", "elven", "elven", "mannish"))})

        def one_house(inputs):
            for rid in spec:
                inputs.layout[rid]["house"] = sorted(spec)
            return inputs
        base, only, whole, _after = self.runs(spec, lambda s: s["5"].update(people="elven"), shape=one_house)
        name = "wall_vote.worked.0"
        self.assertEqual((fact(base, "1", name)[0], fact(whole, "1", name)[0]), ("1", "3"))
        wearers = record_readers(base, reads.fact_token("mm:1", name))
        self.assertTrue(wearers - on_room(base, "5"), "no edge away from room 5 reads the vote: the map tests nothing")
        self.assertLessEqual(wearers, only.records)

    def test_every_fact_decided_again_by_its_name_is_held(self):
        """nb1225 (12-25): under_model was decided again and not held, so the run that woke it found it read and kept by nobody."""
        step = tool.step_of(inputs_of(town()))
        rid = next(iter(step.catalogue.rooms))
        for name in per_room.ASKED:
            name += {per_room.portals.ENTERED: ".0", per_room.wear.WALL_VOTE: ".worked.0"}.get(name, "")
            per_room.asked(step, rid, name)
            self.assertIn(reads.fact_token(rid, name), step.facts.held)

    def test_a_fact_that_cannot_be_decided_again_by_its_name_stops_the_run(self):
        known = {name: rule for name, rule in per_room.ASKED.items() if name != "sky"}
        with mock.patch.object(per_room, "ASKED", known):
            with self.assertRaises(per_room.ReadsHole):
                per_room.run(tool.step_of(inputs_of(pocket())))

    def test_a_kept_fact_whose_reads_are_lost_stops_the_run(self):
        spec = pocket()
        before = inputs_of(spec)
        base = per_room.run(tool.step_of(before))
        blind = dict(base.pieces)
        del blind[(per_room.FACTS, "mm:5")]
        after = inputs_of(edited(spec, lambda s: s["15"].update(words="A lark sings.")))
        with self.assertRaises(per_room.ReadsHole):
            per_room.run(tool.step_of(after), blind, tool.changed(before, after))


class TheReads(unittest.TestCase):
    def test_a_valued_fact_gives_its_asker_one_token_and_keeps_what_it_read(self):
        facts = reads.Valued()
        asked = []

        def sky():
            asked.append(1)
            reads.touch("7")
            reads.touch("8")
            return "open"
        reads.begin()
        first = facts.of("sky", "7", sky)
        found = reads.end()
        self.assertEqual((first, found), ("open", {reads.fact_token("7", "sky")}))
        self.assertEqual(facts.held[reads.fact_token("7", "sky")], ("open", frozenset({"7", "8"})))
        reads.begin()
        self.assertEqual(facts.of("sky", "7", sky), "open")
        self.assertEqual(reads.end(), {reads.fact_token("7", "sky")})
        self.assertEqual(len(asked), 1)

    def test_a_poured_fact_gives_its_asker_everything_it_read_on_every_ask(self):
        facts = reads.Poured()
        for _ in range(2):
            reads.begin()
            facts.of("sky", "7", lambda: (reads.touch("7"), reads.touch("8"), "open")[2])
            self.assertEqual(reads.end(), {"7", "8"})

    def test_the_rooms_step_reads_the_rooms_a_fact_read(self):
        inputs = inputs_of(pocket())
        world = World(Catalogue(inputs.rooms), overlay_mod.Overlay({group: dict(held) for group, held in inputs.overlay.items()}, inputs.found),
                      People(inputs.people), Layout(inputs.layout))
        world.prepare()
        reads.begin()
        self.assertEqual(world.sky.sky("5"), "underground")
        found = reads.end()
        self.assertLessEqual({"2", "3", "4", "5"}, found)
        self.assertFalse([token for token in found if str(token).startswith(reads.FACT)])


DEN = "den"


def way_in():
    spec = {str(1 + x): room((x, 0, 0), name="A Path" if x == 0 else "A Den") for x in range(4)}
    for x in range(8, 14):
        spec[str(1 + x)] = room((x, 0, 0))
    return linked(spec)


def entering(inputs):
    layout = copy.deepcopy(inputs.layout)
    into = {"icon": "cave", "icon_by": "", "kind": "", "display": "", "has_model": False, "dark": False, "name": "", "storeys": 0, "inside": False,
            "footprint_by": "", "seed": DEN, "members": ["2", "3", "4"], "front": {"room": "1", "to": "2", "dir": "east"}}
    layout["1"]["portals"] = [{"dir": "east", "space": DEN, "look": "model", "icon": "", "model": "", "by": "front", "into": into}]
    return inputs.edited(layout=layout)


class AWayIn(AnEdit):
    def test_a_room_of_the_space_entered_edited_wakes_the_way_in_only_when_what_it_tells_of_the_space_moved(self):
        spec = way_in()
        told = reads.fact_token("mm:1", "entered.0")
        base, only, whole, _after = self.runs(spec, lambda s: s["4"].update(words="Bones lie in the corner."), shape=entering)
        self.assertEqual(record_readers(base, told), {"mm:1:east|mm:2:west"})
        self.assertIn("mm:4", fact(base, "1", "entered.0")[1])
        self.assertEqual(fact(base, "1", "entered.0")[0]["own_names"], "A Den . A Den . A Den")
        self.assertEqual(only.records, on_room(whole, "4"))
        base, only, whole, _after = self.runs(spec, lambda s: s["4"].update(name="A Bear's Lair"), shape=entering)
        self.assertEqual(said_moved(only), {told})
        self.assertEqual(only.records, on_room(whole, "4") | {"mm:1:east|mm:2:west"})


class OnlyIsWhole(AnEdit):
    def test_an_edit_that_moves_no_fact_decides_the_records_with_a_face_on_the_room(self):
        spec = town()
        hall = next(rid for rid, held in sorted(spec.items(), key=lambda kv: int(kv[0])) if held["doors"] and held["cell"][0] > 10)
        for rid, change in (("31", lambda s: s["31"].update(words="Moss grows between the stones.")),
                            (hall, lambda s: s[hall].update(door_flags={"south": ["HIDDEN"]})),
                            ("31", lambda s: s["31"].update(hand={"boundaries": {"north": "stone"}}))):
            base, only, whole, _after = self.runs(spec, change)
            self.assertFalse(said_moved(only))
            self.assertEqual(only.records, on_room(whole, rid))
            self.assertEqual(len(only.records), 4)

    def test_a_rooms_words_changed_decides_the_rooms_that_read_it(self):
        spec = town()
        base, only, _whole, after = self.runs(spec, lambda s: s["31"].update(words="A broken archway opens to the north. Ruins lie all about."))
        self.assertEqual(only.rooms, readers(base, "mm:31") | {"31"})
        self.sleeps_far_from(after, only, ["31"])

    def test_an_exit_removed_decides_its_two_rooms_and_the_rooms_that_read_them(self):
        spec = town()
        other = spec["29"]["ways"]["east"]
        base, only, _whole, after = self.runs(spec, lambda s: s["29"]["ways"].pop("east"))
        self.assertLessEqual({"29", other}, only.rooms)
        self.woken_by_a_token(base, only, {"29"})
        self.sleeps_far_from(after, only, ["29", other])

    def test_an_exit_added_decides_its_two_rooms_and_the_rooms_that_read_them(self):
        spec = town()
        other = spec["29"]["ways"].pop("east")
        spec[other]["ways"].pop("west")
        base, only, _whole, after = self.runs(spec, lambda s: s["29"]["ways"].update(east=other))
        self.assertLessEqual({"29", other}, only.rooms)
        self.woken_by_a_token(base, only, {"29"})
        self.sleeps_far_from(after, only, ["29", other])

    def test_a_way_up_added_pairs_the_two_rooms(self):
        spec = town()
        spec["900"] = {"cell": (14, 0, 1), "terrain": "FIELD", "words": "", "name": "", "ways": {}, "doors": {}, "hand": {}, "people": ""}
        below = next(rid for rid, room in spec.items() if room["cell"] == (14, 0, 0))
        base, only, whole, after = self.runs(spec, lambda s: (s[below]["ways"].update(up="900"), s["900"]["ways"].update(down=below)))
        self.assertIn(("edge", "mm:%s:up|mm:900:down" % below), whole.pieces)
        self.assertLessEqual({below, "900"}, only.rooms)
        self.sleeps_far_from(after, only, [below, "900"])

    def test_a_door_flag_changed_decides_the_door_and_what_reads_it(self):
        spec = town()
        hall = next(rid for rid, room in sorted(spec.items(), key=lambda kv: int(kv[0])) if room["doors"] and room["cell"][0] > 10)
        base, only, whole, after = self.runs(spec, lambda s: s[hall].update(door_flags={"south": ["HIDDEN"]}))
        south = spec[hall]["ways"]["south"]
        self.assertTrue(whole.pieces[("exit_door", "mm:%s:south" % hall)]["secret"])
        self.assertLessEqual({hall, south}, only.rooms)
        self.woken_by_a_token(base, only, {hall})
        self.sleeps_far_from(after, only, [hall, south])

    def test_a_hand_line_changed_decides_the_rooms_that_read_the_room(self):
        spec = town()
        base, only, _whole, after = self.runs(spec, lambda s: s["31"].update(hand={"boundaries": {"north": "stone"}, "masonry": "natural"}))
        self.assertEqual(only.rooms, readers(base, "mm:31") | {"31"})
        self.sleeps_far_from(after, only, ["31"])

    def test_a_room_moved_decides_where_it_stood_and_where_it_stands(self):
        spec = town()
        last = str(LONG * 2)
        beside = spec[last]["ways"]["west"]

        def move(s):
            for direction, other in list(s[last]["ways"].items()):
                s[other]["ways"].pop(OPPOSITE[direction], None)
            s[last]["ways"].clear()
            s[last]["cell"] = (15, 2, 0)
            linked(s, last)
        base, only, whole, after = self.runs(spec, move)
        under = next(rid for rid, room in after.items() if room["cell"] == (15, 1, 0))
        self.assertLessEqual({last, beside, under}, only.rooms)
        self.woken_by_a_token(base, only, set(tool.changed(inputs_of(spec), inputs_of(after))))
        self.assertLess(len(only.rooms), len(spec))
        for rid, room in after.items():
            if room["cell"][0] < 15 - FAR:
                self.assertNotIn(rid, only.rooms)

    def test_a_room_added_and_a_room_removed(self):
        spec = town()
        gone = str(LONG * 2)

        def change(s):
            for direction, other in list(s[gone]["ways"].items()):
                s[other]["ways"].pop(OPPOSITE[direction], None)
            del s[gone]
            s["901"] = {"cell": (-1, 0, 0), "terrain": "FIELD", "words": "", "name": "", "ways": {}, "doors": {}, "hand": {}, "people": ""}
            linked(s, "901")
        _base, only, whole, _after = self.runs(spec, change)
        self.assertIn("901", only.rooms)
        named = "mm:%s" % gone
        self.assertFalse([key for _kind, key in only.pieces if key == named or key.startswith(named + ":") or ("|" + named + ":") in key])
        self.assertLess(len(only.rooms), len(spec))

    def test_a_table_row_changed_decides_the_rooms_that_read_the_row(self):
        spec = town()
        before = inputs_of(spec)
        base = per_room.run(tool.step_of(before))
        prefix = wall_kits.kit_token("")
        read = sorted({token for (kind, _key), tokens in base.pieces.items() if kind == per_room.READS for token in tokens if token.startswith(prefix)})
        self.assertTrue(read, "no room of the made-up town reads a wall kit")
        token = next((found for found in read if wall_kits.has(found[len(prefix):]) and 0 < len(readers(base, found)) < len(spec)), "")
        self.assertTrue(token, "every room reads every kit: the town tests nothing")
        kit = token[len(prefix):]
        table = copy.deepcopy(wall_kits.table())
        table["kits"][kit]["own_colour"] = not table["kits"][kit].get("own_colour", False)
        table["kits"][kit]["tint"] = [0.25, 0.5, 0.75]
        table["kits"][kit]["bare_outside"] = not table["kits"][kit].get("bare_outside", False)
        with mock.patch.object(wall_kits, "table", lambda project=None: table):
            only = per_room.run(tool.step_of(before), base.pieces, {token})
            step = tool.step_of(before)
            whole = per_room.run(step)
            self.assertEqual(tool.differing(only, whole), [])
            self.assertEqual(edge_pieces.text(per_room.table_of(step, only.pieces)), edge_pieces.text(per_room.table_of(step, whole.pieces)))
        self.assertNotEqual(whole.pieces[(edge_pieces.TABLE, "kit_table")], base.pieces[(edge_pieces.TABLE, "kit_table")])
        self.assertEqual(only.rooms, readers(base, token))
        self.assertLess(len(only.rooms), len(spec))

    def test_a_record_that_no_longer_asks_the_land_leaves_no_land_piece(self):
        spec = town()
        pond = next(rid for rid, held in sorted(spec.items(), key=lambda kv: int(kv[0])) if held["terrain"] == "WATER" and held["cell"][0] > 10)
        base, only, _whole, _after = self.runs(spec, lambda s: s[pond].update(terrain="INDOORS", name="A Stone Hall", words=""))
        asked = {edge for kind, edge in base.pieces if kind == edge_pieces.LAND and edge in on_room(base, pond)}
        self.assertTrue(asked, "no record of the pond asks the land: the town tests nothing")
        self.assertTrue([edge for edge in asked if (edge_pieces.LAND, edge) not in only.pieces], "every record of the pond still asks the land when it is a hall")

    def test_a_door_taken_away_leaves_no_door_piece(self):
        spec = town()
        hall = next(rid for rid, held in sorted(spec.items(), key=lambda kv: int(kv[0])) if held["doors"] and held["cell"][0] > 10)
        base, only, _whole, _after = self.runs(spec, lambda s: s[hall]["doors"].clear())
        self.assertIn(("door", "mm:%s:south" % hall), base.pieces)
        self.assertNotIn(("door", "mm:%s:south" % hall), only.pieces)

    def test_a_room_whose_pair_across_changed_is_decided_though_nothing_it_read_changed(self):
        spec = {"1": room((0, 5, 0)), "2": room((0, 0, 0)), "3": room((1, 0, 0)), "4": room((9, 9, 0))}

        def beside_both(inputs):
            layout = copy.deepcopy(inputs.layout)
            layout["1"]["beside"][2] = ["3"]
            layout["2"]["beside"][2] = ["3"]
            layout["3"]["beside"][0] = ["1", "2"]
            return inputs.edited(layout=layout)
        base, only, whole, _after = self.runs(spec, lambda s: s["1"]["ways"].update(east=""), shape=beside_both)
        self.assertIn(("edge", "mm:1:east|mm:3:west"), base.pieces)
        self.assertIn(("edge", "mm:2:east|mm:3:west"), whole.pieces)
        self.assertNotIn("mm:1", base.pieces[(per_room.READS, "mm:2")])
        self.assertIn("2", only.rooms)
        self.assertNotIn("4", only.rooms)

    def test_a_far_room_that_comes_to_lead_into_a_side_pairs_that_side_with_it(self):
        spec = {"1": room((0, 0, 0)), "2": room((1, 0, 0)), "9": room((7, 7, 0)), "4": room((20, 20, 0))}
        linked(spec)
        base, only, whole, _after = self.runs(spec, lambda s: s["9"]["ways"].update(south="1"))
        self.assertIn(("edge", "mm:1:north|"), base.pieces)
        self.assertIn(("edge", "mm:1:north|mm:9:south"), whole.pieces)
        self.assertNotIn("mm:9", read_by(base, "mm:1:north|"))
        self.assertIn("mm:1:north|mm:9:south", only.records)
        self.assertFalse(on_room(whole, "4") & only.records)

    def test_a_way_up_into_a_tree_decides_the_rooms_that_read_the_room_above(self):
        spec = {"1": room((0, 0, 0), "FOREST", name="Deep Forest"), "2": room((0, 0, 1), "FOREST", name="High in an Oak"),
                "3": room((1, 0, 1), "FOREST", name="A Bough"), "4": room((9, 9, 0))}
        linked(spec)
        base, only, _whole, _after = self.runs(spec, lambda s: s["1"]["ways"].update(up="2"))
        self.assertNotIn("mm:1", base.pieces[(per_room.READS, "mm:3")])
        self.assertLessEqual({"1", "2", "3"}, only.rooms)
        self.assertNotIn("4", only.rooms)

    def test_a_room_of_a_frame_changed_decides_that_frame_and_no_other(self):
        spec = town()
        frames = {"7": CAVE, "8": CAVE, "47": "den", "48": "den"}
        base, only, whole, _after = self.runs(spec, lambda s: s["7"].update(terrain="CAVERN", words="A dripping cave."), frames=frames)
        self.assertEqual(only.frames, {CAVE})
        self.assertNotEqual(whole.pieces[("frame", CAVE)], base.pieces[("frame", CAVE)])
        self.assertEqual(whole.pieces[("frame", "den")], base.pieces[("frame", "den")])

    def test_a_room_taken_into_a_frame_decides_the_frame_it_joins_and_the_one_it_leaves(self):
        spec = town()
        frames = {"7": CAVE, "8": CAVE, "47": "den", "48": "den", "21": "pit", "22": "pit"}
        _base, only, whole, _after = self.runs(spec, lambda s: None, frames=frames, frames_after=dict(frames, **{"8": "den"}), said={"mm:8"})
        self.assertEqual(only.frames, {CAVE, "den"})
        self.assertIn("8", whole.pieces[("frame", "den")]["rooms"])

    def test_no_edit_decides_nothing(self):
        before = inputs_of(town())
        base = per_room.run(tool.step_of(before))
        again = per_room.run(tool.step_of(before), base.pieces, tool.changed(before, before))
        self.assertEqual((again.rooms, again.frames, again.records, again.emitted), (set(), set(), set(), 0))
        self.assertEqual(again.pieces, base.pieces)

    def test_a_layer_section_that_is_no_rooms_is_the_whole_map(self):
        before = inputs_of(town())
        after = before.edited(overlay=dict(before.overlay, regions={"shire": {"land": {}}}))
        self.assertEqual(tool.changed(before, after), per_room.ALL)
        base = per_room.run(tool.step_of(before))
        self.assertEqual(len(per_room.run(tool.step_of(after), base.pieces, per_room.ALL).rooms), len(before.rooms))


class AStatedLook(unittest.TestCase):
    def test_the_step_refuses_a_look_no_house_wears_and_a_small_map_does_not_ask(self):
        refused = per_room.plots.NoPlot("the look of mume:gone")
        with mock.patch.object(per_room.plots, "every_look_worn", side_effect=refused), self.assertRaisesRegex(per_room.plots.NoPlot, "mume:gone"):
            per_room.run(tool.step_of(inputs_of(pocket())))
        with mock.patch.object(per_room.plots, "every_look_worn", side_effect=refused):
            per_room.run(tool.step_of(inputs_of(pocket())), lacking=[])


class TheUnits(unittest.TestCase):
    def test_a_rooms_pieces_and_reads_do_not_depend_on_which_room_was_decided_first(self):
        inputs = inputs_of(town()).edited(has_elevation=True)
        made = []
        for order in (lambda rooms: sorted(rooms, key=int), lambda rooms: sorted(rooms, key=int, reverse=True),
                      lambda rooms: sorted(rooms, key=lambda rid: (int(rid) * 7919) % 61)):
            step = tool.step_of(inputs)
            held = records.Records(step)
            found = {}
            for rid in order(step.catalogue.rooms):
                found.update(per_room.room_unit(held, rid))
                for listed in held.of(rid):
                    found.update(per_room.record_unit(held, listed))
            made.append(found)
        self.assertEqual(made[0], made[1])
        self.assertEqual(made[0], made[2])
        self.assertTrue([key for kind, key in made[0] if kind == edge_pieces.LAND], "no record of the town asks the land")

    def test_the_whole_run_joined_is_the_table(self):
        step = tool.step_of(inputs_of(town()))
        table = per_room.table(step)
        self.assertEqual(sorted(table), sorted(edge_pieces.SECTIONS))
        self.assertEqual(table["rooms"], LONG * 2)
        self.assertEqual(sum(table["counts"].values()), len(table["edges"]))

    def test_every_side_of_every_room_is_a_face_of_one_record(self):
        run = per_room.run(tool.step_of(inputs_of(town())))
        faces = [face for kind, key in run.pieces if kind == "edge" for face in key.split("|") if face]
        self.assertEqual(len(faces), len(set(faces)))
        for rid in range(1, LONG * 2 + 1):
            for side in SIDES:
                self.assertIn("mm:%d:%s" % (rid, side), faces)

    def test_a_kept_record_that_is_not_what_the_run_makes_of_it_on_the_way_stops_the_run(self):
        spec = town()
        hall = next(rid for rid, held in sorted(spec.items(), key=lambda kv: int(kv[0])) if held["doors"] and held["cell"][0] > 10)
        beside = str(int(hall) + 2)
        door = "mm:%s:north|mm:%s:south" % (spec[hall]["ways"]["south"], hall)
        before = inputs_of(spec)
        base = per_room.run(tool.step_of(before))
        after = inputs_of(edited(spec, lambda s: s[beside].update(words="Moss grows between the stones.")))
        only = per_room.run(tool.step_of(after), base.pieces, tool.changed(before, after))
        self.assertNotIn(door, only.records)
        self.assertGreater(only.emitted, len(only.records), "no record is made on the way: the town tests nothing")
        stale = dict(base.pieces)
        stale[("edge", door)] = dict(base.pieces[("edge", door)], kind="closed")
        with self.assertRaises(per_room.ReadsHole):
            per_room.run(tool.step_of(after), stale, tool.changed(before, after))

    def test_a_record_looked_up_gives_its_reads_whenever_it_was_made(self):
        spec = town()
        hall = next(rid for rid, held in sorted(spec.items(), key=lambda kv: int(kv[0])) if held["doors"] and held["cell"][0] > 10)
        found = []
        for first in (True, False):
            step = tool.step_of(inputs_of(spec))
            held = records.Records(step)
            if first:
                for listed in held.paired():
                    held.emitted(listed)
            found.append(per_room.room_unit(held, hall)[(per_room.READS, "mm:" + hall)])
        self.assertEqual(found[0], found[1])
        self.assertIn("mm:" + spec[hall]["ways"]["south"], found[0])

    def test_a_record_made_is_not_the_record_decided(self):
        step = tool.step_of(inputs_of(edited(town(), lambda s: s["29"].update(words="A broken archway opens to the north."))))
        held = records.Records(step)
        laid = 0
        for listed in held.paired():
            decided = copy.deepcopy(held.raw(listed))
            made = held.emitted(listed)
            self.assertEqual(held.raw(listed), decided, "making %s changed what was decided for it" % listed["key"])
            laid += bool(made.get("arch")) and not decided["arch"]
        self.assertTrue(laid, "no record of the town is laid an arch when it is made: the town tests nothing")

    def test_an_edit_checks_the_records_it_decided_and_the_rooms_that_changed(self):
        spec = town()
        before = inputs_of(spec)
        base = per_room.run(tool.step_of(before))
        after = inputs_of(edited(spec, lambda s: s["29"]["ways"].pop("east")))
        seen = []
        found = per_room.checks.found
        with mock.patch.object(per_room.checks, "found", lambda catalogue, made, emitted, clashes, rooms=None: (
                seen.append(({edge["key"] for edge in made}, len(emitted), rooms)), found(catalogue, made, emitted, clashes, rooms))[1]):
            only = per_room.run(tool.step_of(after), base.pieces, tool.changed(before, after))
        keys, count, rooms = seen[0]
        self.assertEqual({"|".join("mm:" + face if face else "" for face in key.split("|")) for key in keys}, only.records)
        self.assertEqual(count, len(only.records))
        self.assertLessEqual({"29", spec["29"]["ways"]["east"]}, set(rooms))
        for rid in rooms:
            self.assertLessEqual(on_room(only, rid), only.records, "room %s is checked and a record of it was not decided" % rid)

    @mock.patch.dict(os.environ, {pool_size.ENV: "1"})
    def test_a_record_is_decided_once_a_run(self):
        step = tool.step_of(inputs_of(street(6)))
        asked = []
        decide = step.decide
        with mock.patch.object(step, "decide", lambda edge, *more: (asked.append(edge["key"]), decide(edge, *more))[1]):
            per_room.run(step)
        self.assertTrue(asked)
        self.assertEqual(len(asked), len(set(asked)))


def bent_doors():
    spec = street(10, 1)
    spec["3"]["ways"]["east"] = "9"
    spec["4"]["ways"]["west"] = "3"
    spec["9"]["ways"]["west"] = "8"
    spec["3"]["doors"]["east"] = "door"
    spec["4"]["doors"]["west"] = "door"
    return spec


def sized(inputs, rid, own):
    layout = copy.deepcopy(inputs.layout)
    layout[rid]["own_size"] = own
    return inputs.edited(layout=layout)


class TheNewReads(AnEdit):
    def test_an_edit_of_the_held_doors_look_decides_the_side_of_the_other_room_that_reads_it(self):
        spec = bent_doors()
        reader = "mm:3:east|"
        base, only, whole, _after = self.runs(spec, lambda s: s["4"]["doors"].update(west="hedge"))
        self.assertNotIn("mm:4", per_room.rooms_of_edge(reader), "the reader has a face on the edited room: the map tests nothing")
        self.assertEqual((base.pieces[("edge", reader)]["closure_a"]["kind"], whole.pieces[("edge", reader)]["closure_a"]["kind"]), ("fence", "hedge"))
        self.assertEqual((base.pieces[("edge", "mm:4:west|")]["door"]["look"], whole.pieces[("edge", "mm:4:west|")]["door"]["look"]), ("fence", "growth"))
        self.assertIn("mm:4", read_by(base, reader))
        self.assertIn(reader, only.records)
        self.assertEqual(only.records, on_room(whole, "4") | {reader})

    def test_a_held_door_named_from_a_far_room_decides_again_the_side_across_that_reads_its_look(self):
        spec = edited(bent_doors(), lambda s: s["9"]["doors"].update(west="door"))
        reader = "mm:4:west|"
        base, only, whole, _after = self.runs(spec, lambda s: s["9"]["doors"].update(west="hedge"))
        self.assertFalse({"mm:9", "mm:3"} & set(per_room.rooms_of_edge(reader)))
        self.assertEqual((base.pieces[("edge", "mm:3:east|")]["door"]["look"], whole.pieces[("edge", "mm:3:east|")]["door"]["look"]), ("fence", "growth"))
        self.assertEqual((base.pieces[("edge", reader)]["door"]["look"], whole.pieces[("edge", reader)]["door"]["look"]), ("fence", "fence"))
        self.assertEqual((base.pieces[("edge", reader)]["closure_a"]["kind"], whole.pieces[("edge", reader)]["closure_a"]["kind"]), ("fence", "hedge"))
        self.assertIn("mm:9", read_by(base, reader))
        self.assertEqual(only.records, on_room(whole, "9") | {"mm:3:east|", reader})

    def test_a_rooms_own_size_flipped_wakes_that_rooms_sides_and_moves_no_window(self):
        spec = street(8)
        spec["5"]["doors"]["east"] = "door"
        spec["7"]["doors"]["west"] = "door"
        before = inputs_of(spec)
        layout = copy.deepcopy(before.layout)
        layout["5"]["edge_rooms"][SIDES.index("east")] = [["7"], ["8"]]
        layout["7"]["centre"] = [layout["7"]["centre"][0] + 0.5, layout["7"]["centre"][1] + 5.0]
        before = before.edited(layout=layout)
        after = sized(before, "5", True)
        base = per_room.run(tool.step_of(before))
        only, whole, step = tool.only_and_whole(base, before, after)
        self.assertEqual(tool.differing(only, whole), [])
        self.woken_for_a_reason(base, only, whole)
        door = "mm:5:east|mm:7:west"
        window = lambda run: run.pieces[("side_row", door)]["faces"]["a"]["window"]["at"]
        self.assertEqual(window(base), window(whole), "a room's own size moved the window off the middle of its side")
        self.assertEqual(tool.differing(base, whole), [])
        self.assertEqual(only.records, on_room(whole, "5"))
        self.assertIn("5", only.rooms)

    def test_nested_emission_sees_itself_in_progress_earlier_final_and_later_raw(self):
        held = records.Records(tool.step_of(inputs_of(street(3, 1))))
        earlier, later = held.paired()[:2]
        seen = {}

        def phase(entry):
            return held.record(entry["a"], entry["dir_a"]).get("phase", "raw")

        def lay(edge):
            edge["phase"] = "in progress"
            if edge["key"] == later["key"]:
                seen["later"] = (phase(later), phase(earlier))
            else:
                seen["earlier"] = (phase(earlier), phase(later))
            edge["phase"] = "final"

        with mock.patch.object(held.portals, "lay", lay):
            self.assertEqual(phase(later), "final")
        self.assertEqual(seen["earlier"], ("in progress", "raw"))
        self.assertEqual(seen["later"], ("in progress", "final"))

    def test_only_a_reciprocal_pair_survives_a_change_of_contact(self):
        spec = street(2, 1)
        step = tool.step_of(inputs_of(spec))
        held = records.Records(step)
        prior = {"beside": copy.deepcopy(step.layout.of("1")["beside"]), "pairing": held.pairing_of("1")}
        step.layout.of("1")["beside"][2] = []
        self.assertTrue(queued.same_faces(step, "1", prior))
        step.layout.of("1")["beside"][2] = ["3"]
        self.assertFalse(queued.same_faces(step, "1", prior))
        step.layout.of("1")["beside"][2] = []
        step.catalogue.rooms["2"]["exits"].pop("west")
        self.assertFalse(queued.same_faces(step, "1", prior))

    def test_a_whole_run_on_the_pool_is_the_run_in_one_process(self):
        spec = bent_doors()
        made = []
        for workers in ("1", "3"):
            with mock.patch.dict(os.environ, {pool_size.ENV: workers}):
                made.append(per_room.run(tool.step_of(inputs_of(spec))))
        self.assertEqual(made[0].pieces, made[1].pieces)
        self.assertEqual(made[0].counts(), made[1].counts())

    @mock.patch.dict(os.environ, {"BAKE_JOBS": "2"})
    def test_default_pool_configuration_adds_no_surface_code_to_edges(self):
        os.environ.pop(pool_size.ENV, None)
        with code_ran.Run("edges", spooled=False, callers=False) as record:
            self.assertEqual(pool_size.jobs(), 2)
            held = record.code()
        self.assertNotIn("bake/shared/pool_size.py", held)
        self.assertNotIn("bake/shared/ctx.py", held)
        self.assertNotIn("bake/shared/surface_recipe.py", held)

    @mock.patch.dict(os.environ, {pool_size.ENV: "1"})
    def test_a_warm_computation_does_not_report_the_previous_pool(self):
        inputs = inputs_of(street(3, 1))
        with mock.patch.object(Catalogue, "read", return_value=tool.step_of(inputs).catalogue), \
                mock.patch.object(transform_edges, "step_of", side_effect=lambda *args: tool.step_of(inputs)), \
                mock.patch.object(transform_edges, "changed_since", side_effect=[(per_room.ALL, False), (set(), False)]), \
                mock.patch("builtins.print") as output:
            pieces = transform_edges.compute(None, {}, None)
            output.assert_called_once()
            output.reset_mock()
            reader = mock.Mock()
            reader.all.side_effect = lambda kind: {k: v for (owner, k), v in pieces.items() if owner == kind}
            reader.readers.return_value = set()
            transform_edges.compute(None, reader, None)
            output.assert_not_called()

    def test_a_memo_of_a_run_holds_nothing_for_the_next_run(self):
        spec = street(10, 1)
        spec["10"]["ways"]["east"] = "99"
        spec["10"]["doors"]["east"] = "door"
        step = tool.step_of(inputs_of(spec))
        asked = []
        look = boundary.door_look
        runs = []
        with mock.patch.dict(os.environ, {pool_size.ENV: "1"}), \
                mock.patch.object(boundary, "door_look", lambda w, rid, side, named=None: (asked.append((len(runs), rid, side) if named is None else None),
                                                                                           look(w, rid, side, named))[1]):
            for _ in range(2):
                runs.append(None)
                runs[-1] = per_room.run(step)
        first = [ask[1:] for ask in asked if ask and ask[0] == 1]
        second = [ask[1:] for ask in asked if ask and ask[0] == 2]
        self.assertTrue(first, "no side's look is its own loose look: the map tests nothing")
        self.assertEqual(first, second)
        self.assertEqual(runs[0].pieces, runs[1].pieces)

    def test_a_loose_look_asked_twice_gives_its_asker_what_it_read_both_times(self):
        step = tool.step_of(inputs_of(street(10, 1)))
        per_room.run(step)
        found = []
        for _ in range(2):
            reads.begin()
            step.look_on("5", SIDES.index("north"))
            found.append(reads.end())
        self.assertEqual(found[0], found[1])
        self.assertIn(reads.fact_token("5", "look_sky"), found[0])


def tunnel_doors():
    spec = street(10, 1)
    for room in spec.values():
        room["terrain"] = "TUNNEL"
    spec["4"]["doors"]["east"] = "stone"
    spec["5"]["doors"]["west"] = "stone"
    return spec


def secret(spec, flags):
    spec["4"]["door_flags"] = {"east": list(flags)}
    spec["5"]["door_flags"] = {"west": list(flags)}


class TheUnfoundClosure(AnEdit):
    def unfound(self, run):
        return run.pieces[("edge", "mm:4:east|mm:5:west")]["runs_a"]["*"].get("hidden")

    def test_a_door_made_secret_decides_its_record_again_and_gives_it_an_unfound_closure_with_the_side_shut(self):
        base, only, whole, _after = self.runs(tunnel_doors(), lambda s: secret(s, ["HIDDEN"]))
        self.assertIsNone(self.unfound(base))
        self.assertFalse(self.unfound(whole)["opening"] or self.unfound(whole)["door"])
        self.assertIn("mm:4:east|mm:5:west", only.records)

    def test_a_secret_door_made_plain_decides_its_record_again_and_takes_its_unfound_closure_away(self):
        base, only, whole, _after = self.runs(edited(tunnel_doors(), lambda s: secret(s, ["HIDDEN"])), lambda s: secret(s, []))
        self.assertFalse(self.unfound(base)["opening"])
        self.assertIsNone(self.unfound(whole))
        self.assertIn("mm:4:east|mm:5:west", only.records)


PORTAL = {"kind": "portal", "rooms": {"a": [1, 1, 1, 1], "b": [0, 0, 1, 1]}}


class WhatAnEditLeaves(unittest.TestCase):
    def test_a_house_split_without_a_model_preserves_the_summary(self):
        step = SimpleNamespace(catalogue=SimpleNamespace(keys={"a": "x", "b": "y"}),
                               layout=SimpleNamespace(frame_of=lambda rid: "portal"))
        row = dict(unplaced=[], house=dict(key="a", record={}, inside=[]), shell={})
        before = {(per_room.FRAME, "portal"): PORTAL, (per_room.ROOM, "x"): row, (per_room.ROOM, "y"): row}
        after = {(per_room.ROOM, "y"): dict(row, house=dict(row["house"], key="b"))}
        self.assertTrue(queued.same_summary(step, before, after, ["b"]))
        after[per_room.ROOM, "y"]["house"]["record"] = {"model": "mill"}
        self.assertFalse(queued.same_summary(step, before, after, ["b"]))

    def test_a_room_taken_under_a_miniatures_model_is_no_same_summary(self):
        step = SimpleNamespace(catalogue=SimpleNamespace(keys={"b": "y"}), layout=SimpleNamespace(frame_of=lambda rid: "portal"))
        row = dict(unplaced=[], house=dict(key="b", record={}, inside=[]), shell={})
        before = {(per_room.FRAME, "portal"): PORTAL, (per_room.ROOM, "y"): row}
        after = {(per_room.ROOM, "y"): dict(row, shell={"space": "space:inn", "model": "res://inn.glb"})}
        self.assertFalse(queued.same_summary(step, before, after, ["b"]))

    def test_retiring_fact_links_keeps_external_users_and_removes_unreachable_cycles(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        held = store.Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(held.close)
        keys = {rid: rid for rid in "abcde"}
        step = SimpleNamespace(catalogue=SimpleNamespace(keys=keys, ids=keys), facts=SimpleNamespace(held={}))
        a, b, c, d, e = (reads.fact_token(key, "sky") for key in keys)
        with held.tx() as tx:
            for key, dependencies in zip(keys, ([b, c, d], [a], [], [], [c]), strict=True):
                tx.put(per_room.FACTS, key, {"sky": [True, dependencies]}, "edges")
            tx.put(per_room.READS, "old", [a], "edges")
            tx.put(per_room.READS, "other", [d, e], "edges")
            tx.refresh_index(per_room.FACTS, queued.dependencies)
            tx.refresh_index(per_room.READS, iter)
        with held.tx() as tx, mock.patch.object(store.Tx, "all", side_effect=AssertionError):
            previous = transform_edges.Previous(tx, True)
            owners = {(per_room.READS, "old")}
            updated = queued.changed_facts(step, previous, set(), {}, owners)
            self.assertEqual(set(updated), {(per_room.FACTS, "c"), (per_room.FACTS, "d")})
            self.assertEqual({key for kind, key in owners if kind == per_room.FACTS}, set("abcd"))
            self.assertNotIn((per_room.READS, "other"), previous)


if __name__ == "__main__":
    unittest.main()
