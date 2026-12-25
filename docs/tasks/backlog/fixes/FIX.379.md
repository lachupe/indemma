---
id: "FIX.379"
kind: "fix"
status: "done"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.379"]
landed: "22cdb4efee38 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "fresh reviewer of the dam", "model": "opus", "day": "2026-12-24", "sha": "22cdb4efee38", "verdict": "land", "check": ["test_water_held_updown.py"], "source": "<storage>/topics/bugfixing-1223/review-379.md, three rounds", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "22cdb4efee38 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.379 — Dam on the Greyflood: up/down and west both lead to water, bridge-and-below heights wrong (MAPEDIT.405)
## Goal and scope

On Top of a Dam 11251 (241,-170) and the rooms east are linked up/down; west leads into water and down also leads to water. Analyse as a dam with water on both sides at different heights (bridge-and-below relation), and the water heights of the river there (FEAT.184).

From the in-game requests MAPEDIT.405 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- The dam stands above the water on both sides; its up/down and west ways reach their rooms at believable heights.
- Up or down ways between two water rooms keep their step where the rooms' words tell of a fall or a dam. Streams that only slope
  (the Naragul, 16454-16472 and 16473-16474) and dives may keep a `water` row in heights.json (Bugfixing session, 2026-12-24).
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

Named checks: a new test: test_water_held_updown.py (to be written by the fix: two rooms joined up or down keep their step even when water holds both floors; heights.json lists no `water` reason in unmet).

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

Epic: FEAT.272 (exits down and up), 2026-11-17

Finding 2026-12-01 (map-edit worker, branch mapedit/land-200-200-1201): the cause is a rule, not this dam alone. The water's
level holds both rooms' floors, and the height story lets that win over the up/down exit: heights.json `unmet` lists
11251 -> 11252 down, need 3.6, got 0.0, why `water` (both at 0.35; the pool 11250 west at -3.6, while the user says
"This room and western are on one height, eastern room (down one) is below"). Map-wide 11 `water` rows (875, 4332, 6786,
7457, 11251, 12353 (MAPEDIT.772), 16426, 16454, 16473, 21473, 21858). Source: bake/story.py story_finish() why_of() and
the water-held floors it reports; the fix belongs in the water/story solve (a fall between water rooms joined up/down
keeps its step). Needs an Opus rule worker and a bake.

## State 2026-12-17 (old-bugs pass, batch 4): still open, skipped (rule across the water and height solve)

Today's bake (heights.json, landing worktree, 2026-12-17) still lists 11251 -> 11252 down, need 3.6, got 0, why `water`; 12 `water`
rows map-wide (4332, 4950, 6786, 7457, 11251, 12353, 16426, 16454, 16473, 18522, 21473, 21858). The 2026-12-01 finding holds: the
water level holds both floors and wins over the up/down step in the height story (bake/story.py why_of). Needs one rule worker on
the water/story solve and a bake; not a small fix.

## Capture

Capture rooms: 11251, 11252
Look from the west at the dam and the water on both sides; look down at the room below.

## Map-edit package 2026-12-21

Eleven pairs of rooms in `heights.json` stand as `unmet` with the reason `water`: 4332-17750, 4950-4979, 6786-18161, 11251-11252, 12353-12354, 16426-16444, 16454-16472, 16473-16474, 18522-18518, 21473-21474, 21858-21857. The last one stands the wrong way up (-1.65). The dam 11251 (MAPEDIT.405) and the falls 12353 (MAPEDIT.772) are two of them. 18522-18518 is almost met (2.484 of 2.5).
Cause, read: `bake/land/room_reaches.py` joins water rooms within SAME_LEVEL into one reach unless a fall is named. An up or down exit does not name one. This agrees with the finding already in this ticket.
Acceptance: an up or down way between two rooms of water is a fall of one step unless a hand fact gives its drop, and no `unmet` row with the reason `water` is left between two water rooms. 16426-16444 (MAPEDIT.320) has a hand fall in the map-edit package of 2026-12-21; it should hold without it too.

Capture lines: `dam:11251:orbit:270:0.5:50`, `falls-ledge:12353:orbit:180:0.5:40`

## Note 2026-12-24

Review 2026-12-24 at 547ed00c8e: hold. Rework running: 11275 would stand above 11273 downstream; the unmet reading counts the drop less the top's rise; the Naragul pairs (16454-16472, 16473-16474) are streams by their words, no falls; the pool west of the dam (11250) must stand at the dam's height by the user's words. Needs a bake.

## Independent review 2026-12-24 · 22cdb4efee38 · fresh reviewer of the dam

- reviewer: fresh reviewer of the dam
- model: opus
- day: 2026-12-24
- sha: 22cdb4efee38
- verdict: land
- check: test_water_held_updown.py
- source: <storage>/topics/bugfixing-1223/review-379.md, three rounds
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Ready for the bake after 2026-12-24's: fix/379-dam-water-step-b-1224 @ 22cdb4efee38d63727692a60dfc939c02f960706, review LAND. Meadow 11409 raised by hand to 0.9 (HS.1087), decided by the Bugfixing session from the user's "This room and western are on one height". The older named check "no water reason in unmet" is replaced by the acceptance of today. Merge: keep both sides in data/overlays/heights_hand.json. What the bake must show and the pictures to take: end of storage/topics/bugfixing-1223/review-379.md. The user has not seen it yet.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
