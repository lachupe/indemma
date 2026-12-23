---
id: "FIX.1430"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "The board shows planned, handed-over and not handed-over branches from commits, plan events and requests"}
topic_plan: "self"
fast_check: "tests/test_status_landings.py"
deep_check: "tests/test_status_board.py, test_status_page.py, test_landing_kind.py"
landed: "34b75e20df3f 2026-12-22"
landed_work: "34b75e20df3f"
prove_by: "test_landing_kind.py,test_status_board.py,test_status_landings.py,test_status_page.py"
implementers: ["Orga", "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_status_landings.py", "test_status_board.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "34b75e20df3f 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1430 — The status board shows where every unlanded branch is: planned, handed over or not handed over
## Goal and scope

Request: the user, 2026-12-22: "sessions dont know that landing is possible? Or does the board not show all branches?"
Outcome: Landings shows the coordinator's plan, every hand-over that names a commit, and the branches nobody handed over;
its first line says whether landings are open, why and what to send. No change to how packages run.
Constraints: ADR 0366 (the board is the channel), ADR 0421 (bake windows), FEAT.713 (a light page, folded lists).

Fact and owner: new: landing.place, tools/status_landings.py:where

## Acceptance

- `tools/status.py plan` writes the planned packages; the terminal and the page show them with owner, tickets and "tip moved since"; a branch leaves the plan once its commit is on main.
- Only a positive PLEASE LAND / LAND PLEASE that names a branch and one of its commits is a hand-over; a newer commit replaces an older one. Any other request that names branch and commit stands in its own group "named in a request, read it" with an excerpt, outside the Waiting count.
- Branches with commits in the last 48 hours in no plan, package or hand-over are listed folded; one inside a taken branch is named there.
- `tools/status.py landings` sets and shows open or closed, why and what to send.

## Validation

tests/test_status_landings.py, test_status_board.py, test_status_page.py, test_landing_kind.py.

## Decisions and evidence

Cause: the Waiting list came only from messages with the request flag and the exact words "PLEASE LAND branch @ SHA" where
the SHA was the pushed tip. The `handover` event of handover_check.sh never fed it. Nothing held the coordinator's plan.
`WITHDRAW BRANCH @ SHA` takes a hand-over back (a session wrote that on 2026-12-22 and the old rule could not read it).
PLEASE LAND without the request flag counts too: several of the day's hand-overs came that way.

First independent review 2026-12-22: FIX FIRST. The order "whatever the words around it" was wrong and Orga corrected it
(acceptance line 2). Also changed: withdrawal by commit in several forms, withdrawn and blocked marks in the plan, landed
and in-package decided by commit, rewritten commits, the count of older branches, one package per branch, the bake label
of the commit taken, option errors, and the skill line (it says when and what to send, never which checks).

Second review 2026-12-22: FIX FIRST. Orga's principle: nothing is guessed away and nothing is silent. A waiting or planned
row says "later message names it, read ID" and a waiting one "has a condition, read ID"; the parser no longer drops a
hand-over for its words, only for a negated or announced PLEASE LAND.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch fix/board-shows-queue-1222 @ 34b75e20df
Implemented: tools/status_landings.py, the commands plan and landings, terminal, page, manual, skills
Validation: the Python tests above, test_status_topic, test_status_followup, test_fact_owners and test_handover_check pass; live data read-only
Next action: third independent review, then the landing; restart the board service and enter the plan afterwards
Blockers / unverified: no landing gate (frozen), no browser look at the page

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_status_landings.py, test_status_board.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
