# tier: fast
"""FIX.2517: a shader function that returns before its out values are set becomes invalid SPIR-V in Godot 4.7's re-spirv.

    python3 -m unittest tests.test_shader_outs
"""
# guards: *.gdshader *.gdshaderinc
import os
import re
import subprocess
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FUNCTION = re.compile(r"^(?:\w+ )?\w+ (\w+)\(([^)]*\bout\b[^)]*)\)\s*\{\n(.*?)^\}", re.S | re.M)
COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)


def unset_at_return(code):
    found = []
    for name, given, body in FUNCTION.findall(COMMENT.sub("", code)):
        early = re.search(r"\breturn\b", body)
        if early is None:
            continue
        outs = [re.sub(r"\[.*", "", one).split()[-1] for one in given.split(",") if one.split()[0] == "out"]
        before = body[:body.find(";", early.end())]
        found += ["%s: %s" % (name, one) for one in outs if not re.search(r"\b%s\b" % one, before)]
    return found


class ShaderOuts(unittest.TestCase):
    def test_every_out_is_set_before_the_first_return(self):
        files = subprocess.run(["git", "ls-files", "*.gdshader", "*.gdshaderinc"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
        self.assertGreater(len(files), 80)
        wrong = []
        for path in files:
            with open(os.path.join(ROOT, path), encoding="utf-8") as opened:
                wrong += ["%s %s" % (path, one) for one in unset_at_return(opened.read())]
        self.assertEqual([], wrong)

    def test_the_fault_is_seen(self):
        code = "float use(int a, out vec3 at, out float lod) {\n\tif (a < 0) {\n\t\treturn 0.0;\n\t}\n\tat = vec3(1.0);\n\tlod = 1.0;\n\treturn 1.0;\n}\n"
        self.assertEqual(["use: at", "use: lod"], unset_at_return(code))
        self.assertEqual([], unset_at_return(code.replace("{\n\tif", "{\n\tat = vec3(0.0);\n\tlod = 0.0;\n\tif", 1)))


if __name__ == "__main__":
    unittest.main()
