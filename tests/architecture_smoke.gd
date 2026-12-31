# tier: fast
extends "res://tests/test_support.gd"

const BakeSteps = preload("res://tests/architecture_bake_steps.gd")
const ArchText = preload("res://tests/architecture_text.gd")

const ALLOWLIST := "res://tests/architecture_allowlist.json"
const ROOTS: Array[String] = ["res://src", "res://bake", "res://tools"]
const LAYERS_FILE := "res://tests/architecture_layers.txt"
const LAYERS: Array[String] = ["core", "launcher", "data", "map", "profile", "session", "ground", "render", "bodies", "rooms",
	"world", "features", "app", "demo"]
const UPWARD := "upward_edge"
const MISFILED := "misfiled"
const FORWARDER := "forwarder"
const MUME_TEXT := "mume_text"
const REACH := "private_reach"
const SPLIT := "split_edge"
const SPLIT_SIDES: Array[Array] = [["res://src/", "res://bake/"], ["res://bake/", "res://src/runtime/"]]
const PROXY := "^\\s*get:\\s*return\\s+[A-Za-z_]\\w*(?:\\.\\w+)+\\s*(?:#.*)?$"
const CONTAINER_VERBS: Array[String] = ["has", "is_empty", "clear", "size"]

const OWNERS: Dictionary[String, String] = {
	"protocol": "res://src/runtime/session/protocol.gd",
	"load_order": "res://tools/found_gd/layout/layout_pipeline.gd",
	"material_new": "res://src/runtime/render/material_library.gd",
	"group_task": "res://src/shared/core/fan_out.gd",
	"add_task": "res://src/shared/core/workers.gd",
	"thread_new": "res://src/shared/core/workers.gd",
	"thread_id": "res://src/shared/core/threads.gd",
	"placement_y": "res://src/runtime/ground/placement.gd",
	"json_read": "res://src/shared/core/json_file.gd",
	"props_derive": "res://tools/found_gd/rooms/room_props.gd",
	"json_write": "res://src/shared/core/json_file.gd",
	"file_write": "res://src/shared/core/atomic_file.gd",
	"profile_write": "res://src/runtime/profile/profile_store.gd",
	"bake_read": "res://src/shared/map/bake_folder.gd",
	"map_bake_read": "res://src/shared/map/bake_folder.gd",
	"link_subscribe": "res://src/runtime/session/package_router.gd",
	"command_sink": "res://src/runtime/session/command_sink.gd",
	"link_driving": "res://src/runtime/session/command_sink.gd",
	"auto_note": "res://src/runtime/session/command_sink.gd",
	"kit_read": "res://src/runtime/render/kit_load.gd",
	"load_finish": "res://src/runtime/app/map_explorer.gd",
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
	"discovery_reach": "res://src/runtime/profile/discovery_policy.gd",
	"discovery_swap": "res://src/runtime/profile/discovery_policy.gd",
	"round_mesh_new": "res://src/runtime/render/shape_library.gd",
}
const COUNTED_DIRS: Dictionary[String, Array] = {
	"json_read": ["res://src/"], "json_parse_string": ["res://src/"], "json_write": ["res://src/"], "file_write": ["res://src/"],
	"profile_write": ["res://src/"], "write_in_frame": ["res://src/runtime/"], "window_internal": ["res://src/"], "space_anchor": ["res://src/"],
	"gpu_readback": ["res://src/"], "kit_read": ["res://src/"], "model_read": ["res://src/"], "blocking_load": ["res://src/"], "thread_pause": ["res://src/"], "session_parse": ["res://src/"], "package_gate": ["res://src/"],
	"room_id": ["res://src/"],
	"audio_player": ["res://src/", "res://tools/"], "audio_server": ["res://src/", "res://tools/"],
	"mmapper_map_identity": ["res://src/", "res://tools/"],
	"hud_router": ["res://src/runtime/hud/"],
	"net_casts": ["res://src/runtime/session/", "res://src/runtime/hud/", "res://src/runtime/features/", "res://src/runtime/app/"],
	"net_edge": ["res://src/"],
	"net_decode": ["res://src/runtime/session/", "res://src/runtime/launcher/", "res://src/runtime/features/"],
	"hud_director": ["res://src/runtime/hud/"],
	"word_const": ["res://src/"], "terrain_literal": ["res://src/"], "regex_inline": ["res://src/"], "regex_new": ["res://src/"],
	"room_text": ["res://src/"],
	"round_mesh_new": ["res://src/"],
	"map_bake_baking": ["res://src/", "res://tools/"],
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
	"awaited_answers": ["res://src/runtime/hud/", "res://src/runtime/session/trade_state.gd", "res://src/runtime/session/followers_state.gd",
		"res://src/runtime/session/group_state.gd"],
}
const TEST_KINDS: Array[String] = ["fake_link", "discovery_swap"]
const FOUND_KINDS: Array[String] = ["map_bake_read", "discovery_swap"]
const HEIGHT_IMPL: Array = [
	"res://src/shared/map/height/ground_height.gd", "res://tools/found_gd/ground/terrain_facts.gd", "res://src/runtime/ground/room_relief.gd",
	"res://src/runtime/ground/land_height.gd", "res://src/runtime/map/near_window.gd", "res://src/shared/map/height/relief_height.gd",
	"res://src/runtime/rooms/ground_field.gd", "res://tools/found_gd/ground/map_elevation.gd", "res://tools/found_gd/layout/space_elevation.gd",
	"res://tools/found_gd/ground/layout_land.gd", "res://src/runtime/ground/drawn_ground.gd",
	"res://src/runtime/world/figure_walk.gd",
]
const OWNER_DIRS: Dictionary[String, Array] = {
	"explorer_reach": ["res://src/runtime/app/map_explorer.gd", "res://src/runtime/app/explorer_root.gd"],
	"height_source": HEIGHT_IMPL,
	"gpu_readback": ["res://src/runtime/core/gpu_readback.gd"],
	"write_in_frame": ["res://src/runtime/launcher/", "res://src/runtime/core/io_queue.gd"],
	"link_driving": ["res://src/runtime/session/mume_link.gd"],
	"word_const": ["res://tools/found_gd/layout/rule_settings.gd", "res://src/shared/map/room_words.gd"],
	"regex_inline": ["res://tools/found_gd/layout/rule_settings.gd", "res://src/shared/map/room_words.gd", "res://src/shared/map/word_lists.gd"],
	"room_text": ["res://src/shared/map/room_words.gd"],
	"room_id": ["res://src/runtime/session/mume_link.gd", "res://src/shared/map/room_key.gd"],
	"net_edge": ["res://src/runtime/features/finds_share.gd", "res://src/runtime/launcher/launcher_http_source.gd", "res://src/runtime/session/websocket_transport.gd"],
	"net_decode": ["res://src/runtime/session/protocol_decoder.gd", "res://src/runtime/session/telnet_lines.gd", "res://src/runtime/features/finds_share.gd"],
	"hud_colour_literal": ["res://src/runtime/hud/ui_theme.gd", "res://src/runtime/hud/hud_palette.gd", "res://src/runtime/hud/hud_style.gd"],
}

const FAMILY_ROOTS: Array[Array] = [["res://bake", [".py"]], ["res://tools", [".py"]], ["res://tests", [".gd", ".py"]]]
const FAMILY_SKIPPED: String = "res://tools/place_by_hand/noc_"

const KINDS: Dictionary[String, String] = {
	"app_lookup": "\\bapp\\.(get|has_method|call|set)\\(",
	"app_in": "\"\\w+\"\\s+in\\s+app\\b",
	"app_untyped": "^\\s*var app\\s*(:\\s*Node\\b|=|:=|$)",
	"explorer_write": "\\b(?:explorer|app)\\.(?:current|body_room|body_confirmed|peeking)\\s*\\+?=[^=]",
	"explorer_reach": "\\bexplorer\\.|\\bMapExplorer\\b",
	"overlay_raw": "\\.data(?:\\[|\\.get\\()\\s*\"(?:rooms|terrain|regions|areas)\"",
	"item_classifier": "\\b(?:Item)?Classifier\\.new\\(|^\\s*const \\w*Classifier\\s*=\\s*preload\\(",
	"link_map_match": "\\bMumeLink\\.(?:resolve_room|map_notes)\\b|\\blink\\.map_(?:name|rooms|generation)\\b",
	"session_time": "\\bTime\\.get_(?:ticks_msec|ticks_usec|unix_time_from_system)\\(",
	"static_var": "^\\s*static var\\b",
	"audio_player": "\\bAudio(?:StreamPlayer(?:2D|3D)?|Listener3D)\\.new\\(",
	"audio_server": "\\bAudioServer\\.(?:set_bus_|add_bus|remove_bus|move_bus|add_bus_effect|remove_bus_effect|set_bus_layout|lock|unlock)",
	"runtime_edge_deciders": "\\b(?:RoomBorders\\.build_natural_boundary|LowWallRun\\.build|RoomTrees\\.build_canopy_boundary)\\(",
	"thread_id": "\\bOS\\.get_(?:thread_caller|main_thread)_id\\(",
	"engine_meta": "\\bEngine\\.set_meta\\(",
	"ground_meta": "\\b(?:get|set|has|remove)_meta\\(\\s*\"(?:relief|land_edge|relief_scale|road_lines|land_spans|cell)\"",
	"room_meta": "\\bget_meta\\(\\s*\"",
	"placements_meta": "\\b(?:get|set|has|remove)_meta\\(\\s*&?\"placements\"",
	"material_new": "\\b(StandardMaterial3D|ShaderMaterial|ORMMaterial3D)\\.new\\(",
	"protocol": "\"(MMapper|Char|Room|Comm|Core|Event|Group|Game|External)\\.[A-Z]\\w+",
	"grid_const": "\\bMapRoomView\\.[A-Z][A-Z_0-9]+\\b",
	"load_order": "\\b(set_decks|SpaceRules\\.derive|seat_vertical|apply_spaces)\\(",
	"group_task": "\\bWorkerThreadPool\\.(add_group_task|wait_for_group_task_completion)\\(",
	"add_task": "\\bWorkerThreadPool\\.add_task\\(",
	"thread_new": "\\bThread\\.new\\(",
	"placement_y": "\\b(?:position|origin)\\.y\\s*(?:=|\\+=|-=)(?!=)",
	"height_source": "\\b(?:(?:TerrainFacts|ReliefHeight|RoomRelief|MapElevation|MapTerrain|BridgeArch|LayoutLand|LandHeight|GroundField)\\.(?!inner_floors|see_through_floor)\\w*(?:height|lift|floor|elevation)\\w*\\(|(?:GroundField|LandHeight)\\.new\\(|\\.(?:floor_of|elevation_of|lift_of|same_lift|miniature_lift|surface_of|land_floor|frame_height|baked_heights|cell_mean|height_at)\\(|\\blifted\\.floors\\b)",
	"gpu_readback": "\\.surface_get_arrays\\(|\\.append_from\\(|\\.generate_triangle_mesh\\(|\\.get_faces\\(|\\.create_(?:trimesh|convex|multiple_convex)\\w*\\(|\\bmesh_get_surface\\(|\\.get_image\\(\\)|\\.create_from\\(|\\bMeshDataTool\\b|\\b\\w*[Mm]esh\\)?\\.duplicate\\(|:\\s*(?:Array)?Mesh\\s*=\\s*[\\w.]+\\.duplicate\\(|\\.duplicate\\([^)]*\\)\\s+as\\s+(?:Array)?Mesh\\b|\\.get\\(&?\"_surfaces\"\\)",
	"load_finish": "\\.finish_load\\((?!StartupWatch\\.load_result\\(|BakedFixture\\.loaded\\()",
	"kit_read": "\\bResourceLoader\\.load_threaded_(?:request|get)\\(",
	"model_read": "ModelTextures\\.load_scene\\(|(?:\\bResourceLoader\\.|[^_.A-Za-z0-9])load\\([^)]*\\)\\)?\\s*as\\s+PackedScene\\b",
	"thread_pause": "\\bOS\\.delay_(?:usec|msec)\\(",
	"blocking_load": "\\bload_threaded_get\\(|(?:\\bResourceLoader\\.|[^_.A-Za-z0-9])load\\(|\\bforce_sync\\(|\\bKitLoad\\.settle\\(|\\bKitLoad\\.mode\\s*=(?!=)",
	"session_parse": "\\.get\\(\\s*\"(?:game|upstream)\"",
	"package_gate": "\\b(?:mapper_sends|sends_\\w+)\\(",
	"room_id": "\\.(?:get|has)\\(\\s*\"(?:serverId|externalId)\"|\\[\\s*\"(?:serverId|externalId)\"\\s*\\]",
	"mmapper_map_identity": "\"(?:externalId|mapLoaded|mapName|mapRooms|mapGeneration)\"",
	"hud_router": "\\bPackageRouter\\.of\\(",
	"hud_director": "\\bCombatDirector\\b",
	"json_read": "JSON\\.parse_string\\(\\s*(?:FileAccess\\.get_file_as_string|\\w+\\.get_as_text)\\(|\\.parse\\(\\s*FileAccess\\.get_file_as_string\\(|\\.parse\\(\\s*FileAccess\\.get_file_as_bytes\\([^)]*\\)\\.get_string_from_utf8\\(",
	"json_parse_string": "\\bJSON\\.parse_string\\(",
	"json_write": "(?:IoQueue\\.replace|AtomicFile\\.write_text|\\.store_string)\\(.*JSON\\.stringify\\(",
	"file_write": "\\bFileAccess\\.open(?:_compressed)?\\(.*\\bFileAccess\\.(?:WRITE|READ_WRITE)\\b",
	"profile_write": "\\.save_profile\\(",
	"write_in_frame": "\\b(?:JsonFile\\.write|AtomicFile\\.write_(?:text|bytes))\\(",
	"link_subscribe": "\\b(?:package_received|terminal_output|position_changed|session_state_changed|protocol_error|channel_text|rooms_known|link_state_changed)\\.(?:connect|disconnect|is_connected)\\(|\\bconnect\\(\\s*\"(?:package_received|terminal_output|position_changed|session_state_changed|protocol_error|channel_text|rooms_known|link_state_changed)\"",
	"space_family": "(?:begins_with|startswith)\\(\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora):(?:hand:)?[\"']|(?:get_slice\\(\":\",\\s*0\\)|split\\([\"']:[\"']\\)\\[0\\]|partition\\([\"']:[\"']\\)\\[0\\])\\s*(?:in|==|!=)\\s*(?:\\w+\\.)?(?:BUILT_SPACES|[(\\[]\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora)[\"'])|\\b(?:space|sid|frame)\\w*[\\])]?\\.(?:split\\([\"']:[\"']\\)\\[0\\]|get_slice\\(\":\",\\s*0\\))|\\b(?:space|sid|frame)\\w*[\"'\\])]*\\.(?:begins_with|startswith)\\(\\s*[\"'](?:legend|house|cave|patch|stack|space|tower|village|enclosed|keep|compact|forest|ship|nook|path|quarter|gate|perch|special|pandora)(?::(?:hand:)?)?[\"']",
	"space_anchor": "\\b(?:record|entered|_spaces\\[[^\\]]+\\])(?:\\.get\\(\\s*\"(?:anchor|entrance|way|side)\"|\\[\\s*\"(?:anchor|entrance|way|side)\"\\s*\\])",
	"private_reach": "\\b(?!self\\.|super\\.)[a-z]\\w*\\._[a-z]",
	"window_internal": "\\bwindow\\.(?:reach_preload|resting_pool|local_spaces|roofing|wall_fade)\\.|get_parent\\(\\) as MapWindow|\\.get_parent\\(\\)\\.get\\(",
	"command_sink": "\\b_?link\\.send_(?:command|package)\\b",
	"link_driving": "\\.is_driving\\(\\)",
	"auto_note": "\\bauto_commands\\.note\\(|\\bcommands\\.note_auto\\(|\\bfunc note_auto\\(",
	"terrain_literal": "\\bin \\[[^\\]]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^\\]]*\"(?:WATER|SHALLOW|RAPIDS|UNDERWATER)\"[^\\]]*\\]",
	"word_const": "^\\s*(?:static )?const [A-Z_]+: String = \"(?:\\(\\?i\\))?\\\\\\\\b",
	"regex_inline": "RegEx\\.create_from_string\\(",
	"regex_new": "RegEx\\.new\\(",
	"net_edge": "\\b(?:HTTP(?:Request|Client)|WebSocketPeer|PacketPeerUDP|UDPServer)\\.new\\(|\\.(?:request_completed\\b|(?:read_response_body_chunk|get_packet|was_string_packet|dispatch)\\()",
	"net_decode": "\\bJSON\\.(?:parse_string|new)\\(|\\.get_string_from_\\w+\\(|\\.get_utf8_string\\(",
	"net_casts": "\\b(?:int|float|bool)\\(\\s*\\(?\\s*(?:payload|fields|given|incoming|reply)\\b\\s*(?:as\\s+Dictionary\\s*\\)\\s*)?(?:\\.get\\(|\\[)",
	"room_text": "get\\(\"name\", \"\"\\)\\) \\+ \"", "kit_side": "\\bkit_side\\(", "retired_side_blobs": "\\bShapeLibrary\\.make_sphere\\(", "gem_seat": "\\bPlacement\\.|\\bMapProps\\.seat\\(|\\bModelFooting\\.", "retired_gem_prop": "\\bamon_sul_crown_whole\\b",
	"round_mesh_new": "\\b(?:SphereMesh|TorusMesh|CapsuleMesh|CylinderMesh)\\.new\\(",
	"retired_side_deciders": "\\b(?:RoomTrees\\.build_canopy_boundary|RoomDoors\\.dress_free_gate|CaveKit\\.free_gate_segments|free_gate)\\(|\\bRoomHedges\\.TOWERING\\b|\\b(?:OLD_SMALL|OLD_FACELESS|small_side|faces_miniature|old_builder|OLD_CITY|OLD_NO_BAKE|OLD_NONE)\\b",
	"retired_ring_plank": "\\bplank_door\\(|\\bPLANK_WALL\\b|\\bring_sides\\b|\\bLowWallRun\\.(?:build_gate|gate_of|gate_for)\\(|\\bPalisadeRing\\.(?:inside|baked)\\(|\\bring_across\\(|\\bbuild_wall_tower\\(|\\bWALL_TOWER\\b|\\bTown_Wall_(?:Stone_Module|Corner_Tower)\\b|\\b(?:HedgeRing|hedged_row|ringed_row)\\b",
	"fake_link": "^\\s*(?:class\\s+\\w+\\s+)?extends\\s+MumeLink\\b",
	"reader_receive": "\\.receive\\(",
	"tests_from_tools": "res://tests/",
	"discovery_swap": "\\.discovery\\s*=(?!=|\\s*explorer\\.discovery\\b)|\\bset(?:_deferred|_indexed)?\\(\\s*[&^]?\"discovery\"",
	"tools_from_src": "res://(?:tools|bake)/",
	"surround_shell": "\\bTileStore\\b|\"shell\"\\s*:",
	"props_ahead": "\\b(?:derive_ahead|_derive_ahead|derived_ahead|ahead_usec|_derived_lock|_derived_generation|_ahead_(?:lock|done|asked|queue|task|catalogue))\\b",
	"props_derive": "\\bRoomProps\\.derive\\(",
	"props_old_layer": "readings_props",
	"props_derived": "\\b\\w*overlay\\w*\\.derived\\(",
	"bake_read": "",
	"map_bake_read": "",
	"map_bake_baking": "\\bBakeFolder\\.baking\\(",
	"hud_colour_literal": "\\bColor\\.(?:html|from_hsv|from_string|hex)\\(|\\bColor8?\\(\\s*(?:[-+]?\\.?[0-9]|\"#?[0-9A-Fa-f]{3,8}\")|\\bColor\\.[A-Z][A-Z_]*\\b|#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?\\b",
	"discovery_reach": "(?<!\\bapp)(?<!\\bexplorer)(?<!\\bedge)\\.discovery\\b(?!\\s*=[^=])|\\.discovery\\s*=\\s*DiscoveryPolicy\\b",
	"awaited_answers": "\\bHudStyle\\.account_menu_wait\\(|\\bsettle_pending\\(|\\b(?:const|var)\\s+_?(?:AWAIT|PENDING|WAIT|MENU_WAIT|ANSWER|FIRST_ANSWER|COSTLY_ANSWER|GIVEN?_UP|WAIT_GIVE_UP|(?:[A-Z]+_)*REPLY)_(?:SECONDS|MS|S)\\b|^var\\s+(?!_?asked\\s*:\\s*Dictionary\\[String, bool\\])_?(?:pending|waiting|awaiting|awaited|asked|unanswered)\\w*\\s*(?::\\s*(?:Dictionary|Array)\\b(?!\\[(?:String, CommandPress|Array|Chip)\\])|:?=\\s*[\\[{])",
	"hud_colour_const": "\\bHudStyle\\.(?:GROUND|DENSE|EDGE|TEXT|DIM|TITLE|WARNING|DANGER|ACCENT|SOFT|FAINT)\\b",
}

var failed: bool = false
var layer_of: Dictionary[String, String] = {}
var upward_report: Dictionary[String, PackedStringArray] = {}
var unmapped: PackedStringArray = []
var where: Dictionary = {}
var references: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var counts: Dictionary = count_all()
	if counts.is_empty():
		end_test(1)
		return
	check_bake_read()
	check_map_bake_read()
	check_net_edge()
	check_discovery_swap()
	check_awaited_answers()
	check_typing()
	var layers_read: bool = count_upward(counts)
	count_forwarders(counts)
	count_split(counts)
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

const TYPING_WARNINGS: Array[String] = ["untyped_declaration", "unsafe_property_access", "unsafe_method_access",
	"unsafe_cast", "unsafe_call_argument"]
const TYPING_ROOTS: Array[String] = ["res://src", "res://bake", "res://tools", "res://tests", "res://scenes", "res://data"]

func scan_sources(settings: Dictionary) -> Dictionary:
	var output: Array = []
	var tool: String = ProjectSettings.globalize_path("res://tools/architecture_scan.py")
	var encoded: String = JSON.stringify(settings).to_utf8_buffer().hex_encode()
	var status: int = OS.execute("python3", ["-B", tool, ProjectSettings.globalize_path("res://"), encoded], output, true)
	var report: Variant = JSON.parse_string(str(output[0])) if status == 0 and not output.is_empty() else null
	if not report is Dictionary:
		check(false, "architecture scanner failed: %s" % str(output))
		return {}
	return report

func check_typing() -> void:
	var ceilings: Dictionary = (read_allowlist().get("typing", {}) as Dictionary)
	check(not ceilings.is_empty(), "the allowlist holds the typing ceilings (\"typing\")")
	for warning: String in TYPING_WARNINGS:
		var level: int = int(ProjectSettings.get_setting("debug/gdscript/warnings/" + warning, 1))
		check(level == 2, "project.godot holds %s at Error (2), not %d" % [warning, level])
	var rules: Dictionary = ProjectSettings.get_setting("debug/gdscript/warnings/directory_rules", {})
	var settings := {"rules": rules, "ceilings": ceilings, "roots": TYPING_ROOTS, "warnings": TYPING_WARNINGS}
	var report := scan_sources(settings)
	if not report.has("problems"):
		check(false, "typing scanner returned no results")
		return
	var problems: PackedStringArray = PackedStringArray(report["problems"])
	check(problems.is_empty(), "typing ceilings and suppression reasons: " + "\n".join(problems))
	print("  typing: %d folders excluded, %d unsafe @warning_ignore" % [int(report["excluded"]), int(report["ignores"])])

func note_where(kind: String, path: String, number: int, line: String) -> void:
	if not where.has(kind):
		where[kind] = {}
	if not (where[kind] as Dictionary).has(path):
		where[kind][path] = []
	(where[kind][path] as Array).append([number, line.strip_edges().left(140)])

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

func kinds() -> Array[String]:
	var all: Array[String] = []
	all.assign(KINDS.keys())
	all.append(UPWARD)
	all.append(MISFILED)
	all.append(FORWARDER)
	all.append(MUME_TEXT)
	all.append(SPLIT)
	return all

func count_split(counts: Dictionary) -> void:
	counts[SPLIT] = {}
	for path: String in references:
		for side: Array in SPLIT_SIDES:
			if not path.begins_with(str(side[0])):
				continue
			for edge: Array in references[path]:
				var owner: String = edge[0]
				if owner.begins_with(str(side[1])):
					counts[SPLIT][path] = int(counts[SPLIT].get(path, 0)) + 1
					note_where(SPLIT, path, int(edge[2]), "%s (%s)" % [edge[1], owner.trim_prefix("res://")])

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

func count_all() -> Dictionary:
	var counts: Dictionary = {}
	for kind: String in kinds():
		counts[kind] = {}
	var dynamic := {"bake_read": bake_read_pattern(), "map_bake_read": map_bake_read_pattern()}
	var report: Dictionary = scan_sources({"dynamic": dynamic})
	if not report.has("hits"):
		check(false, "architecture scanner returned no counts")
		return {}
	references = report["references"]
	var extra := PackedStringArray(report["extra"])
	check(extra.is_empty(), "no new private receivers or terminal readers against origin/main: " + "\n".join(extra))
	for kind: String in report["hits"]:
		for path: String in report["hits"][kind]:
			var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
			var numbers: Array = report["hits"][kind][path]
			counts[kind][path] = numbers.size()
			for number: Variant in numbers:
				note_where(kind, path, int(number), lines[int(number) - 1])
	return counts

static func bake_read_pattern(world: Variant = null) -> String:
	if world == null:
		world = BakeFolder.read_world(BakeFolder.world_path(BakeFolder.DATA))
	var names: PackedStringArray = []
	for name: String in BakeFolder.baked_names(world):
		names.append(ArchText.regex_escape(name))
	var any: String = "|".join(names)
	return "path_join\\(\\s*\"(?:%s)\"\\s*\\)|\"res://data/world(?:/(?:%s))?\"|get_environment\\(\\s*\"(?!MUME_MAP\")(?:MUME_\\w*|INDEMMA_HEIGHTS)\"\\s*\\)" % [any, any]

static func map_bake_read_pattern() -> String:
	var names: PackedStringArray = []
	for name: String in BakeFolder.MAP_FILES:
		names.append(ArchText.regex_escape(name))
	return "\"(?:[^\"]*/)?(?:%s)\"" % "|".join(names)

func check_map_bake_read() -> void:
	var rx := RegEx.create_from_string(map_bake_read_pattern())
	for line: String in ['const NAME: String = "cave_shell.bin"', 'WorldPack.cached(BakeFolder.folder().path_join("mouth_seats.json"))',
			'"res://data/world/people.json"', 'JsonFile.read_quiet("res://data/world/room_notes.json.gz")', 'folder.path_join("edges.json.gz")']:
		check(rx.search(line) != null, "map_bake_read counts %s" % line)
	for line: String in ['const NAME: String = BakeFolder.CAVE_SHELL', 'MapBake.in_map(catalogue, BakeFolder.PEOPLE)', '"res://data/world/exits.json"',
			'"res://data/world/world.json"', '"my_people.json"']:
		check(rx.search(line) == null, "map_bake_read leaves %s alone" % line)

func check_net_edge() -> void:
	var edge := RegEx.create_from_string(KINDS["net_edge"])
	for line: String in ["var h := HTTPRequest.new()", "http.request_completed.connect(cb)", "var c := HTTPClient.new()",
			"var s := WebSocketPeer.new()", "var p := socket.get_packet()", "client.read_response_body_chunk()", "link.dispatch(pkg, payload)"]:
		check(edge.search(line) != null, "net_edge counts %s" % line)
	for line: String in ["link.receive(frame)", "link.receive_package(pkg, body)", "ReleaseManifest.parse_bytes(reply.body)"]:
		check(edge.search(line) == null, "net_edge leaves %s alone" % line)
	var decode := RegEx.create_from_string(KINDS["net_decode"])
	for line: String in ["JSON.parse_string(body)", "var j := JSON.new()", "reply.body.get_string_from_utf8()", "packet.get_string_from_ascii()"]:
		check(decode.search(line) != null, "net_decode counts %s" % line)
	for line: String in ["JsonFile.parse_quiet(line)", "ReleaseManifest.parse_bytes(reply.body, where)"]:
		check(decode.search(line) == null, "net_decode leaves %s alone" % line)

func check_discovery_swap() -> void:
	var rx := RegEx.create_from_string(KINDS["discovery_swap"])
	var old_swap: String = """static func known(catalogue: MapCatalogue, ask: Callable) -> Variant:
	var hidden: RefCounted = catalogue.KNOWLEDGE
	catalogue.KNOWLEDGE = null
	var said: Variant = ask.call()
	catalogue.KNOWLEDGE = hidden
	return said""".replace("KNOWLEDGE", "discovery")
	check_eq(rx.search_all(old_swap).size(), 2, "discovery_swap counts both writes of the swap that emptied the live map")
	for line: String in ["copy.KNOWLEDGE = null", "world.KNOWLEDGE = policy", "_map.KNOWLEDGE = kept", 'map.set(&"KNOWLEDGE", null)', 'map.set("KNOWLEDGE", null)']:
		check(rx.search(line.replace("KNOWLEDGE", "discovery")) != null, "discovery_swap counts %s" % line)
	for line: String in ["if map.KNOWLEDGE == null:", "var held: RefCounted = map.KNOWLEDGE", "cameras.KNOWLEDGE = explorer.KNOWLEDGE"]:
		check(rx.search(line.replace("KNOWLEDGE", "discovery")) == null, "discovery_swap leaves %s alone" % line)

func check_awaited_answers() -> void:
	var rx := RegEx.create_from_string(KINDS["awaited_answers"])
	for line: String in ["var pending: Dictionary = {}", "var _asked: Dictionary[String, Dictionary] = {}", "const AWAIT_SECONDS: float = 5.0",
			"const PENDING_SECONDS: float = 8.0", "const MENU_WAIT_SECONDS: float = 8.0", "	settle_pending()", "HudStyle.account_menu_wait(button, true)", "var awaiting: Array[String] = []",
			"const GROUND_REPLY_MS: int = 5000", "var pending: Dictionary[String, bool] = {}", "var _waiting: Array[Dictionary] = []"]:
		check(rx.search(line) != null, "awaited_answers counts %s" % line)
	for line: String in ["var _asked: Dictionary[String, CommandPress] = {}", "CommandButton.awaits(button)", "var _asked: bool = false",
			"var _asked: Dictionary[String, bool] = {}", "var waiting: Array[Array] = []", "var waiting_chips: Array[Chip] = []",
			"HudStyle.hold(control, waits)"]:
		check(rx.search(line) == null, "awaited_answers leaves %s alone" % line)

func check_bake_read() -> void:
	var rx := RegEx.create_from_string(bake_read_pattern())
	for line: String in ['var doc: String = folder.path_join("water.json")', 'trial.path_join("massifs.json")', 'path_join("heights.json")',
			'folder.path_join("surface_mask.bin")', 'const DIR := "res://data/world"', '"res://data/world/world.json"',
			'OS.get_environment("MUME_WATER")', 'OS.get_environment("MUME_WORLD_FINE")', 'OS.get_environment("MUME_SOMETHING_NEW")', 'OS.get_environment("INDEMMA_HEIGHTS")']:
		check(rx.search(line) != null, "bake_read counts %s" % line)
	for line: String in ['"res://data/world/exits.json"', '"res://data/world/readings/scout"', 'OS.get_environment("MUME_MAP")',
			'OS.get_environment("INDEMMA_TIMEOUT")', 'spec.get("file", "water.json")']:
		check(rx.search(line) == null, "bake_read leaves %s alone" % line)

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
	for path: String in scripts():
		if not path.begins_with("res://src/"):
			continue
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
			var steps: PackedStringArray = path.trim_prefix("res://src/").split("/")
			var folder_glob: String = "src/%s/*" % steps[0] if steps.size() < 3 or not steps[0] in ["shared", "runtime", "bake"] else "src/%s/%s/*" % [steps[0], steps[1]]
			var directory_layer: String = ""
			for glob: PackedStringArray in globs:
				if steps.size() > 1 and glob[0] == folder_glob:
					directory_layer = glob[1]
			if directory_layer != layer: counts[MISFILED][path] = 1
	for path: String in layer_of:
		var rank := LAYERS.find(layer_of[path])
		var targets: Dictionary[String, String] = {}
		var rows: Dictionary[String, int] = {}
		for edge: Array in references.get(path, []):
			targets[edge[0]] = edge[1]
			rows[edge[0]] = int(edge[2])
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
		for target: String in targets:
			if layer_of.has(target) and LAYERS.find(layer_of[target]) > rank:
				note_where(UPWARD, path, rows[target], "%s (%s)" % [targets[target], layer_of[target]])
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

func read_allowlist() -> Dictionary:
	if not FileAccess.file_exists(ALLOWLIST):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ALLOWLIST))
	return parsed if parsed is Dictionary else {}

func freeze(counts: Dictionary, only: String = "") -> bool:
	var previous: Dictionary = read_allowlist()
	if not only.is_empty() and not only in kinds():
		push_error("architecture_smoke: no kind %s to freeze" % only)
		return false
	var previous_counts: Dictionary = previous.get("counts", {})
	var sorted_counts: Dictionary = {}
	for kind: String in kinds():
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
