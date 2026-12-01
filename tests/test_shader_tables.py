"""No big const arrays in the shaders (FIX.572). A const array read at a computed index is copied whole into a local at every read
in the compiled shader (every inlined call again), and Intel's driver (Mesa anv, nir_opt_dead_write_vars) grinds through those copies
about quadratically: the land's shader, its cover tables some 1,200 floats read at sixty places, compiled for half an hour or for
ever on the ThinkPad (2026-11-20; 31 s once they were a texture). Tables go in a texture read with texelFetch, as the cover's
(cover_codecs.gdshaderinc cover_table(), CoverCodecs.tables_texture()).

    python3 -m unittest tests.test_shader_tables
"""
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# The most entries a const array may have: a handful of weights or bands, never a table of kinds.
MOST = 32
DECLARED = re.compile(r"^\s*const\s+\w+\s+(\w+)\s*\[\s*(\d*)\s*\]\s*=\s*\w+\s*\[\s*(\d*)\s*\]\s*\(", re.M)


def shader_files():
    for top in ("src", "bake", "tools", "assets"):
        for folder, _dirs, names in os.walk(os.path.join(ROOT, top)):
            for name in names:
                if name.endswith((".gdshader", ".gdshaderinc")):
                    yield os.path.join(folder, name)


def entries(text, start):
    """How many entries the constructor at `start` (just past its opening parenthesis) holds: its top-level commas plus one."""
    depth = 1
    count = 1
    for ch in text[start:]:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return count
        elif ch == "," and depth == 1:
            count += 1
    return count


class ShaderTables(unittest.TestCase):
    def test_no_big_const_arrays(self):
        found = []
        for path in shader_files():
            text = open(path, encoding="utf-8").read()
            for match in DECLARED.finditer(text):
                size = int(match.group(2) or match.group(3) or entries(text, match.end()))
                if size > MOST:
                    found.append("%s: %s[%d]" % (os.path.relpath(path, ROOT), match.group(1), size))
        self.assertEqual(found, [], "const arrays over %d entries (put the table in a texture, as cover_table()):\n%s" % (
            MOST, "\n".join(found)))

    def test_the_rule_sees_a_big_table(self):
        text = "const float T[40] = float[40](%s);\nconst float U[] = float[](%s);\n" % (
            ", ".join("1.0" for _ in range(40)), ", ".join("1.0" for _ in range(33)))
        sizes = [int(m.group(2) or m.group(3) or entries(text, m.end())) for m in DECLARED.finditer(text)]
        self.assertEqual(sizes, [40, 33])


if __name__ == "__main__":
    unittest.main()
