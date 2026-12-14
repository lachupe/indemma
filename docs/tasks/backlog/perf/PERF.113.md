---
id: "PERF.113"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-14 (Europe/Berlin)
Commit: docs/bree-detail-delay
Implemented: measurement only. Probes and logs in `<storage>/perf/bree-detail-1214/`, tiletime.gd, tilerepeat.gd,
tilerecords.gd, tileroute.gd and the corresponding side-tile*.log files.
Validation: same TileStore code as main. Reader timings and two instrumented headless Bree arrivals.
Next action: isolate the room records in the existing reader and measure repeat arrivals.
Blockers / unverified: walking frequency, laptop cost and native benefit remain unmeasured.
