---
id: "FIX.1460"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "6a7d2a146918 2026-12-22"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_closing_tools.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "6a7d2a146918 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1460 --session=NAME)"
implementers: ["session of commit c4848830d7, name not recorded"]
---

# FIX.1460 — The closing tools read the kept finds when started as commands, and know the shared C++ libraries
## Goal and scope

Request: Orga (coordinator), 2026-12-22, after the links of the landed tickets were written.
Outcome: the closing tools read the kept finds however they are started; dropping a ticket's link leaves no request id of it in the note; work in the shared C++ libraries closes on their suite and their commit.
Constraints: ADR 0521 (the library part is the coordinator's decision), ADR 0400.

Fact and owner: no registry fact (process tools); the owners are tools/request_cameras.py and tools/indemma_libs.py.

## Acceptance

- land_stages.py and ticket_review.py, started as commands, find a linked request's camera.
- After --drop-request of a ticket the record names none of that ticket's requests.
- A named check indemma-libs:TestName counts only when that suite is registered on indemma-libs' main, and a landing there only when the commit is on that main.
- A ticket with work here (a working stage or a landing in this repository) never lands by the libraries, and their suite counts for a landing here only beside a check from here.
- The landing holds the newest commit on their main that names the ticket.
- Without the libraries' checkout or a fetch the answer is unknown and the ticket stays open.

## Validation

test_closing_tools.py, test_closing_rule.py, test_request_cameras.py

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch fix/closing-tools-1222
Next action: an independent review, then the landing. Then, as their work reaches the libraries' main, land_stages.py libs for the tickets among FIX.1330, 1332, 1333, 1335, 1336 and 1406 that have no work here, after a release. FIX.1331 has landed here and needs a review naming both checks; FIX.1440 is a client ticket.
Blockers / unverified: a ticket whose request stores a camera stays open when it landed only in the libraries, because its pictures are compared with this repository's main.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_closing_tools.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
