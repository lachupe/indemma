---
id: "FEAT.173"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.173 — Snow on the near land's high mountain tops (the Blue Mountains behind their gate)
## Goal and scope

The user, 2026-10-31, review round 2 of MAPEDIT.177 (the hand's summits LH.8-11 behind the Blue Mountains gate, Marble Staircase 86): "the blue mountains got to be blue! ... Blue and snowy, i think". The summits stand in the Lhun valley's area, whose region has no `snow`, so they draw bare. The colour is solved by a hand's rock spot (rock_hand.json RH.3); snow is not: a region's `snow` follows the rooms' area (GroundCover.climate_snow()), and a hand's spot can colour rock but cannot lay snow.

Wanted: a way to lay snow on high land by hand, or by height, where no room of a snowy region stands (a `snow` on a rock spot, or a snow line by height for the mountain surface), so the Blue Mountains' tops behind their gate are snowy. Related: FEAT.86 (mountain surface: snow caps on the high ranges).

## Acceptance

- The four summits behind 86 show snow on their gentler upper faces, bare on the steep, in the seasons the Blue Mountains region has it.
- The valley floor round 86 stays without snow.

## Validation

Not started; filed from the 2026-10-31 mapedit batch, review round 2.

## Decisions and evidence

Source: MAPEDIT.177; data/overlays/land_hand.json LH.8-11; data/overlays/rock_hand.json RH.3.

## Handoff / resume

Updated: 2026-10-31
Commit: none
Implemented: nothing yet
Validation: none
Next action: design (spot snow vs snow line by height)
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
