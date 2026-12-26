"""FEAT.424 slice 4: tools/release/publish.py puts a delta into the bucket's delta/ (here a stand-in for wrangler over a
local folder, never the real bucket): dry run changes nothing; --apply uploads the chunks, the signature and the
manifest last, deletes the old delta's objects and those a broken publish left (its journal) and reads back; a bad
signature, an object over wrangler's 300 MiB and a second publish at once are refused. tools/release/publish_base.py
stages a base release as a GitHub draft. FEAT.740 (ADR 0537): every platform's manifest, manifest.json last; a partial
release needs a manifest.json made by this tooling or the launcher refresh; a serial never goes back per name; the
chunks a held platform's manifest names stay.

    python3 -m unittest tests.test_release_publish        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/publish.py, tools/release/publish_base.py, tools/release/delta.py
import json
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


# A stand-in for `wrangler r2 object put|get|delete <bucket>/<key> [--file=PATH] --remote` over a local folder (its
# first argument), answering as wrangler does for a key that is not there.
FAKE_WRANGLER = """
import os, shutil, sys
root, _r2, _object, op, path = sys.argv[1:6]
rest = sys.argv[6:]
assert "--remote" in rest
target = os.path.join(root, path)
file = next((a.split("=", 1)[1] for a in rest if a.startswith("--file=")), None)
if op == "put":
    os.makedirs(os.path.dirname(target), exist_ok=True)
    shutil.copyfile(file, target)
elif not os.path.isfile(target):
    print("ERROR The specified key does not exist.", file=sys.stderr)
    sys.exit(1)
elif op == "get":
    shutil.copyfile(target, file)
elif op == "delete":
    os.unlink(target)
"""


class BucketStandIn:
    """The bucket as a stand-in for wrangler over a local folder."""

    def setUp(self):
        super().setUp()
        self.root = os.path.join(self.tmp, "r2")
        script = os.path.join(self.tmp, "fake_wrangler.py")
        with open(script, "w") as handle:
            handle.write(FAKE_WRANGLER)
        self.bucket = publish.Bucket("indemma-releases", [sys.executable, script, self.root])
        self.held = os.path.join(self.root, "indemma-releases", "delta")
        self.state = os.path.join(self.tmp, "state")

    def publish(self, folder, apply=True):
        return publish.publish(folder, self.bucket, apply=apply, pem=self.pem, state=self.state,
                               say=lambda _line: None)

    def objects(self):
        return set(os.listdir(self.held)) if os.path.isdir(self.held) else set()


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PublishTest(BucketStandIn, fake.FakeReleases, unittest.TestCase):
    def delta_of(self, name, changes, serial):
        folder, manifest = self.new(changes, serial=serial, name=name)
        out = os.path.join(self.tmp, "delta-" + name)
        made = delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), out, key=self.key, pem=self.pem,
                          say=lambda _line: None)
        return out, made

    def test_dry_run_changes_nothing_and_apply_publishes_then_replaces(self):
        out, made = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        uploads, _ = self.publish(out, apply=False)
        self.assertEqual(len(uploads), 3)
        self.assertEqual(self.objects(), set())
        self.publish(out)
        names = {publish.MANIFEST, publish.SIGNATURE, "manifest-linux.x86_64.json", "manifest-linux.x86_64.json.sig"}
        self.assertEqual(self.objects(), names | {c["file"] for c in delta.chunks_of(made["packs"])})
        # the next delta (cumulative over the same base): world changed again, props too; r2's chunks go
        out3, made3 = self.delta_of("r3", {"world": ("world-3", b"V" * 3000), "props": ("props-3", b"q" * 500)}, 300)
        uploads, deletes = self.publish(out3)
        self.assertEqual(sorted(deletes), sorted(c["file"] for c in delta.chunks_of(made["packs"])))
        self.assertEqual(self.objects(), names | {c["file"] for c in delta.chunks_of(made3["packs"])})
        self.assertEqual((self.publish(out3)), ([], []))  # again: nothing to do

    def test_interrupted_switch_and_cleanup_keep_retry_candidates(self):
        old, before = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        new, after = self.delta_of("r3", {"world": ("world-3", b"V" * 3000)}, 300)
        self.publish(old)
        obsolete = {chunk["file"] for chunk in delta.chunks_of(before["packs"])}
        current = {chunk["file"] for chunk in delta.chunks_of(after["packs"])}
        journal = os.path.join(self.state, "publish-journal.json")
        put = self.bucket.put

        def interrupted(local, name):
            put(local, name)
            if name.endswith(".json"):
                raise publish.Refused("interrupted")

        self.bucket.put = interrupted
        with self.assertRaisesRegex(publish.Refused, "interrupted"):
            self.publish(new)
        self.assertTrue(obsolete <= set(publish.read_journal(journal)))
        self.assertTrue(obsolete <= self.objects())
        self.bucket.put = put
        delete = self.bucket.delete

        def unavailable(name):
            raise publish.Refused("unavailable")

        self.bucket.delete = unavailable
        with self.assertRaisesRegex(publish.Refused, "unavailable"):
            self.publish(new)
        self.assertTrue(obsolete <= set(publish.read_journal(journal)))
        self.bucket.delete = delete
        self.publish(new)
        self.assertFalse(obsolete & self.objects())
        self.assertTrue(current <= self.objects())
        self.assertEqual(publish.read_journal(journal), [])

    def test_uploads_of_a_publish_that_broke_before_its_switch_are_deleted_next_time(self):
        out, made = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        journal = os.path.join(self.state, "publish-journal.json")
        put = self.bucket.put
        calls = []

        def breaks_on_the_second(local, name):
            calls.append(name)
            if len(calls) == 2:
                raise publish.Refused("the connection broke")
            put(local, name)

        self.bucket.put = breaks_on_the_second
        with self.assertRaises(publish.Refused):
            self.publish(out)
        self.assertEqual(sorted(publish.read_journal(journal)), sorted(calls))
        self.assertNotIn(publish.MANIFEST, self.objects())  # never switched
        self.bucket.put = put
        put(os.path.join(out, made["packs"][0]["chunks"][0]["file"]), "orphan.zst.0")
        publish.write_journal(journal, publish.read_journal(journal) + ["orphan.zst.0"])
        self.publish(out)
        self.assertNotIn("orphan.zst.0", self.objects())
        self.assertEqual(publish.read_journal(journal), [])

    def test_a_bad_signature_or_an_object_over_the_upload_limit_is_refused_before_anything_is_sent(self):
        out, made = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        with open(os.path.join(out, publish.MANIFEST), "a") as handle:
            handle.write(" ")
        with self.assertRaisesRegex(publish.Refused, "signature"):
            self.publish(out)
        self.assertEqual(self.objects(), set())
        big = os.path.join(self.tmp, "big")
        with open(big, "wb") as handle:
            handle.truncate(publish.UPLOAD_LIMIT + 1)
        with self.assertRaisesRegex(publish.Refused, "300 MiB"):
            self.bucket.put(big, "big.zst.0")

    def test_a_second_publish_at_once_is_refused(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        held = publish.lock(os.path.join(self.state, "publish.lock"))
        try:
            with self.assertRaisesRegex(publish.Refused, "another publish"):
                self.publish(out)
        finally:
            held.close()

    def test_the_real_command_is_wrangler_on_the_remote_bucket(self):
        bucket = publish.Bucket()
        self.assertEqual(bucket.command[-1], "wrangler")
        self.assertEqual(bucket.path("manifest.json"), "indemma-releases/delta/manifest.json")


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PlatformPublishTest(BucketStandIn, fake.ThreePlatforms, unittest.TestCase):
    def released(self, name, serial, changes, built=fake.PLATFORMS, **kw):
        folder, manifest = self.build(name, serial, changes, built)
        out = "d-" + name
        made = self.make_in(out, folder, manifest, **kw)
        return os.path.join(self.tmp, out), made

    def live(self, name):
        with open(os.path.join(self.held, name)) as handle:
            return json.load(handle)

    def test_a_full_publish_writes_every_name_with_the_legacy_manifest_last(self):
        out, _ = self.released("r2", 200, {"world": ("world-2", b"W" * 3000)})
        order = []
        put = self.bucket.put
        self.bucket.put = lambda local, name: (order.append(name), put(local, name))
        self.publish(out)
        manifests = [n for n in order if n.startswith("manifest")]
        self.assertEqual(manifests[-2:], [publish.SIGNATURE, publish.MANIFEST])
        self.assertEqual(len(manifests), 8)
        first = order.index(manifests[0])
        self.assertTrue(all(i < first for i, n in enumerate(order) if not n.startswith("manifest")))

    def test_a_partial_publish_needs_the_refresh_until_the_legacy_manifest_is_new(self):
        linux = {"world": ("world-2", b"W" * 3000), "engine-linux.x86_64": fake.engine("linux.x86_64", "lin2"),
                 "launcher": ("launcher-2", b"L" * 700)}
        out, _ = self.released("r2", 200, linux, ("linux.x86_64",), platforms=["linux"])
        with self.assertRaisesRegex(publish.Refused, "missing"):
            self.publish(out)
        self.assertEqual(self.objects(), set())
        old = {"schema": 1, "release": "r1b", "kind": "delta", "base": "r1", "serial": 150, "packs": []}
        os.makedirs(self.held)
        with open(os.path.join(self.held, publish.MANIFEST), "w") as handle:
            json.dump(old, handle)
        with self.assertRaisesRegex(publish.Refused, "before ADR 0537"):
            self.publish(out)
        refreshed, _ = self.released("r3", 300, linux, ("linux.x86_64",), platforms=["linux"],
                                     refresh_held=os.path.join(self.held, publish.MANIFEST))
        self.publish(refreshed)
        self.assertEqual([e["name"] for e in self.live(publish.MANIFEST)["packs"]], ["launcher"])
        self.assertEqual(self.live("manifest-macos.universal.json")["release"], "r1b")
        self.assertEqual(self.live("manifest-linux.x86_64.json")["release"], "r3")
        mac = {"props": ("props-4", b"q" * 500), "engine-macos.universal": fake.engine("macos.universal", "mac4")}
        out4, _ = self.released("r4", 400, dict(linux, **mac), ("linux.x86_64", "macos.universal"),
                                platforms=["macos"])
        self.publish(out4)
        self.assertEqual(self.live("manifest-macos.universal.json")["release"], "r4")
        self.assertEqual(self.live("manifest-linux.x86_64.json")["release"], "r3", "a platform not named stays")
        self.assertEqual(self.live(publish.MANIFEST)["serial"], 300)

    def test_a_refresh_never_changes_the_release_its_readers_stand_on(self):
        out2, _ = self.released("r2", 200, {"props": ("props-2", b"P" * 500)})
        self.publish(out2)
        linux = {"world": ("world-3", b"V" * 3000), "launcher": ("launcher-3", b"M" * 700)}
        from_base, _ = self.released("r3", 300, linux, ("linux.x86_64",), platforms=["linux"], refresh_held="base")
        with self.assertRaisesRegex(publish.Refused, "stand on r2"):
            self.publish(from_base)
        self.assertEqual(self.live("manifest-macos.universal.json")["release"], "r2")
        held = os.path.join(out2, publish.MANIFEST)
        over, _ = self.released("r3b", 310, linux, ("linux.x86_64",), platforms=["linux"], refresh_held=held,
                                held_chunks=os.path.join(self.tmp, "r2", compress.FOLDER))
        self.publish(over)
        mac = self.live("manifest-macos.universal.json")
        self.assertEqual((mac["release"], sorted(e["name"] for e in mac["packs"])), ("r2", ["launcher", "props"]))
        self.assertEqual(self.live("manifest-linux.x86_64.json")["release"], "r3b")

    def test_the_worker_must_serve_manifests_short_lived(self):
        self.assertTrue(publish.short_lived("public, max-age=60"))
        for cache in ("public, max-age=31536000, immutable", "", "max-age=61", "max-age=60, immutable"):
            self.assertFalse(publish.short_lived(cache), cache)
        out, _ = self.released("r2", 200, {"world": ("world-2", b"W" * 3000)})
        served = {}
        real = publish.fetch_url
        publish.fetch_url = lambda url: (served[url.rsplit("/", 1)[1]], "public, max-age=31536000, immutable")
        self.addCleanup(setattr, publish, "fetch_url", real)
        put = self.bucket.put

        def keep(local, name):
            with open(local, "rb") as handle:
                served[name] = handle.read()
            put(local, name)

        self.bucket.put = keep
        with self.assertRaisesRegex(publish.Refused, "Cache-Control"):
            publish.publish(out, self.bucket, apply=True, pem=self.pem, url="https://worker.test/delta", state=self.state,
                            say=lambda _line: None)

    def test_a_serial_never_goes_back_per_name(self):
        out3, _ = self.released("r3", 300, {"world": ("world-3", b"V" * 3000)})
        self.publish(out3)
        out2, _ = self.released("r2", 200, {"world": ("world-2", b"W" * 3000)})
        with self.assertRaisesRegex(publish.Refused, "below the published"):
            self.publish(out2)
        again, _ = self.released("r3b", 300, {"world": ("world-4", b"U" * 3000)})
        with self.assertRaisesRegex(publish.Refused, "other bytes"):
            self.publish(again)
        self.assertEqual(self.live(publish.MANIFEST)["release"], "r3")

    def test_chunks_a_held_platform_names_stay_and_the_unnamed_go(self):
        out2, made2 = self.released("r2", 200, {"props": ("props-2", b"P" * 500), "world": ("world-2", b"W" * 3000)})
        self.publish(out2)
        linux = {"world": ("world-3", b"V" * 3000), "engine-linux.x86_64": fake.engine("linux.x86_64", "lin3")}
        out3, made3 = self.released("r3", 300, linux, ("linux.x86_64",), platforms=["linux"])
        _, deletes = self.publish(out3)
        self.assertEqual(deletes, [], "r2's chunks are still named by the held platforms' manifests")
        before = {c["file"] for c in delta.chunks_of(made2["packs"] + made3["packs"])}
        self.assertTrue(before <= self.objects())
        out4, made4 = self.released("r4", 400, dict(linux, props=("props-4", b"Q" * 500)))
        _, deletes = self.publish(out4)
        now = {c["file"] for c in delta.chunks_of(made4["packs"])}
        self.assertEqual(set(deletes), before - now)
        self.assertEqual({n for n in self.objects() if not n.startswith("manifest")}, now)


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
        self.assertTrue({"manifest.json", "manifest.json.sig", publish_base.SUMS} <= set(names))
        self.assertNotIn("launcher.pck", names)  # the launcher travels in its platform's archive, not loose
        with open(os.path.join(stage, publish_base.SUMS)) as handle:
            self.assertEqual(len(handle.read().splitlines()), len(names) - 1)
        run = publish_base.command("o/r", "vr1", "r1", stage, names)
        self.assertEqual(run[:5], ["gh", "release", "create", "vr1", "--draft"])

    def test_each_platform_gets_one_launcher_archive_with_its_modes_and_the_same_bytes_each_time(self):
        import tarfile
        import zipfile
        folder = os.path.join(self.tmp, "r1")
        for name in ("launcher.x86_64", "launcher.sh", "launcher.pck", "launcher.cfg", "launcher.exe", "CREDITS.md",
                     "LICENSE.txt"):
            with open(os.path.join(folder, name), "wb") as handle:
                handle.write(name.encode())
        sign.sign(self.base, self.key, self.pem)
        sums = []
        for n in (1, 2):
            stage = os.path.join(self.tmp, f"stage{n}")
            _, names = publish_base.gather(self.base, [folder], stage, self.pem)
            self.assertTrue({"indemma-launcher-linux.tar.gz", "indemma-launcher-windows.zip"} <= set(names))
            self.assertFalse(os.path.exists(os.path.join(stage, ".archives")))
            with open(os.path.join(stage, publish_base.SUMS)) as handle:
                sums.append(handle.read())
        self.assertEqual(sums[0], sums[1])
        with tarfile.open(os.path.join(stage, "indemma-launcher-linux.tar.gz")) as archive:
            modes = {m.name: m.mode for m in archive.getmembers()}
        self.assertEqual(modes, {"indemma/launcher.x86_64": 0o755, "indemma/launcher.sh": 0o755,
                                 "indemma/launcher.pck": 0o644, "indemma/launcher.cfg": 0o644,
                                 "indemma/CREDITS.md": 0o644, "indemma/LICENSE.txt": 0o644})
        with zipfile.ZipFile(os.path.join(stage, "indemma-launcher-windows.zip")) as archive:
            self.assertEqual(sorted(archive.namelist()),
                             ["indemma/CREDITS.md", "indemma/LICENSE.txt", "indemma/launcher.cfg",
                              "indemma/launcher.exe", "indemma/launcher.pck"])
            self.assertEqual(archive.read("indemma/launcher.exe"), b"launcher.exe")

    def test_the_macos_launcher_app_is_shipped_as_the_ci_mac_signed_it(self):
        folder = os.path.join(self.tmp, "r1")
        with open(os.path.join(folder, "indemma-launcher-macos.zip"), "wb") as handle:
            handle.write(b"signed on the Mac")
        sign.sign(self.base, self.key, self.pem)
        stage = os.path.join(self.tmp, "stage-macos")
        _, names = publish_base.gather(self.base, [folder], stage, self.pem)
        self.assertIn("indemma-launcher-macos.zip", names)
        with open(os.path.join(stage, "indemma-launcher-macos.zip"), "rb") as handle:
            self.assertEqual(handle.read(), b"signed on the Mac")

    def test_the_workflows_draft_is_uploaded_into_and_a_published_release_never_written(self):
        names = ["manifest.json"]
        self.assertEqual(publish_base.command("o/r", "v1", "1", "s", names)[:4], ["gh", "release", "create", "v1"])
        self.assertEqual(publish_base.command("o/r", "v1", "1", "s", names, True)[:4], ["gh", "release", "upload", "v1"])
        self.assertIn("--clobber", publish_base.command("o/r", "v1", "1", "s", names, True))
        with self.assertRaisesRegex(publish_base.Refused, "already published"):
            publish_base.command("o/r", "v1", "1", "s", names, False)

        class Done:
            def __init__(self, code, out):
                self.returncode, self.stdout = code, out
        self.assertIsNone(publish_base.existing("o/r", "v1", lambda *a, **k: Done(1, "")))
        self.assertTrue(publish_base.existing("o/r", "v1", lambda *a, **k: Done(0, '{"isDraft":true}')))
        self.assertFalse(publish_base.existing("o/r", "v1", lambda *a, **k: Done(0, '{"isDraft":false}')))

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
