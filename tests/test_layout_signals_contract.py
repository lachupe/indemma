"""A layout signal's handler defers only through LayoutOnce (FIX.818).

Godot runs a deferred call queued by a deferred call in the same flush and frees the message queue only when the flush
ends. A `resized` or `minimum_size_changed` handler that queues its own `call_deferred()` / `set_deferred()` (one push per
emit, no coalescing, no cap) and whose work moves what fired it never lets the frame end: the inventory's doll did that
after a loot (fit_doll(), a one-pixel flip), filled the queue's 32 MB and crashed the game. Such a handler asks a
LayoutOnce (src/runtime/hud/layout_once.gd: once per frame, a lap cap) or calls its work directly. This forbids a raw
deferral in the handler's own lines across src/. Ratchet: none.
"""
from __future__ import annotations

import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
CONNECT = re.compile(r"\b(resized|minimum_size_changed)\.connect\(")
DEFER = re.compile(r"\.call_deferred\(|\bset_deferred\(|\bcall_deferred\(")


def indent(line: str) -> int:
    return len(line) - len(line.lstrip("\t "))


def offenders() -> list[str]:
    out = []
    for path in sorted((ROOT / "src").rglob("*.gd")):
        lines = path.read_text(encoding="utf-8").splitlines()
        for number, line in enumerate(lines):
            if line.lstrip().startswith("#") or not CONNECT.search(line):
                continue
            # The handler: the connect line and the lines indented under it (a lambda's body).
            handler = [line]
            for later in lines[number + 1:]:
                if later.strip() and indent(later) <= indent(line):
                    break
                handler.append(later)
            for offset, part in enumerate(handler):
                if not part.lstrip().startswith("#") and DEFER.search(part):
                    out.append("%s:%d %s" % (path.relative_to(ROOT), number + 1 + offset, part.strip()))
    return out


class LayoutSignalsContract(unittest.TestCase):
    def test_no_raw_deferral_in_layout_handlers(self) -> None:
        found = offenders()
        self.assertEqual(found, [], "a resized / minimum_size_changed handler defers raw; ask a LayoutOnce instead:\n"
                         + "\n".join(found))

    def test_the_pattern_is_caught(self) -> None:
        line = "\tgrows.resized.connect(func() -> void: fit_doll.call_deferred())"
        self.assertTrue(CONNECT.search(line) and DEFER.search(line))


if __name__ == "__main__":
    unittest.main()
