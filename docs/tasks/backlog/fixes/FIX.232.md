---
id: "FIX.232"
kind: "fix"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "FIX.232"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.232 — Climbs, trees, slopes and ways up in open country stand proud of or sunk in the drawn ground (FIX.231's census)

## Goal and scope

FIX.231's census (`tests/ways_on_ground_smoke.gd`, which prints these and doesn't hold them) found the ways it didn't
set into the ground still built at their anchor's height, away from the drawn land. After FIX.231 (adra.xml, shipped
layers, 2026-10-16, before MAPEDIT.45 round 3; storage/fix231/census-after.json), by kind:

- proud more than 0.3: climb 50, slope 34, tree 27, stairs 6, hole 3, winding 2, ladder 2, rope_ladder 1, trapdoor 1;
- buried more than 0.3: climb 42, slope 27, tree 17, hole 3, stairs 3, rope 1.

The non-climb rows are ways up (their foot) and anchors with a hand height (`at` with three values), which
`RoomWaysBuilder.sunk()` leaves alone. Climbs, trees and slopes in facing pairs meet faces and ledges by their own rules.
This overlaps the land rework (FEAT.52, slopes in the bake), so the coordinator takes it (agreed 2026-10-16).

## Acceptance

- `ways_on_ground_smoke` holds every way in open country (not only FIX.231's openings) at no more than 0.3 proud or
  buried, or names a rule-based exception for a kind that meets a face or ledge by design.

## Validation

`tests/ways_on_ground_smoke.gd` with its hold widened; the vertical ways and ledge tests.

## Decisions and evidence

- Raised by the user at Shady Place 8475, 2026-10-16 (FIX.231); the coordinator session asked for this to be filed
  and left to it.

## Handoff / resume

Updated: 2026-10-16 (Europe, desktop)
Commit: none
Implemented: nothing
Validation: none
Next action: re-run the census on main after MAPEDIT.45 round 3 and FEAT.52, then pick the rule per kind
Blockers / unverified: whether the Misty block's rows survive the re-bake
Proposed TODO / changelog text: none yet

Epic: FEAT.272 (exits down and up), 2026-11-17

Stale 2026-11-29: its census (FIX.231) predates the ground rewrite, so the proud/sunk counts no longer hold. FEAT.272 S1 (the census of every way up and down) re-checks it; not deleted.

## Track C triage 2026-12-11

Record stale 2026-11-29: the census predates the ground rewrite; 9f418fe199 made way feet read the drawn ground; a picture of ways proud or sunk is left.

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: record: stale 11-29, census predates ground rewrite; 9f418fe199 way feet read the drawn ground.
