---
id: "PERF.111"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.111 — Visible props stay on stand-ins after their models arrive, including the street lamps in Bree

## Goal and scope

The user, 2026-12-14

> Review the actual rendering pipeline.
> There were a few proposals, but my main issue is that right now the details load VERY long.
> Over minutes on the laptop.
>
> For example the lamps in Bree got replaced like a few minutes after i was in the city

Measure from entering a room to the first frame with its real props. Include walking into a busy town and standing
still there. Keep the player’s room first through replacement, then nearby rooms. Apply the rule to all visible props.

Owners are `kit.read_order` (KitWarmer.poll), `room.readiness` (RoomLadder.rung_of) and `frame.stream_slice`
(FrameBudget.stream_slice). Follow ADRs 0313 (replace only affected pieces), 0317 (current room first), 0325
(arrival reads and still budget) and 0329 (house and entrance priority). Coordinate with PERF.36 (baked prop rows,
including PERF.89) and PERF.95 (arrival). This is also a walking problem, outside PERF.109 (first screen).

## Evidence from the rendering review

Read main at 8074c74f54. The queue, loader and renewal code below also matches v0.2.2. In the following paths,
line numbers refer to that main revision under `src/runtime/`.

1. A real mesh in the cache can leave a stand-in in the scene. `rooms/map_props.gd:870-892` assigns the mesh
   to a node. `render/model_meshes.gd:171-188` replaces the cached mesh. The node still holds the old one.
   `world/room_ladder.gd:325-336` sets PROPS after three pieces regardless of stand-ins. The scheduler treats
   that room as whole and can move on to houses and farther rooms.
2. Renewal waits behind the work it should outrank. `world/map_window.gd:524-586` builds distant land and rooms
   and handles roofs before scanning for replacements. `core/frame_budget.gd:294-301` gives the scan only the
   remainder, which can be zero every frame. `world/stand_in_renew.gd:19-28` first scans the whole view, then
   `render/kit_load.gd:307-320` waits for every missing path in it. `world/map_window.gd:1491-1503` marks the
   entire room stale and appends it to pending. Even the current room can go behind distant work.
3. Preloading loses outstanding requests. `world/kit_warmer.gd:72-117` restores the old queue on arrival but
   drops it on scan, including when the deadline has elapsed. Cached room lists are skipped. The sweep or a
   later on-demand request can rescue a file. Walking skips the arrival pass (`world/map_window.gd:364-372`).
   The warmer limits itself to six reads, while direct misses in `render/kit_load.gd:79-97` can start more.
4. The Built line (`world/map_window.gd:1197-1207`) checks shells, pending rooms and waking. It can fire with
   props and renewals still waiting. Even room_dressed can report a placeholder. Time both stages separately.

## Reproduction

Evidence in `<storage>/perf/bree-detail-1214/`. The diagnostic checkout d6cc41207c shares the queue, loader,
mesh cache and renewal code with main. The later lamp glow attachment is absent there. No live session.

- Headless controlled probe (`queue.gd`, `queue.log`, play loader). Place a rustic lamp before its file arrives.
  After settling the loader the cached mesh was real, the node was still a stand-in and the ladder considered the
  current room whole. An expired renewal deadline left it waiting. With time available the rebuild order became
  near, far, here. Separately, nine distinct files in one cached room list started six reads. A scan of that same
  room dropped the other three. With all slots free, the total requested was still six.
- Off-screen world scene, Laptop preset, 30 fps cap, Forward+, 1280 by 720, starting on Old East Road (117089).
  Times below start at building_place for Bree, excluding startup. The probe checked the lamp holder at
  room_dressed for stand-in mesh metadata. It measured scene attachment, not the presentation of a GPU frame.
  All runs used the test machine. This checkout reported stale room tiles and produced rooms at runtime.
  The first run had other jobs active, cold graphics caches and a missing stand-in record for a horse. Treat
  these as examples of ordering, not a release benchmark or a measurement on the user's laptop.

| Event | First run, road/godot.log | Repeat, repeat/godot.log |
|---|---:|---:|
| Current room first dressed | 5.647 s, stand-in | 2.174 s, real |
| Both lamp files observed available | 12.989 s | 1.522 s |
| Built Bree, 106 rooms | 20.173 s | 7.715 s |
| Props waiting at Built | 26 | 24 |
| First real lamp on 117089 | 21.352 s | 2.174 s |
| Dressing events for 106 distinct rooms by probe end | 189 | 150 |

The first run included 8.363 s from observing the file in memory to seeing the real lamp attached.
The repeat had the file in time for initial placement. It still had 133 room, roof or space nodes awaiting
inspection at Built, as did the first run. That count is not a count of missing models.

A third run isolated the effect of missing first placement (`held/godot.log`, `bree.gd`). A reader reported
the single lantern post as still loading until the first room_dressed for the current room, then delegated
to the normal reader. The room had no other missing model. It received a stand-in at 2.668 s, the file was
taken at 2.732 s and the real mesh was in NatureMeshes at 2.755 s. Built fired at 9.600 s with 26 prop jobs
waiting. The current lamp became real on dressing event 107 at 10.328 s, **7.573 s after mesh readiness**.
That delay is downstream of loading. The dropped prefetch requests are independently reproducible, but their
contribution to the user's run is unknown. The repeat and delayed runs completed their traces before the runner ended hung exits.

## Acceptance and validation

- Extend kit_warmer_smoke across repeated scans with fewer free slots than requested files. Preserve still-needed
  work even when a scan expires, cancel obsolete demand and retain the accepted house and room priorities.
- Extend kit_load_smoke and room_ladder_smoke with a delayed reader. A lamp arriving just after its first placement
  must update in place before unrelated distant work drains, even with another model in that room delayed.
  No shell rebuild for a prop. Cover views that have moved or been retired and verify final materials, bounds
  and attached light placement. Avoid an unlimited swap pass or a synchronous load.
- Log request, resource ready, mesh ready and first real detail on screen for the current room and near ring.
  Compare cold and warm starts and a walk through the west gate to Old East Road. Report oldest visible
  stand-in age, repeated room builds and held frame time. Timing is diagnostic. Test order and progress.
- Run the quick gate for the implementation and compare the off-screen runs with matching baked data.
  Confirm the actual laptop delay separately.

## Handoff / resume

Updated 2026-12-14 CET. Runtime branch `perf/111-visible-props` (initial probe at 08a2c637c8). Direct mesh props now
redress their own holder through the existing ladder. Cached prefetch lists retain outstanding reads.
No changes to bake inputs. The kit warmer, delayed lamp, room priority and frame budget tests passed.
A headless probe (audit.log) saw a stand-in at 1691 ms, the real mesh at 1726 ms and the original holder
updated at 1779 ms, with 105 rooms still pending. This tests ordering. The earlier GPU run differs in
renderer and build, so the times cannot establish a speedup. Two general renewal entries remained at
probe end despite no pending model reads. A separate run during other tests (remaining.log) saw all
12 lamp posts on real meshes while non-prop doors and bushes still used stand-ins. It ended before
the whole city had finished. Identify the last two renewal entries in a settled run. The matched
off-screen walk and actual laptop check remain open. See PERF.112 for fairness across the rest of the frame.

## Current work 2026-12-15

The visible prop and prefetch changes merged in `18b664e568`. Identify the two outstanding renewals on a settled run and compare the matched GPU walk and laptop delay.
