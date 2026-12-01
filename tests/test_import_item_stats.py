"""Checks tools/import_item_stats.py on pieces of its two sources, without the network.

The wiki's side is checked on small made-up tables. Faine's side is checked on lines taken from his four
files as they are, tabs and all, and once on the files themselves (data/items/faine).

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import import_item_stats as iis  # noqa: E402

WIKI_WEAPONS = """<html><body><h2>Identified Gear</h2><h3>Slashing Weapons&#8203;</h3>
<table><thead><tr><th>Weapon</th><th>Weight</th><th><a href="/x">PB</a></th><th>OB</th><th>Damage</th><th>Delay %</th><th>Rel. Damage</th><th>Other</th></tr></thead>
<tbody><tr><td>Great Black <a href="/s">Scimitar</a> (ElfHewer)</td><td>175</td><td>0</td><td>20</td><td>14.7</td><td>110</td><td>13.4</td><td>Magic, Anti-good, Eff vs elf/<a href="/sp">spell</a></td></tr>
<tr><td>The plain sword</td><td>300</td><td></td><td>-5</td><td></td><td></td><td></td><td></td></tr></tbody></table>
<table><thead><tr><th>Skills</th><th></th></tr></thead><tbody><tr><td>x</td><td>1</td></tr></tbody></table></body></html>"""

WIKI_ARMOUR = """<html><body><h3>Shields</h3>
<table><thead><tr><th>Shield</th><th>Weight</th><th>PB</th><th>Other</th></tr></thead>
<tbody><tr><td>Tower shield</td><td>1715</td><td>35</td><td>Magic</td></tr></tbody></table>
<h3>Head</h3>
<table><thead><tr><th>Object</th><th>Weight</th><th>OB</th><th>DB</th><th>Abs.</th><th>to</th><th>Other</th></tr></thead>
<tbody><tr><td>Winged metal helmet</td><td>310</td><td>-1</td><td></td><td>90%</td><td>13</td><td>Magic, Bless (max 4, in game)</td></tr></tbody></table></body></html>"""

# The wiki's Two Handed Weapons table as it writes a staff's two states and a bow's damage.
WIKI_STAVES = """<html><body><h3>Two Handed Weapons</h3>
<table><thead><tr><th>Weapon</th><th>Weight</th><th>PB</th><th>OB</th><th>Damage</th><th>Delay %</th><th>Rel. Damage</th><th>Other</th></tr></thead>
<tbody><tr><td>Rough staff</td><td>485</td><td>15</td><td>5</td><td>8</td><td>150</td><td>5.3</td><td>Eff vs spirit, Anti-evil/good, Saving Spell -10 (enchanted)</td></tr>
<tr><td>Rough staff</td><td>485</td><td>10</td><td>5</td><td>7</td><td>150</td><td>4.7</td><td>Eff vs spirit (not enchanted)</td></tr>
<tr><td>Elven shortsword with a runic incription (Sting)</td><td>90</td><td>10</td><td>15</td><td>8</td><td>100</td><td>8.0</td><td>Glow, Magic</td></tr>
<tr><td>Crossbow</td><td>440</td><td></td><td>30</td><td></td><td>120</td><td>dmg*2.0 +2</td><td>Eff vs metal</td></tr></tbody></table>
<h3>Slashing Weapons</h3>
<table><thead><tr><th>Weapon</th><th>Weight</th><th>PB</th><th>OB</th><th>Damage</th><th>Delay %</th><th>Rel. Damage</th><th>Other</th></tr></thead>
<tbody><tr><td>Great Black Scimitar (ElfHewer)</td><td>175</td><td>0</td><td>20</td><td>14.7</td><td>120</td><td>12.3</td><td>Magic, Anti-good, Eff vs spell/elf</td></tr></tbody></table></body></html>"""

# Lines of Faine's four files as the user saved them (2026-10-01); armours, shields and misc have CRLF
# line ends, put back by crlf().
FAINE_WEAPONS = (
    "                                    WEAPONS\n"
    "\n"
    "  If weapon is neither Magic nor non-enchantable - list contains stats   of MAXENCHANTED weapon (+10 OB, +2 damage).\n"
    "  Minimum STR needed to wield: for 1H - weight/15, for 2H - weight/22.5\n"
    "\n"
    "  * before are new ID's(2022), apparently item weights are changed.\n"
    "\n"
    "\n"
    "         Weapon        Weight  OB  PB Dmg  (%) Rel. Other\n"
    "\n"
    "  (%) - delay\n"
    "  Rel. - relative damage (damage per time = damage/delay*100%)\n"
    "\n"
    "  \n"
    "\n"
    "                          Two-Handed Weapons\n"
    "\n"
    "*The Great Black Scimitar 173  20   0 14.7 110 13.4 Magic, Anti-good, Eff vs elf/spell\n"
    "   (ElfHewer)\n"
    "*Heavy warhammer          393  15 -10 15   135 11.1 Eff vs plate mail\n"
    "*Very large knotted branch523  10 -10 14   150  9.3 Eff vs plate mail/spirit, Non-enchantable\n"
    "*Istari wand             1235  20  20 10   150  6.6 Magic, Glow, Bless, Anti-evil, Anti-neutral, Nosell, Focus, Eff vs spell, Saving Spell -30\n"
    "\t\t\t\t\t\t    Embedded: Bright carnelian; Chunk of honey-coloured amber; Small, green stone; Tiger's eye; Rubellite; \n"
    "\t\t\t\t\t\t              Star sapphire; Chunk of metal; Huge silvery bracer; Bar of iron\t\n"
    "*Charred reinforced staff 792  20  25  7   150\t4.7 Magic, Evil, Eff vs spell/spirit, Anti-good, Anti-neutral, Nosell, Darkness\n"
    "*Rough staff              484   5  15  8   150  5.3 Eff vs spirit, Anti-evil/good, Saving Spell -10\t(enchanted)\n"
    "*Black metal staff        215  10  25  5   100  5.0 Magic, Eff vs spell\n"
    "*Rough staff              484   5  10  7   150  4.7 Eff vs spirit\t(not enchanted)\n"
    "\n"
    "\n"
    "\n"
    "                          Slashing Weapons\n"
    "\n"
    "*The Great Black Scimitar 173  20   0 14.7 120 12.3 Magic, Anti-good, Eff vs spell/elf\n"
    "   (ElfHewer)\n"
    "*The Slender Elven Sword  116  20  10 10.2 100 10.2 Magic, Glow, Bless, Anti-evil, Nosell, Eff vs orc/troll/spell\n"
    "   (Biter Orcrist)                                         \n"
    "*Sharp talon (claw)       102  10   0  8.1 100  8.1\n"
    "\n"
    "                          Crushing Weapons\n"
    "\n"
    "*The Fine Silvery         261  20   0 12.5 110 11.4 Magic, Anti-evil, Anti-neutral, Eff vs troll/plate mail/spell\n"
    "   Morningstar\n"
    "\n"
    "                          Piercing Weapons\n"
    "\n"
    "*The polished Elven\t   88  15  10  8   100  8.0 Glow, Magic, Bless, Anti-evil, Nosell, Eff vs orc/troll/spell\n"
    "   shortsword (Sting)\n"
    " Engraved silvery knife    36  10  10  8   100  8.0 Magic, Eff vs spell, Saving Spell -10\n"
    "*Butcher knife              6   5   0  3   100  3.0 Non-enchantable\n"
    "\n"
    "                          Missiles\n"
    "\n"
    "*Embellished longbow      165  30           75      dmg*2.0     Magic, Eff vs spell\n"
    "   (Alrehir)\n"
    "*Crossbow                 437  30          120      dmg*2.0 +2\n"
    "\n"
    "*Metal-cased bolt          11  15     10            \n"
    "*Slender barbed arrow       2  10      8            Magic, Eff vs spirit /after Gergargg's ritual: Magic, Enchanted, Anti-good, Anti-neutral\n"
    "*Round stone                3   5      4\n"
    "\n"
    "\n"
    "---------\n"
    "\n"
    "  1 ounce = x2,75\n"
    "  1 pound = x44\n"
)

FAINE_ARMOURS = (
    "                                    ARMOURS\n"
    "\n"
    "  Fine metal = crimson, black and white metal\n"
    "\n"
    "            Object            Weight  OB  DB  Abs.  to  Other\n"
    "\n"
    "                                 Head\n"
    "\n"
    "*Dragonhelm                      388          100% 100  Magic, Bless, Eff vs fire/spell\n"
    "*Silver morion\t\t\t 242          92%  15\tMagic, Bless (max 4 in game)\n"
    "*Winged metal helmet             292  -1      90%  13\n"
    "*Spiked metal helmet             319      -1  85%  12\n"
    "*Metal helmet                    292  -2  -1  80%  11\n"
    "*Strange black helmet            223          100%  9   Magic, Ineff vs fire, True sight\n"
    "*Finely woven hood                 6       2           Magic, Anti-evil\n"
    "*Beautiful hat\t\t\t  50       1\n"
    "*Grey wool hat                    22\n"
    "\n"
    "                                 Body\n"
    "\n"
    "*Sturdy rigid leather breastplate291          75%   5\n"
    "*Pure white robe                  77       2           Magic, Anti-evil, Anti-neutral, Saving Spell -10,\n"
    "                                                       Return 50% mana from certain spells (enchant, identify, colour spray, dispel evil, pfe, bless)\n"
    "*Wool tunic\t\t\t 184\t   2\t       Eff vs cold\n"
    "*Old plain dress \t          50\n"
    "\n"
    "                                 About body\n"
    "\n"
    "*Huge black bear fur             564   5   5           Eff vs fire/cold, Move regen +5, Nosell\n"
    "*Soot-black bear hide\t\t 311   5\n"
    "*White/grey wolf fur             534   1\n"
    "\n"
    "                                 Hands\n"
    "\n"
    "*Supple pair of leather gloves    30   2      60%   5  PB +2\n"
    "\n"
    "                                 Feet\n"
    "\n"
    "*Fine metal boots                253      -1  90%  13  Move cost  -3%\n"
    "*Snowshoes                        96      -5           Move cost  +4%, Eff vs cold\n"
    "\n"
    "---------------------\n"
    "\n"
    "  1 pound = x44\n"
)

FAINE_SHIELDS = (
    "                                    SHIELDS\n"
    "\n"
    "\n"
    "           Shield          Weight  PB  Other\n"
    "\n"
    "*Tower shield                1716  35  Magic\n"
    "*Defiled dwarven shield       880  31  Magic, Anti-good, Anti-neutral, Saving Spell -10, Eff vs light\n"
    "*Small metal shield           338  9\n"
    "\n"
    "*The Black Buckler            242  15  Magic, Eff vs spell, Saving Spell -10, DB +5\n"
    "*Spiked horsehide buckler     388  3   OB +3\n"
    "\n"
    "---------\n"
    "\n"
    "  1 ounce = x2,75\n"
)

FAINE_MISC = (
    "                               MISCELLANEOUS STUFF\n"
    "\n"
    "\n"
    "          Object         Weight  Other\n"
    "\n"
    "*Sapphire ring                8  Magic, Bless, Anti-evil, Anti-neutral, Nosell; Focus\n"
    "                                        Can be affected by any following:\n"
    "                                        OB +10 / DB +10 / OB +5, DB +5 / Attack Spell +10, Saving Spell -10\n"
    " Banded ring                 20  Magic, Cursed, can be affected by any of following:\n"
    "                                        OB +5, DB +5 / Attack Spell +10, Saving Spell -10 / OB +3, DB +3\n"
    "*Small tin ring               1  \n"
    "\n"
    "*Deep blue stone\t     52  Magic, Enchanted, Bless, Anti-evil, Anti-neutral, Nosell; Gives x amount HP/Mana/MP if used; Focus\n"
    "*Purple scroll               10  Magic, Level 20 cure blindness, sanctuary, and poison, Nosell\n"
    "*Scroll which reads \"ysafg\"  33  Level 25 fear\n"
    "\n"
    "#### Ivory+ebony scrolls have 1 main spell according to letter, and 2 random spells ####\n"
    "#### All scrolls have same stats                                                    ####\n"
    "\n"
    "*Ivory/Clear ivory/Ebony/    25  Magic, Level 20 #spell#, #spell#, #spell#, Nosell\n"
    "Deep ebony\n"
    "\n"
    "Rune \"E\"                     Heal\n"
    "Rune \"I\"                     Magic blast\n"
    "\n"
    "*Softly glowing green cup    19  Magic, Nosell\n"
    "                                 It increases mana by 10 and mana regeneration by 10 for 2 hours.\n"
    "                                 After that, it increases mana by 5 and mana regeneration by 5 for 4 hours.\n"
    "\n"
    "*Sable pouch                 25  Container; Magic, Eff vs fire/cold, Closeable\n"
    "*Exquisite wine glass        11  Drink container; 28   water\n"
    "*Ornamented sheath           50  Sheath, automending, for slashing weapons\n"
    "*Pastry                      30  Food\n"
    "*Pastry                      33  Food\n"
    "*Tiger's eye\t              6  Treasure; ~7g; [major] for embedding (hit/mana regen. E,HE: +2/+1; M,D: +1/+2; H +0/+3) - a small gem, twinkling in shades of gold, red, and brown is embedded near the staff's tip.\n"
    "*Chunk of honey-coloured amber6  Treasure; ~4g; [major] for embedding (negates single target spell damage) - a piece of honey-coloured amber has been embedded into the staff something indistinguishable barely visible deep inside it.\n"
    "*Huge silvery bracer(fulcam)195  Treasure; ~2g; [minor] for embedding (+5 parry) - silvery bands encircle it from top to bottom.\n"
    "*Chunk of ore               171  ~2s\n"
    "*Large, shimmering pearl      5\t Treasure; Magic, Glow, Enchanted, Nosell, Bless on dwarves, Mass thirst/blind when used\n"
    "  (Nimphelos),\n"
    "*Chuck of putrid flesh       xx  Trolss can eat. Gives 1 tick frenzy (+4 str) after that 3 tick fatigue (-5 str) \n"
    "\n"
    "*Copy of The Mortal's Guide  30  Book, Nosell, 'The Mortal's Guide to Building'\n"
    " to Building\n"
    "*Map of the freehold of      50 \n"
    "the Shire\n"
    "*Some smaller parts of a     96\n"
    " broken weapon\n"
    " Scalp                        3\n"
    "*Evergreen shrub            484\n"
    "-------------------------------------------------------------------------------\n"
    "  Weight - in units: each unit = 10g, 44 units are 1 pound. For weapons is also\n"
    "shows minimum STR needed to wield it: for 1H - weight/15, for 2H - weight/22.5\n"
)


def crlf(text):
    return text.replace("\n", "\r\n")


class KeyTest(unittest.TestCase):
    def test_key_rule(self):
        self.assertEqual(iis.key_of("  The Tower   Shield. "), "tower shield")
        self.assertEqual(iis.key_of("A leather jerkin"), "leather jerkin")
        self.assertEqual(iis.key_of("*The Black Sword"), "black sword")
        self.assertEqual(iis.split_alias("Great Black Scimitar (ElfHewer)"), ("Great Black Scimitar", ["ElfHewer"]))

    def test_numbers_and_flags(self):
        self.assertEqual([iis.number(x) for x in ("92%", "14.7", "-10", "", "n/a", "+5")], [92, 14.7, -10, None, None, 5])
        self.assertEqual(iis.split_flags("Magic, Bless (max 4, in game), Nosell"), ["Magic", "Bless (max 4, in game)", "Nosell"])
        self.assertEqual(iis.split_flags("Treasure; ~7g; for embedding (E,HE: +2; M +1)", ";"), ["Treasure", "~7g", "for embedding (E,HE: +2; M +1)"])


class WikiTest(unittest.TestCase):
    def test_weapons(self):
        items = iis.parse_wiki("Weapon", WIKI_WEAPONS)
        self.assertEqual(sorted(items), ["great black scimitar", "plain sword"])
        s = items["great black scimitar"]
        self.assertEqual(s["aliases"], ["ElfHewer"])
        self.assertEqual((s["weight"], s["ob"], s["pb"], s["damage"], s["delay_pct"], s["rel_damage"]), (175, 20, 0, 14.7, 110, 13.4))
        self.assertEqual(s["type"], "Slashing Weapons")
        self.assertEqual(s["flags"], ["Magic", "Anti-good", "Eff vs elf/spell"])
        self.assertEqual(s["basis"], "as_found")   # Magic: not enchanted further
        p = items["plain sword"]
        self.assertEqual(p["ob"], -5)
        self.assertEqual(p["basis"], "max_enchanted")
        self.assertNotIn("damage", p)   # blanks are left out
        self.assertNotIn("flags", p)

    def test_armour_and_shields(self):
        items = iis.parse_wiki("Armour", WIKI_ARMOUR)
        self.assertEqual(items["tower shield"]["slot"], "Shields")
        self.assertEqual(items["tower shield"]["pb"], 35)
        h = items["winged metal helmet"]
        self.assertEqual((h["slot"], h["weight"], h["ob"], h["abs"], h["max_abs"]), ("Head", 310, -1, 90, 13))
        self.assertNotIn("db", h)
        self.assertNotIn("basis", h)
        self.assertEqual(h["flags"], ["Magic", "Bless (max 4, in game)"])

    def test_states_and_bows(self):
        items = iis.parse_wiki("Weapon", WIKI_STAVES)
        staff = items["rough staff"]
        self.assertEqual((staff["state"], staff["basis"], staff["flags"]), ("enchanted", "enchanted", ["Eff vs spirit", "Anti-evil/good", "Saving Spell -10"]))
        self.assertEqual((staff["variants"][0]["state"], staff["variants"][0]["flags"]), ("not enchanted", ["Eff vs spirit"]))
        bow = items["crossbow"]
        self.assertEqual(bow["missile_damage"], "dmg*2.0 +2")
        self.assertNotIn("extra", bow)


class FaineTest(unittest.TestCase):
    def test_weapons(self):
        items, unused = iis.parse_faine_text(FAINE_WEAPONS, "weapon")
        self.assertEqual(unused, [])
        self.assertEqual(len(items), 18)
        s = items["great black scimitar"]   # the star and the article are not part of the key
        self.assertEqual(s["name"], "The Great Black Scimitar")
        self.assertEqual((s["weight"], s["ob"], s["pb"], s["damage"], s["delay_pct"], s["rel_damage"]), (173, 20, 0, 14.7, 110, 13.4))
        self.assertEqual((s["type"], s["aliases"], s["reidentified"], s["basis"]), ("Two-Handed Weapons", ["ElfHewer"], 2022, "as_found"))
        self.assertEqual(s["flags"], ["Magic", "Anti-good", "Eff vs elf/spell"])
        one_handed = s["variants"][0]
        self.assertEqual((one_handed["type"], one_handed["delay_pct"], one_handed["aliases"]), ("Slashing Weapons", 120, ["ElfHewer"]))
        # A name right up against its weight; a negative PB; a damage without decimals.
        b = items["very large knotted branch"]
        self.assertEqual((b["weight"], b["ob"], b["pb"], b["damage"], b["rel_damage"], b["basis"]), (523, 10, -10, 14, 9.3, "as_found"))
        self.assertEqual(items["heavy warhammer"]["basis"], "max_enchanted")   # neither Magic nor Non-enchantable
        # Two lines of tabs under a row are one note of it.
        w = items["istari wand"]
        self.assertEqual((w["weight"], w["pb"], w["flags"][-1]), (1235, 20, "Saving Spell -30"))
        self.assertEqual(w["notes"], ["Embedded: Bright carnelian; Chunk of honey-coloured amber; Small, green stone; Tiger's eye; "
                                      "Rubellite; Star sapphire; Chunk of metal; Huge silvery bracer; Bar of iron"])
        self.assertEqual(items["charred reinforced staff"]["rel_damage"], 4.7)   # a tab before the number
        # A staff listed twice: the one as found is the entry wherever it stood, the enchanted one its variant.
        r = items["rough staff"]
        self.assertEqual((r["state"], r["basis"], r["pb"], r["flags"]), ("not enchanted", "as_found", 10, ["Eff vs spirit"]))
        self.assertEqual((r["variants"][0]["state"], r["variants"][0]["basis"], r["variants"][0]["pb"]), ("enchanted", "enchanted", 15))
        # Aliases and names that go on in the next line.
        self.assertEqual(items["slender elven sword"]["aliases"], ["Biter, Orcrist"])
        self.assertEqual(items["sharp talon"]["aliases"], ["claw"])
        self.assertEqual(items["fine silvery morningstar"]["name"], "The Fine Silvery Morningstar")
        p = items["polished elven shortsword"]
        self.assertEqual((p["name"], p["aliases"], p["weight"], p["type"]), ("The polished Elven shortsword", ["Sting"], 88, "Piercing Weapons"))
        k = items["engraved silvery knife"]   # no star: not identified again
        self.assertNotIn("reidentified", k)
        self.assertEqual(k["weight"], 36)
        # Bows and missiles.
        bow = items["embellished longbow"]
        self.assertEqual((bow["type"], bow["weight"], bow["ob"], bow["delay_pct"], bow["missile_damage"], bow["aliases"]),
                         ("Missile Weapons", 165, 30, 75, "dmg*2.0", ["Alrehir"]))
        self.assertNotIn("damage", bow)
        self.assertEqual(items["crossbow"]["missile_damage"], "dmg*2.0 +2")
        bolt = items["metal-cased bolt"]
        self.assertEqual((bolt["type"], bolt["weight"], bolt["ob"], bolt["damage"]), ("Missiles", 11, 15, 10))
        self.assertNotIn("flags", bolt)
        a = items["slender barbed arrow"]
        self.assertEqual((a["flags"], a["notes"]), (["Magic", "Eff vs spirit"], ["After Gergargg's ritual: Magic, Enchanted, Anti-good, Anti-neutral"]))
        self.assertEqual(items["round stone"]["damage"], 4)

    def test_armours(self):
        items, unused = iis.parse_faine_text(crlf(FAINE_ARMOURS), "armour")
        self.assertEqual(unused, [])
        self.assertEqual(len(items), 19)

        def cells(key):
            return tuple(items[key].get(f) for f in ("slot", "weight", "ob", "db", "abs", "max_abs"))
        self.assertEqual(cells("dragonhelm"), ("Head", 388, None, None, 100, 100))
        self.assertEqual(cells("silver morion"), ("Head", 242, None, None, 92, 15))   # tabs
        self.assertEqual(items["silver morion"]["flags"], ["Magic", "Bless (max 4 in game)"])
        # OB and DB by the column the number ends in.
        self.assertEqual(cells("winged metal helmet"), ("Head", 292, -1, None, 90, 13))
        self.assertEqual(cells("spiked metal helmet"), ("Head", 319, None, -1, 85, 12))
        self.assertEqual(cells("metal helmet"), ("Head", 292, -2, -1, 80, 11))
        self.assertEqual(cells("strange black helmet"), ("Head", 223, None, None, 100, 9))
        self.assertEqual(cells("finely woven hood"), ("Head", 6, None, 2, None, None))
        self.assertEqual(cells("beautiful hat"), ("Head", 50, None, 1, None, None))
        self.assertEqual(cells("grey wool hat"), ("Head", 22, None, None, None, None))
        self.assertEqual(cells("sturdy rigid leather breastplate"), ("Body", 291, None, None, 75, 5))
        self.assertEqual(cells("wool tunic"), ("Body", 184, None, 2, None, None))
        self.assertEqual(items["wool tunic"]["flags"], ["Eff vs cold"])
        self.assertEqual(cells("old plain dress"), ("Body", 50, None, None, None, None))
        self.assertEqual(cells("huge black bear fur"), ("About body", 564, 5, 5, None, None))
        self.assertEqual(cells("soot-black bear hide"), ("About body", 311, 5, None, None, None))
        self.assertEqual(cells("supple pair of leather gloves"), ("Hands", 30, 2, None, 60, 5))
        self.assertEqual(items["supple pair of leather gloves"]["flags"], ["PB +2"])
        self.assertEqual(cells("fine metal boots"), ("Feet", 253, None, -1, 90, 13))
        self.assertEqual(items["fine metal boots"]["flags"], ["Move cost -3%"])
        self.assertEqual(cells("snowshoes"), ("Feet", 96, None, -5, None, None))
        self.assertEqual(items["snowshoes"]["flags"], ["Move cost +4%", "Eff vs cold"])
        # The line under a row, far to the right, is a note of it.
        robe = items["pure white robe"]
        self.assertEqual(robe["flags"], ["Magic", "Anti-evil", "Anti-neutral", "Saving Spell -10"])
        self.assertEqual(robe["notes"], ["Return 50% mana from certain spells (enchant, identify, colour spray, dispel evil, pfe, bless)"])
        self.assertEqual(items["white/grey wolf fur"]["aliases"], ["White wolf fur", "Grey wolf fur"])
        self.assertNotIn("basis", robe)   # only weapons are enchanted up

    def test_shields(self):
        items, unused = iis.parse_faine_text(crlf(FAINE_SHIELDS), "shield")
        self.assertEqual(unused, [])
        self.assertEqual({k: (v["slot"], v["weight"], v["pb"]) for k, v in items.items()}, {
            "tower shield": ("Shields", 1716, 35), "defiled dwarven shield": ("Shields", 880, 31),
            "small metal shield": ("Shields", 338, 9), "black buckler": ("Bucklers", 242, 15),
            "spiked horsehide buckler": ("Bucklers", 388, 3)})
        self.assertEqual(items["black buckler"]["flags"], ["Magic", "Eff vs spell", "Saving Spell -10", "DB +5"])
        self.assertEqual(items["spiked horsehide buckler"]["flags"], ["OB +3"])
        self.assertNotIn("flags", items["small metal shield"])

    def test_misc(self):
        items, unused = iis.parse_faine_text(crlf(FAINE_MISC), "misc")
        self.assertEqual(unused, [])
        self.assertEqual(len(items), 23)
        ring = items["sapphire ring"]
        self.assertEqual((ring["weight"], ring["flags"]), (8, ["Magic", "Bless", "Anti-evil", "Anti-neutral", "Nosell", "Focus"]))
        self.assertEqual(ring["notes"], ["Can be affected by any following: OB +10 / DB +10 / OB +5, DB +5 / Attack Spell +10, Saving Spell -10"])
        banded = items["banded ring"]
        self.assertNotIn("reidentified", banded)
        self.assertEqual((banded["flags"], banded["notes"]), (["Magic", "Cursed"],
                         ["can be affected by any of following: OB +5, DB +5 / Attack Spell +10, Saving Spell -10 / OB +3, DB +3"]))
        self.assertEqual(items["small tin ring"], {"name": "Small tin ring", "weight": 1, "reidentified": 2022})
        self.assertEqual(items["deep blue stone"]["weight"], 52)   # a tab before the weight
        self.assertEqual(items["deep blue stone"]["flags"][-2:], ["Gives x amount HP/Mana/MP if used", "Focus"])
        self.assertEqual(items["purple scroll"]["flags"], ["Magic", "Level 20 cure blindness, sanctuary, and poison", "Nosell"])
        self.assertEqual(items['scroll which reads "ysafg"']["weight"], 33)
        # One row for four scrolls, the #### lines before it and the runes after it its notes.
        scroll = items["ivory scroll"]
        self.assertEqual(scroll["aliases"], ["Clear ivory scroll", "Ebony scroll", "Deep ebony scroll"])
        self.assertEqual(scroll["notes"], ["Ivory+ebony scrolls have 1 main spell according to letter, and 2 random spells",
                                           "All scrolls have same stats", 'Rune "E": Heal', 'Rune "I": Magic blast'])
        self.assertEqual(len(items["softly glowing green cup"]["notes"]), 2)
        # What the thing is, its price, flags and sentences.
        pouch = items["sable pouch"]
        self.assertEqual((pouch["type"], pouch["flags"]), ("Container", ["Magic", "Eff vs fire/cold", "Closeable"]))
        self.assertEqual((items["exquisite wine glass"]["type"], items["exquisite wine glass"]["flags"]), ("Drink container", ["28 water"]))
        self.assertEqual((items["ornamented sheath"]["type"], items["ornamented sheath"]["flags"]), ("Sheath", ["automending, for slashing weapons"]))
        self.assertEqual((items["pastry"]["weight"], items["pastry"]["variants"][0]["weight"]), (30, 33))
        eye = items["tiger's eye"]
        self.assertEqual((eye["weight"], eye["type"], eye["value"]), (6, "Treasure", "~7g"))
        self.assertNotIn("flags", eye)
        self.assertTrue(eye["notes"][0].startswith("[major] for embedding (hit/mana regen. E,HE: +2/+1; M,D: +1/+2; H +0/+3) - a small gem, twinkling"))
        self.assertEqual(items["chunk of honey-coloured amber"]["weight"], 6)   # the name up against the weight
        bracer = items["huge silvery bracer"]
        self.assertEqual((bracer["weight"], bracer["aliases"], bracer["value"]), (195, ["fulcam"], "~2g"))
        self.assertEqual(items["chunk of ore"], {"name": "Chunk of ore", "weight": 171, "value": "~2s", "reidentified": 2022})
        self.assertEqual(items["large, shimmering pearl"]["aliases"], ["Nimphelos"])
        flesh = items["chuck of putrid flesh"]
        self.assertEqual(flesh["extra"], {"weight": "xx"})
        self.assertNotIn("weight", flesh)
        # Names that go on at the left of the next line.
        self.assertEqual(items["copy of the mortal's guide to building"]["flags"], ["Nosell", "'The Mortal's Guide to Building'"])
        self.assertEqual(items["map of the freehold of the shire"]["weight"], 50)
        self.assertEqual(items["smaller parts of a broken weapon"]["name"], "Some smaller parts of a broken weapon")
        self.assertEqual(items["scalp"], {"name": "Scalp", "weight": 3})
        self.assertFalse([k for k in items if "unit" in k or "wield" in k])   # the legend is not items

    def test_a_line_it_cannot_use_is_handed_back(self):
        text = FAINE_SHIELDS.replace("*Small metal shield           338  9\n", "*Small metal shield           338  nine\n   12 of these in game\n")
        items, unused = iis.parse_faine_text(text, "shield")
        self.assertNotIn("small metal shield", items)
        self.assertEqual(unused, ["8: *Small metal shield           338  nine", "9:    12 of these in game"])
        items, unused = iis.parse_faine_text(FAINE_ARMOURS.replace("292  -1      90%  13", "292    -1    90%  13"), "armour")
        self.assertEqual(unused, ["11: *Winged metal helmet             292    -1    90%  13"])   # a number under no column
        self.assertEqual(iis.parse_faine_text("", "misc"), ({}, []))
        self.assertEqual(iis.parse_faine_text("just some words\nand more\n", "misc"), ({}, []))   # no header: nothing read

    def test_the_real_files(self):
        """The four files in data/items/faine: every row read, no line left over."""
        items, used, unused = iis.parse_faine_dir(iis.FAINE_DIR)
        self.assertEqual(used, ["weapons.txt", "armours.txt", "shields.txt", "misc.txt"])
        self.assertEqual(unused, [])
        self.assertEqual(sum(len(iis.rows_of(i)) for i in items.values()), 171 + 221 + 39 + 374)
        self.assertFalse([i["name"] for i in items.values() if "*" in i["name"]])
        for item in items.values():
            for row in iis.rows_of(item):
                if row.get("type", "").endswith("Weapons") and row["type"] != "Missile Weapons":
                    self.assertTrue(all(f in row for f in ("weight", "ob", "pb", "damage", "delay_pct", "rel_damage", "basis")), row)


class MergeTest(unittest.TestCase):
    def test_faine_wins_wiki_kept_beside(self):
        wiki = iis.parse_wiki("Armour", WIKI_ARMOUR)
        faine, _ = iis.parse_faine_text(crlf(FAINE_SHIELDS), "shield")
        faine.update(iis.parse_faine_text(crlf(FAINE_ARMOURS), "armour")[0])
        merged = iis.merge(faine, wiki)
        t = merged["tower shield"]
        self.assertEqual((t["weight"], t["source"], t["also_in"]), (1716, "faine", ["wiki"]))
        self.assertEqual(t["other"], {"wiki": {"weight": 1715}})
        h = merged["winged metal helmet"]
        self.assertEqual(h["other"], {"wiki": {"weight": 310, "flags": ["Magic", "Bless (max 4, in game)"]}})
        self.assertEqual(merged["black buckler"]["source"], "faine")
        self.assertNotIn("also_in", merged["black buckler"])
        report = iis.compare_report(faine, wiki)
        self.assertIn("In both sources: 2 ", report)
        self.assertIn("Tower shield", report)
        self.assertIn("Only in the wiki: 0", report)

    def test_names_are_matched_and_rows_paired(self):
        wiki = iis.parse_wiki("Weapon", WIKI_STAVES)
        faine, _ = iis.parse_faine_text(FAINE_WEAPONS, "weapon")
        # "The Great Black Scimitar" and "Great Black Scimitar" are one key; Sting is in the hand table.
        self.assertEqual(iis.pair_names(faine, wiki), {
            "great black scimitar": "great black scimitar", "rough staff": "rough staff", "crossbow": "crossbow",
            "elven shortsword with a runic incription": "polished elven shortsword"})
        self.assertEqual(iis.match_key("A supple pair of leather gloves"), iis.match_key("Supple leather gloves"))
        self.assertEqual(iis.match_key("Chainmail sleeves"), iis.match_key("chain mail sleeves"))
        merged = iis.merge(faine, wiki)
        self.assertNotIn("elven shortsword with a runic incription", merged)
        sting = merged["polished elven shortsword"]
        self.assertEqual(sting["aliases"], ["Sting", "Elven shortsword with a runic incription"])
        self.assertEqual(sting["other"]["wiki"]["weight"], 90)
        # The wiki's one scimitar is among the slashing weapons, so it sits beside Faine's slashing row, not his first.
        s = merged["great black scimitar"]
        self.assertNotIn("other", s)
        self.assertEqual(s["variants"][0]["other"], {"wiki": {"weight": 175}})
        # The staff's two states, in the other order in the wiki: each beside its own.
        staff = merged["rough staff"]
        self.assertEqual((staff["state"], staff["other"]), ("not enchanted", {"wiki": {"weight": 485}}))
        self.assertEqual((staff["variants"][0]["state"], staff["variants"][0]["other"]), ("enchanted", {"wiki": {"weight": 485}}))
        bow = merged["crossbow"]
        self.assertEqual((bow["missile_damage"], bow["other"]), ("dmg*2.0 +2", {"wiki": {"weight": 440, "flags": ["Eff vs metal"]}}))
        report = iis.compare_report(faine, wiki)
        self.assertIn("In both sources: 4 (1 of them under names spelled differently)", report)


if __name__ == "__main__":
    unittest.main()
