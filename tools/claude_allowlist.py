#!/usr/bin/env python3
"""The Bash allowlist of .claude/settings.json, generated (AGT.7, FEAT.135): every `tools/...`, `tests/run_all.sh` and `run.sh` command in a code
span of AGENTS.md, docs/manual/*.md and .claude/agents/*.md, so the allowlist cannot drift from what the manuals tell an
agent to run (the hand list had `nice -n 19 tests/run_all.sh *` and none of quick_gate, machine.sh, worktree_setup).

  tools/claude_allowlist.py            print the settings.json this would be (JSON, to stdout)
  tools/claude_allowlist.py --diff     print what it would add to and remove from the current .claude/settings.json
  tools/claude_allowlist.py --check    exit 1 when .claude/settings.json differs from it (--diff says how)

It never writes .claude/settings.json: that is permission configuration, and the user applies it (`> .claude/settings.json`).
Scripts that publish or land (DENY) are never allowed here, whatever the manuals say: each use of them is the user's yes.
"""
import argparse
import difflib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ("AGENTS.md", "docs/manual/*.md", ".claude/agents/*.md")
# Not command lines of this repository: allowed as they are.
BASE = [
    "Bash(git -C * log *)", "Bash(git -C * status *)", "Bash(git -C * status)", "Bash(git -C * diff *)",
    "Bash(git -C * show *)", "Bash(git -C * rev-parse *)", "Bash(git -C * merge-base *)", "Bash(git -C * worktree list *)",
    "Bash(git -C * branch --show-current)", "Bash(git merge-base *)", "Bash(claude agents *)", "Bash(claude logs *)",
    "Bash(tools/claim.sh --list)", "Bash(nvidia-smi *)", "Bash(nvidia-smi)", "EnterWorktree", "ExitWorktree",
]
DENY = {"tools/land.sh", "tools/store.sh", "tools/release/build.sh", "tools/remote_gate.sh"}
SPAN = re.compile(r"`([^`\n]+)`")
INTERPRETERS = ("python3", "python", "bash")


def commands(root: Path = ROOT) -> list[str]:
    """The script a code span runs, written as the allowlist's command prefix: `tools/x.sh`, `run.sh`, `python3 tools/x.py`."""
    found = set()
    for pattern in SOURCES:
        for path in sorted(root.glob(pattern)):
            for span in SPAN.findall(path.read_text(encoding="utf-8")):
                words = span.replace("./run.sh", "run.sh").split()
                words = [w for w in words if "=" not in w.split("/")[0] or w.startswith("tools/")]   # VAR=value prefixes
                if words[:1] and words[0] in INTERPRETERS:
                    prefix, words = words[0] + " ", words[1:]
                else:
                    prefix = ""
                if not words:
                    continue
                script = words[0]
                if script == "run.sh" or re.fullmatch(r"tools/[A-Za-z0-9_./-]+\.(sh|py)|tests/run_all\.sh", script):
                    if script not in DENY and (root / script).is_file():
                        found.add(prefix + script)
    return sorted(found)


def allowlist(root: Path = ROOT) -> list[str]:
    return BASE + [f"Bash({command} *)" for command in commands(root)]


def settings(root: Path = ROOT) -> dict:
    return {"permissions": {"allow": allowlist(root)}}


def render(root: Path = ROOT) -> str:
    return json.dumps(settings(root), indent=2) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--diff", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    text = render()
    if not (args.diff or args.check):
        sys.stdout.write(text)
        return 0
    current = (ROOT / ".claude/settings.json")
    old = current.read_text() if current.is_file() else ""
    if old == text:
        print("claude_allowlist: .claude/settings.json equals the generated list")
        return 0
    if args.diff:
        sys.stdout.writelines(difflib.unified_diff(old.splitlines(True), text.splitlines(True), ".claude/settings.json", "generated"))
    else:
        print("claude_allowlist: .claude/settings.json differs from the generated list (tools/claude_allowlist.py --diff)")
    return 1


if __name__ == "__main__":
    sys.exit(main())
