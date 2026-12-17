"""tools/store_check.py provenance (FIX.605) on made-up records: a pack's file is judged by its pack's recorded manifest, any
other file by the checkout's copy; a pack with no manifest here is not judged; --record writes the installed sha256 and bytes."""
# preflight: change-only
# guards: tools/store_check.py
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'tools'))
sys.path.insert(0, os.path.dirname(HERE))
import store_check  # noqa: E402


def prov(*files):
    return {'packs': [{'id': 'kit', 'files': [dict(path=p, sha256=s, **extra) for p, s, extra in files]}]}


class Provenance(unittest.TestCase):
    def setUp(self):
        self.folder = store_check.pack_spec('props')[1]

    def test_a_packs_file_is_judged_by_its_recorded_manifest(self):
        doc = prov(('res://%s/a.glb' % self.folder, 'old', {}), ('%s/b.glb' % self.folder, 'same', {}))
        packed = {'props': {'a.glb': {'sha256': 'new', 'bytes': 7}, 'b.glb': {'sha256': 'same', 'bytes': 3}}}
        faults = store_check.provenance_faults(doc, packed, {})
        self.assertEqual([(f['path'], f['recorded'], f['installed']) for f in faults], [('%s/a.glb' % self.folder, 'old', 'new')])

    def test_a_file_missing_from_its_pack_is_a_fault(self):
        faults = store_check.provenance_faults(prov(('%s/gone.glb' % self.folder, 'x', {})), {'props': {}}, {})
        self.assertEqual([f['installed'] for f in faults], [None])

    def test_a_pack_without_its_manifest_here_is_not_judged(self):
        self.assertEqual(store_check.provenance_faults(prov(('%s/a.glb' % self.folder, 'x', {})), {}, {}), [])

    def test_a_file_in_no_pack_is_judged_by_the_checkout(self):
        doc = prov(('assets/ui/tracked.png', 'old', {}), ('assets/ui/missing.png', 'y', {}), ('assets/ui/ok.png', 'z', {}))
        here = {'assets/ui/tracked.png': {'sha256': 'new', 'bytes': 2}, 'assets/ui/ok.png': {'sha256': 'z', 'bytes': 1}}
        faults = store_check.provenance_faults(doc, {}, here)
        self.assertEqual(sorted((f['path'], f['installed']) for f in faults), [('assets/ui/missing.png', None), ('assets/ui/tracked.png', 'new')])

    def test_record_writes_the_installed_sum_and_bytes_and_leaves_a_missing_file(self):
        doc = prov(('assets/ui/a.png', 'old', {'bytes': 1}), ('assets/ui/b.png', 'old', {}), ('assets/ui/gone.png', 'g', {}))
        here = {'assets/ui/a.png': {'sha256': 'new', 'bytes': 9}, 'assets/ui/b.png': {'sha256': 'nb', 'bytes': 4}}
        fixed = store_check.record_provenance(doc, store_check.provenance_faults(doc, {}, here))
        files = {f['path']: f for f in fixed['packs'][0]['files']}
        self.assertEqual((files['assets/ui/a.png']['sha256'], files['assets/ui/a.png']['bytes']), ('new', 9))
        self.assertEqual(files['assets/ui/b.png'], {'path': 'assets/ui/b.png', 'sha256': 'nb'})
        self.assertEqual(files['assets/ui/gone.png']['sha256'], 'g')
        self.assertEqual(store_check.provenance_faults(fixed, {}, here), [f for f in store_check.provenance_faults(fixed, {}, here) if f['installed'] is None])


if __name__ == '__main__':
    unittest.main()
