# tier: map
extends "res://tests/test_support.gd"

# Wire what's read, package 5 (TODO Y.13; the user, 2026-10-05: "If possible": barns, stables and houses seen beside a
# room become frontage too, by the hut's rules; where the words see several, as many as fit the side).
#
#   ./run.sh --headless --script tests/frontage_smoke.gd
#   ./run.sh --headless --script tests/frontage_smoke.gd -- --map=$(tools/store_paths.py map)
#
# Without a map, on synthetic rooms: every look of `barn`, `stable` and `house` (data/props/rules.json) builds on the
# ground within its footprint (ObjectDwellings.FRONTAGE_SIZE) and a room's height, a ruined one lower than the whole; the
# round door is the Shire house's alone; a `stone` barn and two `house`s of one `add` list (several seen) stand against
# the side their names say, facing the room, apart, with their evidence. With a map, over the shipped layers: no
# frontage in an elven region, the Shire look only in the Shire, each with its quote. Which rooms get one is
# tests/test_props_bake.py's. Nothing is rendered.

var failed: bool = false
var app: Node3D
const KINDS: Array[String] = ["barn", "stable", "house"]

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, name: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": name if not name.is_empty() else "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(map: MapCatalogue, a: String, direction: String, b: String, back: String) -> void:
	map.rooms[a]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]}
	map.rooms[b]["exits"][back] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]}

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	for kind: String in KINDS:
		var spec: Dictionary = PropNames.kinds().get(kind, {})
		check(str(spec.get("place", "")) == "wall" and bool(spec.get("clears", false)) and float(spec.get("depth", 0.0)) > 2.0,
			"The %s is a wall kind that reaches into the room and clears the scatter: %s" % [kind, str(spec)])
		check_looks(kind, spec)
	await check_placement()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		check_real_map(map_path)
	end_test(1 if failed else 0)

func extent_of(view: Node3D) -> AABB:
	var extent := AABB()
	var first: bool = true
	for child: Node in view.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var local: AABB = NatureKit.relative_transform(drawn, view) * drawn.get_aabb()
		extent = local if first else extent.merge(local)
		first = false
	return extent

func check_looks(kind: String, spec: Dictionary) -> void:
	var size: Vector2 = ObjectDwellings.FRONTAGE_SIZE[kind]
	var heights: Dictionary[String, float] = {}
	for look: String in spec.get("appearances", {}):
		var view := RoomObjectView.new()
		view.build("frontage_" + kind, look)
		check(view.get_child_count() > 0, "The %s %s builds" % [look, kind])
		var extent: AABB = extent_of(view)
		check(absf(extent.position.y) < 0.05, "The %s %s stands on the ground: %.2f" % [look, kind, extent.position.y])
		check(extent.size.x <= size.x + 0.6 and extent.position.z >= -size.y / 2.0 - 0.35 and extent.end.z <= size.y / 2.0 + 0.4,
			"The %s %s fits its footprint: %s" % [look, kind, str(extent)])
		check(extent.end.y > 1.0 and extent.end.y < 5.2, "The %s %s is a farm building's height: %.2f" % [look, kind, extent.end.y])
		heights[look] = extent.end.y
		# A round door (a flat cylinder at the front) on the Shire house only (its built stand-in for the hobbit-hole looks:
		# the hole's, and the stone house's stands as the stone one where the models are not installed).
		var round_door: bool = false
		for child: Node in view.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).mesh is CylinderMesh and absf((child as Node3D).rotation.x - PI / 2) < 0.01:
				round_door = true
		check(round_door == (look in ["shire", "shire_hole"]) or (round_door == false and look == "shire_ruined"), "Only the Shire's look has a round door: %s %s" % [look, kind])
		view.free()
	for look: String in heights:
		if look.ends_with("_ruined"):
			check(heights[look] < heights[look.trim_suffix("_ruined")], "The ruined %s %s stands lower" % [look.trim_suffix("_ruined"), kind])

## Room 1, a field closed north, ways out east and south: two houses of one `add` list on the north (several seen).
## Room 4: a stone barn on the west, closed.
func check_placement() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "Beside the Road")
	add_room(map, "2", Vector3i(1, 0, 0), "FIELD")
	add_room(map, "3", Vector3i(0, -1, 0), "FIELD")
	link(map, "1", "east", "2", "west")
	link(map, "1", "south", "3", "north")
	add_room(map, "4", Vector3i(6, 0, 0), "FIELD", "Grazing Fields")
	add_room(map, "5", Vector3i(7, 0, 0), "FIELD")
	link(map, "4", "east", "5", "west")
	var evidence: String = 'reading (tools/props_bake.py, Y.4): house "Small houses with wooden walls" [a house beside the room (Y.13)]'
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", {"add": [{"prop": "house:stone@north", "origin": "reading", "evidence": evidence},
		{"prop": "house:stone@north", "origin": "reading", "evidence": evidence + " [the second of several]"}]})
	overlay.set_room_entry("4", {"add": [{"prop": "barn:stone@west", "origin": "reading", "evidence": evidence},
		{"prop": "house:timber_cozy@north", "origin": "reading", "evidence": evidence}]})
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
	var houses: Array[Node3D] = all_in("1", "house")
	check(houses.size() == 2, "Both houses of the several stand: %d" % houses.size())
	for holder: Node3D in houses:
		check(holder.position.z < -half + 2.5, "A house stands against the north side: %s" % str(holder.position))
		check(absf(angle_difference(holder.rotation.y, 0.0)) < 0.01, "A house faces into the room: yaw %.2f" % holder.rotation.y)
		check(str(holder.get_meta("evidence", "")).begins_with(evidence) and str(holder.get_meta("origin", "")) == "reading",
			"A house keeps its evidence")
	if houses.size() == 2:
		check(absf(houses[0].position.x - houses[1].position.x) >= 2.0 * 2.2 - 0.01, "The two houses stand apart: %s %s" % [houses[0].position, houses[1].position])
	var barns: Array[Node3D] = all_in("4", "barn")
	check(barns.size() == 1, "Room 4 builds its barn")
	if barns.size() == 1:
		check(barns[0].position.x < -half + 2.5, "The barn stands against the west side: %s" % str(barns[0].position))
	# A Man's house is one of the Meshy cottages, in its own texture (not the town pack's palette).
	var cottages: Array[Node3D] = all_in("4", "house")
	check(cottages.size() == 1, "Room 4 builds its cottage")
	if cottages.size() == 1:
		var meshes: Array[Node] = cottages[0].find_children("*", "MeshInstance3D", true, false)
		check(meshes.size() == 1 and (meshes[0] as MeshInstance3D).material_override == null,
			"The cottage is the Meshy model in its own texture: %d meshes" % meshes.size())
	app.queue_free()
	app = null

func all_in(id: String, kind: String) -> Array[Node3D]:
	var found: Array[Node3D] = []
	if not app.window.views.has(id) or not app.window.views[id].has_node("Props"):
		return found
	for child: Node in app.window.views[id].get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == kind:
			found.append(child as Node3D)
	return found

func check_real_map(map_path: String) -> void:
	var catalogue := MapCatalogue.new()
	if not catalogue.load_map(map_path):
		check(false, catalogue.error)
		return
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(""), catalogue), "The shipped layers load: " + overlay.error)
	var count: Dictionary[String, int] = {}
	for id: String in catalogue.rooms:
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			var name: String = str(item["prop"])
			var kind: String = PropNames.kind_of(name)
			if not kind in KINDS:
				continue
			count[kind] = count.get(kind, 0) + 1
			var region: String = overlay.region_of(catalogue, id)
			check(not region in ["grey_havens", "rivendell", "lorien", "valinor"], "No %s in an elven region: room %s (%s)" % [kind, id, region])
			check(not PropNames.appearance_of(name).begins_with("shire") or region == "shire", "The Shire's look only in the Shire: room %s" % id)
			check(str(item.get("evidence", "")).contains("beside the room"), "The %s of room %s keeps its evidence" % [kind, id])
	check(count.get("house", 0) >= 3, "The shipped layer draws houses beside rooms: %s" % str(count))
	print("frontage: %s in the shipped layers" % str(count))
