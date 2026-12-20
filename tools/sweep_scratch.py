#!/usr/bin/env python3
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

GATE_RE = re.compile(r"^indemma-gate-(\d+)$")


def live_pids():
    try:
        return {entry for entry in os.listdir("/proc") if entry.isdigit()}
    except OSError:
        return set()


def live_cwds(pids):
    cwds = set()
    for pid in pids:
        try:
            cwds.add(Path(os.readlink(f"/proc/{pid}/cwd")).resolve())
        except OSError:
            pass
    return cwds


def registered_worktrees(repo_root):
    result = subprocess.run(
        ["git", "-C", str(repo_root), "worktree", "list", "--porcelain"],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        return set()
    found = set()
    for line in result.stdout.splitlines():
        if line.startswith("worktree "):
            try:
                found.add(Path(line.split(" ", 1)[1]).resolve())
            except OSError:
                pass
    return found


def owner_alive(owner_file):
    try:
        owner = json.loads(owner_file.read_text(encoding="utf-8"))
        pid = int(owner["pid"])
        start = owner.get("start")
    except (OSError, ValueError, KeyError, TypeError):
        return False
    return start is not None and store_paths._start_time(pid) == start


def path_is_busy(target, pids, cwds, worktrees):
    resolved = target.resolve()
    for cwd in cwds:
        if cwd == resolved or resolved in cwd.parents:
            return True
    for wt in worktrees:
        if wt == resolved or resolved in wt.parents or wt in resolved.parents:
            return True
    for current, dirs, files in os.walk(target, followlinks=False):
        current_path = Path(current)
        if store_paths.OWNER_FILE in files and owner_alive(current_path / store_paths.OWNER_FILE):
            return True
        for dirname in dirs:
            match = GATE_RE.match(dirname)
            if match and match.group(1) in pids:
                return True
    match = GATE_RE.match(target.name)
    if match and match.group(1) in pids:
        return True
    return False


def folder_bytes(path):
    total = 0
    for current, _, files in os.walk(path, followlinks=False):
        for filename in files:
            try:
                total += os.lstat(os.path.join(current, filename)).st_size
            except OSError:
                pass
    return total


def human_bytes(size):
    units = ("B", "KB", "MB", "GB", "TB")
    value = float(size)
    for unit in units:
        if value < 1024.0 or unit == units[-1]:
            return f"{value:.1f} {unit}" if unit != "B" else f"{int(value)} B"
        value /= 1024.0
    return f"{int(size)} B"


def scoped_entries(root):
    entries = []
    if not root.is_dir():
        return entries
    for agent in sorted(root.iterdir()):
        if not agent.is_dir() or agent.is_symlink():
            continue
        sessions = [p for p in sorted(agent.iterdir()) if p.is_dir() and not p.is_symlink()]
        matched_scoped = False
        for session in sessions:
            tickets = [p for p in sorted(session.iterdir()) if p.is_dir() and not p.is_symlink()]
            for ticket in tickets:
                entries.append((agent.name, session.name, ticket.name, ticket))
                matched_scoped = True
        if not matched_scoped:
            entries.append((None, None, None, agent))
    return entries


def find_dead_gates(root, pids, cwds, worktrees):
    found = []
    if not root.is_dir():
        return found
    for current, dirs, _ in os.walk(root, followlinks=False):
        keep = []
        for dirname in sorted(dirs):
            candidate = Path(current) / dirname
            match = GATE_RE.match(dirname)
            if match:
                if match.group(1) not in pids and not path_is_busy(candidate, pids, cwds, worktrees):
                    found.append(candidate)
            else:
                keep.append(dirname)
        dirs[:] = keep
    return found


def prune_empty_parents(path, stop_at):
    current = path.parent
    while current != stop_at and stop_at in current.parents:
        try:
            current.rmdir()
        except OSError:
            break
        current = current.parent


def sweep(root, agent=None, session=None, ticket=None, dead_gates=False, apply=False, repo_root=None):
    pids = live_pids()
    cwds = live_cwds(pids)
    worktrees = registered_worktrees(repo_root or store_paths.ROOT)
    targets = []
    skipped = []
    if dead_gates:
        targets.extend(find_dead_gates(root, pids, cwds, worktrees))
    if agent or session or ticket:
        for a_name, s_name, t_name, path in scoped_entries(root):
            if a_name is None:
                continue
            if agent and a_name != agent:
                continue
            if session and s_name != session:
                continue
            if ticket and t_name != ticket:
                continue
            if path_is_busy(path, pids, cwds, worktrees):
                skipped.append(path)
            else:
                targets.append(path)
    unique = []
    seen = set()
    for target in targets:
        if target not in seen and target.exists():
            seen.add(target)
            unique.append(target)
    reclaimed = 0
    for target in unique:
        reclaimed += folder_bytes(target)
        if apply:
            shutil.rmtree(target)
            prune_empty_parents(target, root)
    return unique, skipped, reclaimed


def main(argv=None):
    parser = argparse.ArgumentParser(description="List or sweep storage/tmp/<agent>/<session>/<ticket> scratch folders.")
    parser.add_argument("--root", type=Path, default=None)
    sub = parser.add_subparsers(dest="command")
    sub.add_parser("list")
    sw = sub.add_parser("sweep")
    sw.add_argument("--agent", default="")
    sw.add_argument("--session", default="")
    sw.add_argument("--ticket", default="")
    sw.add_argument("--dead-gates", action="store_true")
    sw.add_argument("--apply", action="store_true")
    args = parser.parse_args(argv)
    root = (args.root or Path(store_paths.scratch_root())).resolve()
    cmd = args.command or "list"
    if cmd == "list":
        pids = live_pids()
        cwds = live_cwds(pids)
        worktrees = registered_worktrees(store_paths.ROOT)
        rows = scoped_entries(root)
        if not rows:
            print(f"{root}: empty")
            return 0
        for a_name, s_name, t_name, path in rows:
            label = f"{a_name}/{s_name}/{t_name}" if a_name else f"(legacy) {path.name}"
            state = "busy" if path_is_busy(path, pids, cwds, worktrees) else "idle"
            print(f"{human_bytes(folder_bytes(path)):>10}  {state:<4}  {label}")
        return 0
    if not (args.agent or args.session or args.ticket or args.dead_gates):
        print("sweep_scratch.py: pass --dead-gates and/or --agent/--session/--ticket", file=sys.stderr)
        return 2
    targets, skipped, reclaimed = sweep(
        root,
        agent=args.agent or None,
        session=args.session or None,
        ticket=args.ticket or None,
        dead_gates=args.dead_gates,
        apply=args.apply,
    )
    verb = "Removed" if args.apply else "Would remove"
    for path in targets:
        print(f"{verb}: {path}")
    for path in skipped:
        print(f"Skipped (busy): {path}")
    print(f"{verb} {len(targets)} folder(s) ({human_bytes(reclaimed)}), skipped {len(skipped)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
