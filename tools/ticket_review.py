#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import time
from pathlib import Path

import land_stages
import records
import status_store
import task_index
import verification_routes as routes

EXTERNAL_REVIEWER = re.compile(r"^external:[A-Za-z0-9._-]{2,40}$")


def current(root: Path, row: dict) -> None:
    issue = routes.readiness(root, row, (root / row["path"]).read_text())
    if issue or row["status"] in task_index.FINAL or row.get("stage") != "live" or row.get("blocked_on"):
        raise ValueError(f"{row['id']}: {issue or 'not awaiting checks'}")
    if not row.get("landed") or task_index.landed_problem(root, row):
        raise ValueError(f"{row['id']}: check out the landing first")


def observe(root: Path, row: dict, method: str, sha: str, evidence: str, failed: bool) -> str:
    current(root, row)
    waiting = routes.pending(row)
    if not waiting or method != waiting[0] or method not in routes.OBSERVED:
        raise ValueError(f"{row['id']}: expected {waiting or 'review'}")
    if not evidence.strip() or sha != row["landed"].split()[0]:
        raise ValueError("name the current landed SHA and the result with its evidence")
    if failed:
        task_index.return_to_backlog(root, row, f"\n## Verification {sha} failed\n\n{method} · {' '.join(evidence.split())}\n")
        return "open"
    passed = {**row.get("checked", {}), method: {"condition": row["verification"][method],
              "landed": row["landed"], "evidence": " ".join(evidence.split())}}
    task_index.set_field(root, row, "checked", passed)
    updated = {**row, "checked": passed}
    stage, note = routes.destination(updated)
    if routes.review_ready(updated):
        note = routes.await_review(row)
    task_index.set_stage(root, updated, stage, note=note)
    if stage == "shots":
        land_stages.queue_quietly([row["id"]], sha, time.strftime("%Y-%m-%d"))
    return note


def prepare(root: Path, row: dict) -> dict:
    current(root, row)
    if not routes.proof_matches(root, row) or not row.get("implementers"):
        raise ValueError(f"{row['id']}: missing proof or implementing session")
    if "visual" in row["verification"]:
        import finds
        finds.check_after_pictures(row)
    checks = routes.requirements(root, row, (root / row["path"]).read_text())
    return {"scope": routes.fingerprint(root, row), "landed": row["landed"], "ticket": row["path"],
            "topic": row["topic_plan"], "checks": {k: {"criterion": v, "verdict": "", "evidence": ""}
                                                  for k, v in checks.items()}}


def apply(root: Path, rows: dict, batch: dict, model: str, reviewer: str | None = None) -> list[str]:
    if reviewer is None:
        identity = status_store.session()
        reviewer = identity["session"]
        identities = (reviewer, identity.get("harness_session"))
    else:
        if not isinstance(reviewer, str) or not EXTERNAL_REVIEWER.fullmatch(reviewer):
            raise ValueError("external reviewer must match external:<name>")
        identities = (reviewer,)
    if not reviewer or not model.strip() or not isinstance(batch, dict) or not batch:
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
        planned.append((row, result, failed))
    messages = []
    for row, result, failed in planned:
        review = {"reviewer": reviewer, "model": model, "day": time.strftime("%Y-%m-%d"), "scope": result["scope"],
                  "topic": {k: c["criterion"] for k, c in result["checks"].items() if k.startswith("topic-")},
                  "checks": {k: [c["verdict"], " ".join(c["evidence"].split())] for k, c in result["checks"].items()}}
        path = root / row["path"]
        with path.open("a") as out:
            out.write(f"\n## Independent review {review['day']} · {result['landed']} · {model} · {reviewer}\n\n")
            for key, (verdict, evidence) in review["checks"].items():
                out.write(f"- {key} {verdict} · {evidence}\n")
        if failed:
            task_index.return_to_backlog(root, row)
            state = "open · failed " + ", ".join(failed)
        else:
            task_index.set_field(root, row, "review", review)
            updated = {**row, "review": review}
            if "test" in row["verification"]:
                task_index.set_status(root, updated, "done")
                task_index.set_stage(root, updated, "none")
                state = "done"
            elif "visual" in row["verification"]:
                task_index.set_stage(root, updated, "user", pictures=row["visual_proof"]["pictures"],
                                     note="Visual checks and independent review passed")
                state = "user"
            else:
                state = "reviewed · ask-user requires a dated decision (ADR 0294)"
                task_index.set_stage(root, updated, "live", note=state)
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
    args = parser.parse_args()
    root = task_index.ROOT
    if args.action in ("list", "prepare"):
        records.fresh(root)
        act(args, root)
        return
    with records.write(f"ticket_review.py {args.action} {getattr(args, 'id', '') or getattr(args, 'file', '')}", root):
        act(args, root, parser)


def act(args, root: Path, parser: argparse.ArgumentParser | None = None) -> None:
    rows = {r["id"]: r for r in task_index.load(root)}
    try:
        if args.action == "list":
            for row in routes.waiting(rows.values()):
                print(row["id"], row.get("landed"), row.get("stage_note"))
            return
        if args.action == "prepare":
            print(json.dumps({i: prepare(root, rows[i]) for i in args.ids}, indent=2, ensure_ascii=False))
            return
        if args.action == "attribute":
            row = rows[args.id]
            if (not args.session.strip() or "verification" not in row or not row.get("landed")
                    or row["status"] in task_index.FINAL or row.get("stage") not in ("shots", "live")):
                raise ValueError("name the implementing session of a landed ticket awaiting verification")
            task_index.set_field(root, row, "implementers", sorted(set(row.get("implementers", [])) | {args.session.strip()}))
        elif args.action == "observe":
            print(observe(root, rows[args.id], args.method, args.landed, args.evidence, args.failed))
        else:
            print("\n".join(apply(root, rows, json.loads(args.file.read_text()), args.model, reviewer=args.reviewer)))
    except (ValueError, KeyError, OSError) as error:
        if parser is None:
            raise
        parser.error(str(error))


if __name__ == "__main__":
    main()
