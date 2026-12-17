---
id: "FIX.314"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.314"
owner: "unassigned"
landed: "141aade6be2e 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.314 (no pictures)"
prove_by: "closer_sight_smoke"
---

# FIX.314 — A closed side must read as closed from the camera: Valley Side's south line disappears

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: the user, 10-28: a closed side must read closed. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Request (the user, 2026-10-28, via the coordinator), verbatim: "bugfix request. The way southern line disappears makes it really hard to understand, that there is no exit south".

Room: 97453 "Valley Side" (exits east and west only; the text has a sheer rock wall to the north, and "the cliff ... high and impassable here, but to the east it lowers and breaks"). Capture (kept in storage): `captures/user-2026-10-28/valley-side-97453-south-line.webp`; the camera looks north from the south.

Observed: the north cliff is drawn. The closed south side has no visible barrier near the camera: the band along the south side fades away (dithered or transparent toward the camera), so nothing tells the player there is no way south.

Suspects, unverified: the camera keep-out or near-fade on border bands (FIX.255, "camera keep-out between samples"); the natural separators' closure on open ground (`docs/tasks/natural-separators/STUDY.md`, CLARITY).

This is a drawing rule, not one room's edit. Linked: FEAT.141 (exits and openings), FEAT.67 (room borders), FEAT.91 (natural separators on closed sides).

## Acceptance

- A closed side stays readable as closed from the camera's side, by a rule, not for this room alone; Valley Side 97453 seen from the south shows its south barrier.
- Open sides and exits keep their gaps (FEAT.141); no new near-camera fade hides a closed side.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>
- 2026-12-10, the user (Bug Fixes session's question): a piece that closes a side and is drawn as leaves (a thicket) fades like a wall in the camera-figure cone, never removed: "Fade like walls". One sight rule for every closer (the wall's near-fade opacity); MAPEDIT.877's figure stays visible through the faded thicket. Cause B of <storage>/tmp/hunt/sides/advice.md (side_draw.gd LEAFY drawn through Palette.foliage(), whose leaves are left out in the cone). Causes A (any kind may close a side), C (fords barred: 3,123 openings), D (heaps beside a way window) are bake-side, in the same file.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

Capture rooms: 97453

Slice closer-fade (landed 6791bdf15a, 2026-12-10): the cause was the camera cone, not the bake. A thicket that closes
a side was drawn as leaves, and leaves between camera and figure were removed outright, so with the camera south the south
closer vanished. Now a closing piece fades like a wall (screen-door at FADE_OPACITY) and is never removed (ADR 0311, the
user's "Fade like walls"); fact row side.closer_sight; test closer_sight_smoke.

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the play-south shot is a high overhead view; the player stands by a rock outcrop with the north tree line and cliffs drawn, but no barrier along the south side can be picked out, and it is unclear whether the south band still fades toward the camera.

Look at: Room 97453 Valley Side from a low play camera south of the room looking north: is a closed south line (barrier, bank or edge) clearly drawn near the camera, not faded or dithered?

Pictures:

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (141aade6be 2026-12-10 Records: FIX.314 and MAPEDIT.877 finished by fix/closer-fade); not re-verified by picture.
