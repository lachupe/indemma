# tier: map
extends "res://tests/test_support.gd"

var failed: bool = false
var app: Node3D
const KINDS: Array[String] = ["barn", "stable", "house"]

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, name: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": name if not name.is_empty() else "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func link(map: MapCatalogue, a: String, direction: String, b: String, back: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, back, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]})

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	check_evidence_sources()
	for kind: String in KINDS:
		var spec: Dictionary = PropNames.kind_row(kind)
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
		var local: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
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
		var round_door: bool = false
		for child: Node in view.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).mesh is CylinderMesh and absf((child as Node3D).rotation.x - PI / 2) < 0.01:
				round_door = true
		check(round_door == (look in ["shire", "shire_hole"]) or (round_door == false and look == "shire_ruined"), "Only the Shire's look has a round door: %s %s" % [look, kind])
		view.free()
	for look: String in heights:
		if look.ends_with("_ruined"):
			check(heights[look] < heights[look.trim_suffix("_ruined")], "The ruined %s %s stands lower" % [look.trim_suffix("_ruined"), kind])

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
	bake_made_up(map, overlay)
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

static func keeps_evidence(item: Dictionary, patch: Dictionary, description: String) -> bool:
	var evidence: String = TypedRead.text(item, "evidence")
	var kind: String = PropNames.kind_of(TypedRead.text(item, "prop"))
	if item.get("origin") == "reading":
		return evidence.contains("a %s beside the room" % kind)
	if item.get("origin") != "hand" or not TypedRead.flag(item, "authored") or not TypedRead.flag(item, "by_hand"):
		return false
	for source: Dictionary in MapOverlay.listed_items("hand", TypedRead.arr(patch, "hand"), "hand"):
		if source["id"] != item.get("id") or source["prop"] != item.get("prop") or source.get("evidence") != evidence:
			continue
		var parts: PackedStringArray = evidence.split('"')
		for index: int in range(1, parts.size() - 1, 2):
			var quote: String = RoomWords.normalize(parts[index])
			if not quote.is_empty() and description.contains(quote):
				return true
	return false

func check_evidence_sources() -> void:
	var description: String = "a wooden shed stands beside the road"
	var patch := {"hand": [{"prop": "hut", "at": [2, 3], "evidence": 'by hand: "A wooden shed"'}]}
	var item := MapOverlay.listed_items("hand", TypedRead.arr(patch, "hand"), "hand")[0]
	check(not keeps_evidence(item, patch, description), "An unplaced line cannot stand for a hand hut")
	item["by_hand"] = true
	check(keeps_evidence(item, patch, description), "A hand hut preserves its quoted room words")
	check(not keeps_evidence(item, patch, "an empty field"), "A quote from another room is insufficient")
	item["evidence"] = 'by hand: "beside the road"'
	check(not keeps_evidence(item, patch, description), "Another true quote cannot replace the original")
	item["evidence"] = ""
	check(not keeps_evidence(item, patch, description), "Missing hand evidence fails")
	item["origin"] = "reading"
	item["evidence"] = 'reading: "A wooden shed"'
	check(not keeps_evidence(item, patch, description), "A reading still needs the frontage decision")

func check_real_map(map_path: String) -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		return
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var count: Dictionary[String, int] = {}
	for id: String in catalogue.room_table.ids():
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			var name: String = str(item["prop"])
			var kind: String = PropNames.kind_of(name)
			if not kind in KINDS:
				continue
			count[kind] = count.get(kind, 0) + 1
			var region: String = overlay.region_of(catalogue, id)
			check(not region in ["grey_havens", "rivendell", "lorien", "valinor"], "No %s in an elven region: room %s (%s)" % [kind, id, region])
			check(not PropNames.appearance_of(name).begins_with("shire") or region == "shire", "The Shire's look only in the Shire: room %s" % id)
			check(keeps_evidence(item, overlay.resolve(catalogue, id), RoomWords.description_of(catalogue, id)), "The %s of room %s keeps its evidence" % [kind, id])
	check(count.get("house", 0) >= 3, "The shipped layer draws houses beside rooms: %s" % str(count))
	print("frontage: %s in the shipped layers" % str(count))
