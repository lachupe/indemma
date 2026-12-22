---
id: "FEAT.132"
kind: "feature"
status: "done"
priority: "P2"
area: "review/architecture"
legacy_id: "FEAT.132"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.132 — Review 2026-10-28, architecture: 30 ticket drafts to split and run (ARCH.1-30)
## Status 2026-11-01 (mume-7f, from the reconcile of 2026-10-31 and the landings since)

Each row is checked against main by grep and commit, not copied from older tables. "Tail" means what is left.

| Draft | State | Landed (latest) | Left |
|---|---|---|---|
| ARCH.1 | done | CommandSink | — |
| ARCH.2 | done | MMapper parser (2026-10-29) | — |
| ARCH.3 | done | forwarders 0 (ARCH.16/17) | closed 2026-11-02; `private_reach` long tail rides ARCH.17/22 |
| ARCH.4 | done | ee6e1b3ec | — |
| ARCH.5 | done | f7d6c86f4, 8444dd66e (tail) (MapMatch out of MumeLink, CharVitals wimpy through CharSheet, DoorState/Collector on router.on_session_state, the classifier aliases gone and the windows take the registry's) | kept by design: CharVitals' level (Char.StatusVars) and level_reply stay in CharVitals: they are GMCP's and the floor logic's, not the sheet's |
| ARCH.6 | done | df75fc8bc, 3d0579c03, refactor/arch6-tail | CPU hash unification (ValueHash + data/vocab/hash_noise.json, trial bake compared), body.cpp ctx keys and side kinds handed over by NativeBandConfig, terrain_literal 4 sets to 0 |
| ARCH.7 | done | 75880a88c, 2151cf4dc (overlay_raw 0) | derive_enabled Options tail closed as moot: FEAT.126 stage 3 and ARCH.27 S1 deleted it |
| ARCH.8 | DONE: slices 1-7 and the fallbacks deleted (slice 6: `Comm.Group` listed, GroupCalls reads group tells from it, mapper f1ac85b0; slice 7: `Account.Reply` kind `prompt` listed as `Account.Reply.prompt`, the account screen's `info` reply ends at the prompt event, mapper b592bfc1; the login state was the mapper's already) (slice 3: `Char.Needs`, `Char.Affects` listed in `packages`; mapper 567e02c4; slice 4: `Char.Consider` listed, the examine dialog's text stub deleted; mapper 02b49762; slice 5: `Room.Social` sent and read, SocialFeed's text reading deleted; mapper 9233e3d9) (refusals as `Char.Refused`, movers' `verb`, needs, consider, socials, group channel, account prompt); fallbacks deleted 2026-11-03 (the user runs one the mapper build everywhere): CharNeeds, SocialFeed/SocialMatcher, the examine stub, GroupCalls' group tell and the account `info` capture read the package alone, the `sends_X()` gates are gone, and `package_gate` in architecture_smoke keeps them gone (allowlist 0) | d5f672792 | nothing left; `SessionState.packages` stays as the announced set the protocol smokes check |
| ARCH.9 | done | MMapper frontend (2026-10-29) | — |
| ARCH.10 | done | — | closed 2026-11-02; 3 cosmetic leftovers, not worth a ticket |
| ARCH.11 | done (closed 2026-11-02: every arch11 branch on main, S5 in release k) | ea3d59396 (one map reader, MapRooms); refactor/arch11-bake-imports b821ba4ba lands after the water release | 15 CLI imports in bake/ (planes_faces, water_bake, shape_checks, water_spikes, surface_bake, land_features, side_facts, pandora_survey), path hacks 24 to 15 (refactor/arch11-hacks: the library-only ones gone; 13 left are script entry points run as `python3 bake/X.py` plus 2 sys.modules.setdefault for surface_bake pickles, which go with the CLI imports), pf globals (slices S1-S4, design storage/bake-speed-2026-11-01/ARCH11-PF-DESIGN.md; the state is read by planes_region and planes_faces itself and set by the stage; massifs, room_planes and word_cliffs read only constants; S1 done on refactor/arch11-pf-s1: dead INPUTS, TODAY_PLATES, WATER_LEVEL_TODAY gone, CARVE_KEEP_OFF on the RegionContext, BUILT/build_window/window_constraints in the stage, planes_region imports bake/ directly, land_features library in bake/, tests/test_planes_state.py allowlist, planes_region import ceiling 4 to 1; S2 done on refactor/arch11-pf-s2: WORLD, WORLD_OUT, OUT, MAPXML, the keep (WorldKeep) and the eagerly loaded sea and aprons are a PlanesContext in bake/planes_context.py, built by the stage before the first fork and passed to run_region(pc, ...) and write_world(pc, ...), allowlist 14 to 8, `global KEPT` gone; S3 done on refactor/arch11-pf-s3: HOLD, REGIONS, ROCK_EDGES, SIDE_FACTS, LAND_SHAPES, FOOTPRINT_CELLS, WADED, GLOBAL_PLANES are PlanesContext fields (readers use ctx.pc; carve_and_fill and join_tiles take `waded`; world_bake passes `footprints=` to the stage run), allowlist 8 to 0; S4 done on refactor/arch11-pf-s4: pf moved to bake/planes_faces.py (it had no CLI; nothing is left in tools/), the stage, room_planes, massifs, word_cliffs, planes_region and 9 test files import `from bake import planes_faces as pf`, planes_region import ceiling 1 to 0 (imports 6 to 5, hacks stay 15); pf needs nothing from tools/ any more: real_fall, water_links and FALL_NAMES moved to bake/water_joins.py (water_bake imports them back), block_of to bake/surface_window.py, the rest read from bake/ modules; the two surface_bake setdefaults were no-ops and are gone); plan in the ARCH.11 item 2 state note; S5 done on refactor/arch11-last-imports: bake/ imports no CLI at all (IMPORT_CEILING gone, the test asserts 0): surface_bake and water_bake (a cycle, so moved together) are bake/surface_bake.py and bake/water_bake.py (tools/surface_bake.py is the 12-line command, water_bake has no CLI), pandora_survey's readers are bake/pandora_survey.py (the command stays in tools/), every importer and the surface_resume code graph name bake.surface_bake / bake.water_bake, the three sys.modules.setdefault lines and hand.py's hack are gone (hack ceilings: hand removed, paint_stage 2 to 1; 13 left, all script entry points); the surface resume key changes once (moved files) |
| ARCH.12 | done | da41ea3bc | — |
| ARCH.13 | done (slice 2 in release 2026-11-02n 40ec72bfa, slice 3 in release 2026-11-02p) | parts 1-4 (part 4: the MapElevation<->TerrainFacts cycle cut, FaceDepth; TerrainFacts constants stay, they are used by 40+ files and MapElevation no longer needs them) | height facade (HEIGHT_IMPL file rule, height_source allowlist down to it), after the water release. Slice 1 done (27 files/69 calls -> 23/63): GroundHeight.cell_middle (zone_controller, path_rules), deck_lift + DECK_ARCH + deck_profile (BridgeArch's lift_at/lift_local/profile/META moved in; walker, shaped_rooms), near_weight/near_height to LandHeight. Slice 2 done: the near window out of GroundHeight into NearWindow (ground.near.follow/bind/rect/texture/image; ground_height.gd 1184 -> 1140), and the relief+edge family's bodies into ReliefHeight (HEIGHT_IMPL) behind GroundHeight.room_ground_at/room_drawn_at/room_relief_at/room_lift_at/room_hills_at (TerrainFacts entries deleted, all callers moved; height_source allowlist 23 files/63 calls -> 8/14). Slice 3 done: the layout writers, ray_floor, the grid-floor reads, the raised lift and surface.height_at behind GroundHeight (write_elevation, drop_elevation, floor_ray, room_deferred_at, room_on_grid, grid_edge_at, raised_lift_at, surface_cell, surface_stamp); height_source allowlist 8 files/14 calls -> 1/1 (world_terrain's LandHeight.new, with its reason). Closed: ground_edges (src/ground after ARCH.18) holds no height_source call (only MapElevation geometry helpers: rooms_holding, by_cell, whole_cells, SAME/PROBE, which the lint does not count), so nothing is left. The last allowlist entry, world_terrain.land_snapshot's LandHeight.new, is owned by R.3 (mask-as-data removes the shader copy) |
| ARCH.14 | done | 66de0f89d (window_internal lint covers reaches up the tree, 0) | X.new(self), stream() move to ARCH.22 |
| ARCH.15 | done | 39428d88d (typed records, room_meta 0) | the barrier "placements" meta beside BarrierFacts.placements (~30 readers) |
| ARCH.16 | done | b856ce341 (rules stamp = RULES_VERSION + settings, RULES_CODE ledger), f9f47fa54 (found tests required on rule code; space_rules in src/map) | the extends chain stays: SpaceMap as data measured +20% in the fronts phase (no-go) |
| ARCH.17 | done | e88105484, 000955046 (discovery, main menu), refactor/arch17-camera (camera controller on ports, explorer_reach 218 to 0), refactor/arch17-navigator (navigator, 247 to 0), refactor/arch17-session (session controller, 555 to 0; 37 peers as typed fields, link_now() and the game-away writes on SessionContext), refactor/arch17-rest (overlay_document 185, startup_watch 212, profiles_controller 202 to 0: explorer_reach is empty; `Contexts.start` holds the loader thread and the start wishes, MapContext the map/overlay/window writes); refactor/arch17-geo-journal: `GeoJournal` (tools/lib/geo_journal.gd: `dir`, `write(entry)`, `entries_for(file)`, typed `Entry`) held by geo_tool as `journal`, the tool's journal_dir/write_journal/journal_entries deleted | —
| ARCH.18 | done (branch arch/arch18-dir-layer) | 116 files moved, src/placement dissolved, gdtools-8 fixed, `misfiled` and `tools_from_src` lints (0 and 1) | runs alone, last, with ARCH.22; ARCH.13 ground_edges (src/ground, ground layer) can now be settled |
| ARCH.19 | done | — | — |
| ARCH.20 | done | 78077b52e | closed 2026-11-02; Contexts for the 39 HUD binds dropped as optional |
| ARCH.21 | done | c4b8c4dcc | regions.py root moves to BAKE.11; Blender guards optional |
| ARCH.22 | done 2026-11-03 (folder split ARCH.22b on main a235bc611: bake/, src/shared/<layer>/, src/runtime/<layer>/, tools/ for developer tools; tests/test_folder_split.py holds the rules; before it: S1 done (tests/test_godot_reach_ratchet.py with tests/reach_ceiling.json, tools/reach_census.py; MapWindow's test-only frame digest moved out of the reach to src/runtime/world/map_window_digest.gd); seam cut (branch arch/arch22-seam): the Godot steps (settle, census via bake_facts.gd) reached MapWindow and its cluster through rooms/map_terrain.gd -> LocalSpaceRoot (typed `window: MapWindow`, WindowRoofs.lid_transform()) and rooms/map_room_view.gd -> MapLighting.warm_materials() -> InstanceSurround.wedge_shader(); now LocalSpaceRoot names a new WindowSurface base (MapWindow extends it), lid_transform/lid_ground live in src/runtime/rooms/lid_placement.gd, the warm-up's materials in src/runtime/render/warm_materials.gd handed to MapLighting by the explorer. Reach 341 files to 274: map_window, window_roofs, local_spaces, reach_preload (settle_now), wall_fade, resting_pool, instance_surround, place_*, zone_preload and the other window helpers are out; runtime-only lines 9011 to 17929 (heuristic: the window was the only name caller of room_doors, room_cliffs, map_room_view builders, so they now show as runtime-only; the true reach shrank). Follow-up ticket proposed: ARCH.22b "Split the big reached files by content (room_doors, room_cliffs, map_room_view, room_faces, room_sides, room_borders, room_exits, local_space_root, map_presentation) into bake builders and runtime parts"; approved by the user 2026-11-03 | 41f7f8b71 | split the big files along the bake/runtime line first; the bake's reach (338 scripts) becomes a ratchet that only goes down |
| ARCH.23 | done | 9015f4853 | — |
| ARCH.24 | done | df11cacac | — |
| ARCH.25 | done | 546288484 (no inline case flags, one join, regex_inline triaged) | 4 per-call compiles (room_doors, local_space_root, map_presentation, prop_looks); the Python twin (bake-hashed) |
| ARCH.26 | done except props | 61d6c1858 | props track rides FEAT.126 (derive_ahead etc.) |
| ARCH.27 | done | parts 1-3; part 4 S1 done (forest band reads `overlay.reading_copy()` taken on main, ~10 ms per map load or relayout) | S2 done on refactor/arch27-memo-owner (Threads.id, MapOverlay._memo_owner + claim, RoomDataCache owner, jobs claim in load/relayout, commit reclaims; non-owner asks of the live overlay warn once per site, no hard assert yet); S3 done on refactor/arch17-27-finish (architecture.md rule 6 describes the memo owner and the reading copy) |
| ARCH.28 | done | c4b8c4dcc | three loaders fold, studio polling: one follow-up |
| ARCH.29 | done | 6b9bf0687 | — |
| ARCH.30 | done | — | — |

## Goal and scope

The review day of 2026-10-28 (the user: "I want to run full code, architecture, rendering, tests, agentic coding
review"; "make sure you have all your findings either in one ticket for later separation and execution or already
split tickets"). This ticket holds every architecture finding of that review for later separation: 30 drafts, each
a full ticket body (source to remove, places, fix as one API or one path, contract test, effort, the ticket it
extends) in `mume3d-knowledge/proposals/review-2026-10-28/architecture/tickets.md`, ranked and argued in `report.md` beside
it (mume3d-knowledge commit 7fb3d35). Every draft was found by a slice reviewer and checked by a separate refuter on
main 1eba25d69; the report's section "What the refuters corrected" says where a draft was narrowed.

The drafts, in the report's order (draft names, not ids: a draft becomes a FIX or FEAT with a new id when split):

- ARCH.1 — One command sink and one client-verb registry (the `socials` fall-through)
- ARCH.2 — MMapper parser: one `LineReader` interface, one reset path, one chunk frame, one command intake
- ARCH.3 — "The state moves with the code": a `private_reach` lint and forwarders to zero
- ARCH.4 — The protocol contract: one generated vocabulary, literals to zero, golden frames
- ARCH.5 — Session readers: one registry, one `SessionState`, one lifecycle, one `forget(reason)`, one clock
- ARCH.6 — Vocabularies mirrored across languages: one data file each, parity tests, the native body configured from GDScript
- ARCH.7 — The overlay: one `stated()` resolver, the bake reads the layer list, predicates in SpaceSchema, schema 4
- ARCH.8 — The client stops parsing MUME's text: a `mume_text` lint, a minimum MMapper, fallbacks deleted
- ARCH.9 — MMapper frontend: `ReplayState`, publisher registration, split by GMCP module, `CommandRunner`
- ARCH.10 — Persistence: one `SavedStore`, one `JsonFile.write`, ProfileStore the only holder of profile.json
- ARCH.11 — Bake tools: one `MapRooms` reader, `bake/` never imports a CLI, the planes stage without module globals
- ARCH.12 — Room identity: one `RoomKey` on the client, one `roomRef` in MMapper, one key module in Python, one cross-language fixture
- ARCH.13 — Ground height: `GroundHeight` the only public entry, a file-level lint, `WorldTerrain.land_snapshot()`
- ARCH.14 — MapWindow: a typed `FrameState`, subsystems with narrow inputs, one `revision` for the hooks
- ARCH.15 — Rooms: EdgeLayer owns every shared-edge piece, one `SidePlan`, typed `RoomGround`/`SideFacts`, one `PlanJob`
- ARCH.16 — MapLayout and the layout pipeline: one state object per family, no shared privates
- ARCH.17 — MapExplorer, the controllers and the editors: a `BodyView` owner, narrow ports, one composition root, typed `EditorContext`
- ARCH.18 — Directory = layer: `git mv` the mis-filed files, lint a new file's directory, dissolve `src/placement`
- ARCH.19 — Absolute `/home/<user>` paths in committed MMapper sources and tests, and in FIX.16
- ARCH.20 — HUD: a session gate with named predicates, GroupState rules used not copied, one `mount()`, Contexts finished
- ARCH.21 — Tools hygiene: `probe_kit.gd`, `overlay_layer.py`, one map env var, one `read_json`, Blender/Meshy shared kits
- ARCH.22 — The big files, split after the dedupe above, with the state
- ARCH.23 — One gate for GDScript on a thread: `Workers.start(work, key)`, `add_task`/`Thread.new` in the ratchet
- ARCH.24 — One `EditStep`: four undo paths, and the geo journal loses the height statements
- ARCH.25 — Words: one owner, compiled once at class load, one `RoomWords` text
- ARCH.26 — The reading is the one source: roof, up-a-tree and ground-cover family as baked kinds
- ARCH.27 — Map memos belong to their map; the thread contract made checkable
- ARCH.28 — One headless harness: `OfflineLink.feed()`, `HeadlessApp`, `map_source` out of `tests/`
- ARCH.29 — Fake frames from one builder on the client; `FrontendJson.h` and one room ref on the producer
- ARCH.30 — One layer writer and one fingerprint; delete the deprecated edit wrappers and the dead parity

## Acceptance

- Each draft is split into its own FIX/FEAT (keeping the draft name in the title), merged into an existing ticket it
  extends, or closed here with a reason.
- This ticket is done when no draft is left unsplit.

## Validation

None of its own: each split ticket carries its own.

## Decisions and evidence

- First to split: ARCH.1-ARCH.7 (the report: "Items 1-7 are the first week"); ARCH.1 is the class behind the socials bug fixed on `fix/socials-command-leak`.
- Map of the code all reviews read first: `mume3d-knowledge/proposals/review-2026-10-28/map/MAP.md`. Its D2 ("ten-plus
  ground-height functions") overstates: checked 2026-10-28, `GroundHeight` is the one API (212 calls in 70 files);
  what is left is ARCH.13.

- 2026-10-28: ARCH.1 has a spec (`mume3d-knowledge/proposals/review-2026-10-28/specs/ARCH.1.md`) and is filed as
  FEAT.147.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: nothing; umbrella only
Validation: none
Next action: split the first items named above
Blockers / unverified: none
Proposed TODO / changelog text: none

## Closed 2026-11-03

Every ARCH draft is done. The last one, ARCH.22 (the bake's reach), ended in the folder split ARCH.22b, landed as
a235bc611:
- the four links that pulled the room builders into the bake were cut (edge_rules, water_rooms, path_climb_pieces,
  DiscoveryPolicy.fingerprint);
- the Godot reach is 112 files, none under src/runtime/;
- tests/test_folder_split.py: shared code uses only shared code, nothing under src/ names bake/ or tools/, and the bake
  reaches nothing in src/runtime/;
- tests/test_tools_reach_bake.py and tests/test_bake_script_paths.py: every tools script that imports the bake imports
  it, and every script path the bake starts exists;
- tools/move_paths.py with tools/moved_paths.json moves a late branch onto the new paths.
Left as is, by the plan: the big runtime files (room_doors, room_borders, portal_icon, terrain_dressing, room_sides,
room_ways_builder and the other borders files) are rewritten by FEAT.67 borders phase 1/2, not split before; the rest
are within their size allowances.

