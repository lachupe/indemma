"""tools/import_cache.py on a temporary fake tree (FEAT.154): stale detection, prune, hard-linking only identical content,
and the busy-checkout rule (a fake /proc)."""
import fcntl
import os
from unittest.mock import patch
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools"))

import import_cache as ic  # noqa: E402

H1 = "a" * 32
H2 = "b" * 32
H3 = "c" * 32
H4 = "d" * 32


def write(path, data=b"x"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data if isinstance(data, bytes) else data.encode())


def make_import(root, source, names, extra=""):
    """A source file and its .import naming the given imported files."""
    write(os.path.join(root, source), "src")
    dest = ",".join('"res://.godot/imported/%s"' % n for n in names)
    write(os.path.join(root, source + ".import"),
          '[remap]\n\nimporter="texture"\npath="res://.godot/imported/%s"\n\n[deps]\n\nsource_file="res://%s"\n'
          'dest_files=[%s]\n%s\n[params]\n\nx=1\n' % (names[0], source, dest, extra))


def make_checkout(base, name):
    root = os.path.realpath(os.path.join(base, name))
    os.makedirs(os.path.join(root, ".godot", "imported"))
    return root


def cache(root, name, data=b"data"):
    write(os.path.join(root, ic.IMPORTED, name), data)


class StaleDetection(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = make_checkout(self.tmp.name, "main")
        # live: a texture with its sidecar, and a sibling variant of the same prefix
        make_import(self.root, "assets/a.png", ["a.png-%s.ctex" % H1], 'path.s3tc="res://.godot/imported/a.png-%s.s3tc.ctex"' % H1)
        cache(self.root, "a.png-%s.ctex" % H1)
        cache(self.root, "a.png-%s.s3tc.ctex" % H1)
        cache(self.root, "a.png-%s.md5" % H1)
        # stale: no .import names it, nor its sidecar
        cache(self.root, "gone.png-%s.ctex" % H2, b"12345")
        cache(self.root, "gone.png-%s.md5" % H2)
        # stale: the .import is there but its source is not
        make_import(self.root, "assets/b.glb", ["b.glb-%s.scn" % H3])
        os.unlink(os.path.join(self.root, "assets/b.glb"))
        cache(self.root, "b.glb-%s.scn" % H3)
        cache(self.root, "b.glb-%s.md5" % H3)
        # stale: the .import names another file than the one on disk (settings changed)
        make_import(self.root, "assets/c.png", ["c.png-%s.ctex" % H4])
        cache(self.root, "c.png-%s.ctexarray" % H4)

    def tearDown(self):
        self.tmp.cleanup()

    def stale(self):
        return sorted(n for n, _s, _k, live in ic.scan(self.root)["files"] if not live)

    def test_stale_files(self):
        self.assertEqual(self.stale(), sorted([
            "gone.png-%s.ctex" % H2, "gone.png-%s.md5" % H2,
            "b.glb-%s.scn" % H3, "b.glb-%s.md5" % H3, "c.png-%s.ctexarray" % H4]))

    def test_summary(self):
        s = ic.summarize(self.root, ic.scan(self.root))
        self.assertEqual((s["files"], s["stale_files"]), (8, 5))

    def test_nested_checkout_imports_do_not_keep_files(self):
        nested = os.path.join(self.root, ".claude", "worktrees", "w")
        make_import(nested, "assets/gone.png", ["gone.png-%s.ctex" % H2])
        write(os.path.join(nested, ".git"), "gitdir: x")
        self.assertIn("gone.png-%s.ctex" % H2, self.stale())

    def test_prune_dry_run_then_real(self):
        before = sorted(os.listdir(os.path.join(self.root, ic.IMPORTED)))
        n, size, msg = ic.prune_root(self.root, [self.root], True)
        self.assertEqual((n, msg), (5, ""))
        self.assertEqual(sorted(os.listdir(os.path.join(self.root, ic.IMPORTED))), before)
        n, size, msg = ic.prune_root(self.root, [self.root], False)
        self.assertEqual(n, 5)
        self.assertEqual(sorted(os.listdir(os.path.join(self.root, ic.IMPORTED))),
                         sorted(["a.png-%s.ctex" % H1, "a.png-%s.s3tc.ctex" % H1, "a.png-%s.md5" % H1]))

    def test_prune_refuses_a_shared_cache(self):
        other = make_checkout(self.tmp.name, "other")
        cache(other, "junk-%s.ctex" % H2)
        os.rename(os.path.join(self.root, ".godot", "imported"), os.path.join(self.tmp.name, "moved"))
        os.symlink(os.path.join(other, ".godot", "imported"), os.path.join(self.root, ".godot", "imported"))
        n, _s, msg = ic.prune_root(self.root, [self.root, other], False)
        self.assertEqual(n, 0)
        self.assertIn("refused", msg)
        self.assertTrue(os.path.exists(os.path.join(other, ic.IMPORTED, "junk-%s.ctex" % H2)))


def fake_proc(base, pid, argv, cwd):
    d = os.path.join(base, str(pid))
    os.makedirs(d)
    with open(os.path.join(d, "cmdline"), "wb") as f:
        f.write(b"\0".join(a.encode() for a in argv) + b"\0")
    os.symlink(cwd, os.path.join(d, "cwd"))


class BusyAndDedupe(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.main = make_checkout(self.tmp.name, "main")
        self.wt = make_checkout(self.tmp.name, "wt")
        self.wt2 = make_checkout(self.tmp.name, "wt2")
        self.roots = [self.main, self.wt, self.wt2]
        for r in self.roots:
            make_import(r, "assets/a.png", ["a.png-%s.ctex" % H1])
            make_import(r, "assets/b.png", ["b.png-%s.ctex" % H2])
        cache(self.main, "a.png-%s.ctex" % H1, b"same content")
        cache(self.wt, "a.png-%s.ctex" % H1, b"same content")
        cache(self.wt2, "a.png-%s.ctex" % H1, b"same content")
        cache(self.main, "b.png-%s.ctex" % H2, b"AAAA")
        cache(self.wt, "b.png-%s.ctex" % H2, b"BBBB")            # same name and size, other content
        cache(self.wt2, "b.png-%s.ctex" % H2, b"AAAA")
        cache(self.wt, "old-%s.ctex" % H3, b"stale!")             # stale in both: never linked
        cache(self.wt2, "old-%s.ctex" % H3, b"stale!")

    def tearDown(self):
        self.tmp.cleanup()

    def ino(self, r, n):
        return os.stat(os.path.join(r, ic.IMPORTED, n)).st_ino

    def apply(self, groups):
        for canon, dups, _size, _i in groups:
            for d in dups:
                os.link(canon, d + ".t")
                os.replace(d + ".t", d)

    def test_dedupe_plans_only_identical_content(self):
        groups, skipped = ic.plan_dedupe(self.roots, busy={})
        self.assertEqual(skipped, {})
        by_name = {os.path.basename(c): (c, d, s) for c, d, s, _ in groups}
        a = "a.png-%s.ctex" % H1
        b = "b.png-%s.ctex" % H2
        self.assertEqual(by_name[a][0], os.path.join(self.main, ic.IMPORTED, a))
        self.assertEqual(sorted(by_name[a][1]), sorted(os.path.join(r, ic.IMPORTED, a) for r in (self.wt, self.wt2)))
        # b: only wt2 equals main; wt differs and is left alone
        self.assertEqual(by_name[b][1], [os.path.join(self.wt2, ic.IMPORTED, b)])
        self.assertNotIn("old-%s.ctex" % H3, by_name)

    def test_dry_run_changes_nothing_and_apply_links(self):
        a = "a.png-%s.ctex" % H1
        b = "b.png-%s.ctex" % H2
        ic.plan_dedupe(self.roots, busy={})
        self.assertNotEqual(self.ino(self.main, a), self.ino(self.wt, a))
        groups, _ = ic.plan_dedupe(self.roots, busy={})
        self.apply(groups)
        self.assertEqual(self.ino(self.main, a), self.ino(self.wt, a))
        self.assertEqual(self.ino(self.main, a), self.ino(self.wt2, a))
        self.assertEqual(self.ino(self.main, b), self.ino(self.wt2, b))
        self.assertNotEqual(self.ino(self.main, b), self.ino(self.wt, b))
        with open(os.path.join(self.wt, ic.IMPORTED, b), "rb") as f:
            self.assertEqual(f.read(), b"BBBB")
        old = "old-%s.ctex" % H3
        self.assertNotEqual(self.ino(self.wt, old), self.ino(self.wt2, old))
        # a second plan finds nothing left to do
        self.assertEqual(ic.plan_dedupe(self.roots, busy={})[0], [])

    def test_package_lock_prevents_cleanup_without_godot(self):
        lock = os.path.join(self.tmp.name, "bake.lock")
        old = os.path.join(self.wt, ic.IMPORTED, "old-%s.ctex" % H3)
        name = "a.png-%s.ctex" % H1
        before = self.ino(self.wt, name)
        with patch.dict(os.environ, BAKE_LOCK=lock), patch.object(ic, "git_toplevel", return_value=self.wt), \
                patch.object(ic, "list_worktrees", return_value=self.roots):
            with open(lock, "a") as package:
                fcntl.flock(package, fcntl.LOCK_EX)
                for command in (["dedupe", "--all-worktrees", "--apply"], ["prune"]):
                    self.assertEqual(ic.main(command), 75)
                    self.assertEqual(ic.main(command + ["--dry-run"]), 0)
                self.assertEqual(self.ino(self.wt, name), before)
                self.assertTrue(os.path.exists(old))
            self.assertEqual(ic.main(["dedupe", "--all-worktrees", "--apply"]), 0)
            self.assertEqual(self.ino(self.wt, name), self.ino(self.main, name))
            self.assertEqual(ic.main(["prune"]), 0)
            self.assertFalse(os.path.exists(old))

    def test_cleanup_holds_default_lock_until_writes_return(self):
        lock = os.path.join(self.tmp.name, "bake.lock")
        def attempt_package(args):
            with open(lock, "a") as package:
                with self.assertRaises(BlockingIOError):
                    fcntl.flock(package, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return 0
        with patch.dict(os.environ, BAKE_LOCK="", MUME_STORAGE=self.tmp.name), \
                patch.object(ic, "cmd_dedupe", side_effect=attempt_package):
            self.assertEqual(ic.main(["dedupe", "--all-worktrees", "--apply"]), 0)
        with open(lock, "a") as package:
            fcntl.flock(package, fcntl.LOCK_EX | fcntl.LOCK_NB)

    def test_failed_cleanup_releases_the_package_lock(self):
        lock = os.path.join(self.tmp.name, "bake.lock")
        with patch.dict(os.environ, BAKE_LOCK=lock), patch.object(ic, "cmd_dedupe", side_effect=RuntimeError):
            with self.assertRaises(RuntimeError):
                ic.main(["dedupe", "--all-worktrees", "--apply"])
        with open(lock, "a") as package:
            fcntl.flock(package, fcntl.LOCK_EX | fcntl.LOCK_NB)

    def test_cli_dedupe_default_is_dry_run(self):
        a = "a.png-%s.ctex" % H1
        before = self.ino(self.wt, a)
        groups, _ = ic.plan_dedupe(self.roots, busy={})
        self.assertTrue(groups)
        self.assertEqual(self.ino(self.wt, a), before)

    def test_busy_checkout_by_cwd_and_by_path_argument(self):
        proc = os.path.join(self.tmp.name, "proc")
        fake_proc(proc, 11, ["/usr/bin/godot4", "--headless"], self.wt)
        fake_proc(proc, 12, ["/opt/Godot_v4.7", "--path", self.wt2, "-s", "x.gd"], "/")
        fake_proc(proc, 13, ["/usr/bin/vim", self.main], self.main)            # not Godot
        busy = ic.busy_roots(self.roots, proc)
        self.assertEqual(sorted(busy), sorted([self.wt, self.wt2]))

    def test_nested_worktree_busy_marks_the_deepest_root_only(self):
        nested = os.path.join(self.main, ".claude", "worktrees", "v")
        os.makedirs(nested)
        proc = os.path.join(self.tmp.name, "proc")
        fake_proc(proc, 21, ["godot", "--headless"], nested)
        busy = ic.busy_roots(self.roots + [nested], proc)
        self.assertEqual(list(busy), [nested])

    def test_busy_checkout_is_skipped_and_prune_refuses(self):
        proc = os.path.join(self.tmp.name, "proc")
        fake_proc(proc, 31, ["godot"], self.wt)
        busy = ic.busy_roots(self.roots, proc)
        groups, skipped = ic.plan_dedupe(self.roots, busy=busy)
        self.assertEqual(list(skipped), [self.wt])
        for _c, dups, _s, _i in groups:
            self.assertFalse(any(d.startswith(self.wt + os.sep) for d in dups))
        old = os.path.join(self.wt, ic.IMPORTED, "old-%s.ctex" % H3)
        orig = ic.busy_roots
        ic.busy_roots = lambda roots, proc="/proc": busy
        try:
            n, _s, msg = ic.prune_root(self.wt, self.roots, False)
        finally:
            ic.busy_roots = orig
        self.assertEqual(n, 0)
        self.assertIn("refused", msg)
        self.assertTrue(os.path.exists(old))

    def test_report_totals_count_hard_links_once(self):
        groups, _ = ic.plan_dedupe(self.roots, busy={})
        self.apply(groups)
        rows, t = ic.report(self.roots, self.roots)
        self.assertEqual(t["checkouts"], 3)
        self.assertLess(t["bytes_on_disk"], t["bytes_listed"])
        self.assertEqual(t["stale_files"], 2)


if __name__ == "__main__":
    unittest.main()


class SpacesInNames(unittest.TestCase):
    """FIX.1225: a source whose name holds a space (EA03_Town_Building_Administrative _01a.fbx) is read like any other."""

    SOURCE = "assets/m/Town Hall _01a.fbx"
    NAME = "Town Hall _01a.fbx-%s.scn" % H4

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.main = make_checkout(self.tmp.name, "main")
        self.wt = make_checkout(self.tmp.name, "wt")
        make_import(self.main, self.SOURCE, [self.NAME])
        make_import(self.wt, self.SOURCE, [self.NAME])
        cache(self.main, self.NAME, b"SCN")
        cache(self.main, self.NAME[:-4] + ".md5", b"m")

    def tearDown(self):
        self.tmp.cleanup()

    def test_names_keep_their_spaces(self):
        with open(os.path.join(self.main, self.SOURCE + ".import")) as f:
            self.assertEqual(ic.imported_names(f.read()), [self.NAME, self.NAME])

    def test_live_not_pruned_and_filled(self):
        self.assertEqual(set(ic.live_files(self.main, [self.main])), {self.NAME, self.NAME[:-4] + ".md5"})
        self.assertEqual(ic.prune_root(self.main, [self.main], False)[0], 0)
        self.assertEqual(ic.fill_from(self.wt, self.main), (2, 0))
        self.assertEqual(ic.missing_imports(self.wt), [])

    def test_missing_when_absent(self):
        self.assertEqual(ic.missing_imports(self.wt), [self.SOURCE + ".import"])

    def test_every_import_of_this_tree_with_a_space_names_its_results(self):
        root = os.path.realpath(os.path.join(HERE, ".."))
        spaced = [p for p in ic.import_files(root) if " " in os.path.basename(p)]
        for imp in spaced:
            with open(imp, encoding="utf-8", errors="replace") as f:
                names = ic.imported_names(f.read())
            base = os.path.basename(imp)[:-len(".import")]
            self.assertTrue(names, imp)
            self.assertTrue(all(n.startswith(base + "-") for n in names), (imp, names))


class Fill(unittest.TestCase):
    """PERF.51 step 9: a new worktree's cache is hard links to main's live files, never a replaced name, never a stale file."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.main = make_checkout(self.tmp.name, "main")
        self.wt = make_checkout(self.tmp.name, "wt")
        make_import(self.main, "assets/a.png", ["a.png-%s.ctex" % H1])
        make_import(self.main, "assets/b.png", ["b.png-%s.ctex" % H2])
        cache(self.main, "a.png-%s.ctex" % H1, b"AAAA")
        cache(self.main, "b.png-%s.ctex" % H2, b"BBBB")
        cache(self.main, "gone.png-%s.ctex" % H3, b"old")     # stale: no .import names it
        cache(self.wt, "b.png-%s.ctex" % H2, b"mine")         # the worktree's own, newer file

    def tearDown(self):
        self.tmp.cleanup()

    def path(self, root, name):
        return os.path.join(root, ic.IMPORTED, name)

    def test_links_live_files_keeps_own_and_skips_stale(self):
        a, b = "a.png-%s.ctex" % H1, "b.png-%s.ctex" % H2
        self.assertEqual(ic.fill_from(self.wt, self.main), (1, 0))
        self.assertTrue(os.path.samefile(self.path(self.main, a), self.path(self.wt, a)))
        with open(self.path(self.wt, b), "rb") as f:
            self.assertEqual(f.read(), b"mine")
        self.assertFalse(os.path.lexists(self.path(self.wt, "gone.png-%s.ctex" % H3)))
        self.assertEqual(ic.fill_from(self.wt, self.main), (0, 0))

    def test_a_rename_over_a_linked_name_leaves_main_alone(self):
        """What Godot's safe save does on a reimport: write a temporary file and rename it over the name."""
        a = "a.png-%s.ctex" % H1
        ic.fill_from(self.wt, self.main)
        tmp = self.path(self.wt, a) + ".tmp"
        write(tmp, b"new")
        os.replace(tmp, self.path(self.wt, a))
        with open(self.path(self.main, a), "rb") as f:
            self.assertEqual(f.read(), b"AAAA")

    def test_copy_when_asked(self):
        a = "a.png-%s.ctex" % H1
        self.assertEqual(ic.fill_from(self.wt, self.main, link=False), (0, 1))
        self.assertFalse(os.path.samefile(self.path(self.main, a), self.path(self.wt, a)))


class InteractiveImport(unittest.TestCase):
    def test_busy_checkout_refuses_without_starting_another_import(self):
        import subprocess
        import shutil
        from pathlib import Path

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            shutil.copy2(Path(HERE).parent / "run.sh", root)
            for name in ("tools/lib", "src", "tests", "bake"):
                (root / name).mkdir(parents=True)
            (root / "tools/machine.sh").write_text("engine_path() { echo /bin/false; }\nNICE=0\n")
            (root / "tools/lib/tool_user.sh").touch()
            (root / "map.conf").touch()
            (root / "src/a.gd").write_text("class_name Missing")
            lock = root / "flock"
            lock.write_text('#!/bin/sh\necho "$@" > arguments\nexit 1\n')
            lock.chmod(0o755)
            env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}", INDEMMA_MAP_CHECK="0")
            result = subprocess.run(["bash", "run.sh"], cwd=root, env=env, capture_output=True, timeout=5)
            self.assertEqual(result.returncode, 75, result.stderr)
            self.assertEqual((root / "arguments").read_text().strip(), "-w 120 9")
