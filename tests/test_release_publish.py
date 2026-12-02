"""FEAT.424 slice 4: tools/release/publish.py puts a delta into the bucket's delta/ (here a local folder through
rclone's local backend, never the real bucket): dry run changes nothing; --apply uploads the chunks, the signature and
the manifest last, deletes the old delta's objects and reads back; a bad signature, a credentials file inside a
repository and a second publish at once are refused; secrets never show in a message.

    python3 -m unittest tests.test_release_publish        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/publish.py, tools/release/publish_base.py, tools/release/delta.py
import os
import shutil
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import compress  # noqa: E402
import delta  # noqa: E402
import publish  # noqa: E402
import publish_base  # noqa: E402
import sign  # noqa: E402
import test_release_delta as fake  # noqa: E402


@unittest.skipUnless(shutil.which("rclone") and shutil.which("zstd") and shutil.which("openssl"), "no rclone/zstd")
class PublishTest(fake.FakeReleases, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.bucket = os.path.join(self.tmp, "bucket", "delta")
        self.remote = publish.Remote(self.bucket)
        self.lock = os.path.join(self.tmp, "publish.lock")

    def delta_of(self, name, changes, serial):
        folder, manifest = self.new(changes, serial=serial, name=name)
        out = os.path.join(self.tmp, "delta-" + name)
        made = delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), out, key=self.key, pem=self.pem,
                          say=lambda _line: None)
        return out, made

    def publish(self, folder, apply=True):
        return publish.publish(folder, self.remote, apply=apply, pem=self.pem, lock_path=self.lock,
                               say=lambda _line: None)

    def test_dry_run_changes_nothing_and_apply_publishes_then_replaces(self):
        out, made = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        uploads, _ = self.publish(out, apply=False)
        self.assertEqual(len(uploads), 3)
        self.assertFalse(os.path.exists(self.bucket))
        self.publish(out)
        held = set(os.listdir(self.bucket))
        self.assertEqual(held, {publish.MANIFEST, publish.SIGNATURE} | {c["file"] for c in delta.chunks_of(made["packs"])})
        # the next delta (cumulative over the same base): world changed again, props too; r2's chunks go
        out3, made3 = self.delta_of("r3", {"world": ("world-3", b"V" * 3000), "props": ("props-3", b"q" * 500)}, 300)
        uploads, deletes = self.publish(out3)
        self.assertEqual(sorted(deletes), sorted(c["file"] for c in delta.chunks_of(made["packs"])))
        self.assertEqual(set(os.listdir(self.bucket)),
                         {publish.MANIFEST, publish.SIGNATURE} | {c["file"] for c in delta.chunks_of(made3["packs"])})
        self.assertEqual(publish.check_local(out3, self.pem)["release"], "r3")
        uploads, deletes = self.publish(out3)  # again: nothing to do
        self.assertEqual((uploads, deletes), ([], []))

    def test_a_bad_signature_is_refused_before_anything_is_sent(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        with open(os.path.join(out, publish.MANIFEST), "a") as handle:
            handle.write(" ")
        with self.assertRaisesRegex(publish.Refused, "signature"):
            self.publish(out)
        self.assertFalse(os.path.exists(self.bucket))

    def test_a_second_publish_at_once_is_refused(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        held = publish.lock(self.lock)
        try:
            with self.assertRaisesRegex(publish.Refused, "another publish"):
                self.publish(out)
        finally:
            held.close()

    def test_credentials_inside_a_repository_are_refused_and_never_shown(self):
        with self.assertRaisesRegex(publish.Refused, "inside the repository"):
            publish.read_env(os.path.join(ROOT, "tools", "release", "r2.env"))
        env = os.path.join(self.tmp, "r2.env")
        with open(env, "w") as handle:
            handle.write("R2_ACCOUNT_ID=acct\nR2_ACCESS_KEY_ID=KEYID123\nexport R2_SECRET_ACCESS_KEY='s3cr3t'\n"
                         "R2_BUCKET=indemma-releases\n")
        os.chmod(env, 0o600)
        values = publish.read_env(env)
        self.assertEqual(values["R2_SECRET_ACCESS_KEY"], "s3cr3t")
        remote = publish.Remote("nowhere-remote:x", publish.rclone_env(values), values.values())
        with self.assertRaises(publish.Refused) as caught:
            remote.run("lsjson", "nowhere-remote-s3cr3t-KEYID123:x")
        self.assertNotIn("s3cr3t", str(caught.exception.code))
        self.assertNotIn("KEYID123", str(caught.exception.code))


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PublishBaseTest(fake.FakeReleases, unittest.TestCase):
    def test_the_base_stages_every_chunk_the_launcher_files_and_sums_as_a_draft(self):
        folder = os.path.join(self.tmp, "r1")
        with open(os.path.join(folder, "launcher.pck"), "wb") as handle:
            handle.write(b"L")
        sign.sign(self.base, self.key, self.pem)
        stage = os.path.join(self.tmp, "stage")
        manifest, names = publish_base.gather(self.base, [folder], stage, self.pem)
        chunks = {c["file"] for c in publish.delta_tool.chunks_of(manifest["packs"])}
        self.assertTrue(chunks <= set(names))
        self.assertTrue({"manifest.json", "manifest.json.sig", "launcher.pck", publish_base.SUMS} <= set(names))
        with open(os.path.join(stage, publish_base.SUMS)) as handle:
            self.assertEqual(len(handle.read().splitlines()), len(names) - 1)
        run = publish_base.command("o/r", "vr1", "r1", stage, names)
        self.assertEqual(run[:5], ["gh", "release", "create", "vr1", "--draft"])

    def test_an_unsigned_base_or_a_missing_chunk_is_refused(self):
        stage = os.path.join(self.tmp, "stage")
        with self.assertRaisesRegex(publish_base.Refused, "signature"):
            publish_base.gather(self.base, [os.path.join(self.tmp, "r1")], stage, self.pem)
        sign.sign(self.base, self.key, self.pem)
        shutil.rmtree(os.path.join(self.tmp, "r1", compress.FOLDER))
        with self.assertRaisesRegex(publish_base.Refused, "missing"):
            publish_base.gather(self.base, [os.path.join(self.tmp, "r1")], stage, self.pem)


if __name__ == "__main__":
    unittest.main()
