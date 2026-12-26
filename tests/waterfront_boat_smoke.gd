# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func _make_room(id: String, name: String, terrain: String, cell: Vector3i, exits: Dictionary) -> Dictionary:
	return {"id": id, "name": name, "terrain": terrain, "x": cell.x, "y": cell.y, "z": cell.z, "exits": exits}


func run() -> void:
	var catalogue := MapCatalogue.new()
	var rooms: Dictionary = {
		"10": _make_room("10", "Wooden Wharf", "CITY", Vector3i(0, 0, 0), {"south": ["20"], "east": ["30"]}),
		"20": _make_room("20", "The River", "WATER", Vector3i(0, -1, 0), {"north": ["10"]}),
		"30": _make_room("30", "Dry Quay", "CITY", Vector3i(1, 0, 0), {"west": ["10"]}),
	}
	catalogue.load_from_records(rooms)
	catalogue.baked_rooms["10"] = {
		"wharf": true,
		"waterfront": {"kind": "dock", "deck": "planks", "water_sides": ["south"]},
	}
	catalogue.baked_rooms["30"] = {
		"waterfront": {"kind": "quay", "deck": "stone", "water_sides": []},
	}
	var spec: Dictionary = {"place": "edge", "footprint": 0.5, "length": 3.0}
	var vessel_spec: Dictionary = {"place": "water", "footprint": 1.26, "length": 6.5}

	var wharf_view := MapRoomView.new()
	wharf_view.id = "10"
	wharf_view.deck_front = catalogue.baked_rooms["10"]["waterfront"]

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
	check(PropSlots._water_clearance(boat_slot, spec, taken) >= 0.0,
		"The moored boat does not overlap the taken vessel")

	var crowded: Array[Vector3] = []
	for x: float in [-7.0, -4.0, -1.0, 1.0, 4.0, 7.0]:
		crowded.append(Vector3(x, Grid.SIZE * 0.5 + PropSlots.MOORED_OUT, 2.5))
	var fallback_slot: Dictionary = PropSlots.water_slot(wharf_view, catalogue, spec, crowded, rng)
	check(not fallback_slot.is_empty() and str(fallback_slot.get("afloat", "")) == "20",
		"A crowded mooring still keeps the least-crowded water slot instead of vanishing")

	var dry_view := MapRoomView.new()
	dry_view.id = "30"
	dry_view.deck_front = catalogue.baked_rooms["30"]["waterfront"]
	var no_mooring: Dictionary = PropSlots.water_slot(dry_view, catalogue, spec, [], rng)
	check(no_mooring.is_empty(), "A waterfront room with no adjacent water has no mooring, so caller falls back to land")

	var overlay := MapOverlay.new()
	overlay.data = {"rooms": {"10": {"boat_ashore": true}}}
	check(bool(overlay.resolve(catalogue, "10").get("boat_ashore", false)),
		"A room with boat_ashore stays on land by explicit overlay data")
	check(OverlaySchema.valid_value("boat_ashore", true) and not OverlaySchema.valid_value("boat_ashore", "yes"),
		"OverlaySchema validates boat_ashore as a boolean flag")

	wharf_view.free()
	dry_view.free()
	print("Waterfront boat smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
