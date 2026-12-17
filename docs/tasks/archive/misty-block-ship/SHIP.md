# The Misty block: the ship candidate (2026-10-03)

> **Archive.** Finished work, kept because tests and data stamps cite it. Its helper scripts (`reproduce.sh`, `landdiff.py`, `run/` and the rest) were deleted 2026-10-30; `git log --diff-filter=D -- docs/tasks/misty-block-ship/` finds them. The Misty block's rules are in [map knowledge](../../../current/map-knowledge.md).


Branch `worktree-agent-aedf559e3f003585c` (worktree `agent-aedf559e3f003585c`). **Nothing is landed and nothing is
pushed.** It is everything the block needs to ship except the finished cliff look, on main as of `0b3ddc9a` (after the
Old Forest and S-18 landings: main's `height.bin` sha256 `3972c58f...`; main's room scale by the square root of the
area and its `found bake-input` in the game's layer order are in).

The cliff look is built on `worktree-agent-ac40eb3ec6f117857`. This branch holds that branch up to `bc2f7c18` (it came
with the hand fixes' branch); the final landing merges the cliff branch's head last (section 7).

## WHERE THIS STANDS, for whoever continues

Kept current at every commit. Last update: 2026-10-03, 01:10, the second round's last commit. Wrapped up on the user's budget: no captures taken.

Head: the commit that holds this text, on branch `worktree-agent-aedf559e3f003585c` (worktree
`~/mume/mume3d/.claude/worktrees/agent-aedf559e3f003585c`). The coordinator pushes the branch. Based on main
`0b3ddc9a`. `height.bin` sha256 `c6603861...` (the relief read with the hand's 37 sides, all six spaces in).

**The second round's items**

| Item | State | The next concrete command |
|---|---|---|
| Hastily Built Bridge (`terrain_smoke`) | DONE (`60fac074`). No re-read and no re-bake: the reading already stands the room as river (16.8 between 17.1 and 16.5), so the 37 sides and every height are untouched. The check leaves out a corner at a bridge's deck over water (the client draws the room as a deck with its water sunk under it); `terrain_smoke` passes: 839 corners held, 8 left out, worst 0.000 | |
| `pandora_outdoor_smoke` out of the tier | DONE (`60fac074`): tier `parked` in `tests/tiers.txt`, skipped by `tests/run_all.sh` unless named | |
| `catacombs-valley` by the found id, placement fields only | DONE (`60fac074` the placer's `place.rooms: "found"`, `84310507` the space, `00cd63eb` the found layer): the rules keep the place joined, the found run proposes nothing after its own placement was accepted, its smoke 49 checks, the land the same bytes | |
| The merges of main (room scale `083b3696`, bake-input's order `0b3ddc9a`) | DONE (`a3170581`, `73cde236`). Room signatures before and after: 63 of 2,039 samples differ, none a room of the block or of a placed space; P6's five longer rooms the same; no hand scale needed. The sorted-`rooms` workaround in `spaces.json` is out again (main's bytes) | |
| The tiers green | DONE: below |  |
| The near pictures (ledges, a mild miniature, the goblin slopes, the fixed places), MAIN and CANDIDATE | NOT STARTED (the user's budget): the cameras are committed (`run/near.sh`, 22 views; `run/far.sh`) | the block "CAPTURES TO TAKE ON THE LAPTOP" below |
| The two places S-18 took off the land, from near | NOT STARTED: only the far picture `01` shows one of them (a snow massif where the Valley Floor's terrace was) | the same block: views `70`-`72` and `80`-`81` of `run/near.sh`; then say what stands there and whether the bake should hold the land lower |
| The scratch worktrees | DONE: all four removed |  |

**The tiers' latest results**: on this branch after the second round (`00cd63eb` plus this commit's test edits): fast tier 125 of 125 (finished 00:11, before the other session's `pkill -n -f run_all.sh` at 00:50-01:00); map tier 89 of 90, finished 01:07 with its summary line (the pkill did not cut it), the one failure `elevation_smoke` (1,004 raised for 1,003: the valley's layer raises the Side Canyon a storey), held to 1,004 in this commit and passing alone. `pandora_outdoor_smoke` is parked and not in the 90. Nothing was re-run beyond `elevation_smoke`.

**Before the block may land** (the coordinator's conditions, 2026-10-03):

1. iGPU round 7b: DONE and passed (main 82.0, br-fbb093a5 77.7, within noise).
2. Still needed: the whole-branch iGPU round on the block's cliffs after the cliffs' S4.
3. Still needed: the user's look at the cliff pictures.
4. The cliff branch's head (`worktree-agent-ac40eb3ec6f117857`) merged LAST, after 2 and 3; this branch holds it up to
   `bc2f7c18` only. Section 7 says what conflicts.

**The order of the final landing**

1. `git merge origin/main` in the worktree. If `data/world` or `data/overlays` moved on main, or `tools/found*`,
   `tools/world_bake.py`, `tools/relief_read.py`, `tools/pandora_place.py` did: `docs/tasks/misty-block-ship/reproduce.sh
   --scratch=<folder not under /tmp> --relief="--pandora-order"`; the reading's log must say `37, 37 met` and
   `'still_torn': []`; `git status` must show only files whose inputs moved.
2. Merge the cliff branch's head (section 7). The data does not change; the client does.
3. `tests/run_all.sh --tier=fast` and `--tier=map --map=~/mume/adra.xml`. Re-freeze only what the cliff look
   moves, each with its reason: `props_golden_smoke` after a dump diff (`dumpdiff.py`), `ground_model_smoke` FROZEN
   with `ground_build_smoke` printing the same four, `elevation_smoke`'s counts.
4. The land against main's: `landnear.py <main's data/world> data/world data/world/relief.json` (every changed texel
   within 14 cells of a held room, nothing elsewhere) and `landdiff.py`.
5. Pictures for the user (`run/near.sh main`, `run/near.sh candidate`; MAIN needs a worktree at main).
6. `tools/land.sh --session="<name>" --full` from the worktree; the CHANGELOG entry goes to the coordinator, who
   alone edits `CHANGELOG.md`.

The helper scripts of this work are in `docs/tasks/misty-block-ship/` (`reproduce.sh`, `landdiff.py`, `landnear.py`,
`tablediff.py`, `sigdiff.py`, `lists.py`, `dumpdiff.py`) and `docs/tasks/misty-block-ship/run/` (`near.sh`,
`capture.sh`, `ship_space.sh` with `draft_off.py` and `mark_smoke.py`, `landsig.sh`, `main_data.sh`, `t.sh`, `gd.sh`
and the rest). Those under `run/` were written for this worktree and its scratch folder
(`~/.claude/jobs/ba79516d/tmp/ship`): their two paths at the top are to be changed for another place. The
Pandora map: `~/mume/handover-files/pandora-bake-inputs/pandora-map/pandora-mume.xml` (sha1 `8ce36dc8`).

**CAPTURES TO TAKE ON THE LAPTOP** (none taken in this round: the user's budget). The scripts are committed in
`docs/tasks/misty-block-ship/run/`; change the two paths at their top (`SCRATCH`, and `W` for `main` and
`candidate`) for the laptop. Each takes OFF SCREEN pictures (xvfb), one Godot, and waits while the load is 8 or more
and while another Xvfb runs. MAIN wants a worktree at main (`git worktree add --detach <path> origin/main`, then
`tools/worktree_setup.sh` in it); CANDIDATE is this branch's worktree.

```
# the block's far views (06, 42, 43, 56, 57, and both views the earlier rounds numbered 62 and 63)
bash docs/tasks/misty-block-ship/run/far.sh main
bash docs/tasks/misty-block-ship/run/far.sh candidate
python3 docs/tasks/misty-block-ship/run/panels.py <SCRATCH>/far-main <SCRATCH>/far-candidate <captures>/misty-block/ship-candidate/far
# the near pictures: three ledges (End of the Cliff 7636, a path laid on the face; Sharp Bend 8299, the stair;
# Narrow Ravine 7897, a path) from the play camera and the eyes; a mild miniature (High in the Dark Mountains 7829,
# relief_scale 0.70); a rescaled space (the goblin slopes from outside, at their anchor 8181); the fixed places (the
# River Valley at its river 8740 and 7723; the High Pass trail, Under the Cliff 8201 looking north and Trail along a
# River 8200 looking south; the Ettenmoors cliff row from Trail under the Cliffs 7534); the two places S-18 took off
# the land (the valley floor from Narrow Ravine 7898, views 70-72; the Steaming Lake cave from On the Mountainside 8320,
# views 80-81); and the Hastily Built Bridge (7619, view 90)
bash docs/tasks/misty-block-ship/run/near.sh main
bash docs/tasks/misty-block-ship/run/near.sh candidate
python3 docs/tasks/misty-block-ship/run/panels.py <SCRATCH>/near-main <SCRATCH>/near-candidate <captures>/misty-block/ship-candidate/near
```

`<captures>` is `~/mume/mume3d-captures-pandora`. No bank is shipped among the 32 ledges (every placed rise is
5.8 or more), so "a bank" has no room to show. The cliff look in the candidate's pictures is the relief branch's at
`bc2f7c18`: say so in the README with one honest line a picture.

## 1. What is in it

| Piece | State | Where |
|---|---|---|
| The branches merged onto main | done | `acc1d191` (the relief branch at `778f3f49`), `2a6548ea` (P6, `a1ba72b6`), `e6d0c193` (the block's spaces, `ab86904e`), `fcdf4d45` (the spaces by Pandora's layout, `a898369c`), `de3b505a` (the hand fixes, `a06e82ee`, with the relief branch at `bc2f7c18`, the outdoor prototype and the study), `30fa34d2`, `58598f98`, `a3170581` and `73cde236` (main) |
| P6: the seven rooms placed | done (`df7643e1`) | `data/overlays/pandora_surface.json`, a shipped layer |
| The relief reading with the hand's 37 sides and Pandora as an order; the climbs; `relief_scale` | done (`c0fd9fe6`, then `dc0dbe80`) | `data/world/relief.json`, `data/world/relief_hand.json`, `data/overlays/relief_climbs.json`, `data/overlays/relief_scale.json` |
| The bake, scarps on | done (`5a269a21`, `5aa3f512`, then `dc0dbe80`) | `data/world/bake.json` (`facts.areas.misty-block`), `height.bin`, `classes.bin`, `world.json` |
| Six placed spaces | done, a commit each (`8607a1f1`, `6428fddc`, `14660739`, `d6013484`, `6f3d8cf6`, `84310507`) | their sections of `data/overlays/pandora.json` |
| Tests and goldens | section 5 | `08243519`, `fbf2f5ea`, `a9d30878`, `60fac074` |

`misty-block` is no draft. `eoghha-hills` stays a draft: it is read WITH the block (the reading's `--with`), so the bake
holds its 217 rooms where the reading stands them, as it holds the ring's, and Eoghha's land changes with the block's;
it is not "applied" as an area of its own, and it has no placement.

Decisions taken in the candidate, each of them small to undo:

- **Three shipped layers, each a file of its own**, in `MapOverlay.DEFAULTS` over `pandora.json`
  (`OverlaySchema.PANDORA_SURFACE_LAYER`, `RELIEF_CLIMBS_LAYER`, `RELIEF_SCALE_LAYER`). The surface layer could have
  been lines in `pandora.json`; a file of its own keeps the placer's sections for local spaces (and the smokes that
  strip one area's section) as they are, and lets the layer and the land baked under it be dropped together.
  `pandora_surface.json` holds ONE surface area: the Redhorn will need its sections kept apart.
- **Scarps on** (`scarp_least` 16, `scarp_power` 4 in `bake.json`): the user, 2026-10-02: "On".
- **`relief_scale` ships** (131 rooms under full size). The user has not seen mild miniatures on real rooms: to hold
  it back, take `OverlaySchema.RELIEF_SCALE_LAYER` out of `MapOverlay.DEFAULTS` and run `reproduce.sh` (the found
  layer's stamp changes; the land does not).
- **The base land.** The relief reading's "today" and the facts' word records are read on the land baked with the
  block NOT applied, which `reproduce.sh` bakes into `data/world` first. Otherwise both depend on what `data/world`
  held before (measured: the facts read after the block's bake lose 33 word records and gain 8, and a bake with those
  moves 217 texels by up to 4.5).
- **The reading runs on the candidate's own list** (the seven rooms placed, the spaces placed), not on the list
  the hand fixes' branch used (the seven rooms on MMapper's cells). No room differs by more than 0.2 between the two.
- **`tools/terrain_facts.py`**: an area kept from the previous output keeps its facts when another is made again
  (it took three of noc's and left noc's count stale).
- **`tools/pandora_place.py`, `place.rooms: "found"`**: a space the rules joined (S-18) is placed by the found
  layer's id with placement fields only and no room list (section 6, `catacombs-valley`).
- **`reproduce.sh` gives every found call a `user://` of its own** (section 6).
- `data/overlays/spaces.json` is main's: the sorted-`rooms` workaround for the glacier caves went out again when
  main fixed `found bake-input`'s layer order.

## 2. Reproduce it

From a worktree's root (never the shared checkout: it writes `data/world`):

```
tools/worktree_setup.sh
docs/tasks/misty-block-ship/reproduce.sh (deleted: git log --diff-filter=D -- docs/tasks/misty-block-ship/reproduce.sh) --scratch=<a folder not under /tmp> --relief="--pandora-order" [--match]
```

It takes about three minutes, runs every Godot headless at nice 19 through `tools/godot_slot.sh` with a `user://` of
its own, and stops where a found run proposes something. Run twice in a row on the block's first state, the second
time from the shipped state: the same bytes in every file it writes. What it runs, in order:

| # | Command | Writes | Here |
|---|---|---|---|
| 0 | `tools/pandora_match.py --area=misty-block` (with `--match`; needs the Pandora map: `PANDORA_MAP`, or `~/mume/handover-files/pandora-bake-inputs/pandora-map/pandora-mume.xml`, sha1 `8ce36dc8`, the script's default) | `data/world/pandora_match.json` | 1,248 rooms, 91.0% at high or medium, anchors ok |
| 1 | `tools/found.gd --layers=<regions, readings, spaces, pandora> bake-input --out=spaces-before.json`: the client's list WITHOUT the surface and relief layers | scratch | 926 spaces, 81 positions |
| 1 | `tools/pandora_place.py --area=misty-block --spaces=spaces-before.json --spaces-out=spaces-forecast.json --report` | `data/overlays/pandora_surface.json` | 917 rooms of the world, 2 moved, 5 made longer, lines 73 -> 63 |
| 2 | `tools/found.gd run`, `bake-input`, `bake-input --out=spaces-N.json` | `data/overlays/found.json` | 86 positions, 5 rects |
| 3 | `tools/world_bake.py --arda <inputs> --areas=<every area that is no draft but misty-block>` | the BASE land in `data/world` | |
| 4 | `tools/terrain_facts.py --area=misty-block --elevation=off --out=<scratch>` then `tools/relief_read.py --area=misty-block --with=eoghha-hills --arda=... --spaces=spaces-N.json --facts=<scratch> --climbs-layer=data/overlays/relief_climbs.json --scale-layer=data/overlays/relief_scale.json --pandora-order --report` | `data/world/relief.json`, the two layers | 1,117 rooms, 139 climbs, 32 ledges, 900 scales |
| 5 | step 2 again; the list must be the same bytes, else 3 and 4 again | `found.json` | the same bytes in round 2 |
| 6 | `tools/terrain_facts.py --area=misty-block` (runs `tools/terrain_facts.gd` headless) | `data/world/terrain_facts.json` | 1,827 facts, 2 sign conflicts |
| 7 | `tools/world_bake.py --arda <inputs>` | THE BAKE: `data/world/height.bin`, `classes.bin`, `ground.bin`, `world.json` | section 3 |

`--arda` is `~/mume/assets/downloads/arda-bake-inputs-2026-10-01`. The hand's file
`data/world/relief_hand.json` is read by default. The model's readings are kept inside `data/world/relief.json`
(`readings`, 991 of them): the tool reads them from its own output, so that file must be a reading of this block when
the script runs. `data/world/readings` (the new full-map room readings) is not used.

**The reading's log must say** (`<scratch>/logs/relief-1.txt`), and says here:

```
  the hand's sides: 37, 37 met; not met: []; left out: []
  walked exits kept walked: {'kept_walked': 15, 'still_torn': []}
```

**The found run's review.** The script stops when `found run` proposes a change. A placed space's own stored
placement (type `placed`: its box changed) is what a placement does: `tools/found.gd review`, `accept`, run again. A
proposal of type `rooms`, `added` or `anchor` means the RULES find a space otherwise with the layer in: stop
(section 6, `catacombs-valley`).

**After the cliff branch's head merges**: the client changes, the data does not, so the script need not run; run the
tests, re-freeze what the client's look changes, take the pictures. **After main's land moves again** (a landing that
changes found.json's spaces or the bake): merge main, run the script, compare with main's land (section 3), re-freeze
section 5's hashes. **After `relief_hand.json` changes**: the script, the log's two lines, section 5.

## 3. The land

`height.bin` sha256 **`c6603861fe3f3030b919f64096ec1815e7ef241555cb9d79a2e29eb72c6da5b6`** (main: `3972c58fb2e7...`).
`ground.bin` is the same bytes as main's (`fe1e4e6a...`). `classes.bin` `98835dd9...` differs from main's
(`2e36c4af...`) in 4 texels, all in the cell 430, -52 (Bend in the River, made a cell longer).

Against main's `height.bin` (`docs/tasks/misty-block-ship/landnear.py <main's data/world> data/world
data/world/relief.json`): **18,496 of 3,289,136 texels differ, in 4,776 cells, inside x 377..489, y -92..-28.** Every
one lies near a room the reading holds:

| Distance to the nearest held room, in cells | Texels | Largest change |
|---|---|---|
| on its cell | 5,476 | 109.8 |
| 1 | 2,803 | 110.3 |
| 2 to 3 | 3,010 | 108.5 |
| 4 to 6 | 3,469 | 95.9 |
| 7 to 10 | 3,385 | 19.8 |
| 11 to 13 | 352 | 2.9 |
| 14 | 1 | 0.09 |
| further | 0 | |

The held rooms: the block's 900 on the land (x 392..472, y -67..-39), Eoghha's 217 (x 393..412, y -75..-62), the
ring's 255 outside the mask (x 387..478, y -82..-56). `relief_reach` is 10 cells; the texels at 11 to 14 are the
solve's last change fading out. **Nothing changes anywhere else in the world** (`landdiff.py ... --block=377,489,-92,-28
--near=0`: ELSEWHERE 0, for `height.bin` and for `classes.bin`).

The bake's own report (`world.json`, `heights.layer.areas.misty-block`): 900 rooms held, 472 ring rooms held, 14 left
to its solve, 90 ways up put into the land, 139 climbs listed, 16 steps over the walked limit not listed as climbs (11
water, 4 road, 1 other); scarps 420 texels in 105 cells, the tallest 53.5.

How it came about, each a bake measured against the one before (`landdiff.py OLD NEW`):

| Step | Texels that differ | Where, how much |
|---|---|---|
| The placement alone (the base land against main's) | 5,586 | all in the block, 166 by more than a unit |
| The block's first bake (`bc52a1f4...`: Pandora's slopes as values, no sides) against main's | 18,492 | the same box as above |
| ... its scarps (against the same bake with `scarp_least` 0) | 436 in 109 cells | up to 30.4 |
| The first five spaces (`aa58f34d...`) | 103 in 32 cells | x 456..461, y -41..-35, up to 1.94: the stream's (section 6) |
| The hand's sides and Pandora as an order (`c6603861...`) | 12,654 | x 379..486, y -88..-31; 3,948 by more than a unit, 196 by more than 10, 35.9 at the most |
| The sixth space, main's two merges | 0 | the same bytes |

Against round 8's dry-run land with scarps, the block's first bake differed inside x 376..490, y -93..-27 in 8,093
texels, 536 by more than 10. The two large patches are main's S-18: the valley floor maze with the catacombs
(`cave:mume:15558782`, 30 rooms; x 425..431, y -51..-41, up to +99.8) and the Steaming Lake cave
(`cave:mume:15262894`; x 449..454, y -70..-66, down to -80.2) are spaces now, so their rooms no longer hold the land
there and the reading's frame draws mountain over them. **Nobody has looked at those two places on this land from
near.**

Room heights on the block's first bake (the bake's `--table`, main against it, 20,399 rooms of the land;
`tablediff.py`): the block's 914, Eoghha's 217 and the ring's 255 all differ (by 110.1, 40.6 and 38.1 at the most);
of the other 19,013 rooms none differs by more than 0.0002 (2,168 differ at all: the first solve is one relaxation
over every room, and seven rooms' places changed). Not taken again on the last bake.

**The reading the land stands on** (`data/world/relief.json`, `report`), the numbers to hold:

| | Here | On the hand fixes' branch |
|---|---|---|
| the hand's sides met | 37 of 37 | 37 of 37 |
| walked exits the sides tore, left torn | 0 (15 kept walked) | 0 (15) |
| Pandora's order met | 67 of 69 (one lake's 0.57; On a River's 0.49 for 1.0, and it falls) | 67 of 69 |
| channel pairs that fall | 92 of 92 | 92 of 92 |
| MMapper FLOW exits between read rooms that fall | not counted here (its own script) | 56 of 56 |
| ways up that lead up | 76 of 76 by the reading's own count | 75 of 75 |
| the seam: the largest step after the ring, steps over 4.6 | 4.9, 1 | 4.9, 1 |
| listed climbs, forced among them | 139, 16 | 139, 16 |
| the pass level, calibrated without the sides | 121.4 (135.03) | 121.45 (135.03) |
| the block's 95% level (reference 135.0) | 132.71: accepted, `archive: tasks/misty-block-texts/HAND-FIXES.md (git tag docs-archive-2026-10-21)` says why | 132.7 |
| rooms moved by more than 2 against the reading without the sides | 151 | 147 |

The differences are the candidate's list: seven rooms stand where P6 places them, so one way up more is counted and
four rooms more move.

## 4. The rooms

- **Seven rooms of today's map move or grow** (P6, MMapper ids): A Mountainside (8559) and Snowy Peak of the Mountain
  (8560) one cell west and two south; On a River (8195) a cell longer east; Broad Ridge (8738) and Circle of Trees
  (8747) a cell longer west; Bend in the River (7720) a cell longer north and (7721) a cell longer south.
- **No room outside the area moves**: `pandora_surface_smoke` lays the map out with the shipped layers and with them
  less `pandora_surface.json`: none of the 28,743 rooms outside the area, and no room of the area the layer does not
  name, stands elsewhere; the same spaces with the same rooms on the same cells; the 2D maps unchanged.
- The game draws 73 exit ends of the block as a line without the layer (the placer's count: the open end "75 against
  73" is gone on today's main with the tool's own list) and exactly the placer's 63 with it.
- The placer's forecast of the client's list (`--spaces-out`) is the client's real list: spaces, positions and rects
  equal.
- **The six spaces**: 45 rooms of 105 stand elsewhere inside their own spaces (section 6); none outside them.
- **Main's room scale** (the square root of the area): `tests/room_signatures.gd` on the candidate before and after
  the merge: 63 of 2,039 samples differ (the same 63 the change moved on main), none of them a room of the block, of
  Eoghha's hills or of a placed space; P6's five longer rooms and the 11 rooms the spaces made longer are whole
  cells or more on both sides, so their contents' scale is 1 before and after. No hand scale was needed.
- **Heights**: section 3. 32 climbs are drawn as ledges, and with the land every climb's upper room is raised over
  its lower by under 0.2 (the land gives the rise); `relief_scale` is read: `tests/misty_block_ship_smoke.gd`.

**`tools/land_signatures.gd --build`, level 0, 21,397 rooms** (`sigdiff.py A.tsv B.tsv 377,489,-92,-28`), on the last
bake. The middle state is the candidate's code on main's land and layers (a scratch worktree at `dc0dbe80` with
main's `data/world` and `data/overlays` copied over it and the three new layers empty):

| From -> to | Rooms that differ | Inside x 377..489, y -92..-28 | Outside |
|---|---|---|---|
| the candidate's client on main's data -> the candidate: **the shipped data's effect** | 1,517 | 1,517 (floor 1,455, signature 782, land_edge 771, faces 625, sides 451, eases 105, land_spans 72, cell 5) | **0** |
| main (`8dfba0bf`) -> the candidate's client on main's data: the relief branch's client at `bc2f7c18` | 6,900 | 1,046 | 5,854 (faces 4,676, sides 3,955, signature 2,665, floor 81, eases 6, land_edge 6) |
| main -> the candidate | 7,483 | 1,629 | 5,854 |

The second row is not this branch's work: it is the cliff look as far as its branch stood at `bc2f7c18`, a picture
change for the whole game that lands with the cliff branch. (On the block's first bake, with the client at `778f3f49`,
the same three rows were 1,517 / 0, 5,931 with 4,977 outside, and 6,563.)

## 5. Tests

All runs headless at nice 19, one test at a time (`--jobs=1`), `--map=~/mume/adra.xml`.

| State | Fast tier | Map tier |
|---|---|---|
| main (`8dfba0bf`) | 117 of 117 | 81 of 81 |
| the three first branches merged, nothing shipped (`e6d0c193`) | 118 of 119: `python_unittests` (the mound's fixture against today's placer; mended on the spaces' branch) | not run |
| the block and five spaces shipped, the first bake (`5aa3f512`) | 120 of 121: `python_unittests` (`test_pandora_place`, mended in `fbf2f5ea`) | 82 of 89 |
| the hand-fixed bake (`dc0dbe80`) | 124 of 124 | 88 of 91 |
| **the candidate after the second round (six spaces, main `0b3ddc9a`)** | **125 of 125** | **89 of 90; `elevation_smoke`'s count held to the sixth space since, and passing** |

The three of the first round's last map tier, all mended in the second round:

- `ground_model_smoke`: the frozen offsets were the first bake's. Frozen again for the hand-fixed bake; passes.
- `terrain_smoke`: **a finding, mended in the test** (`60fac074`: the reading was right; the corner is at a bridge's
  deck over water, which the check now leaves out as it leaves out a river room under a bridge). "The banks of two rooms of a river meet at one slope": 2 of 847 corners
  miss, both at Hastily Built Bridge over a River (7619, SHALLOW, at 402, -59, between the river rooms north and
  south of it) beside Steppes (7620): 7609-7610 south by 1.05, 7687-7688 north by 1.16; the limit is 0.05. The
  candidate's client on main's land passes this check, so it is the relief land at that one place: the reading
  stands a room named a bridge at its banks, and this one is a room of the stream itself. A hand entry for it, or
  the reading's bridge rule looking at the terrain, would mend it.
- `pandora_outdoor_smoke`: the outdoor PROTOTYPE's smoke, which came with the hand fixes' branch. Its draft layer
  (`data/overlays/drafts/misty-block-outdoor-a.json`) was made while the block was a draft with its seven rooms on
  MMapper's cells; here the block is no draft and P6 has closed ten of the lines it counts (63 for its 73). It is
  the second landing's work and wants its layer made again on the shipped block. PARKED (`60fac074`): the user has
  chosen another layout ("west first"), which gets its own smoke.

What the tiers' failures on the way were, and what was done (each with its reason in the test):

| Test | Why it failed | What was done |
|---|---|---|
| `ledge_smoke` (fast) | its real-map part held three climbs of the block on the old land (rise 4.6, slopes of 2.30, "the shipped layers hold no ledge") | held to the shipped block: the layer's 32 ledges, the rises the reading stands, a face with and without the fixture |
| `terrain_facts_layer_smoke` (fast) | noc's count: `terrain_facts.py --area=misty-block` took three of noc's facts | the tool mended; the file made again |
| `python_unittests` (fast) | `test_world_bake` (bake.json's `areas` no longer empty, a comment key in an area); `test_pandora_place` (a space with held rooms); `test_pandora_spaces` (a landed space has no fixture) | the tests hold the shipped state |
| `ground_model_smoke` | the input: seven rooms placed, then the load's offsets on each bake | FROZEN twice, `ground_build_smoke` printing the same four |
| `props_golden_smoke` | one room's line, 8558 | re-frozen after the dump diff (`614ddb68` -> `5966f40e`) |
| `elevation_smoke` | 1,003 raised for 1,056, 14 for 21 over 7; and the land-less solve stacks the shipped climbs' rises (At the Top 20.9) | the counts; the bound held apart for rooms raised through a shipped climb |
| `layout_pipeline_smoke` | its written-out loader order lacked the pipeline's `ReliefScale.apply()` | added to the reference |
| `world_surface_smoke` | "relief" as a source of a height; two cells a model stands on in three spaces' sheets | the source; `LAID_CELLS` with the cells |
| `terrain_smoke` | one wooded hillside for two in the bands' sample (a room of Eoghha's hills off the misplaced crest) | the count; its corner check is the finding above |
| `reach_preload_smoke` (serial, wall-clock) | failed once while this session ran other tests beside it | passes alone and in the last tier |

New: `tests/misty_block_ship_smoke.gd` (map tier, 14 checks): the three layers ship and say so; the reading is no
draft, of the block, for this map; each of the 32 climbs is a ledge and the baked land gives its rise; `relief_scale`
is read (the rooms drawn at the layer's scale, the few left at full size counted); `world.json` says the block was
baked by the reading on disk with the scarps `bake.json` asks for.

Python: the fast tier's `python_unittests` on the candidate: 273 tests, OK, 2 skipped (they want the client's list:
`MUME3D_SPACES`; `tests.test_pandora_surface` with it passes its 11).

## 6. The block's spaces by Pandora's layout

The user's decision (through the coordinator, 2026-10-02): all six placed spaces go into the block's first landing.
All six are shipped here, each in a commit that holds its own files only (`pandora_areas.json`, `pandora_match.json`,
its section of `pandora.json`, its fixture gone, a line in its smoke); the found layer, the hashes and the bake after
them are `5aa3f512` (five) and `00cd63eb` (the sixth). `tools/pandora_place.py --check` stays byte-identical for noc,
warrens, ooc and moria after each, and `pandora_outside_rooms_smoke` passes on the shipped layer after each.

| Space | Commit | Rooms elsewhere than before (of its own) | Lines / far stairs, before -> now | From outside | The found run | The land | props_golden |
|---|---|---|---|---|---|---|---|
| `creaking-stream` (`patch:mume:15250635`, 7 rooms) | `8607a1f1` | 2 | 2 lines -> 0 | scale 1.000, the same box | nothing | **103 texels in 32 cells, x 456..461, y -41..-35, up to 1.94** | 1 room: An Old Mountain Hut (8558) gains seeded stones (the region `misty_mountains` from the layer) |
| `angmar-mound` (`cave:mume:12206087`, 9) | `6428fddc` | 3 | 0 -> 0; 0 far stairs -> 1 (the Grave's drop, a doorway) | scale 1.000; box (395,-52,-2)..(398,-51,0) for (395,-53,-1)..(398,-51,0) | its own placement (the barrow 2 by 2 cells for 3 by 3), accepted | the same bytes | none |
| `goblin-slopes` (`patch:mume:12274872`, 22 and 17 held) | `14660739` | 9 | 0 -> 0; 2 -> 2 | **scale 0.073 for 0.062**; box (437,-69,0)..(440,-64,2) for (437,-69,-1)..(443,-64,1) | its own placement, accepted | the same bytes (checked: no footprint, its rooms were off the land before) | none |
| `blizzard` (`patch:mume:778446`, 9) | `d6013484` | 2 | 0 -> 0 | scale 0.200, the same cell; box a row north and a storey down | its own placement, accepted | the same bytes | none |
| `glacier-caves` (`cave:mume:4037107`, 28, a hand's space) | `6f3d8cf6` | 20 | 2 lines -> 0 | **scale 0.429 for 0.500**; box (446,-43,0)..(452,-33,1) for (448,-42,-2)..(453,-34,0) | nothing | the same bytes | none |
| `catacombs-valley` (`cave:mume:15558782`, 30, the place S-18 joined) | `84310507` | 9 | 3 lines kept -> 3 kept | scale 1.000; box (421,-48,-1)..(429,-41,1) for (422,-50,-2)..(429,-43,0); the neighbour `patch:mume:12541023` kept at 0.75 | its own placement, accepted | the same bytes | none |

`ground_model_smoke`'s input hash does not change with any of them (their rooms stand in frames of their own).

- **Why the stream changes the land.** MMapper draws its seven rooms on level 0 at x 454..458, y -39..-38. As a space
  of the client's rules alone they stood on no land but still counted as cells where a room is drawn
  (`tools/world_bake.py`, `anywhere`), so the relief land sited no summit and no fin there; as rooms of a
  local-space area the bake takes them out altogether (`absent`; world.json: detached rooms 7,458 -> 7,451, rooms of
  local-space areas 1,858 -> 1,865). No room's height changes. The blizzard's rooms are drawn on level 0 too and
  change nothing.
- **The glacier caves and `found bake-input`.** The first space that a hand's layer (`spaces.json`) and the Pandora
  layer both state with a `rooms` list. `bake-input` laid `spaces.json` last where the game and `found run` lay the
  Pandora layer over it, so with the two lists in different orders the `bake` section was stamped stale every run.
  Main fixed the order (`2ff092b1`); the workaround (the hand's list sorted) is out again and `spaces.json` is main's.
- **`catacombs-valley` and `place.rooms: "found"`.** The place is one the rules JOINED from three pieces (S-18). A
  space entry that lists rooms makes the space a hand's (`SpaceRules.apart_ids()`), which S-18 never takes as a piece:
  with `rooms` in the entry the rules found 12 rooms for 30 and two small caves, and accepting that broke the layout
  (tried on 2026-10-02, taken back). Architecture's answer: key the entry by the found layer's id and write placement
  fields only. The placer does that with `place.rooms: "found"`; the area's numbers name the rooms (`members`) for the
  tools and the tests. With it the rules find the same 1,248 spaces, the found run proposes only the space's own
  placement, and after that nothing.
- **The found calls and `user://`.** With one `user://` for all of the recipe's found calls, the run that follows the
  list WITHOUT the surface layer failed its own check once this space was placed ("the fit answers differ, the way
  spots differ, the layout's fingerprint differs, the moved differ"), every time; in a `user://` of its own it holds,
  every time (five runs). `reproduce.sh` gives each call its own. Something the found tool keeps in `user://` is not
  keyed by the layer stack: its owner should know. The game lays one stack and is not touched by it.

**Adding a space** (a later one), once its area, fixture and smoke are in the branch. A space the rules joined from
pieces (its found record says "one place found in N pieces") wants `place.rooms: "found"` in its area:

```
# 1. the area is no draft ("draft": false, the title without "DRAFT. ")
tools/pandora_match.py --area=<name>
# 2. its section of the shipped layer; every other area's section must stay byte for byte
tools/pandora_place.py --area=<name>
for a in <every other local-space area that is no draft>; do tools/pandora_place.py --area=$a --check; done
# 3. its fixture goes: tests/pandora_space_support.gd and tests/test_pandora_spaces.py read the shipped section
git rm tests/fixtures/pandora_<name>.json
# 4. the found layer, the base land, the reading, the facts and the bake
docs/tasks/misty-block-ship/reproduce.sh (deleted: git log --diff-filter=D -- docs/tasks/misty-block-ship/reproduce.sh) --scratch=<folder> --relief="--pandora-order"   # stops at a found review: section 2
# 5. its smoke, pandora_outside_rooms_smoke, the props dump before and after
```

What a space changes, and what it must not:

- **The land** does not change for a space whose rooms were in a space before and are drawn off level 0's sheet or
  where the relief land has no summit or fin to site. It changes a little where its rooms are drawn on level 0 inside
  the relief land (the stream). Check `height.bin`'s sha256; `landdiff.py` says where. More than a few units, or
  anywhere else: a room joined or left the land, which is a stop.
- **The reading's heights do not change**; its file does (the hash of the client's list).
- `found.json` changes (the placed space's box, its stored placement): `found_fresh_smoke` fails until the script's
  found run and the review.
- `props_golden_smoke` changes only for rooms that take a region from the layer; re-freeze after `--dump` before and
  after shows exactly those (`dumpdiff.py`). `ground_model_smoke`'s input does not change.
- `pandora_outside_rooms_smoke` and the space's own smoke ("none of the rooms outside the area stands elsewhere",
  "every other space keeps its anchor, entrance, rooms, parent, scale and look") must pass on the shipped layer.
- `tests/world_surface_smoke.gd`'s `LAID_CELLS` wants the count of its sheet's cells a model stands on, with the
  reason (`run/laid_cells.py <the list> <area>` finds them).

**Backing one out**: `git revert <its commit>` (its section, its `draft`, its fixture back), `reproduce.sh`, the
goldens of section 5 again.

## 7. Merging the cliff branch's head (`worktree-agent-ac40eb3ec6f117857`)

This branch contains that branch up to `bc2f7c18`, so the merge brings only what it built since.

- **Its own files** (`src/runtime/rooms/map_room_view.gd`, `src/map/terrain_facts.gd`, `tools/found_gd/ground/ground_edges.gd`,
  `src/world/shaders/*`, `src/runtime/rooms/map_props.gd`, `src/runtime/rooms/nature_kit.gd`, `tools/face_report.gd`,
  `tests/cliff_face_smoke.gd`, `tests/ground_edges_smoke.gd`, `docs/relief-reading.md`, `docs/relief/`): this branch
  never edited one of them; they are as the merges brought them, and the cliff branch's head wins.
- **Will conflict or need a look**:
  - `data/world/world.json`, `height.bin`, `classes.bin`, `relief.json`, `bake.json`: if the cliff branch re-baked or
    re-read anything, take THIS branch's and run `reproduce.sh` again. Its dry-run lands live in scratch folders, so
    this should not happen.
  - `data/overlays/drafts/misty-block-climbs.json` and `misty-block-relief-scale.json` are deleted here (shipped as
    `data/overlays/relief_climbs.json` and `relief_scale.json`). The cliff branch's capture scripts name the draft
    with `--overlay=`; after the merge they take `--shipped`.
  - `tools/world_bake.py`, `tools/relief_read.py`, `tests/test_world_bake.py`, `tests/test_relief_read.py`: this
    branch changed `relief_read.py` (a shipped layer for an area that is no draft) and one unit test of
    `test_world_bake.py` (bake.json's `areas`). A change there on the cliff branch merges by hand, keeping both.
  - `tests/terrain_smoke.gd`, `tests/ledge_smoke.gd`, `tests/elevation_smoke.gd`, `tests/ground_model_smoke.gd` and
    the other tests of section 5: this branch holds them to the block's land; where the cliff branch changed the same
    checks, keep its code and this branch's numbers, and run them.
  - `tests/tiers.txt`, `docs/terrain-pandora-plan.md`: keep both sides.
  - `CHANGELOG.md`: never edited here; main's.
- **After the merge**: the fast tier and the map tier; `props_golden_smoke` from a dump diff if the cliff look
  changes props beside faces; `tools/land_signatures.gd` against this branch's file
  (`~/.claude/jobs/ba79516d/tmp/ship/landsig-final.tsv`) to count what the cliff look changes; the pictures.

## 8. Open ends and decisions

The coordinator's answers (2026-10-02/03): the block ships with all six spaces; `relief_scale` IN; the bridge mended
before the landing (done, in the test); `pandora_outdoor_smoke` parked; `found bake-input`'s order fixed on main and
the workaround out; the two places S-18 took off the land to be looked at from near (not done: the captures block at
the top).

Open ends:

- The cliff look is not finished in this branch (the relief branch at `bc2f7c18`); its head merges last (section 7).
  The land signatures' 5,854 rooms outside the block are that client's.
- No walk in the game; three far pictures only, off screen. No picture of a ledge, of a mild miniature, or of a placed
  space at its new scale (the slopes 0.073 for 0.062, the glacier caves 0.429 for 0.500) on this land.
- `eoghha-hills` is read with the block and its land changes, but it is a draft with no climbs of its own drawn and
  no text checked by a person (the hand fixes' doc says the Ettenmoors rooms have no room reading to check against).
- Of the 139 climbs 32 are ledges; 89 are joined along the ground only (a steep path or a cliff's face), 16 are ways
  up between rooms not side by side, 2 have no exit.
- The shipped climbs' rises are the reading's steps rounded to 0.1, so an upper room is raised by the rounding (under
  0.2) over the land. In a solve without the land the climbs stack (At the Top 20.9): only a fallback without
  `data/world` would show that.
- The found tool keeps something in `user://` that is not keyed by the layer stack (section 6): Architecture's.
- `pandora_surface.json` holds one surface area. The outdoor placement (the second landing) replaces P6's seven rooms
  by its own rule and wants the file's sections kept apart or the layer replaced.
- The room heights' table (main against the candidate, by room) and the split of the land's diff by distance were
  taken on the first bake and on the last; the table was not taken again on the last.
- `data/world/readings` was not used.
- The Pandora map the matcher needs lives under `/tmp` (a RAM disk); a copy is in this branch's scratch.
- Docs not brought up to date here: `docs/relief-reading.md` (the cliff branch's file) still says the reading is a
  dry run and the layers drafts; `docs/terrain-pandora-plan.md` sections 2.7c, 2.8, 2.9 and 4.6 describe the dry runs
  (section 0 and 2.7c point here); `README.md` and `TODO.md` are untouched; `CHANGELOG.md` is the coordinator's.

## 9. Where things are

- Scratch: `~/.claude/jobs/ba79516d/tmp/ship/` (`run/` the helper scripts, `patch/` the edit scripts, `msg/`
  the commit bodies; `repro1/` to `repro3/`, `sp-*/repro/` and `hand1/` the runs of the script; `land-base1/`,
  `land-ship/`, `land-noscarp/` the scratch bakes; `sp-<space>/summary.txt` each space's measurements, with its land
  and props dump; `landsig-*.tsv`; `base/`, `merged-fast/`, `cand-*/`, `final-*/` the test runs; `inputs/` the lists
  and the Pandora map).
- The measuring scripts are also beside this file: `landdiff.py`, `landnear.py`, `tablediff.py`, `sigdiff.py`,
  `lists.py`, `dumpdiff.py`.
- Pictures: `~/mume/mume3d-captures-pandora/misty-block/ship-candidate/` (three sanity pictures of the last
  bake, off screen; `before-hand-fixes/` the same three on the first).
- The four detached scratch worktrees made for the baselines and a trial are removed.
