"""The landing (AGT.2, FEAT.135): tools/land.sh on a scratch bare origin with a gate stub, tools/sync_checkout.sh with stubbed
store.sh/run.sh/native_libs.py recording their calls, tools/merge_allowlist.py, tools/changelog_add.py.

    python3 -m unittest tests/test_landing.py
"""
# preflight: change-only
import copy
import datetime
import functools
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from types import SimpleNamespace

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(HERE))
import changelog_add  # noqa: E402
import merge_allowlist  # noqa: E402
import status_store  # noqa: E402
from test_task_index import Scratch, git, write_new_record
from tests.test_preflight import copy_lineage_checker, write_lineage_fixture  # noqa: E402
from tests.parallel_suite import ParallelSuite  # noqa: E402
from tests.status_support import board_writes, parent_board  # noqa: E402

TODAY = datetime.date.today().isoformat()
ENV = {**status_store.scratch_env(os.environ), "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t",
       "WORKTREE_READY_SKIP": "1", "LAND_EMAIL": "t@t", "ROLE": "integrator"}
for key in [k for k in ENV if k.startswith(("GATE_", "LANDING_")) or k in ("STUB_GATE_STATUS", "SYNC_LOG", "LAND_QUEUE_HELD")]:
    ENV.pop(key, None)


class MergeAllowlistTest(unittest.TestCase):
    def test_lower_of_two_changes_one_sided_changes_and_removals(self):
        base = {"counts": {"k": {"a": 5, "b": 5, "c": 5, "gone": 2, "stays": 2}}}
        ours = {"counts": {"k": {"a": 3, "b": 5, "c": 4, "stays": 2, "mine": 1}}}
        theirs = {"counts": {"k": {"a": 4, "b": 2, "c": 5, "gone": 2, "stays": 2, "theirs": 7}}}
        merged = merge_allowlist.merge(base, ours, theirs)["counts"]["k"]
        self.assertEqual(merged, {"a": 3, "b": 2, "c": 4, "stays": 2, "theirs": 7, "mine": 1})

    def test_a_kind_new_on_both_sides_without_a_base(self):
        merged = merge_allowlist.merge({}, {"x": {"f": 3}}, {"x": {"g": 1}, "y": {}})
        self.assertEqual(merged, {"x": {"g": 1, "f": 3}, "y": {}})


class ChangelogAddTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.log = Path(self.tmp.name, "CHANGELOG.md")
        self.log.write_text(f"# Changelog\n\nintro\n\n## {TODAY} — old (X.1)\n\n- old body\n")

    def run_tool(self, *args):
        return subprocess.run([sys.executable, str(ROOT / "tools/changelog_add.py"), "--changelog", str(self.log),
                               "--archive", str(Path(self.tmp.name, "archive.md")), "--today", "2026-10-30", *args],
                              capture_output=True, text=True, cwd=ROOT, env=ENV)

    def test_text_file_and_dedupe(self):
        entry = Path(self.tmp.name, "e.md")
        entry.write_text("## 2026-10-30 — From a file (A.1)\n\n- body\n")
        done = self.run_tool(f"--file={entry}", "--text=Title only\n  - indented body")
        self.assertEqual(done.returncode, 0, done.stderr)
        text = self.log.read_text()
        self.assertLess(text.index("Title only"), text.index("From a file"))
        self.assertLess(text.index("From a file"), text.index("old (X.1)"))
        self.assertIn("## 2026-10-30 — Title only\n\n- indented body\n", text)
        self.assertEqual(done.stdout.splitlines(), ["Title only", "From a file (A.1)"])
        self.assertEqual(self.run_tool(f"--file={entry}").stdout, "")
        self.assertEqual(self.log.read_text().count("From a file"), 1)

    def test_trailers_of_a_range(self):
        repo = Path(self.tmp.name, "repo")
        repo.mkdir()
        git(repo, "init", "-q", "-b", "main")
        (repo / "f").write_text("1")
        git(repo, "add", "f"); git(repo, "commit", "-qm", "base")
        for n, message in enumerate(("first\n\nChangelog: One (T.1)\n  - body of one", "second, none", "third\n\nChangelog: Three (T.3)")):
            (repo / "f").write_text(str(n + 2)); git(repo, "commit", "-qam", message)
        keep = changelog_add.ROOT
        changelog_add.ROOT = repo
        try:
            self.assertEqual(changelog_add.trailers("main~3..main"), ["One (T.1)\n  - body of one", "Three (T.3)"])
        finally:
            changelog_add.ROOT = keep


class SyncCheckoutTest(unittest.TestCase):
    """tools/sync_checkout.sh in a scratch repository whose store.sh, run.sh, godot_slot.sh and native_libs.py only record."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.repo = Path(self.tmp.name, "repo")
        (self.repo / "tools").mkdir(parents=True)
        git(self.repo, "init", "-q", "-b", "main")
        shutil.copy(ROOT / "tools/sync_checkout.sh", self.repo / "tools/sync_checkout.sh")
        self.calls = Path(self.tmp.name, "calls.log")
        self.calls.write_text("")
        stubs = {"tools/store.sh": '[[ "$1" == check ]] && exit "${STUB_CHECK_EXIT:-1}"\necho "store $*" >> "$SYNC_LOG"\nexit "${STUB_STORE_EXIT:-0}"\n',
                 "run.sh": 'echo "run $*" >> "$SYNC_LOG"\nexit "${STUB_RUN_EXIT:-0}"\n',
                 "tools/godot_slot.sh": 'shift\nexec "$@"\n',
                 "tools/native_libs.py": None}
        for name, body in stubs.items():
            path = self.repo / name
            if body is None:
                path.write_text('#!/usr/bin/env python3\nimport os, sys\nopen(os.environ["SYNC_LOG"], "a").write("native " + " ".join(sys.argv[1:]) + "\\n")\n')
            else:
                path.write_text("#!/usr/bin/env bash\n" + body)
            path.chmod(0o755)
        (self.repo / "tools/sync_checkout.sh").chmod(0o755)
        (self.repo / "data").mkdir()
        (self.repo / "data/store.json").write_text('{"packs": {}}\n')
        git(self.repo, "add", "-A"); git(self.repo, "commit", "-qm", "base")
        self.base = git(self.repo, "rev-parse", "HEAD").stdout.strip()

    def commit(self, **files):
        """Commit files named by path with "/" written "__" and "." written "_dot_" (data__store_dot_json)."""
        for name, text in files.items():
            path = self.repo / name.replace("__", "/").replace("_dot_", ".")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        git(self.repo, "add", "-A"); git(self.repo, "commit", "-qm", "change")

    def sync(self, *args, **env):
        done = subprocess.run(["bash", "tools/sync_checkout.sh", *args], cwd=self.repo, capture_output=True, text=True,
                              env={**ENV, "SYNC_LOG": str(self.calls), **env})
        return done, self.calls.read_text().splitlines()

    def test_store_record_change_pulls_and_imports(self):
        self.commit(data__store_dot_json='{"packs": {"a": 1}}\n')
        done, calls = self.sync(f"--from={self.base}")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["store pull", "native restore --no-build", "run --headless --import"])

    def test_pull_follows_the_files_not_the_git_diff(self):
        done, calls = self.sync(f"--from={self.base}", "--no-import", STUB_CHECK_EXIT="1")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("store pull", calls)
        self.calls.write_text("")
        self.commit(data__store_dot_json='{"packs": {"e": 1}}\n')
        done, calls = self.sync(f"--from={self.base}", "--no-import", STUB_CHECK_EXIT="0")
        self.assertNotIn("store pull", calls)
        self.assertIn("store pull not needed", done.stdout)

    def test_native_change_runs_the_build_not_the_import(self):
        self.commit(native__band_body__src__x_dot_cpp="int x;\n")
        done, calls = self.sync(f"--from={self.base}", "--no-import", STUB_CHECK_EXIT="0")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["native restore"])

    def test_text_change_does_nothing_and_local_flag_reaches_the_pull(self):
        self.commit(docs__a_dot_md="x\n")
        done, calls = self.sync(f"--from={self.base}", STUB_CHECK_EXIT="0")
        self.assertEqual(calls, ["native restore --no-build"])
        self.commit(data__store_dot_json='{"packs": {"b": 1}}\n')
        done, calls = self.sync(f"--from={self.base}", "--local", "--no-import")
        self.assertIn("store pull --local", calls)

    def test_only_a_landing_that_changes_a_harness_folder_advances_the_workflow_checkout(self):
        (self.repo / "tools/workspace_links.py").write_text(
            'import os, sys\nopen(os.environ["SYNC_LOG"], "a").write("links " + " ".join(sys.argv[1:]) + "\\n")\n')
        Path(self.tmp.name, ".indemma-workflow/.git").mkdir(parents=True)
        links = lambda *args: [call for call in self.sync(f"--from={self.base}", "--no-import", *args, STUB_CHECK_EXIT="0")[1]
                               if call.startswith("links")]
        self.commit(docs__a_dot_md="x\n")
        self.assertEqual(links("--workflow"), [])
        self.commit(_dot_claude__skills__s__SKILL_dot_md="x\n")
        self.calls.write_text("")
        self.assertEqual(links(), [])
        self.assertEqual(links("--workflow", "--local"), [])
        self.assertEqual(links("--workflow"), ["links --workspace=.. --advance"])

    def test_failed_pull_and_failed_import_exit_nonzero(self):
        self.commit(data__store_dot_json='{"packs": {"c": 1}}\n')
        done, _ = self.sync(f"--from={self.base}", STUB_STORE_EXIT="1")
        self.assertEqual(done.returncode, 1)
        self.assertIn("NOT FINISHED", done.stderr)
        done, _ = self.sync(f"--from={self.base}", STUB_RUN_EXIT="1")
        self.assertEqual(done.returncode, 1)
        done, _ = self.sync(f"--from={self.base}", STUB_RUN_EXIT="75")
        self.assertEqual(done.returncode, 75)

    def test_to_moves_a_branch_fast_forward_and_a_detached_head(self):
        git(self.repo, "checkout", "-qb", "feat")
        self.commit(data__store_dot_json='{"packs": {"d": 1}}\n')
        git(self.repo, "checkout", "-q", "main")
        done, calls = self.sync("--to=feat")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(git(self.repo, "rev-parse", "main").stdout, git(self.repo, "rev-parse", "feat").stdout)
        self.assertIn("store pull", calls)
        git(self.repo, "checkout", "-q", "--detach", self.base)
        done, _ = self.sync("--to=feat", "--no-import")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(git(self.repo, "rev-parse", "HEAD").stdout, git(self.repo, "rev-parse", "feat").stdout)


@functools.cache
def laid():
    """(folder, Scratch) of the landing tests' repository, laid once."""
    folder = tempfile.TemporaryDirectory()
    unittest.addModuleCleanup(folder.cleanup)
    return folder.name, LandBase.lay(Path(folder.name))


class LandBase(unittest.TestCase):
    """tools/land.sh in a worktree of a scratch repository against a bare origin; the gate is a stub."""

    FILES = ("tools/land.sh", "tools/machine.sh", "tools/lib/machine.sh", "tools/lib/disk_floor.sh", "tools/lib/land_turns.sh", "tools/lib/conflict_resolvers.sh", "tools/lib/path_lists.sh", "tools/sync_checkout.sh", "tools/gate_results.py", "tools/gate_retest.py",
             "tools/changelog_add.py", "tools/changelog_roll.py", "tools/merge_allowlist.py", "tools/land_stages.py", "tools/trailers.py", "tools/adr_index.py",
             "tools/facts.py", "tools/tiers.py", "tools/worktree_remove.py", "tools/worktree_sweep.py", "tools/records.py", "bake/__init__.py", "bake/shared/paths.py", "bake/shared/code_ran.py")

    REPOINTED = ("main/.git/config", "seed/.git/config", "seed/.records/.git", "seed/.git/worktrees/-records/gitdir")

    def setUp(self):
        """A copy of the one repository laid(), the four files that name its folder by path pointed at the copy."""
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        tmp = Path(self.tmp.name)
        first, scratch = laid()
        shutil.copytree(first, tmp, symlinks=True, dirs_exist_ok=True)
        for name in self.REPOINTED:
            (tmp / name).write_text((tmp / name).read_text().replace(first, str(tmp)))
        self.scratch = copy.copy(scratch)
        for name in ("tmp", "origin", "seed"):
            setattr(self.scratch, name, tmp / getattr(scratch, name).relative_to(first))
        self.main = tmp / "main"
        self.env = status_store.scratch_env({**ENV, "SCRATCH": str(tmp / "scratch"), "PYTHON_JOBS": "1",
                                             "MUME_GATE_STORAGE": str(tmp / "gate-store")}, tmp)

    @classmethod
    def lay(cls, tmp):
        scratch = Scratch(tmp)
        seed = scratch.seed
        for name in cls.FILES:
            (seed / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / name, seed / name)
        (seed / "tools/quick_gate.sh").write_text(
            '#!/usr/bin/env bash\n[[ -z "${STUB_GATE_MARK:-}" ]] || touch "$STUB_GATE_MARK"\nsleep "${STUB_GATE_SLEEP:-0}"\n'
            'if [[ -n "${STUB_GATE_HOLD:-}" ]]; then for _ in $(seq 3000); do [[ -e "$STUB_GATE_HOLD" ]] && break; sleep 0.02; done; fi\n'
            'status="${STUB_GATE_STATUS:-0}"\n'
            'python3 tools/gate_results.py record --kind=stub --status="$status" --line="stub gate" '
            '--checks-failed=0 --named="${STUB_GATE_NAMED:-}" --phase="${GATE_PHASE:-}" > /dev/null || exit 1\n'
            'exit "$status"\n')
        (seed / "tools/godot_slot.sh").write_text(
            '#!/usr/bin/env bash\ncase "$1" in\n'
            '  --package-status) [[ -n "${STUB_PACKAGE:-}" && -e "$STUB_PACKAGE" ]] || exit 1; echo "package stub runs (pid 1): packages first"; exit 0 ;;\n'
            '  --package-wait=*) [[ -n "${STUB_PACKAGE:-}" && -e "$STUB_PACKAGE" ]] || exit 0\n'
            '    if (( $(wc -l < "$STUB_PACKAGE") > 1 )); then sed -i 1d "$STUB_PACKAGE"; else rm -f "$STUB_PACKAGE"; fi; exit 0 ;;\n'
            'esac\nshift\nexec "$@"\n')
        (seed / "run.sh").write_text("#!/usr/bin/env bash\n:\n")
        for name in ("tools/quick_gate.sh", "tools/godot_slot.sh", "run.sh", "tools/land.sh", "tools/sync_checkout.sh"):
            (seed / name).chmod(0o755)
        (seed / "CHANGELOG.md").write_text(f"# Changelog\n\nintro\n\n## {TODAY} — old (X.1)\n\n- old body\n")
        (seed / "tests").mkdir()
        counts = {"counts": {"k": {"res://a.gd": 5, "res://b.gd": 5}}}
        (seed / "tests/architecture_allowlist.json").write_text(json.dumps(counts, indent="\t") + "\n")
        (seed / "tests/architecture_smoke.gd").write_text("# head\n# tail\n")
        git(seed, "add", "-A"); git(seed, "commit", "-qm", "landing tools")
        git(seed, "push", "-q", "origin", "main")
        git(tmp, "clone", "-q", str(scratch.origin), str(tmp / "main"))
        (tmp / "main/.git/info").mkdir(exist_ok=True)
        (tmp / "scratch").mkdir()
        return scratch

    def worktree(self, name):
        path = Path(self.tmp.name, name)
        git(self.main, "fetch", "-q", "origin")
        git(self.main, "worktree", "add", "-q", str(path), "-b", name, "origin/main")
        self.scratch.records("ensure", root=path)
        return path

    def ledger(self, path):
        git(self.main, "fetch", "-q", "origin")
        return git(self.main, "show", f"origin/ledger:{path}").stdout

    def land(self, wt, *args, **env):
        return subprocess.run(["bash", "tools/land.sh", "--session=test", *args], cwd=wt, capture_output=True, text=True,
                              env={**self.env, **env})

    def look_ahead(self, checkout, free, then):
        """A stub look-ahead in `checkout`, `free` GB on the disk until it is stopped and `then` after: (the landing's environment, how often it was stopped)."""
        stubs = Path(self.tmp.name, "stubs")
        stubs.mkdir(exist_ok=True)
        disk, stopped = stubs / "free", stubs / "stopped"
        disk.write_text(str(free))
        stopped.write_text("")
        (stubs / "df").write_text('#!/usr/bin/env bash\necho head\necho "disk 0 0 $(( $(cat "$STUB_DISK/free") * 1048576 )) 0% /stub"\n')
        (stubs / "df").chmod(0o755)
        (checkout / "bake/look_ahead.py").write_text(
            "import os, pathlib, sys\nassert sys.argv[1:] == ['stop']\nstubs = pathlib.Path(os.environ['STUB_DISK'])\n"
            "(stubs / 'free').write_text('%d')\nopen(stubs / 'stopped', 'a').write('x')\n" % then)
        env = {"PATH": "%s:%s" % (stubs, self.env.get("PATH", os.environ["PATH"])), "STUB_DISK": str(stubs), "DISK_FLOOR_GB": "40", "DISK_FREE_GB": ""}
        return env, lambda: len(stopped.read_text())

    def commit(self, wt, message, **files):
        for name, text in files.items():
            path = wt / name.replace("__", "/").replace("_dot_", ".")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        git(wt, "add", "-A")
        git(wt, "commit", "-qm", message)

    def origin_changelog(self):
        return git(self.scratch.origin, "show", "main:CHANGELOG.md").stdout

    def claim(self, ident, branch, stage="gate"):
        path = write_new_record(self.scratch.seed, ident, f"Handed over on {branch}")
        path.write_text(path.read_text().replace('area: "fix"', f'area: "fix"\nstage: "{stage}"\nbranch: "{branch}"', 1))
        self.scratch.publish(f"docs/tasks/backlog/fixes/{ident}.md")


class LandShTest(LandBase):
    def test_push_lock_keeps_manual_locks_including_an_empty_directory(self):
        wt = self.worktree("a")
        self.commit(wt, "feature", feature_dot_txt="x")
        lock = self.main / ".git/landing-lock"
        lock.mkdir()
        inode = lock.stat().st_ino
        for owner in ("", "manual landing"):
            if owner:
                (lock / "owner").write_text(owner)
            done = self.land(wt, "--gate", "--wait=0")
            self.assertEqual(done.returncode, 2, done.stdout + done.stderr)
            self.assertEqual(lock.stat().st_ino, inode)
            self.assertEqual((lock / "owner").read_text() if (lock / "owner").exists() else "", owner)
        self.assertEqual(list(lock.parent.glob("landing-lock.preparing.*")), [])

    def test_push_lock_protects_a_stopped_owner_with_spaces_then_recovers_its_zombie(self):
        wt = self.worktree("a")
        self.commit(wt, "feature", feature_dot_txt="x")
        lock = self.main / ".git/landing-lock"
        lock.mkdir()
        with subprocess.Popen(["sh", "-c", 'echo "two ) words" > /proc/self/comm; kill -STOP $$']) as holder:
            try:
                os.waitid(os.P_PID, holder.pid, os.WSTOPPED)
                stat = Path(f"/proc/{holder.pid}/stat").read_text()
                self.assertIn("two ) words", stat)
                start = stat.rsplit(") ", 1)[1].split()[19]
                owner = f"holder (land.sh pid {holder.pid} start {start} host {os.uname().nodename})"
                (lock / "owner").write_text(owner)
                done = self.land(wt, "--gate", "--wait=0")
                self.assertEqual(done.returncode, 2, done.stdout + done.stderr)
                self.assertEqual((lock / "owner").read_text(), owner)
            finally:
                holder.kill()
            os.waitid(os.P_PID, holder.pid, os.WEXITED | os.WNOWAIT)
            done = self.land(wt, "--gate", "--wait=0")
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertFalse(lock.exists())
            self.assertEqual([p.read_text() for p in lock.parent.glob("landing-lock.stale-*/owner")], [owner])

    def test_interruption_on_push_lock_publication_leaves_a_recoverable_owner(self):
        wt = self.worktree("a")
        self.commit(wt, "feature", feature_dot_txt="x")
        lock = self.main / ".git/landing-lock"
        stubs = Path(self.tmp.name, "interrupt")
        stubs.mkdir()
        move = stubs / "mv"
        move.write_text("""#!/bin/bash
"$REAL_MOVE" "$@" || exit 1
if [[ "${!#}" == */landing-lock ]]; then kill -KILL "$PPID"; fi
""")
        move.chmod(0o755)
        done = self.land(wt, "--gate", "--wait=0", REAL_MOVE=shutil.which("mv"), PATH=f"{stubs}:{os.environ['PATH']}")
        self.assertEqual(done.returncode, -9, done.stdout + done.stderr)
        self.assertRegex((lock / "owner").read_text(), r"land.sh pid \d+ start \d+ host .+\)")
        done = self.land(wt, "--gate", "--wait=0")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertFalse(lock.exists())

    def test_named_tests_preserve_spaces_and_literal_globs(self):
        wt = self.worktree("a")
        output = wt.parent / "arguments"
        self.commit(wt, "feature", tests__run_all_dot_sh="""#!/bin/bash\nprintf '%s\\n' "$@" >> "$ARGUMENTS"\n""")
        (wt / "tests/run_all.sh").chmod(0o755)
        git(wt, "commit", "-qam", "make test recorder executable")
        done = self.land(wt, "--dry-run", "--all-fast", "--tests=two words,tools/*,last", ARGUMENTS=str(output))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(output.read_text().splitlines(), ["--tier=fast", "two words", "tools/*", "last"])

    def test_gate_landing_writes_the_trailer_entry_and_cleans_up(self):
        wt = self.worktree("a")
        self.commit(wt, "feature\n\nChangelog: Feature landed (T.1)\n  - the body", feature_dot_txt="x")
        done = self.land(wt, "--gate", "--cleanup")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        top = self.origin_changelog().split("\n## ", 1)[1].split("\n\n")
        self.assertEqual(top[0], f"{TODAY} — Feature landed (T.1)")
        self.assertEqual(top[1], "- the body")
        self.assertFalse(wt.exists())
        self.assertNotIn("a", git(self.main, "branch", "--list", "a").stdout.split())
        self.assertIn("verifier", (self.main / ".git/landing.log").read_text())

    def test_a_landing_sweeps_idle_landed_worktrees(self):
        idle, wt = self.worktree("idle"), self.worktree("b")
        private = Path(git(idle, "rev-parse", "--absolute-git-dir").stdout.strip())
        for place in (private / "HEAD", private / "logs/HEAD", idle):
            os.utime(place, (1_700_000_000, 1_700_000_000))
        self.commit(wt, "feature\n\nChangelog: Feature landed (T.1)\n  - the body", feature_dot_txt="x")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("land.sh: sweep: removed", done.stdout + done.stderr)
        self.assertFalse(idle.exists())
        self.assertTrue(wt.exists())

    def test_a_landing_on_a_scratch_remote_sweeps_nothing(self):
        git(self.main, "remote", "add", "scratch", str(self.scratch.origin))
        wt = self.worktree("c")
        self.commit(wt, "feature\n\nChangelog: Feature landed (T.1)\n  - the body", feature_dot_txt="x")
        done = self.land(wt, "--gate", LAND_REMOTE="scratch")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("sweep:", done.stdout + done.stderr)

    def test_the_landed_branches_leave_origin_and_the_others_stay(self):
        git(self.main, "push", "-q", "origin", "origin/main:refs/heads/nothing-yet")
        part = self.worktree("part")
        self.commit(part, "one part", part_dot_txt="x")
        git(part, "push", "-q", "origin", "part", "part:moved-on", "part:release")
        more = self.worktree("moved-on")
        git(more, "reset", "-q", "--hard", "part")
        self.commit(more, "not landed yet", more_dot_txt="y")
        git(more, "push", "-q", "origin", "moved-on")
        wt = self.worktree("whole")
        git(wt, "merge", "-q", "--no-ff", "part", "-m", "package")
        self.commit(wt, "feature\n\nChangelog: Feature landed (T.1)", feature_dot_txt="x")
        git(wt, "push", "-q", "origin", "whole")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        heads = git(self.scratch.origin, "for-each-ref", "--format=%(refname:short)", "refs/heads").stdout.split()
        self.assertEqual([name for name in ("main", "release", "nothing-yet", "moved-on", "part", "whole") if name in heads],
                         ["main", "release", "nothing-yet", "moved-on"])
        self.assertIn("part@", done.stdout)
        self.assertIn("part ", (self.main / ".git/landed-branches.log").read_text())

    def test_a_value_option_with_a_space_is_named_before_anything_runs(self):
        """FIX.856 (land-847c): `--sha d8380d815 --session "Release train"` was refused as an unknown argument with no hint."""
        wt = self.worktree("spaced")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        for args in (("--sha", "abc", "--name=x", "--session=t", "--gate"), ("--session", "Release train", "--gate")):
            done = subprocess.run(["bash", "tools/land.sh", *args], cwd=wt, capture_output=True, text=True, env=self.env)
            self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
            self.assertIn(f"{args[0]} takes its value as {args[0]}=VALUE", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_a_shared_checkout_that_cannot_follow_is_a_red_exit_7_naming_the_file(self):
        """FIX.740: an untracked file in the shared checkout that the landing brings in refused the fast-forward and the
        landing said one quiet note; the user's checkout sat 10 commits behind. Now git's words, a summary and exit 7."""
        wt = self.worktree("pdf")
        self.commit(wt, "a review\n\nChangelog: Review (T.7)", review_dot_pdf="committed")
        (self.main / "review.pdf").write_text("left untracked by hand")
        before = git(self.main, "rev-parse", "HEAD").stdout.strip()
        done = self.land(wt, "--gate")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 7, said)
        landed = git(self.scratch.origin, "rev-parse", "--short", "main").stdout.strip()
        self.assertEqual(git(self.scratch.origin, "show", "main:review.pdf").stdout, "committed")
        self.assertEqual(git(self.main, "rev-parse", "HEAD").stdout.strip(), before)
        red = [line for line in said.splitlines() if line.startswith("land.sh: RED: ")]
        self.assertTrue(any("review.pdf" in line for line in red), said)
        self.assertIn(f"LANDED {landed} on origin", red[-2])
        self.assertIn("tools/sync_checkout.sh --to=origin/main", red[-1])

    def test_a_game_running_from_the_shared_checkout_keeps_its_code_and_the_landing_exits_7(self):
        wt = self.worktree("gamerun")
        self.commit(wt, "a plain file\n\nChangelog: Plain (T.8)", plain_dot_txt="x")
        before = git(self.main, "rev-parse", "HEAD").stdout.strip()
        game = Path(self.tmp.name, "Godot_test")
        shutil.copy2(shutil.which("python3"), game)
        wait = "import sys; print('up', flush=True); sys.stdin.read()"
        with subprocess.Popen([game, "-c", wait], cwd=self.main, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as running:
            running.stdout.readline()
            done = self.land(wt, "--gate")
            running.stdin.close()
            running.wait(timeout=10)
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 7, said)
        self.assertIn("runs from this checkout", said)
        self.assertEqual(git(self.main, "rev-parse", "HEAD").stdout.strip(), before)
        landed = git(self.scratch.origin, "rev-parse", "--short", "main").stdout.strip()
        self.assertIn(f"LANDED {landed} on origin", said)

    def test_landed_tickets_are_staged_on_the_records_branch_and_others_stay(self):
        seed = self.scratch.seed
        write_new_record(seed, "FIX.2", "Fixed by a trailer", status="open")
        write_new_record(seed, "FIX.3", "Fixed but not landed here", status="needs-verification")
        write_new_record(seed, "FIX.4", "Named in the subject only", status="needs-verification")
        self.scratch.publish(*(f"docs/tasks/backlog/fixes/FIX.{n}.md" for n in (2, 3, 4)))
        wt = self.worktree("tickets")
        self.commit(wt, "Fix the bridge, FIX.4 is next\n\nChangelog: Bridge fixed (FIX.2)\nFixes: FIX.2", bridge_dot_txt="x")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        def front(ident):
            return self.ledger(f"docs/tasks/backlog/fixes/{ident}.md").split("---")[1]
        self.assertIn('stage: "live"', front("FIX.2"))
        self.assertIn('status: "needs-verification"', front("FIX.2"))
        self.assertRegex(front("FIX.2"), r'landed: "[0-9a-f]{12} \d{4}-\d\d-\d\d"')
        self.assertNotIn("landed:", front("FIX.4"))
        self.assertNotIn("stage:", front("FIX.3"))
        self.assertNotIn("stage:", front("FIX.4"))
        self.assertNotIn("docs/tasks", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)
        self.assertIn("ticket stages written on the records branch: FIX.2", done.stdout)

    def test_a_branch_made_before_the_cutover_carries_its_records_and_lands(self):
        old = git(self.main, "log", "--format=%H", "--grep=seed with records", "origin/main").stdout.strip()
        wt = Path(self.tmp.name, "old")
        git(self.main, "worktree", "add", "-q", "-b", "old", str(wt), old)
        git(wt, "checkout", "-q", "origin/main", "--", "tools", "bake", "tests", "run.sh")
        git(wt, "commit", "-qm", "the tools of its day")
        fix1 = wt / "docs/tasks/backlog/fixes/FIX.1.md"
        fix1.write_text(fix1.read_text() + "a note from the old branch\n")
        write_new_record(wt, "FIX.9", "Filed and fixed on the old branch")
        git(wt, "add", "-f", "docs/tasks")
        self.commit(wt, "old work\n\nChangelog: Old work (FIX.9)\nFixes: FIX.9", old_dot_txt="x")
        done = self.land(wt, "--gate")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 0, said)
        self.assertIn("record paths carried", said)
        self.assertIn("a note from the old branch", self.ledger("docs/tasks/backlog/fixes/FIX.1.md"))
        self.assertIn('stage: "live"', self.ledger("docs/tasks/backlog/fixes/FIX.9.md"))
        self.assertNotIn("docs/tasks", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)
        self.assertEqual(git(self.scratch.origin, "show", "main:old.txt").stdout, "x")

    def test_a_branch_made_before_the_cutover_naming_an_unknown_ticket_is_refused(self):
        old = git(self.main, "log", "--format=%H", "--grep=seed with records", "origin/main").stdout.strip()
        wt = Path(self.tmp.name, "old-unknown")
        git(self.main, "worktree", "add", "-q", "-b", "old-unknown", str(wt), old)
        git(wt, "checkout", "-q", "origin/main", "--", "tools", "bake", "tests", "run.sh")
        git(wt, "commit", "-qm", "the tools of its day")
        fix1 = wt / "docs/tasks/backlog/fixes/FIX.1.md"
        fix1.write_text(fix1.read_text() + "a note from the old branch\n")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        self.commit(wt, "old work\n\nChangelog: Old work (FIX.78)\nFixes: FIX.78", old_dot_txt="x")
        done = self.land(wt, "--gate")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 5, said)
        self.assertIn("record paths carried", said)
        self.assertIn("FIX.78", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_a_trailer_naming_an_unknown_ticket_is_refused_before_the_merge(self):
        wt = self.worktree("unknown")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        self.commit(wt, "a fix\n\nChangelog: A fix (FIX.77)\nFixes: FIX.77", fix_dot_txt="x")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("FIX.77", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_a_branch_its_record_hands_over_without_a_trailer_is_refused_until_it_names_the_ticket(self):
        """FIX.1189: PERF.112, PERF.117, PERF.98, PERF.105 and FIX.1166 landed with the id in the subject only and stayed at
        stage gate."""
        self.claim("FIX.5", "handed")
        wt = self.worktree("handed")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        self.commit(wt, "FIX.5: the bridge\n\nChangelog: Bridge (FIX.5)", bridge_dot_txt="x")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("FIX.5", done.stderr)
        self.assertIn("Fixes:", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)
        git(wt, "commit", "-q", "--amend", "-m", "FIX.5: the bridge\n\nChangelog: Bridge (FIX.5)\nFixes: FIX.5")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn('stage: "live"', self.ledger("docs/tasks/backlog/fixes/FIX.5.md"))

    def test_a_root_trailer_names_the_ticket_and_a_landed_one_is_not_asked_again(self):
        self.claim("FIX.6", "rooted")
        self.claim("FIX.7", "rooted", stage="shots")
        wt = self.worktree("rooted")
        self.commit(wt, "the root\n\nChangelog: Root (FIX.6)\nRoot: FIX.6", root_dot_txt="x")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_a_text_landing_from_a_sha_is_refused_for_a_record_naming_its_pushed_branch_or_its_sha(self):
        wt = self.worktree("words")
        self.commit(wt, "FIX.8 words\n\nChangelog: Words (FIX.8)", notes_dot_md="words\n")
        git(wt, "push", "-q", "origin", "words")
        sha = git(wt, "rev-parse", "HEAD").stdout.strip()
        self.claim("FIX.8", "words")
        self.claim("FIX.9", f"elsewhere@{sha[:12]}")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        done = self.land(self.main, f"--sha={sha}", "--name=w1", "--no-tests", DISK_FREE_GB="500")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("FIX.8, FIX.9", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_failed_gate_leaves_no_changelog_commit_and_the_retry_lands(self):
        wt = self.worktree("b")
        self.commit(wt, "feature\n\nChangelog: Feature B (T.2)", feature_dot_txt="x")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        done = self.land(wt, "--gate", STUB_GATE_STATUS="1")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)
        subjects = git(wt, "log", "--format=%s", "origin/main..HEAD").stdout
        self.assertNotIn("CHANGELOG", subjects)
        self.assertEqual(git(wt, "diff", "origin/main", "HEAD", "--", "CHANGELOG.md").stdout, "")
        self.assertEqual(self.land(wt, "--gate").returncode, 0)
        self.assertEqual(self.origin_changelog().count("Feature B (T.2)"), 1)

    def refuse(self, wt):
        slot = wt / "tools/godot_slot.sh"
        slot.write_text(slot.read_text().replace('case "$1" in\n', 'case "$1" in\n  --refusal=*) printf "tests/shared_runner.gd@map\\tit needs 7.5 GB, 5.8 available\\n"; exit 0 ;;\n'))
        self.commit(wt, "slots that said why")

    def test_a_gate_without_a_slot_is_no_failed_test_and_the_retry_lands(self):
        wt = self.worktree("noslot")
        self.commit(wt, "feature\n\nChangelog: Feature N (T.2)", feature_dot_txt="x")
        self.refuse(wt)
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        done = self.land(wt, "--gate", STUB_GATE_STATUS="75")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO SLOT (quick gate", done.stderr)
        self.assertIn("it needs 7.5 GB, 5.8 available", done.stderr)
        self.assertNotIn("tests failed", done.stdout + done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)
        self.assertEqual(self.land(wt, "--gate").returncode, 0)

    def test_a_gate_that_refused_is_5_and_ran_no_test(self):
        wt = self.worktree("refused")
        self.commit(wt, "feature\n\nChangelog: Feature R (T.2)", feature_dot_txt="x")
        done = self.land(wt, "--gate", STUB_GATE_STATUS="5")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertNotIn("tests failed", done.stdout + done.stderr)

    def test_an_unready_worktree_is_5(self):
        wt = self.worktree("unready")
        self.commit(wt, "feature\n\nChangelog: Feature U (T.2)", feature_dot_txt="x",
                    tools__worktree_setup_dot_sh="#!/usr/bin/env bash\necho missing pack\nexit 3\n")
        (wt / "tools/worktree_setup.sh").chmod(0o755)
        self.commit(wt, "executable")
        done = self.land(wt, "--gate", WORKTREE_READY_SKIP="")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("NOT READY", done.stderr)

    def test_an_import_without_a_slot_takes_the_merge_back_and_the_next_run_imports(self):
        wt = self.worktree("import")
        self.commit(wt, "feature\n\nChangelog: Feature I (T.2)", feature_dot_txt="x",
                    run_dot_sh='#!/usr/bin/env bash\necho import >> "$STUB_IMPORTS"\nexit "${STUB_IMPORT:-0}"\n')
        tip = git(wt, "rev-parse", "HEAD").stdout
        other = self.worktree("mover")
        self.commit(other, "an asset", new__thing_dot_png="png")
        git(other, "push", "-q", "origin", "HEAD:main")
        imports, gate = Path(self.tmp.name, "imports"), Path(self.tmp.name, "gate-ran")
        done = self.land(wt, "--gate", STUB_IMPORT="75", STUB_IMPORTS=str(imports), STUB_GATE_MARK=str(gate))
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO SLOT (the import", done.stderr)
        self.assertFalse(gate.exists())
        self.assertEqual(git(wt, "rev-parse", "HEAD").stdout, tip)
        done = self.land(wt, "--gate", STUB_IMPORTS=str(imports))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(imports.read_text().split(), ["import", "import"])

    def test_no_tests_reads_the_gate_record(self):
        wt = self.worktree("c")
        self.commit(wt, "feature", feature_dot_txt="x")
        done = self.land(wt, "--no-tests")
        self.assertEqual(done.returncode, 5)
        self.assertIn("needs a gate record for " + git(wt, "rev-parse", "HEAD").stdout.strip(), done.stderr)
        subprocess.run(["bash", "tools/quick_gate.sh"], cwd=wt, env={**self.env, "STUB_GATE_STATUS": "1"})
        done = self.land(wt, "--no-tests")
        self.assertEqual(done.returncode, 5)
        self.assertIn("not a pass", done.stderr)
        subprocess.run(["bash", "tools/quick_gate.sh"], cwd=wt, env=self.env)
        self.assertEqual(self.land(wt, "--no-tests").returncode, 0)

    def test_landing_reads_and_names_a_shared_red_from_the_gate_record(self):
        wt = self.worktree("shared")
        self.commit(wt, "feature", feature_dot_txt="x")
        results = Path(self.tmp.name) / "results.txt"
        results.write_text("a_smoke 1 1s\n")
        command = [sys.executable, "tools/gate_results.py"]
        subprocess.run([*command, "main-put", str(results), "--sha=origin/main"],
                       cwd=wt, env=self.env, check=True, capture_output=True)
        subprocess.run([*command, "record", str(results), "--status=1", "--checks-failed=0"],
                       cwd=wt, env=self.env, check=True, capture_output=True)
        done = self.land(wt, "--no-tests")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("ACCEPTED shared red: a_smoke", done.stdout)

    def test_a_passing_named_gate_cannot_land(self):
        wt = self.worktree("partial")
        self.commit(wt, "feature", feature_dot_txt="x")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        env = {**self.env, "STUB_GATE_NAMED": "alpha_smoke"}
        subprocess.run(["bash", "tools/quick_gate.sh"], cwd=wt, env=env, check=True)
        for option, expected in (("--no-tests", 5), ("--gate", 1)):
            with self.subTest(option=option):
                done = self.land(wt, option, STUB_GATE_NAMED="alpha_smoke")
                self.assertEqual(done.returncode, expected, done.stdout + done.stderr)
                self.assertIn("the record is not a full gate", done.stdout + done.stderr)
                self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_text_only_diff_needs_no_record_and_a_changelog_edit_is_refused(self):
        wt = self.worktree("d")
        self.commit(wt, "docs", docs__note_dot_md="x")
        self.assertEqual(self.land(wt, "--no-tests").returncode, 0)
        wt = self.worktree("e")
        (wt / "CHANGELOG.md").write_text("# Changelog\n\nintro\n\n## 2026-10-30 — hand\n")
        git(wt, "commit", "-qam", "hand edit")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 5)
        self.assertIn("edits CHANGELOG.md", done.stderr)

    def test_allowlist_and_smoke_conflicts_are_merged(self):
        a, b = self.worktree("f"), self.worktree("g")
        def edit(wt, entry_a, entry_b, line):
            data = json.loads((wt / "tests/architecture_allowlist.json").read_text())
            data["counts"]["k"]["res://a.gd"], data["counts"]["k"]["res://b.gd"] = entry_a, entry_b
            (wt / "tests/architecture_allowlist.json").write_text(json.dumps(data, indent="\t") + "\n")
            (wt / "tests/architecture_smoke.gd").write_text(f"# head\n{line}\n# tail\n")
            git(wt, "commit", "-qam", line)
        edit(a, 4, 5, "# from f")
        edit(b, 3, 2, "# from g")
        self.assertEqual(self.land(a, "--gate").returncode, 0)
        done = self.land(b, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        merged = json.loads(git(self.scratch.origin, "show", "main:tests/architecture_allowlist.json").stdout)["counts"]["k"]
        self.assertEqual(merged, {"res://a.gd": 3, "res://b.gd": 2})
        smoke = git(self.scratch.origin, "show", "main:tests/architecture_smoke.gd").stdout
        self.assertIn("# from f", smoke)
        self.assertIn("# from g", smoke)
        self.assertNotIn("<<<<<<<", smoke)

    def test_a_conflict_outside_tickets_still_stops(self):
        a, b = self.worktree("oa"), self.worktree("ob")
        for wt, word in ((a, "one"), (b, "two")):
            (wt / "shared.txt").write_text(word + "\n")
            git(wt, "add", "-A"); git(wt, "commit", "-qm", word)
        self.assertEqual(self.land(a, "--gate").returncode, 0)
        done = self.land(b, "--gate")
        self.assertEqual(done.returncode, 3, done.stdout + done.stderr)

    def test_fact_registry_rows_added_by_two_branches_are_merged(self):
        """FIX.854: two branches that each add a facts.json row (and so each regenerate the architecture page's table)
        land one after the other with no manual merge; both rows reach main and the page holds both."""
        import facts
        def row(ident):
            return {"id": ident, "sees": "a thing " + ident, "stage": "3", "owner": "bake/shared/paths.py", "state": "open", "ticket": "FIX.1"}
        page = "# Where\n\nprose\n\n" + facts.TABLE_BEGIN + "\nold\n" + facts.TABLE_END + "\n"

        def write(wt, rows):
            data = {"rows": rows, "mirror_phrases": {"pattern": "mirror of", "known": []}, "unchecked_ceiling": 5}
            (wt / facts.REGISTRY).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.MAP_PAGE).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.REGISTRY).write_text(json.dumps(data, indent=1) + "\n")
            (wt / facts.MAP_PAGE).write_text(facts.page_with_table(page, data))
        base = self.worktree("facts-base")
        write(base, [row("a")])
        git(base, "add", "-A"); git(base, "commit", "-qm", "registry")
        self.assertEqual(self.land(base, "--gate").returncode, 0)
        a, b = self.worktree("fa"), self.worktree("fb")
        write(a, [row("a"), row("way")]); git(a, "commit", "-qam", "way row")
        write(b, [row("a"), row("wall")]); git(b, "commit", "-qam", "wall row")
        self.assertEqual(self.land(a, "--gate").returncode, 0)
        done = self.land(b, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("fact registry merged by row", done.stdout + done.stderr)
        landed = json.loads(git(self.scratch.origin, "show", "main:" + facts.REGISTRY).stdout)
        self.assertEqual(sorted(r["id"] for r in landed["rows"]), ["a", "wall", "way"])
        text = git(self.scratch.origin, "show", "main:" + facts.MAP_PAGE).stdout
        self.assertNotIn("<<<<<<<", text)
        self.assertIn("`way`", text)
        self.assertIn("`wall`", text)

    def lists_seed(self):
        base = self.worktree("lists-base")
        for name in ("a", "b", "c", "d"):
            (base / f"src/{name}.gd").parent.mkdir(parents=True, exist_ok=True)
            (base / f"src/{name}.gd").write_text(f"var x = COPY_{name.upper()}\n")
        self.write_registry(base, ["src/a.gd", "src/b.gd"], ["src/c.gd", "src/d.gd"])
        (base / "tests/architecture_smoke.gd").write_text("# tier: fast\n# head\n# tail\n")
        (base / "tests/tiers.txt").write_text("architecture_smoke fast\nbase_smoke fast\n")
        (base / "tests/base_smoke.gd").write_text("# tier: fast\nextends Node\n")
        git(base, "add", "-A"); git(base, "commit", "-qm", "registry and tiers")
        done = self.land(base, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def write_registry(self, wt, first, second):
        import facts
        row = {"id": "grid.copies", "sees": "a copied thing", "stage": "shared", "owner": "tools/facts.py", "state": "open",
               "ticket": "FIX.1", "forbid": [{"pattern": "COPY_[AB]", "known": first}, {"pattern": "COPY_[CD]", "known": second}]}
        data = {"rows": [row], "mirror_phrases": {"pattern": "no such phrase", "known": []}}
        (wt / facts.REGISTRY).parent.mkdir(parents=True, exist_ok=True)
        (wt / facts.MAP_PAGE).parent.mkdir(parents=True, exist_ok=True)
        (wt / facts.REGISTRY).write_text(json.dumps(data, indent=1) + "\n")
        old = (wt / facts.MAP_PAGE).read_text() if (wt / facts.MAP_PAGE).exists() else "# W\n\n" + facts.TABLE_BEGIN + "\n" + facts.TABLE_END + "\n"
        (wt / facts.MAP_PAGE).write_text(facts.page_with_table(old, data))

    def test_a_clean_merge_of_main_that_leaves_the_facts_table_stale_lands_regenerated(self):
        import facts
        self.lists_seed()
        one, two = self.worktree("one"), self.worktree("two")
        self.write_registry(one, ["src/b.gd"], ["src/c.gd", "src/d.gd"]); (one / "src/a.gd").write_text("var x = 1\n")
        git(one, "add", "-A"); git(one, "commit", "-qm", "one drops a copy")
        self.write_registry(two, ["src/a.gd", "src/b.gd"], ["src/d.gd"]); (two / "src/c.gd").write_text("var x = 1\n")
        git(two, "add", "-A"); git(two, "commit", "-qm", "two drops a copy")
        self.assertEqual(self.land(one, "--gate").returncode, 0)
        done = self.land(two, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("resolved by script", done.stdout + done.stderr)
        registry = json.loads(git(self.scratch.origin, "show", "main:" + facts.REGISTRY).stdout)
        page = git(self.scratch.origin, "show", "main:" + facts.MAP_PAGE).stdout
        self.assertIn(facts.table(registry), page)
        self.assertIn("Regenerate the shared lists", git(self.scratch.origin, "log", "--format=%s", "main").stdout)

    def test_a_landing_with_the_lists_in_step_makes_no_regenerate_commit_with_or_without_tests(self):
        self.lists_seed()
        for name, args in (("with-gate", ("--gate",)), ("text-only", ("--no-tests",))):
            wt = self.worktree(name)
            self.commit(wt, "notes", **{f"docs__{name}_dot_md": "n\n"})
            done = self.land(wt, *args)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("Regenerate", git(self.scratch.origin, "log", "--format=%s", "main").stdout)

    def test_an_untracked_smoke_in_the_worktree_is_not_listed_on_main_and_stays_where_it_is(self):
        self.lists_seed()
        wt = self.worktree("untracked")
        self.commit(wt, "notes", docs__n_dot_md="n\n")
        (wt / "tests/scratch_try_smoke.gd").write_text("# tier: fast\nextends Node\n")
        stat = os.stat(wt / "tests/scratch_try_smoke.gd")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("scratch_try", git(self.scratch.origin, "show", "main:tests/tiers.txt").stdout)
        self.assertTrue((wt / "tests/scratch_try_smoke.gd").exists())
        self.assertEqual((stat.st_ino, stat.st_mtime_ns), (os.stat(wt / "tests/scratch_try_smoke.gd").st_ino, os.stat(wt / "tests/scratch_try_smoke.gd").st_mtime_ns))

    def test_a_generator_failure_stops_the_landing_before_the_push(self):
        self.lists_seed()
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        wt = self.worktree("bad")
        self.commit(wt, "a smoke without its header", tests__bad_smoke_dot_gd="extends Node\n")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("regenerating the shared lists failed: tools/tiers.py --write --tracked failed on the merged tree", done.stderr)
        self.assertIn("nothing pushed", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_the_same_fact_row_changed_differently_still_stops(self):
        import facts
        def write(wt, owner):
            data = {"rows": [{"id": "a", "sees": "x", "stage": "3", "owner": owner, "state": "open", "ticket": "FIX.1"}],
                    "mirror_phrases": {"pattern": "no file says this", "known": []}, "unchecked_ceiling": 5}
            (wt / facts.REGISTRY).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.MAP_PAGE).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.REGISTRY).write_text(json.dumps(data, indent=1) + "\n")
            (wt / facts.MAP_PAGE).write_text(facts.page_with_table("# W\n\n" + facts.TABLE_BEGIN + "\n" + facts.TABLE_END + "\n", data))
        base = self.worktree("fc-base")
        write(base, "bake/shared/paths.py"); git(base, "add", "-A"); git(base, "commit", "-qm", "registry")
        self.assertEqual(self.land(base, "--gate").returncode, 0)
        a, b = self.worktree("fc1"), self.worktree("fc2")
        write(a, "bake/__init__.py"); git(a, "commit", "-qam", "one")
        write(b, "tools/land.sh"); git(b, "commit", "-qam", "two")
        self.assertEqual(self.land(a, "--gate").returncode, 0)
        self.assertEqual(self.land(b, "--gate").returncode, 3)

    def test_two_branches_over_the_unchecked_ceiling_together_are_refused(self):
        """FIX.900: each branch adds one row with no drawn_check and passes the ceiling alone; merged, the two are over it.
        tools/facts.py check runs on the merge result, so the second landing stops and nothing of it is pushed."""
        import facts
        def row(ident):
            return {"id": ident, "sees": "a thing " + ident, "stage": "3", "owner": "bake/shared/paths.py", "state": "open", "ticket": "FIX.1"}

        def write(wt, rows):
            data = {"rows": rows, "mirror_phrases": {"pattern": "no file says this", "known": []}, "unchecked_ceiling": 2}
            (wt / facts.REGISTRY).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.MAP_PAGE).parent.mkdir(parents=True, exist_ok=True)
            (wt / facts.REGISTRY).write_text(json.dumps(data, indent=1) + "\n")
            (wt / facts.MAP_PAGE).write_text(facts.page_with_table("# W\n\n" + facts.TABLE_BEGIN + "\n" + facts.TABLE_END + "\n", data))
        base = self.worktree("ceil-base")
        write(base, [row("a")]); git(base, "add", "-A"); git(base, "commit", "-qm", "registry")
        self.assertEqual(self.land(base, "--gate").returncode, 0)
        a, b = self.worktree("ceil-a"), self.worktree("ceil-b")
        write(a, [row("a"), row("way")]); git(a, "commit", "-qam", "way row")
        self.commit(b, "wall row\n\nChangelog: Wall (T.8)", wall_dot_txt="w")
        write(b, [row("a"), row("wall")]); git(b, "commit", "-qam", "wall row")
        self.assertEqual(self.land(a, "--gate").returncode, 0)
        done = self.land(b, "--gate")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("facts.py check refused", done.stderr)
        self.assertNotIn("wall.txt", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)

    def test_two_landings_started_together_take_turns(self):
        a, b = self.worktree("h"), self.worktree("i")
        self.commit(a, "one\n\nChangelog: One (T.3)", one_dot_txt="1")
        self.commit(b, "two\n\nChangelog: Two (T.4)", two_dot_txt="2")
        hold, mark, log2 = (Path(self.tmp.name) / n for n in ("hold", "mark", "second.log"))
        self.addCleanup(lambda: hold.parent.exists() and hold.touch())
        first = subprocess.Popen(["bash", "tools/land.sh", "--session=one", "--gate"], cwd=a,
                                 env={**self.env, "STUB_GATE_HOLD": str(hold), "STUB_GATE_MARK": str(mark)},
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        deadline = time.time() + 60
        while not mark.exists() and time.time() < deadline:
            time.sleep(0.02)
        with log2.open("w") as sink:
            second = subprocess.Popen(["bash", "tools/land.sh", "--session=test", "--gate"], cwd=b, env=self.env,
                                      stdout=sink, stderr=subprocess.STDOUT, text=True)
            while "waiting in the landing queue behind" not in log2.read_text() and time.time() < deadline:
                if second.poll() is not None:
                    break
                time.sleep(0.02)
            hold.touch()
            out1 = first.communicate()[0]
            second.wait(timeout=120)
        out2 = log2.read_text()
        self.assertEqual(first.returncode, 0, out1)
        self.assertEqual(second.returncode, 0, out2)
        self.assertIn("waiting in the landing queue behind", out2)
        text = self.origin_changelog()
        self.assertIn("One (T.3)", text)
        self.assertIn("Two (T.4)", text)


class BesideAPackage(LandBase):
    """R2 of Fable's exits3 review (2026-12-04): while a package is live, only text takes the landing queue. A single gated
    landing held the queue while its tests crawled behind every worktree's gate, and the package's land.sh waited 49 min."""

    def live_package(self):
        mark = Path(self.tmp.name, "package-live")
        mark.touch()
        return mark

    def test_a_gated_landing_is_refused_before_the_queue(self):
        wt = self.worktree("p1")
        self.commit(wt, "code\n\nChangelog: Code (T.20)", code_dot_txt="c")
        done = self.land(wt, "--gate", STUB_PACKAGE=str(self.live_package()))
        self.assertEqual(done.returncode, 2, done.stdout + done.stderr)
        self.assertIn("REFUSED: package stub runs", done.stderr)
        self.assertNotIn("Code (T.20)", self.origin_changelog())
        self.assertFalse((self.main / ".git/landing-queue.owner").exists(), "it never took the queue")

    def test_a_text_landing_goes_on_and_a_gated_one_once_the_package_is_gone(self):
        mark = self.live_package()
        wt = self.worktree("p2")
        self.commit(wt, "text\n\nChangelog: Text (T.21)", notes_dot_md="n")
        done = self.land(wt, "--no-tests", STUB_PACKAGE=str(mark))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        wt = self.worktree("p3")
        self.commit(wt, "own\n\nChangelog: Own (T.22)", own_dot_txt="o")
        mark.unlink()
        done = self.land(wt, "--gate", STUB_PACKAGE=str(mark))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("Own (T.22)", self.origin_changelog())

    def test_after_package_waits_outside_the_queue_then_lands(self):
        wt = self.worktree("p4")
        self.commit(wt, "later\n\nChangelog: Later (T.23)", later_dot_txt="l")
        done = self.land(wt, "--gate", "--after-package=1", STUB_PACKAGE=str(self.live_package()))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("waiting OUTSIDE the landing queue", done.stdout)
        self.assertIn("Later (T.23)", self.origin_changelog())

    def test_after_package_keeps_waiting_when_the_next_package_starts_as_one_ends(self):
        wt = self.worktree("p6")
        self.commit(wt, "next\n\nChangelog: Next (T.25)", next_dot_txt="n")
        mark = Path(self.tmp.name, "package-live")
        mark.write_text("first\nsecond\n")
        done = self.land(wt, "--gate", "--after-package=1", STUB_PACKAGE=str(mark))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("Next (T.25)", self.origin_changelog())

    def _hold_queue_until_waiting(self, wt, *args):
        lock = self.main / ".git/landing-queue.lock"
        mark = Path(self.tmp.name, "package-live")
        locked = Path(self.tmp.name, "queue-locked")
        release = Path(self.tmp.name, "queue-release")
        out_path = Path(self.tmp.name, "land-out.log")
        err_path = Path(self.tmp.name, "land-err.log")
        holder = subprocess.Popen(
            ["flock", str(lock), "sh", "-c", f'touch "{locked}"; while [ -d "{self.tmp.name}" ] && [ ! -e "{release}" ]; do sleep 0.02; done; touch "{mark}"'],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        def stop_holder():
            if release.parent.exists():
                release.touch()
            if holder.poll() is None:
                holder.kill()
            holder.wait()
        self.addCleanup(stop_holder)
        deadline = time.time() + 10
        while not locked.exists() and time.time() < deadline:
            time.sleep(0.02)
        with out_path.open("w") as out_f, err_path.open("w") as err_f:
            proc = subprocess.Popen(["bash", "tools/land.sh", "--session=test", *args], cwd=wt,
                                    stdout=out_f, stderr=err_f, env={**self.env, "STUB_PACKAGE": str(mark)})
            while time.time() < deadline and proc.poll() is None:
                if "waiting in the landing queue" in out_path.read_text():
                    break
                time.sleep(0.02)
            release.touch()
            holder.wait(timeout=10)
            proc.wait(timeout=60)
        return SimpleNamespace(returncode=proc.returncode, stdout=out_path.read_text(), stderr=err_path.read_text())

    def test_after_package_leaves_the_queue_to_a_package_that_started_while_it_waited_there(self):
        wt = self.worktree("p7")
        self.commit(wt, "behind\n\nChangelog: Behind (T.26)", behind_dot_txt="b")
        done = self._hold_queue_until_waiting(wt, "--gate", "--after-package=1")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("waiting OUTSIDE the landing queue", done.stdout)
        self.assertIn("Behind (T.26)", self.origin_changelog())

    def test_a_package_that_started_while_it_waited_in_the_queue_still_wins(self):
        wt = self.worktree("p5")
        self.commit(wt, "queued\n\nChangelog: Queued (T.24)", queued_dot_txt="q")
        done = self._hold_queue_until_waiting(wt, "--gate")
        self.assertEqual(done.returncode, 2, done.stdout + done.stderr)
        self.assertIn("REFUSED", done.stderr)
        self.assertNotIn("Queued (T.24)", self.origin_changelog())


class LandFromSha(LandBase):
    """FIX.789: `land.sh --sha=SHA --name=NAME` from the shared checkout makes its landing worktree only once it is first in
    the queue and the disk floor holds, lands, and removes the worktree (2026-12-01: queued landings each held a 4-7 GB
    worktree while they waited, and the disk filled)."""

    def made(self, name):
        return Path(self.main.parent, f"{self.main.name}-{name}-landing")

    def branch_sha(self):
        wt = self.worktree("s")
        self.commit(wt, "from sha\n\nChangelog: From a sha (T.9)", sha_dot_txt="s")
        return git(wt, "rev-parse", "HEAD").stdout.strip()

    def test_lands_from_the_shared_checkout_and_removes_its_worktree(self):
        sha = self.branch_sha()
        done = self.land(self.main, f"--sha={sha}", "--name=x1", "--gate", DISK_FREE_GB="500")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("From a sha (T.9)", self.origin_changelog())
        self.assertFalse(self.made("x1").exists(), "the landing worktree is removed once landed")

    def test_under_the_disk_floor_no_worktree_is_made(self):
        sha = self.branch_sha()
        done = self.land(self.main, f"--sha={sha}", "--name=x2", "--gate", DISK_FREE_GB="5", DISK_FLOOR_GB="40")
        self.assertEqual(done.returncode, 6, done.stdout + done.stderr)
        self.assertIn("DISK FLOOR", done.stderr)
        self.assertFalse(self.made("x2").exists())

    def test_a_look_aheads_copy_never_keeps_a_landing_under_the_disk_floor(self):
        """Its copy may leave less than the floor free: whatever the options, it is stopped and the floor asked again (BAKE.173)."""
        sha = self.branch_sha()
        for number, (options, ends) in enumerate(((["--no-tests"], 5), (["--gate", "--dry-run"], 0), (["--gate"], 0))):
            with self.subTest(options):
                env, stops = self.look_ahead(self.main, free=5, then=500)
                done = self.land(self.main, f"--sha={sha}", f"--name=y{number}", *options, **env)
                self.assertEqual(done.returncode, ends, done.stdout + done.stderr)
                self.assertNotIn("DISK FLOOR", done.stderr)
                self.assertEqual(stops(), 1)

    def test_the_floor_still_refuses_where_the_look_aheads_copy_was_not_what_filled_the_disk(self):
        env, stops = self.look_ahead(self.main, free=5, then=30)
        done = self.land(self.main, f"--sha={self.branch_sha()}", "--name=y", "--no-tests", **env)
        self.assertEqual(done.returncode, 6, done.stdout + done.stderr)
        self.assertEqual(done.stderr.count("DISK FLOOR: 30 GB free"), 1, done.stderr)
        self.assertNotIn("5 GB free", done.stderr)
        self.assertEqual(stops(), 1)
        self.assertFalse(self.made("y").exists())

    def test_a_floor_that_holds_leaves_the_look_ahead_alone(self):
        env, stops = self.look_ahead(self.main, free=500, then=500)
        done = self.land(self.main, f"--sha={self.branch_sha()}", "--name=y", "--no-tests", **env)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertEqual(stops(), 0)

    def test_no_worktree_while_it_waits_in_the_queue(self):
        sha = self.branch_sha()
        lock = self.main / ".git/landing-queue.lock"
        locked = Path(self.tmp.name, "queue-locked")
        holder = subprocess.Popen(["flock", str(lock), "sh", "-c", f'touch "{locked}"; sleep 20'],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        def stop_holder():
            if holder.poll() is None:
                holder.kill()
            holder.wait()
        self.addCleanup(stop_holder)
        deadline = time.time() + 10
        while not locked.exists() and time.time() < deadline:
            time.sleep(0.02)
        done = self.land(self.main, f"--sha={sha}", "--name=x3", "--gate", "--queue-wait=0", DISK_FREE_GB="500")
        self.assertEqual(done.returncode, 2, done.stdout + done.stderr)
        self.assertIn("no worktree made yet", done.stdout)
        self.assertFalse(self.made("x3").exists(), "nothing made while another landing holds the queue")


DEFER_NEEDS = """import os, sys
held = os.path.join("data", "world", "bake_pending.json")
if "--defer" in sys.argv:
    os.makedirs(os.path.dirname(held), exist_ok=True)
    open(held, "w").write('{"pending": [["census", "code"]]}\\n')
    sys.exit(0)
if "--beyond-pending" in sys.argv:
    sys.exit(0 if os.path.exists(held) else 1)
print("bake data/world: needs a bake (census): census code")
sys.exit(1)
"""


class ADeferredBake(LandBase):
    """--defer-bake (the user, 2026-12-13): a branch that needs a bake lands on a green gate without one and records the need in
    data/world/bake_pending.json; a later landing with only those needs lands without the flag. Stub planner and store check."""

    def land_with(self, *args, pending=False):
        wt = self.worktree("defer-%d" % len(args))
        files = {"bake__needs_dot_py": DEFER_NEEDS, "tools__store_check_dot_py": "import sys\nsys.exit(1)\n", "change_dot_txt": "c"}
        if pending:
            files["data__world__bake_pending_dot_json"] = '{"pending": [["census", "code"]]}\n'
        self.commit(wt, "a change\n\nChangelog: Change (T.7)", **files)
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        done = self.land(wt, "--gate", *args, DISK_FREE_GB="500", STUB_GATE_MARK=str(Path(self.tmp.name, "gate-ran")))
        return done, git(self.scratch.origin, "rev-parse", "main").stdout != before

    def test_a_needed_bake_without_the_flag_stops(self):
        done, moved = self.land_with()
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertFalse(moved)

    def test_defer_bake_lands_and_records_the_need(self):
        done, moved = self.land_with("--defer-bake")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertTrue(moved)
        self.assertIn("census", git(self.scratch.origin, "show", "main:data/world/bake_pending.json").stdout)

    def test_a_recorded_need_lands_without_the_flag(self):
        done, moved = self.land_with(pending=True)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("no bake now", done.stdout + done.stderr)
        self.assertTrue(moved)


class AWorldFreshButNotOneVerifiedBake(LandBase):
    """bake/needs.py says fresh, tools/store_check.py world-pending says the world is not one bake (3) or no release verify stamped
    it (4): both need a bake, never a fresh landing. 0 (verified, unpublished) is publish_pending's. Stub planner, store check and
    release."""

    def land_with(self, pending, *args, foreign=False, disk=None, release_exit=1, **extra):
        wt = self.worktree("world-%d" % pending)
        copy_lineage_checker(wt)
        map_folder = write_lineage_fixture(wt, foreign=foreign)
        release = wt / "bake/release.sh"
        release.parent.mkdir(exist_ok=True)
        release.write_text("#!/usr/bin/env bash\necho \"stub release $*\"\nexit %d\n" % release_exit)
        release.chmod(0o755)
        env, self.stops = self.look_ahead(wt, *disk) if disk else ({"DISK_FREE_GB": "500"}, None)
        self.commit(wt, "a change\n\nChangelog: Change (T.6)", bake__needs_dot_py="import sys\nsys.exit(0)\n",
                    tools__store_check_dot_py="import sys\nprint('world says %d')\nsys.exit(%d)\n" % (pending, pending),
                    change_dot_txt="c")
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        gate = Path(self.tmp.name, "gate-ran")
        done = self.land(wt, "--gate", *args, MUME_MAP=str(map_folder), STUB_GATE_MARK=str(gate), **{**env, **extra})
        return done, git(self.scratch.origin, "rev-parse", "main").stdout != before

    def test_not_one_world_needs_a_bake(self):
        done, moved = self.land_with(3)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("needs a bake", done.stderr)
        self.assertIn("world says 3", done.stderr)
        self.assertFalse(moved)

    def test_an_unverified_world_is_baked_with_bake(self):
        done, moved = self.land_with(4, "--bake")
        self.assertIn("stub release --run", done.stdout + done.stderr)
        self.assertIn("world says 4", done.stdout + done.stderr)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertFalse(moved)

    def test_a_dry_run_with_bake_stops_the_look_ahead_only_under_the_disk_floor(self):
        done, moved = self.land_with(4, "--dry-run", "--bake", disk=(5, 500))
        self.assertIn("stub release --run", done.stdout + done.stderr)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(self.stops(), 1)
        self.assertFalse(moved)

    def test_no_bake_starts_under_the_disk_floor_once_the_look_ahead_is_stopped(self):
        done, moved = self.land_with(4, "--dry-run", "--bake", disk=(5, 30))
        self.assertEqual(done.returncode, 6, done.stdout + done.stderr)
        self.assertNotIn("stub release", done.stdout + done.stderr)
        self.assertEqual(self.stops(), 1)
        self.assertFalse(moved)

    def test_a_release_without_a_slot_is_75_and_a_failed_one_1(self):
        done, moved = self.land_with(4, "--bake", release_exit=75)
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO SLOT (the release bake", done.stderr)
        self.assertFalse(moved)

    def test_a_gate_before_the_bake_without_a_slot_bakes_nothing(self):
        done, moved = self.land_with(4, "--bake", STUB_GATE_STATUS="75")
        self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
        self.assertIn("NO SLOT (quick gate before the bake", done.stderr)
        self.assertNotIn("stub release", done.stdout)
        self.assertFalse(moved)

    def test_bake_refuses_a_map_of_another_lineage_before_gate_or_release(self):
        done, moved = self.land_with(4, "--bake", foreign=True)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("the map is of another lineage", done.stderr)
        self.assertNotIn("stub release", done.stdout)
        self.assertFalse(Path(self.tmp.name, "gate-ran").exists())
        self.assertFalse(moved)

    def test_a_kept_bake_is_passed_on_to_the_release(self):
        kept, record = Path(self.tmp.name, "kept"), Path(self.tmp.name, "bake-kept")
        done, moved = self.land_with(4, "--bake", f"--bake-resume={kept}", "--bake-from=6e", f"--bake-record={record}")
        self.assertIn(f"stub release --run --resume={kept} --from=6e --kept-record={record}", done.stdout + done.stderr)
        self.assertFalse(moved)

    PREFLIGHT = ('#!/usr/bin/env bash\necho "stub preflight $*"\n[[ -z "${STUB_OWED_RED:-}" ]] || exit 1\n'
                 'for a in "$@"; do [[ "$a" != --owed=* ]] || rm -f "${a#--owed=}"; done\n')

    def bake_first(self, *args, release_exit=0, **extra):
        kept, self.owed = Path(self.tmp.name, "kept"), Path(self.tmp.name, "owed.txt")
        self.owed.write_text("rehearsal\n")
        preflight = self.main.parent / "world-4/tools/preflight.sh"
        real = self.worktree

        def worktree(name):
            wt = real(name)
            preflight.write_text(self.PREFLIGHT)
            preflight.chmod(0o755)
            return wt
        self.worktree = worktree
        first = git(self.main, "rev-parse", "origin/main").stdout.strip()
        return self.land_with(4, "--bake", f"--bake-resume={kept}", f"--bake-first={first}", f"--owed-preflight={self.owed}", *args,
                              release_exit=release_exit, **extra)

    def test_with_bake_first_no_gate_runs_before_the_kept_bake_goes_on(self):
        done, moved = self.bake_first(release_exit=1)
        self.assertIn("stub release --run", done.stdout + done.stderr)
        self.assertFalse(Path(self.tmp.name, "gate-ran").exists(), done.stdout + done.stderr)
        self.assertTrue(self.owed.exists())
        self.assertFalse(moved)

    def test_with_bake_first_the_whole_gate_and_then_the_owed_checks_run_before_the_push(self):
        done, _ = self.bake_first("--dry-run", STUB_OWED_RED="")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 0, said)
        self.assertTrue(Path(self.tmp.name, "gate-ran").exists(), said)
        records = [json.loads(path.read_text()) for path in self.main.glob(".git/gate-results/*.json")]
        self.assertEqual([record["phase"] for record in records], [""], "one whole gate, no half")
        self.assertIn("stub preflight --owed=", said)
        self.assertFalse(self.owed.exists())

    def test_a_red_gate_after_a_bake_first_pushes_nothing(self):
        done, moved = self.bake_first(STUB_GATE_STATUS="1")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("tests failed", done.stderr)
        self.assertTrue(self.owed.exists())
        self.assertFalse(moved)

    def test_the_checks_override_reaches_the_owed_checks(self):
        done, _ = self.bake_first("--dry-run", "--checks-probe=warn", STUB_OWED_RED="")
        said = done.stdout + done.stderr
        self.assertEqual(done.returncode, 0, said)
        self.assertRegex(said, r"stub preflight --owed=.* --checks-probe=warn")

    def test_a_red_owed_check_pushes_nothing(self):
        done, moved = self.bake_first(STUB_OWED_RED="1")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("the owed preflight checks are red", done.stderr)
        self.assertFalse(moved)

    def test_bake_first_goes_with_a_kept_bake(self):
        done, moved = self.land_with(4, "--bake", "--bake-first=HEAD")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertFalse(moved)

    def test_a_bake_resume_goes_with_bake(self):
        done, moved = self.land_with(4, "--bake-resume=" + str(Path(self.tmp.name, "kept")))
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertFalse(moved)

    def test_a_verified_world_the_store_does_not_record_yet_is_refused(self):
        done, moved = self.land_with(0)
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("publish_pending.sh", done.stderr)
        self.assertFalse(moved)

    def test_a_published_world_lands(self):
        done, moved = self.land_with(1)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertTrue(moved)


class FactsCheckScope(LandBase):
    """The fact registry check costs ~25 s: it runs when the merge result differs from main in docs/contracts/facts.json or in a
    *.py / *.gd under bake/, tools/, src/, not for a text landing. tools/facts.py is a stub here that always refuses."""

    def setUp(self):
        super().setUp()
        other = self.worktree("seed-facts")
        self.commit(other, "a registry", tools__facts_dot_py="import sys\nprint('stub refuses')\nsys.exit(1)\n",
                    docs__contracts__facts_dot_json="{}\n")
        git(other, "push", "-q", "origin", "HEAD:main")

    def test_a_text_landing_does_not_run_the_check(self):
        wt = self.worktree("text")
        self.commit(wt, "a note\n\nChangelog: Note (T.9)", note_dot_txt="n")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_a_tool_script_landing_runs_it(self):
        wt = self.worktree("script")
        self.commit(wt, "a tool\n\nChangelog: Tool (T.10)", tools__one_dot_py="print(1)\n")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("facts.py check refused", done.stderr)


class AReleaseCheck(LandBase):
    """FIX.2439: a landing with a bake or a changed release list runs the release closure check and refuses when it skipped.
    tests/test_release_closure.py is a stub here that skips, passes or fails by STUB_CLOSURE."""

    def setUp(self):
        super().setUp()
        other = self.worktree("seed-closure")
        shutil.copy(ROOT / "tools/release_check.py", other / "tools/release_check.py")
        self.commit(other, "a closure check", tests__test_release_closure_dot_py=(
            "import os\nimport unittest\n\n\nclass Closure(unittest.TestCase):\n    def test_closure(self):\n"
            "        if os.environ.get('STUB_CLOSURE') == 'skip':\n            self.skipTest('no store checkout here')\n"
            "        self.assertEqual(os.environ.get('STUB_CLOSURE'), 'pass')\n"))
        git(other, "push", "-q", "origin", "HEAD:main")

    def release_list_landing(self, closure):
        wt = self.worktree("release-" + closure)
        self.commit(wt, "a list\n\nChangelog: List (T.11)", data__release__models_dot_txt=closure)
        return self.land(wt, "--gate", STUB_CLOSURE=closure)

    def test_a_skipped_check_refuses_a_changed_release_list_and_says_what_to_run(self):
        before = git(self.scratch.origin, "rev-parse", "main").stdout
        done = self.release_list_landing("skip")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("tools/store.sh pull", done.stderr)
        self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_a_skipped_check_refuses_a_carried_bake(self):
        wt = self.worktree("world")
        self.commit(wt, "a world\n\nChangelog: World (T.12)", data__world__manifest_dot_json="{}")
        done = self.land(wt, "--gate", STUB_CLOSURE="skip")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)

    def test_a_failed_check_stops_and_a_passed_one_lands(self):
        failed = self.release_list_landing("fail")
        self.assertEqual(failed.returncode, 1, failed.stdout + failed.stderr)
        passed = self.release_list_landing("pass")
        self.assertEqual(passed.returncode, 0, passed.stdout + passed.stderr)

    def test_another_landing_does_not_need_it(self):
        wt = self.worktree("other")
        self.commit(wt, "other\n\nChangelog: Other (T.13)", other_dot_txt="o", data__world__bake_pending_dot_json="{}")
        done = self.land(wt, "--gate", STUB_CLOSURE="skip")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)


class MainMovedByABakeInput(LandBase):
    """The Codex review (2026-11-28): main moved during the tests by a bake input this branch does not touch; the old fast path merged
    it under the lock and pushed a world the planner had judged on round one's tree. bake/needs.py is a stub here: a need when
    data/input.txt is not what data/world/stamp.txt says it was baked from."""

    def setUp(self):
        super().setUp()
        other = self.worktree("seed-bake")
        (other / "bake").mkdir(exist_ok=True)
        (other / "bake/needs.py").write_text(
            "import sys\nsys.exit(0 if open('data/input.txt').read() == open('data/world/stamp.txt').read() else 1)\n")
        self.commit(other, "a baked world", data__input_dot_txt="a", data__world__stamp_dot_txt="a")
        git(other, "push", "-q", "origin", "HEAD:main")

    def land_while_main_moves(self, own=None, **moved):
        wt = self.worktree("feat")
        self.commit(wt, "one\n\nChangelog: One (T.5)", one_dot_txt="1", **(own or {}))
        mark = Path(self.tmp.name, "gate-started")
        hold = Path(self.tmp.name, "gate-hold")
        first = subprocess.Popen(["bash", "tools/land.sh", "--session=one", "--gate"], cwd=wt,
                                 env={**self.env, "STUB_GATE_HOLD": str(hold), "STUB_GATE_MARK": str(mark)},
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        deadline = time.time() + 30
        while not mark.exists() and time.time() < deadline:
            time.sleep(0.02)
        other = self.worktree("mover")
        self.commit(other, "main moves", **moved)
        git(other, "push", "-q", "origin", "HEAD:main")
        hold.touch()
        out = first.communicate()[0]
        return first.returncode, out

    def test_a_disjoint_bake_input_is_planned_again_and_not_pushed_unbaked(self):
        code, out = self.land_while_main_moves(data__input_dot_txt="b")
        self.assertEqual(code, 5, out)
        self.assertIn("main moved by a bake input", out)
        self.assertIn("needs a bake", out)
        self.assertNotIn("one.txt", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)

    def test_a_bake_input_that_moves_while_the_merged_lists_are_stale_is_still_planned_again(self):
        other = self.worktree("seed-lists")
        self.commit(other, "a smoke header and its list", tests__architecture_smoke_dot_gd="# tier: fast\n# head\n# tail\n",
                    tests__tiers_dot_txt="architecture_smoke fast\n")
        git(other, "push", "-q", "origin", "HEAD:main")
        code, out = self.land_while_main_moves(data__input_dot_txt="b", tests__newer_smoke_dot_gd="# tier: fast\nextends Node\n")
        self.assertEqual(code, 5, out)
        self.assertIn("the lists were stale after the moved main merged", out)
        self.assertIn("main moved by a bake input", out)
        self.assertIn("needs a bake", out)
        self.assertNotIn("one.txt", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)

    def test_a_bake_input_that_moves_together_with_a_file_the_branch_touches_is_planned_again(self):
        other = self.worktree("seed-shared")
        self.commit(other, "a shared file", shared_dot_txt="a\n" + "x\n" * 5 + "z\n")
        git(other, "push", "-q", "origin", "HEAD:main")
        code, out = self.land_while_main_moves(own={"shared_dot_txt": "A\n" + "x\n" * 5 + "z\n"},
                                               data__input_dot_txt="b", shared_dot_txt="a\n" + "x\n" * 5 + "Z\n")
        self.assertEqual(code, 5, out)
        self.assertIn("main moved while the tests ran; merging again", out)
        self.assertIn("needs a bake", out)
        self.assertNotIn("one.txt", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)

    def test_a_text_only_advance_keeps_the_fast_path(self):
        code, out = self.land_while_main_moves(notes_dot_md="text")
        self.assertEqual(code, 0, out)
        self.assertIn("merged under the lock without another test round", out)
        self.assertIn("one.txt", git(self.scratch.origin, "ls-tree", "-r", "--name-only", "main").stdout)


class AParentBoard(unittest.TestCase):
    """FIX.1170: a direct unittest run from a session whose board and identity are set left a `landed` event per scratch
    landing on that board."""

    def test_a_direct_run_leaves_the_callers_board_alone(self):
        with tempfile.TemporaryDirectory() as tmp:
            env, board = parent_board(Path(tmp))
            test = "tests.test_landing.LandShTest.test_landed_tickets_are_staged_on_the_records_branch_and_others_stay"
            done = subprocess.run([sys.executable, "-m", "unittest", test], cwd=ROOT, env=env, capture_output=True,
                                  text=True, timeout=300)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertEqual(board_writes(board), [])


if __name__ == "__main__":
    unittest.main()

    def test_an_explicit_changelog_file_or_text_wins_over_trailers(self):
        wt = self.worktree("h")
        self.commit(wt, "feature\n\nChangelog: From the trailer (T.9)\n  - trailer body", feature_dot_txt="x")
        entry = Path(self.tmp.name, "entry.md")
        entry.write_text(f"## {TODAY} — From the file (T.9)\n\n- file body\n")
        done = self.land(wt, "--gate", f"--changelog-file={entry}")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        text = self.origin_changelog()
        self.assertEqual(text.count("From the file (T.9)"), 1)
        self.assertNotIn("From the trailer", text)
        self.assertEqual(text.count(f"## {TODAY} — "), 2)
        wt = self.worktree("i")
        self.commit(wt, "feature 2\n\nChangelog: Second trailer (T.10)", feature2_dot_txt="x")
        done = self.land(wt, "--gate", "--changelog=Text title\n  - text body")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        text = self.origin_changelog()
        self.assertIn("Text title", text)
        self.assertNotIn("Second trailer", text)
        wt = self.worktree("j")
        self.commit(wt, "feature 3\n\nChangelog: Third trailer (T.11)", feature3_dot_txt="x")
        self.assertEqual(self.land(wt, "--gate").returncode, 0)
        self.assertEqual(self.origin_changelog().count("Third trailer (T.11)"), 1)


@functools.cache
def laid_mmapper():
    folder = tempfile.TemporaryDirectory()
    unittest.addModuleCleanup(folder.cleanup)
    tmp = Path(folder.name)
    first, scratch = laid()
    shutil.copytree(first, tmp, symlinks=True, dirs_exist_ok=True)
    for name in LandBase.REPOINTED:
        (tmp / name).write_text((tmp / name).read_text().replace(first, str(tmp)))
    bare = tmp / "mm.git"
    git(tmp, "init", "-q", "--bare", "-b", "tgt", str(bare))
    dev = tmp / "mmdev"
    git(tmp, "clone", "-q", str(bare), str(dev))
    git(dev, "checkout", "-q", "-b", "tgt")
    sha = {}
    for name, branch in (("c1", "tgt"), ("c2", "feat")):
        if branch == "feat":
            git(dev, "checkout", "-q", "-b", "feat")
        (dev / f"{name}.txt").write_text(name)
        git(dev, "add", "-A"); git(dev, "commit", "-qm", name)
        sha[name] = git(dev, "rev-parse", "HEAD").stdout.strip()
        git(dev, "push", "-q", "origin", branch)
    url = f"file://{bare}"
    git(tmp, "clone", "-q", "-b", "tgt", url, str(tmp / "MMapper"))
    checkout = tmp / "MMapper"
    git(checkout, "remote", "rename", "origin", "machine-local-alias")
    origin_dir = tmp / scratch.origin.relative_to(first)
    for repo, label in ((bare, "mm"), (origin_dir, "origin")):
        hook = repo / "hooks/pre-receive"
        hook.write_text(f'#!/usr/bin/env bash\nwhile read -r _ _ ref; do [ "$ref" = refs/heads/ledger ] && exit 0; done\n'
                        f'[ -z "$PUSH_LOG" ] || echo {label} >> "$PUSH_LOG"\nexit 0\n')
        hook.chmod(0o755)
    return folder.name, scratch, first, sha


@functools.cache
def laid_mmapper_gui():
    folder = tempfile.TemporaryDirectory()
    unittest.addModuleCleanup(folder.cleanup)
    tmp = Path(folder.name)
    src, scratch, first, base_sha = laid_mmapper()
    shutil.copytree(src, tmp, symlinks=True, dirs_exist_ok=True)
    for name in (*LandBase.REPOINTED, "mmdev/.git/config", "MMapper/.git/config"):
        (tmp / name).write_text((tmp / name).read_text().replace(src, str(tmp)))
    dev = tmp / "mmdev"
    checkout = tmp / "MMapper"
    sha = dict(base_sha)
    git(dev, "checkout", "-q", "tgt")
    for path in ("src/mainwindow/w.cpp", "src/display/d.cpp"):
        (dev / path).parent.mkdir(parents=True, exist_ok=True)
        (dev / path).write_text(path)
    git(dev, "add", "-A"); git(dev, "commit", "-qm", "gui"); git(dev, "push", "-q", "origin", "tgt")
    sha["gui"] = git(dev, "rev-parse", "HEAD").stdout.strip()
    git(dev, "checkout", "-q", "-b", "core")
    git(dev, "rm", "-rq", "src/mainwindow", "src/display")
    (dev / "core.txt").write_text("core")
    git(dev, "add", "-A"); git(dev, "commit", "-qm", "core only"); git(dev, "push", "-q", "origin", "core")
    sha["core"] = git(dev, "rev-parse", "HEAD").stdout.strip()
    git(checkout, "pull", "-q", "--ff-only")
    return folder.name, scratch, first, sha


class MMapperForkBase(LandBase):
    """A scratch MMapper: a bare fork with branches tgt and feat, a checkout beside the main checkout whose remote has an
    alias that differs from the URL a record names."""

    MMAPPER_REPOINTED = (*LandBase.REPOINTED, "mmdev/.git/config", "MMapper/.git/config")
    _TEMPLATE_FN = staticmethod(laid_mmapper)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        tmp = Path(self.tmp.name)
        src, scratch, first, sha = self._TEMPLATE_FN()
        shutil.copytree(src, tmp, symlinks=True, dirs_exist_ok=True)
        for name in self.MMAPPER_REPOINTED:
            (tmp / name).write_text((tmp / name).read_text().replace(src, str(tmp)))
        self.scratch = copy.copy(scratch)
        for name in ("tmp", "origin", "seed"):
            setattr(self.scratch, name, tmp / getattr(scratch, name).relative_to(first))
        self.main = tmp / "main"
        self.env = status_store.scratch_env({**ENV, "SCRATCH": str(tmp / "scratch"), "PYTHON_JOBS": "1",
                                             "MUME_GATE_STORAGE": str(tmp / "gate-store")}, tmp)
        self.bare = tmp / "mm.git"
        self.dev = tmp / "mmdev"
        self.sha = dict(sha)
        self.url = f"file://{self.bare}"
        self.checkout = tmp / "MMapper"
        self.pushes = tmp / "pushes.log"
        self.env = {**self.env, "MMAPPER_BRANCH": "tgt", "PUSH_LOG": str(self.pushes)}
        self.log_pushes = lambda: self.pushes.read_text().split() if self.pushes.exists() else []

    def needing(self, name, sha, field="MMapper: {url} {branch} {sha}", branch="tgt"):
        write_new_record(self.scratch.seed, "FIX.5", "Needs the mapper",
                         body="\n" + field.format(url=self.url, branch=branch, sha=sha) + "\n")
        self.scratch.publish("docs/tasks/backlog/fixes/FIX.5.md")
        wt = self.worktree(name)
        self.commit(wt, "the fix\n\nChangelog: Needs the mapper (FIX.5)\nFixes: FIX.5", mapper_dot_txt=name)
        return wt


class LandMMapperTest(MMapperForkBase):
    """AGT.12: land.sh and the MMapper half."""

    def test_a_sha_on_the_target_branch_lands_and_a_missing_one_is_refused_before_any_merge(self):
        wt = self.needing("m1", self.sha["c1"])
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn(f"{self.sha['c1']} is on machine-local-alias/tgt", done.stdout)
        self.assertEqual(self.log_pushes(), ["origin"])
        self.assertEqual(git(self.checkout, "rev-parse", "HEAD").stdout.strip(), self.sha["c1"])
        self.assertIn("no rebuild needed", done.stdout)
        for name, sha, hint in (("m2", self.sha["c2"], "--mmapper=tgt"), ("m3", "0123456789abcdef0123456789abcdef01234567", "")):
            wt = self.needing(name, sha, branch="feat" if name == "m2" else "tgt")
            other = self.worktree("other-" + name)
            self.commit(other, "moves main", moved_dot_txt=name)
            self.assertEqual(self.land(other, "--gate").returncode, 0)
            head = git(wt, "rev-parse", "HEAD").stdout
            before = git(self.scratch.origin, "rev-parse", "main").stdout
            done = self.land(wt, "--gate")
            self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
            self.assertIn(f"which is not on machine-local-alias/tgt", done.stderr)
            if name == "m2":
                self.assertIn("--mmapper=feat", done.stderr)
            self.assertEqual(git(wt, "rev-parse", "HEAD").stdout, head)
            self.assertEqual(git(self.scratch.origin, "rev-parse", "main").stdout, before)
        self.assertEqual(self.log_pushes().count("mm"), 0)

    def test_a_malformed_field_or_an_unknown_remote_is_refused(self):
        wt = self.needing("m4", self.sha["c1"], field="MMapper: origin/foo {sha}")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 5)
        self.assertIn("is not `MMapper: <url> <branch> <sha>`", done.stderr)
        wt = self.needing("m5", self.sha["c1"])
        git(self.checkout, "remote", "set-url", "machine-local-alias", "file:///elsewhere/mm.git")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 5)
        self.assertIn("no remote of", done.stderr)

    def test_the_flag_pushes_mmapper_before_indemma_and_the_checkout_follows(self):
        wt = self.needing("m6", self.sha["c2"], branch="feat")
        done = self.land(wt, "--gate", "--mmapper=feat")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.log_pushes(), ["mm", "origin"])
        self.assertEqual(git(self.bare, "rev-parse", "tgt").stdout.strip(), self.sha["c2"])
        self.assertEqual(git(self.checkout, "rev-parse", "HEAD").stdout.strip(), self.sha["c2"])
        self.assertIn("rebuild needed:", done.stdout)

    def test_the_flag_publishes_nothing_when_the_gate_fails_or_the_target_diverged(self):
        wt = self.needing("m7", self.sha["c2"], branch="feat")
        done = self.land(wt, "--gate", "--mmapper=feat", STUB_GATE_STATUS="1")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(git(self.bare, "rev-parse", "tgt").stdout.strip(), self.sha["c1"])
        self.assertEqual(self.log_pushes(), [])
        git(self.dev, "checkout", "-q", "tgt")
        (self.dev / "c3.txt").write_text("c3")
        git(self.dev, "add", "-A"); git(self.dev, "commit", "-qm", "c3"); git(self.dev, "push", "-q", "origin", "tgt")
        done = self.land(wt, "--gate", "--mmapper=feat")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("is not an ancestor of", done.stderr)
        self.assertEqual(self.log_pushes(), [])


class LandMMapperGuiLineTest(MMapperForkBase):
    """FIX.722: the target (the user's mapper) carries the GUI; a branch that drops it (the embedded core's line, like
    exp/core-backend) never reaches the target: not by --mmapper, not by a record, not by the checkout's fast-forward."""

    _TEMPLATE_FN = staticmethod(laid_mmapper_gui)

    def setUp(self):
        super().setUp()
        self.assertEqual(git(self.checkout, "rev-parse", "HEAD").stdout.strip(), self.sha["gui"])

    def test_the_flag_refuses_a_branch_that_drops_the_gui(self):
        wt = self.needing("g1", self.sha["core"], branch="core")
        done = self.land(wt, "--gate", "--mmapper=core")
        self.assertEqual(done.returncode, 5, done.stdout + done.stderr)
        self.assertIn("off the GUI line", done.stderr)
        self.assertEqual(git(self.bare, "rev-parse", "tgt").stdout.strip(), self.sha["gui"])
        self.assertEqual(self.log_pushes(), [])

    def test_a_record_naming_a_core_branch_is_checked_there_and_pushes_nothing(self):
        wt = self.needing("g2", self.sha["core"], branch="core")
        done = self.land(wt, "--gate")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn(f"{self.sha['core']} is on machine-local-alias/core", done.stdout)
        self.assertEqual(self.log_pushes(), ["origin"])
        self.assertEqual(git(self.bare, "rev-parse", "tgt").stdout.strip(), self.sha["gui"])

    def test_the_checkout_never_fast_forwards_onto_a_target_without_the_gui(self):
        git(self.dev, "push", "-q", "origin", "core:tgt")
        wt = self.worktree("g3")
        self.commit(wt, "plain", plain_dot_txt="x")
        done = self.land(wt, "--gate", MMAPPER_REMOTE="machine-local-alias")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("stays at", done.stderr)
        self.assertEqual(git(self.checkout, "rev-parse", "HEAD").stdout.strip(), self.sha["gui"])


def load_tests(loader, standard_tests, pattern):
    return ParallelSuite(
        standard_tests,
        sequential_classes=(MergeAllowlistTest, ChangelogAddTest),
        prepare=lambda: (laid(), laid_mmapper(), laid_mmapper_gui()),
    )


if __name__ == "__main__":
    unittest.main()

