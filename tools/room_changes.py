#!/usr/bin/env python3
"""Whether a landing changed the rooms of the tickets it fixes (FIX.791 step 5: a pass needs its room changed).

    python3 tools/room_changes.py plan --base=REV --out=PLAN.json BRANCH [BRANCH ...]   # prints the rooms, comma-joined
    python3 tools/room_changes.py judge --plan=PLAN.json --before=B.json --after=A.json [--head=HEAD]
    python3 tools/room_changes.py sides --print=PRINT.json [--bin=data/world/side_pieces.bin]   # adds the baked sides
    python3 tools/room_changes.py show ID
    python3 tools/room_changes.py report --package=NAME            # per root ticket: tied edits changed/pictured/passed/failed
    python3 tools/room_changes.py trial NAME --world=OUT BRANCH...  # a trial bake's prints, kept by ticket (Godot)
    python3 tools/room_changes.py backfill PACKAGE... [--roots=ID,..] [--print [--fetch]] [--apply]   # tools/feed_backfill.py

THE TIED FEED (the verification feed, slice 1; the review of 2026-12-03, 3.A and 3.G). `plan` also lists every active
ticket tied to the roots the branches name (tools/land_stages.py roots(): a `Root:` trailer, else the record whose
`branch:` names the branch, and the `Fixes:` tickets) by a "Covered by ROOT" line or `covered_by:` (land_stages.tied()),
with its rooms, under "tied". `judge --feed=FILE` judges them as well (only a root whose branch landed) and writes FILE:
{"head", "package", "fixes": {ID: {...}}, "tied": {ID: {"root", "changed", "prints"}}}; tools/land_package.sh hands it
to `land_stages.py feed`, which stages the changed tied ones (shots, `landed:`) and lists the rest, and sends the
landing's own `Fixes:` tickets whose rooms printed unchanged back to the pool (hold_unchanged()), and to `report`.
A trial (tools/preview_bake.sh's OUT) keeps its prints by ticket in <storage>/room-changes/trial/ID.json; a verdict on
the trial's pictures (verify_tickets.py apply --trial=NAME) stands after the landing when the landed print equals the
trial's (apply_standing_trials(), called by `land_stages.py feed`).

tools/land_package.sh runs it around a package: `plan` reads the `Fixes:` trailers of each branch's own commits
(REV..origin/BRANCH) and each named ticket's rooms (verify_tickets.ticket_brief: the request's room, the rooms its title
and words name), on main as it stands before the merges; tools/room_fingerprint.gd --rooms prints them on main's world
(B) and, after the landing, on the new one (A); `judge` writes <storage>/room-changes/<ID>.json per ticket:
{"landed": SHA, "changed": true|false, "rooms": {"8467": true, ...}} (a room is changed when its print differs, or it is
in one print and not the other), for the tickets the landed commits' trailers name (plan's base..HEAD): a branch the
package dropped judges nothing. tools/verify_tickets.py capture shows it to the verifier; apply refuses a pass on a
ticket whose rooms did not change ("unchanged room: cannot pass"). Unchanged counts only against work the bake can show:
a landing without a new bake, or a ticket whose branch changed nothing the bake reads (windows, log, light, shaders), gets
no word (land_stages.not_baked(), FIX.1571); nor does one whose work changed a model, a picture or a landmark, or whose cure the base
already holds (land_stages.unjudged(), FIX.2214). A ticket with no room, or none printed, gets no file:
its pass is the pictures' alone. On 2026-12-01, 32 tickets reached the user as fixed whose rooms nothing had touched.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import land_stages  # noqa: E402


def git(root: Path, *args: str, check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=check)


def changes_dir() -> Path:
    from bake.shared import paths  # noqa: PLC0415
    return Path(paths.storage()) / "room-changes"


def plan(root: Path, base: str, branches: list[str]) -> dict[str, list[str]]:
    """ticket id -> its rooms, for every ticket a branch's own `Fixes:` trailers name (records read on `base`, else on the
    branch that adds them)."""
    import task_index  # noqa: PLC0415
    import verify_tickets  # noqa: PLC0415
    rows = task_index.by_id(task_index.load(root))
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


def plan_tied(root: Path, base: str, branches: list[str]) -> dict[str, dict]:
    """ticket id -> {"root", "branch", "tip", "rooms"} for every active ticket tied to a root a branch names (records read
    as the checkout holds them: the tied set is today's)."""
    import task_index  # noqa: PLC0415
    import verify_tickets  # noqa: PLC0415
    rows = task_index.load(root)
    by_id = {row["id"]: row for row in rows}
    out: dict[str, dict] = {}
    for branch in branches:
        ref = f"origin/{branch}"
        tip = git(root, "rev-parse", ref, check=False).stdout.strip()
        if not tip:
            continue
        for ident, root_id in land_stages.tied(root, rows, land_stages.roots(root, base, ref, branch, rows)).items():
            if ident in out:
                continue
            rooms = verify_tickets.ticket_brief(by_id[ident], (root / by_id[ident]["path"]).read_text())["rooms"]
            if rooms:
                out[ident] = {"root": root_id, "branch": branch, "tip": tip, "rooms": rooms}
    return out


def all_rooms(doc: dict) -> list[str]:
    """Every room a plan file prints: its Fixes: tickets' and its tied tickets'."""
    rooms = {r for rs in doc.get("tickets", {}).values() for r in rs}
    rooms |= {r for entry in doc.get("tied", {}).values() for r in entry["rooms"]}
    return sorted(rooms)


FORMAT_KEY = "_format"


def comparable(before: dict, after: dict) -> bool:
    """Whether two print documents were made by the same print format (tools/room_fingerprint.gd writes FORMAT_KEY: a
    widening of what a room's print covers changes it). Prints of two formats say nothing about a change: no word."""
    return before.get(FORMAT_KEY) == after.get(FORMAT_KEY)


def forget(out: Path, idents) -> None:
    """Remove the stored word of each ticket: a landing that cannot judge a ticket leaves no older word standing for
    changed(), capture and apply to read."""
    for ident in idents:
        (out / f"{ident}.json").unlink(missing_ok=True)


def digest(lines) -> str:
    """A room's print in a few characters (a trial's and a landing's prints are compared by it)."""
    import hashlib  # noqa: PLC0415
    return hashlib.sha1(json.dumps(lines, sort_keys=True).encode()).hexdigest()[:16]


def no_word(ident: str, per_room: dict[str, bool], out: Path, unjudged) -> bool:
    """True where the ticket's rooms are unchanged and `unjudged(ID)` says why that counts for nothing (land_stages.unjudged())."""
    reason = unjudged(ident) if unjudged and not any(per_room.values()) else ""
    if reason:
        forget(out, [ident])
        print(f"{ident}: unchanged, no word: {reason}")
    return bool(reason)


def judge_tied(tied: dict[str, dict], before: dict, after: dict, sha: str, out: Path, package: str = "",
               landed_tips: set[str] | None = None, unjudged=None) -> dict[str, dict]:
    """The tied tickets whose root's branch landed (its tip in `landed_tips`, when given) and whose rooms were printed:
    id -> {"root", "changed", "rooms", "prints"}; each also written to out/<ID>.json (what capture and apply read)."""
    out.mkdir(parents=True, exist_ok=True)
    result = {}
    if not comparable(before, after):
        forget(out, [ident for ident, entry in tied.items() if landed_tips is None or entry.get("tip") in landed_tips])
        return result
    for ident, entry in tied.items():
        if landed_tips is not None and entry.get("tip") not in landed_tips:
            continue
        printed = [room for room in entry["rooms"] if room in before or room in after]
        if not printed:
            continue
        per_room = {room: before.get(room) != after.get(room) for room in printed}
        if no_word(ident, per_room, out, unjudged):
            continue
        doc = {"landed": sha, "changed": any(per_room.values()), "rooms": per_room, "root": entry["root"],
               "tip": entry.get("tip"), "package": package, "prints": {room: digest(after.get(room)) for room in printed}}
        (out / f"{ident}.json").write_text(json.dumps(doc) + "\n")
        result[ident] = doc
    return result


def note_verdict(ident: str, verdict: str, day: str, folder: Path | None = None) -> None:
    """A verifier's verdict (pass, fail, retake) beside the landing's word on the ticket's rooms: what `report` counts."""
    path = (folder or changes_dir()) / f"{ident}.json"
    if not path.is_file():
        return
    try:
        doc = json.loads(path.read_text())
    except ValueError:
        return
    doc.update({"verdict": verdict, "verdict_day": day})
    path.write_text(json.dumps(doc) + "\n")


def report(feed_doc: dict, folder: Path | None = None) -> list[str]:
    """3.G: per root ticket, its tied edits in this package: changed / pictured / passed / failed / unchanged (retake
    counts as pictured, neither passed nor failed). A verdict counts only on the landing it was made for."""
    folder = folder or changes_dir()
    per_root: dict[str, dict[str, int]] = {}
    for ident, entry in sorted(feed_doc.get("tied", {}).items()):
        counts = per_root.setdefault(entry.get("root", "?"), dict.fromkeys(
            ("tied", "changed", "pictured", "passed", "failed", "unchanged"), 0))
        counts["tied"] += 1
        if not entry.get("changed"):
            counts["unchanged"] += 1
            continue
        counts["changed"] += 1
        path = folder / f"{ident}.json"
        doc = json.loads(path.read_text()) if path.is_file() else {}
        if doc.get("landed") == entry.get("landed", feed_doc.get("head", "")[:12]) and doc.get("verdict"):
            counts["pictured"] += 1
            counts["passed"] += doc["verdict"] == "pass"
            counts["failed"] += doc["verdict"] == "fail"
    return [f"{root_id}: tied {c['tied']}: changed {c['changed']} / pictured {c['pictured']} / passed {c['passed']} / "
            f"failed {c['failed']} / unchanged {c['unchanged']}" for root_id, c in sorted(per_root.items())]


def trial_dir() -> Path:
    return changes_dir() / "trial"


def keep_trial(name: str, judged: dict[str, dict], folder: Path | None = None) -> None:
    """A trial's word per ticket, <storage>/room-changes/trial/<ID>.json (the newest trial of a ticket wins)."""
    folder = folder or trial_dir()
    folder.mkdir(parents=True, exist_ok=True)
    for ident, doc in judged.items():
        (folder / f"{ident}.json").write_text(json.dumps({**doc, "trial": name}) + "\n")


def note_trial_verdict(ident: str, verdict: dict, verdicts_file: Path, folder: Path | None = None) -> bool:
    """verify_tickets.py apply --trial: the verdict on a trial's pictures, kept beside the trial's prints (no record moves)."""
    path = (folder or trial_dir()) / f"{ident}.json"
    if not path.is_file():
        return False
    doc = json.loads(path.read_text())
    doc.update({"verdict": verdict.get("verdict"), "reason": verdict.get("reason", ""),
                "verdicts_file": str(verdicts_file.resolve())})
    path.write_text(json.dumps(doc) + "\n")
    return True


def standing_trials(judged: dict[str, dict], folder: Path | None = None) -> dict[str, Path]:
    """id -> the trial's verdicts file, for each ticket whose trial verdict (pass or fail) stands: the landed prints of
    its rooms equal the trial's (plan 2.7 b). A retake or a print that moved stands for nothing."""
    folder = folder or trial_dir()
    out = {}
    for ident, entry in judged.items():
        path = folder / f"{ident}.json"
        if not path.is_file() or not entry.get("prints"):
            continue
        doc = json.loads(path.read_text())
        if doc.get("verdict") in ("pass", "fail") and doc.get("prints") == entry["prints"] and doc.get("verdicts_file"):
            out[ident] = Path(doc["verdicts_file"])
    return out


def apply_standing_trials(root: Path, judged: dict[str, dict], folder: Path | None = None) -> list[str]:
    """Apply the standing trial verdicts (verify_tickets.apply_verdicts on the trial's own verdicts file, those ids only)."""
    import verify_tickets  # noqa: PLC0415
    lines = []
    by_file: dict[Path, set[str]] = {}
    for ident, path in standing_trials(judged, folder).items():
        by_file.setdefault(path, set()).add(ident)
    for path, ids in sorted(by_file.items()):
        if not path.is_file():
            lines.append(f"trial verdicts {path} are gone: {' '.join(sorted(ids))} wait for pictures")
            continue
        try:
            lines += [f"trial verdict stands: {line}" for line in verify_tickets.apply_verdicts(path, root, only=ids)]
        except ValueError as error:
            lines.append(f"trial verdicts not applied ({error})")
    return lines


# side_pieces.bin's header sections keyed by an edge key: what the bake decided for a side besides its pieces (a hold and its
# reason, a ring, an entrance row, a way over or beside it, an open or inside-only side). Lists of keys say the same by
# membership. Any of them changing is a change of the room's side.
KEYED = ("held", "ring", "entrances", "over_ways", "under_ways", "twin_ways", "open_sides", "bodies", "inside_only", "past_stretch")
LISTED = ("city", "interface", "land", "model_unreached")


def side_lines(head: dict, rec, rooms: set[str]) -> dict[str, list[str]]:
    """{room: [one line per baked side of the room]} from side_pieces.bin's header and records (the bake's one record of
    what stands on a side; FIX.791 step 5b: the room print builds each room alone and never sees it, so a fix that changes
    only a side was judged unchanged, MAPEDIT.1322 on recs2). A line names the edge key, the pieces (count, a hash of mesh,
    role, place and size of each), and every header section that names the key."""
    import hashlib  # noqa: PLC0415

    from bake.shared import side_key  # noqa: PLC0415
    keys = head["edges"]
    wanted = {}
    for index, key in enumerate(keys):
        for room in side_key.rooms_of(key):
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
    from bake.tools import place_walls_census
    prints = json.loads(print_file.read_text())
    head, rec = place_walls_census.read_pieces(str(side_bin))
    lines = side_lines(head, rec, set(prints) - {FORMAT_KEY})
    for room, extra in lines.items():
        prints[room] = list(prints[room]) + extra
    print_file.write_text(json.dumps(prints, indent=1, sort_keys=True) + "\n")
    return len(lines)


def judge(planned: dict[str, list[str]], before: dict, after: dict, sha: str, out: Path,
          landed: set[str] | None = None, unjudged=None) -> dict[str, bool]:
    """Write out/<ID>.json per ticket (of `landed`, when given) whose rooms were printed; ticket -> changed."""
    out.mkdir(parents=True, exist_ok=True)
    result = {}
    if not comparable(before, after):
        forget(out, [ident for ident in planned if landed is None or ident in landed])
        return result
    for ident, rooms in planned.items():
        if landed is not None and ident not in landed:
            continue
        printed = [room for room in rooms if room in before or room in after]
        if not printed:
            continue
        per_room = {room: before.get(room) != after.get(room) for room in printed}
        if no_word(ident, per_room, out, unjudged):
            continue
        result[ident] = any(per_room.values())
        (out / f"{ident}.json").write_text(json.dumps({"landed": sha, "changed": result[ident], "rooms": per_room}) + "\n")
    return result


def prints_of(rooms: list[str], out: Path, world: Path | None = None) -> bool:
    """tools/room_prints.sh (a Godot through tools/godot_slot.sh): the rooms' prints into `out`; False when it failed."""
    command = [str(ROOT / "tools/room_prints.sh"), ",".join(rooms), str(out)] + ([str(world)] if world else [])
    return subprocess.run(command, cwd=ROOT).returncode == 0


def trial(name: str, world: Path, branches: list[str], base: str = "origin/main") -> int:
    """A trial bake's word on the package's tickets (Fixes: and tied): prints on the shipped world and on the trial's,
    kept by ticket (keep_trial()); prints the tickets whose rooms changed, the ones to take pictures of on the trial."""
    folder = changes_dir() / "trial-runs" / name
    folder.mkdir(parents=True, exist_ok=True)
    fixed = {ident: {"root": ident, "rooms": rooms, "tip": None} for ident, rooms in plan(ROOT, base, branches).items()}
    tied = plan_tied(ROOT, base, branches)
    entries = {**fixed, **tied}
    rooms = sorted({r for e in entries.values() for r in e["rooms"]})
    if not rooms:
        print("trial: no ticket with a room")
        return 0
    if not prints_of(rooms, folder / "before.json") or not prints_of(rooms, folder / "after.json", world):
        print(f"trial: a print failed ({folder})", file=sys.stderr)
        return 1
    before, after = (json.loads((folder / f).read_text()) for f in ("before.json", "after.json"))
    if not comparable(before, after):
        print("trial: the two prints are of different formats: no word")
        return 0
    judged = judge_tied(entries, before, after, f"trial:{name}", folder / "judged", package=name)
    keep_trial(name, judged)
    for ident, doc in sorted(judged.items()):
        print(f"{ident} ({doc['root']}): {'changed' if doc['changed'] else 'UNCHANGED'}")
    return 0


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
    judging.add_argument("--feed", type=Path, help="write the package's feed file (land_stages.py feed, report)")
    judging.add_argument("--package", default="")
    reporting = sub.add_parser("report")
    reporting.add_argument("--package", required=True)
    trying = sub.add_parser("trial")
    trying.add_argument("name")
    trying.add_argument("--world", type=Path, required=True)
    trying.add_argument("--base", default="origin/main")
    trying.add_argument("branches", nargs="+")
    back = sub.add_parser("backfill")
    back.add_argument("packages", nargs="+")
    back.add_argument("--roots", default="", help="root tickets to add to those the packages name (comma-joined)")
    back.add_argument("--print", dest="do_print", action="store_true", help="make the prints (Godot; else a dry run)")
    back.add_argument("--apply", action="store_true", help="stage what the prints say (implies --print)")
    back.add_argument("--fetch", action="store_true", help="fetch a world the store checkout lacks from GitHub by its sha")
    siding = sub.add_parser("sides")
    siding.add_argument("--print", dest="print_file", type=Path, required=True)
    siding.add_argument("--bin", type=Path, default=ROOT / "data/world/side_pieces.bin")
    showing = sub.add_parser("show")
    showing.add_argument("id")
    args = parser.parse_args(argv)
    if args.command == "plan":
        planned = plan(ROOT, args.base, args.branches)
        tied = plan_tied(ROOT, args.base, args.branches)
        base = git(ROOT, "rev-parse", args.base).stdout.strip()
        doc = {"base": base, "tickets": planned, "tied": tied}
        args.out.write_text(json.dumps(doc, indent=1) + "\n")
        print(",".join(all_rooms(doc)))
        return 0
    if args.command == "judge":
        read = [json.loads(p.read_text()) if p.is_file() else {} for p in (args.plan, args.before, args.after)]
        head = git(ROOT, "rev-parse", args.head).stdout.strip()
        base = read[0].get("base")
        landed = land_stages.naming(ROOT, base, head) if base else {}
        if not comparable(read[1], read[2]):
            print("room prints: the two prints are of different formats (%s, %s): no word for any ticket"
                  % (read[1].get(FORMAT_KEY, "none"), read[2].get(FORMAT_KEY, "none")))
        result = judge(read[0].get("tickets", {}), read[1], read[2], head[:12], changes_dir(), set(landed),
                       lambda ident: land_stages.unjudged(ROOT, base, head, ident, land_stages.work_files(ROOT, base, head, landed[ident])))
        for ident, value in sorted(result.items()):
            print(f"{ident}: {'changed' if value else 'UNCHANGED'}")
        tips = {e["tip"] for e in read[0].get("tied", {}).values()
                if git(ROOT, "merge-base", "--is-ancestor", e["tip"], head, check=False).returncode == 0}
        planned_tied = read[0].get("tied", {})
        tied = judge_tied(planned_tied, read[1], read[2], head[:12], changes_dir(), args.package, tips,
                          lambda ident: land_stages.unjudged(ROOT, base, head, ident, land_stages.branch_files(
                              ROOT, base, planned_tied[ident]["tip"])))
        for ident, doc in sorted(tied.items()):
            print(f"{ident}: tied to {doc['root']}: {'changed' if doc['changed'] else 'UNCHANGED'}")
        if args.feed:
            fixes_prints = {ident: {"changed": value, "prints": {r: digest(read[2].get(r)) for r in
                                                                 read[0]["tickets"][ident] if r in read[2]}}
                            for ident, value in result.items()}
            args.feed.write_text(json.dumps({"head": head, "package": args.package, "fixes": fixes_prints,
                                             "tied": tied}, indent=1) + "\n")
        return 0
    if args.command == "report":
        feed_file = changes_dir().parent / "packages" / args.package / "feed.json"
        if not feed_file.is_file():
            print(f"report: no feed file for {args.package} ({feed_file})", file=sys.stderr)
            return 1
        print("\n".join(report(json.loads(feed_file.read_text()))) or "no tied ticket in this package")
        return 0
    if args.command == "trial":
        return trial(args.name, args.world, args.branches, args.base)
    if args.command == "backfill":
        import feed_backfill  # noqa: PLC0415
        return feed_backfill.run(args.packages, [r for r in args.roots.split(",") if r], args.do_print or args.apply,
                                 args.apply, args.fetch)
    if args.command == "sides":
        print("baked sides added to %d rooms" % add_sides(args.print_file, args.bin))
        return 0
    value = changed(args.id)
    print({True: "changed", False: "unchanged", None: "no print"}[value])
    return 0


if __name__ == "__main__":
    sys.exit(main())
