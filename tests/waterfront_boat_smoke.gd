# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func _add_room(map: MapCatalogue, id: String, name: String, terrain: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": exits[direction], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})


func _baked_rows(records: Dictionary) -> WorldRows:
	var index: Dictionary = {}
	var starts := PackedInt64Array()
	var bytes := PackedByteArray()
	var i: int = 0
	for id: String in records:
		index[id] = i
		starts.append(bytes.size())
		bytes.append_array(var_to_bytes(records[id]))
		i += 1
	starts.append(bytes.size())
	var rows := WorldRows.new()
	var room_defaults: Dictionary = {
		"water_kinds": [0.0, 0.0, 0.0, 0.0],
		"natural_terrain": "",
		"look": {},
	}
	rows.fill({"head": {}, "defaults": {"room": room_defaults}, "tables": {"rooms": {
		"index": index, "starts": starts, "bytes": bytes, "defaults": "room", "nested": {}, "packed": ""}}})
	return rows


func run() -> void:
	var catalogue := MapCatalogue.new()
	_add_room(catalogue, "10", "Wooden Wharf", "CITY", Vector3i(0, 0, 0), {"south": ["20"], "east": ["30"]})
	_add_room(catalogue, "20", "The River", "WATER", Vector3i(0, -1, 0), {"north": ["10"]})
	_add_room(catalogue, "30", "Dry Quay", "CITY", Vector3i(1, 0, 0), {"west": ["10"]})
	_add_room(catalogue, "40", "Instance Quay", "CITY", Vector3i(2, 0, 0), {"west": ["30"]})
	catalogue.layout.grounds = {
		"10": {"floor": 0.0},
		"20": {"floor": -1.2},
		"30": {"floor": 0.0},
		"40": {"floor": 0.0},
	}
	var wharf_front: Dictionary = {"kind": "dock", "deck": "planks", "water_sides": ["south"]}
	var dry_front: Dictionary = {"kind": "quay", "deck": "stone", "water_sides": []}
	var instance_quay: Dictionary = {"kind": "quay", "deck": "stone", "water_sides": ["south"]}
	BakedRooms.install(catalogue, _baked_rows({
		"10": {"wharf": true, "waterfront": wharf_front},
		"20": {"natural_terrain": "WATER"},
		"30": {"waterfront": dry_front},
		"40": {"waterfront": instance_quay},
	}))
	var spec: Dictionary = {"place": "water", "footprint": 0.5, "length": 3.0}
	var vessel_spec: Dictionary = {"place": "water", "footprint": 1.26, "length": 6.5}

	var wharf_view := MapRoomView.new()
	wharf_view.id = "10"
	wharf_view.deck_front = wharf_front

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var taken: Array[Vector3] = []
	var vessel_slot: Dictionary = PropSlots.water_slot(wharf_view, catalogue, vessel_spec, taken, rng)
	check(not vessel_slot.is_empty() and str(vessel_slot.get("afloat", "")) == "20",
		"A vessel on a wharf with a water side moors afloat across the water edge")
	check(absf(Vector3(vessel_slot["position"]).z) > Grid.SIZE * 0.5,
		"The moored vessel stands beyond the wharf edge")
	taken.append_array(PropSlots.footprints(vessel_spec, vessel_slot))

	var boat_slot: Dictionary = PropSlots.water_slot(wharf_view, catalogue, spec, taken, rng)
	check(not boat_slot.is_empty() and str(boat_slot.get("afloat", "")) == "20",
		"A boat in a wharf room with a water side stands afloat beyond the edge")
	check(absf(Vector3(boat_slot["position"]).z) > Grid.SIZE * 0.5,
		"The moored boat stands beyond the wharf edge")
	var vessel_pos: Vector3 = Vector3(vessel_slot["position"])
	var boat_pos: Vector3 = Vector3(boat_slot["position"])
	check(Vector2(vessel_pos.x - boat_pos.x, vessel_pos.z - boat_pos.z).length() > 1.0,
		"The moored boat does not overlap the taken vessel")

	var crowded: Array[Vector3] = []
	for x: float in [-7.0, -4.0, -1.0, 1.0, 4.0, 7.0]:
		crowded.append(Vector3(x, Grid.SIZE * 0.5 + PropSlots.MOORED_OUT, 2.5))
	var fallback_slot: Dictionary = PropSlots.water_slot(wharf_view, catalogue, spec, crowded, rng)
	check(not fallback_slot.is_empty() and str(fallback_slot.get("afloat", "")) == "20",
		"A crowded mooring still keeps the least-crowded water slot instead of vanishing")

	var dry_view := MapRoomView.new()
	dry_view.id = "30"
	dry_view.deck_front = dry_front
	var no_mooring: Dictionary = PropSlots.water_slot(dry_view, catalogue, spec, [], rng)
	check(no_mooring.is_empty(), "A waterfront room with no adjacent water and empty water_sides has no mooring")

	var instance_view := MapRoomView.new()
	instance_view.id = "40"
	instance_view.deck_front = instance_quay
	var no_fallback: Dictionary = PropSlots.water_slot(instance_view, catalogue, spec, [], rng)
	check(no_fallback.is_empty(),
		"Without an adjacent water room or baked frame-land mooring, PropSlots.moorings has no fallback")

	var baked_moorings: Array = [{"side": 3, "level": -1.2, "signs": [1]}]
	var baked_slot: Dictionary = PropSlots.water_slot(instance_view, catalogue, spec, [], rng, baked_moorings)
	var baked_pos: Vector3 = Vector3(baked_slot.get("position", Vector3.ZERO))
	check(not baked_slot.is_empty() and absf(baked_pos.y - (-1.2)) < 0.001 and baked_pos.z > Grid.SIZE * 0.5 and baked_pos.x < 0.0,
		"A baked frame-land mooring places the boat at water-surface height on the wet half only")

	check(OverlaySchema.patch_error({"boat_ashore": true}).is_empty()
		and not OverlaySchema.patch_error({"boat_ashore": "yes"}).is_empty(),
		"OverlaySchema validates boat_ashore as a boolean flag")

	wharf_view.free()
	dry_view.free()
	instance_view.free()
	print("Waterfront boat smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
