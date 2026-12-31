"""Herder's Lodge. Rays from a standing eye through the small south pane."""
import re
import shutil
import subprocess
import unittest
from pathlib import Path

HOUSES = Path(__file__).resolve().parents[1] / "src/runtime/houses"
SHADERS = HOUSES / "shaders"
VIEW = (SHADERS / "view_crevice.gdshader").read_text()


class CreviceView(unittest.TestCase):
    def test_registered_with_the_existing_window_contract(self):
        self.assertIn('"crevice": preload("res://src/runtime/houses/shaders/view_crevice.gdshader")', (HOUSES / "window_light.gd").read_text())
        country = (SHADERS / "view_country.gdshader").read_text()
        self.assertEqual(VIEW.split("const float NEAR_LIP")[0], country.split("vec3 country_ground")[0])
        self.assertEqual(VIEW.split("void fragment()")[1].split("EMISSION")[0], country.split("void fragment()")[1].split("EMISSION")[0])
        self.assertIn("return mix(colour, colour * vec3(0.12, 0.19, 0.34), night_glow);", VIEW)
        self.assertNotRegex(VIEW, r"\b(for|while)\s*\(")

    def test_the_eye_sees_rock_with_pasture_below_and_sky_above(self):
        values = {k: float(v) for k, v in re.findall(r"const float (\w+) = ([0-9.]+);", VIEW)}
        eye, distance = 1.75, 1.6
        bottom, top = 1.475 - 0.91 / 2, 1.475 + 0.91 / 2

        def height(y, layer):
            return y + (y - eye) * values[layer] / distance

        self.assertLess(height(bottom, "NEAR_LIP"), 0)
        self.assertGreater(height(eye, "NEAR_LIP"), 0.12)
        self.assertLess(height(eye, "FAR_WALL"), values["LOW_RIM"])
        self.assertGreater(height(top, "FAR_WALL"), values["HIGH_RIM"] + 0.18)
        self.assertGreater(height(top, "FAR_RIDGE"), 6.7 + 1.6)

    @unittest.skipUnless(shutil.which("glslangValidator"), "GLSL validator unavailable")
    def test_view_math_compiles_with_the_shared_sky_and_noise(self):
        shared = (SHADERS / "archet_view.gdshaderinc").read_text().split("float view_crown")[0]
        body = VIEW[VIEW.index("const float NEAR_LIP"):VIEW.index("void fragment()")]
        source = ("#version 450\nuniform float night_glow;\n" + shared + "\n#endif\n" + body
                  + "\nlayout(location=0) out vec3 colour;\nvoid main(){colour=crevice_view(vec2(0),vec3(0,0,1));}\n")
        result = subprocess.run(["glslangValidator", "--stdin", "-S", "frag"], input=source, text=True, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
