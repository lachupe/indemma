import unittest

from bake.coarse_plan import plan_world as pw
from bake.inputs import spaces
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests.test_side_frames import closed, decoded, fact, land_result, level_support


class AloftTreesClearBelow(unittest.TestCase):
    def tearDown(self):
        sk.use({"edges": []})

    def test_upper_storey_aloft_room_is_excluded_from_land_pass(self):
        rows = {
            "ground": {"floor": 3.5, "core": [0, 1, 0, 1]},
            "tree1": {"floor": 9.2, "storey": 1},
            "tree2": {"floor": 13.8, "storey": 2},
            "ground_tree": {"floor": 5.0, "core": [2, 3, 0, 1]},
        }
        off = spaces.off_land(rows)
        self.assertEqual(off, {"tree1", "tree2"})
        floors = spaces.land_floors(spaces.drawn_floors(rows), {}, off)
        self.assertEqual(set(floors), {"ground", "ground_tree"})

    def test_upper_storey_aloft_canopy_lays_on_its_own_storey_not_storey_0(self):
        rooms = {
            "ground": dict(fact("FIELD"), x=10, y=5, z=0, floor=3.5),
            "tree1": dict(fact("FOREST"), x=10, y=5, z=1, floor=9.2),
            "tree2": dict(fact("FOREST"), x=10, y=5, z=2, floor=13.8),
        }
        world = pw.make_world(rooms)
        world.update(aloft={"tree1", "tree2"}, small=set(), open_world=True, over={})
        edges = [closed(r, s) for r in ("tree1", "tree2") for s in ("north", "east", "south", "west")]
        storeys = {"tree1": 1, "tree2": 2}
        framed = sf.world_storeys(world, storeys, edges, level_support(3.5))
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual(sorted((f["frame"], f["storey"]) for f in framed), [("", 1), ("", 2)])

        for f in framed:
            rid = "tree1" if f["storey"] == 1 else "tree2"
            res = f["result"]
            self.assertEqual(sorted(res["course"]), sorted("%s:%s|" % (rid, s) for s in ("north", "east", "south", "west")))
            rel_floor = rooms[rid]["floor"] - f["storey"] * sf.LEVEL_HEIGHT
            for key in res["course"]:
                ps = res["pieces"][key]
                self.assertTrue(ps, key)
                self.assertTrue(all(p.mesh in ("crown", "limb") for p in ps), key)
                self.assertTrue(all(p.z > rel_floor for p in ps), key)

        head, rec = decoded(sp.encode(land_result(), framed))
        self.assertEqual(head["frames"], [""])
        canopy_meshes = {head["meshes"].index(m) for m in ("crown", "limb") if m in head["meshes"]}
        self.assertTrue(canopy_meshes)
        st0_canopy = []
        st1_canopy = []
        st2_canopy = []
        for t in head["tiles"]:
            first, count, frame, storey = t[2], t[3], t[4], t[5]
            self.assertEqual(frame, 0)
            for idx in range(first, first + count):
                if int(rec["mesh"][idx]) in canopy_meshes:
                    edge_key = head["edges"][int(rec["edge"][idx])]
                    if storey == 0:
                        st0_canopy.append(edge_key)
                    elif storey == 1:
                        st1_canopy.append(edge_key)
                    elif storey == 2:
                        st2_canopy.append(edge_key)
        self.assertEqual(st0_canopy, [])
        self.assertTrue(st1_canopy and all(k.startswith("tree1:") for k in st1_canopy))
        self.assertTrue(st2_canopy and all(k.startswith("tree2:") for k in st2_canopy))

    def test_side_compose_does_not_keep_off_storey_aloft_rooms_on_land(self):
        import inspect
        for fn in (sc.land_world, sc.planned, sc.write_plan, sc.main):
            src = inspect.getsource(fn)
            self.assertNotIn("cn.aloft_rooms()", src)


if __name__ == "__main__":
    unittest.main()
