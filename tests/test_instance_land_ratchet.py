"""FEAT.231 ratchet, at 0: a frame the bake gave a land (FrameLand) has its ground and water from it. Counted over src/:
  surround_sea       a line of src/runtime/world/instance_surround.gd that decides the surround's sea (SeaLevel.open_water( / sea_sides( /
                     sea_level( / the gathered `has_sea`) without a mention of the gathered `state["land"]` on it or the 4 lines before:
                     a frame with a land would get a sea of the words'
  sea_words_readers  SeaLevel.sea_words( read anywhere but sea_level.gd itself and the world's branch of RoomFloor.sea_look(): no runtime
                     sea-from-words for a framed room
A rule of the old ways (a forbidding scan), not a count of today's map. That the surround lays no ground of its own over a frame
with a land is a behaviour check of tests/instance_sea_smoke.gd (the Grey Havens)."""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SURROUND = os.path.join(ROOT, "src", "runtime", "world", "instance_surround.gd")
SEA_LEVEL = os.path.join("tools", "found_gd", "ground", "sea_level.gd")
SEA_LOOK = os.path.join("src", "shared", "rooms", "ground_input.gd")
DECIDES_SEA = re.compile(r"SeaLevel\.(open_water|sea_sides|sea_level)\(|state\[\"has_sea\"\]\)\s*(and|:)")


def lines_of(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read().splitlines()


def surround_sea_violations():
    lines = lines_of(SURROUND)
    found = []
    for n, line in enumerate(lines):
        if line.lstrip().startswith("#") or not DECIDES_SEA.search(line):
            continue
        near = "\n".join(lines[max(0, n - 4):n + 1])
        if 'state["land"]' in near:
            continue
        found.append(n + 1)
    return found


def sea_words_readers():
    found = []
    for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
        for name in files:
            path = os.path.join(base, name)
            rel = os.path.relpath(path, ROOT)
            if not name.endswith(".gd") or rel == SEA_LEVEL:
                continue
            for n, line in enumerate(lines_of(path)):
                if "sea_words(" in line and not line.lstrip().startswith("#") and "SeaLevel.sea_words(" in line:
                    found.append((rel, n + 1))
    return found


class InstanceLandRatchet(unittest.TestCase):
    def test_surround_sea_only_where_no_land(self):
        # The wreck's and a ship's sea (one-storey frames, FIX.74, MAPEDIT.6) are named by their frame, not by a land: allowed by the 4-line window
        # naming `is_wreck(` / `is_ship(`.
        lines = lines_of(SURROUND)
        bad = [n for n in surround_sea_violations() if not re.search(r"is_wreck\(|is_ship\(", "\n".join(lines[max(0, n - 7):n]))]
        self.assertEqual(bad, [], "instance_surround.gd decides a sea for a frame that may have a land, lines %s" % bad)

    def test_no_runtime_sea_from_words_for_framed_rooms(self):
        readers = [(rel, n) for rel, n in sea_words_readers() if rel != SEA_LOOK]
        self.assertEqual(readers, [], "SeaLevel.sea_words( is read outside sea_level.gd and MapTerrain's world branch: %s" % readers)

if __name__ == "__main__":
    unittest.main()
