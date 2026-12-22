---
id: "FIX.1243"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The Guardroom (103155) arched doorway shows its door instead of standing empty"}
topic_plan: "self"
fast_check: "Focused door-presence smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "9e386b9f3cf5 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 3c01a9e4 (Antigravity subagent)", "day": "2026-12-19", "sha": "9e386b9f3c", "verdict": "land", "check": ["way_object_rows_smoke", "way_object_smoke"], "source": "reviewer's own transcript, Antigravity session 3c01a9e4 (verdict PASS); it judged the diff of 9e386b9f3c, compared line by line on 2026-12-22", "landed": "9e386b9f3cf5 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["07a002b3eb12eb93254720d296a07abb"]
stage: "shots"
stage_note: "waits for the picture from its request's camera, table picture-orders-1222.md"
---

# FIX.1243 — The Guardroom (103155): its door is missing, the arched doorway stands empty
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 103155 The Guardroom: "Door is missing" (request 07a002b3eb12eb93254720d296a07abb, picture <keep>/finds/request-pictures/07a002b3eb12eb93254720d296a07abb.webp: the guardroom's arched doorway standing open with no door leaf in it).
Outcome: A way whose record says it has a door shows its leaf in the doorway. Root class: find why 103155's door has no leaf (the way record has no door, the leaf drawer drops it, or the leaf is hidden by a cover) and fix at that writer; a census of door ways with no drawn leaf.
Depends on: FIX.794 (one way record and one drawer per exit); FIX.907 (a door in a wall never laid).
Constraints: ADR 0212; ADR 0303 (a room's look says its door).

Fact and owner: to look up (`tools/facts.py who way.leaf`) when work starts.

## Acceptance

- 103155: its door stands in the doorway.
- A census over the release world: every way with a door draws a leaf (count 0 without).

Capture rooms: 103155

## Validation

The census; picture of 103155 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 07a002b3eb12eb93254720d296a07abb (2026-12-17 21:08, the user's install) | 103155 The Guardroom | "Door is missing" | <keep>/finds/request-pictures/07a002b3eb12eb93254720d296a07abb.webp | the guardroom's arched doorway standing open with no door leaf in it |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Independent review 2026-12-19 · 9e386b9f3c · fresh reviewer 3c01a9e4 (Antigravity subagent)

- reviewer: fresh reviewer 3c01a9e4 (Antigravity subagent)
- day: 2026-12-19
- sha: 9e386b9f3c
- verdict: land
- check: way_object_rows_smoke, way_object_smoke
- source: reviewer's own transcript, Antigravity session 3c01a9e4 (verdict PASS); it judged the diff of 9e386b9f3c, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 07a002b3eb12eb93254720d296a07abb (<keep>/finds/remote/records), room 103155, camera pose 4835:1.69:512:273.1:-3.6, field of view 72. Picture missing: no passed picture of the whole room from this camera on or after the landing 9e386b9f3cf5 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 07a002b3eb12eb93254720d296a07abb)
