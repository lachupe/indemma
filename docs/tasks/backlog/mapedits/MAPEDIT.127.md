---
id: "MAPEDIT.127"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.127"
owner: "unassigned"
closed: "2026-11-15"
---

# MAPEDIT.127 — A Steep Slope on three or four levels with cliff drops, the highest rooms on the peak to the north

## Request

Request: the user, 2026-10-26, on the trial's picture of 8175:
- "This square blocks on the right are not good. We need to apply the same terrain rules we have to the miniatures."
- "We should also not overuse the boulder wall. For example, we could place this western branch, where the exit into the
  goblin cave is, just a layer below the upper branch and use cliff drops."
- "The steep slope is actually even 3-4 levels piece. There is also a possibility to take the 'room' to the north, there
  is currently an 'unused' peak. You can minimize everything, reuse the peak for the highest rooms, its bottom for the
  lowest and the rest gets more space to be placed."

Rooms / stable keys: space:a-steep-slope (MAPEDIT.50, a hand miniature at 0.43 over 3x3 cells), rooms 8165-8180 and
8188-8193. Its ways out:
- 8186 Wide Canyon up to 8189;
- 8180 Ledge above Canyon east to 8181 Narrow Canyon;
- 8176 Back of Cleft down to 8131 High Chamber (the goblin cave).

Expected result: the place on three or four levels, each a storey apart at its scale:
- cliff drops between the levels instead of boulder walls;
- the highest rooms on the unused peak north of today's footprint, the lowest at its foot;
- the rest spread over the room this frees;
- no square blocks;
- the body on the drawn ground everywhere.

## Edit and acceptance

The levels the ways give (up and down in MMapper, with the canyon as 0). This is a proposal for the user's walk, not a
decision:

| Level | Rooms |
|---|---|
| 1, the canyon's side | the eastern foot 8188, 8189, 8190; the western branch 8175 Narrow Cleft, 8176 Back of Cleft (down to the cave), 8177, 8178, 8179 Mountain Path, 8180 Ledge above Canyon (east to the canyon), as the user asked: "a layer below the upper branch" |
| 2 | 8165 Small Valley, 8166, 8167 A Gentle Slope, 8168, 8169 Dry Streambed, 8174 A Mountain Path, 8170 Narrow Ledge, 8173 An Eagle's Eyrie, 8191, 8192 A Steep Slope |
| 3, the peak | 8171, 8172 On Top of a Mountain, 8193 Hidden Perch |

The ways between levels (8167 up 8172, 8189 up 8192, 8191/8192 up 8171, 8173 up 8193) become climbs. Where 8170 and 8169
meet the western branch by a level way, the walk from level 2 down to level 1 is a slope. If the walk wants a fourth
level, it may split level 2 (the streambed below the path).

Edit, owned layer entries:
- data/overlays/layout_hand.json: space:a-steep-slope's footprint (taking the peak's cells), its rooms' `local` positions,
  and their levels;
- the spec tools/place_by_hand/mapedit50_steep_slope.json, tagged mapedit126-steep-slope;
- the 9 elevation entries of MAPEDIT.124 are replaced by the levels.

Undo: drop the lines tagged mapedit126-steep-slope. MAPEDIT.50's and MAPEDIT.124's lines come back.

Dependencies:
- FEAT.118, for the rooms as land rooms at their own heights (without it, levels are client plates: the square blocks);
- a bake.

Check before editing: which free cells to the north are the user's "unused peak". Capture the area from above on the
desktop and confirm with the user if in doubt.

## Result and handoff

2026-10-26, branch feat118/p1-steep-slope (with the bake half of FEAT.118 from feat118/p1-bake merged in):

- **Peak:** the user chose cell A, the free cell (434, -54) north of the slope, with its top at 116.
- **Plan:** the user took the layout over the alternatives. The ways fix the layout: putting all the top rooms on the
  peak breaks all four ways up.
- **Hidden Perch (8193):** it left the miniature and is now a world room on the peak at the miniature's room size. No
  rectangle holds the 3x3 slope and the peak (7868 and 8184 stand beside it).
- **Levels:**
  - L0: the west branch 8175-8180 and the east foot 8188-8190;
  - L1: 8165-8170, 8174, 8191, 8192;
  - L2: 8171, 8172, 8173;
  - then 8193 on the peak.
- **Trial bake** (~/mume/storage/tmp/f118b/work/land): the floors are on their levels, 1.97 apart, and every room's floor
  is within 0.03 of the land at its middle. The square blocks are gone.

Still wrong in the captures (~/mume/storage/tmp/f118/cap-land2):
- Boulder lines stay on the closed sides between rooms of one level. Some closed sides between levels are ramps of about
  2 over 2.4 units instead of cliffs: 8165-8172 and 8169-8179 are ramps, while 8190-8191 is a sharp step.
- The peak's cone is cut down round the perch (113.4).


Round 2, 2026-10-26 (branch feat118/p1-steep-slope @ 22a2be4dc; bakes ~/mume/storage/tmp/f118b/work2/{control,land}; captures
~/mume/storage/tmp/f118/r4-land and r2-*; the regression page https://claude.ai/artifact/BbWUJLD9smDtX3fmyt7apo):

**What changed in round 2:**
- The space has a hand scale of 0.375, and its footprint sits on the bake's fine grid. Every closed side between two levels
  is now a drop of 1.73 within one fine point.
- The peak's cone round Hidden Perch is kept: top 115.6, perch at 113.1.
- A closed side between two levels carries no rock row. Between two rooms of one level it carries a few rim stones.
  `RoomBorders.land_level_side()` reads the rooms across by their rectangles, because `beside()` keeps to one storey band.
- A frozen GroundHeight copy now keeps the bake's land rooms. Without them the barrier workers never saw a land room.

**Verdicts against the miniature reports since late September:**
- Gone: the square blocks, the floating/sinking body, MAPEDIT.124's way up at the same height, and the rock rows between
  levels.
- The peak's cone is kept.
- Partly: a cliff between levels reads as a steep bank. Its drop of 1.73 lies within one fine point of 2 units.
- Still there: rock rows on sides that face open land (the outer edge, and the empty cells inside the footprint). They
  follow the land's rule for a closed side.
- Unchanged: the Alley, 13789, 3934, 8107 and 8099.

**Side effects of the bake's solve:**
- The canyon (8182-8186) rose about 1, and 8085 by 3.6.
- The river at 8078 rose 0.8.
- No visible break, but the user should look.

Not walked live.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
