"""Every opening's dark is OpeningDark's (FIX.715): no drawer of the client makes its own unlit near-black fill.

The user, 2026-11-29: "the black oval/circle/square marking the exit must fit the opening, and should NOT be plain black: some
colour variation, some depth". The flat fills were each drawer's own unlit near-black material (a cave mouth's plug and funnel, a
portal's way in, a barrow's, a hill's and a door's recess, a burrow, a hollow, a chimney's mouths, a recess's back, a rock's veil);
they now ask OpeningDark (src/runtime/render/opening_dark.gd) for the one shaded dark that fits its piece. This forbids the old way
across src/runtime: a material made unlit (UNSHADED, SHADING_MODE_UNSHADED) whose colour is near black, and a fill painted near black
in its vertex colour (set_color()), a literal or a constant of the same file. Ratchet: none.
"""
from __future__ import annotations

import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
RUNTIME = ROOT / "src" / "runtime"
# The one place an opening's dark is made.
OWN = {RUNTIME / "render" / "opening_dark.gd"}
# Unlit near-black fills that are no opening, each with its reason.
NOT_AN_OPENING = {
    # Durin's Chimney's plate far down its shaft, under the level: "dark only" by design (MAPEDIT.22), never seen as an opening
    ("src/runtime/world/chimney_shaft.gd", "Color.BLACK"),
    # a ceiling lost in darkness and the veil under it: the dark under rock (facts.json light.cave_dark, CaveLight's own), no way in
    ("src/runtime/render/cave_light.gd", "UNSEEN"),
}
# Near black: no channel over this.
NEAR_BLACK = 0.1

COLOR = re.compile(r"Color\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*(?:,\s*([0-9.]+))?")
CONST = re.compile(r"^const\s+(\w+)\s*(?::\s*Color)?\s*:?=\s*(Color\([^)]*\)|Color\.BLACK)", re.M)
STANDARD = re.compile(r"MaterialLibrary\.standard\(\s*(Color\([^)]*\)|Color\.BLACK|\w+)\s*,[^\n]*UNSHADED")
# A fill painted near black in its vertex colour (a SurfaceTool's set_color()), as WayBuilder's throat and a mouth's disc were.
VERTEX = re.compile(r"\.set_color\(\s*(Color\([^)]*\)|Color\.BLACK|\w+)\s*\)")
ALBEDO = re.compile(r"\.albedo_color\s*=\s*(Color\([^)]*\)|Color\.BLACK|\w+)")


def near_black(text: str, consts: dict[str, str]) -> bool:
    text = consts.get(text, text)
    if text == "Color.BLACK":
        return True
    found = COLOR.match(text)
    if not found:
        return False
    red, green, blue, alpha = found.groups()
    # a colour drawn invisible (a depth pass's) is no fill
    return max(float(red), float(green), float(blue)) < NEAR_BLACK and (alpha is None or float(alpha) > 0.0)


PASSAGE_SHADER = RUNTIME / "world" / "shaders" / "opening_dark.gdshader"


def mix(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def smoothstep(low: float, high: float, x: float) -> float:
    t = min(max((x - low) / (high - low), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def passage_shares(code: str, depth: float, open_front: float) -> tuple[float, float, list[float]]:
    """The passage's ambient share, the share of its stone's colour against the dark, and each face's factor on that colour, worked
    from the shader's own lines at a depth down the passage."""
    def line(pattern: str) -> str:
        found = re.search(pattern, code)
        if not found:
            raise AssertionError("the passage shader has no line %s" % pattern)
        return found.group(1)

    names = {"mix": mix, "smoothstep": smoothstep, "u": depth, "open_front": open_front}
    for name in ("PASSAGE_LONG", "FRONT_REACH"):
        names[name] = float(line(r"const float %s = ([0-9.]+);" % name))
    lit = eval(line(r"float lit = ([^;]+);"), names)
    front = eval(line(r"near_front = (open_front [^;]+);"), names)
    names.update(lit_in=lit, front_in=front, near_front=front)
    factors = []
    for level, shade in re.findall(r"level = ([0-9.]+);\s*shade = \(([0-9.]+) \+", code):
        names["level"] = float(level)
        factors.append(float(shade) * eval(line(r"shade \*= ([^;]+);"), names))
    return eval(line(r"AO = lit_in >= 0\.0 \? (.+?) : \(shape"), names), lit, factors


def offenders() -> list[str]:
    out = []
    for path in sorted(RUNTIME.rglob("*.gd")):
        if path in OWN:
            continue
        source = path.read_text(encoding="utf-8")
        consts = dict(CONST.findall(source))
        lines = source.splitlines()
        for number, line in enumerate(lines, 1):
            for found in STANDARD.finditer(line):
                if (str(path.relative_to(ROOT)), found.group(1)) in NOT_AN_OPENING:
                    continue
                if near_black(found.group(1), consts):
                    out.append("%s:%d %s" % (path.relative_to(ROOT), number, line.strip()))
            for found in VERTEX.finditer(line):
                if (str(path.relative_to(ROOT)), found.group(1)) in NOT_AN_OPENING:
                    continue
                if near_black(found.group(1), consts):
                    out.append("%s:%d %s" % (path.relative_to(ROOT), number, line.strip()))
            for found in ALBEDO.finditer(line):
                # an albedo set near black on a material made unlit a few lines round it
                near = "\n".join(lines[max(0, number - 6):number + 6])
                if "SHADING_MODE_UNSHADED" in near and near_black(found.group(1), consts):
                    out.append("%s:%d %s" % (path.relative_to(ROOT), number, line.strip()))
    return out


class OpeningDarkRule(unittest.TestCase):
    def test_no_unlit_near_black_fill_outside_opening_dark(self):
        self.assertEqual(offenders(), [], "an opening's dark is OpeningDark's (FIX.715): ask OpeningDark.volume/arch/flat/fan")

    def test_an_open_fronted_passage_has_faces_for_the_light_to_fall_on(self):
        mouth = (RUNTIME / "rooms" / "cave_mouth.gd").read_text(encoding="utf-8")
        built = mouth.split("static func build_abutment_opening")[1].split("static func")[0]
        self.assertRegex(built, r"arch_fan\([^\n]*Vector3\.FORWARD[^\n]*\n[^\n]*, true\)")
        self.assertRegex(PASSAGE_SHADER.read_text(encoding="utf-8"), r"if \(open_front > 0\.0\) \{[^}]*NORMAL = ")

    def test_an_open_fronted_passage_is_lit_by_the_sky_at_its_front_only(self):
        code = PASSAGE_SHADER.read_text(encoding="utf-8")
        ambient, stone, factors = passage_shares(code, 0.0, 1.0)
        self.assertEqual((ambient, stone, len(factors)), (1.0, 1.0, 3))
        for factor in factors:
            self.assertAlmostEqual(factor, 1.0)
        ambient, stone, _factors = passage_shares(code, 3.0, 1.0)
        self.assertEqual((ambient, stone), (0.3, 0.0))
        ambient, _stone, factors = passage_shares(code, 0.0, 0.0)
        self.assertEqual(ambient, 1.0)
        self.assertEqual(factors, [0.95, 0.62, 0.45])

    def test_the_rule_sees_the_old_way(self):
        # the forms it forbids, read as the scan reads a file
        consts = dict(CONST.findall("const HOLE_DARK := Color(0.045, 0.04, 0.04)\n"))
        self.assertTrue(near_black("HOLE_DARK", consts))
        self.assertTrue(near_black("Color(0.03, 0.03, 0.035)", {}))
        self.assertTrue(near_black("Color.BLACK", {}))
        self.assertFalse(near_black("Color(0.3, 0.55, 0.25)", {}))
        self.assertTrue(STANDARD.search("var dark := MaterialLibrary.standard(Color(0.03, 0.03, 0.035), 1.0, MaterialLibrary.UNSHADED)"))


if __name__ == "__main__":
    unittest.main()
