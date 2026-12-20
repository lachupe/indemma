"""The worker types for every harness (tools/agent_types.py, FEAT.656): each harness file is the generator's output from
docs/agents/types, a hand edit, a missing or a left-over file is found, and the launcher starts each provider as the type.

    python3 -m unittest tests.test_agent_types
"""
# guards: tools/agent_types.py docs/agents/types/* .claude/agents/* .agents/agents/* .codex/agents/* tools/status_providers.py tools/status_worker_run.py tools/status_dispatch.py
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tools")]
import agent_types  # noqa: E402
import status_providers  # noqa: E402


def head(text):
    return yaml.safe_load(text.split("---")[1])


class Generated(unittest.TestCase):
    def test_every_harness_file_is_the_generators_output(self):
        self.assertEqual(agent_types.problems(), [])

    def test_a_hand_edit_a_missing_file_and_a_left_over_file_are_found_and_written_back(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            agent_types.write(root)
            self.assertEqual(agent_types.problems(root), [])
            (root / ".claude/agents/indemma-fixer.md").write_text("edited\n")
            (root / ".codex/agents/indemma-reader.toml").unlink()
            (root / ".agents/agents/indemma-gone.md").write_text("old\n")
            found = "\n".join(agent_types.problems(root))
            self.assertIn(".claude/agents/indemma-fixer.md: differs", found)
            self.assertIn(".codex/agents/indemma-reader.toml: missing", found)
            self.assertIn(".agents/agents/indemma-gone.md: no source", found)
            agent_types.write(root)
            self.assertEqual(agent_types.problems(root), [])
            self.assertFalse((root / ".agents/agents/indemma-gone.md").exists())

    def test_each_form_carries_the_types_limits_and_card(self):
        for agent in (a for size in agent_types.windows() for a in agent_types.types(size)):
            with self.subTest(kind=agent.kind):
                claude = head(agent_types.claude(agent))
                self.assertEqual(claude["name"], agent.name)
                self.assertEqual(claude["autoCompactWindow"], agent.compact)
                self.assertIs(claude["omitClaudeMd"], True)
                agy = head(agent_types.antigravity(agent))
                self.assertEqual((agy["name"], agy["description"]), (agent.name, agent.description))
                self.assertEqual(agy["tools"], agent_types.native(agent.tools, agent_types.AGY_TOOLS))
                codex = tomllib.loads(agent_types.codex(agent))
                self.assertEqual(codex["developer_instructions"], agent.card)
                self.assertEqual(codex["model_auto_compact_token_limit"], agent.compact)
                self.assertEqual(codex["sandbox_mode"], "workspace-write" if agent.writes else "read-only")

    def test_a_source_with_an_unknown_tool_word_or_tier_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            for tools, tier in (("shell, teleport", "standard"), ("shell", "huge")):
                path = Path(tmp) / "odd.md"
                path.write_text(f"---\nstatus: current\nchecked: 2026-12-17\ndescription: d\ntools: {tools}\ntier: {tier}\n---\n\ncard\n")
                with self.subTest(tools=tools, tier=tier), self.assertRaises(ValueError):
                    agent_types.load(path)


class Launcher(unittest.TestCase):
    def test_ticket_size_drives_prompt_and_dispatch(self):
        import context_pack
        import status_worker_run
        from unittest import mock
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(context_pack, "ROOT", Path(tmp)), \
                mock.patch.object(context_pack.session_brief, "brief", return_value=[]), \
                mock.patch.object(context_pack.status_store, "read_events", return_value=[]), \
                mock.patch.object(context_pack, "covering", return_value=[]), \
                mock.patch.object(status_providers.subprocess, "run") as run:
            record = Path(tmp, "docs/tasks/FIX.1.md")
            record.parent.mkdir(parents=True)
            for size, limit in (("small", 120000), ("medium", 250000), ("large", 400000)):
                field = "" if size == "small" else f'worker_size: "{size}"\n'
                record.write_text('---\nid: "FIX.1"\n' + field + '---\n')
                name = "indemma-fixer" + ("" if size == "small" else "-" + size)
                for provider in ("codex", "claude", "antigravity"):
                    status_providers.start(provider, "fixer", "FIX.1", ["tools/x.py"])
                    argv = run.call_args.args[0]
                    prompt = run.call_args.kwargs["input"] or argv[-1]
                    self.assertIn(name, prompt)
                    self.assertIn(str(limit), prompt)
                    if provider == "codex":
                        self.assertIn(f"model_auto_compact_token_limit={limit}", argv)
                    else:
                        self.assertEqual(argv[argv.index("--agent") + 1], name)
                cmd, prompt = status_worker_run.arguments(dict(provider="codex", model="m", worker_size=size), "job")
                self.assertIn(f"model_auto_compact_token_limit={limit}", cmd)
                self.assertIn(size, prompt)
            record.write_text('---\nid: "FIX.1"\nworker_size: "invalid"\n---\n')
            with self.assertRaisesRegex(ValueError, "worker size"):
                context_pack.worker("fixer", "FIX.1")

    def test_claude_and_antigravity_start_as_the_named_type(self):
        for provider in ("claude", "prclaude", "antigravity"):
            with self.subTest(provider=provider):
                argv, _ = status_providers.typed_command(provider, "reader", "m", "P")
                self.assertEqual(argv[argv.index("--agent") + 1], "indemma-reader")

    def test_antigravity_takes_the_prompt_attached_to_print_and_nothing_on_stdin(self):
        argv, stdin = status_providers.typed_command("antigravity", "reader", "m", "PACK")
        self.assertEqual((argv[-1], stdin), ("--print=PACK", None))
        self.assertNotIn("--print", argv)

    def test_codex_takes_the_card_and_limits_as_flags(self):
        agent = agent_types.named("reviewer")
        argv, stdin = status_providers.typed_command("codex", "reviewer", "m", "P")
        self.assertEqual(stdin, "P")
        flags = {}
        for value in (argv[i + 1] for i, word in enumerate(argv) if word == "-c"):
            flags.update(tomllib.loads(value))
        self.assertEqual(flags["developer_instructions"], agent.card)
        self.assertEqual(flags["model_auto_compact_token_limit"], agent.compact)
        self.assertEqual(flags["web_search"], "disabled")
        self.assertEqual(argv[argv.index("--sandbox") + 1], agent_types.sandbox(agent))

    def test_the_start_prompt_is_the_context_pack(self):
        import context_pack
        from unittest import mock
        with mock.patch.object(context_pack, "pack", return_value="PACK\n") as pack, \
                mock.patch.object(status_providers.subprocess, "run") as run:
            run.return_value.returncode = 0
            self.assertEqual(status_providers.start("codex", "fixer", "FIX.1", ["tools/x.py"], "t"), 0)
        pack.assert_called_once_with("fixer", "FIX.1", ["tools/x.py"], "t", agent=agent_types.named("fixer"))
        self.assertEqual(run.call_args.kwargs["input"], "PACK\n")
        self.assertEqual(run.call_args.args[0][:2], ["codex", "exec"])

    def test_antigravity_runs_a_read_only_type_in_plan_mode(self):
        for agent in agent_types.types():
            with self.subTest(agent=agent.name):
                argv, _ = status_providers.typed_command("antigravity", agent.kind, "m", "P")
                mode = argv[argv.index("--mode") + 1]
                self.assertEqual(mode, "accept-edits" if "edit" in agent.tools else "plan")
        self.assertEqual({agent.kind for agent in agent_types.types() if "edit" not in agent.tools}, {"reader", "reviewer"})

    def test_every_antigravity_run_takes_the_prompt_attached_to_print(self):
        for argv, stdin in (status_providers.alternate_command("antigravity", "m", "PACK"),
                            status_providers.alternate_command("antigravity", "m", "PACK", coordinator=True)):
            with self.subTest(argv=argv):
                self.assertEqual((argv[-1], stdin), ("--print=PACK", None))
                self.assertNotIn("--print", argv)

    def test_a_started_worker_is_its_own_session_that_the_controller_wakes(self):
        from unittest import mock
        parent = {"INDEMMA_SESSION_ID": "parent", "CLAUDE_CODE_SESSION_ID": "p", "INDEMMA_COORDINATOR_RUN": "r", "PATH": "/bin"}
        import context_pack
        with mock.patch.dict(status_providers.os.environ, parent, clear=True), \
                mock.patch.object(context_pack, "pack", return_value="PACK\n"), \
                mock.patch.object(status_providers.subprocess, "run") as run:
            run.return_value.returncode = 0
            status_providers.start("claude", "reader", "FIX.1", ["tools/x.py"], "t")
            status_providers.start("claude", "reader", "FIX.1", ["tools/x.py"], "t")
        first, env = (call.kwargs["env"] for call in run.call_args_list)
        self.assertRegex(env["INDEMMA_SESSION_ID"], r"^worker-reader-FIX\.1-[0-9a-f]{8}$")
        self.assertNotEqual(first["INDEMMA_SESSION_ID"], env["INDEMMA_SESSION_ID"])
        self.assertEqual(env["INDEMMA_WAKE"], "adapter")
        self.assertNotIn("CLAUDE_CODE_SESSION_ID", env)
        self.assertNotIn("INDEMMA_COORDINATOR_RUN", env)
        import status_wake
        with mock.patch.dict(status_providers.os.environ, env, clear=True):
            self.assertTrue(status_wake.controller_wakes())

    def test_an_unknown_type_is_refused(self):
        self.assertEqual(status_providers.start("claude", "wizard", "FIX.1"), 2)


if __name__ == "__main__":
    unittest.main()
