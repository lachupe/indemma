---
id: "FIX.944"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/layout"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.944 — A squeezed miniature room keeps its walls: Under the Barn 18762 drawn 0.19 x 0.096 cell
## Goal and scope

Found judging the FIX.934 development pictures (storage verify new-1205b, 18762 S, main c55264ec7). Under the Barn (18762, a cellar under
the Decaying Barn 18761) is drawn 0.19 x 0.096 cell: a squeezed miniature room. Its north and south lines stand 0.1 cell apart, so the
side stage's one stone course (FIX.934 slice 1d joined the two lines; before it two courses lay on one place) runs across the cellar's
own floor, and from inside the south side is open to the yard. The class: a room the layout squeezes thinner than a wall course is deep;
its walls cannot stand inside it. The user: "refactor, not per-case fixes".

Fact and owner: room.rect_python (bake/rect_points.py:rect_of, the drawn rectangle the side stage reads; the layout that squeezes it is to be found) and side.stretch_owner (side_stretches.plan()).

## Acceptance

- No room is drawn thinner than a closing course's depth on a side that lays one (a layout rule, or the course sits outside the room: one
  rule, not a room list); a census or contract test counts such rooms and only falls.
- 18762 from inside: closed on every side, floor clear of stones.

## Validation

tools/place_walls_census.py --stretches (one_floor, double, inside_apart); test_side_stretches; a view of 18762 facing south after the bake.

Named checks: tests/test_side_stretches.py and tests/test_side_stretches_census.py assert that no room is drawn thinner than a closing course's depth on a side that lays one.

## Decisions and evidence

FIX.934 slice 1d (w12b-STATE.md): the doubles 18762:north|/south| lay 0.1 cell apart (lines y -238.56/-238.66). Picture:
<storage>/verify/new-1205b/pics/FIX_934_building_doors_and_thin_rooms__18762S-*.png.

## Handoff / resume

Updated: 2026-12-05
Commit: none
Implemented: nothing yet
Validation: none
Next action: find which layout step squeezes 18762 to 0.096 cell and list every room drawn thinner than a course's depth.
Blockers / unverified: none

## Capture

Capture rooms: 18762
Look from the south from inside the cellar.
## State 2026-12-17 (old bugs batch 21)

18762 is no longer a squeezed miniature. FIX.380 (ADR 0406, the user 2026-12-16: a squeezed space entered up or down is
an instance) made the Decaying Barn an instance frame (`space:decaying-barn`): place_walls_census on today's main draws
18762 on a full cell, rect [365, -238, 366, -237] in the frame, and closes all four sides with its kit's wall, gap 0
(`--rooms=18762,18761`). `--stretches` finds no 18762 pair (double 0 over the map). The class (other miniatures drawn
thinner than a course) is left by the same decision: no general rule over the 200+ miniatures, too-small ones (Fornost,
possibly Hobbiton) stay open under FIX.380.
Picture wanted on today's main: 18762 eyes facing south (and north): closed on every side, floor clear of stones.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
