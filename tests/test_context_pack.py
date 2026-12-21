"""The typed worker's first prompt (tools/context_pack.py, ADR 0412): every agent type has a pack, an unknown type is
refused, and the pack carries the worker card and the ticket brief.

    python3 -m unittest tests.test_context_pack
"""
# guards: tools/context_pack.py docs/agents/types/* .claude/agents/* docs/agents/worker-card.md
import subprocess
import sys
import unittest

import yaml
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import context_pack  # noqa: E402


class Pack(unittest.TestCase):
    def test_the_types_are_the_agent_files(self):
        self.assertTrue({"fixer", "reviewer", "reader", "map-editor"} <= set(context_pack.types()))

    def test_each_agent_starts_without_the_project_instructions_and_with_a_smaller_compaction_window(self):
        for path in (ROOT / ".claude/agents").glob("indemma-*.md"):
            with self.subTest(path=path.name):
                head = yaml.safe_load(path.read_text(encoding="utf-8").split("---")[1])
                self.assertIs(head["omitClaudeMd"], True)
                suffix = path.stem.rsplit("-", 1)[-1]
                self.assertEqual(head["autoCompactWindow"], {"medium": 250000, "large": 400000}.get(suffix, 120000))
                self.assertTrue(head["tools"])
                self.assertEqual(head["name"], path.stem)

    def test_the_pack_holds_the_card_the_brief_and_the_task(self):
        with mock.patch.object(context_pack.session_brief, "brief", return_value=["BRIEF LINE"]), \
                mock.patch.object(context_pack.status_store, "read_events", return_value=[]):
            text = context_pack.pack("fixer", "FIX.1", [], "do the thing")
        self.assertIn("# Worker card", text)
        self.assertIn("BRIEF LINE", text)
        self.assertIn("do the thing", text)

    def test_board_started_claude_workers_skip_connected_services(self):
        import status_providers
        command, _ = status_providers.alternate_command("claude", "sonnet", "P")
        self.assertIn("--strict-mcp-config", command)
        self.assertIn("--disallowedTools=mcp__*", command)

    def test_an_unknown_type_is_refused(self):
        done = subprocess.run([sys.executable, str(ROOT / "tools/context_pack.py"), "wizard", "FIX.1"],
                              capture_output=True, text=True)
        self.assertEqual(done.returncode, 2)
        self.assertIn("fixer", done.stderr)


if __name__ == "__main__":
    unittest.main()
