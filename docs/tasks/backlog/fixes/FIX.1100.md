---
id: "FIX.1100"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8ff250082123 2026-12-12"
closed: "2026-12-16"
---

# FIX.1100 — Hand-placed rooms moved off their hand spots in pkg29's layout (11636 by 0.06, 37921 by 0.25)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

RoomPositions.meet grew indoor rooms in instances to close gaps, including rooms a hand placed, so a hand spot moved by up to 0.25
(11636, 37921, 74858, 5622). Root: LayoutPlacement.lay_out records the rooms whose place a hand holds in RoomPlaces.held (one fact,
cleared in reset, a per-room piece in baked_layout.PATHS). meet() never changes a held room's rectangle: its unheld neighbour grows all the
way to it (ADR 0334: "the room whose side lies on the cell line grows to the narrowed one", MAPEDIT.1437/1438 on 5621/5620 kept), and
two held rooms keep the hand's gap between them (the FIX.834 strips). The first version left every pair with a held room alone; the
Neon review (HOLD, 2026-12-12) showed that undid ADR 0334 for all 361 hand-sized instance rooms: reworked as above, the map smoke's
gap rule skips only pairs where both rooms are held, the parity fixture holds both cases, facts row room.meets_neighbour says it.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: RoomPlaces.held written by lay_out; meet skips held pairs; map smoke uses the same fact.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: Coordinator rebakes (bake/layout changed).
Blockers / unverified: one_building_map_smoke and hand_edits_hold_smoke need the package's layout bake (NEEDS BAKE: layout).

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: Chamber of the Master Assassin (11636): the hand put it at [230.0, -189.0, 2.0] in space:the-dungeons-of-tharbad, the layout has (229.9375, -189.0) storey 2
    ERROR: FAIL: A Long Corridor (37921): the hand put it at [105.5, -205.75, -6.0] in space:moria, the layout has (105.5, -205.5) storey -6
    ERROR: FAIL: In a Cramped Antechamber (74858): the hand put it at [229.0, -189.0, 2.0] in space:the-dungeons-of-tharbad, the layout has (229.125, -189.0) storey 2
    ERROR: FAIL: Dark Hallway (5622): the hand put it at [330.0, -68.0, 0.0] in space:the-last-bridge-fortress, the layout has (330.0, -68.0625) storey 0

Log: <storage>/tmp/indemma-gate-2266057/main-map/hand_edits_hold_smoke.log. pkg29's landing gate did not run this test.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
