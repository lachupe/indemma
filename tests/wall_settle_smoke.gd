# tier: fast
extends "res://tests/test_support.gd"

# The walls and lids once the camera has glided and stopped are as they would be faded every frame, though a glide
# fades them only every WallFade.FADE_GLIDE_FRAMES frames (TODO P.8 #2); and the lids a step leaves to the frames
# after it (WindowRoofs.sync_dirty_roofs(), #5) come out as a whole pass over the window builds them.
#
#   ./run.sh --headless --script tests/wall_settle_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, cell: Array, exits: Dictionary, sundeath: String) -> Dictionary:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": cell,
		"fields": {"terrain": [terrain], "description": ["Plain walls and a floor."], "sundeath": [sundeath]},
		"exits": built}

## A town of streets, 11 by 11, with a house of two rooms and one of one off them, and another pair further on.
func town() -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	var houses: Dictionary = {Vector2i(3, 3): "west", Vector2i(4, 3): "", Vector2i(6, 6): "south",
		Vector2i(8, 2): "west", Vector2i(9, 2): ""}
	for x: int in range(11):
		for y: int in range(11):
			var id: String = str(100 + x * 20 + y)
			var cell := Vector2i(x, y)
			var exits: Dictionary = {}
			if houses.has(cell):
				var out: String = houses[cell]
				if out == "west":
					exits["west"] = str(100 + (x - 1) * 20 + y)
					exits["east"] = str(100 + (x + 1) * 20 + y)
				elif out == "south":
					exits["south"] = str(100 + x * 20 + y - 1)
				else:
					exits["west"] = str(100 + (x - 1) * 20 + y)
				catalogue.index_room(room(id, "INDOORS", [x, y, 0], exits, "NO_SUNDEATH"))
				continue
			for way: Array in [["north", Vector2i(0, 1)], ["south", Vector2i(0, -1)], ["east", Vector2i(1, 0)], ["west", Vector2i(-1, 0)]]:
				var next: Vector2i = cell + (way[1] as Vector2i)
				if next.x < 0 or next.y < 0 or next.x > 10 or next.y > 10 or houses.has(next):
					continue
				exits[way[0]] = str(100 + next.x * 20 + next.y)
			if cell == Vector2i(2, 3):
				exits["east"] = str(100 + 3 * 20 + 3)
			if cell == Vector2i(6, 5):
				exits["north"] = str(100 + 6 * 20 + 6)
			if cell == Vector2i(7, 2):
				exits["east"] = str(100 + 8 * 20 + 2)
			catalogue.index_room(room(id, "CITY", [x, y, 0], exits, "SUNDEATH"))
	return catalogue

## What the window shows of its walls and lids: each room's walls faded or not, each lid shown and faded.
func state(window: MapWindow) -> Dictionary:
	var result: Dictionary = {}
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		var walls: Array = []
		for side: int in range(view.wall_groups.size()):
			walls.append([view.is_wall_faded(side), view.wall_shells[side].visible if side < view.wall_shells.size() else null])
		result["room:" + id] = walls
	for key: String in window.roofing.roofs:
		var roof: MapRoof = window.roofing.roofs[key]
		result["lid:" + key] = [roof.visible, roof.faded]
	return result

## Where the map's camera stands for a focus and a size: behind it and above, looking at it.
func place(camera: Camera3D, focus: Vector3, size: float) -> void:
	camera.size = size
	camera.look_at_from_position(focus + Vector3(4.0, 40.0, 32.0), focus)

func lid_follows_kit_wall(window: MapWindow, camera: Camera3D, focus: Vector3) -> void:
	var fade := window.wall_fade
	for lid: MapRoof in window.roofing.roofs.values():
		if lid.faded or lid.holds(window.current) or lid.has_meta("turf_model") or window.roofing.over_body(lid):
			continue
		var changes := window.roofing.roof_changes
		fade.kit_faded_rooms[lid.rooms[0]] = 1
		fade.kit_walls_changed()
		fade.update_walls(camera, focus)
		check(lid.faded, "The camera still, a kit wall that fades takes its lid with it")
		fade.kit_faded_rooms.erase(lid.rooms[0])
		fade.kit_walls_changed()
		fade.update_walls(camera, focus)
		check(not lid.faded, "and the lid comes back with the wall")
		check_eq(window.roofing.roof_changes, changes, "without counting as a change of the lids")
		return
	check(false, "The town has a lid that stands unfaded")

func late_piece_fades(window: MapWindow, camera: Camera3D, focus: Vector3) -> void:
	for view: MapRoomView in window.views.values():
		for side: int in range(view.wall_groups.size()):
			if not view.is_wall_faded(side):
				continue
			var solid: StandardMaterial3D = view.make_material(Color(0.4, 0.3, 0.2))
			var piece: MeshInstance3D = view.box(view, Vector3.ZERO, Vector3.ONE, solid)
			view.fade_with_side(side, piece)
			window.wall_fade.update_walls(camera, focus)
			check(view.is_wall_faded(side) and piece.material_override != solid,
				"The camera still, a piece hung on a faded wall after the fade pass fades with it")
			return
	check(false, "The town has a faded wall to hang a piece on")

func run() -> void:
	var catalogue: MapCatalogue = town()
	var window := MapWindow.new()
	root.add_child(window)
	var baked_overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(catalogue, baked_overlay), "", "the made-up map's layout is baked")
	window.configure(catalogue, baked_overlay, "205")
	window.build_all_pending()
	window.update_boundaries()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	check(not window.roofing.roofs.is_empty(), "The town has its lids: %d" % window.roofing.roofs.size())

	var start: Vector3 = window.center("163")
	var end: Vector3 = window.center("145")
	var frames: int = 23
	var passes: int = window.wall_fade._fade_pass
	for frame: int in range(frames + 1):
		var t: float = ease(float(frame) / frames, -2.0) * 0.6 if frame < frames else 1.0
		var focus: Vector3 = start.lerp(end, t)
		place(camera, focus, lerpf(21.0, 14.0, t))
		window.wall_fade.update_walls(camera, focus)
		await process_frame
	var gliding: int = window.wall_fade._fade_pass - passes
	for frame: int in range(3):
		window.wall_fade.update_walls(camera, end)
		await process_frame
	var settled: Dictionary = state(window)
	window.wall_fade._fade_key = []
	window.wall_fade._roofs_for = []
	window.wall_fade._spaces_for = []
	for view: MapRoomView in window.views.values():
		view.fade_pass = -1
	window.wall_fade.update_walls(camera, end)
	var exact: Dictionary = state(window)
	var faded: int = 0
	for key: String in exact:
		if key.begins_with("room:"):
			for wall: Array in exact[key]:
				faded += 1 if wall[0] else 0
	print("Glide: %d frames, %d fade passes; %d walls faded at rest, %d lids" % [frames + 1, gliding, faded, window.roofing.roofs.size()])
	check(faded > 0, "Some wall stands between the camera and the focus at rest: %d" % faded)
	check(gliding < frames + 1, "The glide faded the walls less often than every frame: %d of %d" % [gliding, frames + 1])
	var differ: Array[String] = []
	for key: String in exact:
		if settled.get(key) != exact[key]:
			differ.append(key)
	check(settled.size() == exact.size() and differ.is_empty(),
		"Once the camera stops, the walls and lids are as faded from scratch: %s" % [differ])
	lid_follows_kit_wall(window, camera, end)
	late_piece_fades(window, camera, end)

	window.refresh("305")
	await await_frames_until(func() -> bool: return window.drawn_whole() and window.roofing.roofs_dirty.is_empty() and window._owners_dirty.is_empty())
	check(window.roofing.roofs_dirty.is_empty() and window._owners_dirty.is_empty(), "The step's lids and walls are synced within the frames")
	var streamed: Dictionary = state(window)
	var lids: Array = window.roofing.roofs.keys()
	lids.sort()
	window.update_boundaries()
	var whole: Dictionary = state(window)
	var again: Array = window.roofing.roofs.keys()
	again.sort()
	check(lids == again, "The lids synced over frames are the whole pass's: %s, %s" % [lids, again])
	var shells: Array[String] = []
	for key: String in whole:
		if key.begins_with("room:"):
			for side: int in range((whole[key] as Array).size()):
				if (whole[key][side] as Array)[1] != (streamed.get(key, []) as Array)[side][1]:
					shells.append("%s:%d" % [key, side])
	check(shells.is_empty(), "Which of two rooms shows the wall between them is the whole pass's: %s" % [shells])
	if not failed:
		print("PASS: walls and lids settle after a glide as faded every frame; lids and walls synced over frames match a whole pass")
	end_test(1 if failed else 0)
