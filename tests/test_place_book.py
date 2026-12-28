import json
import re
import unittest
from pathlib import Path

from bake.shared import map_seed, paths

ROOT = Path(__file__).resolve().parents[1]


class PlaceBookTest(unittest.TestCase):
    def test_room_art_links_and_imports(self):
        art = json.loads((ROOT / "data/places/room_art.json").read_text(encoding="utf-8"))
        rooms = {str(room.id) for room in map_seed.read_cached(paths.seed_dir()).rooms}
        for room, index in art["rooms"].items():
            self.assertIn(room, rooms)
            self.assertTrue(0 <= index < len(art["entries"]))
            self.assertIn(room, art["entries"][index]["rooms"])
        for index, entry in enumerate(art["entries"]):
            self.check_image(entry)
            for room in entry["rooms"]:
                self.assertEqual(art["rooms"][room], index)

    def check_image(self, entry):
        image = entry["image"]
        self.assertTrue(image.startswith(("res://assets/places/", "res://assets/zones/places/")))
        disk = ROOT / image.removeprefix("res://")
        self.assertTrue(disk.is_file(), image)
        self.assertTrue(Path(str(disk) + ".import").is_file(), image)

    def test_place_links_and_illustrations(self):
        book = json.loads((ROOT / "data/places/places.json").read_text(encoding="utf-8"))
        self.assertEqual(book["schema"], 2)
        rooms = {room.key: room for room in map_seed.read_cached(paths.seed_dir()).rooms}
        spaces_by_key = json.loads((ROOT / "data/overlays/found.json").read_text(encoding="utf-8"))["bake"]["spaces"]
        slugs, members, spaces, approaches = set(), set(), set(), set()
        for entry in book["places"]:
            slug = entry["slug"]
            with self.subTest(place=slug):
                self.assertTrue(slug and entry["name"].strip() and entry["credit"].strip())
                self.assertNotIn(slug, slugs)
                slugs.add(slug)
                self.assertTrue(entry["text"] and all(line.strip() for line in entry["text"]))
                self.check_image(entry)
                self.assertNotRegex(" ".join([entry["name"], *entry["text"]]), re.compile(r"\b(secret|hidden|trap ?door|flagstone)\b", re.I))
                space = entry.get("space")
                if space:
                    self.assertNotIn(space, spaces)
                    self.assertIn(space, spaces_by_key)
                    spaces.add(space)
                self.assertTrue(space or entry["rooms"])
                for key in entry.get("rooms", []):
                    self.assertIn(key, rooms)
                    if space:
                        self.assertIn(str(rooms[key].id), spaces_by_key[space]["rooms"])
                    self.assertNotIn(key, members)
                    members.add(key)
                for approach in entry.get("approaches", []):
                    origin, direction, target = approach["room"], approach["dir"], approach["to"]
                    self.assertNotIn((origin, direction), approaches)
                    approaches.add((origin, direction))
                    self.assertIn(origin, rooms)
                    self.assertIn(target, entry["rooms"])
                    ways = [way for way in rooms[origin].exits if way.dir == direction]
                    self.assertEqual(len(ways), 1)
                    self.assertEqual([int(dest) for dest in ways[0].to], [rooms[target].id])
                    self.assertNotIn("HIDDEN", ways[0].flags + ways[0].door_flags)
                    if space:
                        portals = spaces_by_key[space]["portals"]
                        self.assertIn(
                            (str(rooms[origin].id), direction, str(rooms[target].id)),
                            [(p["room"], p["dir"], p["to"]) for p in portals],
                        )
