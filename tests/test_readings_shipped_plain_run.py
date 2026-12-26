"""The shipped reading layers are what their tools write from the stored readings: data/overlays/readings_materials,
_water, _mist, _climbs, _skies, _ground and data/door_reads.json, each compared with a plain run of its tool's
main() in this process on the same map and stored readings. A layer that falls behind its readings (FIX.1664) fails here.
The skies layer is left out on a machine without the proofreading classes it is read from.
"""
import contextlib
import io
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)

import readings_climbs  # noqa: E402
import readings_exits  # noqa: E402
import readings_ground  # noqa: E402
import readings_materials  # noqa: E402
import readings_mist  # noqa: E402
import readings_skies  # noqa: E402
import readings_water  # noqa: E402

from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

LAYERS = (
    ('readings_water', 'data/overlays/readings_water.json', readings_water),
    ('readings_mist', 'data/overlays/readings_mist.json', readings_mist),
    ('readings_climbs', 'data/overlays/readings_climbs.json', readings_climbs),
    ('readings_skies', 'data/overlays/readings_skies.json', readings_skies),
    ('readings_ground', 'data/overlays/readings_ground.json', readings_ground),
    ('readings_exits', 'data/door_reads.json', readings_exits),
    ('readings_materials', 'data/overlays/readings_materials.json', readings_materials),
)

NEEDS = {'readings_skies': ('proofreading', 'final', 'classes.json')}


class ShippedEqualsPlainRun(unittest.TestCase):
    def test_every_shipped_layer_is_what_a_plain_run_writes(self):
        map_path = store_paths.map_path()
        mm = rr.load(map_path)
        keys, index = rr.by_key(mm)
        readings = rr.stored_readings([rr.READINGS])
        scratch = os.path.join(os.path.dirname(ROOT), 'storage', 'tmp')
        os.makedirs(scratch, exist_ok=True)
        real_load = rr.load
        real_by_key = rr.by_key
        real_stored = rr.stored_readings

        def load_once(path=None):
            if path is None or os.path.abspath(path) == os.path.abspath(map_path):
                return mm
            return real_load(path)

        def by_key_once(doc):
            if doc is mm:
                return keys, index
            return real_by_key(doc)

        def stored_once(paths=None):
            if paths is None or list(paths) == [rr.READINGS]:
                return readings
            return real_stored(paths)

        with tempfile.TemporaryDirectory(dir=scratch, prefix='readings-plain-') as tmp, \
                mock.patch.object(rr, 'load', side_effect=load_once), \
                mock.patch.object(rr, 'by_key', side_effect=by_key_once), \
                mock.patch.object(rr, 'stored_readings', side_effect=stored_once):
            for tool, shipped, mod in LAYERS:
                with self.subTest(layer=shipped):
                    needed = os.path.join(store_paths.readings_runs(), *NEEDS.get(tool, ('',)))
                    if tool in NEEDS and not os.path.exists(needed):
                        self.skipTest('%s is read from %s, which this machine does not hold' % (tool, needed))
                    out = os.path.join(tmp, tool + '.json')
                    argv = [os.path.join(ROOT, 'tools', tool + '.py'), '--out', out]
                    buf = io.StringIO()
                    with mock.patch.object(sys, 'argv', argv), contextlib.redirect_stdout(buf):
                        mod.main()
                    with open(os.path.join(ROOT, shipped), encoding='utf-8') as want, open(out, encoding='utf-8') as got:
                        self.assertEqual(got.read(), want.read(), '%s is older than the readings: run tools/%s.py' % (shipped, tool))


if __name__ == '__main__':
    unittest.main()
