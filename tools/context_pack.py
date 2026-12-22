#!/usr/bin/env python3
"""The first prompt of a typed worker (ADR 0412): the worker card, the ticket brief and the tests that cover the
files involved, so the worker spends no turns finding them.

    tools/context_pack.py TYPE ID [--files=a,b,...] [--task=TEXT]

TYPE is one of the agent types in docs/agents/types (fixer, reviewer, reader, map-editor; tools/agent_types.py). Files come from --files, else
from the repository paths the ticket names. `tools/status_providers.py start PROVIDER TYPE ID` starts the worker as that type with this output as its prompt.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import agent_types
import session_brief
import status_store
import task_index

CARD = ROOT / "docs/agents/worker-card.md"
PATH = re.compile(r"(?<![\w/.-])((?:bake|src|tools|tests|data|docs|native|scenes|shaders)/[\w./-]+\.\w+)")


def types() -> list[str]:
    return [agent.kind for agent in agent_types.types()]


def ticket_file(ident: str) -> Path | None:
    found = sorted((ROOT / "docs/tasks").glob(f"**/{ident}.md"))
    if found:
        return found[0]
    row = task_index.by_id(task_index.load(ROOT)).get(ident)
    return ROOT / row["path"] if row else None


def named_files(ident: str) -> list[str]:
    record = ticket_file(ident)
    if not record:
        return []
    seen = []
    for path in PATH.findall(record.read_text(encoding="utf-8")):
        if (ROOT / path).is_file() and path not in seen and not path.startswith("docs/tasks/"):
            seen.append(path)
    return seen[:8]


def covering(files: list[str]) -> list[str]:
    if not files:
        return []
    done = subprocess.run([sys.executable, str(ROOT / "tools/gate_lists.py"), "--mode=quick", "--kind=python", f"--files={','.join(files)}"],
                          capture_output=True, text=True, cwd=ROOT, timeout=120)
    return [line for line in done.stdout.splitlines() if line.strip()][:12]


def worker(kind: str, ident: str) -> agent_types.AgentType:
    record = ticket_file(ident)
    row = task_index.front_of(record.read_text(encoding="utf-8")) if record else {}
    return agent_types.named(kind, row.get("worker_size", "small"))


def pack(kind: str, ident: str, files: list[str], task: str, *, agent=None) -> str:
    agent = agent or worker(kind, ident)
    lines = [f"Worker type: {agent.name}. Ticket: {ident}. Size: {agent.size} ({agent.compact} tokens).", ""]
    if task:
        lines += ["Task:", task, ""]
    lines += [CARD.read_text(encoding="utf-8").strip(), "", "## Ticket brief", ""]
    lines += session_brief.brief(ROOT, ident, "", status_store.read_events())
    record = ticket_file(ident)
    if record:
        lines += ["", f"Full record: {record.relative_to(ROOT)} (read only the sections you need)"]
    if files:
        lines += ["", "## Files named in the ticket or the request", *files]
        tests = covering(files)
        lines += ["", "## Python tests that cover them", *(tests or ["none found: pick with tools/pick_tests.py --covers=FILE"])]
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("kind")
    parser.add_argument("ident")
    parser.add_argument("--files", default="")
    parser.add_argument("--task", default="")
    args = parser.parse_args()
    if args.kind not in types():
        print(f"context_pack: unknown type {args.kind!r}; types: {', '.join(types())}", file=sys.stderr)
        return 2
    import records  # noqa: PLC0415
    records.fresh(ROOT)
    files = [f for f in args.files.split(",") if f] or named_files(args.ident)
    sys.stdout.write(pack(args.kind, args.ident, files, args.task))
    return 0


if __name__ == "__main__":
    sys.exit(main())
