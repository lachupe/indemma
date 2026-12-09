"""The look as data (FEAT.493, Fable's THEME.md 5.2-5.4): data/ui/tokens.json, metrics.json and themes/*.json.

- every theme file has a label and every token of tokens.json, and no other, once its `extends` is resolved; every
  value parses as UiTheme reads it ("#rrggbb", "#rrggbbaa", [r, g, b], [r, g, b, a] in 0..1); `extends` names a
  palette here and makes no circle; the three offered (the user, 2026-12-04: "make westmarch default offer 3 for
  selection") are there, Westmarch first and standing alone, each with a note for its card;
- the contrast floors (tokens.json: each read token against its grounds, composited as the game draws them) and the
  colour-blind floors (its pairs, Machado 2009 at full severity, CIE76) hold for every palette that does not say
  `"exempt_floors": true` (no game palette does);
- the floors' arithmetic is held on synthetic palettes, so it is known to bite before a palette needs it;
- metrics.json holds numbers only, the pads as [side, upright].

    python3 -m unittest tests.test_ui_theme_files
"""
import glob
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "data", "ui")
DEFAULT = "westmarch"
OFFERED = ["westmarch", "imladris", "gondor"]

HEX = re.compile(r"^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$")
CVD = {
    "protan": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
    "deutan": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
}


def load(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def parse_colour(value):
    """(r, g, b, a) in 0..1, or None: the forms UiTheme.parse_colour() reads."""
    if isinstance(value, str):
        if not HEX.match(value):
            return None
        parts = [int(value[i:i + 2], 16) / 255.0 for i in range(1, len(value), 2)]
        return tuple(parts) if len(parts) == 4 else tuple(parts) + (1.0,)
    if isinstance(value, list) and len(value) in (3, 4):
        if not all(isinstance(x, (int, float)) and not isinstance(x, bool) and 0.0 <= x <= 1.0 for x in value):
            return None
        return tuple(float(x) for x in value) + (() if len(value) == 4 else (1.0,))
    return None


def over(fg, bg):
    """`fg` (r, g, b, a) composited over the opaque `bg` (r, g, b)."""
    a = fg[3]
    return tuple(fg[i] * a + bg[i] * (1.0 - a) for i in range(3))


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def unlin(c):
    c = min(1.0, max(0.0, c))
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def luminance(c):
    r, g, b = (lin(x) for x in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def simulate(c, kind):
    if kind == "normal":
        return tuple(c[:3])
    linear = [lin(x) for x in c[:3]]
    m = CVD[kind]
    return tuple(unlin(sum(m[i][j] * linear[j] for j in range(3))) for i in range(3))


def lab(c):
    r, g, b = (lin(x) for x in c[:3])
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))


def delta_e(a, b):
    return sum((p - q) ** 2 for p, q in zip(lab(a), lab(b))) ** 0.5


def grounds(schema, values):
    """Each ground of tokens.json as an opaque (r, g, b): its token over its backdrop or over another ground."""
    defined = {k: v for k, v in schema["grounds"].items() if not k.startswith("_")}
    made = {}

    def ground(name):
        if name not in made:
            entry = defined[name]
            under = entry["over"]
            backdrop = parse_colour(under)[:3] if under.startswith("#") else ground(under)
            made[name] = over(values[entry["token"]], backdrop)
        return made[name]
    for name in defined:
        ground(name)
    return made


def floor_problems(schema, values):
    """Every contrast and colour-blind floor of tokens.json that `values` (token -> (r, g, b, a)) misses."""
    found = []
    under = grounds(schema, values)
    for token, entry in schema["tokens"].items():
        for floor in entry.get("floors", []):
            ground = under[floor["on"]]
            ratio = contrast(over(values[token], ground), ground)
            if ratio < floor["min"]:
                found.append("%s on %s: %.2f, under %.1f" % (token, floor["on"], ratio, floor["min"]))
    for pair in schema["pairs"]:
        if "a" not in pair:
            continue
        for kind in pair["under"]:
            distance = delta_e(simulate(values[pair["a"]], kind), simulate(values[pair["b"]], kind))
            if distance < pair["min_delta_e"]:
                found.append("%s / %s under %s: dE %.1f, under %s" % (pair["a"], pair["b"], kind, distance, pair["min_delta_e"]))
    return found


def theme_files():
    return {os.path.splitext(os.path.basename(p))[0]: load(p) for p in sorted(glob.glob(os.path.join(UI, "themes", "*.json")))}


def resolve(name, files, seen=()):
    """Palette `name`'s token -> raw value, `extends` resolved; raises on a circle or a missing base."""
    if name in seen:
        raise ValueError("a circle of extends: %s" % " -> ".join(seen + (name,)))
    data = files[name]
    values = {}
    if "extends" in data:
        if data["extends"] not in files:
            raise ValueError("%s extends %s, which is no theme file" % (name, data["extends"]))
        values.update(resolve(data["extends"], files, seen + (name,)))
    values.update(data["tokens"])
    return values


class TheFiles(unittest.TestCase):
    def setUp(self):
        self.schema = load(os.path.join(UI, "tokens.json"))
        self.tokens = list(self.schema["tokens"])
        self.files = theme_files()

    def test_the_schema_names_its_grounds_and_pairs(self):
        for name, entry in self.schema["tokens"].items():
            self.assertIsInstance(entry.get("colours"), str, name)
            for floor in entry.get("floors", []):
                self.assertIn(floor["on"], self.schema["grounds"], "%s's floor stands on an unknown ground" % name)
                self.assertGreater(floor["min"], 1.0, name)
        for ground, entry in self.schema["grounds"].items():
            if ground.startswith("_"):
                continue
            self.assertIn(entry["token"], self.tokens, ground)
            self.assertTrue(entry["over"] in self.schema["grounds"] or parse_colour(entry["over"]), ground)
        for pair in self.schema["pairs"]:
            if "a" in pair:
                self.assertIn(pair["a"], self.tokens)
                self.assertIn(pair["b"], self.tokens)
                self.assertTrue(set(pair["under"]) <= {"normal", "protan", "deutan"}, pair)

    def test_the_three_offered_are_there(self):
        self.assertEqual(sorted(self.files, key=lambda name: self.files[name]["order"]), OFFERED)
        self.assertNotIn("extends", self.files[DEFAULT], "the default stands alone")
        for name, data in self.files.items():
            self.assertTrue(data.get("note", "").strip(), "%s has a line for its card" % name)
            self.assertFalse(data.get("exempt_floors", False), "%s meets the floors" % name)

    def test_room_tints_are_the_mappers_defaults(self):
        """The minimap's dark and no-sundeath tints are MMapper's own defaults (configuration.cpp DEFAULT_DARK_COLOR,
        DEFAULT_NO_SUNDEATH_COLOR), opaque, in every theme that sets them; the glyph code multiplies them over the
        square and lets dark win (MapInfoGlyphs.room_tint)."""
        for name, theme in self.files.items():
            for token, wanted in (("map_info_dark", "#A19494"), ("map_info_nosun", "#D4C7C7")):
                if token in theme.get("tokens", {}):
                    got = parse_colour(theme["tokens"][token])
                    self.assertEqual(got, parse_colour(wanted), (name, token))
        self.assertIn("map_info_dark", self.files[DEFAULT]["tokens"])
        with open(os.path.join(ROOT, "src", "runtime", "hud", "map_info_glyphs.gd"), encoding="utf-8") as handle:
            src = handle.read()
        self.assertIn('return &"dark" if dark else (&"nosun" if nosun else &"")', src, "dark wins over no-sundeath")

    def test_every_file_has_every_token_and_no_other(self):
        for name, data in self.files.items():
            with self.subTest(theme=name):
                self.assertIsInstance(data.get("label"), str)
                self.assertTrue(data["label"].strip())
                self.assertIsInstance(data.get("tokens"), dict)
                unknown = sorted(set(data["tokens"]) - set(self.tokens))
                self.assertEqual(unknown, [], "tokens not in data/ui/tokens.json")
                values = resolve(name, self.files)
                missing = [t for t in self.tokens if t not in values]
                self.assertEqual(missing, [], "tokens with no value, extends resolved")
                bad = [t for t, v in values.items() if parse_colour(v) is None]
                self.assertEqual(bad, [], "values that are no colour")
                if "exempt_floors" in data:
                    self.assertIsInstance(data["exempt_floors"], bool)

    def test_the_floors_hold_unless_exempt(self):
        for name, data in self.files.items():
            if data.get("exempt_floors"):
                continue
            with self.subTest(theme=name):
                values = {t: parse_colour(v) for t, v in resolve(name, self.files).items()}
                self.assertEqual(floor_problems(self.schema, values), [])

    def test_the_floors_bite(self):
        values = {t: parse_colour(v) for t, v in resolve(DEFAULT, self.files).items()}
        grey = (0.5, 0.5, 0.5, 1.0)
        plain = dict(values, surface_window=(0.0, 0.0, 0.0, 1.0), text=(1.0, 1.0, 1.0, 1.0))
        dull = dict(plain, text=grey, warning=grey, danger=grey)
        found = floor_problems(self.schema, dull)
        self.assertTrue(any(line.startswith("text on window") for line in found), found)
        self.assertTrue(any(line.startswith("warning / danger under deutan") for line in found), found)
        apart = dict(dull, text=(1.0, 1.0, 1.0, 1.0))
        self.assertFalse(any(line.startswith("text on window") for line in floor_problems(self.schema, apart)))

    def test_extends_resolves_and_refuses_circles(self):
        files = {"a": {"label": "A", "tokens": {"text": "#ffffff"}}, "b": {"label": "B", "extends": "a", "tokens": {}},
                 "c": {"label": "C", "extends": "d", "tokens": {}}, "d": {"label": "D", "extends": "c", "tokens": {}}}
        self.assertEqual(resolve("b", files), {"text": "#ffffff"})
        with self.assertRaises(ValueError):
            resolve("c", files)

    def test_the_value_forms(self):
        self.assertEqual(parse_colour("#ff0000"), (1.0, 0.0, 0.0, 1.0))
        self.assertEqual(parse_colour([0.5, 0.25, 0, 0.5]), (0.5, 0.25, 0.0, 0.5))
        for bad in ["red", "#ff00", [1, 2, 3], [0.1, 0.2], "#gg0000", None, [True, 0, 0]]:
            self.assertIsNone(parse_colour(bad), bad)

    def test_metrics_are_numbers(self):
        metrics = load(os.path.join(UI, "metrics.json"))
        for group, entries in metrics.items():
            if group.startswith("_"):
                continue
            for name, value in entries.items():
                if name.startswith("_"):
                    continue
                if group == "pads":
                    self.assertTrue(isinstance(value, list) and len(value) == 2, name)
                    self.assertTrue(all(isinstance(x, (int, float)) and x >= 0 for x in value), name)
                else:
                    self.assertTrue(isinstance(value, (int, float)) and value >= 0, "%s.%s" % (group, name))


if __name__ == "__main__":
    unittest.main()
