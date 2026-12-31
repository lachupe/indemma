---
id: "FEAT.671"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
closed: "2026-12-31"
superseded_by: "FEAT.889"
---

# FEAT.671 — Dwarven cavern walkway kit (Moria): narrow stone walkways, platforms and pillars as a kit, aligned with the House Kit
## Goal and scope

Request: the user, 2026-12-19, on the model shortlist item "Dwarven cavern walkway: narrow, on stone pillars":
> Align with House kit! Moria shall have a lot of this, this should be a whole kit, i guess. Ping it, to write it down and not forget!

Outcome: a modular dwarven walkway kit for Moria and other dwarven caverns, built the way the House Kit is (ADR 0384: complete
set pieces plus reusable parts that combine), instead of one bridge model: narrow stone walkway span, walkway junction/crossing,
platform on a column, stand-alone column/pillar, landing against a wall, and a broken span end. Matching dwarven stone with the
existing dwarven pieces (ks2_dwarven_causeway_*, module:dwarven-tunnel-portal). Not part of the 2026-12-19 bridge model batch.

Rooms today (data/props/bridges.json kind `cavern_walkway`, 9 rooms): 37417 The Mines of Khulakal, 37565 and 37568 Mahal's Wells,
96669 and 96671 Hall of Flame, 96685 Great Hall, 112622 and 113368 Landings on the Walls of a Column Hall, 120132 Wet Cavern.
Moria is expected to need many more ("Moria shall have a lot of this"): a census of Moria rooms with walkways, platforms,
footbridges and columns is the first step.

Depends on: FEAT.124 (bridge kinds and the bridge catalogue); ADR 0384 (house kit approach); ADR 0332 (hand bridge models kept).
Constraints: model process (docs/current/model-process.md); one wall dressing per complex; models never cut (goal ~3k, cap 4k).

## Acceptance

- A census of the rooms the kit serves, read from their words.
- A kit list (pieces, sizes on the room grid, how they join), request rows in docs/model-requests.md, picture batch, the user's yes on
  pictures and price before any spend.
- The pieces installed and drawn in the walkway rooms in place of the procedural stone bridge build.

## Validation

Off-screen pictures of the Column Hall landings, Mahal's Wells and the Hall of Flame for the user; bridge catalogue check that every
cavern_walkway room draws a kit piece.

## Decisions and evidence

- 2026-12-19, the user: a whole kit, aligned with the House Kit (quoted above). Filed from the model-generator session.

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none
Implemented: ticket only.
Validation: none.
Next action: census of Moria walkway/platform/column rooms.
Blockers / unverified: none

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Open. Its census now exists: 90 rooms both readers call dwarven work in the open cavern. Merge with FEAT.760 into one package, stage 4 (after FIX.1676, FIX.1631, MAPEDIT.1236 and stage 2): no walls round decks, joined arms, landings, piers, broken ends. Files: deck_job.gd, deck_arms.gd, bridge_*.gd, bridges.json. Pictures: 37417, 37565, 34325, 104258. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Superseded 2026-12-31 by FEAT.889

Closed, not finished: the user, 2026-12-31, "CLose moria tickets, moria worker is on moria now". Moria's work is with session Moria (FEAT.889). The open points and readings above stay valid as input.
