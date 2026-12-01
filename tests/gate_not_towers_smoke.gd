# tier: fast
extends "res://tests/test_support.gd"

# A gate is drawn as a gate in a wall, never with towers (FIX.522; the user, 2026-11-14, at Before the Gates 15759: "Get rid of
# that 2 white towers model. It just never fits, never, nowhere. THIS IS NOT A TOWER. ITS JUST A GATE"). Synthetic: no map.
# A contract that forbids the old way, its count held at 0:
#
#   - PortalIcon's own shape for the icon "gate" (whatever its footprint) is the wall of dressed stone with the kit's arch and a
#     leaf: an Arch, a Wall and a Door, and no tower of any kit among its pieces (NatureKit's tower_round, tower_battlements,
#     tower_door aside as the leaf, no piece named after a tower);
#   - no entrance look a gate may take (DoorLook.ENTRANCE_ICONS) has a piece that is a tower: a piece of a tower's look
#     (EntranceModels.TOWER_LOOKS, the dark keep) or the castle's keep and its wall between towers, which have no look at all;
#   - DoorLook draws a keep's or a castle's front gate with no castle model, and another way into a fort as the gate piece;
#   - a field gate is never a fort's gate (FIX.569; the user, 2026-11-20, at Birch Gate 10332: "not as city triumph arc. This place is
#     some village"): a place drawn as a gate only by the field gate it is entered through takes DoorLook.PIECE_COURSE (no model; the
#     side's course hangs the gate), never the gate piece the bake gives a city's stone arch; a keep's gate keeps its gate.
#
#   ./run.sh --headless --script tests/gate_not_towers_smoke.gd

## The pieces that are towers, whatever look they once had (the castle set of FEAT.7).
const TOWER_PIECES: Array[String] = ["tower_round", "tower_battlements"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var offences: PackedStringArray = []
	offences.append_array(own_shape())
	offences.append_array(looks())
	offences.append_array(door_looks())
	offences.append_array(course_gates())
	check(offences.is_empty(), "no gate is drawn with towers (0 allowed): %d %s" % [offences.size(), offences])
	end_test(1 if failed else 0)

## PortalIcon's own gate on a cell, a spot inside a room and a wide footprint.
func own_shape() -> PackedStringArray:
	var out: PackedStringArray = []
	var towers: Array[Mesh] = []
	for piece: String in ["tower_round", "tower_battlements"]:
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh != null:
			towers.append(mesh)
	for size: Vector2 in [Vector2(16.0, 16.0), Vector2(7.0, 7.0), Vector2(32.0, 16.0)]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		icon.build({"id": &"space:test:gate", "icon": "gate", "kind": "gate", "icon_by": "rooms",
			"front_fit": LayoutPlacement.spot_fit(Vector2(0.0, size.y), size, 180.0)}, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION})
		var names: Array = icon.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
		check("Arch" in names and "Wall" in names and "Door" in names, "the gate on %s is a wall with its arch and leaf: %s" % [size, names])
		for each: MeshInstance3D in icon.pieces:
			if each.mesh in towers or str(each.name).to_lower().contains("tower"):
				out.append("PortalIcon gate on %s: %s" % [size, each.name])
		icon.free()
	return out

## Every look a gate may take, and the pieces of it.
func looks() -> PackedStringArray:
	var out: PackedStringArray = []
	var towers: Array[String] = TOWER_PIECES.duplicate()
	for look: String in EntranceModels.TOWER_LOOKS + ["dark_keep"]:
		towers.append_array(EntranceModels.pieces_of(look))
	for look: String in DoorLook.ENTRANCE_ICONS:
		if not "gate" in (DoorLook.ENTRANCE_ICONS[look] as Array):
			continue
		for piece: String in EntranceModels.pieces_of(look):
			if piece in towers:
				out.append("the look %s draws a gate as %s" % [look, piece])
	check(EntranceModels.pieces_of(DoorLook.FORT_GATE).is_empty(), "a fort's gate has no model of its own: the icon's wall and arch")
	return out

func door_looks() -> PackedStringArray:
	var out: PackedStringArray = []
	for facts: Dictionary in [{"icon": "gate", "kind": "keep", "front_way": true}, {"icon": "gate", "name": "Castle Hollin", "front_way": true},
			{"icon": "gate", "kind": "keep", "name": "The Keep", "region": "rohan", "front_way": true}]:
		var model: String = str(DoorLook.portal_of(facts)["entrance_model"])
		for piece: String in EntranceModels.pieces_of(model):
			if piece in TOWER_PIECES or EntranceModels.look_of_piece(piece) in EntranceModels.TOWER_LOOKS:
				out.append("%s: %s" % [facts, piece])
	return out

## A gate of the land's own course (DoorLook.COURSE_GATE_LEAVES) into a place drawn as a gate is never the gate piece (EdgeTable.course()):
## whatever the place's kind but a keep; a keep's gate, a place with a look of its own, a hand's icon or a timber gate in a wall keeps it.
func course_gates() -> PackedStringArray:
	var out: PackedStringArray = []
	var gate: Dictionary = {"piece": "gate", "look": "model", "by": "front", "entrance_model": ""}
	for leaf: String in DoorLook.COURSE_GATE_LEAVES:
		for kind: String in ["gate", "village", "patch", ""]:
			for by: String in ["front", "rule"]:
				if not DoorLook.course_gate(gate.merged({"by": by}, true), kind, leaf):
					out.append("a %s into a %s drawn as a gate (by %s) keeps the gate piece" % [leaf, kind, by])
	check(not DoorLook.course_gate(gate, "keep", "field_gate"), "a keep's gate keeps the gate piece")
	check(not DoorLook.course_gate(gate.merged({"entrance_model": "evil"}, true), "gate", "field_gate"), "a skull gate keeps its look")
	check(not DoorLook.course_gate(gate.merged({"by": "hand"}, true), "gate", "field_gate"), "a hand's gate keeps its icon")
	check(not DoorLook.course_gate(gate, "gate", "timber_gate"), "a timber gate in a wall keeps the gate piece")
	check(not DoorLook.course_gate(gate.merged({"piece": "hut"}, true), "gate", "field_gate"), "only the gate piece turns")
	return out
