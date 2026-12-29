import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def words(path: str, pattern: str) -> list[str]:
    found = re.search(pattern, (ROOT / path).read_text(encoding="utf-8"), re.MULTILINE)
    return re.findall(r'"([^"]+)"', found.group(1)) if found else []


class WalkedPieces(unittest.TestCase):
    def test_client_and_bake_walk_the_same_pieces(self) -> None:
        bake = words("bake/ways/way_records.py", r"^WALKED_PIECES = \((.*)\)$")
        client = words("src/runtime/rooms/cave_secret_faces.gd", r"^const WALKED_PIECES: Array\[String\] = \[(.*)\]$")
        self.assertTrue(bake)
        self.assertEqual(bake, client)


if __name__ == "__main__":
    unittest.main()
