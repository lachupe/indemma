import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CRYPT = {
    60224: "mume:5953123", 60225: "mume:12142316", 60227: "mume:5988992", 60229: "mume:16035042",
    60230: "mume:14536636", 60232: "mume:7881001", 60233: "mm:60233", 60832: "mm:60832",
}


class TheBlackCryptStaysBlackStone(unittest.TestCase):
    def test_each_room_of_the_crypt_is_given_black_rock_by_hand(self):
        rooms = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertEqual({}, {rid: rooms.get(key, {}).get("wall_kit") for rid, key in CRYPT.items()
                              if rooms.get(key, {}).get("wall_kit") != "finish_black_rock"})


if __name__ == "__main__":
    unittest.main()
