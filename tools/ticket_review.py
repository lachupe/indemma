#!/usr/bin/env python3
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import time
from pathlib import Path

import indemma_libs
import land_stages
import records
import status_store
import task_index
import verification_routes as routes

MACHINE_PATH = re.compile(r"(?<![\w./~<>-])(?:/home/|/Users/|/root/|/tmp/|~/)[^\s\"'`<>)\]|,;]+")
PATH_ARGUMENTS = ("source", "measured", "remaining", "answers")


def portable(given: dict, root: Path) -> dict:
    """The command-line words of `record` with each machine path of this machine's storage folder written `<storage>/...`
    and each one in the checkout as a repo path; any other path under a home folder or /tmp is a ValueError saying what to
    write. Judged once, before anything is written."""
    from bake.shared import paths

    def one(hit) -> str:
        found = hit.group(0)
        path = found.rstrip(".:")
        full = os.path.abspath(os.path.expanduser(path))
        for base, prefix in ((paths.storage(), "<storage>/"), (str(Path(root).resolve()), "")):
            base = os.path.abspath(base)
            if full.startswith(base + os.sep):
                return prefix + os.path.relpath(full, base).replace(os.sep, "/") + found[len(path):]
        raise ValueError(f"{found} is a path of one machine: write a file of the storage folder as <storage>/NAME, a file "
                         "of the repository by its repo path, and anything else as words saying what it is")

    return {k: MACHINE_PATH.sub(one, v) if k in PATH_ARGUMENTS and isinstance(v, str) else v for k, v in given.items()}


EXTERNAL_REVIEWER = re.compile(r"^external:[A-Za-z0-9._-]{2,40}$")


def current(root: Path, row: dict) -> None:
    if row["status"] in task_index.FINAL or row.get("stage") not in ("live", "shots") or row.get("blocked_on"):
        raise ValueError(f"{row['id']}: not awaiting checks")
    if not row.get("landed") or task_index.landed_problem(root, row):
        raise ValueError(f"{row['id']}: check out the landing first")


def observe(root: Path, row: dict, method: str, sha: str, evidence: str, failed: bool) -> str:
    current(root, row)
    plan = row.get("verification") or {}
    waiting = [m for m in routes.pending(row) if m in routes.OBSERVED]
    unplanned = row["kind"] in routes.MEASURED and method == "measurement" and method not in plan
    if not unplanned and waiting[:1] != [method]:
        raise ValueError(f"{row['id']}: expected {waiting or 'review'}")
    if not evidence.strip() or sha != row["landed"].split()[0]:
        raise ValueError("name the current landed SHA and the result with its evidence")
    if failed:
        task_index.return_to_backlog(root, row, f"\n## Verification {sha} failed\n\n{method} · {' '.join(evidence.split())}\n")
        return "open"
    passed = {**row.get("checked", {}), method: {"condition": plan.get(method, "the measured number"),
              "landed": row["landed"], "evidence": " ".join(evidence.split())}}
    task_index.set_field(root, row, "checked", passed)
    return settled(root, row)


def settled(root: Path, row: dict) -> str:
    gaps = task_index.settle(root, row)
    if gaps and routes.PICTURES in gaps:
        land_stages.queue_quietly([row["id"]], row["landed"].split()[0], time.strftime("%Y-%m-%d"))
    return routes.to_close(task_index.fresh(root, row), gaps) if gaps else "done"


def prepare(root: Path, row: dict) -> dict:
    current(root, row)
    text = (root / row["path"]).read_text()
    issue = routes.readiness(root, row, text) or routes.proof_problem(root, row)
    if issue or not row.get("implementers"):
        raise ValueError(f"{row['id']}: {issue or 'name the implementing session with attribute'}")
    if row.get("visual_proof"):
        import finds
        finds.check_after_pictures(row)
    checks = routes.requirements(root, row, text)
    return {"scope": routes.fingerprint(root, row), "landed": row["landed"], "ticket": row["path"],
            "topic": row["topic_plan"], "named_check": land_stages.tests_of(text),
            "checks": {k: {"criterion": v, "verdict": "", "evidence": ""} for k, v in checks.items()}}


def names_of(value) -> list[str]:
    names = value if isinstance(value, list) else [n for n in re.split(r"[,\s]+", value or "") if n]
    wrong = [str(n) for n in names if not routes.CHECK_NAME.fullmatch(str(n))]
    if wrong:
        raise ValueError(f"a named check is a test_*.py, a *_smoke or indemma-libs:TestName, not {', '.join(wrong)}")
    return list(dict.fromkeys(names))


def record(root: Path, row: dict, *, reviewer: str, day: str, sha: str, verdict: str, source: str, check="",
           measured: str = "", remaining: str = "", model: str = "", builder: str = "", answers: str = "", note: bool = True) -> str:
    ident = row["id"]
    if row["status"] in task_index.FINAL:
        raise ValueError(f"{ident} is already {row['status']}")
    reviewer, source, measured, remaining = (" ".join((v or "").split()) for v in (reviewer, source, measured, remaining))
    if not reviewer or not source:
        raise ValueError(f"{ident}: name the reviewer and the source of the review (its file or board message)")
    row = {**row, "implementers": sorted({*routes.builders(row), *([builder.strip()] if builder.strip() else [])})}
    if routes.implemented_by(row, reviewer):
        raise ValueError(f"{ident}: the implementer may not review their own work")
    if datetime.date.fromisoformat(day) > datetime.date.today():
        raise ValueError(f"{ident}: the review cannot be of a day to come ({day})")
    if verdict not in ("land", "hold"):
        raise ValueError(f"{ident}: the verdict is land or hold")
    if not re.fullmatch(indemma_libs.COMMIT, sha):
        raise ValueError(f"{ident}: name the SHA the review judged")
    if verdict == "land" and (standing := routes.hold_problem(row, reviewer, answers)):
        raise ValueError(f"{ident}: {standing}")
    if measured and not routes.has_number(measured):
        raise ValueError(f"{ident}: --measured needs the number")
    if git_missing(root, sha):
        raise ValueError(f"{ident}: this checkout holds no commit {sha}")
    review = {"reviewer": reviewer, "model": model, "day": day, "sha": indemma_libs.short(sha), "verdict": verdict, "check": names_of(check),
              "measured": measured, "remaining": remaining, "source": source}
    if row.get("landed") and task_index.canonical_stage(row.get("stage")) not in routes.WORKING:
        review["landed"] = row["landed"]
    if verdict == "hold":
        review["holders"] = list(dict.fromkeys([*routes.holders(row), reviewer]))
    elif routes.holders(row):
        review.update(held_by=routes.holders(row), answers=" ".join((answers or "").split()))
    review = {k: v for k, v in review.items() if v}
    review.update(topic={}, recorded_by=status_store.session().get("session") or "unregistered")
    if row["implementers"]:
        task_index.set_field(root, row, "implementers", row["implementers"])
    task_index.set_field(root, row, "review", review)
    if note:
        body = "".join(f"- {k}: {', '.join(v) if isinstance(v, list) else v}\n" for k, v in review.items() if k not in ("landed", "topic"))
        path = root / row["path"]
        path.write_text(path.read_text().rstrip("\n") + f"\n\n## Independent review {day} · {indemma_libs.short(sha)} · {reviewer}\n\n{body}")
    status_store.emit("review", {**status_store.place(root), "ticket": ident, "phase": "verdict", "verdict": verdict,
                                 "reviewed_sha": sha, "reviewer": reviewer}, root=root)
    row = task_index.fresh(root, row)
    if row.get("landed") and row.get("stage") in ("shots", "live"):
        return settled(root, row)
    gaps = routes.missing(root, row)
    if gaps:
        return routes.to_close(row, gaps)
    task_index.set_status(root, row, "done")
    return "done"


def git_missing(root: Path, sha: str) -> bool:
    if indemma_libs.named(sha):
        folder = indemma_libs.repo()
        return folder is None or indemma_libs.git(folder, "cat-file", "-e", f"{indemma_libs.bare(sha)}^{{commit}}").returncode != 0
    if task_index.git_out(root, "rev-parse", "--is-inside-work-tree").returncode:
        return False
    return task_index.git_out(root, "cat-file", "-e", f"{sha}^{{commit}}").returncode != 0


NOTE = re.compile(r"^## Independent review\n\nReviewer: (?P<reviewer>.+?), (?P<day>20\d\d-\d\d-\d\d)\. (?P<rest>.*)$", re.M)
NOTE_LIMIT = re.compile(r"\bonly\b|ownership rule|still (?:open|owed)|stays? open|needs the|subject to|on condition|new since|to fix|followed by", re.I)


def noted_review(root: Path, row: dict) -> dict:
    text = (root / row["path"]).read_text()
    found = list(NOTE.finditer(text))
    if not found:
        raise ValueError("no review note of 2026-12-22 to read")
    rest = found[-1]["rest"]
    sha = re.search(r"Judged SHA: ([0-9a-f]{7,40})\b", rest)
    said = re.search(r"Verdict: (.*?)(?: Original: (.*))?$", rest)
    if not sha:
        raise ValueError("its review note names no judged SHA")
    if not said or not said[2] or not re.match(r"(?:LAND|PASS|PASSED)\b", said[1]) or NOTE_LIMIT.search(said[1]):
        raise ValueError(f"its review note is no plain LAND or PASS ({said[1] if said else 'no verdict'})")
    named = land_stages.tests_of(text) if routes.section(text, "Validation") else []
    names = [n for n in named if routes.check_on_main(root, n)]
    return {"reviewer": found[-1]["reviewer"], "day": found[-1]["day"], "sha": sha[1], "verdict": "land", "check": names,
            "source": said[2].rstrip(".")}


def closing(root: Path, rows: dict, ids: list[str], notes: bool) -> list[tuple[str, list[str]]]:
    out = []
    for row in rows.values():
        if row["id"] not in ids if ids else (row["status"] in task_index.FINAL or not (row.get("landed") or row.get("review"))
                                             or task_index.canonical_stage(row.get("stage")) in routes.WORKING):
            continue
        if row["status"] in task_index.FINAL:
            out.append((row["id"], [f"nothing, it is {row['status']}"]))
            continue
        unread = ""
        if notes and not row.get("review"):
            try:
                row = {**row, "review": {**noted_review(root, row), **({"landed": row["landed"]} if row.get("landed") else {})}}
            except ValueError as error:
                unread = str(error)
        gaps = routes.missing(root, row)
        out.append((row["id"], [f"{g} ({unread})" if unread and g == "an independent review" else g for g in gaps]))
    return out


def apply(root: Path, rows: dict, batch: dict, model: str, reviewer: str | None = None,
          answers: str = "") -> list[str]:
    identity = status_store.session()
    caller = identity.get("session")
    if reviewer is None:
        reviewer = caller
    elif not isinstance(reviewer, str) or not EXTERNAL_REVIEWER.fullmatch(reviewer):
        raise ValueError("external reviewer must match external:<name>")
    identities = (caller, identity.get("harness_session"), reviewer)
    if not caller or not model.strip() or not isinstance(batch, dict) or not batch:
        raise ValueError("a fresh registered session, model and per-ticket review results are required")
    planned = []
    for ident, result in batch.items():
        row = rows.get(ident)
        if not row or not isinstance(result, dict):
            raise ValueError(f"{ident}: invalid ticket or review")
        expected = prepare(root, row)
        if set(row["implementers"]).intersection(identities):
            raise ValueError(f"{ident}: the implementer may not review their own work")
        if any(result.get(k) != expected[k] for k in ("scope", "landed", "topic", "ticket")):
            raise ValueError(f"{ident}: stale review, prepare again")
        checks = result.get("checks")
        if not isinstance(checks, dict) or set(checks) != set(expected["checks"]):
            raise ValueError(f"{ident}: review every criterion")
        failed = []
        for key, check in checks.items():
            if (not isinstance(check, dict) or check.get("criterion") != expected["checks"][key]["criterion"]
                    or check.get("verdict") not in ("pass", "fail") or not isinstance(check.get("evidence"), str)
                    or not check["evidence"].strip()):
                raise ValueError(f"{ident} {key}: unchanged criterion, pass or fail and specific evidence required")
            if check["verdict"] == "fail":
                failed.append(key)
        if not failed and (standing := routes.hold_problem(row, reviewer, answers)):
            raise ValueError(f"{ident}: {standing}")
        planned.append((row, result, failed, names_of(result.get("named_check") or [])))
    messages = []
    for row, result, failed, names in planned:
        review = {"reviewer": reviewer, "model": model, "day": time.strftime("%Y-%m-%d"), "scope": result["scope"],
                  "sha": row["landed"].split()[0], "verdict": "land", "landed": row["landed"], "check": names,
                  "topic": {k: c["criterion"] for k, c in result["checks"].items() if k.startswith("topic-")},
                  "recorded_by": caller, "checks": {k: [c["verdict"], " ".join(c["evidence"].split())] for k, c in result["checks"].items()}}
        path = root / row["path"]
        with path.open("a") as out:
            out.write(f"\n## Independent review {review['day']} · {result['landed']} · {model} · {reviewer}\n\n")
            for key, (verdict, evidence) in review["checks"].items():
                out.write(f"- {key} {verdict} · {evidence}\n")
        if failed:
            task_index.return_to_backlog(root, row)
            task_index.set_field(root, row, "review", {**review, "verdict": "hold",
                                                       "holders": list(dict.fromkeys([*routes.holders(row), reviewer]))})
            state = "open · failed " + ", ".join(failed)
        else:
            if routes.holders(row):
                review.update(held_by=routes.holders(row), answers=" ".join((answers or "").split()))
            task_index.set_field(root, row, "review", review)
            state = settled(root, row)
        messages.append(f"{row['id']}: {state}")
    return messages


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("list")
    author = commands.add_parser("attribute")
    author.add_argument("id")
    author.add_argument("--session", required=True)
    commands.add_parser("prepare").add_argument("ids", nargs="+")
    check = commands.add_parser("observe")
    check.add_argument("id")
    check.add_argument("method", choices=routes.OBSERVED)
    check.add_argument("--landed", required=True)
    check.add_argument("--evidence", required=True)
    check.add_argument("--failed", action="store_true")
    review = commands.add_parser("apply")
    review.add_argument("file", type=Path)
    review.add_argument("--model", required=True)
    review.add_argument("--reviewer", default=None)
    review.add_argument("--answers", default="", help="how another reviewer's standing HOLD was met")
    single = commands.add_parser("record", help="the one review before landing, or a review an old ticket already had")
    single.add_argument("id")
    single.add_argument("--reviewer")
    single.add_argument("--model", default="")
    single.add_argument("--builder", default="", help="who built it, where the record does not say")
    single.add_argument("--day", default=time.strftime("%Y-%m-%d"))
    single.add_argument("--sha", help="the commit the review judged, indemma-libs:SHA for one of the shared libraries")
    single.add_argument("--verdict", type=str.lower, choices=("land", "hold"))
    single.add_argument("--check", default="", help="the test_*.py, *_smoke or indemma-libs:TestName that proves the fix, commas between several")
    single.add_argument("--measured", default="", help="PERF, or BAKE for speed: the measured number, before and after")
    single.add_argument("--remaining", default="", help="what of the ticket this work leaves undone")
    single.add_argument("--answers", default="", help="how another reviewer's standing HOLD was met")
    single.add_argument("--source", help="the review file or board message")
    single.add_argument("--from-note", action="store_true", help="read the `## Independent review` note of 2026-12-22")
    ready = commands.add_parser("closing", help="read only: every landed ticket still open, `closes` or what is missing")
    ready.add_argument("ids", nargs="*")
    ready.add_argument("--notes", action="store_true", help="as if every plain review note of 2026-12-22 were recorded")
    args = parser.parse_args()
    root = task_index.ROOT
    if args.action in ("list", "prepare", "closing"):
        records.fresh(root)
        act(args, root)
        return
    with records.write(f"ticket_review.py {args.action} {getattr(args, 'id', '') or getattr(args, 'file', '')}", root):
        act(args, root, parser)


def act(args, root: Path, parser: argparse.ArgumentParser | None = None) -> None:
    rows = task_index.by_id(task_index.load(root))
    try:
        if args.action == "list":
            for row in routes.waiting(rows.values()):
                print(row["id"], row.get("landed"), row.get("stage_note"))
            return
        if args.action == "prepare":
            print(json.dumps({i: prepare(root, rows[i]) for i in args.ids}, indent=2, ensure_ascii=False))
            return
        if args.action == "closing":
            found = closing(root, rows, rows.all_current(args.ids), args.notes)
            for ident, gaps in found:
                print(f"{ident}\t{'missing: ' + '; '.join(gaps) if gaps else 'closes'}")
            print(f"{sum(not gaps for _, gaps in found)} of {len(found)} close")
            return
        if args.action == "record":
            given = {k: getattr(args, k) or "" for k in ("reviewer", "day", "sha", "verdict", "source", "check", "measured", "remaining", "model", "builder", "answers")}
            given = portable(given, root)
            if args.from_note:
                given = {**{k: v for k, v in given.items() if v}, **noted_review(root, rows[args.id]),
                         **({"check": args.check} if args.check else {})}
            print(f"{args.id}: {record(root, rows[args.id], **given, note=not args.from_note)}")
            return
        if args.action == "attribute":
            row = rows[args.id]
            if (not args.session.strip() or not row.get("landed")
                    or row["status"] in task_index.FINAL or row.get("stage") not in ("shots", "live")):
                raise ValueError("name the implementing session of a landed ticket awaiting verification")
            task_index.set_field(root, row, "implementers", sorted(set(row.get("implementers", [])) | {args.session.strip()}))
        elif args.action == "observe":
            print(observe(root, rows[args.id], args.method, args.landed, args.evidence, args.failed))
        else:
            print("\n".join(apply(root, rows, json.loads(args.file.read_text()), args.model, reviewer=args.reviewer,
                                  answers=args.answers)))
    except (ValueError, KeyError, OSError) as error:
        if parser is None:
            raise
        parser.error(str(error))


if __name__ == "__main__":
    main()
