extends SceneTree

# Where the player is put on arriving in a room (Walker.player_spot()), for every way in: by each of the room's exits (the
# side it walks in by, or the way up or down it comes by) and by none (mgoto, a login). For each spot: its height against
# the drawn ground under it (the TerrainSurface meshes, figures_ground_probe.drawn_ground()), whether the body there
# crosses a solid mesh of the room (a tree, a rock, a prop: figures_ground_probe.solid_at()), whether its feet are in the well of a
# way up or down (RoomExits.in_stairwell(); a fault for a level arrival, the stair's mouth being where an arrival by a way stands), and how far it stands from
# the room's middle. Diagnosis for the user's "lands in the air / in the tree / almost off the cliff" (MAPEDIT.738, 881, 934).
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/arrival_spots_probe.gd -- --map=/path/to/adra.xml --rooms=2736,2733

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Figures = preload("res://tools/figures_ground_probe.gd")

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void: quit(2))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	app = HeadlessWorld.open_world(self, "arrival_spots_probe")
	if app == null:
		return
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var bad: int = 0
	for id: String in HeadlessWorld.argument("rooms", "").split(",", false):
		if not app.catalogue.rooms.has(id):
			continue
		app.navigator.request_room(id, true)
		await Figures.settle(self, app)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			print("ROOM %s not built" % id)
			continue
		var solids: Dictionary = Figures.solid_triangles(view)
		var cache: Dictionary = {}
		var plate: Dictionary = PlateRim.plate_of(app.catalogue.layout, id)
		print("ROOM %s %s origin %s plate %s spot:player %s" % [id, str(app.catalogue.rooms[id].get("name", "")),
			view.global_transform.origin, plate.get("c", "none"), view.anchors.get("spot:player", {})])
		var ways: Array[String] = [""]
		for direction: String in (app.catalogue.exits_of(id) as Dictionary).keys():
			ways.append(direction)
		for came: String in ways:
			var spot: Vector3 = app.walker.player_spot(id, came)
			var drawn: Dictionary = Figures.drawn_ground(app, spot, cache, solids)
			var hit: String = Figures.solid_at(solids, spot, 0.22, 0.3, 1.3)
			var local: Vector3 = view.to_local(spot)
			var off: float = spot.y - float(drawn["height"])
			var in_well: bool = RoomExits.in_stairwell(view, local, RoomOccupantsFloor.FEET_RADIUS)
			var fault: bool = not hit.is_empty() or is_nan(off) or absf(off) > 0.15 or (in_well and came != "up" and came != "down")
			bad += 1 if fault else 0
			print("  %s from %-5s local (%.2f, %.2f, %.2f) feet %.3f ground %.3f (%s) off %+.3f solid %s well %s" % ["BAD" if fault else "ok ",
				came if not came.is_empty() else "-", local.x, local.y, local.z, spot.y, float(drawn["height"]), drawn["room"], off, hit, "IN" if in_well else "no"])
	print("arrival_spots_probe: %d faulty spots" % bad)
	quit(1 if bad > 0 else 0)
