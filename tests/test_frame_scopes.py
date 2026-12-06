"""Contract: every per-frame callback under src/runtime names its work in the frame log.

FORBIDS the unnamed way: a `_process` / `_physics_process` whose body opens no
`FrameBudget.begin(` scope. Unnamed main-thread time shows up as one lump
("nodes.other") in the long-frame log (PERF.53). No allowlist: every file in
src/runtime but the two in EXEMPT opens one. (src/shared is out of scope: layer rules.)
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# The launcher is its own tiny export (launcher.pck, tests/test_launcher_export.py): FrameBudget would drag its whole
# class chain into it, and the launcher window draws no game frame, so it is the one file left unscoped.
# FrameMarks are the nodes phase's bounds themselves: the first one starts the frame (FrameBudget.mark_nodes_begin() rolls
# it), so a scope round it would open in one frame and close in the next.
EXEMPT = {"src/runtime/launcher/launcher_window.gd", "src/runtime/core/frame_marks.gd"}
HEAD = re.compile(r"^func (_process|_physics_process)\(")


def body_of(lines: list[str], start: int) -> str:
    out = []
    for line in lines[start + 1:]:
        if line.strip() and line[0] not in "\t ":
            break
        out.append(line)
    return "\n".join(out)


class FrameScopes(unittest.TestCase):
    def test_every_frame_callback_opens_a_scope(self) -> None:
        bad = []
        for path in sorted((ROOT / "src" / "runtime").rglob("*.gd")):
            if str(path.relative_to(ROOT)) in EXEMPT:
                continue
            lines = path.read_text(encoding="utf-8").split("\n")
            for i, line in enumerate(lines):
                if not HEAD.match(line):
                    continue
                body = body_of(lines, i)
                # MapWindow's _process opens its scope on its own budget instance (budget.open(WINDOW)), the same attribution.
                if "FrameBudget.begin(" not in body and "budget.open(" not in body:
                    bad.append(f"{path.relative_to(ROOT)}:{i + 1}")
        self.assertEqual(bad, [], "frame callbacks without a FrameBudget.begin scope")


if __name__ == "__main__":
    unittest.main()
