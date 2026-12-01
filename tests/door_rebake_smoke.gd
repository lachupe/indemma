# tier: fast
extends "res://tests/test_support.gd"

# FEAT.207 step 3, the door re-bake of a hand edit, on a small made map: the rooms mode of the edge bake (EdgeTable.patch(), what
# bake/steps/bake_edges.gd --rooms writes) and the client's patch layer (EdgeWays.lay_patch()):
#   the patch holds exactly the faces that touch the edited room (its sides, the room across);
#   its door records are the ones a full build gives for those faces (same code, no copy);
#   laid over the base table it changes those faces and no other; a patch made over another edges file is ignored;
#   DoorRebake (the editor's hook) names the rooms whose door fields changed, and the tool's arguments.
#
#   ./run.sh --headless --script tests/door_rebake_smoke.gd

const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, door: String = "") -> Dictionary:
	var all: Array = ["EXIT"]
	if not door.is_empty():
		all.append("DOOR")
	return {"flags": all, "outgoing": [target], "door_name": door, "door_flags": [], "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": [terrain], "description": ["A room."]}, "exits": exits})

func make_map() -> Array:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "INDOORS", {"east": exit_to("2", "door"), "north": exit_to("3", "gate")})
	add_room(map, "2", [1, 0, 0], "INDOORS", {"west": exit_to("1", "door")})
	add_room(map, "3", [0, 1, 0], "INDOORS", {"south": exit_to("1", "gate")})
	add_room(map, "10", [10, 0, 0], "FIELD", {"east": exit_to("11", "gate")})
	add_room(map, "11", [11, 0, 0], "FIELD", {"west": exit_to("10", "gate")})
	var overlay := MapOverlay.new()
	PropsLayerFixture.lay(overlay, map)
	map.layout.apply_spaces(overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

func owner_of(map: MapCatalogue, overlay: MapOverlay) -> EdgeWays:
	var owner := EdgeWays.new(map, overlay, map.layout)
	map.layout.edge_ways = owner
	return owner

func run() -> void:
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	var base_table: Dictionary = EdgeTable.build(owner_of(map, overlay), map)
	var path: String = test_path("door_rebake_base.json.gz")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(EdgeTable.encode(base_table))
	file.close()
	var base: String = EdgeTable.base_of(path)
	check(not base.is_empty(), "the kept edges file has a stamp")

	# The hand edit: a smaller door on room 1's east side.
	overlay.set_room_entry("1", {"door_sizes": {"east": 0.6}})
	var edited: EdgeWays = owner_of(map, overlay)
	var full: Dictionary = EdgeTable.build(edited, map)
	var patch: Dictionary = EdgeTable.patch(edited, map, ["1"], base)

	var expected: Array = ["1:east", "1:north", "1:south", "1:west", "2:west", "3:south"]
	check_eq(patch["faces"], expected, "the patch speaks for the edited room's sides and the rooms across, no others")
	check_eq(patch["base"], base, "the patch carries the kept file's stamp")
	var same: bool = true
	for face: Variant in patch["faces"]:
		same = same and JSON.stringify((patch["doors"] as Dictionary).get(face, {})) == JSON.stringify((full["doors"] as Dictionary).get(face, {}))
	check(same, "each patched face's door is the full build's")
	for face: Variant in patch["doors"]:
		check((patch["doors"] as Dictionary).has(face) and (full["doors"] as Dictionary).has(face), "%s: a door in both" % face)
	check(float((patch["doors"] as Dictionary)["1:east"].get("size", 1.0)) == 0.6, "the edit shows in the patched door (size 0.6)")
	var by_key: Dictionary = {}
	for edge: Dictionary in full["edges"]:
		by_key[JSON.stringify(edge)] = true
	var edges_same: bool = not (patch["edges"] as Dictionary).is_empty()
	for edge: Variant in (patch["edges"] as Dictionary).values():
		edges_same = edges_same and by_key.has(JSON.stringify(edge))
	check(edges_same, "each patched edge record is the full build's")

	# The patch on disk, as the tool writes it and the client reads it.
	var text: String = JSON.stringify(patch, "", true)
	var read: Dictionary = JSON.parse_string(text)

	# Laid over the base table, only the patched faces change.
	var reader := EdgeWays.new(map, overlay, map.layout)
	check(reader.use_baked(path, ""), "the base table reads")
	var before: Dictionary = {}
	for id: Variant in map.rooms:
		for direction: String in EdgeWays.SIDE_DIRS:
			before["%s:%s" % [id, direction]] = JSON.stringify(reader.door(str(id), direction))
	check(reader.lay_patch(read), "a patch over this edges file lays")
	var changed: Array = []
	var now_full: bool = true
	for id: Variant in map.rooms:
		for direction: String in EdgeWays.SIDE_DIRS:
			var face: String = "%s:%s" % [id, direction]
			var door: String = JSON.stringify(reader.door(str(id), direction))
			if door != before[face]:
				changed.append(face)
			# the full build as the file holds it: through JSON, as the patch was (whole numbers read back as floats)
			now_full = now_full and door == JSON.stringify(JSON.parse_string(JSON.stringify(full["doors"].get(face, {}))))
	changed.sort()
	check_eq(changed, ["1:east", "2:west"], "laying the patch changes the edited door's two faces and no other")
	check(now_full, "with the patch, every face's door is the full build's")
	check_eq(reader.patched_faces().size(), (patch["faces"] as Array).size(), "the layer holds the patch's faces")

	# A patch made over another edges file is ignored.
	var stale: Dictionary = read.duplicate(true)
	stale["base"] = "0000"
	var other := EdgeWays.new(map, overlay, map.layout)
	check(other.use_baked(path, ""), "a second reader reads the table")
	check(not other.lay_patch(stale), "a patch whose base does not match is ignored")
	check(other.patched_faces().is_empty(), "and nothing of it is laid")
	check(JSON.stringify(other.door("1", "east")) == before["1:east"], "the old door stands")
	var bare := EdgeWays.new(map, overlay, map.layout)
	check(not bare.lay_patch(read), "no baked table: ignored")

	# The editor's hook: which rooms a save re-bakes.
	var held: Dictionary = DoorRebake.snapshot_of(overlay)
	check_eq(DoorRebake.touched(held, held), [], "nothing changed, nothing re-baked")
	overlay.set_room_entry("2", {"door_looks": {"west": "rock"}})
	check_eq(DoorRebake.touched(held, DoorRebake.snapshot_of(overlay)), ["2"], "a door look added to room 2 names room 2")
	check_eq(DoorRebake.touched(DoorRebake.snapshot_of(overlay), held), ["2"], "and taking it away does too")
	check_eq(DoorRebake.arguments("t.sh", ["2", "7"], "/m.xml", "/o.json"), PackedStringArray(["t.sh", "--rooms=2,7", "--map=/m.xml", "--overlay=/o.json"]),
		"the tool's arguments")

	DirAccess.remove_absolute(path)
	end_test(1 if failed else 0)
