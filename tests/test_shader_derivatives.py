"""Fragment derivatives need adjacent pixels, including the pixels discarded by a dither mask."""
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import shader_inputs as shaders

ENTRIES = ("world/land", "world/land_lit", "world/cave_shell_top", "world/water_reach", "world/water_reach_ssr",
           "world/water_surface", "world/water_surface_ssr", "houses/house_wall", "houses/house_wall_cut", "houses/house_relief",
           "houses/house_relief_cut")
DERIVATIVES = {"texture", "textureProj", "fwidth", "dFdx", "dFdy"}


def hazards(code):
    """Check braced varying branches and early exits, including calls to helpers needing a whole quad."""
    functions = shaders.functions_of(code)
    reachable = shaders.reachable(functions, ("fragment",))
    uniform = set(re.findall(r"\buniform\s+\w+\s+(\w+)", code))
    needed = set(DERIVATIVES)

    def needs(text):
        return set(re.findall(r"\b(\w+)\s*\(", text)) & needed

    while True:
        more = {name for name in reachable - needed if needs(functions[name])}
        if not more:
            break
        needed.update(more)

    def check(body, diverged=False):
        branch = False
        for head, inner in shaders.top_level(body):
            if diverged:
                yield from needs(head)
            if inner is None:
                continue
            if head != "else":
                branch = bool(set(re.findall(r"\b[a-zA-Z_]\w*", head)) - uniform - {"else", "if", "true", "false"})
            yield from check(inner, diverged or branch)
            if branch and re.search(r"\b(discard|return)\b", inner):
                diverged = True

    return sorted((name, call) for name in reachable for call in check(functions[name]))


class ShaderDerivatives(unittest.TestCase):
    def test_a_varying_cut_or_branch_does_not_hide_implicit_gradients(self):
        for entry in ENTRIES:
            folder, shader = entry.split("/")
            path = ROOT / "src" / "runtime" / folder / "shaders" / (shader + ".gdshader")
            for family in shaders.FAMILIES:
                with self.subTest(entry=entry, family=family):
                    self.assertEqual(hazards(shaders.preprocess(str(path), {}, family)), [])

    def test_implicit_and_explicit_gradients_across_a_cut(self):
        sample = "float level(vec2 p) { return fwidth(p.x); }"
        cut = "void fragment() { if (UV.x < 0.1) { discard; } float width = level(UV); }"
        self.assertEqual(hazards(sample + cut), [("fragment", "level")])
        self.assertEqual(hazards("void fragment() { if (UV.x > 0.5) { vec4 c = texture(tex, UV); } }"), [("fragment", "texture")])
        self.assertEqual(hazards("void fragment() { vec2 x = dFdx(UV); vec2 y = dFdy(UV); "
                                 "if (UV.x > 0.5) { vec4 c = textureGrad(tex, UV, x, y); } }"), [])
