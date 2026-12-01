"""Checks tools/import_mobs.py on small pieces of its two sources, without the network.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import import_mobs  # noqa: E402

YAML = """
# comments are skipped
A giant rat| patters against you, squeaking maliciously.:
  flags: quest
  level: 4?
A brigand, looking at your nice purse, is sneaking here.:
  trophy: A mean brigand
A sturdy pack horse is standing here.:
A thief is waiting here to teach his art.:
  flags: guild
"""

TABLE = """<html><head><title>Humanoids [MUME]</title></head><body><!-- wikipage start -->
<table><tr><th>Name</th><th>Level</th><th>OB</th><th>DB</th><th>PB</th><th>Alignment</th><th>Defenses</th><th>Attacks</th><th>Comments</th></tr>
<tr><td>A thief</td><td>10 HUM</td><td>AV</td><td>VB</td><td>BA</td><td>Balanced</td><td>NORM MAN</td><td>NORM MAN</td><td></td></tr></table>
<h2>Plants and Ents</h2>
<table><tr><th>Name</th><th>Level</th><th>OB</th><th>DB</th><th>PB</th></tr>
<tr><td>A mass of buckthorn</td><td>07 PLA</td><td>PO</td><td>NO</td><td>BA</td></tr></table>
<h2>Charmies</h2><ul><li>mountain troll (20) - rescue, good hps</li><li>mother eagle (19) - good moves, fly</li></ul>
<!-- wikipage stop --></body></html>"""

SUPER = """<!-- wikipage start --><h2>Broghha</h2>
<p>Location: max southern Dunland (see maps).</p>
<p>Strategy: Main problem here is the gatekeeper.<br>But watch out: he calls captains.</p>
<p>Loads: steel-tipped spear</p>
<div class="docInfo">Last modified: 2022-09-14 by Admin</div><!-- wikipage stop -->"""


class ImportMobsTest(unittest.TestCase):
    def test_keys(self):
        self.assertEqual(import_mobs.key_of("A giant rat"), "giant rat")
        self.assertEqual(import_mobs.key_of("*Legolas*"), "legolas")
        self.assertEqual(import_mobs.key_of("The Gatekeeper."), "gatekeeper")

    def test_yaml(self):
        records = {r["room"]: r for r in import_mobs.parse_yaml(YAML)}
        rat = records["A giant rat patters against you, squeaking maliciously."]
        self.assertEqual((rat["name"], rat["name_from"]), ("A giant rat", "the line's own mark"))
        self.assertEqual(rat["facts"], {"flags": ["quest"], "level": "4?"})
        brigand = records["A brigand, looking at your nice purse, is sneaking here."]
        self.assertEqual((brigand["name"], brigand["name_from"]), ("A mean brigand", "trophy"))
        horse = records["A sturdy pack horse is standing here."]
        self.assertEqual((horse["name"], horse["name_from"]), ("A sturdy pack horse", "guessed from the line"))

    def test_no_guess_from_adjectives_before_a_comma(self):
        self.assertIsNone(import_mobs.guess_short("A small, loyal beagle is here, eager to please."))
        self.assertIsNone(import_mobs.guess_short("A very strong, orkish patrol-leader is looking for enemies here."))
        self.assertEqual(import_mobs.guess_short("Barliman Butterbur, the innkeeper, is here."), "Barliman Butterbur")
        self.assertEqual(import_mobs.guess_short("A brown fox is here."), "A brown fox")

    def test_tables(self):
        rows = {r["name"]: r for r in import_mobs.parse_wiki_tables(TABLE)}
        thief = rows["A thief"]["facts"]
        self.assertEqual((thief["family"], thief["level"], thief["kind"], thief["ob"]), ("Humanoids", "10", "humanoid", "AV"))
        buckthorn = rows["A mass of buckthorn"]["facts"]
        self.assertEqual((buckthorn["family"], buckthorn["level"], buckthorn["db"]), ("Plants and Ents", "7", "NO"))

    def test_alignment_column_is_the_wikis_own_word(self):
        """Beauty, Sent, Believer and Firm are cells of the Alignment column as the wiki writes them (not a
        truncated word, not a neighbour shifted by an empty cell): the cell after Level, OB, DB and PB, and the
        Defenses cell after it must stay what it was."""
        page = TABLE
        rows = "".join(
            '<tr><td class="col0">%s</td><td class="col1">%s</td><td class="col2">GO</td><td class="col3">VB</td>'
            '<td class="col4">PO</td><td class="col5 leftalign">%s    </td><td class="col6">%s</td><td class="col7">NORM ELF</td>'
            '<td class="col8">  </td></tr>' % row
            for row in [("An elven Guard   ", "14 HUM  ", "Sent", "NORM ELF"), ("A Bounder", "13 HUM", "Believer", "NORM HOB"),
                        ("A grey-haired elf (Forlond Mage GM)", "20 HUM", "Firm", "NORM ELF"),
                        ("Thena Shadowstalker", "10 HUM", "Beauty", "NORM MAN"), ("An Isengard Guard", "13 HUM", "Slightly good", "NORM MAN")])
        head = ('<tr><th>Name</th><th>Level</th><th>OB</th><th>DB</th><th>PB</th><th>Alignment</th><th>Defenses</th>'
                '<th>Attacks</th><th>Comments</th></tr>')
        got = {r["name"]: r["facts"] for r in import_mobs.parse_wiki_tables(
            page.replace("<!-- wikipage stop -->", "<h2>Elves</h2><table>" + head + rows + "</table><!-- wikipage stop -->"))}
        self.assertEqual(got["An elven Guard"]["alignment"], "Sent")
        self.assertEqual(got["An elven Guard"]["defenses"], "NORM ELF")
        self.assertEqual(got["A Bounder"]["alignment"], "Believer")
        self.assertEqual(got["A Bounder"]["defenses"], "NORM HOB")
        self.assertEqual(got["A grey-haired elf (Forlond Mage GM)"]["alignment"], "Firm")
        self.assertEqual(got["Thena Shadowstalker"]["alignment"], "Beauty")
        self.assertEqual(got["An Isengard Guard"]["alignment"], "Slightly good")
        self.assertEqual(got["An elven Guard"]["level"], "14")

    def test_charmies(self):
        notes = {r["name"]: r["facts"] for r in import_mobs.parse_charmies(TABLE)}
        self.assertEqual(notes["mountain troll"], {"level": "20", "notes": "rescue, good hps"})
        self.assertIn("mother eagle", notes)

    def test_super_page(self):
        parts = import_mobs.parse_super_page(SUPER)
        self.assertEqual(parts["location"], "max southern Dunland (see maps).")
        # A line with a colon in it belongs to the part it stands in, and the footer is not a part.
        self.assertIn("But watch out: he calls captains.", parts["strategy"])
        self.assertEqual(parts["loads"], "steel-tipped spear")
        self.assertNotIn("last modified", parts)

    def test_client_parts_survive_an_import(self):
        """What the Indemma client wrote into the file is kept, and only that; the rest is the import's."""
        existing = {"mobs": {
            "giant rat": {"names": ["A giant rat"], "room": ["stale line"], "model": {"by": "hand", "archetype": "rodent"},
                          "sources": {"mobs.yml": [{"level": "old"}], "seen": [{"names": ["a giant rat"]}],
                                      "examined": [{"description": "A big grey rat."}]}},
            "lone wolf": {"names": [], "room": [], "sources": {"seen": [{"names": ["a lone wolf"]}]}},
            "stale import": {"names": ["A stale import"], "room": [], "sources": {"wiki": [{"level": "1"}]}},
        }}
        fresh = {"mobs": {"giant rat": {"names": ["A giant rat"], "room": [], "sources": {"mobs.yml": [{"level": "4?"}]}}}}
        merged = import_mobs.merge(fresh, import_mobs.client_parts(existing))["mobs"]
        rat = merged["giant rat"]
        self.assertEqual(rat["sources"]["mobs.yml"], [{"level": "4?"}])
        self.assertEqual(rat["sources"]["seen"], [{"names": ["a giant rat"]}])
        self.assertEqual(rat["sources"]["examined"], [{"description": "A big grey rat."}])
        self.assertEqual(rat["model"], {"by": "hand", "archetype": "rodent"})
        self.assertEqual(rat["room"], [])
        self.assertIn("lone wolf", merged)
        self.assertNotIn("stale import", merged)

    def test_unnamed_line_joins_the_creature_seen_with_it(self):
        fresh = {"mobs": {"line:a willow sways gently here": {"names": [], "room": ["A willow sways gently here."],
                                                             "sources": {"mobs.yml": [{"level": "5"}]}}}}
        kept = {"willow": {"seen": [{"names": ["a willow"], "room": ["A willow sways gently here."]}]}}
        merged = import_mobs.merge(fresh, kept)["mobs"]
        self.assertNotIn("line:a willow sways gently here", merged)
        self.assertEqual(merged["willow"]["sources"]["mobs.yml"], [{"level": "5"}])
        self.assertEqual(merged["willow"]["room"], ["A willow sways gently here."])


if __name__ == "__main__":
    unittest.main()
