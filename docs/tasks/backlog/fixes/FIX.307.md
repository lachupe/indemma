---
id: "FIX.307"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/warp"
legacy_id: "FIX.307"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.307 — The warp anchors a place drawn as an instance at its icon, not at its rooms' MMapper cells (Rivendell, Tharbad)
## Goal and scope

The user, 2026-10-28: "Warp point should sit at the icon. This where the city is in the world."

The Arda warp (`bake/warp.py` fit_warp(); since FIX.303 fitted to MMapper's own cells through
`bake/spaces.py` mmapper_cells()) pins a named place to the MMapper cell of its anchor room. For a place drawn as an
instance that cell is usually not where the place stands: MMapper draws an instance's rooms in a box of their own.
Measured by the instance-blending study (`indemma-knowledge/proposals/landmarks-2026-10-28/blend-adviser-B.md`):
- Rivendell: its warp point (room 8037) is 50 cells north of its icon (386,-76).
- Tharbad: its warp point (11540, the North Gate) is 34 cells from its icon (247,-172); the room texts (11259, 11886,
  11213, 11602) put the town at the icon, east of the Nen Kalthar confluence.
- Bree, Fornost, Hobbiton: the warp point sits on the icon (correct).

So the Middle-earth land meant for Rivendell's valley and Tharbad's fens is drawn 34-50 cells away from the towns.

Fix at the source: for an anchor whose room belongs to a displaced space (`data/overlays/found.json` spaces, rule
`displaced`, or a hand space), fit_warp() takes the space's stand cell (the icon) instead of the room's MMapper cell.
Keep FIX.303's property that a hand move of a world room does not re-shape the land map-wide: only the anchors of
displaced spaces change, and their stand cells are hand or rule decisions, not per-pass outputs.

## Acceptance

- Every named warp anchor whose room is in a displaced space is fitted at that space's icon; a contract test on a
  synthetic map (a displaced space with its MMapper box far from its stand) checks the anchor lands on the stand.
- A report lists each such anchor: MMapper cell, icon cell, distance (Rivendell and Tharbad among them).
- A trial release bake against main: the Bruinen valley under Rivendell's icon, the Greyflood fens at Tharbad's, and the
  shift elsewhere bounded (FIX.303's audit numbers as the comparison).

## Validation

tests/test_warp_mmapper_cells.py extended; a trial release bake with verify; the user's look at Rivendell and Tharbad.

## Decisions and evidence

- Decides FEAT.137's open point "Tharbad's true place": the icon, 247,-172.
- With it, Rivendell and Tharbad are drawn by the site view (blend study Route V), not "rendered outside" in their MMapper
  box (Route W), which would put them away from their icons.
- Related: FIX.303 (warp on MMapper cells), FEAT.137 (landmarks plan; the "site" fact of the blend study).
- 2026-10-28: fix/fix307-warp-at-icon @ 07698e9cf merged with fix/reds-gates-invariants into fix/batch-2026-10-28
  (703454385); the combined trial fails great_gates_smoke because the warp moves Moria's gate land under HS.56: FIX.313.

### The anchors (tools/warp_stands.py, 2026-10-28, found.json of main cce5653ec)

`python3 tools/warp_stands.py` lists every named place of bake.json whose rooms lie in a space drawn away from their
MMapper cells (found.json `bake` spaces: rule `displaced`, or origin `hand`). Icon cell(s) = the space's `footprint` on
level 0; "(front model)" = no footprint, the stand is where the front Portal's model stands (`at`). Distance in cells.

| Anchor | Rooms in space | Space (rule/origin) | MMapper cell | Icon cell(s) | Stand | Distance | Fitted at |
|---|---|---|---|---|---|---|---|
| Hobbiton | 1 of 1 | space:hobbitonsquare (-/hand) | 159.0,-62.0 | 162,-77 | 162.0,-77.0 | 15.3 | the icon |
| Bywater | 1 of 1 | space:bywater (-/hand) | 165.0,-64.0 | 165,-77 | 165.0,-77.0 | 13.0 | the icon |
| Midgewater Marshes | 19 of 162 | space:a-small-water-cave (displaced/hand) | 233.4,-65.5 | (front model) | 239.1,-65.9 | 5.7 | its rooms |
| Midgewater Marshes | 4 of 162 | space:hidden-islet (displaced/rule) | 233.4,-65.5 | 227,-71 | 227.0,-71.0 | 8.4 | its rooms |
| Rivendell | 1 of 1 | space:rivendell-2 (displaced/rule) | 392.0,-26.0 | 386,-76 387,-76 | 386.5,-76.0 | 50.3 | the icon |
| Tharbad | 1 of 1 | space:tharbad (displaced/rule) | 213.0,-188.0 | 247,-172 | 247.0,-172.0 | 37.6 | the icon |
| Ost-in-Edhil | 122 of 122 | space:ost-in-edhil (displaced/rule) | 290.5,-197.1 | (front model) | 307.0,-178.3 | 25.0 | the icon |
| Fords of Isen | 1 of 1 | space:a-space-in-rohan-1 (-/hand) | 336.0,-259.0 | (front model) | 337.7,-251.0 | 8.2 | the icon |
| Gladden Fields | 3 of 398 | space:entering-a-damp-chamber (displaced/rule) | 477.6,-95.5 | (front model) | 481.0,-80.7 | 15.2 | its rooms |
| Gladden Fields | 1 of 398 | space:inside-of-a-wagon (displaced/rule) | 477.6,-95.5 | (front model) | 475.9,-114.9 | 19.4 | its rooms |
| Swanfleet | 2 of 212 | space:the-river-bottom (compact/hand) | 253.3,-176.0 | (front model) | 243.9,-178.9 | 9.8 | its rooms |
| Barrow-downs | 134 of 134 | space:the-old-forest (displaced/rule) | 185.0,-123.7 | 192,-84 | 192.0,-84.0 | 40.3 | its rooms (space shared) |
| Old Forest | 59 of 103 | space:the-old-forest (displaced/rule) | 180.6,-102.8 | 192,-84 | 192.0,-84.0 | 22.0 | its rooms (space shared) |
| Old Forest | 3 of 103 | space:inside-brandy-hall (displaced/rule) | 180.6,-102.8 | (front model) | 186.0,-82.7 | 20.8 | its rooms |
| Tower Hills | 20 of 489 | space:broken-hilltop (displaced/rule) | 90.4,-66.7 | 82,-77 | 82.0,-77.0 | 13.3 | its rooms |
| Tower Hills | 9 of 489 | space:centre-of-a-village (-/hand) | 90.4,-66.7 | 88,-79 | 88.0,-79.0 | 12.6 | its rooms |
| Tower Hills | 3 of 489 | space:shaded-dry-gulch (displaced/rule) | 90.4,-66.7 | 86,-68 | 86.0,-68.0 | 4.6 | its rooms |
| Tower Hills | 2 of 489 | space:damp-cavern (displaced/rule) | 90.4,-66.7 | (front model) | 92.9,-63.9 | 3.7 | its rooms |
| Tower Hills | 2 of 489 | space:cellar-2 (house/hand) | 90.4,-66.7 | (front model) | 99.7,-60.7 | 11.0 | its rooms |
| Tower Hills | 1 of 489 | space:stone-walled-corridor (displaced/rule) | 90.4,-66.7 | 93,-68 | 93.0,-68.0 | 2.9 | its rooms |
| Tower Hills | 1 of 489 | space:stone-cottage (displaced/rule) | 90.4,-66.7 | (front model) | 84.0,-69.7 | 7.1 | its rooms |
| Grey Havens | 1 of 1 | space:the-grey-havens (displaced/rule) | 47.0,-86.0 | 61,-76 | 61.0,-76.0 | 17.2 | the icon |

Seven anchors move to their icon: Rivendell (50 cells), Tharbad (38), Ost-in-Edhil (25), Grey Havens (17), Hobbiton
(15), Bywater (13), Fords of Isen (8). New beyond the ticket: Hobbiton and Bywater are hand miniatures (hobbitonsquare,
bywater) drawn at 162,-77 and 165,-77, 13-15 cells south of their MMapper cells (the blend study's "Hobbiton correct"
was measured on an older found.json); the Fords of Isen 18816 is in the hand instance a-space-in-rohan-1 whose icon is
18265's cell; Ost-in-Edhil's 122 rooms are all one displaced instance; the Grey Havens 1607 is inside its patch (its
second, hand icon at 50,-76 is not used: the footprint is the front's). Kept on their rooms: area places with only some
rooms in a space (Midgewater, Gladden Fields, Swanfleet, Tower Hills, part of the Old Forest), and the Barrow-downs and
the Old Forest, which share one instance (space:the-old-forest, one entrance 192,-84): both on one icon would fold the
warp (Arda has them 25 km apart).

### The change (branch fix/fix307-warp-at-icon)

- bake/warp.py: drawn_away(space) (rule displaced or origin hand), stand_of(space) (the footprint's middle, else
  the front model's `at`), stand_anchors() (the report rows), with_stand_cells(recipe, cells, spaces): a named place
  whose rooms all lie in one such space, shared with no other named place, gets `cell` = the stand (and `stand` = the
  space id); a copy, bake.json untouched; a place on a cell or a hand summit is never touched.
- bake/spaces.py spaces_of(): each space also carries `origin` and `front_at` (the front Portal's `at`).
- tools/world_bake.py fit_stage and tools/relief_read.py bake_heightmap (only when it is given spaces): the fit reads
  with_stand_cells(with_summit_cells(recipe, ...), mmapper_cells(rooms), spaces). The arda cache key holds the recipe, so
  a moved stand makes a new entry.
- Locality (FIX.303) holds: the stands come from found.json's footprints and Portals (a hand's placement or a rule's,
  fixed for a bake), not from a pass; a world room moved by a hand moves no anchor (contract test). Moving an icon (a
  space's front room or footprint) does move its anchor, by design.
- tools/warp_stands.py: the report above (read only; `--json`).

### Trial release bake (2026-10-28, arch)

`bake/release.sh --run --no-push --out=<scratch>/fix307/trial --no-found` from the branch (18 min; nothing in the
checkout; steps 1, 9, 10 left out). Verify: 31 ok, no failure (notes as on main: bridge 119249, decks with land over).
The warp (fit_warp() alone, isolated from the bake): Arda's point now lands at the icon: Rivendell 1.9 km off its Arda
label (the old warp at the icon: 15.3 km), Tharbad 0.1 (20.4), Ost-in-Edhil 1.7 (15.4), Fords of Isen 0.0 (11.6),
Hobbiton 0.5 (6.8), Bywater 0.5 (3.8), Grey Havens 6.6 (14.5; the coast family pulls it).

Room floors, trial against the shipped release 2026-10-28c (data/world/heights.json; NB main changed
bake/fine_stage.py, mountain.py, surface_resume.py since that release, so this mixes their effect in):
- 21206 rooms: 8973 over 0.5, 3253 over 2, 1134 over 5, 185 over 20.
- Over 0.5 by distance from a moved icon: 866 within 10 cells, 2944 within 30, 4050 within 100, 1113 beyond 100 (the
  largest there 13.6).
- Largest areas (mean |d|, mean d): Dunland 6.8 (-6.6), the Lhun Valley 5.0 (+4.9), Emyn-nu-Fuin 4.1 (+3.2), Isengard
  3.8 (+3.8), Rohan 2.1, the Redhorn Pass 2.1, the Ancient Broken Road 1.9, Fangorn 1.7, Eregion 1.7 (-1.4), the Shire 0.8.
- The prior alone (ME-DEM through the old and new warp, world rooms outside spaces, 20373): 10910 over 0.5, 2318 over 5;
  beyond 100 cells of a moved icon 1309 over 0.5, 140 over 5, at most 21.8. FIX.303's comparison: its fix moved 0 rooms
  over 0.5 beyond 100 cells for a hand move; its one-time Caradhras pin moved 396 rooms beyond 100 cells by up to 4.4.
  This one-time shift is larger: seven anchors move 8-50 cells, and the curve points are reselected per pass (FIX.303's
  proposed follow-up).
- At the icons (world rooms within 5 cells, against the ring 8-20 cells out): Rivendell 12.5 vs 13.2 shipped, 13.7 vs
  13.8 trial (no valley under the icon in either); Tharbad 0.2 vs 2.2 shipped, 1.6 vs 2.0 trial (the shipped land was
  lower at the icon; the prior agrees: 0.5 vs 2.8 old, 2.0 vs 2.5 new). So the warp is right but the trial does not show
  a Bruinen valley under Rivendell's icon nor deeper fens at Tharbad's: ME-DEM at 1.6 km a room shows neither at
  that point. The user's look decides; land under the icons may need hand facts (FEAT.137 site).

## Handoff / resume

Updated: 2026-10-28 CET
Commit: branch fix/fix307-warp-at-icon (from origin/main cce5653ec)
Implemented: with_stand_cells() (warp.py) in the bake's fit and relief_read; spaces_of() carries origin/front_at;
tools/warp_stands.py; tests/test_warp_mmapper_cells.py StandCells (synthetic map: a displaced town 40 cells off its
two-cell icon lands on their middle; a hand space without footprint on its front model; a cave of the rules and an
instance shared by two named places keep their rooms; a hand move of a world room moves no anchor; the warp takes the
Arda point to the icon).
Validation: tests/test_warp_mmapper_cells.py, test_world_bake_found, test_relief_read*, test_relief_show (118 OK);
quick_gate PASSED (51 Python modules). Trial release bake: verify all ok; numbers above.
Next action: the user's look at the trial's Rivendell, Tharbad and the Shire (Hobbiton and Bywater moved 13-15 cells
south, a new finding), and whether the one-time shift (Dunland -6.6, the Lhun Valley +4.9) is acceptable; then the
integrator lands with a release bake. A clean before/after needs a trial of main at the same code (not run: one trial).
Blockers / unverified: no Bruinen valley or deeper fens visible at the icons in the trial (warp-correct, DEM-limited);
not walked in the client; redhorn_pass_smoke and the map tier not run on the trial.
Proposed TODO / changelog text: The Arda warp now sits where a town is drawn: a named place whose rooms are drawn as an
instance (Rivendell, Tharbad, Ost-in-Edhil, the Grey Havens, Hobbiton, Bywater, the Fords of Isen) is fitted at its icon,
not at its rooms' MMapper box.

Capture rooms: 8037, 11540, 11259

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (medium): main commit 41983879d: Release bake 2026-10-29a: FIX.307 warp at the icon, the gates fix (HS.; fixed/closed by

## Track C triage 2026-12-11

Release bake 2026-10-29a (main 41983879d) drew the warp at the icon; unstaged by the FIX.791 sweep only. A picture of the warp room is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: Release bake 2026-10-29a main 41983879d: FIX.307 warp at the icon; unstaged by sweep only.
