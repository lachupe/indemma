---
id: "FEAT.387"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/caves"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.387 — Caves go down in an L: an open-space room with no floor beside the upper room, the lower cave room under it; ramp, stair, slope or a cliff drop
## Goal and scope

The user, 2026-11-28: "what about making caves support going down the slope to lower storey?", then: "ramp or just Г form, going
down like room, east of it open space room without a floor and below it cave room. ramp or stair or slope connects, or may be
just cliff and you jump."

Today (bake/cave_shell/field.py, rooms.py): one shell field per storey; a way up or down (`place.vertical`) only cuts a hole
between two storeys' shells and the lower room gets one narrow stair (decision: one stair per vertical way). A cave that "slopes
down into the dark" is two flat floors and a stair.

The design (the user's): a descent in an L.
- The upper cave room as today. Beside it (the side of the way, e.g. east) an **open-space room with no floor**: the rock goes on
  over it (walls, roof) but its floor falls away, a pit.
- **The lower cave room stands under that open space**, on the lower storey, so the way down drops through the open space.
- Inside the open space the way is made one of four, chosen by one rule (decided by Fable at the start of the work, recorded here):
  **ramp** (a walkable incline along a wall), **stair** (cut steps), **slope** (rough scree you scramble down), or **a cliff
  edge you jump** (no way drawn, the floor ends at a lip). The room's words and the way's kind choose (e.g. ladder/shaft/climb ->
  stair or drop; slope/descend/incline/winding -> slope or ramp; "you jump", "drop", "fall" -> cliff); a steady default otherwise.
- Which room is the open space: a room the map already puts there (a vertical way's room with nothing under it, or a way's own
  void cell), else a free cell beside the upper room on the way's side; never moving rooms of the readings.
- Exit direction stays first (decisions): the way still goes down, so the lower room is below.

## Acceptance

- A cave with a way down drawn as the L: the upper floor, the open space with no floor beside it, the lower room under it, and the
  way inside as ramp, stair, slope or cliff edge per the rule; walls and roof unbroken over the whole L.
- No hole in a floor where the L applies; the census (tools/cave_shell_census.py) gains a class for a vertical way still drawn as
  a hole and stair where the rule says L, and one for an L whose way is steeper than walkable (ramp/stair) without being a cliff.
- One rule for all caves, no room lists; space:well-in-the-cavern and the passed MAPEDIT.1218 stay clean.

## Validation

Synthetic rule tests in tests/test_cave_shell.py (the four kinds), the census classes, a dry run of the shell stage with
before/after counts, then one landing bake and the screenshot check on two or three caves with ways down.

## Decisions and evidence

- The L form, the open space with no floor and the four ways: the user, 2026-11-28.
- Parked by the user, 2026-11-28: "keep this L cave design parked until we find a use case. But keep it in mind, while fixing and
  developing cave system". Cave shell work must not close the door to it (a floorless open-space room, a lower room under it).
- Use cases filed 2026-11-28 from the user's requests (parked stays, these are the candidates when it is picked up): MAPEDIT.1263
  (119261 Dark, Cramped Cavern: "this room should be 1w, then the exit down may be a slope or stair going D E"), MAPEDIT.1262
  (118904 Long Slope: the character stands knee-deep in stone, the down arrow hides in the rock), MAPEDIT.1260 (118893 Above a Dark
  Pit: the down arrow disappears under the rock), MAPEDIT.1281-1283 (14676-14679 the crevice: one room keeps high, the next drops
  into the crevice; "Down a Steep Slope"), MAPEDIT.1291 (13189: an exit down placed with the ruin over it, a dark opening).
- To decide at the start (Fable): the words-to-way table and the default; how steep a ramp may be; the open-space room's choice.

## Handoff / resume

Updated: 2026-11-28 Europe/Berlin
Commit: none
Implemented: nothing yet (filed).
Validation: none
Next action: none until a use case (a cave whose words or layout call for it); then Fable's rule, the census classes, the shell.
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
