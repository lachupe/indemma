---
id: "PERF.54"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# PERF.54 — The first room build at start freezes 5-7 s: the bake's edge table is read on the main thread
## Goal and scope

The user's start on Windows (v0.0.1, 2026-12-05): one frame of 7.5 s, "room.build 5.0 s", the screen standing still.
Reproduced on the test machine (long_frames_probe, every start, any place): the first room the window builds, the
character's own, takes 3.9-4.7 s, and every room after it under 0.4 s. Timed inside it: EdgeWays.of() 4973 ms (the
bake's edge table, edges.json.gz, gunzipped and parsed whole on the main thread, +1.1 GB), SidePieces.of() 656 ms.
Owned paths: src/shared/map/layout_pipeline.gd (the load's stages), src/runtime/core/startup_monitor.gd (the step),
src/runtime/app/startup_watch.gd (the game's load options).

Fact and owner: none new (when the edge table is read, not what it says: EdgeWays stays its one reader).

## Acceptance

- The edge table is read on the loader's thread, as a start-up step ("edges"), and the first room built finds it held.
- The start's worst frame falls by the table's time (same probe, same machine).

## Validation

long_frames_probe at the Dwarven Halls before/after (start frames); layout_pipeline, startup_monitor, edge_ways and
scripts_compile smokes; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


- Measured 2026-12-05 on the test machine, main c04bc1109, headless probe (<storage>/fix821/NOTES.md):
  start's worst frame 7372 / 5167 / 4942 ms before (room.build 4419 / 3335 / 3205 ms, memory +1126 MB in the frame);
  after 2313 ms (room.build 699 ms, memory +400 MB).
- SidePieces.of() (side_pieces.bin, 656 ms in the first build) read in the same stage: it now takes the layout its EdgeWays
  is laid on (EdgeWays.layout_of(); place_of/off_land/framed_here take a layout). Start's worst frame 2270 ms, room.build 476 ms.
- The ~900 ms "other" is StartupWatch's view step (timed 2026-12-05 11:4x): MapWindow.configure() 1664 ms (the first room
  built in it), WorldTerrain.configure() 705 ms (build_rings 203, show_country 178, paint.take 79, noise 40), commit() 226,
  the minimap's landmarks 192, confirm_room() 81.
- show_country()'s two pictures (the mountains' country, the regions' rock) made on the loader too
  (LayoutPipeline.Options.land_prep -> WorldTerrain.land_pictures(), country_image()/region_rock_image() take a layout).
  Start's worst frame 1833 ms.
- build_rings() cut ring 0 4x4 and the first frame cut it again for the default land mesh ("adaptive": one quad a
  cell): it is now cut once, as Graphics > Land mesh has it (76 ms of the view's frame).
- Discovery mode reads the table early too: the baked table does not depend on it (EdgeWays keeps it across a stamp
  change; only the records worked out from it are cleared).

## Handoff / resume

Updated: 2026-12-05
Commit: perf/freeze-edges (landed); perf/freeze-land
Implemented: LayoutPipeline.Options.edges_read and the "edges" stage; StartupWatch gives EdgeWays.of(). Then the land's
two pictures on the loader (Options.land_prep) and ring 0 cut once.
Next: the rest of the view's frame (MapWindow.configure with the first room build 1664 ms, commit 226, landmarks 192),
then room.dressing in steps.
Validation: probe before/after above; smokes and gate below.

Slice 2 (2026-12-06, perf/freeze-rest-1205): the view's frame named (view.*, terrain.*, minimap.*, dress.* scopes; the
frame budget handed to the new window, so the swap frame is logged whole) and lightened: read on the loader's thread
the feature catalogue (190 ms), the landmark registry, the land's noise (72 ms) and its baked paint (98 ms). F10 (the
FIX.947 class): the loader's country and rock pictures carry MapLayout.world_stamp() and show_country() takes them only
where the committed layout has the same stamp (layout.version alone moves at every commit: 3 -> 4 on the shipped map,
the pictures identical); the place labels' candidates read the claims seating moves and are made on the committed map
(about 150 ms back in the frame). Facts row land.pictures, drawn check side_one_drawer_smoke (m). Gate passed.
A/B 2026-12-06 09:0x (quiet slot, headless long_frames_probe at the Dwarven Halls, main b4b6e9782 vs d1f8a787f): start's
worst frame 1597 / 1577 -> 1309 / 1322 ms; load 25.5 / 21.5 -> 21.9 / 22.3 s (noise). In the swap frame room.dressing
134-143 ms (features) and most of the unnamed 600-650 ms are gone; left: body_room 342, view.minimap 151 (candidates),
view.commit 146-156, terrain.rings 123, other 180 ms.
Next: item 2, room.dressing in steps (see <storage>/perf/freeze-rest-1205/NOTES.md); terrain.rings, view.commit.

## Closed (2026-12-17)

Acceptance met in landed code: the "edges" start-up stage (LayoutPipeline.Options.edges_read, StartupWatch gives EdgeWays.of()) reads the table on the loader thread; start worst frame fell 7372/5167/4942 ms to 1309-1833 ms (see Decisions, Slice 2, commits 722cfc3718, merge of perf/freeze-rest-1205, perf/freeze-land in 6461401026). Further freeze slices (room.dressing, terrain.rings, view.commit) are not this ticket's acceptance; file a new PERF ticket if wanted.
