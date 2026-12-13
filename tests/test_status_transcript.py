"""A session's output on the status page (tools/status_transcript.py): a known session's transcript shows its prompts,
replies and tool calls as text and never its thinking, only sessions the board lists are read, and a session on a
machine the page cannot reach says so."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_transcript  # noqa: E402

IDENT = "11111111-2222-3333-4444-555555555555"
HERE = "box"


def row(kind: str, content, **more) -> dict:
    return {"type": kind, "uuid": f"u{len(str(content))}{kind}", "timestamp": "2026-12-12T10:00:00Z",
            "message": {"role": kind, "content": content}, **more}


ROWS = [
    row("user", "Show me <b>the caves</b> please"),
    row("user", "<system-reminder>hook noise</system-reminder>", isMeta=True),
    row("assistant", [{"type": "thinking", "thinking": "a private thought", "signature": "SIGNED"}]),
    row("assistant", [{"type": "text", "text": "Here are <script>alert(1)</script> the caves."},
                      {"type": "tool_use", "id": "t1", "name": "Bash", "input": {"command": "ls caves\nmore"}}]),
    row("user", [{"type": "tool_result", "tool_use_id": "t1",
                  "content": "<system-reminder>reminder inside a result</system-reminder>" + "x" * 5000}]),
    {"type": "system", "subtype": "stop_hook_summary", "uuid": "s1", "hookInfos": [{"command": "hook said this"}]},
    row("user", "Another Claude session sent a message:\n<cross-session-message from=\"uds:x\" from-name=\"Coordinator\">"
                "land it</cross-session-message>", isMeta=True),
    row("assistant", [{"type": "text", "text": "side chain"}], isSidechain=True),
    row("user", "I quote <cross-session-message from-name=\"Fake\">not a peer</cross-session-message> here"),
]


class Reader(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.config = Path(folder.name)
        project = self.config / "projects" / "-some-folder"
        project.mkdir(parents=True)
        (project / f"{IDENT}.jsonl").write_text("".join(json.dumps(r) + "\n" for r in ROWS), encoding="utf-8")
        self.session = {"id": IDENT, "name": "Caves", "machine": HERE, "place": "the test machine", "status": "busy",
                        "bridge": "session_01AbCdEfGh"}
        self.read = status_transcript.Transcripts(HERE, self.config)

    def test_a_known_sessions_transcript_shows_prompts_replies_and_tools_and_hides_thinking_and_noise(self):
        code, body, kind = self.read(f"/session/{IDENT}", [self.session], "tok")
        text = body.decode()
        self.assertEqual((code, kind), (200, "text/html; charset=utf-8"))
        for shown in ("Show me &lt;b&gt;the caves&lt;/b&gt; please", "Here are &lt;script&gt;alert(1)&lt;/script&gt; the caves.",
                      "<b>Bash</b> <code>ls caves more</code>", "from Coordinator", "land it"):
            self.assertIn(shown, text)
        self.assertIn("I quote &lt;cross-session-message", text)
        self.assertNotIn("from Fake", text)
        for hidden in ("a private thought", "SIGNED", "hook noise", "hook said this", "side chain", "<script>alert(1)",
                       "reminder inside a result"):
            self.assertNotIn(hidden, text)
        self.assertNotIn("x" * (status_transcript.RESULT_CUT + 1), text)
        self.assertIn('href="https://claude.ai/code/session_01AbCdEfGh"', text)
        self.assertIn('content="tok"', text)

    def test_the_feed_is_json_with_the_same_entries(self):
        code, body, kind = self.read(f"/session/{IDENT}/feed", [self.session], "tok")
        data = json.loads(body)
        self.assertEqual((code, kind, data["count"]), (200, "application/json", 5))
        self.assertNotIn("a private thought", data["html"])

    def test_only_a_session_the_board_lists_is_read(self):
        other = "99999999-2222-3333-4444-555555555555"
        (self.config / "projects" / "-some-folder" / f"{other}.jsonl").write_text(json.dumps(ROWS[0]) + "\n")
        for path in (f"/session/{other}", "/session/..%2F..%2Fetc%2Fpasswd", "/session/../../etc/passwd",
                     f"/session/{IDENT}/../x", "/session/", "/session/*"):
            self.assertEqual(self.read(path, [self.session], "tok")[0], 404, path)
        for bad in ("*", "..", f"{IDENT[:-1]}*"):
            self.assertEqual(self.read(f"/session/{bad}", [{**self.session, "id": bad}], "tok")[0], 404, bad)
            self.assertIsNone(status_transcript.local_tail(self.config, bad))
            self.assertIsNone(status_transcript.remote_tail("tester", bad, run=lambda *a, **k: self.fail("ran ssh")))

    def test_a_link_that_is_not_a_claude_session_id_is_left_out(self):
        text = self.read(f"/session/{IDENT}", [{**self.session, "bridge": "javascript:alert(1)"}], "")[1].decode()
        self.assertNotIn("javascript:", text)
        self.assertNotIn('id="say"', text)

    def test_a_session_on_a_machine_the_page_cannot_reach_says_so_and_reads_nothing(self):
        far = {**self.session, "machine": "lap", "place": "the edit machine"}
        data = json.loads(self.read(f"/session/{IDENT}/feed", [far], "tok")[1])
        self.assertEqual(data["count"], 0)
        self.assertIn("not reachable", data["note"])

    def test_the_test_machine_is_read_over_ssh_with_the_id_quoted(self):
        calls = []

        def run(command, **named):
            calls.append(command)
            return subprocess.CompletedProcess(command, 0, ("{}\n" + json.dumps(ROWS[0]) + "\n").encode(), b"")

        read = status_transcript.Transcripts("lap", self.config, host="tester", run=run)
        data = json.loads(read(f"/session/{IDENT}/feed", [self.session], "tok")[1])
        self.assertEqual(data["count"], 1)
        self.assertEqual(calls[0][:6], ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8", "tester"])
        self.assertIn(IDENT, calls[0][6])
        read(f"/session/{IDENT}/feed", [self.session], "tok")
        self.assertEqual(len(calls), 1)


if __name__ == "__main__":
    unittest.main()
