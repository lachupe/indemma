"""No shader of the project asks a mesh for tangents (FIX.529; principle 1, ratchet 0).

Godot flags a spatial shader that writes NORMAL_MAP or BENT_NORMAL_MAP, or touches TANGENT, BINORMAL or ANISOTROPY, as one
that needs tangents, whatever its uniforms say at run time; every mesh it lands on without an ARRAY_TANGENT array then
prints "Attempting to use a shader ... that requires tangents with a mesh that doesn't contain tangents", and the meshes
the game builds in code (kit walls, roofs, plates, decks) have none. The palette shaders lay a normal map with a frame read
from the screen instead (palette.gdshaderinc mapped_normal()); this test forbids the old way in every .gdshader and
.gdshaderinc of the repository, comments left out.

    python3 -m unittest tests.test_tangent_free_shaders
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = {".git", ".godot", "storage", "keep", "node_modules"}
ASKS = re.compile(r"\b(NORMAL_MAP|NORMAL_MAP_DEPTH|BENT_NORMAL_MAP|TANGENT|BINORMAL|ANISOTROPY|ANISOTROPY_FLOW)\b")
COMMENTS = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")


def asking_lines(code):
    """The (line number, line) of `code` that ask the mesh for tangents, comments left out."""
    plain = COMMENTS.sub(lambda m: "\n" * m.group(0).count("\n"), code)
    return [(number, line.strip()) for number, line in enumerate(plain.split("\n"), 1) if ASKS.search(line)]


class ShadersAskNoTangents(unittest.TestCase):
    def test_the_rule_sees_the_old_way(self):
        self.assertTrue(asking_lines("void fragment() {\n\tNORMAL_MAP = texture(t, UV).rgb;\n}"))
        self.assertTrue(asking_lines("void vertex() {\n\tTANGENT = vec3(1.0);\n}"))
        self.assertFalse(asking_lines("// NORMAL_MAP in a comment\n/* TANGENT */ void fragment() {}"))

    def test_no_shader_asks_for_tangents(self):
        found = []
        for base, dirs, files in os.walk(ROOT):
            dirs[:] = [name for name in dirs if name not in SKIP]
            for name in files:
                if not name.endswith((".gdshader", ".gdshaderinc")):
                    continue
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    code = handle.read()
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                found += ["%s:%d %s" % (rel, number, line) for number, line in asking_lines(code)]
        self.assertEqual(found, [], "a shader that asks for tangents warns on every mesh built in code; use mapped_normal()")


if __name__ == "__main__":
    unittest.main()
