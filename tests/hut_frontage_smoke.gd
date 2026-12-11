# tier: map
extends "res://tests/test_support.gd"

# TODO Y.13: huts seen beside a room, drawn as frontage pieces along its side (the user, 2026-10-04: "huts seen beside
# a room become frontage pieces along its side (culture by region, no mannish huts in elven places)").
#
#   ./run.sh --headless --script tests/hut_frontage_smoke.gd
#   ./run.sh --headless --script tests/hut_frontage_smoke.gd -- --map=$(tools/store_paths.py map)
#
# Without a map, on synthetic rooms: a `hut` prop the readings' layer writes (tools/props_bake.py hut_frontage())
# stands against the side its name says, its back to that side and its front to the room, keeps its evidence on its
# node, and keeps clear of the middle; on a side with a way out it stands beside the way, in the corner square; every
# look builds within the hut's footprint and on the ground. With a map, over the shipped layers: every hut the layer
# writes is outside the elven regions, and none stands on a side whose way out leads into a room that is a hut (that
# hut is a room, drawn in its own cell). Which rooms get a hut, and why the others do not, is
# tests/test_props_bake.py's. Nothing is rendered.

var failed: bool = false
var app: Node3D

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, name: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": name if not name.is_empty() else "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(map: MapCatalogue, a: String, direction: String, b: String, back: String) -> void:
	map.rooms[a]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]}
	map.rooms[b]["exits"][back] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]}

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var spec: Dictionary = PropNames.kinds().get("hut", {})
	check(str(spec.get("place", "")) == "wall" and float(spec.get("depth", 0.0)) > 2.0, "The hut is a wall kind that reaches into the room: %s" % str(spec))
	check_looks(spec)
	await check_placement(spec)
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		check_real_map(map_path)
	end_test(1 if failed else 0)

## Every look of the hut (the kind's appearances) builds, on the ground, within HUT_WIDTH by HUT_DEPTH and under the
## height of a room's walls with its roof; a ruined one stands lower than the whole one.
func check_looks(spec: Dictionary) -> void:
	var heights: Dictionary[String, float] = {}
	for look: String in spec.get("appearances", {}):
		var view := RoomObjectView.new()
		view.build("hut", look)
		var extent := AABB()
		var first: bool = true
		for child: Node in view.find_children("*", "MeshInstance3D", true, false):
			var drawn := child as MeshInstance3D
			var local: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
			extent = local if first else extent.merge(local)
			first = false
		check(not first, "The %s hut builds" % look)
		check(extent.position.y > -0.05 and extent.position.y < 0.05, "The %s hut stands on the ground: %.2f" % [look, extent.position.y])
		check(extent.size.x <= ObjectDwellings.HUT_WIDTH + 0.25 and absf(extent.position.z) <= ObjectDwellings.HUT_DEPTH / 2.0 + 0.2
			and extent.end.z <= ObjectDwellings.HUT_DEPTH / 2.0 + 0.2, "The %s hut fits its footprint: %s" % [look, str(extent)])
		check(extent.end.y > 1.2 and extent.end.y < 3.2, "The %s hut is a hut's height: %.2f" % [look, extent.end.y])
		heights[look] = extent.end.y
		view.free()
	for look: String in heights:
		if look.ends_with("_ruined"):
			check(heights[look] < heights[look.trim_suffix("_ruined")], "The ruined %s hut stands lower than the whole one" % look.trim_suffix("_ruined"))

## Two fields: room 1, ways out east and south, its hut on the north (closed); room 4, ways out north and east, its hut
## on the north too, where the way out is.
func check_placement(spec: Dictionary) -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "Bushy Plains")
	add_room(map, "2", Vector3i(1, 0, 0), "FIELD")
	add_room(map, "3", Vector3i(0, -1, 0), "FIELD")
	link(map, "1", "east", "2", "west")
	link(map, "1", "south", "3", "north")
	add_room(map, "4", Vector3i(6, 0, 0), "FIELD", "Windswept Field")
	add_room(map, "5", Vector3i(7, 0, 0), "FIELD")
	add_room(map, "6", Vector3i(6, 1, 0), "FIELD")
	link(map, "4", "east", "5", "west")
	link(map, "4", "north", "6", "south")
	var evidence: String = 'reading (tools/props_bake.py, Y.4): hut "beside a small hut" (a small hut; to the north) [a hut beside the room (Y.13)]'
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", {"add": [{"prop": "hut:timber@north", "origin": "reading", "evidence": evidence}]})
	overlay.set_room_entry("4", {"add": [{"prop": "hut:round@north", "origin": "reading", "evidence": evidence}]})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "1")
	app.navigator.confirm_room("1", true)
	for frame: int in range(20):
		await process_frame
	app.window.settle_now()
	var half: float = Grid.SIZE / 2.0
	for id: String in ["1", "4"]:
		var holder: Node3D = hut_in(id)
		check(holder != null, "Room %s builds its hut" % id)
		if holder == null:
			continue
		check(str(holder.get_meta("evidence", "")) == evidence and str(holder.get_meta("origin", "")) == "reading",
			"Room %s's hut keeps its evidence: %s" % [id, str(holder.get_meta("evidence", ""))])
		check(bool(holder.get_meta("movable", false)), "Room %s's hut can be moved by a hand" % id)
		var point := Vector3(holder.position.x, 0.0, holder.position.z)
		check(point.z < -half + 2.0, "Room %s's hut stands against the north side: %s" % [id, str(point)])
		check(absf(angle_difference(holder.rotation.y, 0.0)) < 0.01, "Room %s's hut faces into the room: yaw %.2f" % [id, holder.rotation.y])
		var extent: AABB = holder.get_meta("extent", AABB())
		check(extent.position.z > -half - point.z - 0.05 and point.z + extent.position.z >= -half - 0.05,
			"Room %s's hut does not reach past its side: back at %.2f" % [id, point.z + extent.position.z])
		var circles: Array[Vector3] = PropSlots.footprints(spec, {"position": point, "yaw": holder.rotation.y})
		for circle: Vector3 in circles:
			check(not RoomArea.of(app.window.views[id]).on_area(Vector3(circle.x, 0.0, circle.y), circle.z),
				"Room %s's hut keeps off the active area at %s" % [id, str(circle)])
		check(circles.size() >= 4, "Room %s's hut takes rows of circles into the room: %d" % [id, circles.size()])
		# The terrain's scatter under it is gone (PropSlots.clear_scatter()): nothing of it stands in the hut.
		for circle: Vector3 in circles:
			check(PropSlots.unoccupied(Vector3(circle.x, 0.0, circle.y), circle.z - 0.2, PropSlots.occupied(app.window.views[id])),
				"Room %s's hut has no bush or tree growing through it at %s" % [id, str(circle)])
	var beside: Node3D = hut_in("4")
	if beside != null:
		check(absf(beside.position.x) >= ActiveArea.WAY_HALF + 1.0, "On the side with a way out the hut stands beside the way: %s" % str(beside.position))
	var closed: Node3D = hut_in("1")
	if closed != null:
		check(closed.position.z < -Grid.SIZE / 2 + 2.0, "On a closed side the hut stands against it: %s" % str(closed.position))
	app.queue_free()
	app = null

func hut_in(id: String) -> Node3D:
	if not app.window.views.has(id) or not app.window.views[id].has_node("Props"):
		return null
	for child: Node in app.window.views[id].get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == "hut":
			return child as Node3D
	return null

## Over the shipped layers: no hut in an elven region, none on a side whose way out leads into a hut, each with the
## readings' evidence.
func check_real_map(map_path: String) -> void:
	var catalogue := MapCatalogue.new()
	if not catalogue.load_map(map_path):
		check(false, catalogue.error)
		return
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(""), catalogue), "The shipped layers load: " + overlay.error)
	var hut_room := RegEx.create_from_string("(?i)^inside |\\b(huts?|hovels?|shacks?|sheds?|cabins?|cottages?|shelter|lodge)$")
	var huts: int = 0
	for id: String in catalogue.rooms:
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			var name: String = str(item["prop"])
			if PropNames.kind_of(name) != "hut":
				continue
			huts += 1
			var region: String = overlay.region_of(catalogue, id)
			check(not region in ["grey_havens", "rivendell", "lorien", "valinor"], "No hut in an elven region: room %s (%s)" % [id, region])
			check(str(item.get("evidence", "")).contains("a hut beside the room"), "The hut of room %s keeps its evidence" % id)
			for direction: String in PropNames.side_of(name).replace("north", "north,").replace("south", "south,").split(",", false):
				for target: Variant in catalogue.exits_of(id).get(direction, {}).get("outgoing", []):
					check(hut_room.search(str(catalogue.field(str(target), "name", ""))) == null,
						"The hut of room %s is not the room its %s way leads into" % [id, direction])
	check(huts >= 5, "The shipped layer draws the huts the readings see beside a room: %d" % huts)
	print("hut_frontage: %d huts in the shipped layers" % huts)
