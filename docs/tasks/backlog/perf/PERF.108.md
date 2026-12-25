---
id: "PERF.108"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# PERF.108 — Ground and side layouts of a room baked: the game reads the ground and side facts instead of working them out per room
## Goal and scope

After props, a room's ground piece (MapTerrain.build, about 12 ms a room on the Halls) and its side facts (about 11 ms) are the largest run-time costs; both follow only from the map, the layout and the edits. Bake them as pieces of the store (per room, per edit) so the game reads them. Part of the room tiles' scope (PERF.36): agree the split with its owner before starting; never keep the run-time path beside the baked one.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: `side_pieces.layout` in `bake/side_pieces/side_frames.py:side_index`. Live exclusions stay with `side_pieces.drawn_edges` in `SidePieces.of`.

## Acceptance

- Ground and side-facts time per room on the Halls down to reading the baked pieces.
- The same ground and sides drawn (a picture pair of the Halls and one outdoor place).

## Validation

Halls loop; the bake step's own tests; quick_gate; NEEDS BAKE.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

ADR 0360 changes the order. The performance session and Bake reshaping agreed on 2026-12-14 to isolate this
export and the matching reader until the one-room comparison is clean. No change to per-way keys, item choices,
ground or tree producers, or the running package.

The old reader walked every piece twice to classify edges and index rooms. It also kept every kit piece and
storey for wall heights. The export now reduces the quantized records to flags, tile membership, wall profiles
and shared mounting spans. The tallest module at each distinct base is sufficient because the live floor decides
which bases count. Test the change with the same piece bytes in both readers.

Measured on the test machine with a scratch copy of the world file, five headless reads per revision, no GPU tour.
The median fell from 292 to 150 ms for 713,270 records (126 ms in an earlier run). Record, edge flag and ordered room index hashes matched.
So did heights at nine floors and the rendered mounting span values for all 20,642 wall edges. The compressed file grew from 9,754,672 to 9,898,109
bytes. These are startup measurements, independent of placement and time until the last lamp appears.
Reproduction material in `<storage>/perf/bree-detail-1214/` (index.py, index-check.gd, side-checked.log, spans.gd).
The first gate caught a flag shadowing the kit letter. The corrected export preserves all four kitless cases and rounds a plain opening like the original Vector2. The stored world lacks the new field. To exercise the new reader, the isolated test folder references the same files with only the index added to the existing side file, with the original payload intact. The side draw smoke reports a mesh readback from its front_share check on both revisions.

## Handoff / resume

Updated: 2026-12-14 (Europe/Berlin)
Commit: perf/36-static-props
Implemented: first slice of PERF.108, exported side index and wall art stretches. Mandatory field, ship both sides together.
Validation: 54 side frame tests and scratch file checks for drawing, earth banks and one drawer per side passed.
Next action: after the one-room comparison, package the export and reader together. Verify the Halls and Bree.
Then move static prop placement (PERF.36) and profile the remaining ground and side work.
Blockers / unverified: NEEDS BAKE. No pictures, laptop timing or post-bake Halls timing yet. Keep this ticket open.

## Current work 2026-12-15

The side index in `a9b5ef3028` and PERF.36 approach plans in `d28cc872c5` are on main. Performance retains both prototype holds in PERF.36. Verify the paired reader and export with matching world and native library, then check Halls and Bree and profile remaining ground and side work.

## Refresh 2026-12-22

On main: a9b5ef3028, d8766b6bec and d28cc872c5, with several release bakes since, so "NEEDS BAKE" is over. Next: one check of the Halls and Bree for the landed part. What is still made per room at run time belongs to FEAT.664 (the world prepared at start).

## Note 2026-12-25

Performance, 02:06: the user approved baking the walls' facts: 'Yes, align with bake session. It like had a plan for this. You part would be more to check if we really load the information in efficient way.' Split: the Bake session writes the facts, Performance the reading side. The case: ShellFacts.of (src/runtime/rooms/shell_facts.gd) runs for all rooms at every start; about 100 of 181 s of 'Filling the rooms' tiles' on the user's laptop, a phase inferred from the frame log, to be measured first. Starting point for the design, unchecked: one table of the different finished side records (9,141 among 119,948, PERF.167) and an index by room and side. Unfound ways are written as plain wall and never named. Live in the game: found ways, a neighbour's catalogue.drawn, building_drawn, listed openings. No second path that works everything out beside the baked one. House kit advises starting from bake/side_pieces/side_compose.py, on its package branch or after its bake. NEEDS BAKE.

## Measured and proposed form, 2026-12-25 (Performance)

ShellFacts.of over the whole map, 29,987 drawn rooms, headless: 28 s on one thread, 12-24 s in frames on a pool of 14 (rented machine, busy: rough). The laptop's 100 s stays inferred. The cost is 1.77 million lookups, not reading the rows (each decoded about once, 4 of 27 s). Proposed form: what the game holds afterwards, WallColumns (src/runtime/rooms/wall_columns.gd): sorted ids, side_at, toward and deck_ways (4 a room), floor_at, own_at, and three lists of different records: 9,659 sides, 944 floors, 137 owns. As one var with zstd: 17.4 MB raw, 782 KB packed, read back in 112 ms. The reader fills WallColumns from the file and remakes only rooms with found ways or listed openings. To settle in the design: ADR 0464 rule 7 (never decode a table) by the letter, columns packed and only the three lists decoded, or an exception. The counts are from the test's map state, not from all unfound. Notes: storage/perf/bree-1225/wall-facts-reads.md; probe branch probe/baked-reads-1225, never lands.

## Measured and proposed form, 2026-12-25 (Performance)

Correction 02:51: 3 to 14 workers make no measurable difference to ShellFacts.of (17-21 s on average, runs differ by up to 12 s), so there is no quick fix on the game's side. PERF.218 logs the laptop's true time for this phase from its next start.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
