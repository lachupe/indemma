# reads: world
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.edges import step as edge_step  # noqa: E402
from tools.house_lab import laid_town, plot_houses  # noqa: E402


class Today(unittest.TestCase):
    def test_every_house_of_the_layout_solved_now_is_built_before_a_bake_asks_for_it(self):
        today, note = plot_houses.needed(), " (who built a room and how wide its doorways are is read from the last bake's data/world)"
        self.assertTrue(today.plots)
        stored = plot_houses.stored(plot_houses.OUT)
        self.assertEqual(sorted(today.plots - stored), [], "build them: python3 -m tools.house_lab.plot_houses NAME..." + note)
        self.assertEqual(sorted(stored - today.plots), [], "data/house_kit/plots holds houses no room uses: delete them")
        self.assertEqual(sorted(today.fitted - plot_houses.stored(plot_houses.OUT.parent / "plain")), [], "build them: python3 tools/house_lab/plain_houses.py NAME..." + note)

    def test_a_door_that_a_house_model_gave_is_named_as_the_edge_step_cuts_it_once_the_model_is_gone(self):
        frames = tuple(sorted(plot_houses.planned()[1]))
        _made, world = laid_town.laid()
        held = laid_town.records_over(world)
        last = laid_town.way_records.read_sides(laid_town.way_records.path_in(laid_town.WORLD))
        ways = {made["key"]: made for made in held.paired()}
        for key, row in laid_town.laid_out(frames)[1].items():
            rooms = {face["room"] for face in row["faces"].values()}
            if any(laid_town.model_gone(held.step, face, rooms) for face in last[key]["faces"].values()):
                own = edge_step.row_of(held, ways[key])["faces"]
                for name, face in row["faces"].items():
                    self.assertEqual([face["window"][side] for side in ("width", "height")], [own[name]["window"][side] for side in ("width", "height")], (key, name))

    def test_only_a_kit_house_that_is_gone_gives_its_door_up(self):
        old, new = (laid_town.kit_house.FOLDER + name for name in ("old.json", "new.json"))
        for drawn, stands, wide in ((old, old, 1.5), (old, new, 2.75), (old, "", 2.75), ("res://assets/gate.glb", "", 1.5), ("res://assets/portal.glb", new, 1.5)):
            faces = {"a": {"room": "1", "model": {"file": drawn}, "window": {"width": 1.5, "height": 2.7}}, "b": {"room": "2", "window": {"width": 1.5, "height": 2.7}}}
            sides = {"way": {"faces": faces}}
            with mock.patch.object(laid_town.houses, "record_of", lambda _step, room, stands=stands: {"model": stands} if room == "2" and stands else {}):
                laid_town.own_doorways(None, {"way": {"doorway": {"opening": {"width": 2.75, "height": 3.4}}}}, sides)
            self.assertEqual([face["window"]["width"] for face in faces.values()], [wide, wide], (drawn, stands))


if __name__ == "__main__":
    unittest.main()
