---
id: "FEAT.800"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.800 — Tharbad's sewers: standing sewage is drawn where the rooms' words say it, a look only
## Goal and scope

Request: the House kit lead, board 815894b19ff2, 2026-12-26: "open a ticket and take the named indoor standing water cases as strictly visual, no terrain/gameplay changes, no heights invented beyond room evidence, preserve dry ledges where applicable." Part of FEAT.633; the user: "I want all seven towns fully finished, including the miniatures."
Outcome: 14 sewer rooms of Tharbad show the sewage their words name: 11670, 11671, 11672, 11673, 11678, 11687, 11688, 11689, 11690, 11692, 11697, 11698, 11699, 11709.
Depends on: none. A real pool in a dry room (drawn, waded and heard from one fact) is FIX.692 and FIX.1652, not this ticket.
Constraints: terrain stays INDOORS; no way, exit or shared rule changes; single pieces by hand lines (docs/current/house-parts.md).

Fact and owner: none new; hand lines in data/overlays/readings.json.

## Acceptance

- Each room shows sewage where its words put it; the platform of 11673, the landing and the south of 11671 and the bridge ends of 11690 and 11692 stay dry.
- Nobody is moved or kept from standing in it; walking is as before.

## Validation

tests/test_town_room_parts.py: the sheets lie at the middle, under the height that stands in a body's way, dry on the side the words name.
Not covered: how it looks in the game; needs a bake and a look.

## Decisions and evidence

Words, terrain and code per room: storage/topics/old-walls-1226/tharbad-evidence.md.
The only depth in feet is 11698, half of a six-foot tube, about three feet. It is drawn 15 cm deep: a higher sheet would keep bodies from standing there. Relative depth follows the words (11689 higher in the west, 11690 shallow).
In the caves the banks rise near the walls, so "from wall to wall" is water between banks.
11692 was missing from the first list; its words: "filled with dark brown water from wall to wall".
11677 and 11679 name no water, so they stay dry.
The barrel the WATER flag gives 11670 and 11697 is suppressed: the pool is that water.

## Handoff / resume

Updated: 2026-12-26
Commit: feat/fornost-wall-set-1226, see the board
Implemented: models, hand lines, tests, guide
Validation: see the board
Next action: independent review, then the lead's integration
Blockers / unverified: not seen in the game

## Note 2026-12-26

11670 (2026-12-26): its pool keeps a dry bank at the south wall round the hidden passage down to 11669, so the way shows once it is found (ADR 0504); the bank closes before the open side to 11671. Wall pieces of the town rooms now stand at the drawn wall face. Commits 027b578694, bcf5ffa397 on feat/fornost-wall-set-1226. Second review: LAND.
