---
id: "FEAT.146"
kind: "feature"
status: "open"
priority: "P2"
area: "geometry/instances"
legacy_id: "FEAT.146"
owner: "unassigned"
---

# FEAT.146 — Instances study 2026-10-28: relief, falls, decks, voids and vertical links inside local spaces (I1-I9, I13, I14)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: the instances overhaul the user asked for; I1 is a decision now. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task (umbrella). Depends on: FEAT.137 P1 (registry) for I2 onward.

The instances reading of 2026-10-28: relief, water, storeys and views inside 415 local spaces, 3,713 draft facts.
Study: `indemma-knowledge/proposals/instances-2026-10-28/INSTANCES.md` (per space §1, classes §2), `facts.json` (all
`status: draft`), `tickets.md` (I1-I14, sizes, phases, order).

City and landmark items are in FEAT.137 (2026-10-28 instances section): Bree-hill, Hobbiton, Caras Galadhon,
Ost-in-Edhil, the Grey Havens, Rivendell (I10), Tharbad (I11), Fornost (I12) and the storey unit (I1). The rest, here:

| # | Item | Phase | Size |
|---|---|---|---|
| I1 | Scale and `above` order of the drafts (in FEAT.137; blocks I2) | P0/P1 | S |
| I2 | Load the drafts as `landmarks_hand.json` draft entries; null fall ends become cell anchors | P1 | M |
| I3 | Quick data fixes in the hand layers: rooms the exits put on another storey; Moria slopes flattened by the hand layer (a ramp in hand elevation, not storeys) | P2 | M |
| I4 | The fall rule on 94 instance falls, the clean quoted pairs first | P3 | M |
| I5 | The deck rule on 85 instance decks; decks over a void wait on I6 | P3 | S-M |
| I6 | Moria's voids and the Chimney: one generalised shaft per feature (with FEAT.140) | P4 | M |
| I7 | Vertical links place the far room in the near room's column | P7 | M |
| I8 | Per-space relief solve, pilots Bree, Goblin-town, Ost-in-Edhil | P7 | L |
| I9 | Town classes as defaults: cellar under the house, tower stack, town on a slope | P7 | M |
| I13 | See-outside frames from 199 `horizon` facts, five first as a prototype | P9 | L |
| I14 | The doubts list for the user, report only (coordinator) | P10 | S |

Two workers at a time: I1-I3 the data lane, I4-I6 the rules lane; I8 is the critical path. Each item gets its own
record when it is next.

## Acceptance

- Every I-item is landed, split into its own record, or closed with a reason.
- Draft facts turn nothing red until the coordinator accepts them batch by batch (FEAT.137 P10).
- Rule tests on synthetic spaces, not map pins; land-changing items run the map tier once on the trial bake.

## Validation

Per item, as `tickets.md` says (verify listing per draft fact, fixture tests, the user's look for prototypes).

## Decisions and evidence

- I3, I4, I5 are the instance side of FEAT.137 P2 and P3 (`indemma-knowledge/proposals/landmarks-2026-10-28/specs/P3.md`); I6 and the Moria
  slopes touch FEAT.140 (Moria layout from the room graph).
- D4 in FEAT.137 was answered "keep true height", which I8 and I10 assume.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing
Validation: none
Next action: I1 (FEAT.137), then I2
Blockers / unverified: FEAT.137 P1
Proposed TODO / changelog text: none

Stale 2026-11-29: dated 2026-10-28; its way and bridge packages (I4/I5) predate the ground rewrite and the openings work. FEAT.272 S1 re-checks what is left; not deleted.

## Map-edit package 2026-12-21

A first case for the decks over a void inside instances (I5, I6): 110131 Plank, MAPEDIT.205. The user: "plank in this case is a bridge. this room is a bridge room". In the data the room is a bridge, but it has no `over_water`, `water_under` or `deck_over`, so its deck lies on a full floor. The place in the code was not traced.
Acceptance: an indoor room with a span prop draws only the deck between its two ways, with a dark drop on both sides, and water below where the words name it.

Capture lines: `plank-110131:110131:orbit:0:0.6:14`

## Dependency taken from this record's own text, I2 onward (2026-12-25)

Depends on: FEAT.137
