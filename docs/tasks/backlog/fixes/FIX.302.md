---
id: "FIX.302"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.302"
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.302 — City walls drawn where a room's words say a wall of jagged rocks: review every such placement
## Goal and scope

The user, 2026-10-26, at 15679 Narrow Field (MAPEDIT.157): "The description states - a wall of jagged rocks. Why is there still
a city wall? Please, file a bug to review such placements." A room whose words name a natural wall (jagged rocks, a rock wall,
cliffs) gets a built city/town wall piece. Review map-wide: find every built wall whose room words describe rock, not masonry,
and draw those as rock (a face, a ridge, boulders) instead.

## Acceptance

- No built wall where the room's words describe a natural rock wall; real town walls (masonry, gate, battlement words) stay.
- A census before/after lists every changed side with its words.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

## Result (2026-10-26)

Census: the built walls the client draws come from `boundaries: stone`; of the 111 sides `tools/readings_sides.py` wrote as
stone (106 from a wall), 11 sides of 8 rooms name natural rock. Rule (readings_sides.land_wall(), tested in
tests/test_readings_sides.py): a wall is the land's rock where the words name nothing built and its own sentence says jagged,
rocky, a gorge's, a cavern's; or it bounds water (not boarded up, not a basement); or it stands in the mountains with no masonry
named. Client (MapPresentation.words_over_bar()): a river-bend gravel bar no longer opens a side the words call cliff or crag
(19 such sides map-wide, the bars among them).

| Room | Side | Words | Before | After |
|---|---|---|---|---|
| 15667 Basin at the Base of the Waterfall | N | "A low, jagged wall running from the eastern cliff" | stone | rock (crag, hand, MAPEDIT.157) |
| 15679 Narrow Field | S | "A wall of jagged, tumbling rock" | stone (from 15667) | rock (crag, hand) |
| 8555 Mountain Stream | E, S | "big rocky walls ... impossible to enter on any shore" | stone | rock |
| 105896 Sudden Bend in the Great River | E | "splashing against the walls that make up the banks" (gorge) | stone | rock |
| 105896 | S | same | stone | not written (rock on level land: the room's own side) |
| 16357 On a Blasted Ridge | N, S, W | "unstable, crumbling walls of this small basin" (a natural cataclysm) | stone (ruin wall) | rock |
| 12908 Rolling Plains | S | "A large unscalable wall ... a deep gorge" | stone | not written; drawn rock (elevation) |
| 115894 Dark Underground Lake | N | "fungi cover the wall to the north" (basalt) | stone | not written; still the roofed room's default stone |
| 37330 Shallow Lake | E | "The wall to the east of you is cold, smooth" | stone | not written; still the roofed room's default stone |

Left as built: 73 Gabil Felak E (CITY terrain, a Moria hall), 37206 Azaghal's Way N/S ("dark stone walls" of a dwarven
roadway) and the other 98 stone sides (masonry, gates, farms, city walls). Also rebuilt: data/sides/barrier_words.json and
side_kinds.json (104732 Rocky Escarpment E and 104769 W: wall -> cliff, face family only).
Trial bake 3 (found accepted in the trial checkout only): verify ok, the hand statements HS.45-48 held.
Open: the roofed water rooms' default closed side is dressed stone (MapPresentation.local_boundary(): indoor and not TUNNEL/CAVERN),
so underground lakes show masonry whatever their words; a client default change, proposed as a follow-up.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 
