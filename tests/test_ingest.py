"""The ingest (bake/inputs/ingest.py, option A, ADR 0256): a made-up map's `room` and `exit` pieces are the map as written (the source the XML is
written from is the independent dump: flags in order, `unknown` and NO_EXIT exits, several targets, a door name, a target off the map);
cells, the two loaders' records and the layers' entries; a second ingest of the same inputs changes nothing; the layers it holds are
the rooms step's overlay layers and the people step's inputs, each an input of the bake's key.

    python3 -m unittest tests.test_ingest
"""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock
from xml.sax.saxutils import escape, quoteattr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import folk, ingest, input_view  # noqa: E402
from bake.shared.store import Store  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, "tools"))
import map_import  # noqa: E402

ROOMS = [
    (1, "9001", "A Gate", (0, 0, 0), [("area", "Testland"), ("terrain", "CITY"), ("light", "LIT"), ("mobflag", "SHOP"),
                                       ("mobflag", "RENT"), ("description", "A gate.\nOld.\n")],
     [("north", ["2"], ["DOOR", "EXIT"], ["HIDDEN"], "gate"), ("east", ["3", "2"], [], [], None),
      ("west", ["77"], ["NO_EXIT"], [], None), ("unknown", ["2"], [], [], None)]),
    (2, "9002", "A Yard", (0, 1, 0), [("area", "Testland"), ("terrain", "FIELD"), ("note", "x")],
     [("south", ["1"], ["DOOR"], [], "gate"), ("up", [], ["NO_EXIT"], [], None)]),
    (3, "", "A Shed", (1, 0, 0), [("terrain", "INDOORS"), ("contents", "A box.")], [("west", ["1"], ["CLIMB", "EXIT"], [], None)]),
    (4, "9004", "Also A Yard", (0, 1, 0), [("area", "Testland"), ("terrain", "FIELD")], []),
]


def xml(rooms=ROOMS):
    out = ['<?xml version="1.0" encoding="UTF-8"?>', '<map type="mmapper2xml" version="1.0.0">']
    for rid, server, name, (x, y, z), children, exits in rooms:
        out.append('    <room id="%d"%s name=%s fingerprint="f%d">' % (rid, ' server_id="%s"' % server if server else "", quoteattr(name), rid))
        out.append('        <coord x="%d" y="%d" z="%d"/>' % (x, y, z))
        for tag, text in children:
            out.append("        <%s>%s</%s>" % (tag, escape(text), tag))
        for d, to, flags, dflags, door in exits:
            out.append('        <exit dir="%s"%s>' % (d, " doorname=%s" % quoteattr(door) if door else ""))
            out += ["            <to>%s</to>" % t for t in to]
            out += ["            <exitflag>%s</exitflag>" % f for f in flags]
            out += ["            <doorflag>%s</doorflag>" % f for f in dflags]
            out.append("        </exit>")
        out.append("    </room>")
    out.append("</map>")
    return "\n".join(out) + "\n"


def key_of(rid):
    server = {r[0]: r[1] for r in ROOMS}[rid]
    return "mume:" + server if server else "mm:%d" % rid


def expected():
    """The room and exit pieces straight from ROOMS."""
    rooms, exits = {}, {}
    on_map = {r[0] for r in ROOMS}
    for rid, server, name, (x, y, z), children, ways in ROOMS:
        row = {"map_id": rid, "server_id": server, "name": name, "x": x, "y": y, "z": z, "@fingerprint": "f%d" % rid}
        more = {}
        for tag, text in children:
            if tag in ("area", "terrain", "description", "contents", "note") and tag not in row:
                row[tag] = text
            else:
                more.setdefault(tag, []).append(text)
        if more:
            row["more"] = more
        rooms[key_of(rid)] = row
        n = {}
        for d, to, flags, dflags, door in ways:
            k = "%s:%s:%d" % (key_of(rid), d, n.get(d, 0))
            n[d] = n.get(d, 0) + 1
            exits[k] = {"to": [key_of(int(t)) if int(t) in on_map else "map:" + t for t in to], "flags": flags, "door_flags": dflags,
                        "door_name": door}
    return rooms, exits


class Ingest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.map = os.path.join(self.tmp.name, "map.xml")
        with open(self.map, "w", encoding="utf-8") as handle:
            handle.write(xml())
        self.seed = map_import.fresh_seed(self.map)
        self.project = os.path.join(self.tmp.name, "project")
        os.makedirs(os.path.join(self.project, "data", "overlays"))
        self.readings = os.path.join(self.tmp.name, "readings")
        os.makedirs(self.readings)
        with open(os.path.join(self.readings, "r.jsonl"), "w") as handle:
            handle.write(json.dumps({"key": "mume:9001", "verdicts": {"elevation": ["high", "stated", "x"]}}) + "\n")
        self.layer({"data/overlays/place_culture.json": {"_doc": "skipped", "rooms": {"mume:9001": {"culture": "elven"}}},
                    "data/overlays/found.json": {"spaces": {"space:a": {"rooms": ["mume:9001"]}}, "bake": {"moves": "read"}},
                    "data/overlays/regions.json": {"areas": {"Testland": {"culture": "mannish"}}, "list": [1, 2], "schema": 1}})
        self.store = Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def layer(self, docs):
        for rel, doc in docs.items():
            with open(os.path.join(self.project, rel), "w") as handle:
                json.dump(doc, handle)

    def ingest(self):
        with self.store.tx() as tx:
            got = ingest.ingest(tx, self.seed, self.readings, self.project, say=lambda *_: None)
            pieces = {kind: tx.all(kind) for kind in ("room", "exit", "cell", "room.rr", "room.pm", "reading", "entry")}
        return got, pieces

    def test_replay_does_not_open_any_domain_or_resubmit_any_piece(self):
        self.ingest()
        with mock.patch.object(ingest, "_read", side_effect=AssertionError), mock.patch.object(ingest, "_sync", side_effect=AssertionError), \
                mock.patch("bake.shared.mapxml.rooms_of", side_effect=AssertionError), mock.patch("bake.inputs.reading_store.load_readings", side_effect=AssertionError):
            got, _ = self.ingest()
            self.assertEqual(got.changed, [])

    def test_reader_changes_only_revisit_their_own_inputs(self):
        from bake.inputs import hand_layers, reading_store
        from bake.shared import manifest
        original = manifest.code_sha
        for module, kind in ((hand_layers, "entry"), (reading_store, "reading")):
            self.ingest()
            with mock.patch.object(manifest, "code_sha", side_effect=lambda path: "edited" if path == module.__file__ else original(path)):
                got, _ = self.ingest()
                self.assertEqual(set(got.counts), {kind, "reading.order"} if kind == "reading" else {kind})
                self.assertEqual(got.changed, [])
                self.assertFalse(self.ingest()[0].counts)

    def test_reading_winner_order_replacement_removal_and_rollback(self):
        from bake.inputs import reading_store
        key = "mume:9001"
        _, initial = self.ingest()
        def add(source, version, fields):
            with open(os.path.join(self.readings, source), "w") as handle:
                print(json.dumps({"key": key, "reader": {"prompt": version}, "verdicts": fields}), file=handle)
        fields = {"z": ["low", "stated"], "a": ["low", "implied"]}
        add("b.jsonl", "rr-81", fields)
        add("z.jsonl", "rr-20", {})
        with mock.patch.object(reading_store, "load_readings", side_effect=AssertionError):
            got, data = self.ingest()
        self.assertEqual(got.counts["reading"], (1, 1))
        self.assertEqual(data["reading"][key]["verdicts"], fields)
        add("z.jsonl", "rr-81", dict(reversed(fields.items())))
        with self.assertRaises(RuntimeError), self.store.tx() as tx:
            ingest.ingest(tx, self.seed, self.readings, self.project)
            raise RuntimeError("interrupted")
        got, _ = self.ingest()
        self.assertEqual(got.changed, [("reading.order", key)])
        self.assertEqual(self.store.reader().get("reading.order", key), ["a", "z"])
        os.remove(os.path.join(self.readings, "z.jsonl"))
        self.assertEqual(self.ingest()[0].changed, [("reading.order", key)])
        os.remove(os.path.join(self.readings, "b.jsonl"))
        self.assertEqual(self.ingest()[1], initial)

    def test_layer_deletion_and_undo_visit_only_that_layer(self):
        rel = "data/overlays/place_culture.json"
        _, original = self.ingest()
        path = os.path.join(self.project, rel)
        with open(path) as f:
            doc = json.load(f)
        with mock.patch.object(ingest, "_read", wraps=ingest._read) as read, mock.patch("bake.shared.mapxml.rooms_of", side_effect=AssertionError):
            os.remove(path)
            got, after = self.ingest()
            key = rel + "#rooms#mume:9001"
            self.assertEqual(got.changed, [("entry", key)])
            self.assertNotIn(key, after["entry"])
            self.layer({rel: doc})
            got, restored = self.ingest()
            self.assertEqual(restored, original)
            self.assertEqual(got.changed, [("entry", key)])
            self.assertEqual([call.args[0] for call in read.call_args_list], [rel, rel])

    def test_map_membership_opens_only_readings_for_new_keys_and_matches_cold(self):
        from bake.inputs import room_reading
        for rid in (2, 4, 5):
            with open(os.path.join(self.readings, "%d.jsonl" % rid), "w") as handle:
                handle.write(json.dumps({"key": "mume:900%d" % rid, "verdicts": {"a": 2, "b": 1}}) + "\n")
        self.ingest()
        renamed = [list(row) for row in ROOMS]
        renamed[2][2] = "The Shed"
        added = ROOMS + [(5, "9005", "Another Yard", (4, 0, 0), [("terrain", "FIELD")], [])]
        for n, (rooms, files) in enumerate(((renamed, []), (ROOMS, []), (added, ["5.jsonl"]), (ROOMS, []),
                                           (ROOMS[:-1], []), (ROOMS, ["4.jsonl"]), (ROOMS, []))):
            with open(self.map, "w", encoding="utf-8") as handle:
                handle.write(xml(rooms))
            map_import.fresh_seed(self.map, self.seed)
            with mock.patch.object(room_reading, "opened", wraps=room_reading.opened) as opened:
                got, _ = self.ingest()
                self.assertEqual([os.path.basename(c.args[0]) for c in opened.call_args_list], files)
                self.assertEqual(got.counts.get("reading", (0, 0))[0], len(files))
            cold = Store(os.path.join(self.tmp.name, "new%d.sqlite" % n))
            try:
                with cold.tx() as tx:
                    ingest.ingest(tx, self.seed, self.readings, self.project, say=lambda _: None)
                    for kind in ingest.INPUT_KINDS:
                        self.assertEqual(self.store.reader().all(kind), tx.all(kind), (n, kind))
            finally:
                cold.close()

    def test_rolled_back_input_changes_remain_pending(self):
        self.ingest()
        self.layer({"data/overlays/place_culture.json": {}})
        with self.assertRaises(InterruptedError), self.store.tx() as tx:
            ingest.ingest(tx, self.seed, self.readings, self.project)
            raise InterruptedError
        got, _ = self.ingest()
        self.assertEqual(got.changed, [("entry", "data/overlays/place_culture.json#rooms#mume:9001")])

    def test_rooms_and_exits_are_the_map_as_written(self):
        _got, pieces = self.ingest()
        rooms, exits = expected()
        self.assertEqual(pieces["room"], rooms)
        self.assertEqual(pieces["exit"], exits)
        self.assertEqual(pieces["cell"], {"0,0,0": ["mume:9001"], "0,1,0": ["mume:9002", "mume:9004"], "1,0,0": ["mm:3"]})

    def test_the_loaders_records_and_the_layers(self):
        got, pieces = self.ingest()
        self.assertEqual(set(pieces["room.rr"]), set(got.keys.values()))
        self.assertEqual(pieces["room.rr"]["mume:9001"]["id"], 1)
        self.assertEqual(pieces["room.rr"]["mume:9001"]["xf"]["n"], {"DOOR", "EXIT"}, "a set survives the store")
        self.assertEqual({k: v for k, v in pieces["room.pm"]["mm:3"].items() if k != "id"}, got.mm_pm[3])
        self.assertEqual(set(pieces["reading"]), {"mume:9001"})
        self.assertEqual(pieces["entry"], {
            "data/overlays/place_culture.json#rooms#mume:9001": {"culture": "elven"},
            "data/overlays/found.json#spaces#space:a": {"rooms": ["mume:9001"]},
            "data/overlays/found.json#bake#moves": "read",
            "data/overlays/regions.json#areas#Testland": {"culture": "mannish"},
            "data/overlays/regions.json#list##00000": 1, "data/overlays/regions.json#list##00001": 2,
            "data/overlays/regions.json#schema#=": 1})

    def test_the_found_facts_are_a_piece_a_room_and_one_changed_fact_changes_one_piece(self):
        facts = {"sky": {"mume:9001": "open", "mm:3": "roofed"}, "masonry": {"mume:9001": {"drawer": "shell"}}, "chamber": ["mume:9001", "mm:3"]}
        self.layer({"data/overlays/found.json": {"spaces": {}, "facts": facts}})
        _got, pieces = self.ingest()
        found = {key: value for key, value in pieces["entry"].items() if key.startswith("data/overlays/found.json#facts#")}
        self.assertEqual(found, {
            "data/overlays/found.json#facts#sky#mume:9001": "open", "data/overlays/found.json#facts#sky#mm:3": "roofed",
            "data/overlays/found.json#facts#masonry#mume:9001": {"drawer": "shell"},
            "data/overlays/found.json#facts#chamber#mume:9001": True, "data/overlays/found.json#facts#chamber#mm:3": True})
        self.assertEqual({input_view.room_named(key) for key in found}, {"mume:9001", "mm:3"})
        facts["sky"]["mm:3"] = "underground"
        facts["chamber"].remove("mm:3")
        self.layer({"data/overlays/found.json": {"spaces": {}, "facts": facts}})
        got, _ = self.ingest()
        self.assertEqual(sorted(got.changed), [("entry", "data/overlays/found.json#facts#chamber#mm:3"), ("entry", "data/overlays/found.json#facts#sky#mm:3")])

    def test_room_named_reads_the_room_of_a_rooms_entry_and_of_a_fact_entry_only(self):
        self.assertEqual(input_view.room_named("data/overlays/place_culture.json#rooms#mume:9001"), "mume:9001")
        self.assertEqual(input_view.room_named("data/overlays/found.json#facts#chamber#mm:3"), "mm:3")
        self.assertTrue(input_view.is_found_fact("data/overlays/found.json#facts#chamber#mm:3"))
        self.assertFalse(input_view.is_found_fact("data/overlays/place_culture.json#rooms#mume:9001"))
        for other in ("data/overlays/found.json#spaces#space:a", "data/overlays/regions.json#areas#Testland", "data/overlays/regions.json#facts#a#b",
                      "data/overlays/regions.json#schema#="):
            self.assertIsNone(input_view.room_named(other))
        self.assertEqual(input_view.space_named("data/overlays/layout_hand.json#spaces#space:a"), "space:a")
        self.assertIsNone(input_view.space_named("data/overlays/layout_hand.json#rooms#mume:9001"))

    def test_position_alone_never_reaches_people_or_props_but_an_older_change_survives(self):
        from bake.inputs import transform
        from bake.people import transform_people
        from bake.props import transform_props
        rel = "data/overlays/layout_hand.json"
        key = rel + "#rooms#mume:9001"

        def stamp(**fields):
            self.layer({rel: {"schema": 4, "rooms": {"mume:9001": fields} if fields else {}}})
            self.ingest()
            return self.store.reader().seq_now()

        def watched(since):
            return [step.NAME for step in (transform_people.STEP, transform_props.STEP)
                    if transform.affected(step, self.store.reader(), "entry", key, since)]

        before = stamp()
        moved = stamp(position=[2, 0, 0])
        self.assertEqual(watched(before), [])
        people = stamp(position=[2, 0, 0], materials={"culture": "men"})
        self.assertEqual(watched(moved), ["people"])
        both = stamp(position=[2, 0, 0], materials={"culture": "men"}, sky="roofed")
        self.assertEqual(watched(people), ["props"])
        stamp(position=[3, 0, 0], materials={"culture": "men"}, sky="roofed")
        self.assertEqual(watched(both), [])
        self.assertEqual(watched(before), ["people", "props"])
        stamp()
        self.assertEqual(watched(both), ["people", "props"])

    def test_people_reads_piece_and_wakes_use_room_named_and_keep_spaces_whole(self):
        from bake.inputs import transform
        from bake.people import transform_people
        self.assertFalse(transform_people.reads_piece("entry", "data/overlays/found.json#facts#chamber#mume:9001"))
        self.assertTrue(transform_people.reads_piece("entry", "data/overlays/found.json#spaces#space:a"))
        self.assertTrue(transform_people.reads_piece("entry", "data/overlays/layout_hand.json#rooms#mume:9001"))
        got, _ = self.ingest()
        with self.store.tx() as tx:
            self.assertEqual(transform_people.wakes([("entry", "data/overlays/layout_hand.json#rooms#mume:9001")], tx, got), {"mume:9001"})
            self.assertEqual(transform_people.wakes([("entry", "data/overlays/layout_hand.json#spaces#space:a")], tx, got), set(got.keys.values()))
        inc = Store(os.path.join(self.tmp.name, "people_inc.sqlite"))
        cold = Store(os.path.join(self.tmp.name, "people_cold.sqlite"))
        self.addCleanup(inc.close)
        self.addCleanup(cold.close)
        transform_people.RUN["out"] = os.path.join(self.tmp.name, "people.json")
        self.addCleanup(transform_people.RUN.__setitem__, "out", None)
        self.layer({"data/overlays/regions.json": {"schema": 4, "rooms": {}}})
        transform.run(transform_people, inc, self.seed, self.readings, self.project, say=lambda _m: None)
        self.layer({"data/overlays/regions.json": {"schema": 4, "rooms": {"mume:9001": {"region": "bree"}}}})
        counts = transform.run(transform_people, inc, self.seed, self.readings, self.project, say=lambda _m: None)
        transform.run(transform_people, cold, self.seed, self.readings, self.project, say=lambda _m: None)
        self.assertEqual(counts["woken"], 1)
        with inc.tx() as tx_inc, cold.tx() as tx_cold:
            self.assertEqual(tx_inc.all(transform_people.OUTPUT), tx_cold.all(transform_people.OUTPUT))

    def test_the_same_inputs_again_change_nothing_and_an_edit_changes_its_pieces(self):
        self.ingest()
        got, _ = self.ingest()
        self.assertEqual(got.changed, [])
        moved = [list(r) for r in ROOMS]
        moved[2][3] = (2, 0, 0)
        with open(self.map, "w", encoding="utf-8") as handle:
            handle.write(xml([tuple(r) for r in moved]))
        map_import.fresh_seed(self.map, self.seed)
        got, _ = self.ingest()
        self.assertEqual(sorted(got.changed), [("cell", "1,0,0"), ("cell", "2,0,0"), ("room", "mm:3"), ("room.pm", "mm:3"),
                                               ("room.rr", "mm:3")])

    def test_the_declared_layers_are_what_the_rooms_and_people_steps_read(self):
        """Every overlay layer and every input of the people step, each whole: a layer is per-room data, so no section of it is a step's key
        (bake/shared/manifest.py step_tables())."""
        from bake.shared import overlay_defaults as overlay
        self.assertEqual(set(ingest.LAYERS), set(overlay.DEFAULTS) | set(folk.INPUTS),
                         "the ingest holds the overlay layers and the people step's inputs, nothing else")

    def test_every_layer_the_ingest_holds_is_in_the_bakes_key(self):
        from bake import bake_inputs
        unkeyed = [rel for rel in ingest.LAYERS if rel not in bake_inputs.INPUTS]
        self.assertEqual(unkeyed, [], "a layer a step reads is an input of the bake's key (bake/shared/manifest.py INPUTS)")


if __name__ == "__main__":
    unittest.main()
