from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ROOMS_DIR = ROOT / "data" / "map" / "rooms"
PLACES_PATH = ROOT / "data" / "places" / "places.json"
ROOM_ART_PATH = ROOT / "data" / "places" / "room_art.json"
SPOILER_RE = re.compile(r"\b(secret|hidden|trap ?door|flagstone)\b", re.I)


def known_room_ids() -> set[str]:
    known: set[str] = set()
    for path in sorted(ROOMS_DIR.glob("*.txt")):
        for block in path.read_text(encoding="utf-8", errors="replace").split("\nroom "):
            lines = block.splitlines()
            if not lines:
                continue
            head = lines[0].removeprefix("room ").strip()
            if head.startswith("mume:"):
                known.add(head)
                known.add(head.removeprefix("mume:"))
            for line in lines[1:6]:
                if line.startswith("id "):
                    known.add(line[3:].strip())
                    break
    return known


class PlaceCatalogues(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.known = known_room_ids()
        cls.places = json.loads(PLACES_PATH.read_text(encoding="utf-8"))
        cls.room_art = json.loads(ROOM_ART_PATH.read_text(encoding="utf-8"))

    def test_every_place_room_and_portal_exists_in_map(self) -> None:
        for entry in self.places["places"]:
            slug = entry["slug"]
            portal = entry.get("portal_room", "")
            if portal:
                self.assertIn(portal, self.known, (slug, "portal_room", portal))
            for rid in entry.get("rooms", []):
                self.assertIn(rid, self.known, (slug, "room", rid))

    def test_every_room_art_room_exists_in_map(self) -> None:
        entries = self.room_art["entries"]
        for rid, idx in self.room_art["rooms"].items():
            self.assertIn(rid, self.known, ("room_art.rooms", rid))
            self.assertTrue(0 <= idx < len(entries), (rid, idx))
        for entry in entries:
            for rid in entry.get("rooms", []):
                self.assertIn(rid, self.known, (entry["slug"], rid))

    def test_every_catalogue_image_has_file_and_import(self) -> None:
        for doc_name, rows in (("places", self.places["places"]), ("room_art", self.room_art["entries"])):
            for row in rows:
                image = row.get("image", "")
                if not image.startswith("res://"):
                    continue
                disk = ROOT / image.removeprefix("res://")
                self.assertTrue(disk.is_file(), (doc_name, row.get("slug"), image))
                self.assertTrue(Path(str(disk) + ".import").is_file(), (doc_name, row.get("slug"), image))

    def test_places_have_no_spoiler_words(self) -> None:
        for entry in self.places["places"]:
            self.assertIsNone(SPOILER_RE.search(json.dumps(entry)), entry["slug"])


if __name__ == "__main__":
    unittest.main()
