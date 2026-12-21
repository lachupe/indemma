---
id: "FIX.1305"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
---

# FIX.1305 — Ledges drawn as ladders: 42 of 46 shipped ledge courses are 'notch lost' because the planes stage rewrites the land after the notch
## Goal and scope

Request: found by the FIX.371 worker, 2026-12-20, reading main's shipped world (d00fcdb9de, data/world/ways.json.gz and world.json).
world.json's ledges block says 47 planned, 47 shipped, 0 left to ladders; but ways.json.gz draws only 4 ground ways as `ledge`,
and 42 are `piece: ladder, chosen_by: "notch lost"` (3 of them over faces taller than 8 units): bake/ways/ground_between.py re-seats
each shipped course on the final land (ledge_course.seated()) and finds it no longer whole. This is FIX.533's bug (the planes stage
writes the land again after surface_bake.notch_ledges()), which was closed 2026-12-11 as a duplicate of FIX.365 and FIX.365 closed by
the bulk close without re-checking. It is still there.
Outcome: every ledge course the bake ships stands whole on the land the game loads, so it is drawn as a ledge, not as a ladder:
one owner of the course on the final land (plan after the last pass that writes the land, or keep the notch through those passes).
Depends on: none. FIX.371 (a face taller than ladder_most() is a ledge) adds about 77 more planned ledges; they only draw once this holds.
Constraints: ADR 0140 (one builder, the coordinator's bake); the facts row way.ground (owner bake/ways/seat_queue.py:seated) and
ledge.steep (bake/ways/ledge_course.py:ledge_whole).

Fact and owner: way.ground (bake/ways/seat_queue.py:seated); the notch: bake/surface/surface_blades.py:notch_ledges.

## Acceptance

Part a (ledges as rock shelves; the outcome is "against the face", no longer "on the notched land"):

- After a bake, ways.json.gz holds no ground way chosen by "notch lost" or "no shipped ledge".
- Every ledge drawn is whole and stands against its face: buried at most 0.45, hanging at most 0.35 (`ledge_course.against_face`).
- A way with no such course stays a staged ladder chosen by "no course", listed by key. On the world shipped 2026-12-21 there are 11 (118 ledges):
  104521|104525, 111427|111428, 114216|114217, 117997|117998, 14958|14959, 16336|16337, 8217|8218, 8252|8273, 8589|8590, 8762|8764, 9010|9011.
  Of the steep paths' climbs, 8695|8749 is a ledge and 8579|8580 has no course.
- The user has accepted the look from pictures made before the bake.

Part b (after that acceptance): the notch, the 6w `ledge_course` pieces and ledges.json are retired; the stage-two switch keeps selecting the answered edges.

Moved to FIX.371: 8551 Below a Ledge to 8563 Dark Valley drawn as a ledge. Its ladder is chosen by the rooms' width (`ground_ends.wide_enough`), not by the notch.

## Validation

test_ground_ways, test_ledge_courses, test_ledge_rule_owner, test_long_climb_ramp, test_way_records_contract, zigzag_ledge_smoke, ledge_rock_smoke.
On the bake: bake/verification/checks.py verify_ground_ways. Visual: Capture rooms: 15242 8748 15599 7860.

## Decisions and evidence

- Census (FIX.371 worker, main d00fcdb9de): ladder/notch lost 42, ledge/profile 4, ledges.json 47 courses.
- FIX.533 history: MAPEDIT.796's notch once more on the final land was worse (lanes on a vertical cut line).

## Handoff / resume

Updated: 2026-12-20 CET
Commit: none
Implemented: nothing; filed.
Validation: none.
Next action: find which pass after notch_ledges() writes the land under the lanes (surface stage order, planes_faces), then choose the owner.
Blockers / unverified: whether the 4 surviving ledges are the ones away from tile seams.
