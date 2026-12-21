---
id: "PERF.14"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.342"]
owner: "Coordinator"
---

# PERF.14 — room building off the main thread, or its geometry saved in the bake
Depends on: PERF.1 (the load test tour)
## Goal and scope

The room's plans run on worker threads already (two plan workers, fast rooms), but the nodes and meshes are still
made on the main thread when a room goes in: side_draw, room.sides, room.build and the cave details showed there on
2026-11-20 (room.dressing 12.8 s, room.build 9.5 s, side_draw 4.1 s, room.sides 3.8 s over the logged frames). Move
what can be made on workers (arrays, meshes) off the main thread, so the main thread only adds finished nodes.

And move what never moves into the bake (the user, 2026-11-21): wells, springs, pools, black altars, statues and the
like placed by the bake, the game only loading and putting them. It has to correlate with what the game adds later
(room words read in play, overlay edits, discoveries): one owner per thing, no double adding.

## Acceptance

- The tour's main-thread room work per room halves or better; the looks unchanged (pictures).
- A list of the fixed things moved into the bake, each with one owner (bake or game), and a check that nothing is placed twice.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


storage/perf/laptop-7fps-2026-11-20/NOTES.md step 4: side_draw 12.7 s, room.dressing 10.7 s, room.build 7.5 s of 127 s of long frames. Design call (bake vs workers) for a Fable adviser.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### Fable's decision after the laptop run (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, <storage>/perf/models-1206/laptop/SUMMARY.md)

The laptop's road_crack_mirkwood leg is load-bound and belongs here, not to the model set: 89 of 91 steps late, worst about 15 s; slow frames owned by room.dressing 32.5 s, draw 7.0 s, room.props 4.4 s, room.build 2.3 s (kit_ms 207, swap 0). First: split room.dressing (Prof zones, tools/tracy_capture.sh) into plan, MultiMesh fills and node creation. Goal on the laptop preset, same tour: late steps at most 5 of 91, room.dressing no longer the first owner, held_over100 under PERF.50's ratchet. Judged by late steps and owner seconds, never the leg's median or fps.

### 2026-12-07: 14a handed over (arch worker)

Branch perf/14a-filler, on top of perf/3-standins-s1 (PERF.3). The distant land filler's chunks are posed on a worker
(FillerPose.pose_chunk via the window's JobQueue) and taken on the main thread under FrameBudget map_filler.take; a chunk
built from stand-ins (PERF.3) is posed again from its kept pieces and swapped in place when its files come. Proof:
forest_filler_smoke worker_as_at_once (chunks posed on the worker equal those built at once, layer by layer; layers named by
key, not by the engine's node name). Next: room.dressing split into plan, MultiMesh fills and node creation (Fable's first
step for the load-bound Mirkwood leg).

Tours (full, forward_plus, arch; rows in docs/perf/tour-results.md): perf14b-measure (the branch before the fixes) found
PERF.3 S2's renewals rebuilding on the main thread: cover chunks planned again in one frame (7.3 s, 3.5 s, 2.2 s at Bree) and a
filler chunk posed at once (561 ms). Fixed: a cover chunk keeps its poses and is batched again under its frame clock
(CoverClutter.renew_stale), a filler chunk is posed again on the worker and swapped when taken, renewals bound to the node's id.
perf3-14a-fix against main 28bf5e34e4-b: total walk 16.4 -> 17.3 fps, p99 246 -> 159 ms, held over 100 ms 54 -> 46; Mirkwood
worst 401 -> 175 ms, p99 348 -> 159 ms, walk 11.8 -> 14.7; Bree p99 143 -> 195 ms, worst 319 -> 399 ms (rooms built again when
their models come: kit.mesh 1.5 -> 3.5 s), walk 19.7 -> 19.4.


### 2026-12-07 ~22:05: the user's choice for room dressing (arch worker)

Asked which way room dressing leaves the main thread, the user chose "Slices first, then worker (Recommended)": step 1, a room's
dressing built over several frames, each step within the frame budget (rooms may show their trees over a few frames); step 2,
the plan made on a worker from a snapshot of the room, the main thread only adding finished batches. The other options were
worker only, the placements in the bake, or waiting for the laptop's tour. A Fable design review comes before the code (this
ticket's rule): <storage>/perf/perf14c-fable/DESIGN-REVIEW.md. Branch perf/14c-dressing-worker.

Measured before (arch, laptop preset, after FIX.991/992 on main 8390545124, RAN line): room.build 12.1 s, dress.lay.settle 5.6 s,
dress.plan 5.0 s, cover_clutter 5.5 s, room.props 4.4 s, land 4.2 s, dress.lay.keep 2.0 s, dress.lay.mesh 1.6 s.

### 2026-12-07 ~23:00: Fable's slices; S1 and S2 coded (arch worker)

Fable's review (<storage>/perf/perf14c-fable/FABLE-ANSWER.md) set the order S1 batched settle, S2 repair the tail after the
jobs, S3 the dressing's static room state into a DressSite, S4 build_details split in place, S5 a DressJob sliced on the main
thread like SkirtJob, S6 measure, then a worker only for a pure settle kernel. Each slice lands alone, checked by
tools/room_fingerprint.gd --out on main and --against on the branch (no room differs).

- S1 (perf/14c-dressing-worker): settle_on_ground reads the ground of every piece's centre and footprint in one call
  (Placement.land_heights / view_heights / each_point). land_hang_measure_smoke check_batched: batch equals point by point.
- S2: RoomPlans.build() owns begin, body, end and tail for MapWindow.make_room and the fingerprint tool; the compensations
  for jobs laid after the tail are deleted (order-3 mark_rock/IceCoat.again, SkirtJob.lay's, IceCoat.again); a pending room
  of a cached frame shown again, or handed to doors by hidden_view(), is finished first; finish_ready() lays a further room
  only where the recent lay cost (lay_usec) is left of the frame.
- Checked 2026-12-08 on arch: tools/room_fingerprint.gd on main 2175cf4e88 against the branch, 0 of 3490 rooms differ built at
  once and 0 of 3490 built in steps (--steps: 915 rooms to the worker, 1005 laid from its plan); quick_gate with reach_preload_smoke,
  land_hang_measure_smoke, ice_coat_smoke, terrain_smoke, ground_canopy_smoke, architecture_smoke passed. Not measured: a tour's
  dress.lay.settle and long-frame count against main.
- S3 for a fresh worker: TerrainDressing._dressing_room (read by dressing_roads/dressing_area), DialRanks.COUNTED and
  BORDER_OPEN on the room's meta, SideDressing._edge/_wood (read by keeps, in_gap, band, lining, closed_sides, spilled,
  edge_band, spill; called from terrain_dressing, forest_stand, canopy_wood, dial_ranks, side_dressing_wood_smoke) become
  one DressSite made in build_details and passed down. Fingerprints equal; a tree-wide check forbids room state in the
  dressing files' static vars (ratchet 0).

### 2026-12-08: S1 + S2 handed over; S3-S6 handed back (arch worker winds down)

S1 and S2 go to landing on perf/14c-dressing-worker. S3-S6 are unowned from now (the user: the arch worker takes no new tickets).

### 2026-12-07: confirmed causes and measurement limits

[Rendering proof](../../../perf/rendering-proof-2026-12-07.md): FIX.991 records a repeated synchronous GPU readback in
`Palette.crowned()` / `surface_box()`, before the material cache and outside readback accounting. FIX.992 records named
construction work escaping the ordinary streaming budget. Controlled probes of main 151fe3ff5b reproduce both defects.
No runtime fix is included in that study.

The tour's owner seconds above assign the whole slow frame to its largest owner; they are not exclusive scope totals.
`late_steps` is a failure to become quiet before the next step, not input-event latency. Use actual scopes and held tails
alongside the route results; a timed-out settling interval does not establish a steady view. The whole-tour gain from
removing the newly identified readback is still unmeasured.

## Refresh 2026-12-22

Its first two slices landed. FEAT.664 (the world prepared at start, 93254969d9) now makes floors, dressing and shells in Loading, which was the aim of S3 to S6. Next: compare S3 to S6 with FEAT.664 after the next laptop measurement, then close or name what is left. "Nothing yet" and "unowned" above are old.
