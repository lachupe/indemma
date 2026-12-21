import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

from bake.shared import paths as store_paths  # noqa: E402
import status_providers  # noqa: E402
import sweep_scratch  # noqa: E402


AGENT_KEYS = ("INDEMMA_AGENT", "INDEMMA_HARNESS", "INDEMMA_SESSION_NAME", "INDEMMA_SESSION_ID", "INDEMMA_TICKET", "CLAUDECODE",
              "CODEX_THREAD_ID", "CODEX_SANDBOX", "ANTIGRAVITY_CLI_ALIAS", "ANTIGRAVITY_EDITOR_APP_ROOT")


class ScratchLayoutTests(unittest.TestCase):
    def test_each_agent_mark_names_its_folder_and_a_shell_without_one_is_manual(self):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / "machine.conf"
            base = Path(tmp) / "scratch"
            conf.write_text(f"SCRATCH={base}\n", encoding="utf-8")
            plain = {k: v for k, v in os.environ.items() if k not in (*AGENT_KEYS, "SCRATCH", "TMPDIR")}
            plain["MUME_MACHINE_CONF"] = str(conf)
            named = {"INDEMMA_SESSION_NAME": "session one", "INDEMMA_TICKET": "FIX.7"}
            cases = [(named, base / "manual" / "session-one" / "FIX.7")]
            for mark, agent in (("INDEMMA_AGENT", "own"), ("INDEMMA_HARNESS", "own"), ("CLAUDECODE", "claude"), ("CODEX_THREAD_ID", "codex"),
                                ("CODEX_SANDBOX", "codex"), ("ANTIGRAVITY_CLI_ALIAS", "antigravity"), ("ANTIGRAVITY_EDITOR_APP_ROOT", "antigravity")):
                cases.append(({**named, mark: "own"}, base / agent / "session-one" / "FIX.7"))
            for given, want in cases:
                with self.subTest(given=given):
                    out = subprocess.check_output(["bash", "-c", 'source tools/machine.sh && printf "%s\\n%s\\n" "$SCRATCH" "$TMPDIR"'],
                                                  cwd=ROOT, env={**plain, **given}, text=True).splitlines()
                    self.assertEqual(out, [str(want), str(want)])
                    self.assertTrue(want.is_dir())

    def test_without_names_the_session_is_the_worktree_and_the_ticket_the_branch_s(self):
        with tempfile.TemporaryDirectory() as tmp:
            tree = Path(tmp) / "some-tree"
            (tree / "tools" / "lib").mkdir(parents=True)
            for name in ("tools/machine.sh", "tools/lib/machine.sh"):
                shutil.copy2(ROOT / name, tree / name)
            conf = Path(tmp) / "machine.conf"
            conf.write_text(f"SCRATCH={tmp}/scratch\n", encoding="utf-8")
            env = {k: v for k, v in os.environ.items() if k not in (*AGENT_KEYS, "SCRATCH", "TMPDIR") and not k.startswith("GIT_")}
            env["MUME_MACHINE_CONF"] = str(conf)
            subprocess.run(["git", "init", "-q", str(tree)], check=True, env=env)
            for branch, ticket in (("fix/42-some-words", "FIX.42"), ("tidy", "tidy")):
                subprocess.run(["git", "-C", str(tree), "symbolic-ref", "HEAD", f"refs/heads/{branch}"], check=True, env=env)
                out = subprocess.check_output(["bash", "-c", 'source tools/machine.sh && printf "%s" "$SCRATCH"'], cwd=tree, env=env, text=True)
                self.assertEqual(out, f"{tmp}/scratch/manual/some-tree/{ticket}")

    def test_machine_sh_scopes_scratch_from_agent_session_ticket(self):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / "machine.conf"
            base = Path(tmp) / "storage" / "tmp"
            conf.write_text(f"SCRATCH={base}\n", encoding="utf-8")
            env = {
                k: v
                for k, v in os.environ.items()
                if k not in ("SCRATCH", "TMPDIR", "INDEMMA_AGENT", "INDEMMA_HARNESS",
                             "INDEMMA_SESSION_NAME", "INDEMMA_SESSION_ID", "INDEMMA_TICKET")
            }
            env.update(
                MUME_MACHINE_CONF=str(conf),
                INDEMMA_HARNESS="codex",
                INDEMMA_SESSION_NAME="worker fix 1214",
                INDEMMA_TICKET="FIX.1214",
            )
            out = subprocess.check_output(
                ["bash", "-c", 'source tools/machine.sh && printf "%s\\n%s\\n" "$SCRATCH" "$TMPDIR"'],
                cwd=ROOT,
                env=env,
                text=True,
            ).splitlines()
            expected = str(base / "codex" / "worker-fix-1214" / "FIX.1214")
            self.assertEqual(out, [expected, expected])
            self.assertTrue(Path(expected).is_dir())

    def test_machine_sh_preserves_explicit_env_scratch(self):
        with tempfile.TemporaryDirectory() as tmp:
            explicit = Path(tmp) / "custom-scratch"
            env = dict(os.environ, SCRATCH=str(explicit), INDEMMA_HARNESS="codex", INDEMMA_TICKET="FIX.999")
            out = subprocess.check_output(
                ["bash", "-c", 'source tools/machine.sh && printf "%s\\n" "$SCRATCH"'],
                cwd=ROOT,
                env=env,
                text=True,
            ).strip()
            self.assertEqual(out, str(explicit))

    def test_worker_environment_sets_ticket_and_drops_inherited_scratch(self):
        env = status_providers.worker_environment(
            "codex",
            "worker-abc",
            "Codex worker FIX.1214",
            {"PATH": "/usr/bin", "SCRATCH": "/old/scratch", "TMPDIR": "/old/tmp"},
            ticket="FIX.1214",
        )
        self.assertEqual(env["INDEMMA_HARNESS"], "codex")
        self.assertEqual(env["INDEMMA_SESSION_ID"], "worker-abc")
        self.assertEqual(env["INDEMMA_TICKET"], "FIX.1214")
        self.assertNotIn("SCRATCH", env)
        self.assertNotIn("TMPDIR", env)

    def test_sweep_scratch_removes_idle_ticket_and_dead_gates_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            idle_ticket = root / "codex" / "sess-1" / "FIX.100"
            idle_ticket.mkdir(parents=True)
            (idle_ticket / "blob.bin").write_bytes(b"123456")

            busy_ticket = root / "codex" / "sess-1" / "FIX.200"
            busy_ticket.mkdir(parents=True)
            (busy_ticket / store_paths.OWNER_FILE).write_text(
                json.dumps({"pid": os.getpid(), "start": store_paths._start_time(os.getpid())}),
                encoding="utf-8",
            )

            dead_gate = root / "claude" / "sess-2" / "FIX.300" / "indemma-gate-99999999"
            dead_gate.mkdir(parents=True)
            (dead_gate / "log.txt").write_text("done", encoding="utf-8")

            live_gate = root / "claude" / "sess-2" / "FIX.300" / f"indemma-gate-{os.getpid()}"
            live_gate.mkdir(parents=True)

            targets, skipped, _ = sweep_scratch.sweep(root, agent="codex", dead_gates=True, apply=False)
            self.assertIn(idle_ticket, targets)
            self.assertIn(dead_gate, targets)
            self.assertIn(busy_ticket, skipped)
            self.assertNotIn(live_gate, targets)
            self.assertTrue(idle_ticket.exists())

            targets, skipped, reclaimed = sweep_scratch.sweep(root, agent="codex", dead_gates=True, apply=True)
            self.assertGreater(reclaimed, 0)
            self.assertFalse(idle_ticket.exists())
            self.assertFalse(dead_gate.exists())
            self.assertTrue(busy_ticket.exists())
            self.assertTrue(live_gate.exists())


if __name__ == "__main__":
    unittest.main()
