# Natural separators: baseline (FEAT.91 package 1, "Measure")

Desktop (Arch, RTX 3060 Ti, NVIDIA driver, off screen in Xvfb through `tools/headless_gpu_run.sh --display=xvfb`),
2026-10-24, map `adra-2026-09-20`. Raw logs: `storage/tmp/feat91-measure/` beside the checkouts. The laptop walk
(Intel iGPU, Mobile, 30 fps cap) is the user's later; the commands below repeat everything there. A desktop number
is a floor: the GPU is fast and the machine was shared (load average 3-6, other sessions), so times move by tens of
percent between runs (room.sides below: 1.3 s headless, 1.8 s Mobile, 3.4 s Forward+ for the same walk). Draw calls, node
and piece counts do not move; judge packages 2, 3 and 11 by those first, by times in A/B pairs second.

## What the package added

| What | Where | Shows as |
|---|---|---|
| `room.side.border` | `RoomSides.build_side`, around `RoomBorders.build_natural_boundary` | long-frame log, `FILLSTATS parts=[...]` |
| `room.side.land` | the surfaced path: `RoomBorders.build_land_border` (accents on the baked land) | same |
| `room.side.band` | `RoomBands.build_band` (setup, body when not deferred) and `RoomBands.band_done` when a room built in steps lays its bands (`RoomPlans`) | same |
| `room.side.hedge` | `RoomBorders.build_hedge_run` / `build_fence_run` | same |
| `kit.load.barrier`, `kit.mesh.barrier` | `NatureKit.mesh()` for the bank rocks and hedge plants (`BANK_ROCKS`, `HEDGE_PLANTS`); the rest stays `kit.load` / `kit.mesh` | same |
| `borders_off` row, census class `borders` | `tools/frame_cost_probe.gd`: every drawn node under a barrier side's frame (group `RoomBorders.BARRIER`) hidden for the row | `FC delta ... row=borders_off`, `FC census ... class=borders` |
| `BARRIERS` line per place | `tools/long_frames_probe.gd`: barrier sides and pieces built and shown, owner flips | stdout |

The labels are scopes, so a label's time is taken off the scope around it: `room.sides` is now the walls, doors, cliffs
and the rest of a side WITHOUT the four new labels. The old `room.sides` equals the sum of the five. The mark is a node
group (the fingerprint tool skips it): `room_fingerprint --against` a dump of the base: 0 of 3075 rooms differ.

## Commands

```
MAP=$(tools/store_paths.py map)
# walk, script time only (headless): the labels, the BARRIERS lines
tools/godot_slot.sh ./run.sh --headless --script res://tools/long_frames_probe.gd -- --map=$MAP --places=bree,fornost --label=headless
# walk with the renderer, off screen on the machine's GPU (laptop: --render-node/--vk-icd as in docs/current/performance.md, --expect=Intel)
tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile|forward_plus --display=xvfb --size=1920x1080 \
    --vk-icd=... --egl-vendor=... --expect=NVIDIA --done='^FILLSTATS' -- \
    --script res://tools/long_frames_probe.gd -- --map=$MAP --places=bree,fornost --label=NAME
# barriers on and off in one view
tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile|forward_plus --display=xvfb --size=1920x1080 ... --done='^FC done' -- \
    --script res://tools/frame_cost_probe.gd -- --map=$MAP --rooms=117089,116867 --census=10 --only=borders_off --measure=3
```
Read `FILLSTATS ... parts=[...]` (ms over the walk), `BARRIERS`, `FC census ... class=borders`, `FC room=... row=base|borders_off`
(draws, vis_draws, shadow_draws, objects, prims) and `FC delta ... row=borders_off`. Rooms 117089 (Bree) and 116867 (Fornost
road; the walk's room near the place). For the iGPU compare `base` / `borders_off` in one run (A-B-A already) and use the
laptop's `--measure=3` as is. A forward run on the laptop needs `--method=forward_plus` too if wanted.

## Walk, Bree then Fornost (113 + 116 steps, pace 8), ms summed over the walk (FILLSTATS parts)

| Label | headless (scripts only) | Mobile | Forward+ |
|---|---|---|---|
| room.build | 1721 | 2990 | 4405 |
| room.sides (rest: walls, doors, faces) | 1270 | 1767 | 3399 |
| room.side.land (surfaced accents) | 275 | 478 | 470 |
| room.side.hedge | 36 | 56 | 46 |
| room.side.band | 12 | 25 | 51 |
| room.side.border | 6 | 9 | 9 |
| barrier labels together | 329 | 568 | 576 |
| = old room.sides | 1599 | 2335 | 3975 |
| barrier share of old room.sides | 21 % | 24 % | 14 % |
| kit.load / kit.mesh (all) | 527 / 10 | 208 / 90 | 241 / 131 |
| kit.load.barrier / kit.mesh.barrier | 0 / 0 | 0 / 1 | not seen |
| room.dressing, room.props | 348, 406 | 477, 653 | 510, 1261 |

Reading: on this map's two towns the barriers are the land path (`room.side.land`: the surfaced rooms take the accents
of FEAT.67, not bands); bands and hedge runs are small here (the old-bands path and the hedge run are the fields and the
country sides: walk the road between towns to see them). Barrier kit pieces were already warm (KitWarmer reads them ahead),
so `kit.load.barrier` is about zero on this walk: package 3's gain is on a cold start, not measured here.
Frames (Mobile/Forward+ off screen, wall time is the Xvfb pacing, not a game number): median 41.7 / 42.2 ms, p99 92 / 191 ms,
worst 181 / 498 ms.

## One view, barriers hidden (`borders_off`), 1920x1080, tris are the census's, nodes the drawn nodes

| Room | Renderer | barrier nodes (instances) | tris in them | draws base | borders_off | saved | vis / shadow draws saved | GPU ms base / off |
|---|---|---|---|---|---|---|---|---|
| 117089 | Mobile | 384 (688) | 212 k | 740 | 682 | 58 | 31 / 27 | 16.2 / 17.0 (noise) |
| 117089 | Forward+ | 384 (688) | 212 k | 696 | 635 | 61 | 26 / 35 | 13.2 / 13.4 (noise) |
| 116867 | Mobile | 2655 (2656) | 526 k | 933 | 872 | 61 | 7 / 54 | 13.1 / 13.3 (noise) |
| 116867 | Forward+ | 2655 (2656) | 526 k | 833 | 758 | 75 | 16 / 59 | 11.2 / 11.8 (noise) |

The GPU does not show the barriers (RTX 3060 Ti, within the A-B-A spread of 1-2 ms); the draw calls do (about 60-75 of 700-930, a
tenth), the nodes are many (2655 at the Fornost road), and the shadow pass takes most of the draw calls. The laptop is where the GPU part is to be read. Fewer draw calls than nodes hidden: the engine already merges some equal pieces; package 2 aims at nodes.

## Per side (window of about 285 / 181 rooms at the end of each place)

| Place | sides built | shown | hidden (double build) | pieces built | shown | hidden | pieces / side | multimeshes |
|---|---|---|---|---|---|---|---|---|
| Bree (Mobile) | 274 | 145 | 129 (47 %) | 3887 | 2110 | 1777 (46 %) | 14.2 | 0 |
| Fornost (Mobile) | 169 | 105 | 64 (38 %) | 2212 | 1484 | 728 (33 %) | 13.1 | 10 |
| Bree (headless) | 234 | 127 | 107 (46 %) | 3229 | 1811 | 1418 (44 %) | 13.8 | 0 |
| Fornost (headless) | 127 | 81 | 46 (36 %) | 1752 | 1155 | 597 (34 %) | 13.8 | 6 |

"Sides" are the sides built through `build_natural_boundary` (a natural barrier), "pieces" the drawn nodes under their frames.
A hidden side is the second copy of a shared one, kept hidden by `MapWindow.update_owners()`: package 11's prize is
one third to one half of the barrier nodes (about 1200 of 3100 in the Mobile walk's two windows) and the work of building them
(the barrier labels above are paid for both copies). Not every hidden side is a double of a barrier: some are a barrier against a
wall the neighbour shows; the count is of what is built and hidden.

## Owner flips (`update_owners()`), per step of the walk

| Walk | steps | owner_updates | flips | of them barrier sides | flips / step | barrier flips / step |
|---|---|---|---|---|---|---|
| Bree (Mobile) | 113 | 2396 | 782 | 223 | 6.9 | 2.0 |
| Fornost (Mobile) | 116 | 1612 | 416 | 81 | 3.6 | 0.7 |
| Bree (Forward+) | 113 | 2410 | 820 | 264 | 7.3 | 2.3 |
| Fornost (Forward+) | 116 | 1633 | 436 | 85 | 3.8 | 0.7 |
| Bree (headless) | 113 | 2097 | 697 | 210 | 6.2 | 1.9 |
| Fornost (headless) | 116 | 1471 | 388 | 61 | 3.3 | 0.5 |

`update_owners()` runs about 14-21 times a step; about a third of the runs flip a side. A flip changes visibility of a shell
only (cheap) but makes the barrier's draw calls change in the step, so one barrier per edge (package 11) also ends the flips.
The first call for a room only sets the owner and is not counted. Bree's counts include the rooms around the start (the
window built before the walk); Fornost's are the walk's own.

## Not measured

- The laptop (Intel iGPU, Mobile, 30 fps cap): the user's later; the commands above repeat it.
- A cold start's kit loads for barrier models (the warmer had them): package 3 measures that against a cold `user://`.
- Bands and hedge runs at length (the walk is two towns): add `--route=` from a town through fields to see `room.side.band`
  and `room.side.hedge` dominate; draw calls per side only as barrier nodes in a view, not per side.
- Frame time of the walk with barriers off (no such switch for a walk; `borders_off` is a view row).
