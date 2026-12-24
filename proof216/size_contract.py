import os, re, subprocess, tempfile
import glsl, togl
from contract_look import CURED, CURES, NAME, TEXT
here = os.path.dirname(os.path.abspath(__file__))
TODAY = "src/runtime/world/shaders/world_terrain_sampled.gdshader"
MOBILE, OLD, FORWARD = 1, 0, 2
asks = [("today's shader", TODAY, (), [], None, MOBILE)]
for words, more in (("", ()), (", lit", ("LAND_LIT",))):
    asks += [("contract text untouched, 1 unit" + words, NAME, ("WITH_LAND",) + more, [], "contract", MOBILE),
             ("contract text untouched, half unit" + words, NAME, ("WITH_LAND", "HALF_TONE") + more, [], "contract", MOBILE)]
    asks += [("as drawn, " + v + words, NAME, TEXT[v][0] + more, TEXT[v][1], "contract", MOBILE) for v in ("newone", "newhalf", "newnear")]
asks += [("contract text untouched, 1 unit, Compatibility", NAME, ("WITH_LAND",), [], "contract", OLD), ("as drawn, newhalf, Compatibility", NAME, TEXT["newhalf"][0], TEXT["newhalf"][1], "contract", OLD),
         ("as drawn, newnear, Compatibility", NAME, TEXT["newnear"][0], TEXT["newnear"][1], "contract", OLD), ("as drawn, newhalf, Forward+", NAME, TEXT["newhalf"][0], TEXT["newhalf"][1], "contract", FORWARD)]
for name, cut in (("the ruts", "CUT_RUTS"), ("the pools", "CUT_POOLS"), ("the kerbs", "CUT_KERB"), ("the spots", "CUT_SPOTS"), ("the cliff colour and bands", "CUT_FACE"), ("the crown grass", "CUT_GRASS"), ("leaf, mud and sand edges", "CUT_EDGES")):
    asks.append(("as drawn, newhalf, without " + name, NAME, TEXT["newhalf"][0] + (cut,), [p for p in TEXT["newhalf"][1] if cut != "CUT_FACE" or "P_TONE \\+ 2" not in p[0]], "contract", MOBILE))
for v in ("newone", "newhalf", "newnear"):
    for words, more, renderer in (("", (), MOBILE), (", lit", ("LAND_LIT",), MOBILE), (", Compatibility", (), OLD)):
        asks.append(("cured, " + v + words, NAME, TEXT[v][0] + more, TEXT[v][1] + CURED, "contract", renderer))
for name, pairs in CURES.items():
    asks.append(("as drawn, newhalf, with only: " + name, NAME, TEXT["newhalf"][0], TEXT["newhalf"][1] + pairs, "contract", MOBILE))
with tempfile.TemporaryDirectory() as d:
    names = {}
    for name, shader, defs, pairs, base, renderer in asks:
        text = glsl.swap(glsl.flat(shader, defs, base, renderer), pairs)
        path = os.path.join(d, "s%d.frag" % len(names))
        names[path] = name
        for stage, end in (("f", ".frag"), ("v", ".vert")):
            open(path[:-5] + end, "w").write(togl.convert(text, {"px": 0.0125, "set": {}}, stage))
    out = subprocess.run(["bash", os.path.join(here, "size", "run.sh"), *names], capture_output=True, text=True)
    now = None
    for line in (out.stdout + out.stderr).splitlines():
        if line.startswith("@@ "):
            now = names.get(line[3:].strip())
        if "SIMD8 shader" in line and now:
            print(re.search(r"SIMD8 shader: (\d+)", line)[1].rjust(6), now, "|", line[:line.find("scheduled")][-90:], flush=True)
    print("exit", out.returncode, out.stderr[-600:])
