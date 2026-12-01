"""tools/agent_cost.py on a small fixture transcript (FEAT.94 E): one request counted once however many events carry it, the context
now and at its peak, cache read/write by lifetime, rebuilds after pauses longer than the cache's lifetime, the 250k warning, workers
under their session, the table and --json."""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools"))

import agent_cost  # noqa: E402


def write(root, rel, text):
    path = Path(root) / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")

FIXTURE = os.path.join(HERE, "fixtures", "agent_cost", "proj")


class AgentCost(unittest.TestCase):
    def test_session(self):
        row = agent_cost.summarize(os.path.join(FIXTURE, "s1.jsonl"))
        self.assertEqual(row["label"], "Main fixture session")
        self.assertEqual(row["turns"], 3)
        self.assertEqual(row["cache_read"], 20000)
        self.assertEqual(row["write_1h"], 281000)
        self.assertEqual(row["output"], 170)
        self.assertEqual(row["context"], 260002)
        self.assertEqual(row["peak_context"], 260002)
        self.assertEqual(row["compactions"], 1)
        self.assertEqual(row["rebuilds"], 1)          # the pause of 2.5 h on the 1 h cache
        self.assertTrue(row["warn"])
        self.assertEqual(row["units"], round(10 + 20000 * 0.1 + 281000 * 2 + 170 * 5))

    def test_worker_rebuild_after_pause(self):
        row = agent_cost.summarize(os.path.join(FIXTURE, "s1", "subagents", "agent-abc.jsonl"), kind="worker")
        self.assertEqual(row["turns"], 4)
        self.assertEqual(row["write_5m"], 61600)
        self.assertEqual(row["rebuilds"], 1)          # 12 min on the 5 min cache
        self.assertEqual(row["rebuild_tokens"], 31000)
        self.assertEqual(row["context"], 31104)
        self.assertFalse(row["warn"])

    def test_table_and_json(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            agent_cost.main([FIXTURE])
        text = out.getvalue()
        self.assertIn("WARN Main fixture session", text)
        self.assertIn("  bake-worker (Fix the pits)", text)
        self.assertIn("2 transcripts: 7 turns", text)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            agent_cost.main([FIXTURE, "--json", "--warn-at=300000"])
        rows = json.loads(out.getvalue())["rows"]
        self.assertEqual([r["kind"] for r in rows], ["session", "worker"])
        self.assertFalse(rows[0]["warn"])

    def test_slug_and_since(self):
        self.assertEqual(agent_cost.project_slug("/srv/work/indemma.cde"), "-srv-work-indemma-cde")
        self.assertEqual(agent_cost.parse_since("90m"), 5400)
        self.assertEqual(agent_cost.parse_since("2"), 7200)


def _event(kind, **fields):
    return dict(type=kind, **fields)


def _use(i, name, **tool_input):
    return {"type": "tool_use", "id": "t%d" % i, "name": name, "input": tool_input}


class Reads(unittest.TestCase):
    """--reads on a synthetic transcript: only paths and lengths, no real session text."""

    def build(self, with_edit=True):
        events, n = [], [0]

        def request(blocks, prompt):
            n[0] += 1
            events.append({"type": "assistant", "message": {"id": "m%d" % n[0], "content": blocks,
                                                            "usage": {"input_tokens": 10, "cache_read_input_tokens": prompt, "cache_creation_input_tokens": 0}}})

        def result(i, chars):
            events.append({"type": "user", "message": {"content": [{"type": "tool_result", "tool_use_id": "t%d" % i, "content": "x" * chars}]}})

        request([_use(1, "Read", file_path="/srv/work/indemma/AGENTS.md")], 1000)
        result(1, 4000)                                                        # entry: 1000
        request([_use(2, "Read", file_path="/srv/work/indemma/.claude/worktrees/w/src/big.gd")], 6000)
        result(2, 8000)                                                        # big.gd, 1200 lines: 2000
        request([_use(3, "Read", file_path="/srv/work/indemma/src/big.gd", offset=100)], 9000)
        result(3, 8000)                                                        # again: 2000
        request([_use(4, "Bash", command="grep -rn foo src/")], 12000)
        result(4, 12000)                                                       # search: 3000
        request([_use(5, "Read", file_path="/srv/work/indemma/src/small.gd")], 13000)
        result(5, 400)                                                         # code<300: 100
        request([_use(6, "Bash", command="sed -n 1,50p tools/mid.py")], 14000)
        result(6, 2000)                                                        # code300-999 by shell: 500
        request([_use(7, "Write", file_path="/tmp/scratch.txt")], 15000)      # not a task edit
        result(7, 10)
        if with_edit:
            request([_use(8, "Edit", file_path="/srv/work/indemma/src/small.gd")], 16000)   # the first task edit: step 8
            result(8, 10)
            request([_use(9, "Read", file_path="/srv/work/indemma/src/big.gd")], 20000)
            result(9, 4000)                                                    # after the edit: not in the categories, still a visit
        return events

    def run_reads(self, with_edit=True):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp) / "repo"
            write(repo, "src/big.gd", "x\n" * 1200)
            write(repo, "src/small.gd", "x\n" * 10)
            write(repo, "tools/mid.py", "x\n" * 400)
            path = Path(tmp) / "s.jsonl"
            path.write_text("\n".join(json.dumps(e) for e in self.build(with_edit)) + "\n")
            lines_of = agent_cost.LineCounts(str(repo))
            return agent_cost.reads_of(str(path), lines_of), lines_of

    def test_first_edit_and_categories(self):
        row, _ = self.run_reads()
        self.assertEqual(row["first_edit"], 8)
        self.assertEqual(row["requests"], 8)
        self.assertEqual(row["growth"], (16000 + 10) - (1000 + 10))
        t = row["tokens"]
        self.assertEqual((t["entry"], t["code1000+"], t["search"], t["code<300"], t["code300-999"]), (1000, 4000, 3000, 100, 500))
        self.assertEqual(t["other"], 2)                                      # the scratch write's 10 chars
        self.assertEqual(row["visits"]["src/big.gd"], 3)                     # the worktree path and the checkout path are one file
        self.assertEqual(row["repeats"], 2)
        self.assertEqual(row["repeat_top"][0], ("src/big.gd", 2))

    def test_no_edit(self):
        row, _ = self.run_reads(with_edit=False)
        self.assertIsNone(row["first_edit"])
        self.assertEqual(row["tokens"]["code1000+"], 4000)

    def test_order_ranks_by_tokens(self):
        row, lines_of = self.run_reads()
        order = agent_cost.read_cost_order([row, row], lines_of, min_lines=1000)
        self.assertEqual([e["path"] for e in order], ["src/big.gd"])
        self.assertEqual((order[0]["workers"], order[0]["reads"], order[0]["repeats"], order[0]["tokens"]), (2, 6, 4, 2 * (2000 + 2000 + 1000)))
        self.assertEqual([e["path"] for e in agent_cost.read_cost_order([row], lines_of)], ["src/big.gd", "tools/mid.py", "src/small.gd"])

    def test_empty_project_falls_back_and_exits_zero(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write(root, "-x-mume-other/s.jsonl", json.dumps(self.build()[0]) + "\n")
            (root / "-here").mkdir()
            old, cwd = os.environ.get("CLAUDE_PROJECTS"), os.getcwd()
            os.environ["CLAUDE_PROJECTS"] = str(root)
            try:
                os.chdir(tmp)
                out = io.StringIO()
                with contextlib.redirect_stdout(out):
                    code = agent_cost.main(["--reads", "--since=36500d", "--repo", tmp])
            finally:
                os.chdir(cwd)
                os.environ.pop("CLAUDE_PROJECTS") if old is None else os.environ.__setitem__("CLAUDE_PROJECTS", old)
            self.assertEqual(code, 0)
            self.assertIn("holds no session transcript; reading 1 project folders", out.getvalue())

    def test_summary_is_appended_once(self):
        row, _ = self.run_reads()
        with tempfile.TemporaryDirectory() as tmp:
            row["path"] = str(Path(tmp) / "s.jsonl")
            Path(row["path"]).write_text("")
            self.assertEqual(agent_cost.append_summary([row], tmp)[0], 1)
            self.assertEqual(agent_cost.append_summary([row], tmp)[0], 0)


if __name__ == "__main__":
    unittest.main()
