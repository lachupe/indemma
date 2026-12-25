"""The shipped reading layers are what their tools write from the stored readings: data/overlays/readings_materials,
_water, _mist, _climbs, _skies, _ground and data/door_reads.json, each compared with a plain run of its tool (the same map,
the stored readings, an empty --out). A layer that falls behind its readings (FIX.1664) fails here. The skies layer is
left out on a machine without the proofreading classes it is read from.
"""
import os
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

LAYERS = (
    ('readings_materials', 'data/overlays/readings_materials.json'),
    ('readings_water', 'data/overlays/readings_water.json'),
    ('readings_mist', 'data/overlays/readings_mist.json'),
    ('readings_climbs', 'data/overlays/readings_climbs.json'),
    ('readings_skies', 'data/overlays/readings_skies.json'),
    ('readings_ground', 'data/overlays/readings_ground.json'),
    ('readings_exits', 'data/door_reads.json'),
)

NEEDS = {'readings_skies': ('proofreading', 'final', 'classes.json')}


def plain_run(tool, out):
    """The tool run as it is documented, writing to `out`; its stdout is not needed."""
    env = dict(os.environ, PYTHONPATH=ROOT)
    done = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', tool + '.py'), '--out', out],
                          cwd=ROOT, env=env, capture_output=True, text=True)
    if done.returncode:
        raise AssertionError('%s failed:\n%s' % (tool, done.stderr[-2000:]))


class ShippedEqualsPlainRun(unittest.TestCase):
    def test_every_shipped_layer_is_what_a_plain_run_writes(self):
        with tempfile.TemporaryDirectory() as tmp:
            for tool, shipped in LAYERS:
                with self.subTest(layer=shipped):
                    needed = os.path.join(store_paths.readings_runs(), *NEEDS.get(tool, ('',)))
                    if tool in NEEDS and not os.path.exists(needed):
                        self.skipTest('%s is read from %s, which this machine does not hold' % (tool, needed))
                    out = os.path.join(tmp, tool + '.json')
                    plain_run(tool, out)
                    with open(os.path.join(ROOT, shipped), encoding='utf-8') as want, open(out, encoding='utf-8') as got:
                        self.assertEqual(got.read(), want.read(), '%s is older than the readings: run tools/%s.py' % (shipped, tool))


if __name__ == '__main__':
    unittest.main()
