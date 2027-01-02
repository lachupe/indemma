"""publish.py puts a delta on the `delta` release (a stand-in for gh over a local folder, never GitHub); publish_base.py stages a base."""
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


FAKE_GH = """
import json, os, shutil, sys
root, args = sys.argv[1], sys.argv[2:]
def assets():
    return sorted(os.listdir(root)) if os.path.isdir(root) else []
if args[:1] == ["api"] and args[1].endswith("/releases/tags/delta"):
    if not os.path.isdir(root):
        sys.exit("gh: Not Found (HTTP 404)")
    print(json.dumps({"id": 7}))
elif args[:2] == ["api", "--paginate"]:
    assert args[2].endswith("/releases/7/assets?per_page=100"), args
    for name in assets():
        print(json.dumps({"id": name, "name": name, "size": os.path.getsize(os.path.join(root, name)), "state": "uploaded"}))
elif args[:3] == ["release", "create", "delta"]:
    assert "--prerelease" in args and "--latest=false" in args, args
    os.makedirs(root)
elif args[:3] == ["release", "upload", "delta"]:
    assert "--clobber" in args and os.path.isdir(root), args
    shutil.copyfile(args[3], os.path.join(root, os.path.basename(args[3])))
elif args[:3] == ["api", "--method", "PATCH"]:
    old, name = args[3].rsplit("/", 1)[1], args[5].split("=", 1)[1]
    assert args[4] == "-f" and not os.path.exists(os.path.join(root, name)), args
    os.rename(os.path.join(root, old), os.path.join(root, name))
elif args[:3] == ["api", "--method", "DELETE"]:
    os.unlink(os.path.join(root, args[3].rsplit("/", 1)[1]))
else:
    sys.exit("unexpected gh " + " ".join(args))
"""


class ReleaseStandIn:
    def setUp(self):
        super().setUp()
        self.held = os.path.join(self.tmp, "github")
        script = os.path.join(self.tmp, "fake_gh.py")
        with open(script, "w") as handle:
            handle.write(FAKE_GH)
        self.release = publish.Release("o/r", [sys.executable, script, self.held], self.served)
        self.state = os.path.join(self.tmp, "state")

    def served(self, url):
        self.assertTrue(url.startswith("https://github.com/o/r/releases/download/delta/"), url)
        path = os.path.join(self.held, url.rsplit("/", 1)[1])
        if not os.path.isfile(path):
            return None
        with open(path, "rb") as handle:
            return handle.read()

    def publish(self, folder, apply=True):
        return publish.publish(folder, self.release, apply=apply, pem=self.pem, state=self.state, say=lambda _line: None)

    def objects(self):
        return set(os.listdir(self.held)) if os.path.isdir(self.held) else set()


def names_of(platforms):
    return {n for p in platforms for n in (delta.platform_manifest(p), delta.platform_manifest(p) + sign.SUFFIX)}


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PublishTest(ReleaseStandIn, fake.FakeReleases, unittest.TestCase):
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
        self.assertFalse(os.path.exists(self.held))
        self.publish(out)
        names = names_of(["linux.x86_64"])
        self.assertEqual(self.objects(), names | {c["file"] for c in delta.chunks_of(made["packs"])})
        out3, made3 = self.delta_of("r3", {"world": ("world-3", b"V" * 3000), "props": ("props-3", b"q" * 500)}, 300)
        _, deletes = self.publish(out3)
        self.assertEqual(sorted(deletes), sorted(c["file"] for c in delta.chunks_of(made["packs"])))
        self.assertEqual(self.objects(), names | {c["file"] for c in delta.chunks_of(made3["packs"])})
        self.assertEqual(self.publish(out3), ([], []))

    def test_instructions_are_uploaded_kept_while_named_and_deleted_after(self):
        old = {f"m/{n}.scn": os.urandom(900) for n in range(8)}
        self.base_files["world"] = ("world-1", fake.pack_bytes(old))
        self.base = fake.release(os.path.join(self.tmp, "r1"), "r1", 100, self.base_files)
        out, made = self.delta_of("r2", {"world": ("world-2", fake.pack_bytes(dict(old, **{"m/3.scn": b"new"})))}, 200)
        named = {c["file"] for c in made["packs"][0][delta.PATCH]["chunks"]}
        uploads, _ = self.publish(out)
        self.assertTrue(named and named <= set(uploads))
        self.assertEqual(self.publish(out), ([], []))
        self.assertTrue(named <= self.objects())
        os.unlink(os.path.join(out, min(named)))
        with self.assertRaisesRegex(publish.Refused, "missing or not matching"):
            self.publish(out)
        out3, _ = self.delta_of("r3", {"props": ("props-3", b"q" * 500)}, 300)
        _, deletes = self.publish(out3)
        self.assertTrue(named <= set(deletes))

    def test_interrupted_switch_and_cleanup_leave_what_the_next_run_deletes(self):
        old, before = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        new, after = self.delta_of("r3", {"world": ("world-3", b"V" * 3000)}, 300)
        self.publish(old)
        obsolete = {chunk["file"] for chunk in delta.chunks_of(before["packs"])}
        current = {chunk["file"] for chunk in delta.chunks_of(after["packs"])}
        switch = self.release.switch

        def interrupted(folder, names):
            switch(folder, names)
            raise publish.Refused("interrupted")

        self.release.switch = interrupted
        with self.assertRaisesRegex(publish.Refused, "interrupted"):
            self.publish(new)
        self.assertTrue(obsolete <= self.objects())
        self.release.switch = switch
        delete = self.release.delete

        def unavailable(asset):
            raise publish.Refused("unavailable")

        self.release.delete = unavailable
        with self.assertRaisesRegex(publish.Refused, "unavailable"):
            self.publish(new)
        self.assertTrue(obsolete <= self.objects())
        self.release.delete = delete
        self.publish(new)
        self.assertEqual(self.objects(), names_of(["linux.x86_64"]) | current)

    def test_a_broken_upload_resumes_and_what_it_left_unnamed_goes(self):
        out, made = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        put = self.release.put
        calls = []

        def breaks_on_the_second(local):
            calls.append(os.path.basename(local))
            if len(calls) == 2:
                raise publish.Refused("the connection broke")
            put(local)

        self.release.put = breaks_on_the_second
        with self.assertRaises(publish.Refused):
            self.publish(out)
        self.assertEqual(self.objects(), {calls[0]})
        self.release.put = put
        with open(os.path.join(self.held, "orphan.zst.0"), "wb") as handle:
            handle.write(b"left over")
        uploads, deletes = self.publish(out)
        self.assertNotIn(calls[0], uploads, "what arrived whole is not sent again")
        self.assertEqual(deletes, ["orphan.zst.0"])
        self.assertNotIn("orphan.zst.0", self.objects())

    def test_a_failed_manifest_upload_leaves_the_published_pair_and_the_next_run_finishes(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        self.publish(out)
        names = names_of(["linux.x86_64"])
        live = {n: self.served(self.release.url(n)) for n in names}
        out3, made3 = self.delta_of("r3", {"world": ("world-3", b"V" * 3000)}, 300)
        put = self.release.put

        def breaks_on_the_manifest(local):
            if local.endswith(".json" + publish.NEXT):
                raise publish.Refused("the connection broke")
            put(local)

        self.release.put = breaks_on_the_manifest
        with self.assertRaises(publish.Refused):
            self.publish(out3)
        self.assertEqual({n: self.served(self.release.url(n)) for n in names}, live)
        self.release.put = put
        self.publish(out3)
        self.assertEqual(self.objects(), names | {c["file"] for c in delta.chunks_of(made3["packs"])})

    def test_a_failed_rename_is_finished_by_the_next_run(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        self.publish(out)
        out3, made3 = self.delta_of("r3", {"world": ("world-3", b"V" * 3000)}, 300)
        rename = self.release.rename

        def breaks_on_the_manifest(asset, name):
            if name.endswith(".json"):
                raise publish.Refused("the connection broke")
            rename(asset, name)

        self.release.rename = breaks_on_the_manifest
        with self.assertRaises(publish.Refused):
            self.publish(out3)
        self.release.rename = rename
        self.publish(out3)
        self.assertEqual(self.objects(), names_of(["linux.x86_64"]) | {c["file"] for c in delta.chunks_of(made3["packs"])})

    def test_nothing_live_is_deleted_while_the_new_pair_is_not_listed(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        self.publish(out)
        out3, _ = self.delta_of("r3", {"world": ("world-3", b"V" * 3000)}, 300)
        listed = self.release.assets
        self.release.assets = lambda: {n: a for n, a in listed().items() if not n.endswith(".json" + publish.NEXT)}
        with self.assertRaisesRegex(publish.Refused, "does not list"):
            self.publish(out3)
        self.assertTrue(names_of(["linux.x86_64"]) <= self.objects())

    def test_a_bad_signature_is_refused_before_anything_is_sent(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        with open(os.path.join(out, "manifest-linux.x86_64.json"), "a") as handle:
            handle.write(" ")
        with self.assertRaisesRegex(publish.Refused, "signature"):
            self.publish(out)
        self.assertFalse(os.path.exists(self.held))

    def test_a_github_failure_is_never_taken_for_nothing_published(self):
        self.release.command = [sys.executable, "-c", "raise SystemExit('gh: HTTP 502')"]
        with self.assertRaisesRegex(publish.Refused, "502"):
            self.release.assets()

    def test_a_second_publish_at_once_is_refused(self):
        out, _ = self.delta_of("r2", {"world": ("world-2", b"W" * 3000)}, 200)
        held = publish.lock(os.path.join(self.state, "publish.lock"))
        try:
            with self.assertRaisesRegex(publish.Refused, "another publish"):
                self.publish(out)
        finally:
            held.close()


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PlatformPublishTest(ReleaseStandIn, fake.ThreePlatforms, unittest.TestCase):
    def released(self, name, serial, changes, built=fake.PLATFORMS, **kw):
        folder, manifest = self.build(name, serial, changes, built)
        out = "d-" + name
        made = self.make_in(out, folder, manifest, **kw)
        return os.path.join(self.tmp, out), made

    def live(self, platform):
        with open(os.path.join(self.held, delta.platform_manifest(platform))) as handle:
            return json.load(handle)

    def test_every_chunk_goes_before_the_first_switch(self):
        out, _ = self.released("r2", 200, {"world": ("world-2", b"W" * 3000)})
        order = []
        put = self.release.put
        self.release.put = lambda local: (order.append(os.path.basename(local)), put(local))
        self.publish(out)
        first = next(i for i, n in enumerate(order) if n.startswith("manifest-"))
        self.assertTrue(all(n.startswith("manifest-") for n in order[first:]))
        self.assertEqual(self.objects(), {n.removesuffix(publish.NEXT) for n in order})
        self.assertTrue(names_of(fake.PLATFORMS) <= self.objects())

    def test_a_partial_publish_leaves_the_other_platforms_and_their_chunks(self):
        out2, made2 = self.released("r2", 200, {"props": ("props-2", b"P" * 500), "world": ("world-2", b"W" * 3000)})
        self.publish(out2)
        linux = {"world": ("world-3", b"V" * 3000), "engine-linux.x86_64": fake.engine("linux.x86_64", "lin3")}
        out3, made3 = self.released("r3", 300, linux, ("linux.x86_64",), platforms=["linux"])
        _, deletes = self.publish(out3)
        self.assertEqual(deletes, [], "r2's chunks are still named by the held platforms' manifests")
        self.assertEqual((self.live("linux.x86_64")["release"], self.live("macos.universal")["release"]), ("r3", "r2"))
        out4, made4 = self.released("r4", 400, dict(linux, props=("props-4", b"Q" * 500)))
        _, deletes = self.publish(out4)
        now = {c["file"] for c in delta.chunks_of(made4["packs"])}
        before = {c["file"] for c in delta.chunks_of(made2["packs"] + made3["packs"])}
        self.assertEqual(set(deletes), before - now)
        self.assertEqual({n for n in self.objects() if not n.startswith("manifest")}, now)

    def test_a_held_platforms_lost_chunk_is_refused(self):
        out2, made2 = self.released("r2", 200, {"props": ("props-2", b"P" * 500)})
        self.publish(out2)
        os.unlink(os.path.join(self.held, delta.chunks_of(made2["packs"])[0]["file"]))
        out3, _ = self.released("r3", 300, {"world": ("world-3", b"V" * 3000)}, ("linux.x86_64",), platforms=["linux"])
        with self.assertRaisesRegex(publish.Refused, "no longer holds"):
            self.publish(out3)

    def test_a_serial_never_goes_back_per_name(self):
        out3, _ = self.released("r3", 300, {"world": ("world-3", b"V" * 3000)})
        self.publish(out3)
        out2, _ = self.released("r2", 200, {"world": ("world-2", b"W" * 3000)})
        with self.assertRaisesRegex(publish.Refused, "below the published"):
            self.publish(out2)
        again, _ = self.released("r3b", 300, {"world": ("world-4", b"U" * 3000)})
        with self.assertRaisesRegex(publish.Refused, "other bytes"):
            self.publish(again)
        self.assertEqual(self.live("linux.x86_64")["release"], "r3")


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
