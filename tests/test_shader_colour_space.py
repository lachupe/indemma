"""Every shader converts sRGB to output through colour_space.gdshaderinc (FIX.1110; principle 1, ratchet 0).

    python3 -m unittest tests.test_shader_colour_space
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = {".git", ".godot", "storage", "keep", "node_modules"}
OWNER = "src/runtime/world/shaders/colour_space.gdshaderinc"
FORBIDDEN = re.compile(
    r"pow\s*\([^;\n]*vec3\s*\(\s*(2\.2|2\.4|1\.0\s*/\s*2\.4|0\.4545\d*)\s*\)"
    r"|\b(0\.04045|0\.0031308|12\.92|1\.055)\b"
)
COMMENTS = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")


def bad_lines(code):
    plain = COMMENTS.sub(lambda m: "\n" * m.group(0).count("\n"), code)
    return [(number, line.strip()) for number, line in enumerate(plain.split("\n"), 1) if FORBIDDEN.search(line)]


class ShadersUseColourSpaceOwner(unittest.TestCase):
    def test_rule_catches_hand_gamma_and_srgb_curves(self):
        self.assertTrue(bad_lines("void fragment() {\n\tALBEDO = pow(COLOR.rgb, vec3(2.2));\n}"))
        self.assertTrue(bad_lines("vec3 f(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }"))
        self.assertFalse(bad_lines("float rim = pow(1.0 - facing, 2.2);"))
        self.assertFalse(bad_lines("// pow(c, vec3(2.2))\nvoid fragment() { ALBEDO = to_output(COLOR.rgb); }"))

    def test_no_shader_hand_converts_srgb_outside_owner(self):
        found = []
        for base, dirs, files in os.walk(ROOT):
            dirs[:] = [name for name in dirs if name not in SKIP]
            for name in files:
                if not name.endswith((".gdshader", ".gdshaderinc")):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if rel == OWNER:
                    continue
                with open(path, encoding="utf-8") as handle:
                    code = handle.read()
                found += ["%s:%d %s" % (rel, number, line) for number, line in bad_lines(code)]
        self.assertEqual(found, [], "use colour_space.gdshaderinc (to_output / srgb_in) instead of hand-written sRGB curves")


if __name__ == "__main__":
    unittest.main()
