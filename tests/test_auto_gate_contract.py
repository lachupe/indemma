"""FIX.714: every command the client sends by itself passes the one gate (SessionGate.auto_wait()).

An automatic command writes its Log line (FIX.213) through CommandSink.note_auto(), and only the two gated ways out call
it: CommandSink.send_auto_by() (send_auto() and every sender that goes another way: an inventory operation, a trade
request) and QuietRead.dispatch() (a quiet read; QuietRead.ask() holds or drops an automatic read while the gate is shut).
So a new automatic path either goes through those or writes no Log line, and a missing Log line is FIX.213's bug.
This test forbids the old ways: `note_auto` named anywhere else, AutoCommands.note() called from elsewhere, and a quiet
command (MMapper.Input.Quiet) sent around QuietRead. The allowance is a ratchet: it only shrinks.

    python3 -m unittest tests.test_auto_gate_contract
"""
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "src")

# Where each name may stand, and why.
ALLOWED = {
    # The definition, and send_auto_by()'s call of it.
    "note_auto": {"src/runtime/session/command_sink.gd",
                  # The wiring: QuietRead's `note` and the account screen's menu lines (out of the game; the gate's
                  # why_not(ASK) is all that applies there, and the screen sends only through the sink).
                  "src/runtime/app/session_controller.gd"},
    "auto_commands.note(": {"src/runtime/session/command_sink.gd"},
    "MMAPPER_INPUT_QUIET": {"src/runtime/session/quiet_read.gd", "src/runtime/session/protocol.gd"},
}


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


class AutoGateContract(unittest.TestCase):
    def test_only_the_gated_ways_write_the_auto_line(self):
        found = []
        for rel, path in scripts():
            for number, line in code_lines(path):
                for name, allowed in ALLOWED.items():
                    if rel in allowed:
                        continue
                    if re.search(re.escape(name) + (r"\b" if name[-1].isalnum() else ""), line):
                        found.append("%s:%d %s: %s" % (rel, number, name, line.strip()))
        self.assertEqual(found, [], "an automatic command outside the one gate (FIX.714):\n" + "\n".join(found))

    def test_the_gated_ways_ask_the_gate(self):
        with open(os.path.join(SRC, "runtime/session/command_sink.gd"), encoding="utf-8") as handle:
            sink = handle.read()
        body = sink.split("func send_auto_by(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("auto_refusal()", body, "send_auto_by() asks the gate before it sends")
        with open(os.path.join(SRC, "runtime/session/quiet_read.gd"), encoding="utf-8") as handle:
            reads = handle.read()
        ask = reads.split("func ask(", 1)[1].split("\nfunc ", 1)[0]
        self.assertIn("gate_open()", ask, "QuietRead.ask() asks the gate for an automatic read")


if __name__ == "__main__":
    unittest.main()
