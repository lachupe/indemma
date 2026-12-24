"""FIX.1009: every window's way into the game passes the one gate, CommandSink.entry_refusal().

A login window's pass phrase and the account screen's Play can each put a character in the game. Both go through the
command sink's gated sends (send_login() for a window's answer, send_entry() for Play), which refuse while the world is
prepared; the windows only show the words. A pass phrase typed on the command line
(send_typed_login()) comes from the session controller's typed-line path alone. This test forbids naming those sends
anywhere else, and a `play NAME` line sent by a window other than through the gated send. The connection itself waits for
the shaders in SessionController.open_link() (PERF.18), so nothing else under src/ opens the link.

    python3 -m unittest tests.test_entry_gate_contract
"""
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "src")

SINK = "src/runtime/session/command_sink.gd"
CONTROLLER = "src/runtime/app/session_controller.gd"
ALLOWED = {
    "_send_login": {SINK},
    "send_typed_login": {SINK, CONTROLLER},
    "send_login": {SINK, CONTROLLER},
    "send_entry": {SINK, CONTROLLER},
}
LINK_OPEN = re.compile(r"\b(?:link|link_now\(\)|host_link\(\))\.open\(")
PLAY_LINE = re.compile(r'"play "\s*\+')
PLAY_GATED = re.compile(r'"play "\s*\+\s*\w+\s*,\s*enter\s*\)')


def scripts():
    for folder, _dirs, files in os.walk(SRC):
        for name in files:
            if name.endswith(".gd"):
                path = os.path.join(folder, name)
                yield os.path.relpath(path, ROOT).replace(os.sep, "/"), path


def code_lines(path):
    with open(path, encoding="utf-8") as handle:
        for number, line in enumerate(handle, 1):
            stripped = line.strip()
            if stripped.startswith("#"):
                continue
            yield number, line.split(" # ")[0]


class EntryGateContract(unittest.TestCase):
    def test_login_sends_only_through_the_sink(self):
        found = []
        for rel, path in scripts():
            for number, line in code_lines(path):
                for name, allowed in ALLOWED.items():
                    if rel in allowed:
                        continue
                    if re.search(r"(?<![\w])" + re.escape(name) + r"\b", line):
                        found.append("%s:%d %s: %s" % (rel, number, name, line.strip()))
        self.assertEqual(found, [], "a login send outside the command sink's gate (FIX.1009):\n" + "\n".join(found))

    def test_play_goes_through_the_gated_send(self):
        found = []
        for rel, path in scripts():
            for number, line in code_lines(path):
                if PLAY_LINE.search(line) and not PLAY_GATED.search(line):
                    found.append("%s:%d %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "a `play NAME` sent around CommandSink.send_entry() (FIX.1009):\n" + "\n".join(found))

    def test_the_link_opens_only_behind_the_wait(self):
        found = []
        for rel, path in scripts():
            for number, line in code_lines(path):
                if rel != CONTROLLER and LINK_OPEN.search(line):
                    found.append("%s:%d %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "a link opened around SessionController.open_link() (PERF.18):\n" + "\n".join(found))

    def test_the_gated_sends_ask_the_gate(self):
        with open(os.path.join(ROOT, SINK), encoding="utf-8") as handle:
            text = handle.read()
        for name in ("send_entry", "send_login"):
            body = re.search(r"func %s\(.*?\n(?=func |\Z)" % name, text, re.S)
            self.assertIsNotNone(body, name)
            self.assertIn("entry_refusal()", body.group(0), "%s does not ask the entry gate" % name)


if __name__ == "__main__":
    unittest.main()
