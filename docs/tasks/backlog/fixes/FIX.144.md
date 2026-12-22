---
id: "FIX.144"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.144"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.144 — elevation_smoke red on main: raised_rooms golden stale, canopy deck check obsolete
## Goal and scope

`tests/elevation_smoke.gd` with adra.xml (sha1 1c40107a) fails on main as of 2026-10-12 (1410e246 plus the
fixes-1012 landing, which touches no elevation code): `tests/golden/raised_rooms.json` records 1374 raised rooms,
the solve now gives 1354 -- 4 added, 24 removed, 4 changed. Most removals are rooms now inside local spaces
(Deep within a Thick Forest, Platform above a Wide Chasm, Circle under the Black Trees, Emyn-nu-Fuin, Barnyard,
Before a Crevasse, Ruined King's Road); additions are Broken Hills (6947, 6961, 97452) and Top of the Stairfalls
(116235). Nobody re-accepted the golden after the landings that moved them, and the verifier has not run since
2026-10-08.

Branch `fix/web-bridge-seam` (3f1450eb, f75c0c3c; `Solver.raise_decks()`) was not landed: its premise, Mirkwood's
canopy rope bridge (107120, 108045, 108046) at two heights, is gone on main -- those rooms are in the Platform above a
Wide Chasm space and no longer raised (its check reads [0, 0, 0] and fails). Its other case, the Dunland causeway
(14323 beside 14330 raised 3.89), still applies.

## Acceptance

- Every group in the golden report is attributed to the landing that meant it, then accepted with
  `tests/accept_golden.sh elevation_smoke "why"`; elevation_smoke green on main.
- Decide whether `raise_decks()` lands for the Dunland causeway alone, with its canopy check rewritten.

## Validation

`./run.sh --headless --script tests/elevation_smoke.gd -- --map=adra.xml`, then the quick gate.

## Decisions and evidence

Report: run on 4da787d0 (fixes-1012 before landing), 2026-10-12. Merge of fix/web-bridge-seam onto it gave the
same groups plus 14323 added.

Re-run for this fix, 2026-10-13, on branch `opencode/fix-144` (merge base 3fcdec14),
`./run.sh --headless --script tests/elevation_smoke.gd -- --map=/home/db/mume/adra.xml`
(the relative `--map=adra.xml` is refused: "Cannot open map: adra.xml"; the absolute path is what
`tests/accept_golden.sh` supplies): 1374 recorded, 1354 now, 4 added, 24 removed, 4 changed, more_than_7 116,
contradicted 0. No other check of the test failed (1766 checks). Accepted with
`tests/accept_golden.sh elevation_smoke "..."`; the golden file is committed alone.

Every group is explained by an intended landing. The landings that touch what the solve reads since the golden's
last accept (9d2637d3, 2026-10-10 19:25) are, of `data/overlays/`, only `spaces.json`, `readings.json`,
`regions.json` and `found.json`; `regions.json` (857810d6, the forest band) is filler dressing and moves no
height. Correction (coordinator, 2026-10-13): the "other map" line quoted here (`found.json: computed; made from
adra.xml (9c10a6c64e50), the map loaded is 9087dff5820b`) is elevation_smoke's synthetic map (check_explorer()),
not the real one: the hash is the map file's sha256, and /home/db/mume/adra.xml's is 9c10a6c64e50, the one
found.json records. The real-map count does read found.json. Its refreshes since the accept (219c1be7, 70c32096,
b45a3a64, f2ec5da1) each follow the hand landing they record, so the groups below stay attributed to those hands
in `spaces.json` and `readings.json`, each naming its rooms in its evidence; found.json needs no refresh.

### Group to commit

| Group in the report | Rooms | Commit | What it did |
| --- | --- | --- | --- |
| Deep within a Thick Forest (space:mume:16122578) | 108026, 109190, 109191, 112325 removed; 109181 2.34 -> 2.50 | b782bda346fbebd08f664d593d6f859847b5867a "The arrows: 58 placements stored as hand data (S-2 / R.4 step 2)" | arrow census A075 "slot miniature": the 30-room miniature now holds these rooms (rooms keyed `fp:`/`mume:` in `data/overlays/spaces.json`), so the ways that raised them are the space's own |
| Platform above a Wide Chasm (space:mume:16002227) | 107120, 107121, 108046, 108050, 108051 removed | b782bda3 | arrow census A001 "instance": 14 rooms through 7 doors, the canopy platform among them |
| Circle under the Black Trees (space:108066) | 108066, 108068, 108075, 108076 removed | b782bda3 | arrow census A023 "instance": the hand space written as `space:fp:f5853eb8b970`, which `OverlayKeys.bound_space_id()` resolves to `space:108066` (the door room's key), holds the 12 rooms |
| the world, Emyn-nu-Fuin | 111422, 111423, 111425, 111428 removed | b782bda3 | arrow census A002 "move": the part shifted by [0, 5, 1] into free cells (positions of mume:10910106, mume:9801290, mume:5585907, mume:628973), so the rooms their ways climbed to no longer stand beside them |
| the world, under no area | 116235 added 2.60 | cec1a42fefc75bb68a0b13af6435ad5019219423 "Facing ways: one narrow stair per pair that is not stacked, facing its partner" | a hand `elevation: 2.6` on mume:4377049 in `data/overlays/readings.json`: the room stands 9.5 over Base of Stairfalls (14975), the words' "low cliff, some five fathoms high" |
| the world, under no area | 17221 removed | b782bda3 | arrow census A022 "move": fp:671ced721c5f shifted by [1, -5, 1] (74,-60,0) -> (75,-65,1); the tree house left its neighbours' storey |
| the world, under no area | 112362 removed | b782bda3 | arrow census A059 "squash": 112361 squashed into the north half of 106239's cell [571,-82,0] (mume:3547373, mume:e35b25f812c9), so the climb up to the hideout no longer joins it |
| the world, under no area | 13452 0.62 -> 2.00 | b782bda3 | arrow census A067 "squash": 13452 into the north half of 13448's cell [331,-186,0], size 1.0 x 0.5 |
| the world, the Ettenmoors | 6947, 6961, 97452 added 2.50 | b782bda3 | arrow census A063 "squash": 6964 into 6961's cell [384,-81,0] (mume:2593819), so 6961's way down to 6964 is a step and its ridge (6947, 97452) comes to its floor |
| the world, the Lorien Surroundings | 101290 removed | b782bda3 | arrow census A038 "move": the part shifted by [-4, -1, -1] (mume:12370717, mume:8900255) puts 109437 at (460,-164,-1), directly under 101290: a storey left flat for a local space |
| the world, the Lorien Surroundings | 102491 2.70 -> 4.51 | b782bda3 | arrow census A025 "move": 102491 into the free cell across its up side (mume:7366363, (453,-149,-1)), under 98502 |
| Barnyard (patch:mume:8222468) | 117467 removed | 9f3f901e0acbe4eff91a6bca072a3746def0b42e "FIX.133: the farm house off the Old Farm Track drawn by hand at full size, the bedroom over the foyer" | the Large Bedroom (117472) placed by hand at (205,-51,1) one storey directly over the Foyer of the Farm House (117467) in the Barnyard instance, so the foyer's way up is stacked and it is no longer sunk 1.5 under it |
| Before a Crevasse (space:mume:16634493) | 119323 removed | b782bda3 | arrow census A089 "slot miniature": 13 rooms, mume:3606074 among them |
| Ruined King's Road (space:mume:13322210) | 3980 removed | b782bda3 | arrow census A077 "slot miniature": the 52-room Fornost miniature (anchor mume:851682 east to mume:5705338) now holds mume:203061 |
| the world, Dunland | 13453 0.05 -> 0.51 | b782bda3 | the same arrow census A067 squash: 13452 shares 13448's cell, so Ancient Settlement's step comes from another room |
| the world, the Old East Road | 6923 removed | b782bda3 | arrow census A034 "move": the part shifted by [0, -6, -1] (mume:7042586, (341,-77,-1)), away from 5926's way down |

No group is left unexplained, so the golden was accepted.

### `raise_decks()` and the Dunland causeway

Still needed, for the Dunland causeway alone. Both rooms carry `add: ["bridge:stone"]` in
`data/overlays/readings.json` (mume:12912629 = 14323 Fragmented Road near Some Brush, mume:8358211 = 14330
Crumbling Remains of a Road), so `LayoutLand.bridges_among()` draws both as decks; they are joined along the
ground (14323 at (316,-237,0) north of 14330 at (316,-238,0), exits both ways) and neither has a hand position
or a space on main. Main still stands 14323 on the level beside 14330 raised 3.89 (`tests/golden/raised_rooms.json`
before this accept: 14323 absent, 14330 3.89, 14331 3.89), so two decks joined end to end still stand a step apart
with no ground between them -- 3f1450eb's own words, and what raise_decks() fixes. Its canopy check is moot:
107120 and 108046 are now in the Platform above a Wide Chasm space and no longer raised, and 108045 was never
raised on main (the check that reads `[0, 0, 0]` would still fail), so a landing of the branch needs that check
rewritten to the Dunland pair alone. 3f1450eb named the Dunland causeway and the canopy trio as the map's only
joined decks at two heights; the canopy trio is gone, so the rule would now raise one pair and its
`deck_raised` count would be 1.

`fix/web-bridge-seam` was not touched: its two commits stay on the branch, to be rebased and re-scoped onto the
accepted golden by its owner.

## Handoff / resume

Updated: 2026-10-13 Europe/Berlin
Next action: land `opencode/fix-144` on main (the coordinator/integrator), then rebase and re-scope
`fix/web-bridge-seam` (3f1450eb, f75c0c3c) onto it: keep `Solver.raise_decks()` for the Dunland causeway alone
(14323 beside 14330, both bridge:stone), rewrite its canopy check to that pair, refresh its golden accept and
f75c0c3c's message, and drop KNOWN_SEAMS' 107120|108045 only if the sample still reaches it.
Blockers / unverified: no picture taken of any moved place; no group is unexplained. The gate line, for the
landing: `quick_gate: PASSED in 410 s; logs in /tmp/mume3d-gate-322592` (elevation_smoke 214 s, 0 of 3 tests
CACHED). Branch `opencode/fix-144`; the golden commit is alone in it.

### 2026-10-15, night-leftovers (branch night/leftovers)

- elevation_smoke on main fe3c328c8: green (1766 checks; storage/night-2026-10-15/leftovers/elevation-main.log): the
  golden accept of opencode/fix-144 (321055f08) is on main.
- `fix/web-bridge-seam` re-scoped: 3f1450eb cherry-picked (6b2ab0af8, Solver.raise_decks() in
  src/world/map_elevation.gd), its comment and the check in tests/elevation_smoke.gd real_map() rewritten to the
  Dunland pair alone (14323 at 14330's height, origin "deck", deck_raised 1). KNOWN_SEAMS stays removed: on main the
  sample never reaches 107120|108045 (no "known seam" line in the main log). f75c0c3c not taken; its golden is
  accepted afresh (daa338f6d): raised_rooms 1 added, nothing else -- the world, Dunland, Fragmented Road near Some
  Brush (14323) +3.89 (1354 -> 1355). elevation_smoke green with it (1768 checks).
- What changes in the game: 14323 stands at 14330's height, 3.89 over the land, so the causeway's two stone decks
  meet. To look at: Fragmented Road near Some Brush (14323) and Crumbling Remains of a Road (14330), Dunland, and the
  way from 14323's west end onto 14324 (a road), which the solve does not look at.
- Proposed changelog: Bridges joined end to end are one deck in the elevation solve (Solver.raise_decks()): the
  Dunland causeway's Fragmented Road near Some Brush (14323) rises 3.89 with Crumbling Remains of a Road (14330),
  where it stood a step under it with no ground between (FIX.144; 3f1450eb re-scoped, the canopy's case gone into a
  space).
- `fix/web-bridge-seam` can be deleted once this lands.

Closed 2026-10-25 by the user ("Close FIX.159, 144 and 132; close fix 231 and 184").
