# tier: fast
import glob
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import land_first_tiles as ft  # noqa: E402

TILE_CELLS = 16


def rooms_at():
    found, at = {}, None
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "map", "rooms", "*.txt"))):
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("id "):
                    at = line.split()[1]
                elif line.startswith("coord ") and at is not None:
                    _word, x, y, z = line.split()
                    found[at] = (int(x), int(y), int(z))
    return found


def tile_of(x, y):
    return x // TILE_CELLS, (-y) // TILE_CELLS


def line_cluster(tiles):
    xs, ss = {x for x, _ in tiles}, {s for _, s in tiles}
    return (len(xs) == 3 and len(ss) == 1 and max(xs) - min(xs) == 2) or (len(ss) == 3 and len(xs) == 1 and max(ss) - min(ss) == 2)


def square_cluster(tiles):
    xs, ss = {x for x, _ in tiles}, {s for _, s in tiles}
    return len(tiles) == 4 and len(xs) == 2 and len(ss) == 2 and max(xs) - min(xs) == 1 and max(ss) - min(ss) == 1


class Places(unittest.TestCase):
    def test_twelve_tiles_in_at_most_four_clusters_of_three_in_a_line_or_a_square(self):
        tiles = [tile for cluster in ft.CLUSTERS.values() for tile in cluster["tiles"]]
        self.assertEqual(len(tiles), 12)
        self.assertEqual(len(set(tiles)), 12)
        self.assertLessEqual(len(ft.CLUSTERS), 4)
        for name, cluster in ft.CLUSTERS.items():
            self.assertTrue(line_cluster(cluster["tiles"]) or square_cluster(cluster["tiles"]), name)

    def test_every_camera_room_stands_on_land_in_a_tile_of_its_cluster(self):
        rooms = rooms_at()
        for name, cluster in ft.CLUSTERS.items():
            for label, room, _pitch, _size in cluster["views"]:
                x, y, z = rooms[room]
                self.assertEqual(z, 0, "%s %s" % (name, label))
                self.assertIn(tile_of(x, y), cluster["tiles"], "%s %s" % (name, label))
            self.assertIn(tile_of(*rooms[cluster["round"]][:2]), cluster["tiles"], name)

    def test_each_cluster_has_a_close_a_middle_a_high_and_a_map_view(self):
        text = "\n".join(ft.view_lines())
        for name, cluster in ft.CLUSTERS.items():
            labels = {label for label, *_ in cluster["views"]}
            self.assertTrue({"close", "middle", "high"} <= labels, name)
            self.assertIn("#view %s-map:" % name, text)

    def test_the_second_set_holds_at_most_twelve_tiles_and_fourteen_views_on_land_of_its_tiles(self):
        rooms = rooms_at()
        tiles = [tile for cluster in ft.SECOND.values() for tile in cluster["tiles"]]
        self.assertEqual(len(tiles), len(set(tiles)))
        self.assertLessEqual(len(tiles), 12)
        self.assertLessEqual(sum(len(cluster["views"]) for cluster in ft.SECOND.values()), 14)
        for name, cluster in ft.SECOND.items():
            for label, room, *_rest in cluster["views"]:
                x, y, z = rooms[room]
                self.assertEqual(z, 0, "%s %s" % (name, label))
                self.assertIn(tile_of(x, y), cluster["tiles"], "%s %s" % (name, label))

    def test_a_secret_way_is_seen_unfound_before_it_is_found_after_every_other_view(self):
        lines = ft.view_lines("second")
        asked = [line for line in lines if line.startswith("#discovery ")]
        self.assertEqual(asked, ["#discovery unfound", "#discovery found"])
        self.assertEqual(sum(line.startswith("#view ") for line in lines[lines.index(asked[0]):]), 2)


if __name__ == "__main__":
    unittest.main()
