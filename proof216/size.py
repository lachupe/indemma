import os, subprocess, sys, tempfile
from gl import GL
import glsl
g = GL(sys.argv[1])
here = os.path.dirname(os.path.abspath(__file__))
FLAGS = ("accents_live", "ground_ragged", "edge_shift", "edge_rock")
SETS = {"plain": (0, 0, 0, 0), "live spots": (1, 0, 0, 0), "live, edges a": (1, 0, 1, 0), "live, edges a+b": (1, 1, 1, 0), "live, edges a+b+c": (1, 1, 1, 1)}
ONE = [(r"off_x = [^;]*;", "off_x = false;"), (r"off_y = [^;]*;", "off_y = false;")]
with tempfile.TemporaryDirectory() as d:
    names = {}
    for name, on in SETS.items():
        for more in ((), ONE):
            pairs = [(r"uniform float %s = 0\.0;" % f, "const float %s = %.1f;" % (f, v)) for f, v in zip(FLAGS, on)] + list(more)
            path = os.path.join(d, "s%d" % len(names))
            names[path + ".frag"] = name + (", one way only" if more else "")
            glsl.program(g, "land_proof.gdshader", pairs, keep=path)
    out = subprocess.run(["bash", os.path.join(here, "size", "run.sh"), *names], capture_output=True, text=True)
    now = None
    for line in (out.stdout + out.stderr).splitlines():
        if line.startswith("@@ "):
            now = names.get(line[3:].strip())
        if "SIMD8 shader" in line and now:
            print(now, "|", line[:line.find("scheduled")])
    print("exit", out.returncode, out.stderr[-600:])
