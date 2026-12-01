"""tools/capture_review.py: captures grouped by entry, lines proposed as patterns, known outcomes and
prompts left out, GMCP keys listed, and the wishlist's statuses changed only with --write."""
import contextlib
import importlib.util
import io
import json
import os
import re
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location("capture_review", os.path.join(ROOT, "tools", "capture_review.py"))
capture_review = importlib.util.module_from_spec(spec)
spec.loader.exec_module(capture_review)


class CaptureReview(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.live = os.path.join(self.dir.name, "live")
        os.makedirs(self.live)
        self.wishlist = os.path.join(self.dir.name, "wishlist.json")
        with open(self.wishlist, "w") as listed:
          json.dump({"about": "test", "entries": [
            {"id": "search-exit-found", "need": "What a search that finds an exit says.", "do": "search",
             "trigger": {"sent": "^search"}, "known": ["^You can't see anything special in that direction\\.$"],
             "kind": "text", "waits": ["docs/menu-and-keys.md 6b"], "status": "wanted"},
            {"id": "vitals-keys", "need": "Char.Vitals' keys.", "do": "play", "trigger": {}, "known": [],
             "kind": "gmcp", "package": "Char.Vitals", "waits": [], "status": "wanted"},
            {"id": "vitals-in-fight", "need": "Char.Vitals at a fight's start.", "do": "kill", "trigger": {"sent": "^kill"}, "known": [],
             "kind": "gmcp", "package": "Char.Vitals", "waits": [], "status": "wanted"},
            {"id": "never", "need": "x", "do": "x", "trigger": {}, "known": [], "kind": "text", "waits": [], "status": "wanted"},
          ]}, listed)
        records = [
            {"id": "search-exit-found", "time": "2026-10-02 10:00:00", "room": "102", "character": "Seeker", "trigger": "sent",
             "command": "search n", "before": [], "lines": ["You begin to search the terrain to the north.", "-\\|/You discover a hidden trapdoor 12 feet away!", "", "*[ CW>"]},
            {"id": "search-exit-found", "time": "2026-10-02 10:05:00", "room": "103", "character": "Seeker", "trigger": "sent",
             "command": "search n", "before": [], "lines": ["You begin to search the terrain to the north.", "You discover a hidden trapdoor 7 feet away!", "You can't see anything special in that direction."]},
            {"id": "vitals-keys", "time": "2026-10-02 10:06:00", "room": "103", "character": "Seeker", "trigger": "gmcp",
             "package": "Char.Vitals", "payload": {"hp": 10, "mood": "wimpy"}},
            {"id": "vitals-keys", "time": "2026-10-02 10:07:00", "room": "103", "character": "Seeker", "trigger": "gmcp",
             "package": "Char.Vitals", "payload": {"hp": 12, "alertness": "normal"}},
            {"id": "vitals-in-fight", "time": "2026-10-02 10:08:00", "room": "103", "character": "Seeker", "trigger": "sent",
             "command": "kill orc", "before": [], "lines": ["You swing at an orc."],
             "payloads": [{"package": "Char.Vitals", "payload": {"position": "fighting"}}]},
            {"id": "vitals-in-fight", "time": "2026-10-02 10:09:00", "room": "103", "character": "Seeker", "trigger": "sent",
             "command": "kill orc", "before": [], "lines": ["They aren't here."], "payloads": []},
        ]
        with open(os.path.join(self.live, "2026-10-02.jsonl"), "w") as out:
            for record in records:
                out.write(json.dumps(record) + "\n")
            out.write("not json\n")

    def tearDown(self):
        self.dir.cleanup()

    def read_wishlist(self):
        with open(self.wishlist) as listed:
            return listed.read()

    def run_tool(self, *extra):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = capture_review.main(["--captures", self.live, "--wishlist", self.wishlist, *extra])
        return code, out.getvalue(), err.getvalue()

    def test_report(self):
        code, text, err = self.run_tool()
        self.assertEqual(code, 0)
        self.assertIn("not JSON, skipped", err)
        self.assertIn("## search-exit-found (2)", text)
        self.assertIn("Rooms: 102, 103.", text)
        self.assertIn("`search n` x2", text)
        # The spinner is taken off, the prompt and the blank line left out, the known outcome too.
        self.assertIn("| You discover a hidden trapdoor 12 feet away! | 1 of 2 |", text)
        self.assertIn("| You begin to search the terrain to the north. | 2 of 2 |", text)
        self.assertNotIn("CW>", text)
        self.assertNotIn("can't see anything special", text.split("## The wishlist")[0].split("Need:")[1].split("| Line |")[1])
        # A proposed pattern matches its line and its like with other numbers.
        pattern = re.search(r"`(\^You discover[^`]*)`", text).group(1)
        self.assertTrue(re.match(pattern, "You discover a hidden trapdoor 12 feet away!"))
        self.assertTrue(re.match(pattern, "You discover a hidden trapdoor 7 feet away!"))
        # GMCP: the keys with their types and values.
        self.assertIn("| Char.Vitals hp | int | 10, 12 |", text)
        self.assertIn("| Char.Vitals mood | str | \"wimpy\" |", text)
        self.assertIn("| Char.Vitals alertness | str | \"normal\" |", text)
        # A windowed GMCP capture: its payloads, the lines too, and the windows in which none came.
        self.assertIn("In 1 of 2 captures no package came while the window was open.", text)
        self.assertIn("| Char.Vitals position | str | \"fighting\" |", text)
        self.assertIn("| You swing at an orc. | 1 of 2 |", text)
        # The wishlist's diff.
        self.assertIn("- search-exit-found: wanted -> captured (2)", text)
        self.assertIn("- vitals-keys: wanted -> captured (2)", text)
        self.assertIn("- still wanted: 1 of 4", text)

    def test_nothing_written_without_write(self):
        before = self.read_wishlist()
        self.run_tool()
        self.assertEqual(before, self.read_wishlist())

    def test_write(self):
        code, text, _ = self.run_tool("--write")
        self.assertEqual(code, 0)
        statuses = {entry["id"]: entry["status"] for entry in json.loads(self.read_wishlist())["entries"]}
        self.assertEqual(statuses, {"search-exit-found": "captured", "vitals-keys": "captured", "vitals-in-fight": "captured", "never": "wanted"})
        self.assertIn("Wrote 3 statuses", text)

    def test_one_entry(self):
        _, text, _ = self.run_tool("--entry", "vitals-keys")
        self.assertIn("## vitals-keys (2)", text)
        self.assertNotIn("## search-exit-found", text)


# A small all-log as LiveCapture writes it: a login, the room MUME shows on entering, a look, some lines that a
# pattern of the repository's takes and some that none does, prompts, packages, a step.
ALL_LOG = """\
# all-log of Indemma 0.1, profile seeker; marks: < line, ~ the line with its colours, ? prompt, > command sent, gmcp package
<
<                    ***  MUME VIII  ***
? By what name do you wish to be known?
> Seeker
? Account pass phrase:
> [not recorded]
< Welcome back.
? Account>
> 1
gmcp MMapper.Session.State {"echo":true,"game":"playing","role":"driving"}
< A dusty corridor
~ \\e[32mA dusty corridor\\e[0m
< The corridor runs north. Dust lies thick.
< Exits: north, east.
? !#~ HP:Fine>
> look
< A dusty corridor
< The corridor runs north. Dust lies thick.
< Exits: north, east.
<
? !#~ HP:Fine Mana:Burning>
< A black wolf arrives from the north.
< A grey wolf arrives from the east.
< Gandalf tells you 'hello there'
< You are already attempting to flee!
< You can't see anything special in that direction.
< You have 12 gold coins.
< You have 7 gold coins.
< An albino fish is swimming here, looking for some food.
? * HP:Hurt a black wolf:Wounded>
gmcp Char.Vitals {"hp":10}
gmcp Char.Vitals {"hp":12}
gmcp Foo.Bar {"x":1}
gmcp Core.Ping
> n
< A wide hall
< Pillars hold the roof.
< Exits: south.
? !#~ HP:Fine>
this line is not the all-log's
"""


class AllLogReview(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.wishlist = os.path.join(self.dir.name, "wishlist.json")
        with open(self.wishlist, "w") as listed:
            json.dump({"entries": [{"id": "search-exit-found", "trigger": {"sent": "^search", "line": "^You begin to search"},
                                    "known": ["^You can't see anything special in that direction\\\\.$".replace("\\\\", "\\")]}]}, listed)
        lines = ALL_LOG.splitlines()
        stamped = ["2026-10-02T10:%02d:%02d.%03d %s" % (index // 60, index % 60, index, line) if index < len(lines) - 1 else line
                   for index, line in enumerate(lines)]
        self.log = os.path.join(self.dir.name, "all-2026-10-02-100000.log")
        with open(self.log, "w") as out:
            out.write("\n".join(stamped) + "\n")
        # The same run in three files, as a rotation leaves it; -10 comes after -2.
        self.folder = os.path.join(self.dir.name, "live")
        os.makedirs(self.folder)
        for name, part in (("all-2026-10-02-100000.log", stamped[:15]), ("all-2026-10-02-100000-2.log", stamped[15:30]),
                           ("all-2026-10-02-100000-10.log", stamped[30:])):
            with open(os.path.join(self.folder, name), "w") as out:
                out.write("\n".join(part) + "\n")

    def tearDown(self):
        self.dir.cleanup()

    def run_tool(self, *arguments):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = capture_review.main(["--wishlist", self.wishlist, *arguments])
        return code, out.getvalue()

    def test_shapes(self):
        shape = capture_review.shape_of
        self.assertEqual(shape("A black wolf arrives from the north."), "NAME arrives from the DIR.")
        self.assertEqual(shape("A grey wolf arrives from the east."), shape("A black wolf arrives from the north."))
        self.assertEqual(shape("Gandalf leaves north."), "NAME leaves DIR.")
        self.assertEqual(shape("You say 'I can't stay, 3 orcs come'"), "You say \"…\"")
        self.assertEqual(shape("You have 12 gold coins."), "You have N gold coins.")
        self.assertEqual(shape("You can't do that here."), "You can't do that here.")
        self.assertEqual(shape("You follow Elrond of Rivendell."), "You follow NAME.")
        self.assertEqual(shape("The gate is hit by a grey wolf.", ["A grey wolf"]), "NAME is hit by NAME.")
        self.assertEqual(capture_review.prompt_shape("!#~ HP:Fine Mana:Burning>"), ("<flags> HP:* Mana:*>", "!#~"))
        self.assertEqual(capture_review.prompt_shape("* HP:Hurt a black wolf:Wounded>"), ("<flags> HP:* NAME:*>", "*"))
        self.assertEqual(capture_review.prompt_shape(">"), (">", ""))

    def test_summary(self):
        code, text = self.run_tool("--all", self.log)
        self.assertEqual(code, 0)
        self.assertIn("1 lines were not in the all-log's form and were skipped.", text)
        self.assertIn("21 of MUME's, 7 prompts, 5 commands (1 not recorded), 5 packages.", text)
        # Which parser took which line.
        self.assertIn("| capture wishlist (data/ui/capture_wishlist.json) | 1 | 1 |", text)
        self.assertIn("| action rules (data/ui/action_rules.json, `mume`) | 1 | 1 |", text)
        self.assertIn("| mob database (data/mobs/mobs.json, the room lines) | 1 | 1 |", text)
        self.assertIn("| powwow patterns, other (data/combat-powwow-patterns.tsv) | 1 | 1 |", text)
        self.assertIn("| room block (after a look or a step; Room.Info carries the room) | 6 | 6 |", text)
        self.assertIn("| blank | 1 | 1 |", text)
        self.assertIn("| no parser | 7 | 7 |", text)
        # The unmatched, by shape, most frequent first.
        self.assertIn("| 2 | NAME arrives from the DIR. | A black wolf arrives from the north. / A grey wolf arrives from the east. |", text)
        self.assertIn("| 2 | You have N gold coins. | You have 12 gold coins. / You have 7 gold coins. |", text)
        self.assertLess(text.index("| 2 | NAME arrives"), text.index("| 1 | A dusty corridor |"))
        self.assertNotIn("| 1 | You are already attempting to flee!", text)
        # The login, as captured.
        login = text[text.index("## The login"):text.index("## The game's prompts")]
        for line in ("    ? By what name do you wish to be known?", "    > Seeker", "    ? Account pass phrase:", "    > [not recorded]",
                     "    ? Account>", "    > 1", "- `Account pass phrase:` x1"):
            self.assertIn(line, login)
        self.assertNotIn("A dusty corridor", login)
        # The game's prompts.
        self.assertIn("| 2 | `<flags> HP:*>` | `!#~ HP:Fine>` |", text)
        self.assertIn("| 1 | `<flags> HP:* Mana:*>` |", text)
        self.assertIn("| 1 | `<flags> HP:* NAME:*>` |", text)
        self.assertIn("`!#~` x3, `*` x1", text)
        self.assertNotIn("`Account>`", text[text.index("## The game's prompts"):])
        # The replies to a look and to a step.
        self.assertIn("2 replies to a look or a step", text)
        self.assertIn("- x2: name, text, exits", text)
        # The packages.
        self.assertIn("| Char.Vitals | 2 | yes | `{\"hp\":10}` |", text)
        self.assertIn("| Foo.Bar | 1 | no | `{\"x\":1}` |", text)
        self.assertIn("| MMapper.Session.State | 1 | yes |", text)
        self.assertIn("so with no handler: Core.Ping, Foo.Bar.", text)

    def test_out_and_folder(self):
        report = os.path.join(self.dir.name, "review.md")
        code, text = self.run_tool("--all", self.folder, "--out", report)
        self.assertEqual(code, 0)
        with open(report) as written:
            self.assertEqual(written.read(), text)
        _, single = self.run_tool("--all", self.log)
        self.assertEqual(text.replace("in 3 file(s)", "in 1 file(s)"), single)
        self.assertEqual(self.run_tool("--all", os.path.join(self.dir.name, "none"))[0], 1)
        empty = os.path.join(self.dir.name, "empty")
        os.makedirs(empty)
        self.assertIn("No all-log lines", self.run_tool("--all", empty)[1])


if __name__ == "__main__":
    unittest.main()
