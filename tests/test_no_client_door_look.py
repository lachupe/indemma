"""The client decides no door's look (FEAT.217; the user, 2026-11-09: "Bake should decide how the door looks, which frame etc it is,
which material... Game and runtime decide the STATE of the door"). The bake writes each door's look record (edges.json.gz
`doors[face]`: leaf, material, frame, size); src/runtime builds exactly that and decides only open, closed, locked, broken, found.
So no src/runtime file may name the deciders of a door's look (MapPresentation.door_look() and its family, EdgeWays.look_on(), the
readings of RoomFacts, WallKitRule.look_leaf(), RoomDoors.made_on()'s helpers), nor read a door's name or a room's description for it.

A RATCHET while the client half is not landed: tests/client_door_look_ratchet.json holds today's count per file; a file above its
count fails, one below it fails too ("lower it": the count only goes down), and the file reaches 0 (and leaves the json) when the
client half lands. `--counts` prints the current counts per file and pattern; `--lower-ratchet` writes the lower counts in (refused if
one rose).

    python3 -m unittest tests.test_no_client_door_look
    python3 tests/test_no_client_door_look.py --counts
"""
import glob
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNTIME = os.path.join(ROOT, "src", "runtime")
RATCHET = os.path.join(ROOT, "tests", "client_door_look_ratchet.json")

# names of the deciders; a comment counts (the old rules are not described as live)
CALLS = ("door_look(", "look_on(", "loose_look(", "family_on(", "family_between(", "door_family(", "material_door(", "stone_door(",
         "door_wall(", "ground_door(", "built_look(", "growth_look(", "door_named(", "says_made(", "door_called(", "stated_leaf(",
         "cover_of(", "hidden_cover(", "words_look(", "hidden_look(", "arch_reading(", "arch_word(", "way_reading(", "way_sentences(",
         "door_faces(", "look_leaf(", "heap_named(", "log_size(", "door_model(",
         # the review of 2026-11-10 (items 4, 5): the entrance model, a furniture piece, a cloth and a mine, all read from words
         "look_of(", "fort_door(", "furniture_piece(", "cloth_mesh(", "cloth_material(", "mine(")
OTHER = ("DoorLook.", "PlaceFronts.look_of", 'WordLists.rx("map_presentation.', 'WordLists.rx("entrance_models.', "EntranceModels.look_of(", "CURTAIN_NAMES", "RoomFacts.any_of(")
PATTERNS = {name: re.compile((r"(?<![A-Za-z0-9_])" if name[0].isalpha() else "") + re.escape(name)) for name in CALLS + OTHER}
# a name other files use for unrelated things (GrowthDoorway.look_of, NotableMobs.look_of, ...): counted in its own file only
# (elsewhere the entrance's is named EntranceModels.look_of(), in OTHER)
OWN_FILE_ONLY = {"look_of(": "entrance_models.gd"}
PATTERNS["look_of("] = re.compile(r"(?<![A-Za-z0-9_.])look_of\(")
# the words of a room or its exit, read for a door's look: in the room builders and the world only
WORDS = {'"door_name"': re.compile(r'"door_name"'), '"description"': re.compile(r'"description"')}
WORD_FOLDERS = (os.path.join("src", "runtime", "rooms"), os.path.join("src", "runtime", "world"))
# Narrowed to door code (the coordinator, 2026-11-09): a room's description read for props or terrain is FEAT.221's, not a
# door's look. A file is door code when its name says it builds a door or a way: door, arch, front, mouth, hole, opening,
# portal, exit, way.
DOOR_FILE = re.compile(r"(door|arch|front|mouth|hole|opening|portal|exit|way|entrance)[a-z_]*\.gd$")


def count_text(text, rel):
    """{pattern: lines holding it} for one file's text."""
    out = {}
    for line in text.splitlines():
        for name, rx in PATTERNS.items():
            if name in OWN_FILE_ONLY and not rel.endswith(OWN_FILE_ONLY[name]):
                continue
            if rx.search(line):
                out[name] = out.get(name, 0) + 1
        if rel.startswith(WORD_FOLDERS) and DOOR_FILE.search(os.path.basename(rel)):
            for name, rx in WORDS.items():
                if rx.search(line):
                    out[name] = out.get(name, 0) + 1
    return out


def count_files():
    """{relative path: {pattern: lines}} over src/runtime, files with a hit only."""
    out = {}
    for path in sorted(glob.glob(os.path.join(RUNTIME, "**", "*.gd"), recursive=True)):
        rel = os.path.relpath(path, ROOT)
        with open(path, encoding="utf-8") as handle:
            hits = count_text(handle.read(), rel)
        if hits:
            out[rel] = hits
    return out


def totals(by_file):
    return {rel: sum(hits.values()) for rel, hits in by_file.items()}


def load():
    with open(RATCHET) as handle:
        return json.load(handle)["files"]


class NoClientDoorLook(unittest.TestCase):
    def test_no_file_above_its_ceiling(self):
        now, allowed = totals(count_files()), load()
        over = [f"{rel}: {n} > {allowed.get(rel, 0)}" for rel, n in sorted(now.items()) if n > allowed.get(rel, 0)]
        print("client door looks over:", over, file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)

    def test_ceilings_are_not_loose(self):
        now, allowed = totals(count_files()), load()
        loose = [f"{rel}: {now.get(rel, 0)} < {n}" for rel, n in sorted(allowed.items()) if now.get(rel, 0) < n]
        print("client door looks fell:", loose, file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)

    def test_the_lint_sees_a_planted_line(self):
        for line in ("var look = MapPresentation.door_look(a, b)", "x = EdgeWays.look_on(c, o, id, 1)", "var m = DoorLook.of(f)"):
            self.assertTrue(count_text(line, "src/runtime/rooms/x_doors.gd"), line)
        self.assertTrue(count_text('var n = str(entry.get("door_name", ""))', "src/runtime/rooms/x_doors.gd"))
        self.assertFalse(count_text('var n = str(entry.get("door_name", ""))', "src/runtime/hud/x.gd"), "labels are allowed elsewhere")
        self.assertFalse(count_text("var look = delayed_door_look_x(a)", "src/runtime/rooms/x_doors.gd"))
        self.assertFalse(count_text('var d = room.get("description", "")', "src/runtime/rooms/prop_looks.gd"), "props are FEAT.221's")
        self.assertTrue(count_text('var d = room.get("description", "")', "src/runtime/rooms/place_fronts.gd"))


def main(argv):
    by_file = count_files()
    if "--counts" in argv:
        for rel, hits in by_file.items():
            print(f"{rel}: {sum(hits.values())}  " + ", ".join(f"{k} {v}" for k, v in sorted(hits.items())))
        print(f"total {sum(totals(by_file).values())} in {len(by_file)} files")
        return 0
    if "--lower-ratchet" in argv:
        now = totals(by_file)
        old = load() if os.path.exists(RATCHET) else {}
        rose = [rel for rel, n in now.items() if rel in old and n > old[rel]]
        if rose:
            print("refused, above the ratchet: " + ", ".join(rose))
            return 1
        merged = {rel: n for rel, n in now.items() if rel not in old or n <= old[rel]}
        with open(RATCHET, "w") as handle:
            json.dump({"_what": "tests/test_no_client_door_look.py: lines per src/runtime file naming a door-look decider; may only go down, 0 when "
                       "FEAT.217's client half has landed (python3 tests/test_no_client_door_look.py --lower-ratchet)",
                       "files": dict(sorted(merged.items()))}, handle, indent=1)
            handle.write("\n")
        return 0
    unittest.main(argv=[argv[0]] + argv[1:])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
