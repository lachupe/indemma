---
id: "PERF.84"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.84 — MapLayout reads rooms and spaces by key, lazily
## Goal and scope

The baked layout's row file (FEAT.586 slice 1b, `bake/layout_rows.py`) reads the ground records lazily, one room at a time
(`GroundHeight._record(id)`), but every other field of the layout is still decoded whole at load into MapLayout's own objects
(`BakedLayout.fill()`), because the game reads those tables directly at hundreds of call sites (`layout.frames.frame_of[id]`,
`layout.places.local`, `layout.rects.centres` ...). The coordinator, 2026-12-10: "No rooms or spaces tables now: write a ticket,
MapLayout reads rooms and spaces by key, lazily, with your field counts."

Wanted: MapLayout's per-room and per-space tables are read by key from `rooms` and `spaces` tables of the row file (the store already
holds them so: kinds `baked_room` and `baked_space`, `bake/baked_layout.py` PATHS), behind MapLayout's accessors, never as a whole
Dictionary; what every caller needs of every room at load is a column in the file's head.

Measured on the shipped layout (30,035 rooms, 1,419 spaces), in Variants of today's tagged form:

| part | Variants | in the row file of slice 1b |
|---|---|---|
| `grounds` | 11,870,793 | table `grounds`, lazy: 51.4 MB of rows, 1.7 KB a room, the largest 3.6 KB |
| `frames` (spaces 5.4 MB, incoming 29,999 rooms, frame_of 9,440, cells, chain) | 886,914 | eager |
| `story` (HeightStory.data: heights.json's content again; rooms 20,976) | 617,591 | eager |
| `doors` (portals 1,419 spaces, portals_from 1,850 rooms) | 282,760 | eager |
| `places` (hand 3,967, local 10,258, moved 3,243, stacked 2,458 rooms) | 271,030 | eager |
| `_world_cells` (20,622 cells) | 206,702 | three packed columns in the head, rebuilt as a Dictionary at load |
| `forest`, `derived`, `space_grounds`, `buildings`, `claimed`, `land` and the rest | about 600,000 | eager |

The eager part is 3.6 MB of `fields` rows plus 24.5 MB of `objects` rows (raw, before the file's compression); the tables the store
splits by room hold 10.4 MB (30,044 room pieces over 36 tables) and by space 9.3 MB (1,652 pieces over 19 tables).

Owned paths: `src/shared/map/map_layout.gd` and the layout's own classes (`layout_frames.gd`, `room_places.gd`, `room_rects.gd`,
`space_doors.gd`, `land_state.gd`, `room_lifts.gd`, `space_claims.gd`), `src/shared/map/baked_layout.gd`, `bake/layout_rows.py`.

Fact and owner: layout.placement (`tools/found_gd/steps/found_tool.gd:hand_layout`); this ticket changes how it is read, not who decides it.

## Acceptance

- No per-room or per-space table of the layout is a whole Dictionary in the game after load; each is read by key through WorldRows.
- The layout load stage (INDEMMA_MEM_LEDGER=1, `load.layout`) is measured before and after and written here.
- The drawn world is unchanged (the map tests).

## Validation

The map tier, and one measured start. Timings warn, never fail.

## Decisions and evidence

- The user, 2026-12-10, on the coordinator's proposal "Proposal: one memory track, PERF.81 + PERF.84 + PERF.2 together, on one Opus
  worker, about 1–1.5 days. 1. Measure where the 5.9 GB sits. 2. Read the layout by key. 3. Give the laptop preset its own cache limit,
  sized from the RAM left over. 4. Prove "no swap" with a laptop tour.": "Mmmm, ok, do it". Earlier: "what about a perf ticket to
  peoperly size the room cache and avoid swapping out? This helped a lot back when i manually turned it on."

- `<storage>/bake-model/switch/LAYOUT-PIECES.md` (the counts), `<storage>/bake-model/switch/GAME-BINARY-FORMAT.md` (the file).
- HeightStory.data inside the layout is the content of heights.json a second time (617,591 Variants): worth removing first.

## Handoff / resume

Updated: 2026-12-10
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.586 slice 1b's reader has landed, measure `load.layout` and take the largest eager table first
Blockers / unverified: waits for FEAT.586 slice 1b (the row file and its reader)

### Slice 1 (memory track, branch perf/81-layout-by-key, 2026-12-10): the story out of the layout file

Measured per field first (`<storage>/perf/memory-1210/NOTES.md`): row file open +82 MB static, frames +66, story +52, places +23,
doors +16, derived 10, buildings 6, the rest under 5 each. Largest first, the cheapest honest cut: `story` was HeightStory.data, the
whole heights.json again. Deleted from the layout: BakedLayout.FIELDS and CLASSES lose it, fill() sets `layout.story =
HeightStory.read()`, the cached parse (WorldPack.cached) WorldSurface.load_fine already holds; bake/baked_layout.py PATHS loses
`layout/story/data/rooms`; bake/layout_rows.py refuses a layout holding the story (NotNative, tests/test_baked_layout_pieces.py).
After: load.layout 2544 rss / 1983 static (was 2615 / 2034), -71 MB rss, -51 static. No bake needed for the game (an old layout.var
keeps a `layout/story` row fill() no longer reads); the next bake writes the file without it.
Not done: frames, places, doors and the rest (~135 MB static) by key: ~250 call sites (frames.spaces 117, rects.centres 36,
places.local 26) and the bake's layout pipeline writes the same objects; next to the laptop's ~7 GB of freed-but-kept heap
(PERF.2) it is the smaller cut.
Next action: the rest of the per-key reader only if a measured start still shows the layout; malloc_trim (PERF.2) first.

## Current work 2026-12-15

The first layout change merged in `08b2228942`. Measure layout memory after the heap work in PERF.2 before deciding which remaining tables to read by key.

2026-12-17 audit: still open; only the story table left the layout (slice 1, merged 08b2228942); frames, places, doors etc. are still decoded whole in BakedLayout.fill(), so the acceptance is not met.

## Neighbours of a side, 2026-12-22

MapLayout.beside() works a side's neighbours out on every call: about 31 calls and 0.33 ms a room built, the largest share of all timed map reads. Evidence: 2,997 rooms built with every read timed, 2026-12-11 (<storage>/perf/tiles-1210/s6c/probe2-4.log, BuildClock): room table reads (catalogue.field, exits_of) 0.15 to 0.21 % of the build time, layout reads (beside, cell_of, frame_of) 2.6 to 2.8 %, the ground piece 70 to 71 %. Only the wrapped accessors are timed, direct reads of rooms[...] are not. As a packed list by ADR 0453's rules (a range a side) it becomes an array read. This is where faster map reads help the building of rooms most.
