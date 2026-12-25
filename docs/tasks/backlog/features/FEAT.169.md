---
id: "FEAT.169"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.169 — No boulders or rock props on a way: roads, trails, bridge decks and exit paths kept clear of scatter
## Goal and scope

The user, 2026-10-31, at Iron Bridge 238 (MAPEDIT.216 part 2): "There are boulders right on the road, why? Huge one almost blocks the path": a rock cluster on the bridge's north end and boulders beside the trail to the east.

Rule, at the source: the scatter of rocks and boulders (and other blocking props) never stands on a way: a road, trail or path line, a bridge deck, or the walk line of an exit. One exclusion the placers share, and a contract test that counts props over ways (ratchet to 0).

## Acceptance

- No rock or boulder prop's footprint overlaps a road, trail, bridge deck or exit walk line, map-wide (contract test).
- Iron Bridge 238's north end and the trail east of it are clear.

## Validation

Not started; filed from the 2026-10-31 mapedit batch.

## Decisions and evidence

Related: FEAT.67 (room borders), FIX.84 (bridges). Source: MAPEDIT.216.

## Handoff / resume

Updated: 2026-10-31
Commit: none
Implemented: nothing yet
Validation: none
Next action: design
Blockers / unverified: none

## Map-edit package 2026-12-21

Two places to add:
- 110558 (MAPEDIT.258, 2026-10-31): "again, rocks in front of the bridge"
- 238 (MAPEDIT.216, part 2): a rock cluster on the bridge's north end, and boulders beside the trail to the east.

Capture lines: `field-bridge:110558:orbit:90:0.6:22`

## Map edit of this class 2026-12-22

MAPEDIT.1126 belongs to this class: 101283 At a Crude Encampment. The user, 2026-11-20: "white rocks block the way to the tent. or rather the tent is placed too far north?" Its old class ticket FIX.568 (white boulder rings) is done, but no check of this place is recorded. Capture room 101283, the way to the tent.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
