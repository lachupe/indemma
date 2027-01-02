"""Every shader converts sRGB to output through colour_space.gdshaderinc (FIX.1110; principle 1, ratchet 0).

    python3 -m unittest tests.test_shader_colour_space
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = {".git", ".godot", "storage", "keep", "node_modules"}
OWNER = "src/shared/world/shaders/colour_space.gdshaderinc"
LIGHT_OWNER = "src/runtime/world/shaders/light_out.gdshaderinc"
FORBIDDEN = re.compile(
    r"pow\s*\([^;\n]*vec3\s*\(\s*(2\.2|2\.4|1\.0\s*/\s*2\.4|0\.4545\d*)\s*\)"
    r"|\b(0\.04045|0\.0031308|12\.92|1\.055)\b"
)
COMMENTS = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")


def stripped(code):
    return COMMENTS.sub(lambda m: "\n" * m.group(0).count("\n"), code)


def bare_decodes(code):
    plain = stripped(code)
    if "lit_encoded(" in plain or "OUTPUT_IS_SRGB" in plain:
        return []
    return [(number, line.strip()) for number, line in enumerate(plain.split("\n"), 1) if "lit_linear(" in line]


def scaled_after_encoding(code):
    plain = stripped(code)
    found = []
    for call in re.finditer(r"\b(?:lit_encoded|light_out)\s*\(", plain):
        depth, end = 1, call.end()
        while depth and end < len(plain):
            depth += {"(": 1, ")": -1}.get(plain[end], 0)
            end += 1
        if re.match(r"\s*[*/]", plain[end:]) or re.search(r"[*/]\s*$", plain[:call.start()]):
            found.append((plain.count("\n", 0, call.start()) + 1, plain[call.start():end]))
    return found


def chosen_by_hand(code):
    plain = stripped(code)
    return [(number, line.strip()) for number, line in enumerate(plain.split("\n"), 1)
            if ("lit_encoded(" in line and "COLOUR_SPACE_LINEAR" in line) or re.search(r"\breturn\b[^;]*\blight_out\s*\(", line)]


def shaders():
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
                yield rel, handle.read()


def bad_lines(code):
    plain = stripped(code)
    return [(number, line.strip()) for number, line in enumerate(plain.split("\n"), 1) if FORBIDDEN.search(line)]


class ShadersUseColourSpaceOwner(unittest.TestCase):
    def test_rule_catches_hand_gamma_and_srgb_curves(self):
        self.assertTrue(bad_lines("void fragment() {\n\tALBEDO = pow(COLOR.rgb, vec3(2.2));\n}"))
        self.assertTrue(bad_lines("vec3 f(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }"))
        self.assertFalse(bad_lines("float rim = pow(1.0 - facing, 2.2);"))
        self.assertFalse(bad_lines("// pow(c, vec3(2.2))\nvoid fragment() { ALBEDO = to_output(COLOR.rgb); }"))

    def test_no_shader_hand_converts_srgb_outside_owner(self):
        found = ["%s:%d %s" % (rel, number, line) for rel, code in shaders() for number, line in bad_lines(code)]
        self.assertEqual(found, [], "use colour_space.gdshaderinc (to_output / srgb_in) instead of hand-written sRGB curves")

    def test_rule_catches_a_decode_the_output_never_asked_for(self):
        self.assertTrue(bare_decodes("void fragment() {\n\tALBEDO = lit_linear(COLOR.rgb);\n}"))
        self.assertFalse(bare_decodes("void fragment() { ALBEDO = to_output(COLOR.rgb); }"))
        self.assertFalse(bare_decodes("vec3 f(vec3 c) { return lit_encoded(lit_linear(c) * sun); }"))
        self.assertFalse(bare_decodes("void vertex() { if (!OUTPUT_IS_SRGB) { COLOR.rgb = lit_linear(COLOR.rgb); } }"))

    def test_no_shader_decodes_for_an_output_that_is_srgb(self):
        found = ["%s:%d %s" % (rel, number, line) for rel, code in shaders() for number, line in bare_decodes(code)]
        self.assertEqual(found, [], "lit_linear() alone darkens the Compatibility renderer twice; write to_output()")

    def test_rule_catches_a_share_taken_of_encoded_light(self):
        self.assertTrue(scaled_after_encoding("void fragment() { EMISSION = light_out(sky * (a + b)) * share; }"))
        self.assertTrue(scaled_after_encoding("void fragment() { EMISSION = share * lit_encoded(sky); }"))
        self.assertFalse(scaled_after_encoding("void fragment() { EMISSION = light_out(sky * (a + b) * share); }"))
        self.assertFalse(scaled_after_encoding("vec3 f() { return lit_encoded(a * b) + lit_encoded(c); }"))
        self.assertTrue(chosen_by_hand("vec3 f(vec3 sky) { return COLOUR_SPACE_LINEAR ? sky : lit_encoded(sky); }"))
        self.assertTrue(chosen_by_hand("vec3 f(vec3 sky) { return light_out(sky); }"))
        self.assertFalse(chosen_by_hand("void fragment() { EMISSION += light_out(sky * share); }"))

    def test_no_shader_scales_light_after_encoding_it(self):
        found = ["%s:%d %s" % (rel, number, text) for rel, code in shaders() for number, text in scaled_after_encoding(code)]
        self.assertEqual(found, [], "a share of encoded light is darker than that share of the light; scale first, then light_out()")

    def test_light_reaches_the_output_through_the_owner(self):
        found = ["%s:%d %s" % (rel, number, line) for rel, code in shaders() if rel != LIGHT_OWNER for number, line in chosen_by_hand(code)]
        self.assertEqual(found, [], "write light_out() on the finished light: a helper that returns encoded light gets scaled by its caller")


if __name__ == "__main__":
    unittest.main()
