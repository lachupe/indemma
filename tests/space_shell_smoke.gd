# tier: map
extends "res://tests/test_support.gd"

# A model standing over a miniature's own rooms (LocalSpaceRoot.build_shell(), a space's hand `model`): the place as
# it looks from outside, in place of its lids, off while the body is inside. The user, 2026-10-08, of the Prancing
# Pony: "place the render, but hide it when people enter it, as a miniature? Do we even have such a mode?"
#
#   ./run.sh --headless --script tests/space_shell_smoke.gd -- --map=/path/to/arda.xml
#
# With the map, under the shipped layers (data/overlays/spaces.json gives the Pony its model, the inn made for it):
# - the Pony is still a miniature of five rooms at their places in Bree, and now has a shell and no lid;
# - the shell stands on the place's footprint, within it, its front on the footprint's front, towards the street,
#   on a ground of its own, and the rooms under it are not drawn while it stands;
# - its door room (117079) stands under the model's round door, and the way in from the street is at the porch
#   (FIX.117 (a): the rooms laid again under the kept model, tools/place_by_hand/prancing_pony.json);
# - from the street it is drawn, and see-through only while it stands in the look; with the body in any of the five
#   rooms it is off and the rooms are seen; back in the street it stands again;
# - every other miniature keeps its lids (no shell without a `model`), and a model that does not load leaves the lids;
# - Bree's guard tower at the East Gate has the Timberstone Tower House as its shell, its storeys tall (`model_height`),
#   clear of the gate's own cell, off with the body inside (2026-10-10).

const MapSource = preload("res://tests/map_source.gd")
const ROOMS: Array[String] = ["117079", "117080", "117610", "117611", "117612"]
## The inn's door room, entered north from the Sign of the Prancing Pony Inn (117078).
const DOOR_ROOM: String = "117079"
## How far east of the Pony model's middle its round door is, in world units (FIX.117 (a), measured on branch looks).
const PONY_DOOR: float = 1.1
## Bree's guard tower north of the East Gate (120219), with the Timberstone Tower House over it (2026-10-10).
## A room of the tower (the Guard Watering Hole), which finds its space (space_holding()).
const TOWER_ROOM: String = "117641"
const GATE: String = "120219"

var failed: bool = false
var app: MapExplorer
## The Pony's space and the tower's, found by a room of each when the map is loaded.
var pony_id: StringName
var tower_id: StringName

func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "The window settled")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	check(OverlaySchema.space_error({"model": "res://assets/nature/fantasytown/watermill.glb"}).is_empty()
		and not OverlaySchema.space_error({"model": "res://assets/no/such.glb"}).is_empty(), "A space's `model` is the res:// path of a .glb the project has")
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var layout: MapLayout = app.catalogue.layout
	pony_id = space_holding(layout, DOOR_ROOM)
	tower_id = space_holding(layout, TOWER_ROOM)
	var record: Dictionary = layout.space(pony_id)
	check(str(record.get("display", "")) == "miniature" and str(record.get("model", "")).ends_with("Prancing_Pony_Inn.glb"),
		"The Prancing Pony is a miniature with a model: %s %s" % [record.get("display"), record.get("model")])
	app.navigator.request_room("117078", true)
	await settle_scene()
	var pony: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and pony.roofs.is_empty() and pony.icon == null and pony.cap == null,
		"From the street it has its shell and no lid: shell %s, lids %d" % [pony != null and pony.shell != null, pony.roofs.size() if pony != null else -1])
	if pony == null or pony.shell == null:
		end_test(1)
		return
	var camera: Camera3D = root.get_camera_3d()
	var street: Vector3 = app.window.view_of("117078").global_position
	app.window.transparent_walls = true
	pony.update_lids(camera, street, true, "117078")
	for id: String in ROOMS:
		check(app.window.view_of(id) != null and layout.space_of(id) == pony_id and not app.window.view_of(id).visible,
			"%s is built at its place under it, and not drawn while the model stands" % id)
	check(pony.shell.get_node_or_null("ShellGround") != null, "The model stands on a ground of its own")
	# On the footprint: the model's box within the place's 32 x 32, about its middle.
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ZERO)
	var box: AABB = pony.shell.global_transform * pony.shell.extent
	var rooms_box := AABB()
	for id: String in ROOMS:
		var view: MapRoomView = app.window.view_of(id)
		var half: Vector3 = view.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE * 0.5)
		var here := AABB(view.global_position - half.abs(), half.abs() * 2.0)
		rooms_box = here if id == ROOMS[0] else rooms_box.merge(here)
	print("The shell: %s over the rooms %s, footprint %s" % [box, rooms_box, size])
	# The street is south of the inn: +z. The model's front (its porch) on the footprint's front, the inn 32 wide.
	check(box.size.x <= size.x + 0.1 and box.size.x > size.x - 1.0 and box.size.z <= size.y + 0.1 and box.size.y > 10.0 and box.size.y < 16.0
		and absf(box.get_center().x - rooms_box.get_center().x) < 1.0 and absf(box.end.z - rooms_box.end.z) < 0.2,
		"The inn stands on the footprint, as wide as its rooms, its front on the street: %s, rooms %s" % [box, rooms_box])
	# FIX.117 (a): the door room under the model's porch. The inn's rooms are laid by hand (tools/place_by_hand/
	# prancing_pony.json) so that the door room stands in the middle under the model's round door, PONY_DOOR east of the
	# model's middle, and the way in from the street is near it; it was the east column, 10.7 east, the way in 9.6 off.
	var door_room: MapRoomView = app.window.view_of(DOOR_ROOM)
	var porch: float = box.get_center().x + PONY_DOOR
	var door_half: float = absf((door_room.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, 0.0)).x)
	check(absf(door_room.global_position.x - porch) < door_half and absf(door_room.global_position.x - porch) < 1.0,
		"The door room stands under the model's door: its middle %.2f, the door %.2f, half its width %.2f" % [door_room.global_position.x, porch, door_half])
	var doorways: PackedVector3Array = app.walker.doorways("117078", DOOR_ROOM, "north", street, door_room.global_position)
	check(not doorways.is_empty() and absf(doorways[0].x - porch) < 3.0,
		"The way in from the street is at the porch: %s, the door at %.2f" % [doorways, porch])
	# From the street, the camera south of the body looking north: drawn, and solid (it is behind the body).
	pony.update_lids(camera, street, true, "117078")
	check(pony.shell.visible, "From the street the model is drawn")
	check(pony.shell.blocks(box.get_center() + Vector3(0.0, 40.0, 0.0), box.get_center()) and not pony.shell.blocks(street + Vector3(0.0, 30.0, 40.0), street),
		"It is in the look only where the line of sight comes through it")
	for id: String in ROOMS:
		pony.update_lids(camera, app.window.view_of(id).global_position, true, id)
		check(not pony.shell.visible and app.window.view_of(id).visible, "With the body in %s the model is off and the room is drawn" % id)
	pony.update_lids(camera, street, true, "117078")
	check(pony.shell.visible and not app.window.view_of("117079").visible, "and stands again, over rooms not drawn, once the body is back in the street")
	# Walking in for real: the window's own pass takes it off.
	app.navigator.request_room("117079", true)
	await settle_scene()
	await await_frames_until(func() -> bool:
		var now: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
		return now != null and now.shell != null and not now.shell.visible)
	pony = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and not pony.shell.visible and pony.roofs.is_empty() and app.window.view_of("117079") != null
		and app.window.view_of("117079").visible and app.window.view_of("117610").visible, "Walked into, the inn shows its rooms: no model, no lid")
	app.navigator.request_room("117078", true)
	await settle_scene()
	await await_frames_until(func() -> bool:
		var now: LocalSpaceRoot = app.window.local_spaces.space_roots.get(pony_id)
		return now != null and now.shell != null and now.shell.visible and app.window.view_of("117079") != null and not app.window.view_of("117079").visible)
	pony = app.window.local_spaces.space_roots.get(pony_id)
	check(pony != null and pony.shell != null and pony.shell.visible and not app.window.view_of("117079").visible, "Walked out again, the inn stands and its rooms are not drawn")
	# Every other miniature in the window is as it was: a shell only where a `model` is said.
	var shells: Array[String] = []
	var lids: int = 0
	for key: Variant in app.window.local_spaces.space_roots:
		var other: LocalSpaceRoot = app.window.local_spaces.space_roots[key]
		if other.shell != null:
			shells.append(str(key))
		lids += other.roofs.size()
	check(shells.filter(func(key: String) -> bool: return key != str(tower_id)) == [str(pony_id)] and lids > 0, "Only the Pony (and the gate tower) has a shell, and the other houses of Bree keep their lids: %s, %d lids" % [shells, lids])
	await tower_checks(layout)
	await decaying_tower_checks(layout)
	if not failed:
		print("PASS: a miniature's model stands over its rooms and comes off while the body is inside")
	end_test(1 if failed else 0)

## The guard tower at the East Gate: a shell from the gate, over the tower's rooms, its door (the file's front) to
## the gate, the gate's own cell clear; off with the body inside.
func tower_checks(layout: MapLayout) -> void:
	var record: Dictionary = layout.space(tower_id)
	check(str(record.get("model", "")).ends_with("Bree_East_Gate_Tower.glb"), "The gate tower has its model: %s" % record.get("model"))
	app.navigator.request_room(GATE, true)
	await settle_scene()
	var tower: LocalSpaceRoot = app.window.local_spaces.space_roots.get(tower_id)
	check(tower != null and tower.shell != null, "From the East Gate the tower has its shell")
	if tower == null or tower.shell == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var gate: MapRoomView = app.window.view_of(GATE)
	tower.update_lids(camera, gate.global_position, true, GATE)
	var box: AABB = tower.shell.global_transform * tower.shell.extent
	var half: Vector3 = (gate.global_transform.basis * Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE * 0.5)).abs()
	var gate_box := AABB(gate.global_position - half + Vector3(0.05, 0.0, 0.05), half * 2.0 - Vector3(0.1, -20.0, 0.1))
	print("The gate tower: %s, the gate's cell %s" % [box, gate_box])
	# 24 tall and 4 east of its footprint's middle since 2026-10-10 (the user: "could be a bit smaller and more to the
	# right"): `model_height`, `model_shift`.
	check(tower.shell.visible and box.size.y > 20.0 and box.size.y <= 24.1 and not box.intersects(gate_box),
		"It stands its storeys tall (model_height 24), clear of the gate's own cell: %s, gate %s" % [box, gate_box])
	# The Guard Watering Hole (117641), the tower's room off the gate.
	var guard: String = "117641"
	check(app.window.view_of(guard) != null and layout.space_of(guard) == tower_id, "The Watering Hole is a room of the tower")
	if app.window.view_of(guard) != null:
		tower.update_lids(camera, app.window.view_of(guard).global_position, true, guard)
		check(not tower.shell.visible, "With the body in the tower (%s) the model is off" % guard)

## The Decaying Tower on the Road to Fornost (MAPEDIT.28; the user, 2026-10-15: a ruined tower model, a bit bigger than
## usual): its two rooms (117950, 117951 over it) inside the camp's miniature under the overgrown watchtower, drawn
## twice its footprint (`model_scale`), standing from North of a Decaying Tower (117943) clear of the rock of the room
## south of the camp, and off with the body in the tower.
func decaying_tower_checks(layout: MapLayout) -> void:
	var space: StringName = space_holding(layout, "mume:1064925")
	var record: Dictionary = layout.space(space)
	check(str(record.get("model", "")).ends_with("Overgrown_Watchtower.glb"), "The Decaying Tower has the ruined tower's model: %s" % record.get("model"))
	app.navigator.request_room("117943", true)
	await settle_scene()
	var tower: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space)
	check(tower != null and tower.shell != null, "From North of a Decaying Tower (117943) the tower has its shell")
	if tower == null or tower.shell == null:
		return
	var camera: Camera3D = root.get_camera_3d()
	var north: MapRoomView = app.window.view_of("117943")
	tower.update_lids(camera, north.global_position, true, "117943")
	var box: AABB = tower.shell.global_transform * tower.shell.extent
	print("The Decaying Tower: %s" % box)
	# "A bit bigger than usual" (model_scale 2.0): larger than its footprint gives, its rooms' cell (a seventh of a cell
	# across in the camp's miniature) and more.
	check(tower.shell.visible and box.size.y > box.size.x and box.size.y > 3.5, "It stands, tall and larger than its footprint: %s" % box)
	app.navigator.request_room("117950", true)
	await settle_scene()
	if app.window.view_of("117950") != null:
		tower.update_lids(camera, app.window.view_of("117950").global_position, true, "117950")
		check(not tower.shell.visible, "With the body in the tower (117950) the model is off")
	# No rock of the world's size stands against the camp's miniature (the bake's sides): the band of Brushy
	# Creekbed (117816, south of the camp) stood as spires round the tower.
	# Read from the creek itself (FIX.597): the window round the tower's room need not reach it (the camp's rooms and the land
	# round its miniature are another window than the world's creek), and a check on a room not built checked nothing.
	app.navigator.request_room("117816", true)
	await settle_scene()
	var creek: MapRoomView = app.window.view_of("117816")
	var spires: Array[String] = []
	if creek != null:
		var flat := Rect2(box.position.x - 1.0, box.position.z - 1.0, box.size.x + 2.0, box.size.z + 2.0)
		for node: Node in creek.find_children("*", "VisualInstance3D", true, false):
			var piece: AABB = (node as Node3D).global_transform * (node as VisualInstance3D).get_aabb()
			# Its ground (the floor, its soil skirt) is no rock standing.
			if str(creek.get_path_to(node)).begins_with("Ground"):
				continue
			if (node as Node3D).is_visible_in_tree() and piece.size.y > 1.0 and flat.intersects(Rect2(piece.position.x, piece.position.z, piece.size.x, piece.size.z)):
				spires.append(str(creek.get_path_to(node)))
	check(creek != null and spires.is_empty(), "No rock of Brushy Creekbed (117816) stands against the tower: %s" % [spires.slice(0, 4)])
