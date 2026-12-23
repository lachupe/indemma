"""The seat on the final land (release step 8s, bake/ways/seat_pieces.py): the ground ends are decided again in Python on the final land's
layout, only they are seated, and every end's heights are reckoned over the records through the cave shell with the seated ends laid in.
Per edit (ADR 0328: "all steps support per-edit processing"), a run decides again only the rooms whose reads an edit touched, on the store's
one per-piece mechanism (way_seat_reads, writer way_seat), and its pieces are a fresh store's whole run's.

    python3 -m unittest tests.test_way_seat
"""
import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import baked_layout, land_layout  # noqa: E402
from bake.shared import piece_runner  # noqa: E402
from bake.tools import room_facts_fixture  # noqa: E402
from bake.ways import land_ways, placed_ways, seat_pieces, seat_queue, way_heights, way_records  # noqa: E402
from tests.test_way_trace import forced_whole, made_up, on_workers, pool_runs, reshaped, run, sampling, stage_of, store_in, with_other_point_token, without_checked  # noqa: E402


def seat(store, folder, given, final=None):
    final = final or given
    run(store, folder, given)
    land_ways.put(store, stage_of(final), baked_layout.SEAT)
    shell = way_records.taken(store, "shell")
    said = []
    with store.tx() as tx:
        ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, final["land"]), {}, baked_layout.SEAT)
        made = seat_queue.decided(tx, ways, copy.deepcopy(shell["ends"]), said.append)
        whole = whole_seat(ways, shell["ends"])
    return made, whole, shell, said


def whole_seat(ways, shell_ends):
    rooms = list(ways.w.catalogue.keys)
    ground = {}
    for rid in placed_ways.ordered(rooms):
        own = {d: e for d, e in ways.records(rid).items() if e.get("ground")}
        if own:
            ground[rid] = own
    laid = {k: dict(room) for k, room in shell_ends.items()}
    for rid, own in ground.items():
        laid.setdefault(rid, {}).update(own)
    return {seat_pieces.SEAT: ground, seat_pieces.HEIGHT: way_heights.of_records(ways.laid, set(rooms), ways.far, laid)}


def pieces(store):
    with store.tx() as tx:
        return {kind: tx.all(kind) for kind in seat_pieces.KINDS + (seat_pieces.READS,)}


class Seat(unittest.TestCase):
    def test_only_the_ground_ends_are_seated_and_the_heights_are_the_whole_maps(self):
        store, folder = store_in(self)
        _made, whole, _shell, said = seat(store, folder, made_up())
        held = pieces(store)
        self.assertTrue(whole[seat_pieces.SEAT] and whole[seat_pieces.HEIGHT])
        self.assertTrue(all(end.get("ground") for own in held[seat_pieces.SEAT].values() for end in own.values()))
        self.assertEqual(held[seat_pieces.SEAT], whole[seat_pieces.SEAT])
        self.assertEqual(held[seat_pieces.HEIGHT], whole[seat_pieces.HEIGHT])
        self.assertTrue(any(line.startswith("piece runner: way_ends") for line in said))
        self.assertTrue(any(line.startswith("way records: 2 ends over the ground seated on the final land") for line in said))

    def test_the_shells_records_are_not_changed(self):
        store, folder = store_in(self)
        given = made_up()
        run(store, folder, given)
        land_ways.put(store, stage_of(given), baked_layout.SEAT)
        shell = way_records.taken(store, "shell")
        before = copy.deepcopy(shell["ends"])
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, baked_layout.SEAT)
            seat_queue.decided(tx, ways, shell["ends"], lambda _m: None)
        self.assertEqual(shell["ends"], before)


class OnlyEqualsWhole(unittest.TestCase):
    def test_a_whole_run_over_kept_reads_of_an_older_shape_equals_a_fresh_run(self):
        for shape in (without_checked, with_other_point_token):
            with self.subTest(shape=shape.__name__):
                store, folder = store_in(self)
                given = made_up()
                seat(store, folder, given)
                reshaped(store, seat_pieces.READS, seat_pieces.BY, shape)
                with forced_whole():
                    made, _whole, _shell, _said = seat(store, folder, given)
                self.assertEqual(made.woken, set(given["rooms"]))
                fresh, fresh_folder = store_in(self)
                seat(fresh, fresh_folder, given)
                self.assertEqual(pieces(store), pieces(fresh))

    def edited(self, edit, final_only=False):
        store, folder = store_in(self)
        given = made_up()
        first, _whole, _shell, _said = seat(store, folder, given)
        self.assertEqual(first.woken, set(given["rooms"]))
        after = copy.deepcopy(given)
        edit(after)
        made, whole, _shell, _said = seat(store, folder, given if final_only else after, after)
        fresh, fresh_folder = store_in(self)
        seat(fresh, fresh_folder, given if final_only else after, after)
        self.assertEqual(pieces(store), pieces(fresh))
        held = pieces(store)
        self.assertEqual(held[seat_pieces.SEAT], whole[seat_pieces.SEAT])
        self.assertEqual(held[seat_pieces.HEIGHT], whole[seat_pieces.HEIGHT])
        return made.woken

    def test_the_seat_samples_the_land_and_decides_on_the_pool(self):
        store, folder = store_in(self)
        given = made_up()
        run(store, folder, given)
        since = len(piece_runner.RUNS)
        with sampling() as sample:
            made, _whole, _shell, _said = seat(store, folder, given)
            self.assertEqual(sample.call_count, 2)
            self.assertTrue(any(token.startswith("land_at:") for token in sample.call_args.args[1]))
        self.assertEqual(pool_runs(since)[-1][1], len(made.woken))

    def test_one_and_several_workers_put_equal_pieces(self):
        held = []
        for count in (1, 3):
            store, folder = store_in(self)
            with on_workers(count):
                seat(store, folder, made_up())
            held.append(pieces(store))
        self.assertTrue(held[0][seat_pieces.SEAT])
        self.assertEqual(*held)

    def test_a_run_with_nothing_edited_decides_no_room(self):
        self.assertEqual(self.edited(lambda given: None), set())

    def test_a_rooms_words_wake_the_room_and_its_partner_only(self):
        def edit(given):
            given["rooms"]["2"]["name"] = "A dusty loft"
        self.assertEqual(self.edited(edit), {"1", "2"})

    def test_a_move_on_the_final_land_only_wakes_the_rooms_that_read_it(self):
        def edit(given):
            given["centres"]["4"] = [6.3, 0.2]
        self.assertEqual(self.edited(edit, final_only=True), {"3", "4"})

    def test_the_final_land_under_a_ground_way_wakes_its_pair_only(self):
        def edit(given):
            given["land"]["rows"] = [[max(0.0, min(2.0, float(x - 4) * 1.5)) for x in range(-2, 13)] for _ in range(5)]
        self.assertEqual(self.edited(edit, final_only=True), {"3", "4"})

    def test_a_far_floor_on_the_final_land_reheights_its_partner(self):
        def edit(given):
            given["floors"]["4"] = 2.5
        self.assertEqual(self.edited(edit, final_only=True), {"3", "4"})

    def test_a_way_the_first_land_moved_reheights_the_rooms_that_read_its_end(self):
        def edit(given):
            given["centres"]["2"] = [0.3, 0.2]
        self.assertEqual(self.edited(edit), {"1", "2"})

    def test_a_room_gone_takes_its_pieces_and_wakes_its_neighbours_only(self):
        def edit(given):
            del given["rooms"]["5"]
            del given["rooms"]["3"]["exits"]["north"]
        self.assertTrue(self.edited(edit).isdisjoint({"1", "2"}))


class FarEnds(unittest.TestCase):
    def test_a_rooms_heights_read_its_far_end_by_value(self):
        store, folder = store_in(self)
        seat(store, folder, made_up())
        self.assertIn("end:2", pieces(store)[seat_pieces.READS]["1"]["checked"])

    def test_a_room_whose_far_ground_end_was_seated_other_is_decided_again(self):
        store, folder = store_in(self)
        given = made_up()
        seat(store, folder, given)
        with store.tx() as tx:
            held = tx.get(seat_pieces.READS, "4")
            tx.put(seat_pieces.READS, "4", dict(held, read=[], checked={"end:3": tx.get(seat_pieces.READS, "3")["checked"]["end:3"]}), seat_pieces.BY)
        after = copy.deepcopy(given)
        after["centres"]["3"] = [4.3, -0.2]
        made, _whole, _shell, _said = seat(store, folder, given, after)
        self.assertEqual(made.woken, {"3", "4"})

    def test_a_ground_flag_change_in_way_end_wakes_that_room(self):
        store, folder = store_in(self)
        given = made_up()
        seat(store, folder, given)
        shell = way_records.taken(store, "shell")
        flipped = copy.deepcopy(shell["ends"])
        flipped["1"]["up"] = dict(flipped["1"]["up"], ground=True)
        with store.tx() as tx:
            ways = land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, baked_layout.SEAT)
            made = seat_queue.seated(tx, ways, flipped, False)
        self.assertIn("1", made.woken)

    def test_seat_with_nothing_changed_skips_laid_out_and_world_edit_reruns_it(self):
        import json
        from unittest import mock
        store, folder = store_in(self)
        given = made_up()
        run(store, folder, given)
        world_dir = os.path.join(folder, "world")
        os.makedirs(world_dir)
        with open(os.path.join(world_dir, "world.json"), "w", encoding="utf-8") as handle:
            json.dump({"box": {}}, handle)
        laid_calls = []
        def fake_laid_out(st, map_folder, world, say=print, stage=baked_layout.SEAT, mode=seat_pieces.STEP):
            laid_calls.append(world)
            land_ways.put(st, stage_of(given), stage)
            return "made"
        def fake_ways_of(tx, made, stage=baked_layout.SEAT):
            return land_ways.ways_on(tx, room_facts_fixture.world_of(given), land_layout.SampledLand(folder, given["land"]), {}, stage)
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            first = seat_queue.seat(store, folder, world_dir, say=lambda _m: None)
            self.assertEqual(len(laid_calls), 1)
            with store.tx() as tx:
                tx.put("entry", "data/overlays/found.json#facts#chamber#1", True, "inputs")
            second = seat_queue.seat(store, folder, world_dir, say=lambda _m: None)
            self.assertEqual(second, first)
            self.assertEqual(len(laid_calls), 1)
            with open(os.path.join(world_dir, "world.json"), "w", encoding="utf-8") as handle:
                json.dump({"box": {"x": 1}}, handle)
            with mock.patch.object(seat_queue, "decided", side_effect=ValueError("boom")):
                with self.assertRaises(ValueError):
                    seat_queue.seat(store, folder, world_dir, say=lambda _m: None)
            self.assertEqual(len(laid_calls), 2)
            seat_queue.seat(store, folder, world_dir, say=lambda _m: None)
            self.assertEqual(len(laid_calls), 3)
        cold, cold_folder = store_in(self)
        run(cold, cold_folder, given)
        with mock.patch.object(land_ways, "laid_out", side_effect=fake_laid_out), \
                mock.patch.object(land_ways, "ways_of", side_effect=fake_ways_of):
            seat_queue.seat(cold, cold_folder, world_dir, say=lambda _m: None)
        self.assertEqual(pieces(store), pieces(cold))


if __name__ == "__main__":
    unittest.main()
