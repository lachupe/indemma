---
id: "BAKE.111"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.114"]
owner: "unassigned"
---

# BAKE.111 — Room tile input, packing and export queues before and after an edit
## Goal and scope

The user, 2026-12-15

> Make sure to built this parts properly from ground up - pre-edit runnable, change detection built in natively, queues left and right. Please, align with baje reshaper session

Extend the BAKE.109 change queue to room tiles (ADRs 0256 and 0362). Keep it independent of the adapter for
the native mesh decoder and of the prop placement math. No release binary format change.

Fact and owner: room.static_geometry (RoomSink) and tiles.store (TileStore). The producer owns
room family inputs and payloads, the packer owns tile membership and the exporter alone writes the file.

## Acceptance

- A pre-edit pass records dependencies. A warm pass without relevant changes schedules no Godot shard,
  enumerates no room families or tiles and does no packing.
- A room look change reaches its previous readers. Keep other rooms intact on a partial sweep.
  Nonlocal inputs with incomplete coverage must invalidate explicitly.
- Moving a room reaches its previous and new tiles. Dropping the final member removes the tile.
  A header-only edit skips geometry. A stamp-only change does not wake the exporter.
- On interruption, pending changes survive. The next complete pass agrees with a clean build.
  Explicit recalculation bypasses reuse.

## Validation

Use `python3 -m unittest tests.test_room_tiles tests.test_room_tiles_stamps` plus quick_gate.
The fixture substitutes just the Godot child for the edit replay. It uses a real piece store, Variant
handover, queue cursors, reverse index, packing and binary output. Compare the real pre-edit and edited
step folders after integration with Bake reshaping's runner and recipe in the same store. Run through
8te before the edit, after the edit, after undo and again unchanged without forcing the starting step.

## Decisions and evidence

Bake reshaping owns the runner, recipe, store and shared index. This branch uses its changed-key cursor
and reverse index for 8t and 8tp. A look-only edit to room_fact is local while the rest of that record
and every global input still match. An instrumented overlay records look reads even if the answer is empty.
A selected shard still opens the baked world. Map membership, topology, non-look room fields, world,
layout, overlay and ways files stay global until their upstream changes have exact dependency coverage.
The partial producer publishes rows, removals, index and cursor in one transaction. A global pass
retains completed chunks with the cursor invalid until success.

The packer looks up only members of affected tiles on edits. It keeps display metadata beside the
room's tile index. The exporter consumes just tile bytes, room headers and file headers. A changed
binary is still written as a whole. A missing or corrupt file must regenerate.

### Bree check, 2026-12-15

The test host read three Bree rooms, including Old East Road, with the prop producer at d28cc872c5.
A look override pinned a lamp in one room. The queue replay used the actual emitted room records with
fixture change events and fresh scratch stores. The edit selected one room and repacked one of two tiles.
Its 2,395-byte file equalled a clean edited export. Undo restored the original 2,378 bytes. Repeating the
unchanged pass selected zero rooms and packed zero tiles, with no export. This checks the handover between
the producer, packer and exporter. Ingest and the Godot child process need the integrated release replay.
See `<storage>/perf/room-decode-1215/queue-checks.md`.

## Handoff / resume

Updated: 2026-12-15 (Europe/Berlin)
Commit: perf/114-room-queue
Implemented: room tile queue path, isolated from the recipe and runner changes.
Validation: fixture before and after a look edit, reverse readers, forced run, move, undo, removal,
interrupted production and packing, clean byte comparison and file recovery.
Next action: measure touched rooms and tiles in the integrated one-edit replay.
Blockers / unverified: production replay and remaining global inputs.

## Current work 2026-12-15

The queue work through `4aeb7cb205` and `0c4585e5f2` is on main. Check the integrated production replay through 8te, including edit, undo and unchanged results, and account for global inputs.

## Refresh 2026-12-22

From the release bakes of 2026-12-20 and 2026-12-21: with nothing changed step 8t took 1 s and packed 0 tiles (win1300-1220). In the 19:47 bake (<storage>/bake-logs/20261221-194752-world) 8t made all 70,847 families again in 255 s and packing then changed 0 of them: FIX.1404 (room tiles made again for nothing) holds that cause. Left: an edit and its undo.
