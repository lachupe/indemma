"""FIX.346: a pack push never records a digest whose bytes it did not put in the store. Release k's push recorded new
.import sha256s and copied nothing: the sums cache (device, inode, size, mtime) named a file's old or another file's
digest, because a copy keeps the source's mtime, the .import files of one tool run share size and mtime to the
nanosecond, and freed inode numbers are reused. Made-up stores and checkouts in a temp dir.
"""
import json
import os
import struct
import sys
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'tools'))
import store_check  # noqa: E402
import texture_imports  # noqa: E402
import test_store_check  # noqa: E402
from test_store_check import sha  # noqa: E402

IMPORT = 'assets/props/kit/rock.glb.import'


def rewrite_same_stat(file, data):
    """What a stale (device, inode, size, mtime) key cannot tell from the old file: other bytes of the same size, written
    in place, the mtime put back."""
    st = os.stat(file)
    assert len(data) == st.st_size
    with open(file, 'wb') as f: f.write(data)
    os.utime(file, ns=(st.st_atime_ns, st.st_mtime_ns))


class PackPush(test_store_check.Packs):
    def pulled_machine(self):
        self.pushed()
        b = self.other()
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        return b

    def test_sums_do_not_trust_a_file_with_the_same_inode_size_and_mtime(self):
        b = self.pulled_machine()
        f = os.path.join(b.root, IMPORT)
        old = open(f, 'rb').read()
        sums = store_check.Sums(b.root)
        self.assertEqual(sums.of(f), sha(old))
        new = old.replace(b'abc', b'xyz')
        rewrite_same_stat(f, new)
        self.assertEqual(sums.of(f), sha(new))

    def test_a_pulled_import_rewritten_in_place_is_copied_and_the_store_agrees(self):
        b = self.pulled_machine()
        f = os.path.join(b.root, IMPORT)
        sums = store_check.Sums(b.root); sums.of(f); sums.save()   # the pulled file is in the shared sums cache, as after a check
        new = open(f, 'rb').read().replace(b'abc', b'xyz')
        rewrite_same_stat(f, new)
        out = self.pushed(b, only=['props'])
        self.assertIn('1 copied in', out)
        self.assertEqual(open(os.path.join(b.repo, 'packs/props/kit/rock.glb.import'), 'rb').read(), new)
        files = store_check.json.loads(open(os.path.join(b.repo, 'packs/props.json')).read())['files']
        self.assertEqual(files['kit/rock.glb.import']['sha256'], sha(new))
        with b.here():
            rep = store_check.report(b.root)
        self.assertTrue(rep['ok'], store_check.show(rep))

    def test_pull_release_parks_what_the_release_set_does_not_hold_and_restore_brings_it_back(self):
        """s1201a: a landing worktree kept 390 files outside the release set (not the library's copy), and the closure test
        failed on them. `pull --release` parks them in a kept set and removes them; the ordinary pull leaves them."""
        self.pushed()
        b = self.other()
        b.store_set = 'release'
        b.write('indemma/data/release/props.txt', b'kit/rock.glb\n')
        test_store_check.run('git', 'init', '-q', b.root)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        own = 'indemma/assets/props/kit/own_work.glb'
        b.write(own, b'my own model')
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(b.read(own), b'my own model')            # the ordinary pull leaves it
        code, stop, out = b.call(store_check.pull, kind='release')
        self.assertEqual((code, stop), (0, ''), out)
        self.assertIn('parked   1 files', out)
        self.assertFalse(os.path.exists(os.path.join(b.root, 'assets/props/kit/own_work.glb')))
        with b.here():
            kept = [k for k in store_check.kept_sets() if k['label'] == 'release-leftovers']
            self.assertEqual(len(kept), 1)
            store_check.restore(kept[0]['name'])
        self.assertEqual(b.read(own), b'my own model')

    def test_a_checkout_that_lost_a_file_cannot_shrink_the_store_without_prune(self):
        """FEAT.440 review finding 4 (ADR 0196: no tool removes a library file): a checkout that is not whole (a pull that
        stopped) must not send its pack whole; the store keeps the file and the push says why, before anything is copied."""
        b = self.pulled_machine()
        os.remove(os.path.join(b.root, IMPORT))
        code, stop, out = b.call(store_check.push, only=['props'])
        self.assertEqual(code, 'stop', out)
        self.assertIn('are not in this checkout', stop)
        self.assertIn('--prune', stop)
        self.assertTrue(os.path.exists(os.path.join(b.repo, 'packs/props/kit/rock.glb.import')))
        out = self.pushed(b, only=['props'], prune=True)
        self.assertIn('1 removed', out)
        self.assertFalse(os.path.exists(os.path.join(b.repo, 'packs/props/kit/rock.glb.import')))

    def test_a_digest_whose_bytes_are_not_in_the_store_is_refused_and_named(self):
        b = self.pulled_machine()
        f = os.path.join(b.root, IMPORT)
        new = open(f, 'rb').read().replace(b'abc', b'xyz')
        rewrite_same_stat(f, new)
        real = store_check.Sums.of
        # A sums cache that lies (any other cause of a stale sum): the file's old digest.
        lie = sha(b'nothing the store holds')
        with unittest.mock.patch.object(store_check.Sums, 'of',
                                        lambda self, file: lie if file == f else real(self, file)):
            code, stop, out = b.call(store_check.push, only=['props'])
        self.assertEqual(code, 'stop')
        self.assertIn(IMPORT, stop)
        manifest = open(os.path.join(b.repo, 'packs/props.json')).read()
        self.assertEqual(sha(manifest.encode()), self.record(self.a)['packs']['props']['sha256'],
                         'the store\'s manifest is untouched')


def glb(images):
    """A .glb whose JSON names these images (all the picture rule reads of it)."""
    doc = json.dumps({"asset": {"version": "2.0"}, "images": [{"name": n} for n in images]}).encode()
    doc += b" " * (-len(doc) % 4)
    return b"glTF" + struct.pack("<II", 2, 20 + len(doc)) + struct.pack("<I", len(doc)) + b"JSON" + doc


class PicturesRule(test_store_check.Packs):
    """FIX.588: a model picture whose .import breaks the one rule (tools/texture_imports.py: VRAM-compressed, mipmaps)
    never reaches the store, whatever path installed it; fixed, the same push goes."""

    def test_a_lossless_model_picture_stops_the_push_until_fixed(self):
        self.a.write('indemma/assets/props/ruin/wall.glb', glb(["Image_0"]))
        self.a.write('indemma/assets/props/ruin/wall_Image_0.jpg', b'J' * 100)
        self.a.write('indemma/assets/props/ruin/wall_Image_0.jpg.import',
                     b'[remap]\n\nimporter="texture"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=false\n')
        code, stop, _ = self.a.call(store_check.push)
        self.assertEqual(code, 'stop')
        self.assertIn('assets/props/ruin/wall_Image_0.jpg', stop)
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'packs/props.json')), 'nothing pushed')
        texture_imports.compress_pictures(texture_imports.pathlib.Path(self.a.root, 'assets/props/ruin/wall.glb'))
        self.pushed()


if __name__ == '__main__':
    unittest.main()
