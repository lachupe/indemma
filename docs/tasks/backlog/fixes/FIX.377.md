---
id: "FIX.377"
kind: "fix"
status: "done"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.377 — Goat trail zigzag ledge goes back up the same way, then drops without a ledge (MAPEDIT.348)
## Goal and scope

At Bottom of a Goat Trail 110245 (216,-89) the ledge up zigzags: the zig goes up, the zag returns the same way, then the trail drops without a ledge. Check how the ledge/stair way is added and rendered.

From the in-game requests MAPEDIT.348 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- The goat trail climbs as one continuous zigzag to its upper room, no drop without a ledge.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

Named checks: tests/test_ledge_courses.py and zigzag_ledge_smoke assert that the lanes of a ledge course rise and never stack on one another in plan.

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

## State 2026-12-17 (old-bugs pass, batch 4): still open, diagnosed, skipped (needs a design call)

Reproduced in today's bake (data/world/ledges.json of 2026-12-17): the course 110245 -> 110346 has two lanes, foot 5.13, top 9.56;
lane 2 runs back over lane 1 in plan (at the same `across` the two lanes stand 0.04-0.12 apart along the face, 2.2 apart in height).
Map-wide 35 of the 48 shipped courses have lanes stacked like that (plan distance under 1 unit per unit of height between lanes).
Cause: `bake/ways/ledge_course.py` `zigzag()` / `tread()` (GD twin tools/found_gd/ground/ground_ledges.gd) put each tread where the
land reaches its height along the up line; on a steep face every height is found at the same spot, so the lanes stack. The notch
(`bake/surface/surface_blades.py` `notch_ledges`, flat NOTCH_FLAT 2.0 into the face, then NOTCH_WALL 4.0 a unit) of the lower lane
then cuts away the ground of the upper one, and the client seats the course on the land (`seated()`): lane 2 comes back along lane 1
at lane 1's height and the course ends in a jump to the top: the user's "zag goes exactly same way back up ... then a drop without
ledge". `seated_whole()` accepts it because it checks only the stretches' steepness, not that the heights rise. Synthetic repro on a
sheer cut (2-unit land grid, plan + notch + seat): old planner: whole and seated_whole true, seated lane 2 falling from 2.2 to 1.1.
Tried: keeping lanes apart along the face by NOTCH_FLAT + lane_rise / NOTCH_WALL (lane 2 then 2.7 units in): on the bake's 2-unit
land grid the notch cannot hold two terraces that close (seated heights 4.9 -> 3.8 on a lane planned 3.2 -> 6.0), so the course
is no longer whole and seat_queue would draw a ladder. Reverted; not committed.
Choices for the coordinator/user (a visible change at about 35 places): (1) a ledge on a steep face built as its own mesh or with
lanes far enough apart for the land grid (a planner and notch design), or (2) `seated_whole()` also requires the seated heights
never to fall, so these 35 become ladders until (1). Either needs a bake.

## Capture

Capture rooms: 110245
Look from the south at the ledge up the goat trail.

## Map-edit package 2026-12-21

MAPEDIT.348, 110245 east, is this ticket's room; nothing was changed by hand. The user, 2026-11-07: "there is like zig, but zag goes exactly same way back up".

Capture lines: `m348:110245:side:east`

## Sweep 2026-12-24

The fault is gone in today's data: data/world/ledges.json (bake 2026-12-24 00:30) has 110245 to 110346 as one lane rising 6.321 to 9.883, and none of the 121 courses falls on its way up (rule test 34a0e8dd9e; the cause went with FIX.1305). Left: a look at 110245 east. <storage>/topics/bugfixing-1223/sweep-oldest-50.md

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
