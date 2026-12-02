#!/usr/bin/env python3
"""Tests for tools/meshy/prompt.py and tools/meshy/family.json. Nothing is sent, nothing renders.

    python3 tools/meshy/test_prompt.py

Uses a small zones fixture of its own, and tools/meshy/zones.json too when it is there. Prints the longest model
and picture prompts it saw.
"""

import contextlib
import io
import json
import os
import re
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prompt  # noqa: E402

ZONES = {
    "_about": {"source": "test fixture"},
    "lhun-valley": {"name": "Lhun Valley", "painting": "areas/lhun-valley.jpg", "landscape": "A green valley.",
                    "palette": ["soft olive green", "faded gold light", "slate-blue river"], "mood": "Gentle glow.",
                    "cultures": ["elven-noldor"], "notes": "No buildings."},
    "grey-havens": {"name": "Grey Havens", "painting": "areas/grey-havens.jpg", "landscape": "Towers by a bay.",
                    "palette": ["pale cream stone", "dusk gold", "slate-blue water", "soft gold light"],
                    "mood": "Golden sunset glow.", "cultures": ["elven-noldor"],
                    "notes": "Tall towers with pointed arches, glowing in the sunset. Timber piers."},
    "moria": {"name": "Moria", "painting": "areas/moria.jpg", "palette": ["dim sandstone brown", "tarnished brass"],
              "cultures": ["dwarven-ruined", "orc"], "notes": "Massive square piers."},
    "eregion": {"name": "Eregion", "painting": "areas/eregion.jpg", "palette": ["grey stone"], "cultures": ["elven-ruin"]},
    "bree": {"name": "Bree", "painting": "areas/bree.jpg", "palette": ["warm timber brown"], "cultures": ["bree"]},
    "shire": {"name": "Shire", "painting": "areas/shire.jpg", "palette": ["soft meadow green"], "cultures": ["hobbit"]},
    "old-forest": {"name": "Old Forest", "painting": "areas/old-forest.jpg", "palette": ["moss green"], "cultures": ["wild"]},
}
LONG = ("A heavy thing of dark oak bound in iron. " + " ".join(
    "Sentence %d tells of its carved oak panels, dark iron straps and heavy rivets along every edge." % i
    for i in range(30)) + " You could probably sell it for a good price.")
# Light in the forms the input may use; the family's own fixed words say only "no glow" and "no flame, fire or light".
LIGHT_FORMS = re.compile(r"\b(glows|glowing|glowed|gleam\w*|shine|shines|shining|shiny|glitter\w*|sparkl\w*|"
                         r"shimmer\w*|radiant|luminous|burning|flickering|aglow|ablaze)\b", re.I)
SEEN = {"model": 0, "picture": 0}


def fixture_zones():
    handle = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8")
    json.dump(ZONES, handle)
    handle.close()
    return handle.name


class PromptTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.zones_file = fixture_zones()
        cls.family = prompt.Family(zones_path=cls.zones_file)

    @classmethod
    def tearDownClass(cls):
        os.unlink(cls.zones_file)

    def make(self, thing, model="meshy-t2", family=None):
        out = prompt.request(thing, family or self.family, model)
        for key in SEEN:
            SEEN[key] = max(SEEN[key], len(out[key]["prompt"]))
        return out

    def test_every_class_and_culture_fits(self):
        cultures = list(self.family.cultures) + ["none"]
        for cls in self.family.classes:
            for culture in cultures:
                for zone in (None, "moria", "grey-havens"):
                    thing = {"class": cls, "name": "a large old heavy thing of some size", "examine": LONG,
                             "culture": culture, "size_m": [1.2, 2.5, 0.8], "colour": "dark green and brown",
                             "zone": zone, "notes": "Its handle is bone."}
                    out = self.make(thing)
                    where = "%s x %s x %s" % (cls, culture, zone)
                    self.assertLessEqual(len(out["model"]["prompt"]), 600, where)
                    self.assertLessEqual(len(out["model"]["texture_prompt"]), 600, where)
                    self.assertLessEqual(len(out["picture"]["prompt"]), 1800, where)
                    self.assertFalse([w for w in out["warnings"] if "left out the" in w], where + str(out["warnings"]))
                    self.assertIn("Object: large old heavy thing of some size", out["model"]["prompt"], where)

    def test_own_shape_wins_over_the_kinds(self):
        # MUME's flail is a threshing flail; the flail kind's stock shape is a morning star (2026-10-10).
        thing = {"class": "weapon", "kind": "flail", "name": "a flail", "examine": "A short stick on a handle.",
                 "shape": "a threshing flail: a wooden handle and a swinging wooden stick"}
        picture = self.make(thing)["picture"]["prompt"]
        self.assertIn("threshing flail", picture)
        self.assertNotIn("spiked iron ball", picture)
        self.assertIn("spiked iron ball", self.make(dict(thing, shape=None))["picture"]["prompt"])

    def test_whole_sentences_only(self):
        out = self.make({"class": "prop", "name": "a chest", "examine": LONG})
        for text in (out["model"]["prompt"], out["picture"]["prompt"]):
            self.assertIn(text[-1], ".!?")
            for line in prompt.sentences(LONG):
                self.assertTrue(line in text or line[:25] not in text, line)
        self.assertNotIn("You could probably sell", out["model"]["prompt"])
        self.assertIn("A heavy thing of dark oak bound in iron.", out["model"]["prompt"])
        self.assertTrue(any("examine sentences left out" in w for w in out["warnings"]))

    def test_sting_glow_becomes_an_effect(self):
        out = self.make({"name": "Sting", "kind": "dagger", "description": "This small elven blade is keen, its "
                         "gleaming steel edge engraved with flowing letters. It glows blue when orcs are near."})
        glow = [e for e in out["effects"] if e["kind"] == "glow"]
        self.assertEqual(len(glow), 1)
        self.assertEqual(glow[0]["colour"], "pale blue")
        self.assertEqual(glow[0]["when"], "orcs near")
        self.assertTrue(any(e["kind"] == "shine" for e in out["effects"]))
        for text in (out["model"]["prompt"], out["picture"]["prompt"], out["model"]["texture_prompt"]):
            self.assertIsNone(LIGHT_FORMS.search(text), LIGHT_FORMS.search(text) and text)
            self.assertNotIn("blue when", text)
        self.assertIn("polished steel edge", out["picture"]["prompt"])
        self.assertIn("pale steel", out["model"]["prompt"])
        self.assertNotIn("stone", out["model"]["prompt"])
        self.assertIn("unlit", out["picture"]["prompt"])
        self.assertEqual(out["culture"], "elven-noldor")

    def test_sting_by_name_alone(self):
        out = self.make({"name": "Sting", "kind": "dagger"})
        self.assertEqual(out["effects"][0], {"kind": "glow", "colour": "pale blue", "when": "orcs near",
                                             "from": "the name sting"})

    def test_lit_lamp_is_modelled_unlit(self):
        out = self.make({"class": "prop", "name": "a lit lamp", "description":
                         "A tall lamp of pale stone with a lantern at the top, lit and burning softly."})
        self.assertEqual(out["name"], "lamp")
        self.assertEqual([e["kind"] for e in out["effects"]], ["flame"])
        self.assertIn("A tall lamp of pale stone with a lantern at the top.", out["picture"]["prompt"])
        for text in (out["model"]["prompt"], out["picture"]["prompt"]):
            self.assertIsNone(LIGHT_FORMS.search(text))
            self.assertNotRegex(text, r"\blit\b")

    def test_brazier_glowing_staff_glowstick(self):
        brazier = self.make({"class": "prop", "name": "an iron brazier", "description": "A fire burns in it."})
        self.assertEqual(brazier["effects"][0]["kind"], "flame")
        self.assertNotIn("burns", brazier["picture"]["prompt"])
        staff = self.make({"name": "a glowing staff", "kind": "staff"})
        self.assertEqual(staff["name"], "staff")
        self.assertEqual(staff["effects"][0]["kind"], "glow")
        stick = self.make({"class": "item", "name": "a glowstick"})
        self.assertEqual(stick["name"], "stick")
        self.assertEqual(stick["effects"][0]["kind"], "glow")
        explicit = self.make({"class": "item", "name": "a stone", "effects": [{"kind": "glow", "colour": "white"}]})
        self.assertEqual(explicit["effects"][0]["colour"], "white")
        firepit = self.make({"class": "prop", "name": "a fire pit"})
        self.assertEqual(firepit["name"], "fire pit")
        self.assertEqual(firepit["effects"], [])

    def test_gold_is_dull(self):
        out = self.make({"class": "item", "name": "a golden cup", "description": "A cup of gleaming gold."})
        self.assertEqual(out["name"], "dull gold cup")
        self.assertIn("A cup of dull gold.", out["picture"]["prompt"])

    def test_gear_motifs_for_characters(self):
        figure = self.make({"class": "character", "name": "a hobbit scout", "culture": "hobbit"})
        self.assertIn("brass buttons", figure["picture"]["prompt"])
        self.assertNotIn("round doors", figure["picture"]["prompt"])
        bench = self.make({"class": "prop", "name": "a bench", "culture": "hobbit"})
        self.assertIn("round doors", bench["picture"]["prompt"])

    def test_gems_only_when_asked(self):
        plain = self.make({"name": "a round shield", "kind": "shield"})
        self.assertIn("gems", plain["picture"]["negative"])
        self.assertIn("crystals", plain["model"]["negative"])
        jewel = self.make({"name": "a bejewelled shield", "kind": "shield",
                           "description": "A round shield set with rubies around its boss."})
        for negative in (jewel["picture"]["negative"], jewel["model"]["negative"]):
            self.assertNotIn("gems", negative)
            self.assertNotIn("crystals", negative)
        self.assertIn("gems are matte", jewel["picture"]["prompt"])

    def test_hobbit_style_is_for_the_shire(self):
        out = self.make({"class": "building", "name": "a hobbit-hole", "zone": "bree"})
        self.assertNotEqual(out["culture"], "hobbit")
        self.assertEqual(out["culture"], "bree")
        self.assertTrue(any("Shire only" in w for w in out["warnings"]))
        self.assertNotIn("Hobbits of the Shire", out["picture"]["prompt"])
        self.assertNotIn("mustard", out["picture"]["prompt"])
        explicit = self.make({"class": "prop", "name": "a bench", "culture": "hobbit", "zone": "Rivendell"})
        self.assertNotEqual(explicit["culture"], "hobbit")
        self.assertTrue(any("Shire only" in w for w in explicit["warnings"]))
        shire = self.make({"class": "building", "name": "a hobbit-hole", "zone": "the Shire"})
        self.assertEqual(shire["culture"], "hobbit")
        self.assertIn("mustard yellow, olive-brown, russet", shire["picture"]["prompt"])
        self.assertFalse(any("Shire only" in w for w in shire["warnings"]))
        nowhere = self.make({"class": "item", "name": "a hobbit pipe"})
        self.assertEqual(nowhere["culture"], "hobbit")
        self.assertTrue(any("no zone" in w for w in nowhere["warnings"]))

    def test_culture_source(self):
        cases = [
            ({"class": "prop", "name": "a chair", "culture": "rohirrim", "zone": "moria"}, "rohirrim", "explicit"),
            ({"class": "prop", "name": "an orcish rack", "zone": "lhun-valley"}, "orc", "keyword"),
            ({"class": "prop", "name": "a rack", "description": "Made by Numenorean smiths."}, "dunedain", "keyword"),
            ({"class": "prop", "name": "a rack", "zone": "moria"}, "dwarven-ruined", "zone"),
            ({"class": "creature", "name": "a black warg", "zone": "moria"}, "wild", "class"),
            ({"class": "creature", "name": "a cave-troll", "zone": "moria"}, "troll", "keyword"),
            ({"class": "prop", "name": "a rack"}, None, "none"),
            ({"class": "prop", "name": "a crate", "zone": "old-forest"}, None, "none"),
            ({"class": "prop", "name": "a mossy boulder", "zone": "moria"}, "wild", "keyword"),
            ({"class": "prop", "name": "a rack", "culture": "none", "zone": "moria"}, None, "explicit"),
        ]
        for thing, culture, source in cases:
            out = self.make(thing)
            self.assertEqual((out["culture"], out["culture_source"]), (culture, source), thing)
            self.assertTrue(out["culture_reason"])
        refined = self.make({"class": "prop", "name": "an elven bench", "zone": "eregion"})
        self.assertEqual((refined["culture"], refined["culture_source"]), ("elven-ruin", "keyword"))
        self.assertEqual(refined["age"], "ruined")
        accents = self.make({"class": "prop", "name": "a Númenórean throne"})
        self.assertEqual(accents["culture"], "dunedain")
        neutral = self.make({"class": "prop", "name": "a rack"})
        self.assertIn("of no one people", neutral["picture"]["prompt"])

    def test_age(self):
        self.assertEqual(self.make({"class": "prop", "name": "a chair", "age": "new"})["age"], "new")
        self.assertEqual(self.make({"class": "prop", "name": "a battered chair"})["age"], "worn")
        self.assertEqual(self.make({"class": "prop", "name": "a chair"})["age"], "kept")
        self.assertEqual(self.make({"class": "prop", "name": "an orc rack"})["age"], "worn")
        self.assertIsNone(self.make({"class": "prop", "name": "a cracked boulder"})["age"])
        worn = self.make({"class": "prop", "name": "a chair", "age": "worn"})
        self.assertIn("Worn by long use", worn["picture"]["prompt"])

    def test_zone_names(self):
        self.assertEqual(prompt.zone_slug("the Lhûn Valley"), "lhun-valley")
        self.assertEqual(prompt.zone_slug("The Grey Havens"), "grey-havens")
        self.assertEqual(prompt.zone_slug("Dol Guldur"), "dol-guldur")
        self.assertEqual(prompt.zone_slug("lhun-valley"), "lhun-valley")
        out = self.make({"class": "prop", "name": "a bench", "zone": "the Lhûn Valley"})
        self.assertEqual(out["zone"], "lhun-valley")
        self.assertEqual(out["culture"], "elven-noldor")
        painting = os.path.join(prompt.AREA_IMAGES, "areas", "lhun-valley.jpg")
        if os.path.exists(painting):
            self.assertEqual(out["reference_image"], os.path.abspath(painting))
            self.assertTrue(any("import" in step and "zones/lhun-valley/painting" in step for step in out["then"]))
            self.assertTrue(any(step.startswith("tools/images/img.py edit") and "--with zones/lhun-valley/painting"
                                in step for step in out["then"]))

    def test_zone_line_has_no_light_or_gold(self):
        out = self.make({"class": "building", "name": "a harbour house", "zone": "grey-havens"})
        line = [s for s in prompt.sentences(out["picture"]["prompt"]) if s.startswith("Made in")]
        self.assertEqual(line, ["Made in Grey Havens: pale cream stone, slate-blue water."])
        self.assertNotIn("gold", out["picture"]["prompt"].replace("no gold", ""))
        self.assertIsNone(LIGHT_FORMS.search(out["picture"]["prompt"]))
        self.assertIn("Local building look: Tall towers with pointed arches.", out["picture"]["prompt"])
        self.assertEqual(out["effects"], [])
        weapon = self.make({"name": "a sword", "zone": "grey-havens"})
        self.assertNotIn("Made in", weapon["picture"]["prompt"])

    def test_without_zones_file(self):
        family = prompt.Family(zones_path=os.path.join(tempfile.gettempdir(), "no-such-zones-file.json"))
        out = self.make({"class": "prop", "name": "a bench", "zone": "grey-havens"}, family=family)
        self.assertTrue(any("no zones.json" in w for w in out["warnings"]))
        self.assertNotIn("Made in", out["picture"]["prompt"])
        self.assertEqual(out["culture"], "elven-noldor")
        self.assertIn("zone_defaults", out["culture_reason"])

    def test_old_weapon_input(self):
        out = self.make({"name": "an ornate steel-shafted warhammer (battered)", "examine": "A heavy hammer.",
                         "kind": "hammer", "two_handed": True})
        self.assertEqual((out["class"], out["kind"], out["name"]), ("weapon", "hammer", "ornate steel-shafted warhammer"))
        self.assertIn("held in two hands", out["model"]["prompt"])
        self.assertTrue(any("normalise_weapon.py -- --source meshy --kind hammer" in s for s in out["then"]))
        self.assertEqual(out["model"]["target_polycount"], 700)
        guessed = self.make({"name": "a long curved scimitar"})
        self.assertEqual(guessed["kind"], "curved")

    def test_no_side_view_no_art_style(self):
        for cls in self.family.classes:
            dumped = json.dumps(self.make({"class": cls, "name": "a thing", "examine": LONG}))
            self.assertNotIn("side view", dumped)
            self.assertNotIn("art_style", dumped)
            self.assertNotIn("realistic", dumped.replace("realistic adult proportions", ""))

    def test_models(self):
        t2 = self.make({"class": "prop", "name": "a crate"}, model="meshy-t2")
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
        import meshy   # the bodies must pass the API v2 field check meshy.py runs before sending
        t2 = self.make({"class": "prop", "name": "a crate"}, model="meshy-t2")
        for body in (t2["model"]["text3d_body"], t2["model"]["image3d_body"]):
            self.assertEqual(body["ai_model"], "meshy-t2")
            self.assertNotIn("should_remesh", body)
            self.assertNotIn("image_url", body)
            self.assertIn("target_polycount", body)
            self.assertEqual(body["texture_model"], "meshy-7")   # it carries a texture prompt, which meshy-n1 refuses
            meshy.check_v2({k: v for k, v in body.items() if k != "_indemma"}, "test")
        t25 = self.make({"class": "prop", "name": "a crate"}, model="meshy-t2.5")
        for body in (t25["model"]["text3d_body"], t25["model"]["image3d_body"]):
            self.assertEqual(body["ai_model"], "meshy-t2.5")
            self.assertNotIn("should_remesh", body)
        latest = self.make({"class": "prop", "name": "a crate"}, model="latest")
        for body in (latest["model"]["text3d_body"], latest["model"]["image3d_body"]):
            self.assertNotIn("model_type", body)
            self.assertTrue(body["should_remesh"])
        self.assertTrue(any("--model latest" in s and "# 30 credits" in s for s in latest["then"]))

    def test_cli(self):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as handle:
            json.dump([{"class": "prop", "name": "a crate"}, {"name": "a sword"}], handle)
        try:
            out = io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(prompt.main([handle.name, "--model", "meshy-t2"]), 0)
            data = json.loads(out.getvalue())
            self.assertEqual(len(data), 2)
            self.assertNotIn("should_remesh", data[0]["model"]["image3d_body"])
            out = io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(prompt.main([handle.name]), 0)
            self.assertEqual(json.loads(out.getvalue())[1]["model"]["ai_model"], "meshy-t2")
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(prompt.main([handle.name, "--send"]), 2)
        finally:
            os.unlink(handle.name)

    def test_classes(self):
        figure = self.make({"class": "character", "name": "a ranger of the North", "size_m": 1.9})
        self.assertIn("loose fists", figure["picture"]["prompt"])
        self.assertIn("T-pose", figure["picture"]["prompt"])
        self.assertIn("nothing in the hands", figure["picture"]["prompt"])
        self.assertEqual(figure["model"]["image3d_body"]["pose_mode"], "a-pose")
        self.assertTrue(any("rig " in s and "--height 1.9" in s for s in figure["then"]))
        self.assertTrue(any("--pose t-pose" in s for s in figure["then"]))
        # The free picture first (ChatGPT in bulk), Meshy's as the fallback.
        free = next(i for i, s in enumerate(figure["then"]) if "bulk_images.py export" in s)
        paid = next(i for i, s in enumerate(figure["then"]) if "img.py new" in s)
        self.assertLess(free, paid)
        self.assertIn("the fallback", figure["then"][paid])
        door = self.make({"class": "wall_module", "kind": "door", "name": "a dwarven door leaf", "zone": "moria"})
        self.assertIn("1.38 m wide, 2.69 m high and 0.25 m deep", door["model"]["prompt"])
        self.assertIn("1.44 x 2.75 m opening", door["picture"]["prompt"])
        self.assertNotIn("round-topped", door["picture"]["prompt"])
        self.assertFalse(any("archway's clear opening" in w for w in door["warnings"]))
        elven = self.make({"class": "wall_module", "kind": "door", "name": "a door leaf", "zone": "grey-havens"})
        self.assertIn("One of a pair of leaves", elven["picture"]["prompt"])
        plain = self.make({"class": "wall_module", "kind": "door", "name": "a door leaf"})
        self.assertTrue(any("archway's clear opening" in w for w in plain["warnings"]))
        self.assertTrue(any("ordered as a set" in s for s in door["then"]))
        self.assertTrue(any("--smooth --texture 1024" in s for s in door["then"]))
        icon = self.make({"class": "social", "name": "a bow of greeting"})
        self.assertEqual(icon["class"], "icon")
        self.assertIn("transparent background", icon["picture"]["prompt"])
        self.assertFalse(any("image3d" in s for s in icon["then"]))
        with self.assertRaises(ValueError):
            self.make({"class": "spaceship", "name": "x"})
        for cls in self.family.classes:
            out = self.make({"class": cls, "name": "a thing"})
            self.assertTrue(re.match(r"^[a-z0-9][a-z0-9-]*(/[a-z0-9][a-z0-9-]*){1,3}$", out["picture"]["id"]))
            self.assertIn("plain light grey background" if cls != "icon" else "transparent", out["picture"]["prompt"])

    def test_real_zones_file(self):
        if not os.path.exists(prompt.ZONES):
            self.skipTest("no tools/meshy/zones.json")
        family = prompt.Family()
        for slug, entry in family.zones.items():
            if slug.startswith("_"):
                continue
            for cls in ("prop", "building", "wall_module", "character"):
                out = self.make({"class": cls, "name": "a thing", "zone": entry["name"], "examine": LONG}, family=family)
                self.assertEqual(out["zone"], slug)
                self.assertLessEqual(len(out["picture"]["prompt"]), 1800)
                self.assertIsNone(LIGHT_FORMS.search(out["picture"]["prompt"]), slug)
                zone_line = [s for s in prompt.sentences(out["picture"]["prompt"]) if s.startswith("Made in")]
                for line in zone_line:
                    self.assertNotRegex(line, r"\b(gold|golden|light|glow|sky|haze|dusk)\b", slug)


if __name__ == "__main__":
    result = unittest.main(exit=False, verbosity=1).result
    print("longest prompts seen: model %(model)d, picture %(picture)d characters" % SEEN, file=sys.stderr)
    sys.exit(0 if result.wasSuccessful() else 1)
