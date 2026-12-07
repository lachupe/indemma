"""The cave shell identity harness (tools/cave_shell_identity.py, PERF.48 H0) and the field's shared work (PERF.48 C0), on a made-up cave:
a block is named where the header puts it and the first differing one is found; a hidden way's patch reads the same as its two fields made
apart (the shared part is never changed by either); a storey with no reach has no vast hollow. The pool (PERF.48 A1+A2): a frame baked a
storey and a hidden way at a time in two processes writes the same bytes as the frame baked whole in turn.

    python3 -m pytest tests/test_cave_shell_identity.py
"""
# reads: world
import json
import os
import struct
import subprocess
import sys
import tempfile
import unittest

import numpy as np
from compression import zstd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.cave_shell import rooms as R, secrets  # noqa: E402
from bake.cave_shell.field import CUT_BLEND, StoreyField  # noqa: E402
import cave_shell_identity as H  # noqa: E402


def room(k, x, y, owner="natural"):
    return R.Room(str(k), "Cavern", "CAVERN", x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "", owner, True)


def cave():
    """Two chambers joined east-west, the west one with a hidden way west to a room of another frame."""
    p = R.Place("test", {r.id: r for r in (room(1, 10, 10), room(2, 11, 10, "rough"))})
    p.links.append(("1", "2", "open", R.walking_path(p.rooms["1"], p.rooms["2"])))
    p.secrets.append(("1", R.STEP["west"], "west", "99"))
    return p


def shell_file(path, blocks):
    """A CSH5 file of one frame whose storey 0 holds `blocks` {cell: raw bytes} and a fields block."""
    body, cells, at = [], {}, 0
    for cell, raw in list(blocks.items()) + [("fields", b"fields")]:
        packed = zstd.compress(raw)
        cells[cell] = [at, len(packed), len(raw)]
        body.append(packed)
        at += len(packed)
    fields = cells.pop("fields")
    header = json.dumps({"tile": 128.0, "frames": {"space:x": {"storeys": {"0": cells}, "secrets": {}, "formations": {}, "fields": fields}}}).encode()
    with open(path, "wb") as handle:
        handle.write(b"CSH5" + struct.pack("<I", len(header)) + header + b"".join(body))


class Harness(unittest.TestCase):
    def test_blocks_named_and_first_difference_found(self):
        with tempfile.TemporaryDirectory() as d:
            shell_file(os.path.join(d, "a.bin"), {"0,0": b"one", "1,0": b"two"})
            shell_file(os.path.join(d, "b.bin"), {"0,0": b"one", "1,0": b"TWO"})
            a, b = H.digest_file(os.path.join(d, "a.bin")), H.digest_file(os.path.join(d, "b.bin"))
        self.assertEqual(sorted(a["space:x"]["blocks"]), ["fields", "storeys/0/0,0", "storeys/0/1,0"])
        for row in (a, b):
            row["space:x"]["zones"] = "z"
        self.assertEqual(H.first_differences(a, a), [])
        (frame, words), = H.first_differences(a, b)
        self.assertEqual(frame, "space:x")
        self.assertIn("first storeys/0/1,0", words)
        self.assertIn("header row differs", words)


class SharedWork(unittest.TestCase):
    def test_a_patch_reads_as_its_two_fields_made_apart(self):
        p = cave()
        box, far = secrets.bounds(p.rooms["1"], R.STEP["west"], secrets.END_PAST)
        f = StoreyField(p, 0, cut=([("1", R.STEP["west"], "99")], box, far))
        px, py = np.meshgrid(np.arange(box[0] - 2, box[2] + 2, 0.37), np.arange(box[1] - 2, box[3] + 2, 0.41))
        px, py = px.ravel(), py.ravel()
        own, cut = StoreyField(p, 0).distance(px, py, ()), StoreyField(p, 0, cut=([("1", R.STEP["west"], "99")], box, far)).distance(px, py, f.cuts)
        self.assertFalse(np.array_equal(own, cut))      # the cut shows
        x0, y0, x1, y1 = box
        edges = [px - x0, py - y0, x1 - px, y1 - py]
        edges[far] = np.full(px.shape, 1e9)
        share = np.clip(np.minimum.reduce(edges) / CUT_BLEND, 0.0, 1.0)
        want = own + (cut - own) * share * share * (3.0 - 2.0 * share)
        self.assertTrue(np.array_equal(f(px, py), want))
        self.assertTrue(np.array_equal(f(px, py), want))     # twice: the shapes made once read the same

    def test_no_reach_no_vast_hollow(self):
        f = StoreyField(cave(), 0)
        self.assertIsNone(f.vast(np.zeros(3), np.zeros(3)))


EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
SMALL = "space:dark-cave"       # two storeys, hidden ways into shell rooms and out


@unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
class Pool(unittest.TestCase):
    def test_split_in_a_pool_writes_the_bytes_of_whole_in_turn(self):
        # in a process of its own, as the bake runs it (step.in_bake()): the pool forks only where numpy loaded with one thread
        files = []
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, "frames.json"), "w") as handle:
                json.dump([SMALL], handle)
            for args in (["--jobs", "1"], ["--jobs", "2", "--split-rooms", "0"]):
                out = os.path.join(d, args[1])
                os.makedirs(out)
                subprocess.run([sys.executable, "-m", "bake.cave_shell.step", "--out", out, "--frames", os.path.join(d, "frames.json"),
                                "--edges", EDGES] + args, cwd=ROOT, check=True, capture_output=True,
                               env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", MUME_BAKE_CALL_CACHE="off"))    # no task store: both bake
                files.append([open(os.path.join(out, name), "rb").read() for name in ("cave_shell.bin", "play_zones_cave.json")])
        self.assertEqual(files[0], files[1])


if __name__ == "__main__":
    unittest.main()
