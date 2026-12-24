# tier: fast own
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# The mild miniature (TODO R.2 L4-B, ReliefScale): a room of steep country the overlay gives a `relief_scale` is drawn
# that much smaller about its cell's middle -- its walls, its props, its people, the camera's closeness -- while its
# ground keeps the land's scale, so the mountains round it read bigger ("It might be even great to make such rooms
# slight miniatures, all zoomed in a bit", the user, 2026-10-01).
#
# On a made-up map with no session: six by three rooms of mountains, the middle three columns of them given 0.8 by the
# fixture tests/fixtures/relief_scale.json (a layer's rooms); a nook drawn as a miniature at half size south of the first room,
# which anchors it; a room a hand scaled to 0.5 in the north-east corner. The fixture gives the nook's rooms, its
# anchor and the hand-scaled room 0.8 as well, which they must ignore. Loaded first without the fixture, then with it
# baked with the fixture and loaded again, so each check compares the same rooms before and after:
#
# - the scaled rooms: scale_of() and MapWindow.drawn_scale() 0.8, every neighbour of the block the same; their views
#   drawn 0.8 east and north and 1 up (RectIndex.size_basis()), what stands in them drawn in toward the middle;
# - their ground: the TerrainSurface where it was, over the whole cell, and the ground under every point of the cells
#   (app.window.shaped.surface_at()) as it was, the margin round the smaller room included: the ground keeps the land's scale
#   and still meets the land at the cell's edge as L4-A eases it (TerrainFacts.land_edge());
# - a step out of the block into a room at full size is walked (a way, not a cut), the body at 0.8 until it crosses
#   the side the two share and at 1.0 past it, and back; the crowd at the room's size;
# - the nook's rooms (a miniature), the anchor and the hand-scaled room unchanged;
# - the minimap keeps MMapper's grid: it reads no scale, and the map's positions are unchanged.
#
#   ./run.sh --headless --script tests/relief_scale_smoke.gd
#
# With --out=DIR, under a virtual display (never headless, never on the desktop), it also takes pictures of the block
# before and after, from above and at eye level, with a small crowd in the room:
#
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tests/relief_scale_smoke.gd -- --out=/tmp/relief

const SpaceFixture = preload("res://tests/space_fixture.gd")
const StepTrace = preload("res://tests/step_trace.gd")
const FIXTURE: String = "res://tests/fixtures/relief_scale.json"
const SCALE: float = 0.8
## The rooms the fixture scales, by the made-up map's ids: columns 1 to 3 of the block.
const SCALED: Array[String] = ["101", "102", "103", "111", "112", "113", "121", "122", "123"]
## The rooms the fixture names that must keep their scale: the nook's, its anchor, the room a hand scaled.
const KEPT: Dictionary = {"60": 0.5, "61": 0.5, "100": 1.0, "105": 0.5}

var failed: bool = false
var app: Node3D
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	await checks()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("relief scale smoke %s (%d checks)" % ["FAILED" if failed else "OK", checks_run])
	end_test(1 if failed else 0)

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func seconds(time: float) -> void:
	await create_timer(time).timeout

func settle_scene() -> void:
	for i: int in range(4):
		await process_frame
	await await_until(func() -> bool: return not (not app.window.pending.is_empty()
		or not app.window.retiring.is_empty()), 300.0, "the window settled")
	for i: int in range(3):
		await process_frame

# --- The made-up map ---------------------------------------------------------------------------

static func room_xml(id: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary) -> String:
	return SeedMaps.room(id, "", name, cell, terrain, exits, [["sundeath", "NO_SUNDEATH"]] if terrain == "INDOORS" else [])

## Room 100 + 10 y + x of the block, MMapper's y north.
static func block_id(x: int, y: int) -> String:
	return str(100 + y * 10 + x)

static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	for y: int in range(3):
		for x: int in range(6):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = block_id(x - 1, y)
			if x < 5: exits["east"] = block_id(x + 1, y)
			if y > 0: exits["south"] = block_id(x, y - 1)
			if y < 2: exits["north"] = block_id(x, y + 1)
			if x == 0 and y == 0: exits["south"] = "60"
			rooms.append(room_xml(block_id(x, y), "Steep Slope", Vector3i(x, y, 0), "MOUNTAINS", exits))
	rooms.append(room_xml("60", "Nook", Vector3i(40, 40, 0), "INDOORS", {"north": "100", "east": "61"}))
	rooms.append(room_xml("61", "Back of the Nook", Vector3i(41, 40, 0), "INDOORS", {"west": "60"}))
	return SeedMaps.join(rooms)

static func made_up_overlay() -> Dictionary:
	return SpaceFixture.file({
		"nook:test": {"rooms": ["60", "61"], "front": "100 south", "origin": "hand", "display": "miniature",
			"portals": {"100 south": {"at": [0, -1], "size": [1, 1]}}},
	}, {"105": {"scale": 0.5}})

## The fixture's rooms, merged into an overlay's own data as a layer over it would merge them.
static func fixture_rooms() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

# --- What is compared before and after -----------------------------------------------------------

## The ground under points over every cell of the block, the margin round each room included: app.window.shaped.surface_at().
func ground_samples() -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	for y: int in range(3):
		for x: int in range(6):
			var id: String = block_id(x, y)
			var middle: Vector3 = app.window.placement(id).origin
			for offset: Vector2 in [Vector2.ZERO, Vector2(3.0, -2.0), Vector2(6.9, 0.0), Vector2(-7.4, 7.4), Vector2(0.0, -7.8),
					Vector2(7.8, 7.8), Vector2(-5.0, 6.6)]:
				var point := Vector3(middle.x + offset.x, middle.y + 0.3, middle.z + offset.y)
				heights.append(app.window.shaped.surface_at(point, NAN))
	return heights

## A room's ground mesh's box in the world, or an empty one.
func ground_box(id: String) -> AABB:
	var view: MapRoomView = app.window.view_of(id)
	var ground := view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D if view != null else null
	if ground != null and ground.mesh != null:
		return ground.global_transform * ground.mesh.get_aabb()
	if view != null and view.floor_undrawn and view.ground != null:
		var mesh: ArrayMesh = floor_mesh_of_view(view, app.catalogue, app.overlay)
		if mesh != null:
			return view.ground.global_transform * view.floor_transform * mesh.get_aabb()
	return AABB()

## Where the named children of a room's view stand, flat, from its middle, and how large each is drawn: {name: [Vector2,
## float]}, the ground left out.
func contents(id: String) -> Dictionary:
	var found: Dictionary = {}
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		return found
	for child: Node in view.find_children("*", "Node3D", true, false):
		var node := child as Node3D
		var path: String = str(view.get_path_to(node))
		if path.begins_with("Ground") or "@" in path:
			continue
		var off: Vector3 = node.global_position - view.global_position
		found[path] = [Vector2(off.x, off.z), node.global_basis.get_scale().y]
	return found

# --- The checks ------------------------------------------------------------------------------------

## R.3 P2: a mild miniature's ground stands in the view's Ground, drawn at the land's scale (MapRoomView.ground):
## its basis turns the room's scale east and north back, and a piece of a long side puts its face in a holder of Ground
## at the piece's place as the ground draws it (land_segment), which shows and hides with the piece's wall. Before,
## the ground's pieces were built at the room's scale and drawn back out one by one, by name (FIX.36, FIX.46: a face in
## a piece stood short of the room below; the ways and steep marks stayed small).
func ground_frame_checks() -> void:
	check(RoomGroundFrame.ground_basis(1.0) == Basis.IDENTITY and RoomGroundFrame.ground_basis(0.9999) == Basis.IDENTITY,
		"A room at full size draws its ground in its own frame")
	check(RoomGroundFrame.ground_basis(0.75).get_scale().is_equal_approx(Vector3(1.0 / 0.75, 1.0, 1.0 / 0.75)),
		"A mild miniature's Ground turns its scale back east and north, not up: %s" % RoomGroundFrame.ground_basis(0.75).get_scale())
	var view := MapRoomView.new()
	view.transform = Transform3D(Basis.from_scale(Vector3(0.75, 1.0, 0.75)), Vector3(32.0, 4.0, -16.0))
	RoomGroundFrame.make_ground(view, 0.75)
	var land: Basis = (view.transform * view.ground.transform).basis
	check(land.get_scale().is_equal_approx(Vector3.ONE), "Its Ground is at the land's scale in the world: %s" % land.get_scale())
	# A piece of a long side: its wall group at the room's scale, its ground at the land's.
	var shell := Node3D.new()
	view.add_child(shell)
	var surface := Node3D.new()
	shell.add_child(surface)
	var piece := Node3D.new()
	piece.set_meta("piece", true)
	piece.transform = Transform3D(Basis.from_scale(Vector3(0.75, 0.75, 0.5)), Vector3(6.0, 0.0, 4.0))
	piece.position.y = 0.4
	surface.add_child(piece)
	view.land_segment = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3(0.0, 0.0, 4.0))
	var holder: Node3D = RoomGroundFrame.ground_side(view, piece, 2)
	check(holder.get_parent() == view.ground_sides[2] and view.ground_sides[2].get_parent() == view.ground,
		"A piece's ground holder stands in the side's holder in Ground")
	var drawn: Transform3D = view.transform * view.ground.transform * view.ground_sides[2].transform * holder.transform
	check(is_equal_approx(drawn.basis.get_scale().y, 1.0) and is_equal_approx(drawn.basis.get_scale().x, 1.0),
		"Its faces are drawn at the land's scale, up and across: %s" % drawn.basis.get_scale())
	check(is_equal_approx(holder.position.y, 0.4), "and lifted as the piece is: %.2f" % holder.position.y)
	check(RoomGroundFrame.ground_side(view, piece, 2) == holder, "One holder a piece")
	RoomGroundFrame.show_side(view, piece, false)
	check(not holder.visible, "It hides with the piece's wall")
	RoomGroundFrame.show_side(view, piece, true)
	check(holder.visible, "and shows with it")
	check(not source_of("res://src/runtime/world/local_space_root.gd").contains("is_land_scaled"),
		"No node is drawn back to the land's scale by its name any more")
	view.free()

## A script's text, for a check of what it no longer says: a file that moved reads as "", which says nothing of
## everything, so that the file is there and is the class it was is a check of its own.
func source_of(path: String) -> String:
	var text: String = FileAccess.get_file_as_string(path)
	check(text.contains("class_name") and text.length() > 1000, "%s is there to be read (a check of what it no longer says passes on a file that moved)" % path)
	return text

func checks() -> void:
	ground_frame_checks()
	var xml_path: String = "user://relief-scale-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://relief-scale-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, made_up_map())
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(made_up_overlay())) == OK, "The made-up overlay is written")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await frames(2)
	var baked_folder: String = BakedFixture.folder_for("relief_scale")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	var before: Dictionary = await BakedFixture.within(baked_folder, look_before.bind(xml_path, overlay_path))
	if before.is_empty():
		return
	check(OverlaySchema.FIELDS.has("relief_scale"), "The schema declares relief_scale")
	for good: float in [0.7, 0.85, 1.0]:
		check(OverlaySchema.valid_value("relief_scale", good), "relief_scale %.2f is accepted" % good)
	for bad: Variant in [0.5, 1.2, "0.8", NAN]:
		check(not OverlaySchema.valid_value("relief_scale", bad), "relief_scale %s is refused" % str(bad))
	var after_file: Dictionary = OverlaySchema.empty()
	after_file["rooms"] = fixture_rooms()
	MapOverlay.layer(after_file, made_up_overlay())
	for key: Variant in made_up_overlay():
		if not str(key) in OverlaySchema.GROUPS:
			after_file[key] = made_up_overlay()[key]
	var after_path: String = "user://relief-scale-after-%d.json" % OS.get_process_id()
	scratch.append(after_path)
	check(AtomicFile.write_text(after_path, OverlayIO.layout(after_file)) == OK, "The fixture's rooms under the made-up overlay are written")
	var after_folder: String = BakedFixture.folder_for("relief_scale_after")
	check_eq(BakedFixture.bake(xml_path, after_path, after_folder), "", "the made-up map with the fixture is baked")
	await BakedFixture.within(after_folder, look_after.bind(xml_path, after_path, before))

func look_before(xml_path: String, overlay_path: String) -> Dictionary:
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return {}
	if app.catalogue == null:
		check(false, "The explorer loads the made-up map")
		return {}
	app.navigator.request_room("112", true)
	await settle_scene()
	await seconds(0.5)
	await await_until(func() -> bool: return SCALED.all(func(id: String) -> bool:
		return ground_box(id).size != Vector3.ZERO and not contents(id).is_empty()), 60.0, "the scaled rooms built")
	var window: MapWindow = app.window
	for id: String in SCALED:
		check(is_equal_approx(window.drawn_scale(id), 1.0), "Without the fixture %s is drawn at full size: %.2f" % [id, window.drawn_scale(id)])
	var positions_before: Dictionary = {}
	for id: Variant in app.catalogue.rooms:
		positions_before[str(id)] = (app.catalogue.rooms[id] as Dictionary).get("map_position_enu")
	var ground_before: PackedFloat32Array = ground_samples()
	var boxes_before: Dictionary = {}
	var contents_before: Dictionary = {}
	var kept_before: Dictionary = {}
	for id: String in SCALED:
		boxes_before[id] = ground_box(id)
		contents_before[id] = contents(id)
	for id: String in KEPT:
		kept_before[id] = window.placement(id) if window.view_of(id) != null else null
	await pictures("before")
	return {"positions": positions_before, "ground": ground_before, "boxes": boxes_before, "contents": contents_before, "kept": kept_before}

func look_after(xml_path: String, after_path: String, seen: Dictionary) -> void:
	var positions_before: Dictionary = seen["positions"]
	var ground_before: PackedFloat32Array = seen["ground"]
	var boxes_before: Dictionary = seen["boxes"]
	var contents_before: Dictionary = seen["contents"]
	var kept_before: Dictionary = seen["kept"]
	app.startup_watch.begin_load(xml_path, after_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load with the fixture"):
		return
	check(is_equal_approx(ReliefScale.asked(app.overlay.data["rooms"].get("112")), SCALE), "The fixture's 112 asks for 0.8")
	var window: MapWindow = app.window
	await settle_scene()
	app.navigator.request_room("112", true)
	await settle_scene()
	await seconds(0.5)
	var layout: MapLayout = app.catalogue.layout
	await pictures("after")
	app.navigator.request_room("112", true)
	await settle_scene()
	for id: String in SCALED:
		check(is_equal_approx(layout.scale_of(id), SCALE) and is_equal_approx(window.drawn_scale(id), SCALE)
			and is_equal_approx(ReliefScale.of(layout, id), SCALE),
			"%s is a mild miniature at 0.8: scale_of %.2f, drawn %.2f" % [id, layout.scale_of(id), window.drawn_scale(id)])
		for side: int in range(4):
			for other: Variant in layout.beside(id, side):
				if str(other) in SCALED:
					check(is_equal_approx(window.drawn_scale(str(other)), window.drawn_scale(id)), "%s and its neighbour %s share one scale" % [id, other])
		var view: MapRoomView = window.view_of(id)
		if view == null:
			check(false, "%s is built" % id)
			continue
		var drawn: Vector3 = view.global_basis.get_scale()
		check(drawn.is_equal_approx(Vector3(SCALE, 1.0, SCALE)), "%s's view is drawn 0.8 east and north, 1 up: %s" % [id, drawn])
		check(is_equal_approx(view.ground_facts.relief_scale, SCALE), "%s's view knows its ground's scale" % id)
		check(view.ground != null and view.ground.global_basis.get_scale().is_equal_approx(Vector3.ONE),
			"%s's Ground is drawn at the land's scale: %s" % [id, view.ground.global_basis.get_scale() if view.ground != null else "none"])
		var astray: PackedStringArray = []
		for found: Node in view.find_children("*", "Node3D", true, false):
			var what: String = str(found.name)
			if (what.begins_with("TerrainSurface") or what in ["Face", "FaceLip", "Plinth", "Ascent", "Descent"] or what.begins_with("SteepMark")
					or what.begins_with("PathClimb")) and not view.ground.is_ancestor_of(found):
				astray.append(str(view.get_path_to(found)))
		check(astray.is_empty(), "%s's ground stands in its Ground: %s" % [id, astray])
		var box: AABB = ground_box(id)
		var was: AABB = boxes_before[id]
		check(box.size.x > 15.0 and box.position.is_equal_approx(was.position) and box.size.is_equal_approx(was.size),
			"%s's ground keeps the land's scale, over its whole cell: %s, was %s" % [id, box, was])
		var now: Dictionary = contents(id)
		var before: Dictionary = contents_before[id]
		var matched: int = 0
		var wrong: PackedStringArray = []
		for path: String in now:
			if not before.has(path):
				continue
			matched += 1
			var at: Vector2 = now[path][0]
			var at_before: Vector2 = before[path][0]
			if at.distance_to(at_before * SCALE) > 0.05:
				wrong.append("%s at %s, was %s" % [path, at, at_before])
		check(matched > 0 and wrong.is_empty(), "%s's contents stand in toward its middle at 0.8 (%d compared): %s" % [id, matched, wrong])
	for x: int in [0, 4, 5]:
		for y: int in range(3):
			var id: String = block_id(x, y)
			if KEPT.has(id):
				continue
			var outside: Node3D = window.view_of(id)
			check(is_equal_approx(window.drawn_scale(id), 1.0) and outside != null
				and outside.global_basis.get_scale().is_equal_approx(Vector3.ONE), "%s outside the block stays at full size: drawn %.3f, view %s" % [id,
				window.drawn_scale(id), outside.global_basis.get_scale() if outside != null else "none"])
	var ground_after: PackedFloat32Array = ground_samples()
	var moved: PackedStringArray = []
	var answered: int = 0
	for k: int in range(ground_after.size()):
		if not is_nan(ground_before[k]):
			answered += 1
		if not (is_nan(ground_before[k]) and is_nan(ground_after[k])) and absf(ground_after[k] - ground_before[k]) > 0.002:
			moved.append("%d: %.3f was %.3f" % [k, ground_after[k], ground_before[k]])
	check(answered > ground_after.size() / 2 and moved.is_empty(),
		"The ground under the block is where it was, margins included (%d of %d answered): %s" % [answered, ground_after.size(), moved])
	for id: String in KEPT:
		check(is_equal_approx(window.drawn_scale(id), KEPT[id]) and is_equal_approx(ReliefScale.of(layout, id), 1.0),
			"%s keeps its scale: drawn %.2f, of %.2f" % [id, window.drawn_scale(id), ReliefScale.of(layout, id)])
		if kept_before[id] != null and window.view_of(id) != null:
			check((window.placement(id) as Transform3D).is_equal_approx(kept_before[id]), "%s is drawn where and as it was" % id)
	check(layout.realised("60") and layout.realised("61"), "The nook is a miniature")
	var minimap_text: String = source_of("res://src/runtime/hud/minimap.gd")
	check(not "relief_scale" in minimap_text and not "scale_of(" in minimap_text and not "drawn_scale(" in minimap_text
		and not "size_basis(" in minimap_text, "The minimap reads no room's drawn scale")
	var positions_same: bool = true
	for id: Variant in app.catalogue.rooms:
		positions_same = positions_same and str((app.catalogue.rooms[id] as Dictionary).get("map_position_enu")) == str(positions_before.get(str(id)))
	check(positions_same, "The map's positions, which the minimap and the large map draw, are unchanged")
	app.navigator.request_room("113", true)
	await settle_scene()
	await seconds(0.5)
	check(is_equal_approx(app.actor.scale.x, SCALE) and is_equal_approx(app.occupants.room_scale, SCALE),
		"In the block the body and the crowd stand at 0.8: %.2f, %.2f" % [app.actor.scale.x, app.occupants.room_scale])
	check(app.walker.step_way("113", "114") == "east" and app.walker.step_way("114", "113") == "west", "Out of the block and back are steps, walked")
	var start: Vector3 = app.actor.global_position
	var goal: Vector3 = app.walker.player_spot("114", "west")
	var crossed: float = app.walker.side_crossed("113", "east", start, goal)
	var samples: Array[Dictionary] = StepTrace.walk(app, "114")
	sized_at_side(samples, start, goal, crossed, SCALE, 1.0, "Out of the block")
	check(is_equal_approx(app.occupants.room_scale, 1.0), "The crowd stands at full size outside: %.2f" % app.occupants.room_scale)
	await seconds(0.5)
	start = app.actor.global_position
	goal = app.walker.player_spot("113", "east")
	crossed = app.walker.side_crossed("114", "west", start, goal)
	samples = StepTrace.walk(app, "113")
	sized_at_side(samples, start, goal, crossed, 1.0, SCALE, "Into the block")
	await seconds(0.3)
	check(is_equal_approx(app.actor.scale.x, SCALE), "and ends at 0.8: %.2f" % app.actor.scale.x)
	root.remove_child(app)
	app.queue_free()
	await frames(2)

## With --out=DIR: the block from above and at eye level, `when` before or after the fixture, a crowd in the room.
func pictures(when: String) -> void:
	var out: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(out)
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	app.window.tooltip.visible = false
	app.navigator.request_room("112", true)
	await settle_scene()
	app.link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 31, "name": "a scholar", "type": "npc"}, {"id": 32, "name": "a guard", "type": "npc"},
		{"id": 33, "name": "an orc", "type": "npc"}]]])
	app.world_clock.set_preview(12.5, 0.0)
	for step: int in range(3):
		app.lighting.advance(30.0)
	await seconds(1.5)
	for view: Array in [["above", 0.0, 0.95, 70.0], ["low", -PI * 0.5, 0.35, 55.0]]:
		app.rig.yaw = float(view[1])
		app.rig.pitch = float(view[2])
		app.rig.camera.size = float(view[3])
		app.rig.update_camera()
		await seconds(1.2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s.png" % [out, view[0], when])
	app.camera_controller.set_first_person(true)
	app.fps.yaw = -PI * 0.5
	app.fps.pitch = -0.03
	app.fps.orient()
	await seconds(1.2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/eyes-%s.png" % [out, when])
	app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	print("  pictures %s in %s" % [when, out])

## Whether a traced straight step kept `before` until the body crossed the side at `share` of the way from `start` to
## `goal`, and `after` beyond it, each frame allowed the distance covered in it.
func sized_at_side(samples: Array[Dictionary], start: Vector3, goal: Vector3, share: float, before: float, after: float, what: String) -> void:
	var line: Vector2 = Vector2(goal.x - start.x, goal.z - start.z)
	var length: float = line.length()
	var side: float = length * share
	var slack: float = 0.3
	for index: int in range(1, samples.size()):
		var a: Vector3 = samples[index]["at"]
		var b: Vector3 = samples[index - 1]["at"]
		slack = maxf(slack, Vector2(a.x - b.x, a.z - b.z).length() + 0.05)
	var wrong: PackedStringArray = []
	var short: int = 0
	var past: int = 0
	for entry: Dictionary in samples:
		var at: Vector3 = entry["at"]
		var along: float = Vector2(at.x - start.x, at.z - start.z).dot(line / maxf(length, 0.001))
		if along < side - slack:
			short += 1
			if not is_equal_approx(float(entry["scale"]), before):
				wrong.append("%.3f at %.2f" % [entry["scale"], along])
		elif along > side + slack:
			past += 1
			if not is_equal_approx(float(entry["scale"]), after):
				wrong.append("%.3f at %.2f" % [entry["scale"], along])
	check(share > 0.0 and share < 1.0 and short > 0 and past > 0 and wrong.is_empty(),
		"%s: %.2f short of the side (%.2f of %.2f along, %d frames) and %.2f past it (%d frames): wrong %s" % [
			what, before, side, length, short, after, past, wrong])
