import os, re, subprocess, tempfile
import glsl, togl
from contract_look import CURED, CURES, NAME, PLAIN, SAME_PATTERN, SPOTS_AS_TODAY, TEXT
here = os.path.dirname(os.path.abspath(__file__))
MOBILE, OLD = 1, 0
CROPS = [(r"if \(own\.a > 0\.0\) \{[^}]*\}", "")]
FULL = CURED + SPOTS_AS_TODAY
LESS = [p for name, pairs in CURES.items() if name != "ragged last row" for p in pairs]
NOWAVES = [p for name, pairs in CURES.items() if name != "waves on still water" for p in pairs]
asks = []
for v in ("newhalf", "newnear", "newone"):
    defs, pairs = TEXT[v]
    for words, more, renderer in (("", (), MOBILE), (", lit", ("LAND_LIT",), MOBILE), (", Compatibility", (), OLD)):
        asks.append((v + ", all cures and spots by the field" + words, defs + more, pairs + FULL, renderer))
        asks.append((v + ", the drawn text to the letter" + words, defs + more, pairs + FULL + SAME_PATTERN + ([] if more else PLAIN), renderer))
defs, pairs = TEXT["newhalf"]
one = lambda words, cuts, edits: asks.append(("newhalf cured, " + words, defs + tuple(cuts), pairs + edits, MOBILE))
one("no ragged row", (), LESS + SPOTS_AS_TODAY)
one("no waves", (), NOWAVES + SPOTS_AS_TODAY)
ndefs, npairs = TEXT["newnear"]
asks.append(("newnear cured, crop rows all east-west", ndefs, npairs + FULL + CROPS, MOBILE))
asks.append(("newnear cured, no waves", ndefs, npairs + NOWAVES + SPOTS_AS_TODAY, MOBILE))
one("crop rows all east-west", (), FULL + CROPS)
one("without grass and edges in ways, crop rows all east-west", ("CUT_GRASS", "CUT_EDGES"), FULL + CROPS)
for words, cut in (("grass in ways", "CUT_GRASS"), ("leaf, mud, sand edges", "CUT_EDGES"), ("spots", "CUT_SPOTS"), ("ruts", "CUT_RUTS"), ("kerbs", "CUT_KERB"), ("pools", "CUT_POOLS")):
    one("without " + words, (cut,), FULL)
    one("without " + words + ", crop rows all east-west", (cut,), FULL + CROPS)
one("without grass and edges in ways", ("CUT_GRASS", "CUT_EDGES"), FULL)
one("without grass and edges in ways, crop rows all east-west", ("CUT_GRASS", "CUT_EDGES"), FULL + CROPS)
subprocess.run("pacman -Q mesa || dpkg -l | grep -i mesa; uname -m", shell=True)
with tempfile.TemporaryDirectory() as d:
    names = {}
    for name, defs, pairs, renderer in asks:
        pairs = [p for p in pairs if "CUT_SPOTS" not in defs or p not in SPOTS_AS_TODAY]
        text = glsl.swap(glsl.flat(NAME, defs, "contract", renderer), pairs)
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
            print(re.search(r"SIMD8 shader: (\d+)", line)[1].rjust(6), now, flush=True)
    print("exit", out.returncode)
