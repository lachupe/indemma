# tier: fast
"""A shader that writes FOG writes it for every pixel (FIX.1796): a write anywhere takes the scene's fog from the whole surface, and
Godot 4.7.2 draws a pixel that wrote none in pure black.

    python3 -m unittest tests.test_shader_fog
"""
# guards: src/*.gdshader src/*.gdshaderinc
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COMMENTS = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")
WRITE = re.compile(r"\bFOG\s*(?:\.\w+\s*)?[-+*/]?=(?!=)")


def partial_fog(code):
    """The lines that write FOG or a part of it under a branch, or in a function of their own."""
    code = COMMENTS.sub(lambda found: "\n" * found.group(0).count("\n"), code)
    found = []
    for write in WRITE.finditer(code):
        before = code[:write.start()]
        statement = re.split(r"[;{}]", before)[-1].strip()
        whole = before.count("{") - before.count("}") == 1 and not statement and re.match(r"FOG\s*=", write.group(0))
        opened = re.findall(r"\bvoid\s+(\w+)\s*\(", before)
        if not whole or opened[-1:] != ["fragment"]:
            found.append(before.count("\n") + 1)
    return found


class ShaderFog(unittest.TestCase):
    def test_a_branch_is_found(self):
        self.assertEqual(partial_fog("void fragment() {\n\tif (dark) {\n\t\tFOG = vec4(0.0);\n\t}\n}\n"), [3])
        self.assertEqual(partial_fog("void fragment() {\n\tif (dark)\n\t\tFOG = vec4(0.0);\n}\n"), [3])
        self.assertEqual(partial_fog("void fragment() {\n\tFOG.a = 0.0;\n}\n"), [2])
        self.assertEqual(partial_fog("void fragment() {\n\tvec3 c = vec3(0.0);\n\tFOG = vec4(c, 0.0);\n}\n"), [])
        self.assertEqual(partial_fog("void fragment() {\n\tbool same = FOG == vec4(0.0);\n}\n"), [])

    def test_no_shader_writes_fog_for_some_pixels(self):
        read, bad = 0, []
        for folder, _folders, names in os.walk(os.path.join(ROOT, "src")):
            for name in names:
                if name.endswith((".gdshader", ".gdshaderinc")):
                    read += 1
                    path = os.path.join(folder, name)
                    with open(path, encoding="utf-8") as handle:
                        bad += ["%s:%d" % (os.path.relpath(path, ROOT), line) for line in partial_fog(handle.read())]
        self.assertGreater(read, 20)
        self.assertEqual(bad, [], "FOG written for some pixels only: the rest of the surface is drawn black")


if __name__ == "__main__":
    unittest.main()
