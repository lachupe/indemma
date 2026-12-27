import glob, hashlib, os, shutil, subprocess, sys, unittest

import tempfile
out = tempfile.mkdtemp()
here = os.getcwd()
base = os.path.join(out, "base")

BUILD = r'''
import sys, os, pickle
sys.path.insert(0, os.getcwd())
import numpy as np
from bake.cave_shell import rooms as R, step, ways
from bake.cave_shell.field import StoreyField
edges, pkl = sys.argv[1], sys.argv[2]
table, _names = R.sources(edges, R.default_map())
for rid in sys.argv[3:]:
    frame = next((k for k, v in table["frames"].items() if rid in v["rooms"]), None)
    if frame is None:
        print(rid, "no frame"); continue
    place = R.load(frame, edges)
    storey = place.rooms[rid].storey
    for r in place.rooms.values():
        r.tint = (0.5, 0.5, 0.5)
    ways.seat({s: StoreyField(place, s) for s in place.storeys()}, place)
    ways.floor_rises(place)
    f = StoreyField(place, storey)
    parts = step.built_parts(f, place, storey)
    pickle.dump(parts, open("%s-%s.pkl" % (pkl, rid), "wb"))
    print(rid, frame, storey, {k: len(v[2]) for k, v in parts.items()}, flush=True)
'''


def red():
    sys.path.insert(0, here)
    from bake.cave_shell import rooms as R
    R.natural_mouth = lambda *a: False
    suite = unittest.defaultTestLoader.loadTestsFromName("tests.test_cave_hill.NaturalMouth")
    unittest.TextTestRunner(stream=sys.stdout, verbosity=2, descriptions=False).run(suite)


def edges_file():
    for path in [os.path.join(here, "data/world/edges.json.gz"), "/workspace/indemma-bake/data/world/edges.json.gz"] + sorted(glob.glob("/workspace/bases/*/data/world/edges.json.gz")):
        if os.path.exists(path):
            return path
    sys.exit("no edges file")


def identity():
    os.makedirs(base)
    for name in os.listdir(here):
        if name not in ("bake", ".git"):
            os.symlink(os.path.join(here, name), os.path.join(base, name))
    shutil.copytree(os.path.join(here, "bake"), os.path.join(base, "bake"), symlinks=True, ignore=shutil.ignore_patterns("__pycache__"))
    for name in ("joins.py", "mesh.py", "rooms.py"):
        text = subprocess.run(["git", "show", "049c22b380:bake/cave_shell/" + name], check=True, capture_output=True).stdout
        open(os.path.join(base, "bake/cave_shell", name), "wb").write(text)
    os.remove(os.path.join(base, "bake/cave_shell/mouths.py"))
    script = os.path.join(out, "build.py")
    open(script, "w").write(BUILD)
    edges = edges_file()
    print("edges", edges)
    rids = ["17294", "15280", "7902", "8595"]
    for tag, root in (("before", base), ("after", here)):
        print("--", tag, flush=True)
        subprocess.run([sys.executable, script, edges, os.path.join(out, tag)] + rids, cwd=root)
    import pickle
    import numpy as np
    for rid in rids:
        try:
            a, b = (pickle.load(open(os.path.join(out, "%s-%s.pkl" % (tag, rid)), "rb")) for tag in ("before", "after"))
        except OSError as e:
            print(rid, "not built", e)
            continue
        bad = [k for k in sorted(set(a) | set(b)) if k not in a or k not in b or not all(x.dtype == y.dtype and x.shape == y.shape and x.tobytes() == y.tobytes() for x, y in zip(a[k], b[k]))]
        print(rid, "IDENTICAL" if not bad else "DIFFER %s" % bad)
    shutil.rmtree(base)
    for path in glob.glob(os.path.join(out, "*.pkl")):
        os.remove(path)


