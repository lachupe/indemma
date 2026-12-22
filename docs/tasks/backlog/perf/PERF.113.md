---
id: "PERF.113"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# PERF.113 — Decode each room tile section once and measure native unpacking on the existing workers

## Goal and scope

The user, 2026-12-14

> Any of the actual rendering machinery, which will not eventually migrate to bake, worth rewriting to C++?
>
> For example the actual caching, loading?
> Threading assistance through C++?

Remove repeated mesh decoding as room tiles carry more of the static room. Measure the decoding left after
that before choosing a native implementation. Follow PERF.36 (baked placements) and coordinate with Bake
reshaping. The current file needs no format change for the first experiment.

Fact and owner: `tiles.store`, `src/shared/map/tile_store.gd:decode_tile` with its packer mirror.
`room.static_geometry` stays with RoomSink. The client must still check the overlay, dial and knowledge.

## Decisions and evidence

On main 8074c74f54's tile code, RoomTiles.sink_of asks for geometry on the ground build, including the tile's
room records and mesh batches. DressingJob.compute asks for geometry and placements under a separate cache
key. RoomTiles.dressing_of uses the room records and placement groups, ignoring those decoded mesh batches.
TileStore.kept_tile locks the cache for lookup and insertion, with the decode between them. Concurrent misses
can do the same work. The probe confirmed two entries per tile when both access paths ran. It does not show
how often they both miss on a walk.

Test machine, headless, current stored room_tiles.bin, concurrent background jobs. Median of 31 repetitions,
warm filesystem, forced decode, milliseconds. Cache hits averaged over 100 lookups within each repetition.

| Room | Read and decompress | Geometry | Placements | Geometry and placements | Cache hit |
|---|---:|---:|---:|---:|---:|
| Old East Road in Bree, 117089 | 0.181 | 15.950 | 1.217 | 17.227 | 0.00176 |
| Halls, 85 | 0.018 | 0.908 | 0.087 | 0.993 | 0.00186 |

Separate run, same contents, 31 repetitions. Bree tile 1020 had 66 records and 66 mesh batches.
TileStore.geometry stopped after the records took 0.166 ms median, including the batches took 16.031 ms.
For the Halls the same split was 0.033 and 0.840 ms. Across 3,050 distinct tiles once each, p95 was
3.02 ms for geometry and 20.60 ms for the combined miss including read and cache insertion. Different room
families use different requests. This is a cost distribution across files' contents, independent of how often
a walk loads them. It is not a frame-time estimate.

## Actual Bree arrival

An external TileStore subclass logged misses through the unchanged tile_at on the world scene. Laptop preset,
headless, 30 fps cap, local 117089, 106 rooms, the isolated side index from PERF.108, concurrent tests.
All four tiles that missed for dressing also missed for ground. In both runs the ground request was on the
main thread, the later geometry plus placements request on a worker. For the player's tile the two misses
were 33.0 and 41.8 ms with default headless reads. The times overlap other jobs and must not be added as
blocked time. That run completed with no engine errors. With threaded resource reads forced on, the same
four duplicates appeared but the dummy renderer logged an invalid RID during roof creation. See PERF.36
slice 1 for the known headless renderer risk. Do not use that run as a performance comparison.

Dressing only needs the record prefix of geometry plus the placement groups. Make this a separate request to
the same decoder so a worker does not need to wait for the ground mesh or construct it again.

## Acceptance

- Give dressing access to the records and placements without constructing any mesh arrays. Preserve section
  bounds checks and errors. Share immutable decoded sections across overlapping requests. Count decodes, hits,
  concurrent misses, evicted bytes and peak memory during arrival and travel. Validate either request order.
- Use Godot workers for the numeric part. Measure queue delays separately from time in RoomPlans.compute_job
  under its lane lock. Never block the main thread waiting for an independently requested section.
- If the remaining cost justifies it, benchmark one native call per batch or tile for delta planes, positions,
  normals, colours, UVs and indices. Compare arrays with the existing decoder including malformed input.
  Scene attachment stays on the main thread. Keep one production decoder and the existing file owner.
- Compare time to the first real nearby lamp, last visible detail and blocked frame p95 and p99 on the same
  Halls and Bree routes. Keep this separate from PERF.111 (swap priority) and PERF.112 (budget fairness).

## Validation

Run tile_store_smoke, room_tiles_smoke, room_tiles_map_smoke and dressing_rows_smoke, the packer parity tests
and quick_gate. Compare timed cold and warm routes on the test machine then the laptop.

## Native trial (2026-12-15, ADR 0361)

RoomTiles requests the record prefix plus placements for dressing, skipping every mesh. Ground can
pass the Fast rooms callable to TileStore. The numeric mirror in native/band_body/src/tile_arrays.cpp
reads a validated batch. Disabled or missing native support keeps the script decoder. No wire change.
The requests still have separate cache entries and can decompress the same tile and read the header
twice. This trial leaves scheduling, scene attachment and concurrent misses alone.

The test machine compared 3,051 stored tiles and 11,288 batches byte for byte, zero differences.
31 paired decodes per case, warm file, medians in milliseconds, independent of earlier runs.

| Room | Geometry script | Geometry native | Dressing before | Dressing records and placements |
|---|---:|---:|---:|---:|
| Bree 117089 | 9.282 | 0.404 | 9.863 | 0.669 |
| Halls 85 | 0.517 | 0.064 | 0.557 | 0.068 |

One off-screen Bree pair, load to settled 21.05 s before, 20.75 s after. This is inconclusive.

## Handoff / resume

Updated: 2026-12-15 (Europe/Berlin)
Commit: perf/113-tile-decode
Implemented: record-only reads and the optional numeric mirror. Probes in `<storage>/perf/room-decode-1215/`.
Validation: tile_store, room_tiles and dressing_rows smokes, parity.gd and the off-screen pair.
Next action: measure nearby detail and blocked frames on repeated routes after bake integration.
Blockers / unverified: laptop, walking, concurrent misses and end-to-end benefit.

## Coordinator architecture check (2026-12-15)

Checked the Owner handover against ADR 0212 on the runtime integration tree. The existing
`tiles.store` owner remains `TileStore.decode_tile`; it validates sections and selects the
numeric decoder. `tile_arrays.cpp` is a declared mirror of that owner, with valid, malformed
and truncated batches compared by `tile_store_smoke`. The native call neither selects records
nor writes bake output. The records-only dressing path reads the same record prefix and
placements without constructing mesh arrays. Optional native support follows ADR 0361;
it does not introduce an older-world fallback. The branch reports 3,051 stored tiles and
11,288 batches compared byte for byte with zero differences. No new ownership blocker found.

The combined runtime landing also carries PERF.111 and the companion PERF.111/112 records
through the handed-over docs commit. Producer branches and room-queue integration stay
separate. Laptop arrival validation waits for their matching world and native library.

## Current work 2026-12-15

The tile reader trial merged in `10e6e53323`. Compare repeated arrivals and the laptop route with the matching world and native library before judging the trial.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
