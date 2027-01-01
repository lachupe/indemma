---
id: "FIX.2477"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["72b0db2c5aeebc550cb485eb93042cdb", "b73a1553268fdf7d6a7f0a0e0018c0dd", "54491033a501a02f3f5cbf9b192ae355"]
landed: "d6cb3c1ec384 2027-01-01"
review: {"reviewer": "aed84b773c8389efd", "model": "opus", "day": "2026-12-31", "sha": "ec892500406c", "verdict": "land", "check": ["test_edges_door_look.py"], "remaining": "stand-in row for the carved leaf before landing; bake edges; then look at 3769 north and 3773 south", "source": "<storage>/topics/town-reports-1231/REVIEW-doors.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "d6cb3c1ec384 2027-01-01"}
stage: "live"
stage_note: "Missing to close: the rest of the work: stand-in row for the carved leaf before landing; bake edges; then look at 3769 north and 3773 south; the builder's name, to know the review is independent (ticket_review.py attribute FIX.2477 --session=NAME); the picture check (the request stores a camera)"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
---

# FIX.2477 — A found door in a stone wall has the wall's own stone and a plain brown back
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request, the user in the game, 2026-12-31

17857 west: "stonedoor?". 3769 north: "again, stonedoor? But it does not look like one, if its just same texture". 3773 south, the same door from inside: "back side is very plain". 3773 says "The entrance is secured by a large oakdoor, covered with detailed carvings". Both ways carry the hidden flag: before it is found nothing may hint at the door. Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Independent review 2026-12-31 · ec892500406c · aed84b773c8389efd

- reviewer: aed84b773c8389efd
- model: opus
- day: 2026-12-31
- sha: ec892500406c
- verdict: land
- check: test_edges_door_look.py
- remaining: stand-in row for the carved leaf before landing; bake edges; then look at 3769 north and 3773 south
- source: <storage>/topics/town-reports-1231/REVIEW-doors.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Stand-in rows in

Both leaves' rows are on integration/town-bake-1231 @ 0f26462076e90a62c9f84feaf513248907f6929a, which joins the Fornost objects, the found doors and Small Cove for the next planned bake. 467 Python tests pass there; the smokes have not run.
