---
id: "FIX.1580"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "room_entrances_smoke green on main's map"}
topic_plan: "self"
fast_check: "tests/room_entrances_smoke.gd"
deep_check: "landing gate"
implementers: ["4bda539e-949c-4e9a-bdae-ecdf05800a6b", "Fix 1580 and 1556"]
closed: "2026-12-23"
superseded_by: "FIX.1583"
---

# FIX.1580 — Room 10140 window holds six spaces no room wants (room_entrances_smoke red on main)
## Goal and scope

Request: room_entrances_smoke, red on main c63e3ed04 (rented machine, 2026-12-23): 'room 10140 window holds six spaces no room wants'.
Outcome: A settled window holds only the spaces its rooms, near or far, want.
Depends on: none
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At a portal room, a side-door room and a room inside a space, the settled window holds no space that no room it holds wants (tests/room_entrances_smoke.gd).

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

## Red on main 2026-12-23

Test: tests/room_entrances_smoke.gd. Red on main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84). Failing: room 10140 window holds six spaces no room wants. FIX.1313 (done) added this check.

## Cause 2026-12-23

A race in the test, not in the window. The window keeps a far room's spaces until MapWindow.follow_far() has renewed the far rooms, on a later frame; the smoke waited for drawn_whole(), which does not wait for that, where settled() does (not _far_stale). On a quick machine the last place's six spaces were still held. Already mended by 5a1699d21b on fix/print-room-surround-1223 @ afdae6206c (FIX.1583, reviewed, handed over, in land/small-fixes-1223): the smoke waits for settled(). Main 40913fddfe ran green once, red on other runs: it depends on timing. Nothing is built here; closes when that branch lands.

## Proof 2026-12-23

room_entrances_smoke green on fix/print-room-surround-1223 @ afdae6206c (rented machine, storage/rented/results/fix-print-room-surround-1223-1223-211944-2975312 on arch), the reviewed tip that waits to land.

## Superseded 2026-12-23 by FIX.1583

Cured by commit 5a1699d21b, which landed with FIX.1583 (f1aa9ba769a0) and names no Fixes: FIX.1580, so this ticket has no landing of its own. FIX.1583 carries the whole ask: its independent review (land at afdae6206c13) names room_entrances_smoke, and that smoke passed on main 76182e72ec91. The red was a race in the test, not spaces left in the window; nothing remains to build.
