# tier: fast
extends "res://tests/test_support.gd"

const BakeSteps = preload("res://tests/architecture_bake_steps.gd")
const ArchText = preload("res://tests/architecture_text.gd")
# The architecture's ratchet (docs/current/architecture.md, "The ratchet"): per file under src/ and tools/, how often it does what
# the refactoring removes, against tests/architecture_allowlist.json, which holds the counts of the day it was
# frozen. A file over its count (a new file counts from 0) fails, and says the file:line of the new occurrences and
# the one line of the allowlist that would allow them; a file under it is reported with that line, so its count can be
# lowered in the same landing. The counts only go down. Kinds counted, code lines only (a line whose first
# non-blank character is # is skipped):
#   app_lookup      app.get( / app.has_method( / app.call( / app.set(  (a feature reading the explorer by name)
#   app_in          "name" in app
#   app_untyped     var app: Node, or an untyped var app
#   explorer_write  explorer.current / body_room / body_confirmed / peeking = (ARCH.17): BodyView is their one writer (the
#                   explorer has none of the four). Allowlist 0.
#   explorer_reach  `explorer.` / `MapExplorer` in src/app/ outside the composition root (ARCH.17): a controller takes its ports.
#   overlay_raw     `.data["rooms"|"terrain"|"regions"|"areas"]` / `.data.get(...)` of a MapOverlay (ARCH.7): the sections are read through
#                   MapOverlay.rooms() / terrains() / regions() / areas(), a field as stated through stated(). Allowlist: sky_rule.gd 2
#                   (RulesHash.SOURCES ledgers it: an edit needs a RULES_CODE update).
#   static_var      static var  (every one needs a reset and a thread contract). A file with one and no entry under "reasons"
#                   fails whatever its count (ARCH.27): the entry says what the file holds and which thread writes it.
#   thread_id       OS.get_thread_caller_id( outside src/shared/core/threads.gd (ARCH.27): Threads.main() / Threads.current() /
#                   assert(Threads.main(), ...) are the one way to ask which thread a call is on. Allowlist 0.
#   engine_meta     Engine.set_meta( (ARCH.27): Engine's meta is a process-wide channel with no owner, so each file that
#                   holds one says why under "reasons" (what it carries, who reads it, which thread); starts at today's count.
#   ground_meta     get_meta/set_meta/has_meta/remove_meta of "relief", "land_edge", "relief_scale", "road_lines", "land_spans" or "cell"
#                   (ARCH.15): a room's ground facts are RoomGroundFacts (MapRoomView.ground_facts), set once by MapTerrain. Allowlist 0.
#   room_meta       get_meta(" in src/rooms (ARCH.15): what a room's builders tell each other is typed (RoomGroundFacts, SideFacts,
#                   MapRoomView.cell()), not a Node meta read by name with a default of its own. Starts at today's count (door
#                   leaves, wall pieces, batch nodes) and ratchets down.
#   placements_meta get_meta/set_meta/has_meta of "placements" anywhere (ARCH.15): a batch's piece transforms are BatchPoses. Allowlist 0.
#   material_new    StandardMaterial3D / ShaderMaterial / ORMMaterial3D .new(  (materials outside a library)
#   protocol        "MMapper.X" / "Char.X" / "Room.X" ... package names written out (one router owns them)
#   grid_const      MapRoomView.SIZE and its other grid constants (they belong to a Grid in core)
#   load_order      set_decks( / SpaceRulesLoad.derive( / seat_vertical( / apply_spaces(  (one LayoutPipeline owns it)
#   height_source   a height worked out outside src/ground (the refactor of 2026-10-17, part B: GroundHeight is the one
#                   source of heights). Counted: a call of a ground module's height function (TerrainFacts, RoomRelief,
#                   MapElevation, LayoutLand, BridgeArch, MapTerrain: a name with height, lift, floor or elevation in it), and
#                   the old floors' names on any receiver (floor_of, elevation_of, lift_of, same_lift, miniature_lift,
#                   surface_of, land_floor, frame_height, baked_heights, cell_mean, height_at), and `lifted.floors` (FIX.366). GroundHeight's own API
#                   (layout.ground.at/room_floor/stand_height/edge_point/...) is not counted. What is left is allowlisted and
#                   ratchets to 0; code that only WRITES a y (placement, part C) is not counted.
#   placement_y     a y written (position.y / origin.y =, +=, -=) outside src/runtime/ground/placement.gd (the refactor of 2026-10-17,
#                   part C: Placement.place() is the one placement on the land). What is left is allowlisted, reasoned, falling.
#   props_ahead     the client's read-ahead of the word rules (FEAT.126 stage 3, ARCH.26's props track): derive_ahead, _derive_ahead,
#                   derived_ahead, ahead_usec, the `_ahead_` memos of MapOverlay (_ahead_lock/_done/_asked/_queue/_task/_catalogue),
#                   `_derived_lock` and `_derived_generation`. The client draws the props layer and decides nothing. Allowlist 0.
#                   (reach_preload's and session_controller's `_ahead_at` are rooms ahead, not this.)
#   props_derive    `RoomProps.derive(` outside src/shared/map/room_props.gd and tools/lib/props_dump.gd (the props bake's word dump):
#                   the word rules are an input of the bake, never read at run time. src/ and tools/ only. Allowlist 0.
#   props_old_layer `readings_props`, the layer props.json.gz replaced (data/overlays/props.json.gz), anywhere in src/ or tools/. Allowlist 0.
#   props_derived   a `.derived(` call on a MapOverlay, which read the word rules per room. Allowlist 0.
#   json_read       a JSON file read and parsed outside src/shared/core/json_file.gd (JsonFile, R1 of docs/tasks/optimize/PLAN.md):
#                   JSON.parse_string(FileAccess.get_file_as_string( / JSON.parse_string(file.get_as_text( /
#                   .parse(FileAccess.get_file_as_string( / .parse(FileAccess.get_file_as_bytes(...).get_string_from_utf8(.
#                   src/ only (tools/ and tests/ read their own files as they like).
#   json_parse_string  JSON.parse_string( anywhere in src/ (FIX.822, ADR 0223): it prints an engine error for every text that
#                   does not parse, so nothing from the network may reach it. Network answers go through their channel's one
#                   decoder (FindsShare.read_answer(), MumeLink.receive_package(), ReleaseManifest.parse()), which parse with a
#                   JSON instance. What is left are local files the game or the bake wrote, allowlisted by path with a reason
#                   (new code reads files with JsonFile); a new file counts from 0.
#   json_write      a JSON text written to a file outside src/shared/core/json_file.gd (ARCH.10): IoQueue.replace / AtomicFile.write_text /
#                   .store_string of a JSON.stringify on the line. JsonFile.write() and text() lay a file out in one of three
#                   styles; what is left ratchets down. src/ only.
#   file_write      a file opened for writing in place outside src/shared/core/atomic_file.gd (ARCH.10): saved state goes through
#                   AtomicFile.write_text() / JsonFile.write(); logs, appends and caches that stay carry their reason. src/ only.
#   profile_write   `.save_profile(` outside src/runtime/profile/profile_store.gd (ARCH.10): ProfileStore's fields write the profile.
#   bake_read       a bake file named outside src/shared/map/bake_folder.gd (BakeFolder, R1 and BAKE.1: a bake is one folder): a
#                   path_join("<name>") of any name data/world/world.json names or BakeFolder.NAMED holds
#                   (BakeFolder.baked_names(): path_join("water.json"), path_join("ledges.json") ...), the folder's
#                   own literal ("res://data/world" or "res://data/world/<name>"), or any MUME_ environment variable read
#                   (get_environment("MUME_...") but MUME_MAP, map.conf's map; and INDEMMA_HEIGHTS). The pattern is made from world.json at the
#                   test's start (bake_read_pattern()).
#   link_subscribe  a direct connection to a MumeLink signal (package_received, terminal_output, position_changed,
#                   session_state_changed, protocol_error, channel_text, rooms_known, link_state_changed: .connect( /
#                   .disconnect( / .is_connected( or connect("name") outside src/runtime/session/package_router.gd (PackageRouter,
#                   R7 of docs/tasks/optimize/PLAN.md): one subscriber to the link, readers register with it. Allowlist 0.
#   space_family    a space's family read from its id (FEAT.83 step P, docs/tasks/archive/space-model/DESIGN.md A16): an id tested
#                   for a family's prefix (begins_with("house:"), startswith('patch:')), or the word before an id's first
#                   colon compared with a family or BUILT_SPACES or taken from a space id (sid.split(':')[0]). A space's
#                   `family` is stored with it and read as `family` (MapLayout.family_of()). Counted in tests/ and in
#                   tools/'s Python too (FAMILY_ROOTS), not in the historical one-off scripts tools/place_by_hand/noc_*.
#                   What is left ratchets to 0 at the rekey (step 3).
#   space_anchor    a space record's anchor, entrance, way or side read in src/ (FEAT.83 step 2, docs/tasks/archive/space-model/
#                   DESIGN.md 2.6): record["anchor"], record.get("entrance", ...), _spaces[id]["way"]. The front way is
#                   MapLayout.front_way() (a record's `front`, SpaceEntries.front_room() ...), the frame's numbers
#                   LayoutPlacement.frame_numbers(), the parent stored. Since step 5 none is read; what is left is the
#                   reading of a layer of schema 3 (SpaceSchema.spaces_from_v3()) and two records that are no space.
#   upward_edge     the files of a HIGHER layer a src/ file names, by class_name or by preload (plan §1 rule 1). The
#                   layers come from tests/architecture_layers.txt; the names are read as tools' measure.py reads
#                   them: word-bounded, in code with comments and strings stripped, plus preload paths. Each layer's
#                   upward edges are printed (file -> names), so a reader sees what is left to fix. tools/ and tests/
#                   have no layer; a src/ file the map leaves out fails.
#   misfiled        a src/ file whose directory is not its layer's (ARCH.18; none today), allowlisted with a reason.
#   tools_from_src  res://tools/ or res://bake/ named in src/ (ARCH.18, ARCH.22b): the export excludes tools/* and bake/*.
#   forwarder       a function whose whole body is one call of another object's function of the same name, with or without
#                   a return (`func spaces(): return layout.spaces()`; FEAT.88): a caller uses the object that does the work.
#                   Counted per file in src/ and tools/ (a `super.` call, the engine's _virtuals and a container's has/is_empty/clear/size are not). The allowlist's
#                   reasons say why each stays; the counts only fall.
#   private_reach   a read or write of another object's underscore member, `receiver._name` where the receiver is not `self`
#                   (`layout.places.local`, `view._catalogue`, `ge._pointer`, a property proxy `get: return takeup._x`; `super.` is not
#                   one). Counted per file in src/, tools/ and tests/ (ARCH.3 of the review of 2026-10-28, FEAT.132): a split
#                   moves the state with the functions (docs/current/architecture.md, "Split files"), so a sibling file owns the
#                   fields it reads and the host calls it by name. The counts only fall; a file over its count fails.
#   window_internal a MapWindow subsystem reached through the window by a name that is not its own: `window.reach_preload.`,
#                   `.resting_pool.`, `.local_spaces.`, `.roofing.`, `.wall_fade.` (`explorer.window.roofing.set_ceilings(`,
#                   `window.resting_pool.resting`; ARCH.14): outside code asks the window (`hint_line()`, `set_view_regime()`,
#                   `space_root()`, `hidden_view()`, `fade_walls()` ...), which answers from its subsystem. Not counted in
#                   src/runtime/world/map_window.gd, nor in tools/ (the probes read the subsystems' counters). What is left in
#                   src/world is the subsystems calling each other through the window; folding the pool into the reach preload cuts it.
#   gpu_readback    a mesh's arrays or a texture's picture read back from the GPU outside src/runtime/core/gpu_readback.gd
#                   (.surface_get_arrays( / .get_image() / SurfaceTool's .create_from( / MeshDataTool; FEAT.154, the laptop's
#                   stutters of 2026-10-29): each read submits the frame's GPU work and waits for it; GpuReadback keeps
#                   what it read and counts what it could not. Also a mesh copied by .duplicate( (`mesh.duplicate(`,
#                   `: Mesh = x.duplicate(`, `.duplicate() as Mesh`) or its `_surfaces` read: an ArrayMesh's copy reads
#                   every surface back (GpuReadback.copy() makes it from the kept arrays). src/ only; allowlist 0.
#   session_parse   the payload's `game` or `upstream` read with .get( outside src/runtime/session/session_state.gd (SessionState, ARCH.5): src/ only. Allowlist 0.
#   package_gate    a gate on Session.State `packages` (`mapper_sends(`, `sends_<name>(`) outside SessionState, src/ only, allowlist 0: no text reading for an older MMapper is kept (ARCH.8).
#   word_const      a word list written as a constant of a file: `const X: String = "\\b...` (or `"(?i)\\b...`), src/ only
#                   (ARCH.25, 2026-10-29): the lists belong to RuleSettings (data/world/rule_settings.json), loaded once per
#                   catalogue, compiled in its warm() and folded into its digest. Not counted in rule_settings.gd nor
#                   room_words.gd. Starts at 2026-10-29's count and ratchets to 0. A list that is not a space rule's goes to
#                   data/vocab/room_words.json (WordLists.rx(), made at class load): a step on the way, not counted.
#   regex_inline    `RegEx.create_from_string(` in src/ outside rule_settings.gd, room_words.gd and word_lists.gd (ARCH.25): a pattern is a
#                   RuleSettings member, or a `static var x: RegEx = RegEx.create_from_string(...)` initializer (made once at
#                   class load, no `if _x == null:` cache); the starting count holds both forms, so the second is a step on
#                   the way, not the end. Ratchets down.
#   regex_new       `RegEx.new(` in src/ outside word_lists.gd (ARCH.25 tail): a pattern that is not a word-list key goes through
#                   WordLists.compiled(pattern), one compiled object per pattern text. Ratchets down.
#   kit_side        `kit_side(` (FEAT.67 P2.2 S3.3 C): a land kit wall's doorway is the bake's, the room hangs the leaf alone. Allowlist 0. gem_seat: `Placement.`, `MapProps.seat(`, `ModelFooting.` in gem_stand.gd (FEAT.287): a gem stands on the bake's bed, never seated on read ground. retired_gem_prop: `amon_sul_crown_whole` in src (FEAT.287): the crown's whole-model prop kind is gone, a gem stands only in its socket (tests/test_gems.py holds the data). Allowlist 0.
#   retired_ring_plank  `plank_door(`, `PLANK_WALL`, `ring_sides`, `LowWallRun.build_gate(`/`gate_of(`/`gate_for(`, `PalisadeRing.inside(`/`baked(`,
#                   `ring_across(`, `build_wall_tower(`, `WALL_TOWER`, `Town_Wall_Stone_Module`/`Corner_Tower` (FIX.535: a town's wall is the bake's one ring, bake/city_ring.py), `HedgeRing`/`hedged_row`/`ringed_row` (FIX.773: a gem's hedge is that ring too, city_ring.lay_gems()) in src/runtime (FEAT.67 S3.4 D3): the plank door and a palisaded village's ring and gate are the bake's
#                   (SideDraw), the client keeps no path of its own. Allowlist 0. retired_side_blobs: `ShapeLibrary.make_sphere(` in room_sides.gd (FEAT.67 D1): a packless rock or hedge side's sphere blobs. Allowlist 0.
#   surround_shell  `CaveShellFile` or a `"shell"` key in instance_surround.gd and surround_*.gd (FIX.652 option C): who owns the rock in a cave
#                   shell's frame is the bake's per point (bake/frame_land.py SHELL, FrameLandFile.shell_plane()), never a partition of the
#                   surround's own by the shell's rooms. Allowlist 0.
#   retired_side_deciders  `RoomTrees.build_canopy_boundary(`, `RoomDoors.dress_free_gate(`, `CaveKit.free_gate_segments(`, `free_gate(`,
#                   `RoomHedges.TOWERING` in src (FEAT.67 S4c D1), `OLD_SMALL`, `OLD_FACELESS`, `small_side`, `faces_miniature` (FEAT.210), `old_builder`, `OLD_CITY`, `OLD_NO_BAKE`, `OLD_NONE` (sides block: a city's own sides from the baked table, SidePieces.city_draws()): a tree room's leafy side, a free stone gate and a town's
#                   towering hedge, decided by the room from its words, are the bake's (no leftover's side reached them). Allowlist 0.
#                   runtime_edge_deciders (the old builders' calls) is held by its counts, each for a city's own walls: it only falls.
#   room_text       a room's name joined to its description by hand: `get("name", "")) + "` (ARCH.25): RoomWords.of() is the
#                   one text (one casing, one " . " seam). src/ only; starts at 2026-10-29's count and ratchets to 0.
#   room_id         the payload's `serverId` or `externalId` read by name (`.get("serverId"`, `["externalId"]`) outside
#                   src/runtime/session/mume_link.gd and src/shared/map/room_key.gd (ARCH.12): a reader asks MumeLink.server_id() or its
#                   helpers. src/ only. Allowlist 0.
#   mmapper_map_identity  `"externalId"`, `"mapLoaded"`, `"mapName"`, `"mapRooms"`, `"mapGeneration"` written in src/ or tools/
#                   (ADR 0169): a room is MUME's `serverId` alone, and MMapper's map ids and its map's name, size and
#                   generation are not read; the core backend no longer sends them. Allowlist 0.
#   hud_router      PackageRouter.of( called in src/hud (ARCH.5): the HUD reads the session through the contexts; the
#                   count starts at 2026-10-29's and ratchets down.
#   hud_director   CombatDirector named in src/hud (ARCH.20): the HUD takes its readers and the target through the contexts
#                   (and TargetState), not from a Node3D of the world; the count starts at 2026-10-30's and ratchets down.
#   kit_read        a file read on the loader's threads (ResourceLoader.load_threaded_request( / load_threaded_get() outside
#                   src/runtime/render/kit_load.gd (FEAT.154, 2026-10-29): KitLoad is the one reader of the kits' files, ahead of need
#                   and the sync fall back alike (tests/kit_load_smoke.gd holds the kits to KitLoad.scene()). src/ only; what
#                   is left is the bodies' rigs (RigPool), no kit's.
#   model_read      a model file read past KitLoad (PERF.11, 2026-12-04): `load(...) as PackedScene`, ResourceLoader.load(... as
#                   PackedScene, or the old ModelTextures.load_scene() (deleted). KitLoad.scene() counts each read, names a slow
#                   one and learns a cold one by area so it is read ahead next time; a read past it is a main-thread load no
#                   one sees. src/ only; what is left is the bodies' own files (PERF.12's figures) and NatureKit.geometry_of()
#                   (a worker's read of a bush's copies). Ratchets to 0.
#   command_sink    a line or package sent to MMapper by calling the link (`link.send_command(`, `_link.send_package`, also
#                   handed as a Callable): CommandSink is the one sender (ARCH.1, FEAT.147). Ratchets to 0.
#   link_driving    `.is_driving()` asked of the link: CommandSink.driving() is the one predicate (ARCH.1, FEAT.147). Not counted
#                   in the CommandSink nor in its definer, src/runtime/session/mume_link.gd. Ratchets to 0.
#   auto_note       the auto rule written outside the sink: `auto_commands.note(`, `commands.note_auto(`, or a feature's own
#                   `func note_auto(` (ARCH.1 step 5, FEAT.147): CommandSink.send_auto()/note_auto() writes the one Log line per
#                   automatic send. Not counted in the CommandSink. Allowlist 0.
#   mume_text       (ARCH.8, 2026-10-30) a handler of MUME's terminal text (a function named in MUME_TEXT_HANDLERS, or registered with
#                   `on_terminal(name)`) or a function of its own file it calls, reading the text with `contains(`, `begins_with(`,
#                   `ends_with(`, `match(`, `matchn(` or `RegEx.`: MUME's text is parsed in MMapper and arrives as a package. Counted
#                   per file, lines; the allowlist is today's, may only shrink, and "reasons" names for each file the MMapper package
#                   or ticket that retires it (the list: docs/current/session-and-protocol.md, "Interim text parsers"). src/ only.
#   terrain_literal  a set of water terrains written inline: `in ["WATER", "SHALLOW", ...]` with two or more of WATER, SHALLOW,
#                   RAPIDS, UNDERWATER (ARCH.6, 2026-10-31), src/ only. A set of terrain names is `Vocab.terrain(kind)`
#                   (data/vocab/terrain_kinds.json: water, water_and_under, water_still, open_water ...); a const list that
#                   cannot call Vocab is held to the file by tests/vocab_parity_smoke.gd, not counted here. What is left is a
#                   mixed list (water with CITY, HILLS ...) whose reason is in the allowlist. Ratchets down.
#   hud_colour_literal / hud_colour_const  a colour literal, and a HudStyle.TEXT-style constant (no palette change reaches it), in
#                   src/runtime/hud/ outside the palette's files and hud_style.gd (FEAT.236): a colour is a token. Ratchet to 0.
#   net_casts       (FIX.839, ADR 0223, 2026-12-03) a raw int( / float( / bool( on a package body's field in a reader
#                   (`payload`, `fields`, `given`, `incoming`, `reply` read with .get( or [ ), in src/runtime/session, hud,
#                   features and app: the decoder's shape table (ProtocolDecoder.SHAPES) types every field a reader reads, so
#                   these are safe today; a new one goes through the table or TypedRead instead. Starts at 2026-12-03's
#                   count and only falls.
#   forwarder (widened) also a one-line property proxy, `get: return other.member`, counted with the functions.
# The allowlist's optional "deadlines" ({kind: "YYYY-MM-DD"}): once the date has passed, a kind with any count left fails.
# The allowlist's "reasons" ({kind: {file: why}}) says why a count is kept; the test does not read it, a freeze keeps it.
# While the allowlist says "enforce": false, excesses are printed as "would fail" and the test passes; the plan's
# review turns it on.
#
# Strict typing (FEAT.379, ADR 0173): "typing" in the allowlist holds two ceilings that only fall, checked by
# check_typing(): `directory_rules_excluded`, the folders project.godot's debug/gdscript/warnings/directory_rules still
# exclude (0) from the five strict warnings (each conversion package takes one off and lowers it), and
# `unsafe_warning_ignores`, the @warning_ignore / @warning_ignore_start annotations naming one of the five in any .gd of
# src/, bake/, tools/, tests/, scenes/ and data/, each of which carries a one-line reason (a # comment on its own line or
# the line above). The five warnings must stay at Error (2). docs/current/plan-strict-typing-2026-11.md.
#
#   ./run.sh --headless --script tests/architecture_smoke.gd                (no map)
#   ./run.sh --headless --script tests/architecture_smoke.gd -- --freeze    (rewrite the allowlist from today)
#   ./run.sh --headless --script tests/architecture_smoke.gd -- --freeze=upward_edge   (only that kind; the rest kept)

const ALLOWLIST := "res://tests/architecture_allowlist.json"
const ROOTS: Array[String] = ["res://src", "res://bake", "res://tools"]
const LAYERS_FILE := "res://tests/architecture_layers.txt"
## The layers, lowest first: a file may name its own layer or a lower one.
const LAYERS: Array[String] = ["core", "launcher", "data", "map", "profile", "session", "ground", "render", "bodies", "rooms",
	"world", "features", "app", "demo"]
const UPWARD := "upward_edge"
const MISFILED := "misfiled"
const FORWARDER := "forwarder"
const MUME_TEXT := "mume_text"
const REACH := "private_reach"
## A property proxy: a one-line getter returning another object's member.
const PROXY := "^\\s*get:\\s*return\\s+[A-Za-z_]\\w*(?:\\.\\w+)+\\s*(?:#.*)?$"
## Names a wrapper of a container answers with its own member's (`func has(id): return _by_id.has(id)`): not a forwarder.
const CONTAINER_VERBS: Array[String] = ["has", "is_empty", "clear", "size"]

## The one file a kind belongs in, which is not counted for it: the protocol's names are written in Protocol, the
## layout order in LayoutPipeline, shared materials made in MaterialLibrary.
const OWNERS: Dictionary[String, String] = {
	"protocol": "res://src/runtime/session/protocol.gd",
	"load_order": "res://src/shared/map/layout_pipeline.gd",
	"material_new": "res://src/runtime/render/material_library.gd",
	"group_task": "res://src/shared/core/fan_out.gd",
	"add_task": "res://src/shared/core/workers.gd",
	"thread_new": "res://src/shared/core/workers.gd",
	"thread_id": "res://src/shared/core/threads.gd",
	"placement_y": "res://src/runtime/ground/placement.gd",
	"json_read": "res://src/shared/core/json_file.gd",
	"props_derive": "res://src/shared/map/room_props.gd",
	"json_write": "res://src/shared/core/json_file.gd",
	"file_write": "res://src/shared/core/atomic_file.gd",
	"profile_write": "res://src/runtime/profile/profile_store.gd",
	"bake_read": "res://src/shared/map/bake_folder.gd",
	"link_subscribe": "res://src/runtime/session/package_router.gd",
	"command_sink": "res://src/runtime/session/command_sink.gd",
	"link_driving": "res://src/runtime/session/command_sink.gd",
	"auto_note": "res://src/runtime/session/command_sink.gd",
	"kit_read": "res://src/runtime/render/kit_load.gd",
	"model_read": "res://src/runtime/render/kit_load.gd",
	"blocking_load": "res://src/runtime/render/kit_load.gd",
	"thread_pause": "res://src/runtime/core/worker_pause.gd",
	"window_internal": "res://src/runtime/world/map_window.gd",
	"session_parse": "res://src/runtime/session/session_state.gd", "package_gate": "res://src/runtime/session/session_state.gd",
	"fake_link": "res://src/runtime/session/offline_link.gd",
	"overlay_raw": "res://src/shared/map/map_overlay.gd",
	"item_classifier": "res://src/runtime/session/session_readers.gd",
	"session_time": "res://src/runtime/session/session_clock.gd",
	"regex_new": "res://src/shared/map/word_lists.gd",
	"net_casts": "res://src/runtime/session/protocol_decoder.gd",
	"audio_player": "res://src/runtime/audio/sound_engine.gd",
	"audio_server": "res://src/runtime/audio/sound_engine.gd",
}
## The directories a kind is counted in, where it is not counted everywhere under ROOTS.
const COUNTED_DIRS: Dictionary[String, Array] = {
	"json_read": ["res://src/"], "json_parse_string": ["res://src/"], "json_write": ["res://src/"], "file_write": ["res://src/"],
	"profile_write": ["res://src/"], "write_in_frame": ["res://src/runtime/"], "window_internal": ["res://src/"], "space_anchor": ["res://src/"],
	"gpu_readback": ["res://src/"], "kit_read": ["res://src/"], "model_read": ["res://src/"], "blocking_load": ["res://src/"], "thread_pause": ["res://src/"], "session_parse": ["res://src/"], "package_gate": ["res://src/"],
	"room_id": ["res://src/"],
	"audio_player": ["res://src/", "res://tools/"], "audio_server": ["res://src/", "res://tools/"],
	"mmapper_map_identity": ["res://src/", "res://tools/"],
	"hud_router": ["res://src/runtime/hud/"],
	"net_casts": ["res://src/runtime/session/", "res://src/runtime/hud/", "res://src/runtime/features/", "res://src/runtime/app/"],
	"hud_director": ["res://src/runtime/hud/"],
	"word_const": ["res://src/"], "terrain_literal": ["res://src/"], "regex_inline": ["res://src/"], "regex_new": ["res://src/"],
	"room_text": ["res://src/"],
	"retired_ring_plank": ["res://src/runtime/"], "retired_side_blobs": ["res://src/runtime/rooms/room_sides.gd"], "gem_seat": ["res://src/runtime/world/gem_stand.gd"], "retired_gem_prop": ["res://src/"],
	"retired_side_deciders": ["res://src/"],
	"surround_shell": ["res://src/runtime/world/instance_surround.gd", "res://src/runtime/world/surround_"],
	"reader_receive": ["res://tools/"],
	"tests_from_tools": ["res://tools/"],
	"tools_from_src": ["res://src/"],
	"room_meta": ["res://src/shared/rooms/", "res://src/runtime/rooms/"],
	"explorer_reach": ["res://src/runtime/app/"],
	"overlay_raw": ["res://src/"], "item_classifier": ["res://src/"], "link_map_match": ["res://src/"],
	"session_time": ["res://src/runtime/session/"],
	"hud_colour_literal": ["res://src/runtime/hud/"], "hud_colour_const": ["res://src/runtime/hud/"],
}
## The kinds that are counted in tests/ besides src/ and tools/ (the .gd files of FAMILY_ROOTS).
const TEST_KINDS: Array[String] = ["fake_link"]
## ARCH.13 (2026-10-29): the files that implement ground height, the only ones that may call the internals (TerrainFacts,
## RoomRelief, MapElevation, SpaceElevation, LandHeight, GroundField, LayoutLand ...): GroundHeight is the entry the rest asks. A
## file rule, not src/ground as a directory: a sibling there (road_facts, ground_edges ...) is counted like any caller, its
## count kept in the allowlist with a reason (ARCH.18 settled the directory: src/ground is the ground layer alone).
const HEIGHT_IMPL: Array = [
	"res://src/shared/map/height/ground_height.gd", "res://src/shared/map/height/terrain_facts.gd", "res://src/shared/map/height/room_relief.gd",
	"res://src/runtime/ground/land_height.gd", "res://src/shared/map/height/near_window.gd", "res://src/shared/map/height/relief_height.gd",
	"res://src/runtime/rooms/ground_field.gd", "res://src/shared/map/height/map_elevation.gd", "res://src/shared/map/height/space_elevation.gd",
	"res://src/shared/map/height/layout_land.gd",
	"res://src/runtime/world/figure_walk.gd",
]
## The directories a kind belongs in, whose files are not counted for it: the layout's heights are read freely where
## the layout and the ground are made.
const OWNER_DIRS: Dictionary[String, Array] = {
	"props_derive": ["res://tools/lib/props_dump.gd"],
	"explorer_reach": ["res://src/runtime/app/map_explorer.gd", "res://src/runtime/app/explorer_root.gd"],
	"height_source": HEIGHT_IMPL,
	"gpu_readback": ["res://src/runtime/core/gpu_readback.gd"],
	"write_in_frame": ["res://src/runtime/launcher/"],
	"link_driving": ["res://src/runtime/session/mume_link.gd"],
	"word_const": ["res://src/shared/map/rule_settings.gd", "res://src/shared/map/room_words.gd"],
	"regex_inline": ["res://src/shared/map/rule_settings.gd", "res://src/shared/map/room_words.gd", "res://src/shared/map/word_lists.gd"],
	"room_text": ["res://src/shared/map/room_words.gd"],
	"room_id": ["res://src/runtime/session/mume_link.gd", "res://src/shared/map/room_key.gd"],
	"hud_colour_literal": ["res://src/runtime/hud/ui_theme.gd", "res://src/runtime/hud/hud_palette.gd", "res://src/runtime/hud/hud_style.gd"],
}

## Where space_family is counted besides the .gd files under ROOTS: [root, the file endings counted there]; the
## historical one-off scripts (FAMILY_SKIPPED) are not.
const FAMILY_ROOTS: Array[Array] = [["res://bake", [".py"]], ["res://tools", [".py"]], ["res://tests", [".gd", ".py"]]]
const FAMILY_SKIPPED: String = "res://tools/place_by_hand/noc_"

const KINDS: Dictionary[String, String] = {
	"app_lookup": "\\bapp\\.(get|has_method|call|set)\\(",
	"app_in": "\"\\w+\"\\s+in\\s+app\\b",
	"app_untyped": "^\\s*var app\\s*(:\\s*Node\\b|=|:=|$)",
	"explorer_write": "\\b(?:explorer|app)\\.(?:current|body_room|body_confirmed|peeking)\\s*\\+?=[^=]",
	"explorer_reach": "\\bexplorer\\.|\\bMapExplorer\\b",
	# ARCH.7 (2026-11-01): the overlay's sections are read through its accessors, never `overlay.data["rooms"]`.
	"overlay_raw": "\\.data(?:\\[|\\.get\\()\\s*\"(?:rooms|terrain|regions|areas)\"",
	# ARCH.5: one ItemClassifier (a class_name: no alias const), SessionReaders.classifier(), handed through the contexts; MapMatch, not MumeLink, resolves a position.
	"item_classifier": "\\b(?:Item)?Classifier\\.new\\(|^\\s*const \\w*Classifier\\s*=\\s*preload\\(",
	"link_map_match": "\\bMumeLink\\.(?:resolve_room|map_notes)\\b|\\blink\\.map_(?:name|rooms|generation)\\b",
	# ARCH.5: the session's time is read from SessionClock, which a test moves; never the engine's Time.
	"session_time": "\\bTime\\.get_(?:ticks_msec|ticks_usec|unix_time_from_system)\\(",
	"static_var": "^\\s*static var\\b",
	"audio_player": "\\bAudio(?:StreamPlayer(?:2D|3D)?|Listener3D)\\.new\\(",
	"audio_server": "\\bAudioServer\\.(?:set_bus_|add_bus|remove_bus|move_bus|add_bus_effect|remove_bus_effect|set_bus_layout|lock|unlock)",
	"runtime_edge_deciders": "\\b(?:RoomBorders\\.build_natural_boundary|LowWallRun\\.build|RoomBands\\.build_band|RoomTrees\\.build_canopy_boundary)\\(",
	# ARCH.27 (2026-10-29): which thread a call is on is asked of Threads alone; Engine's meta is a global channel, counted.
	"thread_id": "\\bOS\\.get_(?:thread_caller|main_thread)_id\\(",
	"engine_meta": "\\bEngine\\.set_meta\\(",
	"ground_meta": "\\b(?:get|set|has|remove)_meta\\(\\s*\"(?:relief|land_edge|relief_scale|road_lines|land_spans|cell)\"",
	"room_meta": "\\bget_meta\\(\\s*\"",
	"placements_meta": "\\b(?:get|set|has|remove)_meta\\(\\s*&?\"placements\"",
	"material_new": "\\b(StandardMaterial3D|ShaderMaterial|ORMMaterial3D)\\.new\\(",
	"protocol": "\"(MMapper|Char|Room|Comm|Core|Event|Group|Game|External)\\.[A-Z]\\w+",
	"grid_const": "\\bMapRoomView\\.[A-Z][A-Z_0-9]+\\b",
	"load_order": "\\b(set_decks|SpaceRules\\.derive|seat_vertical|apply_spaces)\\(",
	# A group task outside FanOut skips its first-run guard (godot#124010, the start-up crash of 2026-10-01).
	"group_task": "\\bWorkerThreadPool\\.(add_group_task|wait_for_group_task_completion)\\(",
	# ARCH.23 (2026-10-29): GDScript reaches a pool thread or a thread of its own through Workers (src/shared/core/workers.gd,
	# which holds the first-run key); a call elsewhere is counted. A thread that runs no shared GDScript says so under "reasons".
	"add_task": "\\bWorkerThreadPool\\.add_task\\(",
	"thread_new": "\\bThread\\.new\\(",
	# Part B (2026-10-17): heights come from src/ground's GroundHeight alone. ARCH.13 (2026-10-29): a file rule (HEIGHT_IMPL),
	# LandHeight, GroundField (and their .new) are in it (in_room is GroundHeight's own room query, public).
	# Part C (2026-10-18): what stands on the land is placed by Placement.place() alone; a y written outside it is counted. What is left
	# is a part of a model in its own frame, a 2D control, an animation, or the relief-frame dressing of rooms the land does not hold.
	"placement_y": "\\b(?:position|origin)\\.y\\s*(?:=|\\+=|-=)(?!=)",
	"height_source": "\\b(?:(?:TerrainFacts|ReliefHeight|RoomRelief|MapElevation|MapTerrain|BridgeArch|LayoutLand|LandHeight|GroundField)\\.(?!inner_floors|see_through_floor)\\w*(?:height|lift|floor|elevation)\\w*\\(|(?:GroundField|LandHeight)\\.new\\(|\\.(?:floor_of|elevation_of|lift_of|same_lift|miniature_lift|surface_of|land_floor|frame_height|baked_heights|cell_mean|height_at)\\(|\\blifted\\.floors\\b)",
	# FEAT.154 (2026-10-29): a read back from the GPU goes through GpuReadback, which keeps and counts it.
	"gpu_readback": "\\.surface_get_arrays\\(|\\.append_from\\(|\\.generate_triangle_mesh\\(|(?<!\\))\\.get_faces\\(|\\bmesh_get_surface\\(|\\.get_image\\(\\)|\\.create_from\\(|\\bMeshDataTool\\b|\\b\\w*[Mm]esh\\)?\\.duplicate\\(|:\\s*(?:Array)?Mesh\\s*=\\s*[\\w.]+\\.duplicate\\(|\\.duplicate\\([^)]*\\)\\s+as\\s+(?:Array)?Mesh\\b|\\.get\\(&?\"_surfaces\"\\)",
	# FEAT.154 (2026-10-29): the kits' files are read on the loader's threads by KitLoad alone.
	"kit_read": "\\bResourceLoader\\.load_threaded_(?:request|get)\\(",
	# PERF.11 (2026-12-04): every model file is read through KitLoad.scene() (in src/).
	"model_read": "ModelTextures\\.load_scene\\(|(?:\\bResourceLoader\\.|[^_.A-Za-z0-9])load\\([^)]*\\)\\)?\\s*as\\s+PackedScene\\b",
	"thread_pause": "\\bOS\\.delay_(?:usec|msec)\\(",
	"blocking_load": "\\bload_threaded_get\\(|(?:\\bResourceLoader\\.|[^_.A-Za-z0-9])load\\(|\\bforce_sync\\(|\\bKitLoad\\.settle\\(|\\bKitLoad\\.mode\\s*=(?!=)",
	# ARCH.5 (2026-10-29): MMapper.Session.State is parsed once, by SessionState; a reader asks it, never the payload's `game`
	# or `upstream`. The HUD does not subscribe to the router itself (hud_router): what it reads comes through the contexts.
	"session_parse": "\\.get\\(\\s*\"(?:game|upstream)\"",
	"package_gate": "\\b(?:mapper_sends|sends_\\w+)\\(",
	# ARCH.12 (2026-10-29): the room a package names is read once, by MumeLink.server_id() and its helpers; a reader asks it, never
	# the payload's `serverId` or `externalId`. (The keys a room is named by are RoomKey's: its prefixes are written there.)
	"room_id": "\\.(?:get|has)\\(\\s*\"(?:serverId|externalId)\"|\\[\\s*\"(?:serverId|externalId)\"\\s*\\]",
	# ADR 0169 (2026-11-29): the client keys rooms by MUME's id alone; MMapper's map identity is not read.
	"mmapper_map_identity": "\"(?:externalId|mapLoaded|mapName|mapRooms|mapGeneration)\"",
	"hud_router": "\\bPackageRouter\\.of\\(",
	"hud_director": "\\bCombatDirector\\b",
	# R1 (2026-10-22): JSON files are read by JsonFile, the bake's documents and overrides by BakeFolder.
	"json_read": "JSON\\.parse_string\\(\\s*(?:FileAccess\\.get_file_as_string|\\w+\\.get_as_text)\\(|\\.parse\\(\\s*FileAccess\\.get_file_as_string\\(|\\.parse\\(\\s*FileAccess\\.get_file_as_bytes\\([^)]*\\)\\.get_string_from_utf8\\(",
	# FIX.822, ADR 0223 (2026-12-03): no JSON.parse_string on what came over the network; local files by path only.
	"json_parse_string": "\\bJSON\\.parse_string\\(",
	# ARCH.10 (2026-10-29): a JSON text written to a file (IoQueue.replace, AtomicFile.write_text, store_string of a stringify) goes
	# through JsonFile.write()/text(); what is left ratchets down.
	"json_write": "(?:IoQueue\\.replace|AtomicFile\\.write_text|\\.store_string)\\(.*JSON\\.stringify\\(",
	# ARCH.10 (2026-10-31): saved state is written whole through AtomicFile.write_text() (a temporary file moved into place).
	"file_write": "\\bFileAccess\\.open(?:_compressed)?\\(.*\\bFileAccess\\.(?:WRITE|READ_WRITE)\\b",
	# ARCH.10 (2026-10-31): a profile changes through ProfileStore's fields (set_field, set_field_now, set_discovery).
	"profile_write": "\\.save_profile\\(",
	"write_in_frame": "\\b(?:JsonFile\\.write|AtomicFile\\.write_(?:text|bytes))\\(",
	# R7 (2026-10-22): the link has one subscriber, PackageRouter; every reader registers with it.
	"link_subscribe": "\\b(?:package_received|terminal_output|position_changed|session_state_changed|protocol_error|channel_text|rooms_known|link_state_changed)\\.(?:connect|disconnect|is_connected)\\(|\\bconnect\\(\\s*\"(?:package_received|terminal_output|position_changed|session_state_changed|protocol_error|channel_text|rooms_known|link_state_changed)\"",
	# FEAT.83 step P (2026-10-22): a space's family is stored (`family`), never read from its id. The families are today's
	# id prefixes ("group:" left out: a group is no space, and the word is a chat channel's too).
	"space_family": "(?:begins_with|startswith)\\(\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora):(?:hand:)?[\"']|(?:get_slice\\(\":\",\\s*0\\)|split\\([\"']:[\"']\\)\\[0\\]|partition\\([\"']:[\"']\\)\\[0\\])\\s*(?:in|==|!=)\\s*(?:\\w+\\.)?(?:BUILT_SPACES|[(\\[]\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora)[\"'])|\\b(?:space|sid|frame)\\w*[\\])]?\\.(?:split\\([\"']:[\"']\\)\\[0\\]|get_slice\\(\":\",\\s*0\\))|\\b(?:space|sid|frame)\\w*[\"'\\])]*\\.(?:begins_with|startswith)\\(\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora)(?::(?:hand:)?)?[\"']",
	# FEAT.83 step 2 (2026-10-22): no room's record decides a space's frame; what reads the anchor's fields ratchets down.
	"space_anchor": "\\b(?:record|entered|_spaces\\[[^\\]]+\\])(?:\\.get\\(\\s*\"(?:anchor|entrance|way|side)\"|\\[\\s*\"(?:anchor|entrance|way|side)\"\\s*\\])",
	# ARCH.3 (2026-10-28): the state moves with the functions; a private of another object is not read from outside it.
	"private_reach": "\\b(?!self\\.|super\\.)[a-z]\\w*\\._[a-z]",
	# ARCH.14 (2026-10-29): the window's subsystems are reached through the window's own methods, not by name from outside, and a hook is handed its window, never fetched up the tree.
	"window_internal": "\\bwindow\\.(?:reach_preload|resting_pool|local_spaces|roofing|wall_fade)\\.|get_parent\\(\\) as MapWindow|\\.get_parent\\(\\)\\.get\\(",
	# ARCH.1 (2026-10-28, FEAT.147): one CommandSink sends to MMapper and answers whether the client is driving.
	"command_sink": "\\b_?link\\.send_(?:command|package)\\b",
	"link_driving": "\\.is_driving\\(\\)",
	# The auto rule is written once, in the sink (step 5): AutoCommands.note() reached directly, or through a wrapper
	# (a `note_auto` of a feature's own, Contexts.Commands.note_auto()). A feature asks sink.note_auto()/send_auto().
	"auto_note": "\\bauto_commands\\.note\\(|\\bcommands\\.note_auto\\(|\\bfunc note_auto\\(",
	# ARCH.25 (2026-10-29): the words a rule reads are RuleSettings members, read through RoomWords' one text.
	"terrain_literal": "\\bin \\[[^\\]]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^\\]]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^\\]]*\\]",
	"word_const": "^\\s*(?:static )?const [A-Z_]+: String = \"(?:\\(\\?i\\))?\\\\\\\\b",
	"regex_inline": "RegEx\\.create_from_string\\(",
	# ARCH.25 tail: no RegEx is compiled per call. WordLists.rx() is a word-list key's; WordLists.compiled() is any other pattern's,
	# made once. A user's own pattern being checked or a member made once at construction is the allowlist's, with its reason.
	"regex_new": "RegEx\\.new\\(",
	# FIX.839 (2026-12-03): a package body's fields are typed at the edge (ProtocolDecoder.SHAPES); raw casts on them only fall.
	"net_casts": "\\b(?:int|float|bool)\\(\\s*\\(?\\s*(?:payload|fields|given|incoming|reply)\\b\\s*(?:as\\s+Dictionary\\s*\\)\\s*)?(?:\\.get\\(|\\[)",
	"room_text": "get\\(\"name\", \"\"\\)\\) \\+ \"", "kit_side": "\\bkit_side\\(", "retired_side_blobs": "\\bShapeLibrary\\.make_sphere\\(", "gem_seat": "\\bPlacement\\.|\\bMapProps\\.seat\\(|\\bModelFooting\\.", "retired_gem_prop": "\\bamon_sul_crown_whole\\b",
	"retired_side_deciders": "\\b(?:RoomTrees\\.build_canopy_boundary|RoomDoors\\.dress_free_gate|CaveKit\\.free_gate_segments|free_gate)\\(|\\bRoomHedges\\.TOWERING\\b|\\b(?:OLD_SMALL|OLD_FACELESS|small_side|faces_miniature|old_builder|OLD_CITY|OLD_NO_BAKE|OLD_NONE)\\b",
	"retired_ring_plank": "\\bplank_door\\(|\\bPLANK_WALL\\b|\\bring_sides\\b|\\bLowWallRun\\.(?:build_gate|gate_of|gate_for)\\(|\\bPalisadeRing\\.(?:inside|baked)\\(|\\bring_across\\(|\\bbuild_wall_tower\\(|\\bWALL_TOWER\\b|\\bTown_Wall_(?:Stone_Module|Corner_Tower)\\b|\\b(?:HedgeRing|hedged_row|ringed_row)\\b",
	# ARCH.28 (2026-10-29): one headless harness. The link's stand-in is OfflineLink (`feed()` goes through MumeLink.receive, the
	# wire's JSON round trip), never a class of a tool's or a test's own; a tool feeds frames to the link, it does not call a
	# reader's receive() and copy PackageRouter's fan-out by hand; and a tool does not depend on tests/ (its helpers are in
	# tools/lib/headless_world.gd).
	"fake_link": "^\\s*(?:class\\s+\\w+\\s+)?extends\\s+MumeLink\\b",
	"reader_receive": "\\.receive\\(",
	"tests_from_tools": "res://tests/",
	"tools_from_src": "res://(?:tools|bake)/",
	"surround_shell": "\\bCaveShellFile\\b|\"shell\"\\s*:",
	# BAKE.1 (2026-10-28): every bake file and override through BakeFolder; the names come from world.json (bake_read_pattern()).
	"props_ahead": "\\b(?:derive_ahead|_derive_ahead|derived_ahead|ahead_usec|_derived_lock|_derived_generation|_ahead_(?:lock|done|asked|queue|task|catalogue))\\b",
	"props_derive": "\\bRoomProps\\.derive\\(",
	"props_old_layer": "readings_props",
	"props_derived": "\\b\\w*overlay\\w*\\.derived\\(",
	"bake_read": "",
	# FEAT.236 (2026-11-12): Color(0.1, / Color("#.. / Color8( / Color.WHITE / "#rrggbb" in markup; HudStyle.TEXT, .DIM ...
	"hud_colour_literal": "\\bColor\\.(?:html|from_hsv|from_string|hex)\\(|\\bColor8?\\(\\s*(?:[-+]?\\.?[0-9]|\"#?[0-9A-Fa-f]{3,8}\")|\\bColor\\.[A-Z][A-Z_]*\\b|#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?\\b",
	"hud_colour_const": "\\bHudStyle\\.(?:GROUND|DENSE|EDGE|TEXT|DIM|TITLE|WARNING|DANGER|ACCENT|SOFT|FAINT)\\b",
}

var failed: bool = false
## Path (res://) -> layer, for every mapped file under src/; filled by count_upward().
var layer_of: Dictionary[String, String] = {}
## Layer -> lines "file: Name (layer), ..." of its upward edges, for the report.
var upward_report: Dictionary[String, PackedStringArray] = {}
## src/ files the layer map leaves out.
var unmapped: PackedStringArray = []
## Kind -> path -> [[line number, text], ...]: where a file's count comes from (an upward edge: the first naming line).
var where: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var counts: Dictionary = count_all()
	check_bake_read()
	check_typing()
	var layers_read: bool = count_upward(counts)
	count_forwarders(counts)
	count_mume_text(counts)
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--freeze" or argument.begins_with("--freeze="):
			check(freeze(counts, argument.trim_prefix("--freeze").trim_prefix("=")), "froze %s" % ALLOWLIST)
			end_test(1 if failed else 0)
			return
	var allowed: Dictionary = read_allowlist()
	check(not allowed.is_empty(), "the allowlist %s reads" % ALLOWLIST)
	if allowed.is_empty():
		end_test(1)
		return
	check(layers_read, "the layer map %s reads" % LAYERS_FILE)
	check(unmapped.is_empty(), "every src/ file has a layer%s" % ("" if unmapped.is_empty() else
		" (add these to %s):\n    %s" % [LAYERS_FILE, "\n    ".join(unmapped)]))
	var enforce: bool = allowed.get("enforce", false)
	var limits: Dictionary = allowed.get("counts", {})
	var late: PackedStringArray = []
	var today: String = Time.get_date_string_from_system()
	for kind: String in (allowed.get("deadlines", {}) as Dictionary):
		if str(allowed["deadlines"][kind]) < today and not (counts.get(kind, {}) as Dictionary).is_empty():
			late.append("%s: deadline %s has passed with %d files left" % [kind, allowed["deadlines"][kind], (counts[kind] as Dictionary).size()])
	var over: PackedStringArray = []
	var under: PackedStringArray = []
	for kind: String in kinds():
		var limit: Dictionary = limits.get(kind, {})
		var found: Dictionary = counts[kind]
		var total := 0
		for file: String in found:
			total += int(found[file])
			var most := int(limit.get(file, 0))
			if int(found[file]) > most:
				over.append("%s %s: %d, allowed %d\n%s" % [kind, file, found[file], most, said_where(kind, file, int(found[file]), most)])
		for file: String in limit:
			if int(found.get(file, 0)) < int(limit[file]):
				under.append("%s %s: %d, allowed %d (lower it: %s)" % [kind, file, found.get(file, 0), limit[file],
					allowlist_change(kind, file, int(limit[file]), int(found.get(file, 0)))])
		print("  %s: %d in %d files" % [kind, total, found.size()])
	print("  upward edges by layer (file: what it names, of which layer):")
	for layer: String in LAYERS:
		for line: String in upward_report.get(layer, PackedStringArray()):
			print("    %-8s %s" % [layer, line])
	for line: String in under:
		print("  below: " + line)
	var tested: PackedStringArray = BakeSteps.on_tests()
	check(tested.is_empty(), "no Godot step of the bake preloads res://tests/ (BAKE.19, BakeLoad)%s" % ("" if tested.is_empty() else ":\n    " + "\n    ".join(tested)))
	var unreasoned: PackedStringArray = []
	var reasons: Dictionary = allowed.get("reasons", {})
	for file: String in (counts["static_var"] as Dictionary):
		if not (reasons.get("static_var", {}) as Dictionary).has(file):
			unreasoned.append(file)
	check(unreasoned.is_empty(), "every file with a static var says why under reasons.static_var (ARCH.27)%s" % ("" if unreasoned.is_empty() else
		":\n    " + "\n    ".join(unreasoned)))
	check(late.is_empty(), "no kind past its deadline%s" % ("" if late.is_empty() else ":\n    " + "\n    ".join(late)))
	if enforce:
		check(over.is_empty(), "no file over its allowance%s" % ("" if over.is_empty() else ":\n    " + "\n    ".join(over)))
	else:
		for line: String in over:
			print("  would fail (not enforced yet): " + line)
		check(true, "counted (not enforced yet; %d over)" % over.size())
	end_test(1 if failed else 0)

## The strict-typing warnings (FEAT.379), as the head says: at Error, the exclusions and the unsafe ignores only fall.
const TYPING_WARNINGS: Array[String] = ["untyped_declaration", "unsafe_property_access", "unsafe_method_access",
	"unsafe_cast", "unsafe_call_argument"]
const TYPING_ROOTS: Array[String] = ["res://src", "res://bake", "res://tools", "res://tests", "res://scenes", "res://data"]

func check_typing() -> void:
	var ceilings: Dictionary = (read_allowlist().get("typing", {}) as Dictionary)
	check(not ceilings.is_empty(), "the allowlist holds the typing ceilings (\"typing\")")
	for warning: String in TYPING_WARNINGS:
		var level: int = int(ProjectSettings.get_setting("debug/gdscript/warnings/" + warning, 1))
		check(level == 2, "project.godot holds %s at Error (2), not %d" % [warning, level])
	var rules: Dictionary = ProjectSettings.get_setting("debug/gdscript/warnings/directory_rules", {})
	var excluded: PackedStringArray = []
	for folder: String in rules:
		if int(rules[folder]) == 0:
			excluded.append(folder)
	var most_excluded: int = int(ceilings.get("directory_rules_excluded", 0))
	check(excluded.size() <= most_excluded, "directory_rules exclude %d folders, at most %d (typing.directory_rules_excluded only falls)%s" % [
		excluded.size(), most_excluded, "" if excluded.size() <= most_excluded else ":\n    " + "\n    ".join(excluded)])
	if excluded.size() < most_excluded:
		print("  below: typing.directory_rules_excluded: %d, allowed %d (lower it)" % [excluded.size(), most_excluded])
	var ignore := RegEx.create_from_string("@warning_ignore(?:_start)?\\s*\\(([^)]*)\\)")
	var ignores: PackedStringArray = []
	var reasonless: PackedStringArray = []
	for path: String in typing_scripts():
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in range(lines.size()):
			var found: RegExMatch = ignore.search(lines[index])
			if found == null or lines[index].strip_edges().begins_with("#"):
				continue
			if not TYPING_WARNINGS.any(func(warning: String) -> bool: return found.get_string(1).contains(warning)):
				continue
			var at: String = "%s:%d" % [path.trim_prefix("res://"), index + 1]
			ignores.append(at)
			var same_line: bool = lines[index].substr(found.get_end()).contains("#")
			var above: bool = index > 0 and lines[index - 1].strip_edges().begins_with("#") and lines[index - 1].strip_edges().length() > 2
			if not same_line and not above:
				reasonless.append(at)
	var most_ignores: int = int(ceilings.get("unsafe_warning_ignores", 0))
	check(ignores.size() <= most_ignores, "%d @warning_ignore of a strict warning, at most %d (typing.unsafe_warning_ignores only falls)%s" % [
		ignores.size(), most_ignores, "" if ignores.size() <= most_ignores else ":\n    " + "\n    ".join(ignores)])
	if ignores.size() < most_ignores:
		print("  below: typing.unsafe_warning_ignores: %d, allowed %d (lower it)" % [ignores.size(), most_ignores])
	check(reasonless.is_empty(), "every @warning_ignore of a strict warning carries a one-line reason (a # comment on it or above)%s" % (
		"" if reasonless.is_empty() else ":\n    " + "\n    ".join(reasonless)))
	print("  typing: %d folders excluded, %d unsafe @warning_ignore" % [excluded.size(), ignores.size()])

func typing_scripts() -> PackedStringArray:
	var found: PackedStringArray = []
	var pending: Array[String] = TYPING_ROOTS.duplicate()
	while not pending.is_empty():
		var directory: String = pending.pop_back()
		if not DirAccess.dir_exists_absolute(directory):
			continue
		for name: String in DirAccess.get_directories_at(directory):
			if not name.begins_with("."):
				pending.append(directory.path_join(name))
		for name: String in DirAccess.get_files_at(directory):
			if name.ends_with(".gd"):
				found.append(directory.path_join(name))
	found.sort()
	return found

func note_where(kind: String, path: String, number: int, line: String) -> void:
	if not where.has(kind):
		where[kind] = {}
	if not (where[kind] as Dictionary).has(path):
		where[kind][path] = []
	(where[kind][path] as Array).append([number, line.strip_edges().left(140)])

## For a file over its allowance: the file:line of each new occurrence (the lines the working tree adds to origin/main,
## asked of git; every occurrence where git has none to name, as on main itself after the landing), and the one line
## of the allowlist to change should the occurrence have to stay.
func said_where(kind: String, file: String, count: int, allowed: int) -> String:
	var hits: Array = (where.get(kind, {}) as Dictionary).get(file, [])
	var added: Dictionary = added_lines(file)
	var fresh: Array = hits.filter(func(hit: Array) -> bool: return added.has(int(hit[0])))
	var lines: PackedStringArray = []
	if not fresh.is_empty():
		lines.append("        new against origin/main (%d of the %d):" % [fresh.size(), hits.size()])
	else:
		lines.append("        every occurrence (git names none of them as new against origin/main; %d more than allowed):" % (count - allowed))
	for hit: Array in (fresh if not fresh.is_empty() else hits):
		lines.append("          %s:%d: %s" % [file.trim_prefix("res://"), int(hit[0]), hit[1]])
	lines.append("        take it out (docs/current/architecture.md has what to use instead); or, should it have to stay, %s, with its reason under \"reasons\"" % allowlist_change(kind, file, allowed, count))
	return "\n".join(lines)

## The line numbers of `file` that the working tree has and origin/main has not; empty where git cannot say.
func added_lines(file: String) -> Dictionary:
	var output: Array = []
	var added: Dictionary = {}
	if OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "diff", "-U0", "origin/main", "--", file.trim_prefix("res://")], output) != 0:
		return added
	var hunk := RegEx.create_from_string("(?m)^@@ -\\d+(?:,\\d+)? \\+(\\d+)(?:,(\\d+))? @@")
	for found: RegExMatch in hunk.search_all(str(output[0]) if not output.is_empty() else ""):
		var first: int = int(found.get_string(1))
		var many: int = int(found.get_string(2)) if not found.get_string(2).is_empty() else 1
		for number: int in range(first, first + many):
			added[number] = true
	return added

## The change to the allowlist, by its file and line: `tests/architecture_allowlist.json:57: "res://src/x.gd": 2 -> 3`.
func allowlist_change(kind: String, file: String, from: int, to: int) -> String:
	var name: String = ALLOWLIST.trim_prefix("res://")
	var lines: PackedStringArray = FileAccess.get_file_as_string(ALLOWLIST).split("\n")
	var in_counts: bool = false
	var kind_line: int = 0
	for index: int in range(lines.size()):
		var line: String = lines[index].strip_edges()
		if line.begins_with("\"counts\""):
			in_counts = true
		elif line.begins_with("\"reasons\""):
			break
		elif in_counts and kind_line == 0 and line.begins_with("\"%s\": {" % kind):
			kind_line = index + 1
		elif in_counts and kind_line > 0 and line.begins_with("\"%s\":" % file):
			return "%s:%d: \"%s\": %d -> %s" % [name, index + 1, file, from, str(to) if to > 0 else "(remove the line)"]
		elif in_counts and kind_line > 0 and line.begins_with("}"):
			break
	return "%s:%d: under \"%s\" add  \"%s\": %d" % [name, kind_line, kind, file, to]

## Every kind the allowlist holds: the line patterns, then the upward edges.
func kinds() -> Array[String]:
	var all: Array[String] = []
	all.assign(KINDS.keys())
	all.append(UPWARD)
	all.append(MISFILED)
	all.append(FORWARDER)
	all.append(MUME_TEXT)
	return all

## The functions that read MUME's terminal text, by name: the handlers a reader registers with the router, or that the session's one
## terminal handler calls. A handler registered as `on_terminal(name)` is added from the file's own text.
const MUME_TEXT_HANDLERS: Array[String] = ["output_received", "heard", "hear_text",
	"on_terminal_output", "on_output", "take_line", "match_line"]
## What reads prose: a substring or prefix test, a glob, or a RegEx.
const MUME_TEXT_READS: String = "\\.(?:contains|begins_with|ends_with|match|matchn)\\(|\\bRegEx\\."

## Adds counts[MUME_TEXT] (ARCH.8): per src/ file, the lines in a terminal-text handler, or a function of the same file it calls
## (followed through the file), that read the text as prose (MUME_TEXT_READS). The handler and callee names are by name inside one
## file, which is how every interim parser is written today; a call into another file is not followed.
func count_mume_text(counts: Dictionary) -> void:
	counts[MUME_TEXT] = {}
	var head := RegEx.create_from_string("^(\\s*)(?:static\\s+)?func\\s+(\\w+)\\s*\\(")
	var registered := RegEx.create_from_string("\\bon_terminal\\(\\s*(?:\\w+\\.)?(\\w+)\\s*\\)")
	var reads := RegEx.create_from_string(MUME_TEXT_READS)
	for path: String in scripts():
		if not path.begins_with("res://src/"):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		var lines: PackedStringArray = text.split("\n")
		# name -> [first line index, last line index (exclusive)] of each function's body.
		var spans: Dictionary[String, Array] = {}
		var open_name: String = ""
		var open_at: int = 0
		var open_indent: int = 0
		for index: int in range(lines.size() + 1):
			var line: String = lines[index] if index < lines.size() else ""
			var trimmed: String = line.strip_edges()
			var found: RegExMatch = head.search(line) if index < lines.size() else null
			var indent: int = line.length() - line.lstrip(" \t").length()
			if not open_name.is_empty() and (index == lines.size() or (not trimmed.is_empty() and not trimmed.begins_with("#") and indent <= open_indent)):
				spans[open_name] = [open_at, index]
				open_name = ""
			if found != null:
				open_name = found.get_string(2)
				open_at = index
				open_indent = found.get_string(1).length()
		var roots: Array[String] = []
		for name: String in MUME_TEXT_HANDLERS:
			if spans.has(name):
				roots.append(name)
		for found: RegExMatch in registered.search_all(text):
			if spans.has(found.get_string(1)) and not found.get_string(1) in roots:
				roots.append(found.get_string(1))
		var reach: Dictionary[String, bool] = {}
		var queue: Array[String] = roots.duplicate()
		while not queue.is_empty():
			var name: String = queue.pop_back()
			if reach.has(name):
				continue
			reach[name] = true
			var span: Array = spans[name]
			for index: int in range(int(span[0]) + 1, int(span[1])):
				if lines[index].strip_edges().begins_with("#"):
					continue
				for other: String in spans:
					if not reach.has(other) and lines[index].contains(other + "("):
						queue.append(other)
		for name: String in reach:
			var span: Array = spans[name]
			for index: int in range(int(span[0]), int(span[1])):
				if lines[index].strip_edges().begins_with("#") or reads.search(lines[index]) == null:
					continue
				counts[MUME_TEXT][path] = int(counts[MUME_TEXT].get(path, 0)) + 1
				note_where(MUME_TEXT, path, index + 1, lines[index])

## Adds counts[FORWARDER]: per file, the functions whose body is a single statement, a call (with or without return) of
## `something.<own name>(...)` on another object. Comments and blank lines inside the body do not count as statements.
func count_forwarders(counts: Dictionary) -> void:
	counts[FORWARDER] = {}
	var proxy := RegEx.create_from_string(PROXY)
	var head := RegEx.create_from_string("^(\\s*)(?:static\\s+)?func\\s+(\\w+)\\s*\\(.*\\)\\s*(?:->\\s*[^:]+)?:\\s*(.*)$")
	for path: String in scripts():
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		var index := 0
		while index < lines.size():
			if proxy.search(lines[index]) != null:
				counts[FORWARDER][path] = int(counts[FORWARDER].get(path, 0)) + 1
				note_where(FORWARDER, path, index + 1, lines[index])
			var found: RegExMatch = head.search(lines[index])
			index += 1
			if found == null or found.get_string(2).begins_with("_") or found.get_string(2) in CONTAINER_VERBS:
				continue
			var indent: int = found.get_string(1).length()
			var name: String = found.get_string(2)
			var body: PackedStringArray = []
			var inline: String = found.get_string(3).strip_edges()
			if not inline.is_empty() and not inline.begins_with("#"):
				body.append(inline)
			var next := index
			while next < lines.size():
				var text: String = lines[next]
				var trimmed: String = text.strip_edges()
				if not trimmed.is_empty() and not trimmed.begins_with("#"):
					if text.length() - text.lstrip(" \t").length() <= indent:
						break
					body.append(trimmed)
				next += 1
			if body.size() != 1:
				continue
			var call := RegEx.create_from_string("^(?:return\\s+)?(?!super\\.)[A-Za-z_][\\w]*(?:\\.\\w+)*\\.%s\\(.*\\)$" % name)
			if call.search(body[0]) != null and ArchText.is_one_call(body[0], name):
				counts[FORWARDER][path] = int(counts[FORWARDER].get(path, 0)) + 1
				note_where(FORWARDER, path, index, lines[index - 1])

## kind -> { res path -> count } over every .gd file under ROOTS, code lines only.
func count_all() -> Dictionary:
	var patterns: Dictionary[String, RegEx] = {}
	for kind: String in KINDS:
		patterns[kind] = RegEx.create_from_string(KINDS[kind] if kind != "bake_read" else bake_read_pattern())
	var counts: Dictionary = {}
	for kind: String in KINDS:
		counts[kind] = {}
	for path: String in scripts() + family_files():
		var text := FileAccess.get_file_as_string(path)
		var number := 0
		# A file of FAMILY_ROOTS is counted for space_family alone (and its .gd files for private_reach).
		var family_only: bool = not path.begins_with("res://src/") and not (path.begins_with("res://tools/") and path.ends_with(".gd"))
		for line: String in text.split("\n"):
			number += 1
			if line.strip_edges().begins_with("#"):
				continue
			for kind: String in KINDS:
				if family_only and kind != "space_family" and not (kind == REACH and path.ends_with(".gd")) \
						and not (kind in TEST_KINDS and path.begins_with("res://tests/") and path.ends_with(".gd")):
					continue
				if OWNERS.get(kind, "") == path:
					continue
				if (OWNER_DIRS.get(kind, []) as Array).any(func(dir: String) -> bool: return path.begins_with(dir)):
					continue
				if COUNTED_DIRS.has(kind) and not (COUNTED_DIRS[kind] as Array).any(func(dir: String) -> bool: return path.begins_with(dir)):
					continue
				var hits := patterns[kind].search_all(line).size()
				if hits > 0:
					counts[kind][path] = int(counts[kind].get(path, 0)) + hits
					note_where(kind, path, number, line)
	return counts

## The bake_read pattern (see the head): the bake's file names (BakeFolder.baked_names() of data/world/world.json, NAMED alone
## where it is not there), its folder's literal, and any MUME_ environment variable but MUME_MAP.
static func bake_read_pattern(world: Variant = null) -> String:
	if world == null:
		world = BakeFolder.read_world(BakeFolder.world_path(BakeFolder.DATA))
	var names: PackedStringArray = []
	for name: String in BakeFolder.baked_names(world):
		names.append(ArchText.regex_escape(name))
	var any: String = "|".join(names)
	return "path_join\\(\\s*\"(?:%s)\"\\s*\\)|\"res://data/world(?:/(?:%s))?\"|get_environment\\(\\s*\"(?!MUME_MAP\")(?:MUME_\\w*|INDEMMA_HEIGHTS)\"\\s*\\)" % [any, any]

## The bake_read pattern catches a second reader of the bake (BAKE.1's acceptance): a new path_join("water.json"), the folder's
## literal, an override read outside BakeFolder; and leaves data/world's other files and map.conf's map alone.
func check_bake_read() -> void:
	var rx := RegEx.create_from_string(bake_read_pattern())
	for line: String in ['var doc: String = folder.path_join("water.json")', 'trial.path_join("ledges.json")', 'path_join("heights.json")',
			'folder.path_join("surface_mask.bin")', 'const DIR := "res://data/world"', '"res://data/world/world.json"',
			'OS.get_environment("MUME_WATER")', 'OS.get_environment("MUME_WORLD_FINE")', 'OS.get_environment("MUME_SOMETHING_NEW")', 'OS.get_environment("INDEMMA_HEIGHTS")']:
		check(rx.search(line) != null, "bake_read counts %s" % line)
	for line: String in ['"res://data/world/exits.json"', '"res://data/world/readings/scout"', 'OS.get_environment("MUME_MAP")',
			'OS.get_environment("INDEMMA_TIMEOUT")', 'spec.get("file", "water.json")']:
		check(rx.search(line) == null, "bake_read leaves %s alone" % line)

## Adds counts[UPWARD]: per src/ file, how many files of a higher layer it names. False when the layer map
## does not read.
func count_upward(counts: Dictionary) -> bool:
	counts[UPWARD] = {}
	counts[MISFILED] = {}
	var exact: Dictionary[String, String] = {}
	var globs: Array[PackedStringArray] = []
	if not FileAccess.file_exists(LAYERS_FILE):
		return false
	for raw: String in FileAccess.get_file_as_string(LAYERS_FILE).split("\n"):
		var line := raw.get_slice("#", 0).strip_edges()
		if line.is_empty():
			continue
		var parts := line.split(" ", false)
		if parts.size() != 2 or not parts[1] in LAYERS:
			push_error("architecture_smoke: bad line in %s: %s" % [LAYERS_FILE, raw])
			return false
		if "*" in parts[0]:
			globs.append(parts)
		else:
			exact["res://" + parts[0]] = parts[1]
	# The source of every file under src/, its class_name, and its layer.
	var sources: Dictionary[String, String] = {}
	var owner_of: Dictionary[String, String] = {}
	var class_rx := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for path: String in scripts():
		if not path.begins_with("res://src/"):
			continue
		sources[path] = FileAccess.get_file_as_string(path)
		var named := class_rx.search(sources[path])
		if named != null:
			owner_of[named.get_string(1)] = path
		var layer: String = exact.get(path, "")
		if layer.is_empty():
			for glob: PackedStringArray in globs:
				if path.trim_prefix("res://").match(glob[0]):
					layer = glob[1]
					break
		if layer.is_empty():
			unmapped.append(path.trim_prefix("res://"))
		else:
			layer_of[path] = layer
			var steps: PackedStringArray = path.trim_prefix("res://src/").split("/")  # directory = layer (ARCH.18)
			var folder_glob: String = "src/%s/*" % steps[0] if steps.size() < 3 or not steps[0] in ["shared", "runtime", "bake"] else "src/%s/%s/*" % [steps[0], steps[1]]  # ARCH.22b: src/<top>/<layer>/*
			var directory_layer: String = ""
			for glob: PackedStringArray in globs:
				if steps.size() > 1 and glob[0] == folder_glob:
					directory_layer = glob[1]
			if directory_layer != layer: counts[MISFILED][path] = 1
	# Comments go first (a string's text is kept, so a # inside one is not taken for a comment), then strings, so
	# a name in either is not an edge; preload paths are read before the strings go.
	var comment_rx := RegEx.create_from_string("(?m)(\"(?:[^\"\\\\]|\\\\.)*\")|#.*$")
	var string_rx := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	var preload_rx := RegEx.create_from_string("preload\\(\"(res://[^\"]+\\.gd)\"\\)")
	var word_rx := RegEx.create_from_string("\\w+")
	for path: String in sources:
		if not layer_of.has(path):
			continue
		var rank := LAYERS.find(layer_of[path])
		var text := sources[path]
		var code := ""
		var at := 0
		for found: RegExMatch in comment_rx.search_all(text):
			code += text.substr(at, found.get_start() - at) + found.get_string(1)
			at = found.get_end()
		code += text.substr(at)
		# target file -> the name it is reached by.
		var targets: Dictionary[String, String] = {}
		for found: RegExMatch in preload_rx.search_all(code):
			targets[found.get_string(1)] = found.get_string(1).get_file()
		var words: Dictionary[String, bool] = {}
		for found: RegExMatch in word_rx.search_all(string_rx.sub(code, "", true)):
			words[found.get_string()] = true
		for name: String in owner_of:
			if words.has(name):
				targets[owner_of[name]] = name
		var names: PackedStringArray = []
		for target: String in targets:
			if target == path or not layer_of.has(target):
				continue
			if LAYERS.find(layer_of[target]) > rank:
				names.append("%s (%s)" % [targets[target], layer_of[target]])
		if names.is_empty():
			continue
		names.sort()
		counts[UPWARD][path] = names.size()
		var source_lines: PackedStringArray = text.split("\n")
		for target: String in targets:
			if target == path or not layer_of.has(target) or LAYERS.find(layer_of[target]) <= rank:
				continue
			var word_at := RegEx.create_from_string("\\b%s\\b" % targets[target].replace(".", "\\."))
			for index: int in range(source_lines.size()):
				if not source_lines[index].strip_edges().begins_with("#") and word_at.search(source_lines[index]) != null:
					note_where(UPWARD, path, index + 1, "%s (%s)  |  %s" % [targets[target], layer_of[target], source_lines[index].strip_edges()])
					break
		if not upward_report.has(layer_of[path]):
			upward_report[layer_of[path]] = PackedStringArray()
		upward_report[layer_of[path]].append("%s: %s" % [path.trim_prefix("res://"), ", ".join(names)])
	for layer: String in upward_report:
		upward_report[layer].sort()
	return true

func scripts() -> PackedStringArray:
	var found: PackedStringArray = []
	var pending: Array[String] = ROOTS.duplicate()
	while not pending.is_empty():
		var directory: String = pending.pop_back()
		for name: String in DirAccess.get_directories_at(directory):
			pending.append(directory.path_join(name))
		for name: String in DirAccess.get_files_at(directory):
			if name.ends_with(".gd"):
				found.append(directory.path_join(name))
	found.sort()
	return found

## The files besides scripts() the space_family kind is counted in (FAMILY_ROOTS), sorted.
func family_files() -> PackedStringArray:
	var found: PackedStringArray = []
	for root: Array in FAMILY_ROOTS:
		var pending: Array[String] = [str(root[0])]
		while not pending.is_empty():
			var directory: String = pending.pop_back()
			for name: String in DirAccess.get_directories_at(directory):
				pending.append(directory.path_join(name))
			for name: String in DirAccess.get_files_at(directory):
				var path: String = directory.path_join(name)
				if (root[1] as Array).any(func(ending: String) -> bool: return name.ends_with(ending)) and not path.begins_with(FAMILY_SKIPPED):
					found.append(path)
	found.sort()
	return found

func read_allowlist() -> Dictionary:
	if not FileAccess.file_exists(ALLOWLIST):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ALLOWLIST))
	return parsed if parsed is Dictionary else {}

## Writes today's counts as the allowlist, keeping its "enforce" setting. With a kind (--freeze=upward_edge) only that
## kind is rewritten, and every other kind, the date and the rest stay exactly as they are.
func freeze(counts: Dictionary, only: String = "") -> bool:
	var previous: Dictionary = read_allowlist()
	if not only.is_empty() and not only in kinds():
		push_error("architecture_smoke: no kind %s to freeze" % only)
		return false
	var previous_counts: Dictionary = previous.get("counts", {})
	var sorted_counts: Dictionary = {}
	for kind: String in kinds():
		# JSON reads numbers as floats; they are written back as the ints they are.
		var source: Dictionary = counts[kind] if only.is_empty() or kind == only else previous_counts.get(kind, {})
		var files: Array = source.keys()
		if only.is_empty() or kind == only:
			files.sort()
		var per: Dictionary = {}
		for file: String in files:
			per[file] = int(source[file])
		sorted_counts[kind] = per
	var out := {
		"about": "Frozen counts for tests/architecture_smoke.gd; they only go down. Re-freeze with -- --freeze.",
		"frozen": Time.get_date_string_from_system() if only.is_empty() else previous.get("frozen", ""),
		"enforce": previous.get("enforce", false),
		"counts": sorted_counts,
	}
	if previous.has("deadlines"):
		out["deadlines"] = previous["deadlines"]
	if previous.has("reasons"):
		out["reasons"] = previous["reasons"]
	if previous.has("typing"):
		out["typing"] = previous["typing"]
	var file := FileAccess.open(ProjectSettings.globalize_path(ALLOWLIST), FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "\t", false) + "\n")
	file.close()
	print("architecture_smoke: froze %s%s" % [ALLOWLIST, "" if only.is_empty() else " (%s only)" % only])
	return true
