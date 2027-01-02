---
id: "PERF.270"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Identify which preparation stage overlaps the observed disk wait without changing readiness."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "frame_budget_smoke and room_tiles_smoke with balanced and disabled scopes"
deep_check: "Compare laptop startup first room fill with swap, disk reads, frame duration and stage timing"
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/269-worker-timing"
worktree: "mume3d-worker269-1227"
stage_note: "Trace disk reads and blocked time in the first room fill separately from group priority."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-worker269-1227", "branch": "perf/269-worker-timing", "started": "2026-12-27T15:15:11Z"}
---

# PERF.270 — Explain disk waits during the first room fill and split setup from worker dispatch
## Goal and scope

The user asked on 27 Dec “Possibly also study again the room sides preparation step during loading. It take like a few minutes”
The long stage on the laptop is Room floors. Trace the first fill, keeping all models and rooms ready before Play under ADR 0469. Keep scheduling with PERF.228 and admission timing with PERF.269.

## Acceptance

- Identify first access to the room store, grouping, dispatch, shell and piece setup and wall facts scheduling separately. Record elapsed, thread time and disk reads when available.
- Preserve the frame budget, ordering and non-diagnostic path. Keep time blocked distinct from disk bytes. Do not assign paging from an elapsed timer.

## Validation

Run frame_budget_smoke and room_tiles_smoke. Compare INDEMMA_FRAME_DETAIL=1 on the laptop with the historical stall, including swap and first frame through settlement.

## Decisions and evidence

Arch storage/topics/crowd-native-1227/prod/sideload.md. At least 24.871 s of disk wait overlapped the 38.272 s first room fill on 27 Dec. On 26 Dec, Room floors was the last stage for 158.598 s. Compare props and dressing after identifying the initial wait.

## Handoff / resume

Performance neighbours owns the first fill breakdown. Performance owns group priority and laptop scheduling.

## 216 s timing audit, 27 Dec

In the Dec 26 12:18 Mobile run, 1,084 making slices span 200.732 s, with 55.451 s inside measured callbacks. The surviving frame history in the sole-stage tail shows 782 frames in 143.137 s. Instrument first/last and ready/collected times of face and facts batches and separate props scanning from creation on the new implementation. The Dec 27 disk stall is a different run. See storage/topics/crowd-native-1227/prod/floor-breakdown.md and disk-review.md.

## Rock face bake approved 27 December

User requested “Go on with prebaking the rock faces as well, align with the bake session. What else can we move from startup to bake?” Continue the existing investigation on a separate post-release branch. No change to release or held BAKE.207.

## Startup polling, 28 December

At f06e58b422 LoadingPanel.gone only needs a live error flag while the Ready message lingers. Use a locked status read instead of copying all 17 stage dictionaries. WindowRoofs.lids_missing can stop at the first missing roof without constructing the full eligible map. Preserve dirty and local-space semantics. See storage/topics/crowd-native-1227/prod/alpha-polling.md. These observations do not explain the earlier long waits.

## Alpha follow-up

User approved the loading linger optimization in parallel on perf/alpha-270-1228. Keep timings open and existing measurements separate. No tests or bakes on Arch.

## Alpha handoff, 28 December

Sent perf/alpha-post-nb4-1228 @ d28f36fa37 for landing after nb4, board 889a625c45df. Independent static review LAND. Rented 12 Python modules passed, 15/18 Godot passed including props_smoke (70506), startup_monitor_smoke (2800) and wave5_ux_smoke (60). Three extra failures in hut_frontage, murals and feature_dressing have byte-identical diagnostics on unmodified 4f55149a15. See storage/topics/crowd-native-1227/prod/alpha-runtime-1228.md. Timings remain open.

## Note 2026-12-28

Laptop 2026-12-28: warm first fill 5.2 s is main-thread work (side_draw.fill 2.3, room_tiles 1.5, place_cover 0.5 s), 0.18 s blocked, 34 MB read. The disk wait shows on cold starts only: 5.3 and 8.5 s of a 13.7 and 15.1 s frame. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-31

Performance tickets takes the next look at Room floors (the owner's last note is of 28 Dec, its branches are gone). Laptop, five starts on 29 Dec: the stage took 73 to 99 s, of it 24 to 37 s on the main thread (facts 9, pieces 5 to 13, props 7 to 12, looks 1.5 to 4 s). The walls' facts end last but for some seconds (63 to 82 s): about 234 batches of 128 rooms, one computing while the last is stored, each picked up at the next frame at the earliest. Being measured: how much of that is computing and how much is waiting (branch probe/start-facts-1231, not for landing).

## Note 2026-12-31

Fix on perf/270-wall-facts-1231: a start's wall facts take four threads and shares of 128 rooms (GDScript on shared objects gets slower with more threads). Full-map headless starts on the rented machine: Room floors 80-81 s to 59-65 s, settled 97-100 s to 77-83 s, facts 49-50 s to 24-33 s, main-thread keep 4-6 s to under 0.5 s, record counts equal. Seen beside it, not fixed: place_cover reads 3,368 rooms on the main thread in the first-view frame only to ask for water (0.5-0.7 s, more on a loaded machine).

## Note 2026-12-31

Handed over 2026-12-31: perf/270-wall-facts-1231 @ 0e863b0035. Follows: perf/270-first-view-1231, the first view's long frame (headless 3.5 s to about 1 s): WayObject.prepare queued 81,171 faces though only 1,398 of 41,229 rows make a mesh; SideDraw.region_leans worked 21 regions' colours out once a room; PlaceCover asked every room of the map for water. Both starts with both fixes settled in 73-78 s (97-100 s before). Left on the laptop: prop shapes 5-10 s on the main thread (0.34 s headless, so textures or graphics work), and the facts wait about 10 s for the first rooms on purpose (PERF.222); look at both again with a new laptop log.

## Note 2026-12-31

Handed over 2026-12-31: perf/270-first-view-1231 @ 26c5db4d53 (contains perf/270-wall-facts-1231), gate 21 of 21. Owed after landing: a laptop log of one start (Room floors, first view's frame, prop shapes).

## Note 2027-01-02 (startup prep landed)

Landed on main (52a67ade7f / 3ea7e1d927, branch perf/270-startup-prep-0102 @ c1f2222009, runtime only, no bake): (1) preloaded TreeFoliage.files() in StartupWatch.played_files() to eliminate the 5 late leaf-crown .res reads (MODELS_LATE); (2) renamed the tiles stage display label from 'Room floors' to 'Preparing world' with live RoomFill.phase_label() sub-stages in StartupWatch and LoadingPanel; (3) added GpuReadback.source_arrays/add_held_owned/surface_triangles and offloaded PropPrefabs.merged_arrays() and FloorClear.tops() triangle scans onto parallel worker fan-outs in PropsAhead (plus laid_mound tops). Handover for Fable session: storage/topics/startup-prep-0102/HANDOVER.md. Owed after bake0102 (BAKE.207) lands: one fresh edit-machine startup.jsonl measurement to verify total wall and main-thread reduction and decide if pieces (5-13 s) or looks (1.5-4 s) need follow-up tickets.
