#!/usr/bin/env python3
"""Close landed tickets, or stage them for what they still miss.

    python3 tools/land_stages.py --base=REV [--head=HEAD] [--stage=shots] [--dry-run]

land.sh runs it right after its push to main, with --base the main it merged (so base..head are the landed commits); the
changes are one commit on the records branch (tools/records.py, ADR 0400), never on main. `unknown --base=REV` lists the
ids a trailer names that no record holds: land.sh refuses such a landing before its merge; `records --base=REV` prints
the paths of the records the trailers name (land.sh reads their MMapper lines); `untrailed --base=REV --branch=NAME` lists the
tickets whose record names the landing's branch and that no `Fixes:` or `Root:` trailer of it names (FIX.1189: the hand-over
check, land.sh and land_package.sh refuse such a branch). FIX.791: the ONE source of "landed" is a `Fixes:` trailer in a landed commit,

    Fixes: MAPEDIT.1119, MAPEDIT.795

(the last paragraph of the message, like `Changelog:`; several ids by commas or spaces, several trailers allowed). A ticket
named only in a subject or a body, a branch field or a file name is NOT landed: an intake, verdict, acceptance or triage
commit carries no `Fixes:` and so can never land a ticket (on 2026-12-01, 32 tickets reached the user's page as "landed"
because the commit that FILED them, or a spec named by a date, matched their number).

Each active record a trailer names gets `landed: "<sha> <day>"` (the commit carrying the trailer, an ancestor of main once
pushed; the latest landing wins), a review recorded before the landing is bound to it, and task_index.settle() asks the one
closing rule (verification_routes.missing(), ADR 0521): done when nothing is missing, `shots` when the request's camera waits for
pictures, else `live` with what is missing in its note. Done and superseded records are left. Prints one line `ID path` per
changed record (nothing when none), so the caller can stage them.
"""
from __future__ import annotations

import argparse
import datetime
import re
import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import indemma_libs
import records
import task_index
import ticket_ids
import verification_routes as routes
import trailers  # noqa: E402

IDS = ticket_ids.IN_TRAILER


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout


def naming(root: Path, base: str, head: str = "HEAD", key: str = "Fixes") -> dict[str, list[str]]:
    """Per ticket id: the commits of base..head whose `Fixes:` trailer (or `key`'s) names it, newest first (tools/trailers.py:
    every trailing trailer paragraph, not only git's last one). A trailer that names a former id names the ticket that holds it."""
    found: list[tuple[str, str]] = [(ident, sha) for sha, values in trailers.log(root, f"{base}..{head}", key)
                                    for ident in IDS.findall(" ".join(values))]
    if not found:
        return {}
    held = task_index.by_id(task_index.load(root))
    current: dict[str, list[str]] = {}
    for ident, sha in found:
        shas = current.setdefault(held.current(ident), [])
        if sha not in shas:
            shas.append(sha)
    return current


def fixes(root: Path, base: str, head: str = "HEAD", key: str = "Fixes") -> dict[str, str]:
    """Per ticket id: the newest commit of base..head that names it (naming())."""
    return {ident: shas[0] for ident, shas in naming(root, base, head, key).items()}


def before(current: str, stage: str) -> bool:
    """True when a record at stage `current` (empty: none) has not reached `stage` yet in the pipeline's order."""
    order = list(task_index.STAGES)
    current = task_index.canonical_stage(current) or ""
    stage = task_index.canonical_stage(stage) or ""
    return not current or current not in order or order.index(current) < order.index(stage)


def landed(rows: list[dict], fixed: dict[str, str]) -> list[dict]:
    """The records a `Fixes:` trailer names that are still active."""
    return [row for row in rows if row["id"] in fixed and row["status"] not in task_index.FINAL]


def stage_one(root: Path, row: dict, sha: str, day: str, stage: str, note: str, tests: list[str] | tuple = (),
              proven: str = "", work: str = "") -> bool:
    row = task_index.fresh(root, row)
    previous = row.get("landed")
    value = previous if str(previous or "").split(" ")[0] == indemma_libs.short(sha) else f"{indemma_libs.short(sha)} {day}"
    if previous != value:
        for field in routes.outdated(row, () if routes.review_of(row).get("landed") else ("review",)):
            if field in row:
                task_index.unset_field(root, row, field)
    if row.get(PROVE_FIELD):
        task_index.unset_field(root, row, PROVE_FIELD)
    task_index.set_landed(root, row, value)
    if work:
        task_index.set_field(root, row, "landed_work", work[:12])
    row = task_index.fresh(root, row)
    if routes.review_of(row) and not row["review"].get("landed"):
        task_index.set_field(root, row, "review", {**row["review"], "landed": value})
    if row["status"] in ("open", "in-progress"):
        task_index.set_status(root, row, "needs-verification")
    if stage != "shots":
        if before(row.get("stage", ""), stage):
            task_index.set_stage(root, row, stage, note=note)
        return False
    camera = bool(routes.request_cameras(root, row, (root / row["path"]).read_text()).cameras)
    if row.get("stage") == "user" and (previous == value or not camera):
        return False
    if proven:
        task_index.set_proven(root, row, proven)
    task_index.set_stage(root, row, "none")
    gaps = task_index.settle(root, row, note)
    row = task_index.fresh(root, row)
    if gaps and tests and not proven and routes.PICTURES not in gaps and row.get("stage") == "live":
        task_index.set_stage(root, row, "shots", note=f"test-only: python3 tools/verify_tickets.py prove {row['id']} · "
                             + routes.to_close(row, gaps))
        task_index.set_field(root, row, PROVE_FIELD, ",".join(tests))
    return routes.PICTURES in gaps and row.get("stage") == "shots"


HEIGHTS = Path("data") / "world" / "heights.json"


def unheld_asks(root: Path, ticket: str, former: list[str] | tuple = ()) -> list[str]:
    """['HS.n: why', ...] of the hand's height statements whose `request` names `ticket` (or a former id of it) and that the bake in `root` (its
    data/world/heights.json) did not hold; [] where every one holds or the bake wrote no file."""
    path = root / HEIGHTS
    if not path.exists():
        return []
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    out = {}
    for row in (data.get("statements") or []) + (data.get("hand_floors") or []):
        if row.get("held") is False and {ticket, *former}.intersection(IDS.findall(str(row.get("request") or ""))):
            out.setdefault(str(row.get("id") or "?"), str(row.get("why") or "not held"))
    return ["%s: %s" % (ident, why) for ident, why in sorted(out.items())]


def queue_quietly(ids: list[str], sha: str, day: str) -> None:
    try:
        queue_landing(ids, sha, day)
    except Exception as error:  # noqa: BLE001  the queue never fails a landing; the debt line shows what waits
        print(f"land_stages: the verify queue was not written ({error})", file=sys.stderr)


def branch_tip(root: Path, row: dict, sha: str, head: str, remote: str = "origin") -> str:
    name, _, handed = str(row.get("branch") or "").partition("@")
    for rev in (f"refs/remotes/{remote}/{name}" if name else "", handed):
        tip = _commit(root, rev) if rev else ""
        if tip and task_index.is_ancestor(root, sha, tip) and task_index.is_ancestor(root, tip, head):
            return tip
    return ""


def move(root: Path, base: str, head: str = "HEAD", stage: str = "shots", dry: bool = False,
         day: str | None = None) -> list[dict]:
    rows = task_index.load(root)
    fixed = fixes(root, base, head)
    chosen = landed(rows, fixed)
    if not dry:
        day = day or datetime.date.today().isoformat()
        note = f"landed {day}; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
        pictured = []
        for row in chosen:
            try:
                tests = test_only(root, row, base, fixed[row["id"]])
                gate = gate_proof(root, head, fixed[row["id"]], tests) if tests else ""
                asks = unheld_asks(root, row["id"], ticket_ids.former(row)) if stage == "shots" and not tests else []
                if asks:
                    task_index.set_landed(root, row, f"{fixed[row['id']][:12]} {day}")
                    evidence = f"\n## Verification {day}: failed\n\nBake {fixed[row['id']][:12]} did not hold these statements. " + " / ".join(asks) + "\n"
                    task_index.return_to_backlog(root, row, evidence)
                    continue
                if stage_one(root, row, fixed[row["id"]], day, stage, note, tests,
                             f"{gate[:12]} {day} {','.join(tests)}" if gate else "", branch_tip(root, row, fixed[row["id"]], head)):
                    pictured.append(row["id"])
            except task_index.StageRefused as error:
                task_index.set_landed(root, next(r for r in task_index.load(root) if r["id"] == row["id"]),
                                      f"{fixed[row['id']][:12]} {day}")
                print(f"land_stages: {error}", file=sys.stderr)
        if pictured and stage == "shots":
            queue_quietly(pictured, git(root, "rev-parse", head).strip(), day)
    return chosen


PROVE_FIELD = "prove_by"
TEXT_OR_TEST = re.compile(r"^(tests/|tools/|docs/|\.ignore$|\.gitignore$)|\.md$")


def tests_of(text: str) -> list[str]:
    validation = re.search(r"^## Validation[ \t]*$(.*?)(?=^## |\Z)", text, re.M | re.S)
    if validation:
        text = validation[1]
    names = set(re.findall(r"\b([a-z0-9_]+_smoke)\b", text)) | set(re.findall(r"\b(test_[a-z0-9_]+\.py)\b", text))
    return sorted(names)


def branch_files(root: Path, base: str, sha: str) -> set[str]:
    """The files the commits of base..sha changed (the fixing branch's own commits up to its `Fixes:` commit)."""
    return {line for line in git(root, "log", "--format=", "--name-only", f"{base}..{sha}").split("\n") if line.strip()}


def work_files(root: Path, base: str, head: str, shas: list[str]) -> set[str]:
    """The files of the branches that brought the commits `shas` into base..head. A branch is the merged side of the innermost
    merge that brought the commit, up to its tip, so work committed after a trailer counts; a commit no merge brought (a
    fast-forward, a commit on the landing) belongs to the unbroken run of plain commits around it."""
    def parents(*order: str) -> list[list[str]]:
        return [line.split() for line in git(root, "rev-list", "--reverse", "--parents", *order, f"{base}..{head}").splitlines()]

    merges, runs = parents("--topo-order", "--merges"), [[]]
    for sha, *before in parents("--first-parent"):
        if len(before) == 1:
            runs[-1].append((sha, before[0]))
        else:
            runs.append([])
    files: set[str] = set()
    for sha in shas:
        side = next((s for _, into, *sides in merges for s in sides
                     if task_index.is_ancestor(root, sha, s) and not task_index.is_ancestor(root, sha, into)), "")
        if side:
            files |= branch_files(root, base, side)
        for run in runs:
            if sha in {one for one, _ in run}:
                files |= branch_files(root, run[0][1], run[-1][0])
    return files


BAKED_WORLD = "data/world/manifest.json"
LOOKS = ("assets/", "data/render/floor_tiles.json", "data/render/material_kinds/", "data/render/placed_models.json",
         "data/landmarks.json")
FAILED = re.compile(r"^## (?:Verification \S+ failed\b|Acceptance \S+ broken\b|Reopened \d{4}-)")
VOID = re.compile(r"^(?:## Note \S+ the failed verification above|The 'Verification \S+ failed' above) is void")
JUDGED = re.compile(r"^(?:## Verification ([0-9a-f]{7,40}) failed|(?:The landing|Bake) ([0-9a-f]{7,40}) (?:names it|did not hold))")


def not_baked(root: Path, base: str, head: str, files: set[str]) -> str:
    """Why the package's room prints say nothing against the ticket whose work changed `files`, "" when they do. An unchanged
    print is a failed fix only where the landing base..head carries a new bake and that work changed something the bake reads."""
    if not git(root, "diff", "--name-only", base, head, "--", BAKED_WORLD).strip():
        return "the landing baked nothing"
    import landing_kind  # noqa: PLC0415
    rows = [(path, False) for path in sorted(files)]
    if landing_kind.decide(rows, bake_kind=landing_kind.bake_kinds(root), rule_files=landing_kind.rules(root))["bake"]:
        return ""
    return "its work changes nothing the bake reads"


def last_failure(path: Path) -> tuple[str, float] | None:
    """The record's last failed look that no later line voids: the landing it judged ("" where it names none) and when it
    was committed (endless when it is not yet). The line's own commit counts, through renames of the record."""
    path = path.resolve()
    lines = path.read_text().splitlines()
    at = max((number for number, line in enumerate(lines) if FAILED.match(line)), default=-1)
    if at < 0 or any(VOID.match(line) for line in lines[at:]):
        return None
    end = next((number for number in range(at + 1, len(lines)) if lines[number].startswith("## ")), len(lines))
    named = next((match[1] or match[2] for line in lines[at:end] if (match := JUDGED.match(line))), "")
    blame = git(path.parent, "blame", "--porcelain", "-L", f"{at + 1},{at + 1}", "--", path.name)
    if blame.startswith("0" * 40):
        return named, float("inf")
    return named, int(re.search(r"^committer-time (\d+)$", blame, re.M)[1])


def landed_before(root: Path, base: str, ident: str) -> bool:
    """Whether `base` holds a cure of the ticket, under its id or a former one, that its last failed look did not judge:
    one outside the landing that look names, or, where it names none, one committed later."""
    row = task_index.by_id(task_index.load(root)).get(ident)
    names = {ident, *(ticket_ids.former(row) if row else [])}
    held = [sha for sha, values in trailers.log(root, base, "Fixes", "--fixed-strings", *(f"--grep={name}" for name in names))
            if names & set(IDS.findall(" ".join(values)))]
    failure = last_failure(root / row["path"]) if row else None
    if not held or failure is None:
        return bool(held)
    landing, when = failure
    if landing and _commit(root, landing):
        return any(not task_index.is_ancestor(root, sha, landing) for sha in held)
    return any(int(git(root, "show", "-s", "--format=%ct", sha)) > when for sha in held)


def looks() -> tuple[str, ...]:
    """LOOKS and the hand layer of landmarks, whose name stands only in hand_layer_files. Asked for only once a bake is judged:
    the land tools also run where there is no bake/."""
    top = str(Path(__file__).resolve().parents[1])
    if top not in sys.path:
        sys.path.append(top)
    from bake.shared import hand_layer_files  # noqa: PLC0415
    return (*LOOKS, Path(hand_layer_files.path_of("landmarks")).relative_to(hand_layer_files.PROJECT).as_posix())


def unjudged(root: Path, base: str, head: str, ident: str, files: set[str]) -> str:
    """Why unchanged room prints say nothing against the ticket, "" when they do: not_baked()'s reasons, and what a print
    cannot show (FIX.2214): it names a model or a picture without reading it and leaves out a neighbour's landmark, and the base
    may hold the cure already."""
    reason = not_baked(root, base, head, files)
    if reason:
        return reason
    if any(path.startswith(looks()) for path in files):
        return "its work changes a model, a picture or a landmark, which a room's print does not show"
    return "an earlier landing already brought its work into the base" if landed_before(root, base, ident) else ""


def test_only(root: Path, row: dict, base: str, sha: str) -> list[str]:
    if row.get("kind") == "mapedit":
        return []
    text = (root / row["path"]).read_text()
    if "verification" in row:
        if routes.readiness(root, row, text) or "test" not in row["verification"] or not re.search(r"^## Validation[ \t]*$", text, re.M):
            return []
    tests = tests_of(text)
    files = branch_files(root, base, sha)
    if "verification" in row:
        files = {f for f in files if f != ".claude/settings.json" and not f.startswith((".agents/skills/", ".claude/skills/"))}
        if "test_agent_types.py" in tests and any(f.startswith(".codex/agents/") for f in files):
            import agent_types
            for path, content in agent_types.outputs(root).items():
                name = path.relative_to(root).as_posix()
                if path.suffix == ".toml" and name in files:
                    blob = subprocess.run(["git", "-C", str(root), "show", f"{sha}:{name}"], capture_output=True)
                    if blob.returncode == 0 and blob.stdout == content.encode("utf-8"):
                        files.remove(name)
    if not tests or not files or any(not TEXT_OR_TEST.search(f) for f in files):
        return []
    if not any(f.startswith(("tools/", "tests/")) for f in files):
        return []
    return tests


def gate_record(root: Path, head: str = "HEAD", depth: int = 8) -> dict | None:
    """The newest passed, clean quick-gate record (<git common dir>/gate-results/<sha>.json) among head's last `depth`
    commits: the landing's own gate (land.sh --gate records the merge result it tested, the CHANGELOG commit comes after)."""
    common = subprocess.run(["git", "-C", str(root), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            capture_output=True, text=True).stdout.strip()
    if not common:
        return None
    shas = subprocess.run(["git", "-C", str(root), "rev-list", f"--max-count={depth}", head], capture_output=True,
                          text=True).stdout.split()
    for sha in shas:
        path = Path(common) / "gate-results" / f"{sha}.json"
        if path.is_file():
            try:
                record = json.loads(path.read_text())
            except ValueError:
                continue
            if record.get("head") == sha and str(record.get("status")) == "0" and not record.get("dirty"):
                return record
    return None


def gate_proof(root: Path, head: str, fixed: str, tests: list[str]) -> str:
    record = gate_record(root, head)
    if not record:
        return ""
    gated = record["head"]
    if not task_index.is_ancestor(root, fixed, gated):
        return ""
    if subprocess.run(["git", "-C", str(root), "diff", "--quiet", gated, head, "--", ".",
                       ":!CHANGELOG.md", ":!TODO.md", ":!docs/tasks"]).returncode:
        return ""
    reds = set(record.get("reds") or []) | set(record.get("bake_reds") or [])
    passed = set(record.get("passed") or [])
    for test in tests:
        names = {test, test.removesuffix(".py")}
        if not names.intersection(passed) or names.intersection(reds):
            return ""
    return str(record.get("head") or "")


COVERED_LINE = re.compile(rf"^Covered by ({ticket_ids.ID})\b", re.M)


def covered_by(row: dict, text: str) -> list[str]:
    """The root tickets a record is tied to: its `covered_by:` field and each body line starting "Covered by ID"."""
    found = [str(row["covered_by"])] if row.get("covered_by") else []
    found += [ident for ident in COVERED_LINE.findall(text) if ident not in found]
    return found


def branch_roots(rows: list[dict], branch: str) -> list[str]:
    """The tickets whose record's `branch:` field names the branch (`name` or `name@sha`)."""
    return sorted(r["id"] for r in rows if str(r.get("branch") or "").split("@", 1)[0] == branch)


def roots(root: Path, base: str, ref: str, branch: str, rows: list[dict]) -> list[str]:
    """The ONE rule for the root tickets a branch names: its own commits' `Root:` trailers (base..ref), else the tickets
    whose record's `branch:` field names it; its `Fixes:` tickets are roots as well (what they cover is tied to them)."""
    named = sorted(fixes(root, base, ref, key="Root")) or branch_roots(rows, branch)
    return named + sorted(i for i in fixes(root, base, ref) if i not in named)


def tied(root: Path, rows: list[dict], root_ids: list[str]) -> dict[str, str]:
    """Active ticket id -> the first of `root_ids` its record is covered by (a root itself is not tied to another)."""
    wanted = set(root_ids)
    held = task_index.by_id(rows)
    out: dict[str, str] = {}
    for row in rows:
        if row["status"] in task_index.FINAL or row["id"] in wanted:
            continue
        hits = [r for r in held.all_current(covered_by(row, (root / row["path"]).read_text())) if r in wanted]
        if hits:
            out[row["id"]] = sorted(hits, key=root_ids.index)[0]
    return out


def feed(root: Path, judged: dict, sha: str, day: str | None = None, dry: bool = False) -> dict[str, list[str]]:
    """Stage the tied tickets of a landing from the judged prints (tools/room_changes.py judge --feed: id -> {"root",
    "changed"}): a changed one gets `landed: <sha> <day>` and stage shots (stage_one(); never backwards) and is queued for
    pictures; an unchanged one stays where it is and is listed. {"staged", "already", "unchanged", "gone"}."""
    day = day or datetime.date.today().isoformat()
    rows = task_index.by_id(task_index.load(root))
    out: dict[str, list[str]] = {"staged": [], "already": [], "unchanged": [], "gone": []}
    pictured = []
    for ident, entry in sorted(judged.items()):
        row = rows.get(ident)
        if row is None or row["status"] in task_index.FINAL:
            out["gone"].append(ident)
        elif not entry.get("changed"):
            out["unchanged"].append(ident)
        elif not before(row.get("stage", ""), "shots"):
            out["already"].append(ident)
        else:
            out["staged"].append(ident)
            if not dry:
                try:
                    if "verification" in row:
                        authors = set(rows.get(entry.get("root"), {}).get("implementers", []))
                        if authors:
                            task_index.set_field(root, row, "implementers", sorted(authors | set(row.get("implementers", []))))
                    note = (f"landed {day}: its rooms changed in the package of {entry.get('root', '?')} (tied feed); "
                            "next: tools/verify_tickets.py capture --queue, a verifier's verdicts, apply")
                    if stage_one(root, row, sha, day, "shots", note, work=str(entry.get("tip") or "")):
                        pictured.append(row["id"])
                except task_index.StageRefused as error:
                    task_index.set_landed(root, next(r for r in task_index.load(root) if r["id"] == row["id"]),
                                          f"{sha[:12]} {day}")
                    print(f"land_stages: {error}", file=sys.stderr)
    if pictured:
        queue_quietly(pictured, sha, day)
    return out


def hold_unchanged(root: Path, judged: dict, sha: str, day: str | None = None, dry: bool = False) -> list[str]:
    """The landing's own `Fixes:` tickets whose rooms the package printed unchanged (tools/room_changes.py judge --feed:
    id -> {"changed", "prints"}; a ticket the prints cannot judge, not_baked(), is not in it) go back to the pool with a `## Verification DAY: failed` section, so none waits for
    pictures that apply must refuse. A record at user, one proven by its tests (prove_by) or a closed one is left, and so
    is one whose `landed:` commit is not in `sha`: a newer landing staged it, and a replayed feed never undoes that."""
    day = day or datetime.date.today().isoformat()
    rows = task_index.by_id(task_index.load(root))
    held = []
    for ident, entry in sorted(judged.items()):
        row = rows.get(ident)
        if (entry.get("changed") is not False or row is None or row["status"] in task_index.FINAL
                or row.get("stage") == "user" or row.get(PROVE_FIELD) or not row.get("stage")):
            continue
        landed_at = task_index.LANDED_FIELD.match(str(row.get("landed", "")))
        if not landed_at or subprocess.run(["git", "-C", str(root), "merge-base", "--is-ancestor", landed_at[1], sha],
                                           capture_output=True).returncode != 0:
            continue
        held.append(ident)
        if not dry:
            rooms = " ".join(sorted(entry.get("prints") or {})) or "?"
            task_index.return_to_backlog(root, row, (
                f"\n## Verification {day}: failed\n\nThe landing {sha[:12]} names it in a `Fixes:` trailer, but its rooms "
                f"({rooms}) printed the same before and after the package (tools/room_changes.py show {ident}): an "
                "unchanged room cannot pass, so it is open again.\n"))
    return held


def queue_dir() -> Path:
    """<storage>/verify-queue (MUME_STORAGE, else storage/ beside the checkout): one file per landing."""
    storage = os.environ.get("MUME_STORAGE")
    if not storage:
        sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
        from bake.shared import paths  # noqa: PLC0415
        storage = paths.storage()
    return Path(storage) / "verify-queue"


def queue_landing(ids: list[str], sha: str, day: str, folder: Path | None = None, retry: str = "") -> Path | None:
    """The landing's own `Fixes:` tickets, waiting for pictures (tools/verify_tickets.py capture --queue reads it):
    {"landed", "day", "ids", "captured": null}; None when it fixed nothing (FIX.791 step 10)."""
    if not ids:
        return None
    folder = folder or queue_dir()
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"{day}-{sha[:12]}{retry}.json"
    if path.exists():
        entry = json.loads(path.read_text())
        extra = set(ids) - set(entry["ids"])
        if not extra:
            return path
        if entry.get("captured") is None:
            ids = sorted(set(entry["ids"]) | extra)
        else:
            ids = sorted(extra)
            path = folder / f"{day}-{sha[:12]}-{ids[0]}.json"
            if path.exists():
                return path
    path.write_text(json.dumps({"landed": sha[:12], "day": day, "ids": sorted(ids), "captured": None}, indent=1) + "\n")
    return path


def unknown(root: Path, base: str, head: str = "HEAD") -> list[str]:
    """The ids a `Fixes:` trailer of base..head names that no record holds, a number no ticket can have (BAKE.5) included:
    such a landing is refused."""
    known = {r["id"] for r in task_index.load(root)}
    slips = {word for _, values in trailers.log(root, f"{base}..{head}", "Fixes")
             for word in ticket_ids.WRITTEN.findall(" ".join(values)) if not IDS.fullmatch(word)}
    return sorted(slips.union(i for i in fixes(root, base, head) if i not in known))


CLAIMING_STAGES = ("handed-over", "gate", "package", "baking")
UNTRAILED = 3


def _commit(root: Path, rev: str) -> str:
    done = subprocess.run(["git", "-C", str(root), "rev-parse", "-q", "--verify", f"{rev}^{{commit}}"],
                          capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def untrailed(root: Path, base: str, head: str = "HEAD", branch: str = "", remote: str = "origin") -> list[str]:
    """FIX.1189: the active tickets handed over on this landing that it would not land. A record claims the landing when its
    stage is handed-over (or legacy gate), package or baking and its `branch:` (`name` or `name@sha`) is the branch, its sha is one of base..head, or
    the remote's copy of that name has its tip in base..head (land.sh --sha, a package merge). Such a ticket must be named by a
    `Fixes:` or `Root:` trailer of base..head, else the landing leaves it at its stage with nothing said."""
    named = set(fixes(root, base, head)) | set(fixes(root, base, head, key="Root"))
    inside = set(git(root, "rev-list", f"{base}..{head}").split())
    missing = []
    for row in task_index.load(root):
        if row["status"] in task_index.FINAL or row["id"] in named or row.get("stage") not in CLAIMING_STAGES:
            continue
        name, _, sha = str(row.get("branch") or "").partition("@")
        if not name:
            continue
        if (name == branch or (sha and _commit(root, sha) in inside)
                or _commit(root, f"refs/remotes/{remote}/{name}") in inside):
            missing.append(row["id"])
    return sorted(missing)


def untrailed_line(ids: list[str]) -> str:
    return (f"the branch is handed over for {', '.join(ids)} (their records name it) and no commit of it carries a "
            "`Fixes:` or `Root:` trailer naming them, so the landing would leave them at their stage: add the trailer "
            "(git commit --amend, or a commit on top), or take the branch out of the record (task_index.py stage ID fixing)")


def main_untrailed(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="land_stages.py untrailed")
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--branch", default="")
    parser.add_argument("--remote", default="origin")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    try:
        records.sync(Path(args.root), max_age=records.READ_AGE)
    except records.RecordsError as error:
        print(f"the records branch could not be read: {error}", file=sys.stderr)
        return 2
    missing = untrailed(Path(args.root), args.base, args.head, args.branch, args.remote)
    if missing:
        print(untrailed_line(missing))
    return UNTRAILED if missing else 0


def main_unknown(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="land_stages.py unknown")
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    try:
        records.sync(Path(args.root))
    except records.RecordsError as error:
        print(f"the records branch could not be read: {error}", file=sys.stderr)
        return 2
    missing = unknown(Path(args.root), args.base, args.head)
    for ident in missing:
        print(ident)
    return 1 if missing else 0


def main_records(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="land_stages.py records")
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    root = Path(args.root)
    records.sync(root)
    named = fixes(root, args.base, args.head)
    for row in task_index.load(root):
        if row["id"] in named:
            print(row["path"])
    return 0


PRE_LAND_STAGES = ("package", "baking")


def mark(root: Path, base: str, head: str = "HEAD", stage: str = "baking", note: str = "",
         dry: bool = False) -> list[dict]:
    if stage not in PRE_LAND_STAGES:
        raise ValueError(f"mark stage must be one of {PRE_LAND_STAGES}: {stage}")
    rows = task_index.load(root)
    fixed = fixes(root, base, head)
    targets = [row for row in landed(rows, fixed) if before(row.get("stage", ""), stage)]
    if dry:
        return targets
    for row in targets:
        task_index.set_stage(root, row, stage, note=note or None)
    return targets


def main_mark(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="land_stages.py mark")
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--stage", default="baking", choices=list(PRE_LAND_STAGES))
    parser.add_argument("--note", default="")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    root = Path(args.root)
    if args.dry_run:
        records.sync(root)
        for row in mark(root, args.base, args.head, args.stage, args.note, True):
            print(row["id"], row["path"])
        return 0
    head = task_index.git_out(root, "rev-parse", "--short", args.head).stdout.strip()
    label = args.note or head
    with records.write(f"Pipeline: stage {args.stage} ({label})", root):
        for row in mark(root, args.base, args.head, args.stage, args.note, False):
            print(row["id"], row["path"])
    return 0


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["feed"]:
        return main_feed(argv[1:])
    if argv[:1] == ["libs"]:
        return main_libs(argv[1:])
    if argv[:1] == ["mark"]:
        return main_mark(argv[1:])
    if argv[:1] == ["unknown"]:
        return main_unknown(argv[1:])
    if argv[:1] == ["records"]:
        return main_records(argv[1:])
    if argv[:1] == ["untrailed"]:
        return main_untrailed(argv[1:])
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", required=True, help="the main that was merged (base..head are the landed commits)")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--stage", default="shots", choices=list(task_index.STAGES))
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    root = Path(args.root)
    if args.dry_run:
        records.sync(root)
        for row in move(root, args.base, args.head, args.stage, True):
            print(row["id"], row["path"])
        return 0
    landed = task_index.git_out(root, "rev-parse", "--short", args.head).stdout.strip()
    with records.write(f"Pipeline: the tickets landed by {landed} (Fixes: trailers of {args.base[:12]}..{landed})", root):
        for row in move(root, args.base, args.head, args.stage, False):
            print(row["id"], row["path"])
        if args.stage == "shots":
            import status_reconcile
            try:
                for row in status_reconcile.clear_released(root, task_index.load(root)):
                    print(row["id"], row["path"], "released")
            except (OSError, ValueError, KeyError) as error:
                print(f"Assignment sync deferred: {error}", file=sys.stderr)
    return 0


def libs_landing(root: Path, ids: list[str], commit: str, day: str) -> None:
    rows = task_index.by_id(task_index.load(root))
    wrong = [i for i in ids if i not in rows or rows[i]["status"] in task_index.FINAL]
    if wrong:
        raise ValueError(f"no active record: {', '.join(wrong)}")
    sha = indemma_libs.PREFIX + indemma_libs.bare(commit)
    if not re.fullmatch(indemma_libs.COMMIT, sha):
        raise ValueError(f"{commit} is no commit id")
    if indemma_libs.repo() is None:
        raise ValueError("no indemma-libs checkout on this machine (INDEMMA_LIBS_DIR), so its main is unknown")
    if not indemma_libs.fetch():
        raise ValueError("indemma-libs could not be fetched, so its main is unknown")
    if not indemma_libs.is_ancestor(sha, indemma_libs.MAIN):
        raise ValueError(f"{commit} is not on indemma-libs' main")
    for ident in ids:
        row, stage = rows[ident], task_index.canonical_stage(rows[ident].get("stage"))
        if row.get("landed") and not indemma_libs.named(row["landed"]):
            raise ValueError(f"{row['id']} landed in this repository ({row['landed']}): it closes on the review of that landing, which "
                             "names the library suite as a second check")
        if stage in routes.WORKING:
            raise ValueError(f"{row['id']} is at stage {stage}: a ticket with work in this repository lands by its branch here and names "
                             f"the library suite as a second check; one done in the libraries alone is released first (task_index.py release {row['id']})")
        newest = indemma_libs.newest_naming([row["id"], *ticket_ids.former(row)])
        if not newest or not indemma_libs.is_ancestor(indemma_libs.PREFIX + newest, sha):
            raise ValueError(f"{commit} does not hold the newest commit on indemma-libs' main that names {row['id']} "
                             f"({newest[:12] or 'none names it'})")
    for ident in ids:
        stage_one(root, rows[ident], sha, day, "shots", "")


def main_libs(argv: list[str]) -> int:
    """`libs ID... --commit=SHA`: the work of these tickets landed on indemma-libs' main, not here."""
    parser = argparse.ArgumentParser(prog="land_stages.py libs")
    parser.add_argument("ids", nargs="+")
    parser.add_argument("--commit", required=True)
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    root = Path(args.root)
    try:
        with records.write(f"Pipeline: {', '.join(args.ids)} landed in indemma-libs {args.commit[:20]}"[:200], root):
            libs_landing(root, args.ids, args.commit, datetime.date.today().isoformat())
    except ValueError as error:
        print(f"land_stages: {error}", file=sys.stderr)
        return 1
    for row in task_index.load(root):
        if row["id"] in args.ids:
            print(row["id"], row["status"], row.get("stage_note", ""))
    return 0


def main_feed(argv: list[str]) -> int:
    """`feed --judged=FEED.json [--dry-run]`: stage the package's tied tickets (feed()), then let the trial verdicts stand
    whose prints equal the landing's (tools/room_changes.py trial; verify_tickets.py apply --trial). Prints what it did."""
    parser = argparse.ArgumentParser(prog="land_stages.py feed")
    parser.add_argument("--judged", type=Path, required=True)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--root", default=str(task_index.ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    doc = json.loads(args.judged.read_text())
    root = Path(args.root)
    if args.dry_run:
        records.sync(root)
        result = feed(root, doc.get("tied", {}), doc["head"], dry=True)
        result["held"] = hold_unchanged(root, doc.get("fixes", {}), doc["head"], dry=True)
        for key in ("staged", "already", "unchanged", "gone", "held"):
            print(f"{key}: {len(result[key])}" + (f" {' '.join(result[key])}" if result[key] else ""))
        return 0
    with records.write(f"Pipeline: tied tickets whose rooms changed in the landing of {doc['head'][:12]} (feed)", root):
        result = feed(root, doc.get("tied", {}), doc["head"], dry=False)
        result["held"] = hold_unchanged(root, doc.get("fixes", {}), doc["head"])
        for key in ("staged", "already", "unchanged", "gone", "held"):
            print(f"{key}: {len(result[key])}" + (f" {' '.join(result[key])}" if result[key] else ""))
        import room_changes  # noqa: PLC0415
        for line in room_changes.apply_standing_trials(root, {**doc.get("fixes", {}), **doc.get("tied", {})}):
            print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
