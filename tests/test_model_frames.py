"""Pictures a 3D model is made from (the user, 2026-10-27: "We also need a proof-reading check of the images. This
short arms, long legs disaster wasn't good."): the frame a mob is drawn in by its body kind, its prompt from the
brief's look and MUME's own words, the automatic checks of a picture, and several views of one complex creature (the
user: "for very complex mobs, we have a possibility to use several images").
"""
import importlib.util
import os
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "images"))


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


frames = load("model_frames", "tools/images/model_frames.py")
try:
    import numpy
    from PIL import Image
except ImportError:  # pragma: no cover - the checks need both
    numpy = None

GREY = (200, 200, 200)


def picture(folder, name, size, boxes, noise=False):
    """A light grey canvas with dark rectangles (x0, y0, x1, y1) on it; with noise, a busy background."""
    width, height = size
    pixels = numpy.full((height, width, 3), GREY, dtype=numpy.uint8)
    if noise:
        pixels = numpy.random.default_rng(1).integers(0, 255, (height, width, 3), dtype=numpy.uint8)
    for x0, y0, x1, y1 in boxes:
        pixels[y0:y1, x0:x1] = (60, 50, 40)
    path = os.path.join(folder, name)
    Image.fromarray(pixels).save(path)
    return path


def record(slug, archetype, look="", names=None, room=None, key=""):
    return ({"id": "mob:" + slug, "subject": {"key": key}},
            {"archetype": archetype, "look": look, "colours": ["ash grey"], "height_m": 0.8,
             "input": {"names": names or [], "room": room or []}})


class Prompts(unittest.TestCase):
    def test_kind_by_archetype(self):
        self.assertEqual(frames.kind_of("wolf"), "quadruped")
        self.assertEqual(frames.kind_of("spider"), "many_legs")
        self.assertEqual(frames.kind_of("fowl"), "bird")
        self.assertEqual(frames.kind_of("snake"), "serpent")
        self.assertEqual(frames.kind_of("orc"), "biped")

    def test_quadruped_prompt(self):
        thing, brief = record("grey-wolf", "wolf", "A grey wolf with a bushy tail. It snarls with its head low. Keep "
                              "the pack wolf, with a blue tint.", names=["A grey wolf"], key="grey wolf")
        made = frames.prompt_for(thing, brief, {"grey wolf": {"sources": {"mumedb": [{"description":
                                 "The most common of wolves.\nThe grey wolf is in an excellent condition."}]}}})
        self.assertEqual((made["kind"], made["size"], made["rig"]), ("quadruped", "1024x1024", "quadruped"))
        text = made["prompt"]
        self.assertIn("grey wolf standing square on exactly four legs", text)
        self.assertIn("A grey wolf with a bushy tail.", text)
        self.assertNotIn("snarls", text, "a pose in the look gives way to the neutral stance")
        self.assertNotIn("Keep the pack wolf", text, "a sentence about the model is no look")
        self.assertIn('"The most common of wolves."', text)
        self.assertNotIn("condition", text, "the condition line is cut from the game's words")
        self.assertIn("plain flat light grey background", text)

    def test_model_words_give_way_to_the_creature(self):
        thing, brief = record("wild-ox", "cattle", "Use the pack Cow body, made larger and heavier, as a wild ox: a shaggy "
                              "dark coat and long pale horns. It stands head-low and ready to charge.", names=["A wild ox"])
        self.assertEqual(frames.look_of(brief, "wild ox"), "A shaggy dark coat and long pale horns.")
        thing, brief = record("mule", "pony", "The pack Donkey made stockier, with long ears. It wears a leather pack "
                              "saddle. Today's donkey body fits, but recoloured.", names=["A mountain mule"])
        self.assertEqual(frames.look_of(brief, "mountain mule"),
                         "A mountain mule, stockier, with long ears. It wears a leather pack saddle.")

    def test_held_things_and_instructions_go(self):
        # orcs-trolls-1: a weapon is its own model in the game, and a brief's words to the modeller are no look.
        thing, brief = record("orc-slavemaster", "orc", "A burly orc in a stained jerkin. He holds a long whip, with a "
                              "cudgel at his hip. Retint the goblin body to swart grey.", names=["An orc slavemaster"])
        self.assertEqual(frames.look_of(brief, "orc slavemaster"), "A burly orc in a stained jerkin.")
        thing, brief = record("troll", "troll", "A huge troll with a slack jaw, and grips a crude club of wood.",
                              names=["A troll"])
        self.assertEqual(frames.look_of(brief, "troll"), "A huge troll with a slack jaw.")

    def test_biped_asks_for_full_arms_and_empty_hands(self):
        thing, brief = record("orc-soldier", "orc", names=["An orc soldier"])
        made = frames.prompt_for(thing, brief, {})
        self.assertEqual((made["kind"], made["size"]), ("biped", "1024x1024"))
        self.assertIn("as wide as the figure is tall", made["prompt"])
        self.assertIn("No weapon, no shield", made["prompt"])

    def test_study_of_2026_10_27(self):
        # docs/references/tripo-pictures-2026-10-27.md: square canvases, the legs counted, flyers from above.
        thing, brief = record("forest-spider", "spider", names=["A forest spider"])
        made = frames.prompt_for(thing, brief, {})
        self.assertIn("on all its eight legs", made["prompt"])
        self.assertTrue(made["rig"].startswith("octopod"))
        thing, brief = record("large-bat", "bat", names=["A large bat"])
        made = frames.prompt_for(thing, brief, {})
        self.assertIn("Seen from above", made["prompt"])
        self.assertEqual((made["size"], made["rig"]), ("1024x1024", "avian"))
        self.assertTrue(all(frames.prompt_for(*record("x", a, names=["An x"]), {})["size"] == "1024x1024"
                            for a in ("wolf", "spider", "fowl", "bat", "snake", "orc")))

    def test_room_line_name(self):
        thing, brief = record("line-a-partridge", "fowl", room=["A partridge attempts to hide in the undergrowth."])
        self.assertEqual(frames.what_of(thing, brief), "partridge")
        thing, brief = record("line-eagle", "bird", room=["A large eagle soars above you."])
        self.assertEqual(frames.what_of(thing, brief), "large eagle")

    def test_views(self):
        thing, brief = record("kraken", "beast", names=["The kraken"])
        front = frames.prompt_for(thing, brief, {}, "front")
        back = frames.prompt_for(thing, brief, {}, "back", {"n": 1, "file": "001-kraken-front.png"})
        self.assertIn(frames.VIEWS["front"], front["prompt"])
        self.assertNotIn(frames.FRAMES["quadruped"]["view"], front["prompt"], "the view asked replaces the frame's own")
        self.assertIn("The very same creature as in picture 1 (001-kraken-front.png)", back["prompt"])


@unittest.skipIf(numpy is None, "numpy and Pillow are needed")
class Checks(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def test_good_beast(self):
        path = picture(self.dir.name, "wolf.png", (1024, 1024), [(120, 250, 900, 760)])
        refused, notes = frames.check(path, "quadruped")
        self.assertEqual((refused, notes), ([], []))

    def test_cut_off(self):
        path = picture(self.dir.name, "cut.png", (1024, 1024), [(0, 250, 900, 760)])
        refused, _ = frames.check(path, "quadruped")
        self.assertTrue(any("touches the left edge" in r for r in refused), refused)

    def test_busy_background(self):
        path = picture(self.dir.name, "busy.png", (1024, 1024), [(120, 250, 900, 760)], noise=True)
        refused, _ = frames.check(path, "quadruped")
        self.assertTrue(any("background is not plain" in r for r in refused), refused)

    def test_short_arms(self):
        # A T-pose figure 800 high whose arms span only 560: the player bodies' disaster.
        path = picture(self.dir.name, "short.png", (1024, 1024), [(232, 100, 792, 900)])
        refused, _ = frames.check(path, "biped")
        self.assertTrue(any("arms are short" in r for r in refused), refused)
        path = picture(self.dir.name, "full.png", (1024, 1024), [(112, 112, 912, 912)])
        self.assertEqual(frames.check(path, "biped")[0], [])

    def test_small_figure(self):
        path = picture(self.dir.name, "small.png", (1024, 1024), [(400, 450, 700, 600)])
        _, notes = frames.check(path, "quadruped")
        self.assertTrue(any("fills little" in n for n in notes), notes)

    def test_views_agree(self):
        same = [picture(self.dir.name, "a.png", (1024, 1024), [(100, 200, 900, 800)]),
                picture(self.dir.name, "b.png", (1024, 1024), [(300, 205, 700, 805)])]
        self.assertEqual(frames.views_agree(same), [])
        apart = same + [picture(self.dir.name, "c.png", (1024, 1024), [(300, 400, 700, 800)])]
        self.assertTrue(frames.views_agree(apart))


class Blocks(unittest.TestCase):
    def test_views_make_one_block_each(self):
        bulk = load("bulk_images", "tools/images/bulk_images.py")
        thing = {"id": "mob:kraken", "subject": {"key": "kraken"}, "briefs": [{"archetype": "beast", "look": "",
                 "input": {"names": ["The kraken"]}, "brief": "x"}], "active": {"brief": 0}}
        blocks = bulk.model_blocks(thing, 4, ["front", "left", "back"], {})
        self.assertEqual([b["n"] for b in blocks], [4, 5, 6])
        self.assertEqual([b["file"] for b in blocks], ["004-kraken-front.png", "005-kraken-left.png", "006-kraken-back.png"])
        self.assertEqual(blocks[0]["picture_id"], "things/mob/kraken-front")
        self.assertIn("picture 4 (004-kraken-front.png)", blocks[2]["prompt"])
        self.assertTrue(all(b["kind"] == "quadruped" for b in blocks))
        one = bulk.model_blocks(thing, 1, [], {})
        self.assertEqual((len(one), one[0]["picture_id"]), (1, "things/mob/kraken-model"))


if __name__ == "__main__":
    unittest.main()
