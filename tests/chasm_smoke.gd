# tier: map
extends "res://tests/test_support.gd"

# The chasm of Unqalome as it is DRAWN (TODO FEAT.16; the pictures of 2026-10-08): a shaft seen down from its rim and
# up from its floor. On the real map, the shipped layers, in the game itself:
#
#   ./run.sh --headless --script tests/chasm_smoke.gd -- --map=/path/to/adra.xml
#
#   - the three rooms the sky rule roofed (60816 and the two floor rooms 60220, 60221) are under rock, as the rest;
#   - the space shows what lies below, and its light is the void's: the backdrop near black, a fog by height under
#     the body's floor;
#   - no face of a room of the place is taller than a level and a half (build_cliff() laid a shelf "over the land" by
#     the WORLD's heights at the frame's cells: slabs a hundred units tall), and no face has an end rib;
#   - the rock between the levels: a room with a fall across a side hangs a curtain (ShaftLiner) from the fall's floor
#     down to the head of the room under it, or to the shaft's floor; a line of sight level across the void, in the
#     band between two levels, meets rock;
#   - from the floor, through the character's eyes: the floor rooms have no ceiling, no room overhead shows one, the
#     storeys overhead are drawn, and the line straight up from the floor is clear to the rim's height.

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer
var layout: MapLayout

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	# The instance's rock is made on a worker and taken up over the next frames.
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

func place(id: String) -> Vector3:
	return (app.window.views[id] as Node3D).global_position

## The triangles of every mesh drawn under the window (rooms, their faces and curtains, the instance's rock), in the
## world, three points each, but those of `skip` (node names).
func triangles(skip: Array[String] = []) -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	_gather(app.window, skip, found)
	return found

func _gather(node: Node, skip: Array[String], found: Array[PackedVector3Array]) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if str(node.name) in skip:
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and not node is Label3D:
		var instance := node as MeshInstance3D
		var faces: PackedVector3Array = instance.mesh.get_faces()
		if not faces.is_empty():
			var to_world: Transform3D = instance.global_transform
			var moved := PackedVector3Array()
			moved.resize(faces.size())
			for i: int in range(faces.size()):
				moved[i] = to_world * faces[i]
			found.append(moved)
	for child: Node in node.get_children():
		_gather(child, skip, found)

## Whether the segment from `from` to `to` meets a triangle of `meshes`.
func blocked(meshes: Array[PackedVector3Array], from: Vector3, to: Vector3) -> bool:
	var low: Vector3 = from.min(to) - Vector3.ONE * 0.01
	var high: Vector3 = from.max(to) + Vector3.ONE * 0.01
	for mesh: PackedVector3Array in meshes:
		for i: int in range(0, mesh.size() - 2, 3):
			var a: Vector3 = mesh[i]
			var b: Vector3 = mesh[i + 1]
			var c: Vector3 = mesh[i + 2]
			if maxf(a.x, maxf(b.x, c.x)) < low.x or minf(a.x, minf(b.x, c.x)) > high.x \
					or maxf(a.y, maxf(b.y, c.y)) < low.y or minf(a.y, minf(b.y, c.y)) > high.y \
					or maxf(a.z, maxf(b.z, c.z)) < low.z or minf(a.z, minf(b.z, c.z)) > high.z:
				continue
			if Geometry3D.segment_intersects_triangle(from, to, a, b, c) != null:
				return true
	return false

func rock_over(frame: StringName, storey: int, over: Rect2) -> int:
	var state: Dictionary = InstanceSurround.gather_begin(app.catalogue, app.overlay, app.window, frame, storey, "shaft check")
	InstanceSurround.gather_some(state, -1)
	var known: Dictionary = InstanceSurround.gather_end(state)
	var made: Dictionary = SurroundMesh.make(known["holes"], known["look"], int(known["seed"]))
	var inside: Rect2 = SurroundMesh.window_rect(over, state["origin"]).grow(-1.0)
	var points: int = 0
	for arrays: Array in [made["rock_arrays"], made["ground_arrays"]]:
		if not arrays.is_empty():
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				points += 1 if inside.has_point(Vector2(vertex.x, vertex.z)) else 0
	return points

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	layout = app.catalogue.layout
	var frame: StringName = layout.frame_of("60190")
	check(frame != MapLayout.WORLD and StoreyRead.below_shown(layout, frame), "The chasm is a space that shows what lies below (%s)" % frame)

	# The three skies.
	var roofed: Array[String] = []
	for id: String in ["60816", "60220", "60221", "60190", "60838", "60218"]:
		if SkyRule.on(app.catalogue, app.overlay).sky(id) != SkyRule.UNDERGROUND:
			roofed.append("%s %s" % [id, SkyRule.on(app.catalogue, app.overlay).sky(id)])
	check(roofed.is_empty(), "The trail's and the floor's rooms are under rock, 60816 and the two floor rooms too: %s" % [roofed])

	# The rules, off the layout.
	check(StoreyRead.open_above(layout, "60220") and StoreyRead.open_above(layout, "60221") and StoreyRead.open_above(layout, "60842"),
		"The floor rooms and the turn under the void east of the bend stand under the open shaft")
	check(not StoreyRead.open_above(layout, "60838") and not StoreyRead.open_above(layout, "60199") and not StoreyRead.open_above(layout, "60219"),
		"a room under a turn of the trail, and the top turn under rock, do not")
	var east: Vector2 = ShaftLiner.span(layout, "60819", 0)
	var south: Vector2 = ShaftLiner.span(layout, "60816", 1)
	var deep: Vector2 = ShaftLiner.span(layout, "60838", 2)
	check(east.x > east.y and absf(east.y - (layout.ground.stand_height("60236") + ShaftLiner.HEADROOM)) < 0.01,
		"East of the void the rock under 60819's face runs down to the head of the Dry Stream under it: %s" % east)
	check(south.x > south.y and absf(south.y - (layout.ground.stand_height("60833") + ShaftLiner.HEADROOM)) < 0.01,
		"south of it under 60816 to the head of the Junction: %s" % south)
	check(deep.x > deep.y and absf(deep.y - layout.ground.stand_height("60220")) < 0.01,
		"and under the second turn (60838), with no room under it, to the floor of the shaft: %s" % deep)
	check(ShaftLiner.span(layout, "60816", 3) == Vector2.ZERO and ShaftLiner.span(layout, "60220", 0) == Vector2.ZERO,
		"None on a side no fall stands across")

	# From the rim.
	await go("60816")
	var window: MapWindow = app.window
	check(window.views.has("60842") and window.views.has("60220") and window.views.has("60221"), "From the first turn the turns below and the floor are drawn")
	for i: int in range(4):
		app.lighting.advance(30.0)
	check(app.lighting.closed_behind == MapRoomView.closed_behind, "The light asks the rooms what closes a way")
	check(app.lighting.over_void and app.lighting.environment.background_color.v < 0.08,
		"The backdrop is the void's, near black: %s" % app.lighting.environment.background_color)
	check(app.lighting.environment.fog_height_density > 0.0
		and absf(app.lighting.environment.fog_height - (place("60816").y - MapLighting.VOID_FOG_UNDER)) < 0.01,
		"and the dark thickens under the body's floor (fog by height from %.1f)" % app.lighting.environment.fog_height)
	# No face a hundred tall, no end rib.
	var tall: Array[String] = []
	var ribbed: Array[String] = []
	var liners: int = 0
	for id: String in window.views:
		if layout.frame_of(id) != frame:
			continue
		for holder: Node in (window.views[id] as Node).find_children("Face", "Node3D", true, false):
			var rock: MeshInstance3D = holder.get_node_or_null("Rock") as MeshInstance3D
			if rock != null and (rock.global_transform * rock.get_aabb()).size.y > 1.5 * 4.0 * Grid.LEVEL_HEIGHT:
				tall.append("%s %.0f" % [id, (rock.global_transform * rock.get_aabb()).size.y])
			if not (holder.get_meta("face_ribs", []) as Array).is_empty() and "cliff end" in (holder.get_meta("face_rib_reasons", []) as Array) \
					or "seam end" in (holder.get_meta("face_rib_reasons", []) as Array):
				ribbed.append(id)
		liners += (window.views[id] as Node).find_children("Liner", "Node3D", true, false).size()
	check(tall.is_empty(), "No face of the place is taller than a level and a half (27.6): %s" % [tall])
	check(ribbed.is_empty(), "and none ends in a rib: %s" % [ribbed])
	check(liners >= 8, "The rooms round the void hang their curtains of rock: %d" % liners)
	var meshes: Array[PackedVector3Array] = triangles()
	# The band between the levels: level across the void from over the Ice Mound's middle, west to east, at the height
	# halfway between the first turn's void floor and the Dry Stream's head, the line meets rock under 60819.
	var band: float = (east.x + east.y) * 0.5
	var from := Vector3(place("60221").x, band, place("60221").z)
	check(blocked(meshes, from, from + Vector3(14.0, 0.0, 0.0)), "Between the levels the east side of the void is rock at %.1f" % band)
	var west_band: float = (deep.x + deep.y) * 0.5
	var from_west := Vector3(place("60220").x, west_band, place("60220").z)
	check(blocked(meshes, from_west, from_west + Vector3(-14.0, 0.0, 0.0)), "and the west side under the second turn at %.1f" % west_band)

	var lid: int = 0
	for id: String in ["60835", "60836", "60840"]:
		lid += rock_over(frame, layout.storey_of("60816"), layout.rect_of(id))
	check(lid == 0, "The rock round the first turn's storey leaves the shaft's falls open: %d points over them" % lid)

	await go("60190")
	var below_rim: Array[PackedVector3Array] = triangles()
	var ice: float = place("60220").y
	var ends: Dictionary[Vector2i, Vector2] = ShaftBottom.shaft_ends(layout, frame)
	check(ends.size() == 3, "Three cells of the shaft have no room under them: %s" % ends)
	for cell: Vector2i in ends:
		var over: Vector3 = ChimneyShaft.in_window(Vector2(cell), 0.0, window.origin)
		check(not blocked(below_rim, Vector3(over.x, place("60842").y - 1.0, over.z), Vector3(over.x, ice + 1.0, over.z)),
			"From the rim the shaft is open over %s" % cell)
		check(blocked(below_rim, Vector3(over.x, ice + 1.0, over.z), Vector3(over.x, ice - 1.0, over.z)), "and ends on the ice at %.1f" % ice)

	await go("60221")
	app.camera_controller.set_first_person(true)
	await settle_scene()
	check(window.views.has("60816") and window.views.has("60842"), "From the floor, through the eyes, the turns overhead are drawn")
	var floor_view: MapRoomView = window.views["60221"]
	var west_view: MapRoomView = window.views["60220"]
	check(floor_view.open_over and floor_view.ceiling == null and west_view.ceiling == null, "The floor rooms have no ceiling")
	var hung: Array[String] = []
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view.ceiling != null and view.ceiling.visible and view.global_position.y > floor_view.global_position.y + Grid.LEVEL_HEIGHT * 0.5:
			hung.append(id)
	check(hung.is_empty(), "No room overhead shows a ceiling from under its floor: %s" % [hung])
	var up: Array[PackedVector3Array] = triangles()
	var clear: int = 0
	for ix: int in range(3):
		for iz: int in range(3):
			var foot: Vector3 = place("60221") + Vector3(-4.0 + ix * 4.0, 2.0, -4.0 + iz * 4.0)
			if not blocked(up, foot, Vector3(foot.x, place("60816").y, foot.z)):
				clear += 1
	check(clear >= 7, "Straight up from the Ice Mound the shaft is open to the first turn's height: %d of 9 lines" % clear)
	app.camera_controller.set_first_person(false)
	print("Chasm smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
