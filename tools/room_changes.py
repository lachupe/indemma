#!/usr/bin/env python3
"""Whether a landing changed the rooms of the tickets it fixes (FIX.791 step 5: a pass needs its room changed).

    python3 tools/room_changes.py plan --base=REV --out=PLAN.json BRANCH [BRANCH ...]   # prints the rooms, comma-joined
    python3 tools/room_changes.py judge --plan=PLAN.json --before=B.json --after=A.json [--head=HEAD]
    python3 tools/room_changes.py sides --print=PRINT.json [--bin=data/world/side_pieces.bin]   # adds the baked sides
    python3 tools/room_changes.py show ID

tools/land_package.sh runs it around a package: `plan` reads the `Fixes:` trailers of each branch's own commits
(REV..origin/BRANCH) and each named ticket's rooms (verify_tickets.ticket_brief: the request's room, the rooms its title
and words name), on main as it stands before the merges; tools/room_fingerprint.gd --rooms prints them on main's world
(B) and, after the landing, on the new one (A); `judge` writes <storage>/room-changes/<ID>.json per ticket:
{"landed": SHA, "changed": true|false, "rooms": {"8467": true, ...}} (a room is changed when its print differs, or it is
in one print and not the other), for the tickets the landed commits' trailers name (plan's base..HEAD): a branch the
package dropped judges nothing. tools/verify_tickets.py capture shows it to the verifier; apply refuses a pass on a
ticket whose rooms did not change ("unchanged room: cannot pass"). A ticket with no room, or none printed, gets no file:
its pass is the pictures' alone. On 2026-12-01, 32 tickets reached the user as fixed whose rooms nothing had touched.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import land_stages  # noqa: E402


def git(root: Path, *args: str, check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=check)


def changes_dir() -> Path:
    sys.path.insert(0, str(ROOT))
    from bake import paths  # noqa: PLC0415
    return Path(paths.storage()) / "room-changes"


def plan(root: Path, base: str, branches: list[str]) -> dict[str, list[str]]:
    """ticket id -> its rooms, for every ticket a branch's own `Fixes:` trailers name (records read on `base`, else on the
    branch that adds them)."""
    import task_index  # noqa: PLC0415
    import verify_tickets  # noqa: PLC0415
    rows = {row["id"]: row for row in task_index.load(root)}
    out: dict[str, list[str]] = {}
    for branch in branches:
        for ident in land_stages.fixes(root, base, f"origin/{branch}"):
            if ident in out:
                continue
            row = rows.get(ident)
            if row is None:
                continue
            text = git(root, "show", f"{base}:{row['path']}", check=False).stdout or (root / row["path"]).read_text()
            out[ident] = verify_tickets.ticket_brief(row, text)["rooms"]
    return {ident: rooms for ident, rooms in out.items() if rooms}


# side_pieces.bin's header sections keyed by an edge key: what the bake decided for a side besides its pieces (a hold and its
# reason, a ring, an entrance row, a way over or beside it, an open or inside-only side). Lists of keys say the same by
# membership. Any of them changing is a change of the room's side.
KEYED = ("held", "ring", "entrances", "over_ways", "twin_ways", "open_sides", "bodies", "inside_only", "past_stretch")
LISTED = ("city", "interface", "land", "model_unreached", "tower_ways")


def side_lines(head: dict, rec, rooms: set[str]) -> dict[str, list[str]]:
    """{room: [one line per baked side of the room]} from side_pieces.bin's header and records (the bake's one record of
    what stands on a side; FIX.791 step 5b: the room print builds each room alone and never sees it, so a fix that changes
    only a side was judged unchanged, MAPEDIT.1322 on recs2). A line names the edge key, the pieces (count, a hash of mesh,
    role, place and size of each), and every header section that names the key."""
    import hashlib  # noqa: PLC0415
    keys = head["edges"]
    wanted = {}
    for index, key in enumerate(keys):
        for face in key.split("|"):
            room = face.split(":", 1)[0]
            if room in rooms:
                wanted.setdefault(index, set()).add(room)
    pieces: dict[int, list] = {index: [] for index in wanted}
    meshes = head["meshes"]
    if len(rec) and wanted:
        import numpy as np  # noqa: PLC0415
        for i in np.nonzero(np.isin(rec["edge"], np.array(sorted(wanted), dtype=rec["edge"].dtype)))[0]:
            r = rec[int(i)]
            pieces[int(r["edge"])].append((str(meshes[int(r["mesh"])]), int(r["role"]), int(r["x"]), int(r["y"]), int(r["z"]),
                                           int(r["yaw"]), int(r["w"]), int(r["h"])))
    listed = {name: set(head.get(name) or []) for name in LISTED}
    out: dict[str, list[str]] = {}
    for index, owners in sorted(wanted.items()):
        key = keys[index]
        found = sorted(pieces[index])
        digest = hashlib.sha1(json.dumps(found).encode()).hexdigest()[:12]
        said = {name: (head.get(name) or {}).get(key) for name in KEYED if key in (head.get(name) or {})}
        said.update({name: True for name in LISTED if key in listed[name]})
        line = "baked side %s pieces %d %s %s" % (key, len(found), digest, json.dumps(said, sort_keys=True, default=str))
        for room in owners:
            out.setdefault(room, []).append(line)
    return {room: sorted(lines) for room, lines in out.items()}


def add_sides(print_file: Path, side_bin: Path) -> int:
    """Append each printed room's baked side lines (side_lines()) to its print; the rooms given lines."""
    sys.path.insert(0, str(ROOT / "tools"))
    import place_walls_census  # noqa: PLC0415  (read_pieces(): the reader of side_pieces.bin)
    prints = json.loads(print_file.read_text())
    head, rec = place_walls_census.read_pieces(str(side_bin))
    lines = side_lines(head, rec, set(prints))
    for room, extra in lines.items():
        prints[room] = list(prints[room]) + extra
    print_file.write_text(json.dumps(prints, indent=1, sort_keys=True) + "\n")
    return len(lines)


def judge(planned: dict[str, list[str]], before: dict, after: dict, sha: str, out: Path,
          landed: set[str] | None = None) -> dict[str, bool]:
    """Write out/<ID>.json per ticket (of `landed`, when given) whose rooms were printed; ticket -> changed."""
    out.mkdir(parents=True, exist_ok=True)
    result = {}
    for ident, rooms in planned.items():
        if landed is not None and ident not in landed:
            continue
        printed = [room for room in rooms if room in before or room in after]
        if not printed:
            continue
        per_room = {room: before.get(room) != after.get(room) for room in printed}
        result[ident] = any(per_room.values())
        (out / f"{ident}.json").write_text(json.dumps({"landed": sha, "changed": result[ident], "rooms": per_room}) + "\n")
    return result


def changed(ident: str, folder: Path | None = None) -> bool | None:
    """The last landing's word on the ticket's rooms: True, False, or None (no print: the pictures alone decide)."""
    path = (folder or changes_dir()) / f"{ident}.json"
    if not path.is_file():
        return None
    try:
        return bool(json.loads(path.read_text())["changed"])
    except (ValueError, KeyError):
        return None


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    planning = sub.add_parser("plan")
    planning.add_argument("--base", required=True)
    planning.add_argument("--out", type=Path, required=True)
    planning.add_argument("branches", nargs="*")
    judging = sub.add_parser("judge")
    for name in ("plan", "before", "after"):
        judging.add_argument(f"--{name}", type=Path, required=True)
    judging.add_argument("--head", default="HEAD")
    siding = sub.add_parser("sides")
    siding.add_argument("--print", dest="print_file", type=Path, required=True)
    siding.add_argument("--bin", type=Path, default=ROOT / "data/world/side_pieces.bin")
    showing = sub.add_parser("show")
    showing.add_argument("id")
    args = parser.parse_args(argv)
    if args.command == "plan":
        planned = plan(ROOT, args.base, args.branches)
        base = git(ROOT, "rev-parse", args.base).stdout.strip()
        args.out.write_text(json.dumps({"base": base, "tickets": planned}, indent=1) + "\n")
        print(",".join(sorted({room for rooms in planned.values() for room in rooms})))
        return 0
    if args.command == "judge":
        read = [json.loads(p.read_text()) if p.is_file() else {} for p in (args.plan, args.before, args.after)]
        head = git(ROOT, "rev-parse", args.head).stdout.strip()
        landed = set(land_stages.fixes(ROOT, read[0]["base"], head)) if read[0].get("base") else set()
        result = judge(read[0].get("tickets", {}), read[1], read[2], head[:12], changes_dir(), landed)
        for ident, value in sorted(result.items()):
            print(f"{ident}: {'changed' if value else 'UNCHANGED'}")
        return 0
    if args.command == "sides":
        print("baked sides added to %d rooms" % add_sides(args.print_file, args.bin))
        return 0
    value = changed(args.id)
    print({True: "changed", False: "unchanged", None: "no print"}[value])
    return 0


if __name__ == "__main__":
    sys.exit(main())
