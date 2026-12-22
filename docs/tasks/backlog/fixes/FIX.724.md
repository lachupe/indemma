---
id: "FIX.724"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b1114585f423 2026-12-04"
asked_user: "2026-12-08 b1114585f423 ee8b10611251ae3f the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
closed: "2026-12-12"
---

# FIX.724 — An instance's way-out ground plate is laid on every storey (instance_surround way_out ignores the entrance's storey)
## Goal and scope

Found by the MAPEDIT.1287 rework (2026-11-30): a loose flat pale-green plate stands west of the Obsidian Room 13414 (Hall of
Celebration) over the void. It is the instance's way-out ground (`instance_surround.gd` `way_out()`), drawn outside the
entrance A Crude Stone Shelter 13419, south toward the front 13420. `way_out()` never checks the entrance's storey, so
the plate is also laid on storey -1 at storey 0's height, where nothing stands under it. Owned path:
src/runtime/rooms/instance_surround.gd (way_out) and its test.

## Acceptance

- The way-out ground is laid only on the entrance room's own storey.
- A test: an instance whose entrance is on storey 0 with rooms on storey -1 gets no way-out plate on storey -1.
- MAPEDIT.1287's after picture (orbit over 13414) shows no loose plate.

## Validation

Unit/smoke test for way_out; quick_gate; an off-screen orbit of 13414 after the landing bake.

## Decisions and evidence

Picture: <storage>/tmp/shots-s1129q/cmp/me-13414.png (after, right half). Blocks MAPEDIT.1287.

## Handoff / resume

Updated: 2026-11-30 CET
Implemented: nothing yet
Next action: limit way_out() to the entrance's storey, with a test
Blockers / unverified: none

### Slice lane5a (2026-12-03, branch fix/lane5a-towns)

Cause: `InstanceSurround.gather_end()` asks `way_out()` for every storey it gathers, and `way_out()` never read the storey:
the plate past the entrance was laid on each storey at the entrance's floor height (over the void on storey -1 at 13414).
Fix at the one owner: `way_out()` takes the storey and lays the plate only where it is the entrance's own
(`RectIndex.authored_cell(entrance).z`, the storey `SpaceNesting.members_at()` gathers rooms by). Test: on the made-up
instance of `tests/instance_surround_smoke.gd` the way out lies on the entrance's storey and on none under or over it. Left: MAPEDIT.1287's orbit over 13414 after the next bake.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 13414 13419 (the Obsidian Room: no plate over the void west of it; the shelter's way out)

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): unclear: the pale-green plate beside 13414 was read on brightened crops of a night picture; it cannot be told from frame land
Missing view: 13414 in daylight (the plate's own storey, from the south-east, eye height and play camera), to see whether the loose flat plate is the way-out plate or frame land

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): unclear: the pale-green plate beside 13414's hall was read only on brightened copies of dark underground pictures
Missing view: 13414 lit and in daylight terms (the plate's own storey, the plate's east and west side, eye height and play camera), to see whether the loose flat plate is the way-out plate or frame land and on which side of the hall it stands

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (b1114585f4 2026-12-03 Lane 5A: tickets finished (Fable's review: LAND)); not re-verified by picture.
