# tier: map
extends "res://tests/test_support.gd"

const CaptureDir = preload("res://tests/capture_dir.gd")
const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")
const PropsFlames: GDScript = preload("res://tests/props_flames.gd")
const PropsOnChecks = preload("res://tests/props_on_checks.gd")
const PropsRubble: GDScript = preload("res://tests/props_rubble.gd")
const TreeFoliage = preload("res://src/runtime/rooms/tree_foliage.gd")
const WaterReaches = preload("res://src/runtime/world/water_reaches.gd")
const WaterQuads = preload("res://src/runtime/ground/water_quads.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, fields: Dictionary = {}) -> void:
	var record: Dictionary = {"room_id": id, "server_id": str(1000 + int(id)), "name": str(fields.get("name", "Room " + id)),
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}}
	for key: String in fields:
		if key == "name":
			continue
		var value: Variant = fields[key]
		record["fields"][key] = value if value is Array else [value]
	check(map.index_room(record), map.error)

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

func kinds_of(records: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for record: Dictionary in records:
		result.append(str(record["kind"]))
	return result

func check_measured_detail() -> void:
	var holder := Node3D.new()
	var arm := Node3D.new()
	arm.rotation.y = 0.6
	arm.scale = Vector3(1.0, 1.2, 0.9)
	holder.add_child(arm)
	for size: float in [1.4, 0.12]:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * size
		piece.mesh = box
		piece.position.x = size
		arm.add_child(piece)
	var other := holder.duplicate() as Node3D
	var expected: AABB = MapProps.extent_of(holder)
	PropDetail.apply(holder, expected)
	check(MapProps.extent_of(other, true) == expected, "one measurement preserves a nested prop's bounds")
	for i: int in arm.get_child_count():
		var old := arm.get_child(i) as MeshInstance3D
		var fresh := other.get_child(0).get_child(i) as MeshInstance3D
		check(old.cast_shadow == fresh.cast_shadow and old.visibility_range_end == fresh.visibility_range_end, "reused bounds preserve each piece's shadow and draw range")
	holder.free()
	other.free()

func check_static_decor() -> void:
	for kind: String in ["bench", "shelf", "chessboard"]:
		var first := RoomObjectView.new()
		var second := RoomObjectView.new()
		first.build(kind)
		second.build(kind)
		var merged: int = 0
		var shared: bool = true
		for child: Node in first.get_children():
			if child.has_meta(RoomObjectView.COMPONENT_SIZE):
				var piece := child as MeshInstance3D
				var peer := second.get_child(child.get_index()) as MeshInstance3D
				var size: Vector3 = child.get_meta(RoomObjectView.COMPONENT_SIZE)
				shared = shared and piece.mesh == peer.mesh and piece.mesh is ArrayMesh
				shared = shared and is_equal_approx(PropDetail.piece_size(piece, first), size[size.max_axis_index()])
				merged += 1
		check(merged > 0 and shared, "repeat " + kind + " shares solid batches with the original component reach")
		first.hide()
		first.position.x = 2.0
		check(second.visible and second.position == Vector3.ZERO and MapProps.extent_of(second) == MapProps.extent_of(first), "separate props retain their own visibility, placement and picking bounds")
		first.free()
		second.free()

func check_placement_inputs() -> void:
	var items: Array[Dictionary] = [
		{"prop": "mural:a"}, {"prop": "barrel"}, {"prop": "lamp"}, {"prop": "mural:b", "at": [1, 2]},
		{"prop": "table", "art": true}, {"prop": "barrel"}, {"prop": "lamp@east"}, {"prop": "mural:c"},
		{"prop": "lamp", "at": [3, 4]}, {"prop": "mural:d", "art": true, "at": [2, 1]},
	]
	check(MapProps.placement_order(items) == [3, 8, 2, 6, 1, 5, 0, 7],
		"Art stays out and pins, spaced props, ordinary props and murals each keep their input order")
	var room := MapRoomView.new()
	var field := CaveRoomField.new()
	field.pieces.resize(CaveRoomField.PIECE)
	field.pieces.fill(0)
	field.pieces[8] = 128
	CaveRoomField.attach(room, field)
	room.built_facts.formation_kinds = ["column_slender"]
	var batch := MultiMeshInstance3D.new()
	batch.name = "TestScatter"
	batch.set_meta("decorative", true)
	BatchPoses.keep(batch, [Transform3D(Basis.IDENTITY, Vector3(5, 0, 5))])
	room.add_child(batch)
	var front := Node3D.new()
	front.name = "Frontage"
	room.add_child(front)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mesh.mesh = box
	mesh.position = Vector3(-5, 0, 5)
	front.add_child(mesh)
	room.set_meta(MallornFlet.DIVIDER_SOLIDS, [Vector3(-5, -5, 1)])
	var firm: Array[Vector3] = []
	var taken := PropSlots.placement_taken(room, firm)
	var mixed := PropSlots.occupied(room)
	var solids := PropSlots.occupied(room, false)
	check(firm == solids and firm == [Vector3(-5, 5, 0.5), Vector3(-5, -5, 1)],
		"Only frontage and flet reserve firm circles, in that order")
	var circles: Array[Vector3] = [Vector3(0, 0, CaveFormations.radius_of("column_slender")), Vector3(5, 5, 1)]
	circles.append_array(solids)
	check(taken == mixed and taken == circles,
		"Cave and scatter precede the same ordered solids as in two independent reads")
	for seed_value: int in range(8):
		var before := RandomNumberGenerator.new()
		var after := RandomNumberGenerator.new()
		before.seed = seed_value
		after.seed = seed_value
		for place: String in ["quadrant", "edge"]:
			var spec: Dictionary[String, Variant] = {"place": place, "footprint": 0.5}
			var expected := PropSlots.find_slot(null, [], spec, mixed, before)
			var actual := PropSlots.find_slot(null, [], spec, taken, after)
			check(actual == expected and before.state == after.state, "Same slot, yaw and RNG state for %s seed %d" % [place, seed_value])
			if place == "quadrant":
				var reach := PropSlots.quadrant_reach(0.5)
				check(actual.get("position") == Vector3(reach, 0, -reach), "Three blocked quadrants leave only the northeast free")
	taken.append(Vector3.ONE)
	check(firm == solids, "Reserving a mixed slot does not change firm blockers")
	firm.clear()
	mixed.append(Vector3.ONE)
	check(taken == mixed, "Changing firm blockers does not change the mixed list")
	room.free()

func run() -> void:
	check_static_decor()
	check_measured_detail()
	check(TownKit.STREET_PROPS.is_empty() and TownKit.INDOOR_PROPS.is_empty(), "No town pieces are scattered at random in street or indoor rooms (FIX.23)")
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	check_placement_inputs()
	var no_sides: Array[Dictionary] = []
	for side: int in range(4):
		no_sides.append({"kind": "none", "opening": side % 2 == 0})
	var quadrants: Array[Dictionary] = PropMiddle.slots(null, no_sides, 1.0, "quadrant", RandomNumberGenerator.new())
	check(quadrants.size() == 4, "A quadrant piece gets the four quadrants from PropMiddle.slots(), got %d" % quadrants.size())
	var middles: Array[Dictionary] = PropMiddle.slots(null, no_sides, 1.0, "middle", RandomNumberGenerator.new())
	check(middles.size() == 5, "A centre piece gets its middle point and the four quadrants, got %d" % middles.size())
	var kinds: Dictionary = PropNames.kind_rows()
	check(kinds.has("barrel") and kinds.has("table"), "The rules provide the kinds used by the fixtures")
	var places: Dictionary = (PropLooks.KIT_STYLES.data as Dictionary).get("places", {})
	var unread: Array[String] = []
	for place: String in places:
		if PropLooks.banned_styles(StringName(place)) != ((places[place] as Dictionary).get("banned", []) as Array):
			unread.append(place)
	check(unread.is_empty() and PropLooks.banned_styles(MapLayout.WORLD).is_empty() and PropLooks.banned_styles(&"space:no-such-place").is_empty(),
		"A place the file names bans what it lists, the world and a place it does not name none (unread: %s)" % [unread])
	var halls_banned: Array = PropLooks.banned_styles(StringName(places.keys()[0])) if not places.is_empty() else []
	check(not halls_banned.is_empty(), "The file names a place that bans some style")
	var styles: Dictionary = (PropLooks.KIT_STYLES.data as Dictionary).get("styles", {})
	var kits_named: Dictionary = {}
	for entry: Variant in ImportedPieces.rows().values():
		kits_named[str((entry as Dictionary).get("kit", ""))] = true
	for kit: String in styles:
		check(kits_named.has(kit), "Styled kit %s has pieces" % kit)
	for kind: String in kinds:
		for piece: Dictionary in kinds[kind].get("pieces", []):
			if piece.has("town"):
				check(TownKit.has(str(piece["town"])) and (piece.has("piece") or piece.has("procedural")),
					"Kind %s names town piece %s, with a pack piece or a built shape beside it" % [kind, piece["town"]])
			if piece.has("piece"):
				check(NatureKit.has(str(piece["piece"])), "Kind %s names unknown piece %s" % [kind, piece["piece"]])
				if NatureKit.available() and model_released(str(piece["piece"])):
					check(NatureMeshes.mesh(str(piece["piece"])) != null, "Piece %s has a mesh" % piece["piece"])
				for entry: Variant in piece.get("any", []):
					check(NatureKit.has(PropLooks.model_name(entry)) and NatureMeshes.mesh(PropLooks.model_name(entry)) != null,
						"Kind %s's piece may be %s, a piece with a mesh" % [kind, entry])
				if piece.get("any") is Array and PropLooks.matching_models(piece["any"]).size() > 1:
					var picks: Dictionary = {}
					for i: int in range(40):
						picks[PropLooks.any_piece(piece["any"], "room%d|(0, 0, 0)|0" % i)] = true
					check(picks.size() > 1 and PropLooks.any_piece(piece["any"], "r|s|0") == PropLooks.any_piece(piece["any"], "r|s|0"),
						"Kind %s varies among its models across rooms, the same in one: %s" % [kind, str(picks.keys())])
					var allowed: bool = false
					for model: Variant in PropLooks.matching_models(piece["any"]):
						allowed = allowed or not PropLooks.style_of(str(model)) in halls_banned
					for i: int in range(40):
						var pick: String = PropLooks.any_piece(piece["any"], "room%d|(0, 0, 0)|0" % i, halls_banned)
						check(not pick.is_empty() and (not allowed or not PropLooks.style_of(pick) in halls_banned),
							"Kind %s draws no %s model in the Blue Mountains' halls where another is left (%s)" % [kind, PropLooks.style_of(pick), pick])
			else:
				check(piece.has("procedural") or piece.has("mound"), "Kind %s has a piece that is neither pack nor procedural" % kind)
		for look: String in kinds[kind].get("appearances", {}):
			for entry: Variant in (kinds[kind]["appearances"][look] as Dictionary).get("any", []):
				var model: String = PropLooks.model_name(entry)
				check(NatureKit.has(model) and NatureMeshes.mesh(model) != null,
					"Kind %s's %s appearance may be %s, a piece with a mesh" % [kind, look, model])
	check_hang_data(kinds)
	check_tree_trial(kinds)
	if NatureKit.available() and NatureKit.has("rustic_bush_a"):
		var low: MeshInstance3D = MapProps.kit_piece({"piece": "rustic_bush_a", "height": 1.4, "widest": 1.6}, null)
		check(low != null and absf(low.scale.y * NatureKit.radius_of("rustic_bush_a") * 2.0 - 1.6) < 0.01,
			"A low bush stood at a tall one's height is held to the widest the kind allows")
		var tall: MeshInstance3D = MapProps.kit_piece({"piece": "rustic_planter_herbs", "width": 0.9, "tallest": 0.6}, null)
		check(tall != null and tall.scale.y * NatureKit.height_of("rustic_planter_herbs") < 0.61,
			"A tall piece laid at a wide one's width is held to the tallest the kind allows")
		if low != null:
			low.free()
		if tall != null:
			tall.free()

	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {"name": "Vig's Shop", "mobflag": ["SHOP"],
		"description": "Facing the entrance is a huge wooden worktable, made of a single slab of oak.",
		"contents": "A notice has been hung on the wall.\nA wooden chest stands in the corner.\nA guard is here, armed with spear and shield."})
	var shop: Array[String] = kinds_of(RoomProps.derive(map, "1"))
	check("notice" in shop, "A notice seen on the wall is a notice")
	check("chest" in shop, "A chest seen in the corner is a chest")
	check("counter" in shop, "A shop has a counter")
	check("workbench" in shop, "A worktable in the prose is a workbench")
	check(not "shield" in shop, "What a guard is armed with is not in the room")
	check(shop.size() <= int(PropNames.limits()["max_props"]), "A room does not get more props than fit")

	add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"name": "A Well-Trodden Path",
		"description": "The trail is well used and the grass well tended."})
	check(RoomProps.derive(map, "2").is_empty(), "A well-trodden path has no well in it")
	add_room(map, "3", Vector3i(2, 0, 0), "FIELD", {"name": "At an Old Well", "loadflag": ["WATER"],
		"contents": "A circular stone well has been built here."})
	var well: Array[String] = kinds_of(RoomProps.derive(map, "3"))
	check(well.count("well") == 1, "A named and seen well is one well, not two")
	check(not "spring" in well and not "barrel" in well, "A well answers the WATER flag; no spring or barrel is added")

	check(RoomProps.loadflags_off.has("EQUIPMENT") and RoomProps.loadflags_off.has("TREASURE") and RoomProps.loadflags_off.has("FOOD")
		and not RoomProps.loadflags_off.has("HERB") and not RoomProps.loadflags_off.has("WATER"),
		"rules.json switches the item load flags off, and only those: " + str(RoomProps.loadflags_off))
	add_room(map, "40", Vector3i(0, 5, 0), "INDOORS", {"loadflag": ["EQUIPMENT"]})
	var equipment: Array[String] = kinds_of(RoomProps.derive(map, "40"))
	check(not "crate" in equipment and not "workbench" in equipment, "A room that only loads equipment gets no crate or workbench: " + str(equipment))
	add_room(map, "41", Vector3i(1, 5, 0), "INDOORS", {"loadflag": ["TREASURE", "WEAPON", "ARMOUR", "FOOD"]})
	check(RoomProps.derive(map, "41").is_empty(), "Nor does one that loads treasure, weapons, armour and food: " + str(kinds_of(RoomProps.derive(map, "41"))))
	add_room(map, "42", Vector3i(2, 5, 0), "INDOORS", {"loadflag": ["TREASURE"], "contents": "A wooden chest stands in the corner."})
	var hoard: Array[Dictionary] = RoomProps.derive(map, "42")
	check(kinds_of(hoard) == ["chest"] and hoard[0]["source"] == "contents", "A chest the saved contents list is one chest, from the contents: " + str(hoard))
	add_room(map, "43", Vector3i(3, 5, 0), "CAVERN", {"loadflag": ["WATER"]})
	check(not "barrel" in kinds_of(RoomProps.derive(map, "43")), "A cave's water is not a barrel")
	add_room(map, "44", Vector3i(4, 5, 0), "INDOORS", {"loadflag": ["WATER"]})
	check("barrel" in kinds_of(RoomProps.derive(map, "44")), "A building's water is a barrel")
	add_room(map, "45", Vector3i(5, 5, 0), "FIELD", {"loadflag": ["HERB"]})
	check("herbs" in kinds_of(RoomProps.derive(map, "45")), "The HERB flag still grows herbs")
	var switched_off: Array[String] = RoomProps.loadflags_off.duplicate()
	RoomProps.loadflags_off.clear()
	var back_on: Array[String] = kinds_of(RoomProps.derive(map, "40"))
	check("crate" in back_on and "workbench" in back_on, "With the flags back on, equipment is a crate and a workbench again: " + str(back_on))
	RoomProps.loadflags_off.assign(switched_off)
	var look_size: float = float(PropLooks.look()["size"])
	check(is_equal_approx(PropLooks.accent_height(0.7), PropLooks.ACCENT_HEIGHT.x * look_size)
		and is_equal_approx(PropLooks.accent_height(1.2), PropLooks.ACCENT_HEIGHT.y * look_size)
		and PropLooks.ACCENT_HEIGHT.y <= 0.7 and look_size <= 1.0,
		"An accent drawn 0.7-1.2 tall stands %.2f-%.2f" % [PropLooks.accent_height(0.7), PropLooks.accent_height(1.2)])
	check(PropLooks.ACCENT_LOOKS.has(PropLooks.ACCENT_LOOK) and PropLooks.ACCENT_LOOKS.size() >= 2, "The accents' looks name the one in use")
	for look_name: String in PropLooks.ACCENT_LOOKS:
		var one_look: Dictionary = PropLooks.ACCENT_LOOKS[look_name]
		check(float(one_look["size"]) <= 1.0 and float(one_look["saturation"]) < 1.0 and float(one_look["ground"]) > 0.0,
			"The look %s makes an accent smaller, greyer and more of the ground: %s" % [look_name, str(one_look)])
	if NatureKit.has("crate"):
		var accent_spec: Dictionary = PropLooks.piece_spec("crate", 1.2, Color(Vocab.ground_colour_none()))
		check(float(accent_spec["pieces"][0]["height"]) <= PropLooks.ACCENT_HEIGHT.y + 0.001, "A seeded crate is built at most %.2f tall" % PropLooks.ACCENT_HEIGHT.y)
		check(str(accent_spec["pieces"][0].get("ground", "")) == Vocab.ground_colour_none(), "and toned towards the room's ground")
	var regions_file := FileAccess.open(MapOverlay.REGIONS, FileAccess.READ)
	var regions: Dictionary = JSON.parse_string(regions_file.get_as_text()) if regions_file != null else {}
	for region: String in regions.get("regions", {}):
		var accents: Array = regions["regions"][region].get("accents", [])
		for piece: String in ["campfire", "tent", "target"]:
			check(not piece in accents, "%s leaves no %s lying about at random" % [region, piece])
		for piece: Variant in accents:
			check(NatureKit.has(str(piece)), "%s's accent %s is a piece, so its rooms keep the terrain's draws" % [region, piece])

	add_room(map, "4", Vector3i(3, 0, 0), "HILLS", {"name": "Hills south of the Cairn"})
	check(not "cairn" in kinds_of(RoomProps.derive(map, "4")), "The hills south of the cairn hold no cairn")
	add_room(map, "5", Vector3i(4, 0, 0), "HILLS", {"name": "Cairn in the Plains"})
	check("cairn" in kinds_of(RoomProps.derive(map, "5")), "A cairn in the plains is a cairn")

	add_room(map, "6", Vector3i(5, 0, 0), "FIELD", {"description": "A table stands here."})
	check(not "table" in kinds_of(RoomProps.derive(map, "6")), "Prose furniture is only read indoors")
	add_room(map, "7", Vector3i(6, 0, 0), "INDOORS", {"description": "A table stands here."})
	check("table" in kinds_of(RoomProps.derive(map, "7")), "Prose furniture is read indoors")
	add_room(map, "8", Vector3i(7, 0, 0), "CITY", {"description": "A table stands here.",
		"contents": "There is an old street-lamp on the border of the street."})
	var city: Array[String] = kinds_of(RoomProps.derive(map, "8"))
	check("table" in city and "lamp" in city, "A city room may be a shop and a street at once")

	add_room(map, "9", Vector3i(8, 0, 0), "INDOORS",
		{"contents": "A cider barrel has been left here.\nA barrel of ale stands here.\nA small barrel is here.\nAn oak barrel stands under the spout."})
	var barrels: Array[Dictionary] = RoomProps.derive(map, "9")
	check(kinds_of(barrels).count("barrel") == int(kinds["barrel"]["max"]), "Barrels are one per fixture line, up to the limit")
	check(barrels.all(func(prop: Dictionary) -> bool: return not "left here" in str(prop["evidence"])),
		"A dropped barrel takes no fixture slot")

	add_room(map, "10", Vector3i(9, 0, 0), "FIELD", {"contents": "Yellow flowers, with grey-green foliage, grow in clusters here."})
	var meadow: Array[Dictionary] = RoomProps.derive(map, "10")
	check(PropNames.names(meadow).has("flowers:yellow"), "Yellow flowers come out yellow: " + str(PropNames.names(meadow)))
	check(PropNames.kind_of("flowers:yellow") == "flowers" and PropNames.appearance_of("flowers:yellow") == "yellow", "kind:appearance splits")
	check(PropNames.appearance_of("chest").is_empty(), "A plain kind has no appearance")

	check(PropNames.kind_of("archway:worked@south") == "archway" and PropNames.appearance_of("archway:worked@south") == "worked"
		and PropNames.side_of("archway:worked@south") == "south", "kind:appearance@side splits")
	check(PropNames.side_of("archway").is_empty() and PropNames.side_of("bridge@east") == "east", "A side needs an @")
	check(PropNames.name_of({"kind": "archway", "appearance": "worked", "side": "south"}) == "archway:worked@south", "name_of writes the side back")
	add_room(map, "15", Vector3i(4, 11, 0), "INDOORS", {"name": "The Royal Antechamber",
		"description": "Cracked tapestries hang from the door to the east. An archway to the south reveals a view of an avenue. Westward a high-vaulted corridor starts to circle."})
	add_room(map, "16", Vector3i(4, 10, 0), "INDOORS", {"name": "Avenue"})
	link(map, "15", "south", "16")
	link(map, "16", "north", "15")
	var antechamber: Array[String] = PropNames.names(RoomProps.derive(map, "15"))
	check(antechamber.has("archway:worked@south"), "An archway to the south is the south doorway, in dressed stone indoors: " + str(antechamber))
	add_room(map, "17", Vector3i(5, 1, 0), "INDOORS", {"description": "A large door fills a doorway to the west, while empty archways lead east and south."})
	add_room(map, "18", Vector3i(6, 1, 0), "INDOORS", {"name": "East Hall"})
	link(map, "17", "east", "18")
	link(map, "18", "west", "17")
	var two_ways: Array[String] = PropNames.names(RoomProps.derive(map, "17"))
	check(two_ways.has("archway:worked@east") and not two_ways.has("archway:worked@south") and two_ways.size() == 1,
		"Archways east and south: one per side the room has an exit on: " + str(two_ways))
	add_room(map, "19", Vector3i(7, 1, 0), "FIELD", {"description": "An archway of rock stands in the middle of the field. North lies the road."})
	var free_arch: Array[String] = PropNames.names(RoomProps.derive(map, "19"))
	check(free_arch.has("archway"), "An archway whose sentence names no exit side is read with no side, which the bake never places (ADR 0427): " + str(free_arch))
	check_doorways_and_sides(map)
	add_room(map, "21", Vector3i(0, 2, 0), "ROAD", {"name": "On a Stone Bridge", "description": "The bridge you stand on crosses the river."})
	check(PropNames.names(RoomProps.derive(map, "21")).has("bridge:stone"), "A stone bridge is read as one")
	add_room(map, "22", Vector3i(1, 2, 0), "INDOORS", {"description": "Strange bridges arch to the north-west and the south-east, curving between this platform and the others."})
	check(kinds_of(RoomProps.derive(map, "22")).has("bridge_cross"), "Bridges leaving two ways make a crossing: " + str(kinds_of(RoomProps.derive(map, "22"))))
	add_room(map, "23", Vector3i(2, 2, 0), "ROAD", {"name": "Near a Rickety Old Bridge", "description": "The road runs on."})
	check(RoomProps.derive(map, "23").is_empty(), "A room near a bridge has no bridge in it")
	add_room(map, "24", Vector3i(3, 2, 0), "WATER", {"name": "Under the Bridge", "description": "The stone bridge passes overhead."})
	check(RoomProps.derive(map, "24").is_empty(), "A room under a bridge has no bridge in it")

	add_room(map, "11", Vector3i(0, 1, 0), "FOREST", {"name": "Pine Wood", "description": "Tall pines and a few firs."})
	check(RoomProps.derive_variant(map, "11") == 2, "Pines make a conifer wood")
	add_room(map, "12", Vector3i(1, 1, 0), "FOREST", {"description": "Oaks and pines grow here."})
	check(RoomProps.derive_variant(map, "12") == -1, "Equal evidence decides nothing")
	add_room(map, "13", Vector3i(2, 1, 0), "FOREST", {"name": "Birch Grove", "description": "Old oaks stand among the birches."})
	check(RoomProps.derive_variant(map, "13") == 1, "The name outweighs the prose")
	add_room(map, "14", Vector3i(3, 1, 0), "FIELD", {"name": "Pine Meadow"})
	check(RoomProps.derive_variant(map, "14") == -1, "Only a forest has tree looks to choose")

	add_room(map, "25", Vector3i(4, 2, 0), "FIELD", {"name": "An Old Campsite"})
	add_room(map, "26", Vector3i(5, 2, 0), "FIELD", {"name": "The Cemetery"})
	check("camp" in kinds_of(RoomProps.derive(map, "25")), "A room named as a campsite gets a camp")
	check("graves" in kinds_of(RoomProps.derive(map, "26")), "A room named as a cemetery gets graves")
	check_overlay(map)
	check_curated_flag()
	check_overlay_keys(map)

	check_package_one()
	check_off_wall_of_a_scaled_room()
	check_bridge_looks()
	check_arrangements()
	check_stone_tables()
	await check_placement()
	PlacePeople.reset()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await check_real_map(map_path)
	else:
		print("no --map= given: the whole-map checks were skipped")
	print("PASS: props from the map's own words, and their placement" if not failed else "FAIL: props")
	end_test(1 if failed else 0)

func check_overlay(map: MapCatalogue) -> void:
	var overlay := MapOverlay.new()
	var shop_variants: Dictionary = {
		"101": {"props": ["well"]},
		"102": {"suppress": ["chest"]},
		"103": {"suppress": ["chest"], "hand": [{"prop": "chest:iron", "evidence": "test"}]},
		"104": {"add": ["chest:iron", "throne"]},
	}
	var hand: Array[Dictionary] = MapOverlay.listed_items("hand", shop_variants["103"]["hand"], "hand")
	shop_variants["103"]["remove"] = [hand[0]["id"]]
	for id: String in shop_variants:
		var variant: Dictionary = map.room_table.record("1")
		variant["room_id"] = id
		variant["server_id"] = str(1000 + int(id))
		variant["map_position_enu"] = [int(id), 0, 0]
		check(map.index_room(variant), map.error)
		overlay.set_room_entry(id, shop_variants[id])

	add_room(map, "105", Vector3i(105, 0, 0), "ROAD", {"name": "On a Stone Bridge",
		"description": "The bridge you stand on crosses the river."})
	overlay.set_room_entry("105", {"add": ["bridge_cross"]})
	overlay.data["regions"]["wood"] = {"variant": 0}
	overlay.data["areas"]["Test Wood"] = {"region": "wood"}
	for id: String in ["11", "12"]:
		map.room_table.set_field(id, "area", ["Test Wood"])
	add_room(map, "106", Vector3i(106, 0, 0), "FOREST", {"name": "Pine Wood", "description": "Tall pines and a few firs.", "area": "Test Wood"})
	overlay.set_room_entry("106", {"variant": 3})
	var spans: Array[String] = ["bridge:marble@east", "bridge:silver@north", "bridge:stone@north", "bridge:covered@north",
		"bridge:covered_log@north", "bridge:covered_hide@north", "bridge:covered_marble@east",
		"drawbridge@east", "drawbridge:rotten@north"]
	for index: int in range(spans.size()):
		var id: String = str(110 + index)
		add_room(map, id, Vector3i(110 + index, 0, 0), "ROAD", {"name": "On a Stone Bridge"})
		overlay.set_room_entry(id, {"add": [spans[index]]})
	var empty_layer := MapOverlay.new()
	var empty_map: MapCatalogue = map.sibling()
	bake_made_up(empty_map, empty_layer)
	PropsLayerFixture.lay(overlay, map)
	bake_made_up(map, overlay)

	var south_door: Dictionary = overlay.opening_on(map, "15", "south")
	check(not south_door.is_empty() and PropNames.kind_of(str(south_door["prop"])) == "archway" and not bool(south_door["dropped"]),
		"opening_on() answers the antechamber's south archway: %s" % [south_door])
	check(overlay.opening_on(map, "15", "north").is_empty() and overlay.opening_on(map, "16", "south").is_empty(), "and none on a side that names no doorway")
	var edges: BakedEdges = BakedEdges.of(map)
	var outward: EdgeWay = edges.record("15", "south")
	var inward: EdgeWay = edges.record("16", "north")
	check(outward != null and inward != null and outward.key == inward.key
		and outward.doorway_prop.get("kind") == "archway" and outward.doorway_prop.get("room") == "15"
		and not bool(outward.doorway_prop.get("dropped", false)),
		"Both faces of the baked edge read the archway named in the antechamber")
	check(OverlaySchema.patch_error({"props": ["chest", "flowers:yellow"]}).is_empty(), "Known props validate")
	check(not OverlaySchema.patch_error({"props": ["dragon"]}).is_empty(), "An unknown prop kind is rejected")
	check(not OverlaySchema.patch_error({"props": "chest"}).is_empty(), "props must be a list")
	var derived: Array[String] = overlay.room_props(map, "1")
	check(derived.has("chest") and derived.has("notice"), "Derived props reach the room: " + str(derived))
	check_eq(overlay.room_props(map, "101"), ["well"], "A room's own props replace the derived ones")
	var suppressed: Array[String] = derived.duplicate()
	suppressed.erase("chest")
	check_eq(overlay.room_props(map, "102"), suppressed, "suppress removes a kind and keeps the rest")
	suppressed.append("chest:iron")
	check_eq(overlay.room_props(map, "103"), suppressed, "A hand item survives its kind's suppress and a remove of its id")
	suppressed.append("throne")
	check_eq(overlay.room_props(map, "104"), suppressed, "add puts a prop beside the derived ones, replacing its own kind")
	check(OverlaySchema.patch_error({"add": ["bridge:stone@east"]}).is_empty(), "add validates like props")
	check(overlay.room_props(map, "21").has("bridge:stone"), "The unedited bridge gets its derived span")
	check_eq(overlay.room_props(map, "105"), ["bridge_cross"], "An added span replaces the derived span")
	for index: int in range(spans.size()):
		check_eq(overlay.room_props(map, str(110 + index)), [spans[index]], "A read span keeps its appearance and direction through the bake")
	for id: String in ["23", "24"]:
		check(not overlay.room_props(map, id).any(func(name: String) -> bool: return MapOverlay.is_span(PropNames.kind_of(name))),
			"A room near or under a bridge has no span beneath its feet")
	check(int(overlay.resolve(map, "11").get("variant", -1)) == 2, "The text's trees override the region's default look")
	check(int(overlay.resolve(map, "12").get("variant", -1)) == 0, "Where the text is undecided the region decides")
	check(int(overlay.resolve(map, "106").get("variant", -1)) == 3, "An author's variant overrides the text's")
	check(empty_layer.room_props(empty_map, "3").is_empty() and empty_layer.room_props(empty_map, "1").is_empty(),
		"A room the props layer does not hold has no props, whatever its words say (FEAT.126 Q3)")
	check(int(empty_layer.resolve(empty_map, "11").get("variant", -1)) == -1, "and its forest look is the default")

func check_curated_flag() -> void:
	check(OverlaySchema.patch_error({"curated": true}).is_empty(), "The curated flag validates")
	check(not OverlaySchema.patch_error({"curated": "yes"}).is_empty(), "The curated flag must be a boolean")

func check_overlay_keys(map: MapCatalogue) -> void:
	var keyed_file: String = test_path("props-test-keys.json")
	var keyed_text: String = JSON.stringify({"schema": 2, "world": "mume", "terrain": {}, "regions": {}, "areas": {},
		"rooms": {"mume:1003": {"props": ["well"]}, "2": {"props": ["bench"]}, "mume:424242": {"props": ["chest"]},
			"mume:1007": {"props": ["altar"], "note": "by id"}, "7": {"props": ["rug"], "variant": 1}}})
	var keyed_out := FileAccess.open(keyed_file, FileAccess.WRITE)
	keyed_out.store_string(keyed_text)
	keyed_out.close()
	var keyed := MapOverlay.new()
	check(OverlayMerge.load_file(keyed, keyed_file, map), keyed.error)
	check_eq(keyed.room_entry("3").get("props"), ["well"], "A mume: key resolves to the room with that server id")
	check(str(keyed.room_entry("3").get("server_id", "")) == "1003", "and records the server id it came from")
	check_eq(keyed.room_entry("2").get("props"), ["bench"], "A map-file id still works as a key")
	check(keyed.rooms().has("mume:424242") and keyed.warnings.size() == 1 and "424242" in keyed.warnings[0],
		"A room this map lacks is kept for one that has it, and reported: " + str(keyed.warnings))
	check(keyed.room_entry("7").get("props") == ["altar"] and int(keyed.room_entry("7").get("variant", -1)) == 1,
		"The same room named both ways merges, the game's id winning field by field")
	keyed.set_room_entry("1", {"props": ["table"], "server_id": "1001"})
	keyed.set_room_entry("5", {"props": ["cairn"]})
	check(OverlayIO.save_file(keyed, keyed_file) == OK, "The overlay saves")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(keyed_file))
	var rooms_written: Dictionary = written["rooms"]
	check(rooms_written.has("mume:1001") and not rooms_written["mume:1001"].has("server_id"), "An entry that knows its server id is written under mume:")
	check(rooms_written.has("mume:1003") and rooms_written.has("mume:1007") and not rooms_written.has("3"), "A room read under mume: is written under mume:")
	check(rooms_written.has("2") and rooms_written.has("5") and rooms_written.has("mume:424242"), "A bare id without a server id stays bare, and an unknown room is passed through")
	var again := MapOverlay.new()
	check(OverlayMerge.load_file(again, keyed_file, map) and again.room_entry("1").get("props") == ["table"], "and it all reads back")
	DirAccess.remove_absolute(keyed_file)

func check_doorways_and_sides(map: MapCatalogue) -> void:
	var made: Array[String] = []
	add_room(map, "60", Vector3i(0, 20, 0), "INDOORS", {"name": "Entrance Hall",
		"description": "This is a cosy and friendly-looking dwarven home. A low archway, beaming warm light, leads to a bigger room due west."})
	for room: Array in [["61", Vector3i(-1, 20, 0), "Living Room"], ["62", Vector3i(1, 20, 0), "Street"]]:
		add_room(map, room[0], room[1], "INDOORS", {"name": room[2]})
	link(map, "60", "west", "61")
	link(map, "60", "east", "62")
	map.room_table.change_exit("60", "east", {"flags": ["EXIT", "DOOR"]})
	var tally: Dictionary = {}
	var hall: Array[String] = PropNames.names(RoomProps.derive(map, "60", tally))
	check(hall == ["archway:worked@west"], "An archway that leads to a room due west is the west doorway: " + str(hall))
	check(int(tally.get("doorway: on its side", 0)) == 1, "... counted as on its side: " + str(tally))
	add_room(map, "63", Vector3i(0, 22, 0), "INDOORS", {"description": "A low archway leads into the kitchen. A rug lies here."})
	for room: Array in [["64", Vector3i(0, 21, 0), "The Kitchen", "north"], ["65", Vector3i(0, 23, 0), "A Pantry", "south"]]:
		add_room(map, room[0], room[1], "INDOORS", {"name": room[2]})
		link(map, "63", room[3], room[0])
	made = PropNames.names(RoomProps.derive(map, "63"))
	check(made.has("archway:worked@north") and not made.has("archway:worked"), "An archway into the kitchen is the kitchen's doorway: " + str(made))
	add_room(map, "66", Vector3i(2, 22, 0), "INDOORS", {"description": "A low archway leads to a bigger room."})
	add_room(map, "67", Vector3i(2, 21, 0), "INDOORS", {"name": "Hall"})
	add_room(map, "68", Vector3i(3, 22, 0), "INDOORS", {"name": "Yard"})
	link(map, "66", "north", "67")
	link(map, "66", "east", "68")
	map.room_table.change_exit("66", "north", {"flags": ["EXIT", "DOOR"]})
	made = PropNames.names(RoomProps.derive(map, "66"))
	check(made == ["archway:worked@east"], "An archway that leads on is the doorway of the only way out with no door: " + str(made))
	add_room(map, "69", Vector3i(4, 22, 0), "INDOORS", {"description": "This narrow passage ends at a larger chamber, which can be seen beyond a sturdy iron portcullis, to the south."})
	add_room(map, "70", Vector3i(4, 23, 0), "INDOORS", {"name": "Chamber"})
	link(map, "69", "south", "70")
	map.room_table.change_exit("69", "south", {"flags": ["EXIT", "DOOR"]})
	tally = {}
	made = PropNames.names(RoomProps.derive(map, "69", tally))
	check(made.is_empty() and int(tally.get("doorway: the exit's door draws it", 0)) == 1,
		"A portcullis the way south is seen beyond is the south door's, not a prop: %s %s" % [made, tally])
	add_room(map, "71", Vector3i(6, 22, 0), "INDOORS", {"description": "An archway leads onward into the dark."})
	for room: Array in [["72", Vector3i(6, 21, 0), "north"], ["73", Vector3i(6, 23, 0), "south"]]:
		add_room(map, room[0], room[1], "INDOORS", {"name": "Tunnel"})
		link(map, "71", room[2], room[0])
	tally = {}
	made = PropNames.names(RoomProps.derive(map, "71", tally))
	check(made.is_empty() and int(tally.get("doorway: which way unclear", 0)) == 1,
		"An archway that leads on between two open ways stands nowhere rather than loose: %s %s" % [made, tally])
	add_room(map, "74", Vector3i(8, 22, 0), "INDOORS", {"description": "An archway stands here and a corridor leads north."})
	add_room(map, "75", Vector3i(9, 22, 0), "INDOORS", {"name": "Corridor"})
	link(map, "74", "east", "75")
	made = PropNames.names(RoomProps.derive(map, "74"))
	check(made == ["archway:worked"], "An archway whose sentence has something else lead on stays as it was: " + str(made))
	add_room(map, "76", Vector3i(10, 22, 0), "FIELD", {"name": "Grazing Land",
		"description": "A wide field spreads out here. A sturdy wooden fence stands to the south, while dense thorny bushes grow in abundance to the north."})
	tally = {}
	made = PropNames.names(RoomProps.derive(map, "76", tally))
	check(made.has("fence_run@south") and int(tally.get("side: south", 0)) >= 1, "A fence to the south stands south: %s %s" % [made, tally])
	add_room(map, "77", Vector3i(12, 22, 0), "FIELD", {"description": "A sturdy wooden fence lines the trail, which runs south towards a farm."})
	made = PropNames.names(RoomProps.derive(map, "77"))
	check(made.has("fence_run"), "A direction the trail runs is no side the fence stands at: " + str(made))
	add_room(map, "78", Vector3i(14, 22, 0), "INDOORS", {"description": "Two paintings hang on the western wall."})
	made = PropNames.names(RoomProps.derive(map, "78"))
	check(made.has("wall_painting@west"), "Paintings on the western wall hang there: " + str(made))

func check_stone_tables() -> void:
	var map := MapCatalogue.new()
	var said: Dictionary = {
		"In the centre of the room rests a massive stone table around which visitors gather.": "stone",
		"A great, ring-shaped table made of carved stone dominates the centre of the room.": "stone",
		"A long table of polished white marble stands at the centre of the room.": "marble",
		"A large oval-shaped table made of granite has fallen off two of its legs.": "granite",
		"A large stone rock in the centre acts as a table.": "stone",
		"Smooth stone walls. Around two large oaken tables stand eight robust chairs.": "",
		"Carved directly into the stone, while wooden tables take up the floor.": "",
		"A small table stands by the door.": "",
	}
	var index: int = 900
	for words: String in said:
		index += 1
		add_room(map, str(index), Vector3i(index, 0, 0), "INDOORS", {"description": words})
		var tables: Array[Dictionary] = RoomProps.derive(map, str(index)).filter(
			func(record: Dictionary) -> bool: return record["kind"] == "table")
		check(tables.size() == 1 and str(tables[0]["appearance"]) == said[words],
			"\"%s\" is a table of look '%s': %s" % [words, said[words], str(tables)])
	index += 1
	add_room(map, str(index), Vector3i(index, 0, 0), "INDOORS", {"contents": ["A great stone table has been set here."]})
	var seen: Array[Dictionary] = RoomProps.derive(map, str(index))
	check(seen.size() == 1 and PropNames.name_of(seen[0]) == "table:stone", "What the map lists of stone is the stone table: " + str(seen))
	var spec: Dictionary = PropNames.kind_row("table")
	for look: String in ["stone", "marble", "granite", "rock"]:
		check(str(spec["appearances"][look]["piece"]) == "stone_feast_table" and NatureMeshes.mesh("stone_feast_table") != null,
			"The %s table is the stone feast table, a piece with a mesh" % look)
	check(PropLooks.culture_appearance(spec, "stone", "dwarven") == "stone", "A dwarf's stone table is the stone table")
	check(PropLooks.culture_appearance(spec, "", "dwarven") == "dwarven", "A dwarf's plain table is the dwarven one, as before")
	check(PropLooks.culture_appearance(spec, "stone", "trollish") == "trollish", "A troll's stone table is the trolls' slab")
	check(PropLooks.culture_appearance(spec, "marble", "trollish") == "marble", "but a marble one in a troll's room is marble")
	check(PropLooks.culture_appearance(spec, "stone", "orcish") == "stone", "An orc's stone table is stone, not their planks")

func check_bridge_looks() -> void:
	for variant: String in ["", "stone", "marble", "iron", "rope", "log", "silver", "covered", "covered_log", "covered_hide", "covered_marble"]:
		var deck := RoomObjectView.new()
		deck.build("bridge", variant)
		root.add_child(deck)
		var extent: AABB = MapProps.extent_of(deck)
		var roof := deck.find_child(ObjectBridges.COVER_NODE, false, false) as Node3D
		var covered: bool = variant.begins_with(ObjectBridges.COVERED)
		check(extent.size.x > 15.9 and extent.size.z > WayShape.deck_width() - 0.05,
			"The %s deck spans the room: %s" % [variant if not variant.is_empty() else "plank", extent])
		check((roof != null) == covered, "The %s deck has %s roof" % [variant, "a" if covered else "no"])
		if roof != null:
			var top: float = MapProps.extent_of(roof).end.y
			check(roof.get_child_count() > 0 and top > 3.0 and top < Grid.LEVEL_HEIGHT,
				"and its roof stands over whoever is on it, under the next storey: top %.2f" % top)
		if variant == "silver":
			var metal := (deck.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
			check(metal != null and metal.albedo_color.v > 0.6 and metal.metallic < 0.5, "A silver deck is pale metal, not a mirror")
		if variant == "iron":
			var iron := (deck.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
			check(iron != null and int(iron.get_shader_parameter("detail_kind")) == Palette.DETAIL_PAVING,
				"An iron deck is the palette's iron in plates, not a flat grey: %s" % [iron])
			var rail := (deck.get_child(1) as MeshInstance3D).material_override as ShaderMaterial
			check(rail != null and int(rail.get_shader_parameter("detail_kind")) == Palette.DETAIL_ROCK, "and its posts and rails have the iron's grain")
		deck.free()

func check_package_one() -> void:
	var map := MapCatalogue.new()
	var cases: Array = [
		["CAVERN", {"description": "A pile of rubble blocks the passage to the east."}, "rubble", ""],
		["TUNNEL", {"name": "Rubble-filled Tunnel"}, "rubble", ""],
		["INDOORS", {"description": "The rubble-covered walls lean inward over the hall."}, "", "rubble"],
		["HILLS", {"description": "A small pile of stones forms a cairn on the hilltop."}, "cairn", "rubble"],
		["FOREST", {"description": "Rotting stumps stand here and there among the trees."}, "stumps", ""],
		["FIELD", {"description": "A few rotting windfall-apples litter the ground below the trees."}, "", "stumps"],
		["INDOORS", {"description": "Rotting stumps stand here and there."}, "", "stumps"],
		["FIELD", {"description": "A dense hedge prevents travel to the west."}, "hedge", ""],
		["FIELD", {"description": "Far to the north the great hedge can be seen as a dark line."}, "", "hedge"],
		["SHALLOW", {"description": "Tall reeds and cattails grow thickly along the banks."}, "reeds", ""],
		["WATER", {"description": "The water rushes over the rocks and swirls away."}, "", "reeds"],
		["FOREST", {"description": "Tall reeds grow by the stream."}, "", "reeds"],
		["HILLS", {"description": "Purple heather covers the slopes."}, "bracken:heather", ""],
		["BRUSH", {"description": "Prickly gorse bushes crowd the path."}, "bracken:gorse", ""],
		["FOREST", {"description": "Ferns grow thickly under the oaks."}, "bracken", ""],
		["INDOORS", {"description": "Ferns stand in pots by the door."}, "", "bracken"],
		["CAVERN", {"description": "White grinning skulls adorn the walls of this cave."}, "bones:skull", ""],
		["FOREST", {"description": "Skeletal trees reach over the path like the bones of giants."}, "", "bones"],
		["CAVERN", {"description": "Bones lie scattered across the floor, a skull among them."}, "bones", ""],
		["FIELD", {"description": "The skeleton of a ship lies half-built on the sand."}, "", "bones"],
		["CAVERN", {"description": "Jagged black crystals line the walls of this domed cave."}, "crystals:black", ""],
		["TUNNEL", {"description": "Wide veins of copper run through the rock."}, "crystals:copper", ""],
		["CAVERN", {"description": "The water of the pool is crystal clear, and crystals glitter in the walls."}, "", "crystals"],
		["INDOORS", {"description": "A crystal chandelier hangs from the ceiling."}, "", "crystals"],
		["FIELD", {"description": "Crystals glitter among the grass."}, "", "crystals"],
		["INDOORS", {"description": "Rakes and hoes are hanging on the wall, along with shovels."}, "tool_rack", ""],
		["TUNNEL", {"description": "The sound of tools echoes from somewhere deep in the mine."}, "", "tool_rack"],
		["TUNNEL", {"description": "The walls bear the marks of picks and shovels."}, "", "tool_rack"],
		["FIELD", {"description": "Broken tools lie scattered in the grass."}, "", "tool_rack"],
		["CITY", {"name": "Butchery"}, "butcher_block", ""],
		["INDOORS", {"name": "Small Bakery"}, "bread_oven", ""],
		["INDOORS", {"name": "Small Bakery"}, "sign_trade:loaf", ""],
		["CITY", {"name": "The Grocery"}, "produce", ""],
		["CITY", {"name": "Grotesque Remains of a Grocery"}, "", "produce"],
		["INDOORS", {"name": "Fish Shop", "mobflag": ["FOOD_SHOP"]}, "sign_trade:fish", "sign_trade:loaf"],
		["INDOORS", {"name": "Lodging Foyer", "mobflag": ["RENT"]}, "sign_trade:tankard", ""],
		["CITY", {"name": "The Smithy", "mobflag": ["WEAPON_SHOP"]}, "sign_trade:anvil", "sign_trade:sword"],
		["INDOORS", {"name": "Hall", "mobflag": ["MAGE_GUILD"]}, "sign_trade:mage", ""],
		["CITY", {"name": "Tailor's Shop"}, "cloth_bolts", ""],
		["CITY", {"name": "Tailor's Shop"}, "dress_form", ""],
		["CITY", {"name": "Jeweller"}, "jewel_case", ""],
		["CITY", {"name": "Leatherworkers"}, "hide_frame", ""],
		["CITY", {"name": "Herbalist"}, "apothecary_shelf", ""],
		["CITY", {"name": "Locksmith's Shop"}, "key_rack", ""],
		["INDOORS", {"name": "Fletcher's Workshop"}, "bow_rack", ""],
		["CITY", {"name": "Craftsmen's Shop"}, "pottery", ""],
		["CAVERN", {"name": "Brewery"}, "vat", ""],
		["INDOORS", {"name": "Pipeweed Storage"}, "drying_herbs:pipeweed", ""],
		["CITY", {"name": "Toymakers' Workshop"}, "lumber", ""],
		["FIELD", {"name": "An Old Quarry"}, "stone_blocks", ""],
		["FIELD", {"name": "Road South of a Quarry"}, "", "stone_blocks"],
		["CITY", {"name": "Frar's Bread Forge"}, "bread_oven", "smithy"],
		["CAVERN", {"name": "Battle Training Cave", "mobflag": ["WARRIOR_GUILD"], "description": "Orcs train here with crude weapons."}, "guild_banner:orc", ""],
		["CITY", {"name": "Warriors' Guild", "mobflag": ["WARRIOR_GUILD"]}, "guild_banner:warrior", ""],
		["CITY", {"name": "Warriors' Guild", "mobflag": ["WARRIOR_GUILD"]}, "training_dummy", ""],
		["CITY", {"name": "Hunter's Guild", "mobflag": ["RANGER_GUILD"]}, "bow_rack", ""],
		["INDOORS", {"name": "Guard Barracks"}, "bunk", ""],
		["INDOORS", {"name": "Ruined Barracks"}, "", "bunk"],
		["FIELD", {"name": "Training Grounds"}, "training_dummy", ""],
		["INDOORS", {"name": "A Modest Temple"}, "pews", ""],
		["INDOORS", {"name": "Small Library"}, "lectern", ""],
		["FIELD", {"name": "Secluded Campsite", "description": "Grass grows around a flattened patch of ground."}, "camp", "campfire"],
		["FIELD", {"name": "An Old Campsite", "description": "The cold ashes of a fire lie in a ring of stones."}, "campfire", ""],
		["FIELD", {"contents": "A campfire burns here, crackling softly."}, "campfire", ""],
		["INDOORS", {"description": "Old saddles are here and a horse and cart is standing near the east wall."}, "wagon", "cart"],
		["ROAD", {"contents": "The coach to Bree and Tharbad is here."}, "wagon", ""],
		["FIELD", {"description": "A hay wagon stands close to the barn."}, "cart", "wagon"],
		["INDOORS", {"description": "A small cart filled with bars of iron rests in the corner."}, "cart", "wagon"],
		["ROAD", {"description": "The wreck of a wagon lies here on the side of the road."}, "cart:wrecked", "wagon"],
		["FIELD", {"name": "A Wrecked Wagon"}, "cart:wrecked", ""],
		["ROAD", {"description": "You see that wagon wheels have dug deep ruts into the road."}, "", "cart"],
		["ROAD", {"name": "Deeply-rutted Wagon Trail", "description": "The road is wide enough for two carts to pass each other."}, "", "cart"],
		["FIELD", {"description": "There are a few cart and oxen tracks leading to the south."}, "", "cart"],
		["TUNNEL", {"contents": "An old, sturdy mine cart stands here on the end of a pair of iron rails."}, "mine_cart:rails", "cart"],
		["FIELD", {"name": "Under the Wagon", "description": "Just below the wagon a cavity has been dug out. The wagon remains here."}, "", "cart"],
		["ROAD", {"description": "Horses and horse-drawn carts can pass here."}, "", "wagon"],
		["HILLS", {"description": "Rocks large as wagons lie as thrown out by some giant hand."}, "", "cart"],
		["INDOORS", {"description": "The road outside is well used by wagons and coaches."}, "", "cart"],
		["CITY", {"description": "A few small boats are moored on one side of it."}, "boat_afloat", "boat"],
		["WATER", {"description": "Moored to it are several narrow wooden boats, clearly of fine craftsmanship."}, "boat_afloat", ""],
		["ROAD", {"contents": "The ferry is docked here, ready to be boarded."}, "boat_afloat", ""],
		["FOREST", {"contents": "The ferry is here, tied to a pier."}, "boat_afloat", ""],
		["CITY", {"description": "The quay, lined with boats of all sizes, begins to the south."}, "boat_afloat", ""],
		["WATER", {"contents": "A fisherman is sitting here in a boat in the middle of the water."}, "boat_afloat", ""],
		["SHALLOW", {"contents": "A canoe has been left here."}, "", "boat_afloat"],
		["FIELD", {"contents": "A canoe has been left here."}, "", "boat"],
		["FIELD", {"description": "The river is much too large to cross without a boat, though."}, "", "boat_afloat"],
		["FOREST", {"description": "There is even a small pier here for easy access with a small boat."}, "", "boat_afloat"],
		["CITY", {"contents": "A retired Captain stands here, selling boats."}, "", "boat_afloat"],
		["CITY", {"contents": "An elven boat-fisher is here hard at work on his boat."}, "", "boat_afloat"],
		["CITY", {"description": "To the west you can see the edge of the city quay with moored boats of many types."}, "", "boat_afloat"],
		["CITY", {"name": "Aboard the Ferry", "description": "The sails are furled while the ferry is docked to the quay."}, "", "boat_afloat"],
		["WATER", {"description": "The landing is long enough that a small boat may dock without running ashore."}, "", "boat_afloat"],
		["FOREST", {"description": "The floor of the hollow is lined with traces of boats dragged ashore."}, "", "boat_afloat"],
		["WATER", {"description": "Boats of leaves float gently on the water."}, "", "boat_afloat"],
		["CAVERN", {"description": "Rock dust hangs in the air. An abandoned ore cart has been overturned here."}, "mine_cart:wrecked", "cart"],
		["CITY", {"description": "The miners left a lone mine-cart that stands in the corner, half-filled with rubble and stones."}, "mine_cart:loaded", "cart"],
		["TUNNEL", {"name": "Windy Mineshaft", "description": "A lone cart stands here, its wooden walls rotting away in the damp air."}, "mine_cart", "cart"],
		["INDOORS", {"description": "Some metal tracks run along the floor with an empty mining cart left unattended."}, "mine_cart:rails", "cart"],
		["CAVERN", {"contents": "A decaying mining cart rests on one wheel here."}, "mine_cart:wrecked", "cart"],
		["ROAD", {"description": "The tunnel floor bears the tracks of the many mining carts that have passed over it."}, "", "mine_cart"],
		["TUNNEL", {"description": "Faint cart tracks, etched into the stone from years of loaded ore carts, lead you to the quarries."}, "", "mine_cart"],
		["INDOORS", {"name": "Smithy", "description": "Ore is smelted here. A small cart filled with bars of iron rests in the corner."}, "cart", "mine_cart"],
		["TUNNEL", {"contents": "A large copper cauldron stands here on three short, stout legs."}, "cauldron", "pot"],
		["FOREST", {"description": "A huge dulled, dirty cauldron, used to cook something or someone, hangs over the fire."}, "cauldron:fire", "pot"],
		["INDOORS", {"description": "A big pot hangs over a blazing fire."}, "cauldron:fire", "pot"],
		["CITY", {"description": "A cauldron precariously occupies the southeast corner."}, "cauldron", "pot"],
		["TUNNEL", {"description": "Below you is a roaring cauldron of water; the spume leaps up and licks at your face."}, "", "cauldron"],
		["FOREST", {"description": "Cauldrons of boiling mud simmer sullenly."}, "", "cauldron"],
		["INDOORS", {"name": "Kitchen"}, "pot", "cauldron"],
		["CITY", {"contents": "A well used clothes line is strung between two walls."}, "clothesline", ""],
		["CITY", {"description": "Rows of laundry stretch between the houses and in some cases over the road."}, "clothesline", ""],
		["ROAD", {"description": "High above, a laundry line stretches across the street, the bed sheets pegged to it flapping."}, "clothesline", ""],
		["INDOORS", {"description": "A corpse, rotting away in his clothes, hangs from the line."}, "", "clothesline"],
		["MOUNTAINS", {"name": "The Epilogue", "contents": "A well-used clothes line is strung between two walls."}, "", "clothesline"],
		["CAVERN", {"name": "Mahal's Way", "description": "The pillars lining the road to the west have here giving way to bas-relief carvings. Frozen in the wall are detailed scenes from the lives of dwarves."}, "wall_relief:figures", ""],
		["ROAD", {"name": "Road of Narvi", "description": "A set of runes carved in Khuzdul on the west wall proclaim this the Road of Narvi."}, "wall_relief:runes", ""],
		["INDOORS", {"description": "The junction between the walls and the ceiling is adorned by an ornamental frieze."}, "mural", "wall_relief"],
		["FOREST", {"description": "Much to your relief you can make out a path to the south."}, "", "wall_relief"],
		["INDOORS", {"contents": "A funeral chest carved in bas-relief finally draws one's attention."}, "", "wall_relief"],
		["INDOORS", {"description": "In the northern wall is a magnificent arched door decorated with fine carvings."}, "", "wall_relief"],
		["CITY", {"description": "The walls are not covered in reliefs, nor molded by carvings."}, "", "wall_relief"],
		["FIELD", {"description": "To the east, you see some carvings in a stone wall which might deserve closer examination."}, "", "wall_relief"],
		["FOREST", {"description": "A dozen grotesque cocoons dangle from the branches, like hanged men on the gallows."}, "cocoon", ""],
		["FOREST", {"description": "Abandoned cocoons lie scattered across the floor."}, "cocoon:ground", ""],
		["CAVERN", {"name": "The Hatchery", "description": "Grey, bulging eggsacks hang from sticky spider webs."}, "cocoon:eggs", ""],
		["FOREST", {"description": "Cocoons and egg sacks dangle from the webs."}, "cocoon", ""],
		["FOREST", {"description": "Cocoons and egg sacks dangle from the webs."}, "cocoon:eggs", ""],
		["FOREST", {"description": "There is at least one complete skeleton here, wrapped in spider-silk."}, "cocoon", ""],
		["FOREST", {"description": "There is also an option to head south, into a tight, black cocoon-like structure."}, "", "cocoon"],
		["INDOORS", {"name": "A Cocoon", "description": "A layer of opaque material covers this entire enclosure. Cocoons hang all about."}, "", "cocoon"],
		["SHALLOW", {"contents": "You see two canoes on the ground."}, "", "boat_afloat"],
	]
	for i: int in range(cases.size()):
		var case: Array = cases[i]
		var id: String = str(200 + i)
		add_room(map, id, Vector3i(i, 40, 0), str(case[0]), case[1])
		var names: Array[String] = PropNames.names(RoomProps.derive(map, id))
		var kinds_here: Array[String] = []
		var unsided: Array[String] = []
		for name: String in names:
			kinds_here.append(PropNames.kind_of(name))
			unsided.append(name.get_slice("@", 0))
		var label: String = "%s %s" % [case[0], str(case[1].get("name", case[1].get("description", case[1].get("contents", ""))))]
		if not str(case[2]).is_empty():
			check(str(case[2]) in unsided, "%s earns %s: %s" % [label, case[2], str(names)])
		if not str(case[3]).is_empty():
			check(not str(case[3]) in kinds_here and not str(case[3]) in names, "%s earns no %s: %s" % [label, case[3], str(names)])
		check(names.size() <= int(PropNames.limits()["max_props"]), "%s is within the cap" % label)
	var heap: Array[String] = PropNames.names(RoomProps.derive(map, str(200 + 18)))
	check(heap.count("bones") == 1 and not "bones:skull" in heap, "Scattered bones with a skull are one heap of bones: " + str(heap))
	var kinds: Dictionary = PropNames.kind_rows()
	for kind: String in kinds:
		for piece: Dictionary in kinds[kind].get("pieces", []):
			if str(piece.get("procedural", "")) == "campfire" or str(piece.get("piece", "")) == "campfire":
				check(kind == "campfire", "Only the campfire kind is a campfire; %s holds one" % kind)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/rules.json"))
	for rule: Dictionary in raw["rules"]:
		var props: Array = rule.get("props", [])
		if props.any(func(name: Variant) -> bool: return PropNames.kind_of(str(name)) == "campfire"):
			check(rule.get("loadflags", []).is_empty() and rule.get("mobflags", []).is_empty() and not rule.has("name"),
				"Rule %s stands a campfire from contents or prose only" % rule["id"])
	check(bool(kinds["hedge"].get("closed_only", false)), "The hedge is a closed_only wall kind")
	for kind: String in kinds:
		var appearances: Array = [""]
		appearances.append_array(kinds[kind].get("appearances", {}).keys())
		if kind == "crystals":
			appearances.append_array(["glowing", "black", "copper", "mithril"])
		if kind == "sign_trade":
			appearances.append_array(SignKit.EMBLEMS)
		if kind == "drying_herbs":
			appearances.append("pipeweed")
		if kind == "bones":
			appearances.append("skull")
		if kind == "mine_cart":
			appearances.append_array(["rails", "loaded", "wrecked"])
		if kind == "cauldron":
			appearances.append("fire")
		if kind == "wall_relief":
			appearances.append_array(["figures", "runes"])
		if kind == "cocoon":
			appearances.append_array(["ground", "eggs"])
		if kind == "drawbridge":
			appearances.append("rotten")
		for appearance: Variant in appearances:
			for piece: Dictionary in kinds[kind].get("pieces", []):
				var swap: Dictionary = kinds[kind].get("appearances", {}).get(str(appearance), {})
				var shape: String = str(swap.get("procedural", piece.get("procedural", "")))
				if shape.is_empty() or (shape == "cauldron_fire" and str(appearance) != "fire"):
					continue
				var view := RoomObjectView.new()
				if piece.has("model"):
					view.model = NatureMeshes.mesh(str(piece["model"]))
				view.build(shape, str(appearance))
				check(view.get_child_count() > 0, "%s:%s builds its %s" % [kind, appearance, shape])
				view.free()

func unused_web_job(map: MapCatalogue) -> CaveWebSeats:
	add_room(map, "1", Vector3i.ZERO, "CAVERN")
	var store := TileStore.new()
	store.frame_of["1"] = "cave"
	store.frames["cave"] = {}
	map.set_meta(TileStore.SHELL_META, store)
	var field := CaveRoomField.new()
	field.columns = 2
	field.rows = 2
	field.depths.resize(4)
	field.floors.resize(8)
	var job := CaveWebSeats.new()
	job.launch(field, store, map.layout, "1")
	check((job.group >= 0) == FanOut.may_fan_out(), "An unused web job runs in a group when the pool is available")
	return job

func check_web_joined(map: MapCatalogue, job: CaveWebSeats, action: String) -> void:
	var desk := TileStore.kept_on(map).get_meta(CaveWebSeats.DESK) as CaveWebSeats.Desk
	check(job.group == -1 and desk.running.is_empty(), action + " joins and releases the last unused web job")
	CaveWebSeats.finish_all(map)

func check_web_exit() -> void:
	var window := MapWindow.new()
	root.add_child(window)
	var map := MapCatalogue.new()
	CaveWebSeats.finish_all(map)
	check(TileStore.kept_on(map) == null, "Closing a map without cave jobs opens no shell file")
	window.catalogue = map
	var job: CaveWebSeats = unused_web_job(map)
	window.free()
	check_web_joined(map, job, "Leaving the tree")

func check_placement() -> void:
	check_web_exit()
	var map := MapCatalogue.new()
	add_room(map, "4", Vector3i(1, 1, 0), "FIELD", {"name": "Fountain Square", "loadflag": ["HERB"],
		"contents": "There is an old street-lamp on the border of the street.\nA wooden chest stands in the corner."})
	add_room(map, "5", Vector3i(2, 1, 0), "FIELD")
	add_room(map, "7", Vector3i(1, 0, 0), "FIELD")
	add_room(map, "9", Vector3i(1, 1, 1), "FIELD")
	link(map, "4", "east", "5")
	link(map, "5", "west", "4")
	link(map, "4", "south", "7")
	link(map, "7", "north", "4")
	link(map, "4", "up", "9")
	link(map, "9", "down", "4")
	add_room(map, "20", Vector3i(4, 1, 0), "FIELD", {"name": "Harlond's Stable", "loadflag": ["STABLE"]})
	add_room(map, "30", Vector3i(7, 1, 0), "CITY", {"name": "Vig's Shop", "mobflag": ["SHOP"],
		"contents": "A wooden chest stands in the corner.\nA large bookshelf sits against the wall.", "area": "Bree"})
	add_room(map, "50", Vector3i(1, 4, 0), "FIELD", {"description": "A dense hedge grows here. A pile of rubble lies by the path."})
	add_room(map, "64", Vector3i(2, 6, 0), "FIELD", {"description": "Rotting stumps stand among the ferns. Skulls are scattered about."})
	add_room(map, "51", Vector3i(2, 4, 0), "FIELD")
	add_room(map, "52", Vector3i(1, 3, 0), "FIELD")
	link(map, "50", "east", "51")
	link(map, "51", "west", "50")
	link(map, "50", "south", "52")
	link(map, "52", "north", "50")
	add_room(map, "53", Vector3i(5, 4, 0), "FIELD", {"description": "A trimmed hedge grows here."})
	for neighbour: Array in [["54", Vector3i(6, 4, 0), "east", "west"], ["55", Vector3i(4, 4, 0), "west", "east"],
			["56", Vector3i(5, 5, 0), "north", "south"], ["57", Vector3i(5, 3, 0), "south", "north"]]:
		add_room(map, str(neighbour[0]), neighbour[1], "FIELD")
		link(map, "53", str(neighbour[2]), str(neighbour[0]))
		link(map, str(neighbour[0]), str(neighbour[3]), "53")
	add_room(map, "60", Vector3i(8, 4, 0), "CAVERN", {"description": "Jagged crystals line the walls. Broken tools lie scattered about."})
	add_room(map, "61", Vector3i(9, 4, 0), "CAVERN")
	link(map, "60", "east", "61")
	link(map, "61", "west", "60")
	add_room(map, "66", Vector3i(4, 7, 0), "ROAD", {"description": "A horse and cart is standing here, ready to leave."})
	add_room(map, "67", Vector3i(5, 7, 0), "ROAD")
	add_room(map, "68", Vector3i(4, 6, 0), "ROAD")
	link(map, "66", "east", "67")
	link(map, "67", "west", "66")
	link(map, "66", "south", "68")
	link(map, "68", "north", "66")
	add_room(map, "75", Vector3i(2, 8, 0), "CAVERN", {"contents": "An old, sturdy mine cart stands here on the end of a pair of iron rails."})
	add_room(map, "76", Vector3i(1, 8, 0), "CAVERN")
	add_room(map, "77", Vector3i(2, 9, 0), "CAVERN")
	link(map, "75", "west", "76")
	link(map, "76", "east", "75")
	link(map, "75", "north", "77")
	link(map, "77", "south", "75")
	add_room(map, "78", Vector3i(3, 9, 0), "FIELD", {"description": "A cauldron of stew is bubbling on a low fire here."})
	add_room(map, "79", Vector3i(4, 9, 0), "FIELD")
	link(map, "78", "east", "79")
	link(map, "79", "west", "78")
	add_room(map, "80", Vector3i(6, 3, 0), "FIELD", {"contents": "A well used clothes line is strung between two walls."})
	add_room(map, "81", Vector3i(7, 3, 0), "FIELD")
	add_room(map, "82", Vector3i(6, 2, 0), "FIELD")
	link(map, "80", "east", "81")
	link(map, "81", "west", "80")
	link(map, "80", "south", "82")
	link(map, "82", "north", "80")
	add_room(map, "84", Vector3i(8, 2, 0), "CAVERN", {"name": "Mahal's Way", "description": "Frozen in the wall are detailed scenes carved in relief from the lives of dwarves."})
	add_room(map, "85", Vector3i(9, 2, 0), "CAVERN")
	add_room(map, "86", Vector3i(8, 1, 0), "CAVERN")
	link(map, "84", "east", "85")
	link(map, "85", "west", "84")
	link(map, "84", "south", "86")
	link(map, "86", "north", "84")
	add_room(map, "87", Vector3i(5, 8, 0), "TUNNEL", {"description": "Cocoons of every shape and size hang from the ceiling on thick strands of thread."})
	add_room(map, "88", Vector3i(5, 9, 0), "TUNNEL")
	link(map, "87", "north", "88")
	link(map, "88", "south", "87")
	add_room(map, "89", Vector3i(4, 2, 0), "ROAD", {"name": "On the Castle's Drawbridge"})
	add_room(map, "90", Vector3i(4, 3, 0), "ROAD")
	link(map, "89", "north", "90")
	link(map, "90", "south", "89")
	add_room(map, "70", Vector3i(7, 7, 0), "CITY", {"name": "A Landing", "description": "A few small boats are moored on one side of it."})
	add_room(map, "71", Vector3i(8, 7, 0), "WATER", {"contents": "A canoe has been left here."})
	add_room(map, "72", Vector3i(9, 7, 0), "WATER", {"contents": "A fisherman is sitting here in a boat in the middle of the water."})
	add_room(map, "73", Vector3i(7, 9, 0), "FIELD", {"description": "Boats are moored here."})
	link(map, "70", "east", "71")
	link(map, "71", "west", "70")
	link(map, "71", "east", "72")
	link(map, "72", "west", "71")
	add_room(map, "62", Vector3i(3, 3, 0), "INDOORS", {"name": "Small Bakery"})
	add_room(map, "63", Vector3i(3, 2, 0), "INDOORS")
	link(map, "62", "south", "63")
	link(map, "63", "north", "62")
	add_room(map, "91", Vector3i(5, 0, 0), "INDOORS", {"name": "A Low Room",
		"contents": "A brass lantern hangs from a hook here.\nA brazier of coals glows by the wall.",
		"description": "Rusty manacles are bolted to the stones, and ivy creeps in through a crack."})
	add_room(map, "92", Vector3i(6, 0, 0), "INDOORS")
	link(map, "91", "east", "92")
	link(map, "92", "west", "91")
	add_room(map, "93", Vector3i(9, 0, 0), "INDOORS", {"name": "A Foul Den"})
	add_room(map, "95", Vector3i(4, -3, 0), "INDOORS", {"name": "A Crossing of Passages",
		"contents": "A brass lantern hangs from a hook here.\nA dim lantern hangs from a hook here."})
	for neighbour: Array in [["94", Vector3i(5, -3, 0), "east", "west"], ["97", Vector3i(3, -3, 0), "west", "east"],
			["98", Vector3i(4, -2, 0), "north", "south"], ["99", Vector3i(4, -4, 0), "south", "north"]]:
		add_room(map, str(neighbour[0]), neighbour[1], "INDOORS")
		link(map, "95", str(neighbour[2]), str(neighbour[0]))
		link(map, str(neighbour[0]), str(neighbour[3]), "95")
	var overlay := MapOverlay.new()
	overlay.set_room_entry("4", {"boundaries": {"north": "hedge", "west": "hedge"}})
	overlay.set_room_entry("20", {"boundaries": {"north": "fence", "west": "fence", "east": "fence", "south": "fence"}})
	overlay.set_room_entry("50", {"boundaries": {"north": "hedge", "west": "hedge"}})
	overlay.set_room_entry("89", {"add": ["drawbridge@north"]})
	overlay.set_room_entry("93", {"materials": {"culture": "orcish"}, "add": ["lamp", "shackles"]})
	PlacePeople.use_record({"rooms": {"93": ["orc", "room reading"]}})
	PropsLayerFixture.lay(overlay, map)
	overlay.set_room_entry("88", {"baked_props": [{"prop": "hanging_roots", "origin": "reading", "builder": "props", "evidence": "roots dangling from the roof"},
		{"prop": "gem_stalactite", "origin": "reading", "builder": "props", "evidence": "stalactites hang down from the roof"}]})
	PropsOnChecks.seed_kitchen(self, map, overlay)
	bake_made_up(map, overlay)
	var expected: Array[String] = overlay.room_props(map, "4")
	check("fountain" in expected and "chest" in expected and "lamp" in expected and "herbs" in expected,
		"The fixture earns every placement class: " + str(expected))
	var stable: Array[String] = overlay.room_props(map, "20")
	check("fence_run" in stable and "trough" in stable and "hay" in stable, "The stable earns its fence, trough and hay: " + str(stable))

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.radius = 12
	var previous := MapCatalogue.new()
	app.window.catalogue = previous
	var old_job: CaveWebSeats = unused_web_job(previous)
	app.window.configure(map, overlay, "4")
	check_web_joined(previous, old_job, "Replacing a map")
	app.navigator.confirm_room("4", true)
	for frame: int in range(30):
		await process_frame
	app.window.settle_now()
	PropsOnChecks.fixture(self, app.window.views.get("96") as MapRoomView)
	var room: MapRoomView = app.window.views.get("4")
	check(room != null and room.has_node("Props"), "A room with props has a Props node")
	if room == null or not room.has_node("Props"):
		app.queue_free()
		await process_frame
		app = null
		return
	var records: Array = room.get_node("Props").get_meta("records", [])
	var placed: Dictionary[String, Dictionary] = {}
	for record: Dictionary in records:
		placed[str(record["kind"])] = record
		var point: Vector3 = record["position"]
		var radius: float = float(PropNames.kind_row(record["kind"]).get("footprint", 0.5))
		var margin: float = 0.0 if record["place"] == "wall" else radius
		check(absf(point.x) + margin <= Grid.SIZE / 2 and absf(point.z) + margin <= Grid.SIZE / 2,
			"%s stands inside the room" % record["kind"])
		if record["place"] != "wall":
			check(RoomArea.of(room).keeps_clear(point, radius), "%s keeps off the active area and its ways" % record["kind"])
		check(not PropSlots.in_stairwell(room, point, radius), "%s keeps out of the stairwell" % record["kind"])
	for i: int in range(records.size()):
		for j: int in range(i + 1, records.size()):
			var a: Dictionary = records[i]
			var b: Dictionary = records[j]
			var ra: float = float(PropNames.kind_row(a["kind"]).get("footprint", 0.5))
			var rb: float = float(PropNames.kind_row(b["kind"]).get("footprint", 0.5))
			if ra == 0.0 or rb == 0.0:
				continue
			var gap: float = Vector2(a["position"].x, a["position"].z).distance_to(Vector2(b["position"].x, b["position"].z))
			check(gap >= ra + rb, "%s and %s do not overlap" % [a["kind"], b["kind"]])
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append(KnownExits.closure_on(map, "4", side))
	check(sides[0]["kind"] == "hedge" and sides[1]["kind"] == "hedge" and sides[2]["opening"] and sides[3]["opening"],
		"The fixture bakes the two closed sides and two ways out")
	var accent_radius: float = 0.4
	var near_side: float = Grid.SIZE / 2 - PropSlots.ROUGH_INSET - PropSlots.ACCENT_INSET - accent_radius - 0.05
	for at: Array in [[4.0, 3.5], [-3.2, -4.5], [4.5, -4.5], [-3.0, 3.0], [3.0, 3.0]]:
		var tucked: Dictionary = PropSlots.tucked_slot(room, sides, at, accent_radius, [])
		check(tucked == PropSlots.tucked_slot(room, sides, at, accent_radius, []), "An accent drawn at %s goes to the same place every time" % str(at))
		if tucked.is_empty():
			continue
		var spot: Vector3 = tucked["position"]
		check(RoomArea.of(room).keeps_clear(spot, accent_radius) and not PropSlots.in_stairwell(room, spot, accent_radius)
			and absf(spot.x) + accent_radius <= Grid.SIZE / 2 and absf(spot.z) + accent_radius <= Grid.SIZE / 2,
			"An accent drawn at %s stands inside the room, clear of the middle, the ways and the stairs: %s" % [str(at), str(spot)])
		check(maxf(absf(spot.x), absf(spot.z)) >= near_side and Vector2(spot.x, spot.z).length() > Vector2(float(at[0]), float(at[1])).length(),
			"and against a side, further out than it was drawn: %s from %s" % [str(spot), str(at)])
	var north_east: Dictionary = PropSlots.tucked_slot(room, sides, [4.0, 3.5], accent_radius, [])
	check(not north_east.is_empty() and (north_east["position"] as Vector3).z <= -near_side,
		"One drawn in the north-east goes against the closed north side rather than the open east: " + str(north_east))
	var south_west: Dictionary = PropSlots.tucked_slot(room, sides, [-3.2, -4.5], accent_radius, [])
	check(not south_west.is_empty() and (south_west["position"] as Vector3).x <= -near_side,
		"One drawn in the south-west goes against the closed west side rather than the open south: " + str(south_west))
	check(app.window.views.has("20") and app.window.views["20"].has_node("Props"), "The stable is built with props")
	if app.window.views.has("20") and app.window.views["20"].has_node("Props"):
		var barn: Array = app.window.views["20"].get_node("Props").get_meta("records", [])
		for record: Dictionary in barn:
			if record["kind"] != "fence_run":
				continue
			var fence: Vector3 = record["position"]
			check(maxf(absf(fence.x), absf(fence.z)) > Grid.SIZE / 2 - PropSlots.ROUGH_INSET - 0.05
				and minf(absf(fence.x), absf(fence.z)) < 0.01, "The fence runs along the middle of a wall, at %s" % str(fence))
			var circles: Array[Vector3] = PropSlots.footprints(PropNames.kind_row("fence_run"), record)
			check(circles.size() >= 5 and is_equal_approx(circles[0].z, PropSlots.WALL_DEPTH), "A fence run is a row of thin footprints")
	if placed.has("lamp"):
		var point: Vector3 = placed["lamp"]["position"]
		check(maxf(absf(point.x), absf(point.z)) > 6.0 and (point.x > 0.0 or point.z > 0.0), "The lamp stands beside a way in, at %s" % str(point))
	if placed.has("fountain"):
		var point: Vector3 = placed["fountain"]["position"]
		check(is_equal_approx(absf(point.x), PropSlots.QUADRANT) and is_equal_approx(absf(point.z), PropSlots.QUADRANT), "The fountain takes a quarter of the floor")
	var portal: Dictionary = PropSlots.find_slot(room, [{"kind": "hedge", "opening": false}, {"kind": "hedge", "opening": false},
		{"kind": "none", "opening": true}, {"kind": "none", "opening": true}], PropNames.kind_row("archway"), [], RandomNumberGenerator.new(), 3)
	check(not portal.is_empty() and portal["position"].is_equal_approx(Vector3(0, 0, Grid.SIZE / 2)) and int(portal["side"]) == 3,
		"An archway @south stands in the south opening: " + str(portal))
	var closed_portal: Dictionary = PropSlots.find_slot(room, [{"kind": "hedge", "opening": false}, {"kind": "hedge", "opening": false},
		{"kind": "none", "opening": true}, {"kind": "none", "opening": true}], PropNames.kind_row("archway"), [], RandomNumberGenerator.new(), 1)
	check(not closed_portal.is_empty() and absf(closed_portal["position"].z) < Grid.SIZE / 2 - 1.0,
		"An archway named on a closed side falls back to standing in the room: " + str(closed_portal))
	var span: Dictionary = PropSlots.find_slot(room, [], PropNames.kind_row("bridge"), [], RandomNumberGenerator.new(), 1)
	check(is_equal_approx(float(span["yaw"]), PI / 2), "A bridge @north runs north-south")
	span = PropSlots.find_slot(room, [], PropNames.kind_row("bridge"), [], RandomNumberGenerator.new(), 2)
	check(is_equal_approx(float(span["yaw"]), 0.0), "A bridge @east runs west-east")
	var deck := RoomObjectView.new()
	deck.build("bridge", "stone")
	root.add_child(deck)
	var extent: AABB = MapProps.extent_of(deck)
	check(extent.size.x > 15.9 and absf(extent.size.z - WayShape.deck_width()) < 0.05 and WayShape.deck_width() < 12.5
		and absf(extent.position.y + extent.size.y - 0.9) < 0.2,
		"A stone deck spans the room, %.1f of its 16 wide, with its walking surface at the floor: %s" % [WayShape.deck_width(), extent])
	var open_deck := RoomObjectView.new()
	open_deck.openings.assign([Vector3(6.5, 8.0, 1.0)] as Array[Vector3])
	open_deck.build("bridge", "stone")
	root.add_child(open_deck)
	var blocking: int = 0
	for piece: Node in open_deck.get_children():
		var part := piece as MeshInstance3D
		if part == null or part.position.z < 0.0 or part.position.y < 0.1:
			continue
		var reach: float = (part.mesh as BoxMesh).size.x / 2.0 if part.mesh is BoxMesh else 0.0
		if part.position.x + reach > 6.5 + 0.3 - 0.01 and part.position.x - reach < 8.0:
			blocking += 1
	check(blocking == 0 and MapProps.extent_of(open_deck).size.z > WayShape.deck_width() - 0.05,
		"and a deck left open by a way beside it has nothing of its parapet over the opening: %d pieces" % blocking)
	deck.free()
	var crossing_deck := RoomObjectView.new()
	crossing_deck.build("bridge_cross", "")
	root.add_child(crossing_deck)
	var cross_extent: AABB = MapProps.extent_of(crossing_deck)
	check(cross_extent.size.x > 15.9 and cross_extent.size.z > 15.9, "A crossing reaches all four ways out: " + str(cross_extent))
	crossing_deck.free()
	for fire_case: Array in [["torch", "torch", true, false], ["hearth", "hearth", true, true],
			["campfire", "campfire", true, true], ["altar", "candle", false, false]]:
		var burning := RoomObjectView.new()
		burning.build(str(fire_case[0]))
		root.add_child(burning)
		var fires: Array[Node] = burning.find_children("Fire", "FireView", true, false)
		check(not fires.is_empty(), "A %s has a fire" % fire_case[0])
		if not fires.is_empty():
			var fire: FireView = fires[0]
			var flame := fire.get_node_or_null("Flame") as MeshInstance3D
			check(fire.kind == fire_case[1] and flame != null and (flame.material_override as ShaderMaterial).shader == FireView.FLAME_SHADER,
				"a %s fire whose flame is drawn by the fire shader" % fire_case[1])
			check(fire.has_node("Sparks") == bool(fire_case[2]) and fire.has_node("Smoke") == bool(fire_case[3]),
				"with sparks %s and smoke %s" % [fire_case[2], fire_case[3]])
			check(flame != null and flame.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and no shadow")
		check(burning.find_children("*", "Light3D", true, false).is_empty(), "and it gives no light of its own")
		burning.free()
	if NatureKit.available():
		var basket: MeshInstance3D = MapProps.kit_piece({"piece": "brazier", "width": 0.9}, null)
		check(basket != null and not basket.find_children("Fire", "FireView", true, false).is_empty(), "A brazier's fire basket burns")
		if basket != null:
			basket.free()

	var wide: Dictionary = {"place": "quadrant", "footprint": 2.3}
	var slot: Dictionary = PropSlots.find_slot(room, [{"kind": "hedge", "opening": false}, {"kind": "hedge", "opening": false},
		{"kind": "none", "opening": true}, {"kind": "none", "opening": true}], wide, [], RandomNumberGenerator.new())
	check(not slot.is_empty() and RoomArea.of(room).keeps_clear(slot["position"], 2.3), "A camp-sized landmark still finds a quarter off the active area")
	for taken: Vector3 in PropSlots.occupied(room):
		for record: Dictionary in records:
			var radius: float = float(PropNames.kind_row(record["kind"]).get("footprint", 0.5))
			if radius == 0.0:
				continue
			var gap: float = Vector2(record["position"].x, record["position"].z).distance_to(Vector2(taken.x, taken.y))
			check(gap >= radius + taken.z, "%s keeps out of the scatter" % record["kind"])
	if TownKit.available() and app.window.views.has("30") and app.window.views["30"].has_node("Frontage"):
		var street: MapRoomView = app.window.views["30"]
		var buildings: Array[Rect2] = []
		for child: Node in street.get_node("Frontage").get_children():
			var standing := child as MeshInstance3D
			if standing != null and standing.mesh != null:
				var box: AABB = standing.transform * standing.mesh.get_aabb()
				buildings.append(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)))
		check(not buildings.is_empty(), "The street fixture has a building")
		var shop: Array = street.get_node("Props").get_meta("records", []) if street.has_node("Props") else []
		check(shop.size() >= 2, "The shop still finds room for its props beside the buildings: " + str(shop.size()))
		for record: Dictionary in shop:
			var point: Vector3 = record["position"]
			for building: Rect2 in buildings:
				check(not building.grow(0.2).has_point(Vector2(point.x, point.z)), "%s stands clear of the building at %s" % [record["kind"], str(point)])
	elif not TownKit.available():
		print("town pack not installed: the building check was skipped")

	check_package_one_placement()

	app.window.reload_visuals()
	for frame: int in range(30):
		await process_frame
	app.window.settle_now()
	var again: Array = app.window.views["4"].get_node("Props").get_meta("records", [])
	check(again.size() == records.size(), "Rebuilding places the same number of props")
	for i: int in range(mini(again.size(), records.size())):
		check(again[i]["kind"] == records[i]["kind"] and again[i]["position"].is_equal_approx(records[i]["position"]),
			"Rebuilding places %s where it was" % records[i]["kind"])
	app.queue_free()
	await process_frame
	app = null

func rock_behind(field: CaveRoomField, holder: Node3D) -> bool:
	var box: AABB = holder.get_meta("extent")
	var out: Vector3 = holder.basis.z.normalized()
	var back: Vector3 = holder.transform * Vector3(box.get_center().x, box.get_center().y, box.position.z)
	return field.rock.call(field.to_rock * (back + out * field.clearest(back, out)), field.to_rock * (back - out * ROCK_REACH)) != null

func side_near(point: Vector3) -> int:
	if absf(point.x) >= absf(point.z):
		return 0 if point.x < 0.0 else 2
	return 1 if point.z < 0.0 else 3

func check_package_one_placement() -> void:
	var expected: Dictionary = {
		"50": ["rubble", "hedge"],
		"64": ["stumps", "bracken", "bones"],
		"60": ["crystals", "tool_rack"],
		"62": ["bread_oven", "bread_shelf", "counter", "crate", "sign_trade"],
		"66": ["wagon"],
		"75": ["mine_cart"],
		"78": ["cauldron"],
		"80": ["clothesline"],
		"84": ["wall_relief"],
		"87": ["cocoon"],
	}
	for id: String in expected:
		check(app.window.views.has(id) and app.window.views[id].has_node("Props"), "Fixture room %s is built with props" % id)
		if not app.window.views.has(id) or not app.window.views[id].has_node("Props"):
			continue
		var view: MapRoomView = app.window.views[id]
		var records: Array = view.get_node("Props").get_meta("records", [])
		var unplaced: Array = view.get_node("Props").get_meta("unplaced", [])
		var kinds_here: Array[String] = []
		for record: Dictionary in records:
			kinds_here.append(str(record["kind"]))
		for kind: String in expected[id]:
			check(kind in kinds_here, "Room %s places its %s: placed %s, unplaced %s; taken %s" % [id, kind, str(kinds_here), str(unplaced), str(PropSlots.occupied(view))])
		for record: Dictionary in records:
			var point: Vector3 = record["position"]
			var kind: String = str(record["kind"])
			var radius: float = float(PropNames.kind_row(kind).get("footprint", 0.5))
			var margin: float = 0.0 if record["place"] == "wall" else radius
			check(absf(point.x) + margin <= Grid.SIZE / 2 and absf(point.z) + margin <= Grid.SIZE / 2,
				"%s in room %s stands inside the room" % [kind, id])
			if record["place"] == "wall":
				if bool(view.open_sides[side_near(point)]):
					check(RoomArea.of(view).keeps_clear(point, PropSlots.WALL_DEPTH), "%s in room %s keeps out of the way in at %s" % [kind, id, str(point)])
			elif record["place"] != "approach":
				check(RoomArea.of(view).keeps_clear(point, radius), "%s in room %s keeps off the active area and its ways" % [kind, id])
			check(not PropSlots.in_stairwell(view, point, radius), "%s in room %s keeps out of the stairwell" % [kind, id])
			if kind == "hedge":
				check(not bool(view.open_sides[side_near(point)]), "The hedge stands on a closed side, not one with a way out, at %s" % str(point))
		for i: int in range(records.size()):
			for j: int in range(i + 1, records.size()):
				var a: Dictionary = records[i]
				var b: Dictionary = records[j]
				if a["place"] == "wall" or b["place"] == "wall":
					continue
				var ra: float = float(PropNames.kind_row(a["kind"]).get("footprint", 0.5))
				var rb: float = float(PropNames.kind_row(b["kind"]).get("footprint", 0.5))
				var gap: float = Vector2(a["position"].x, a["position"].z).distance_to(Vector2(b["position"].x, b["position"].z))
				check(ra == 0.0 or rb == 0.0 or gap >= ra + rb, "%s and %s in room %s do not overlap" % [a["kind"], b["kind"], id])
	check_wagon_placement()
	check_boat_placement()
	check_log_ashore()
	check_drawn_level_on_mesh()
	check_long_prop("75", "mine_cart")
	check_cauldron_placement()
	check_long_prop("80", "clothesline")
	var line: Node3D = prop_in("80", "clothesline")
	if line != null:
		var height: float = (line.get_meta("extent", AABB()) as AABB).size.y
		check(height > 1.6 and height < 2.0, "The clothesline's posts stand above head height of a hobbit: %.2f" % height)
	check_relief_placement()
	check_cocoon_placement()
	for kind: String in ["hanging_roots", "gem_stalactite"]:
		var hung: Node3D = prop_in("88", kind)
		check(hung != null, "%s draws in the tunnel" % kind)
		if hung == null:
			continue
		var room: MapRoomView = app.window.views["88"]
		var over: float = RoomCeilingScript.height_over(room, app.catalogue, app.overlay, hung.position)
		var extent: AABB = MapProps.extent_of(hung)
		check(is_equal_approx(hung.position.y + extent.end.y * hung.scale.y, over), "%s meets the ceiling at its slot" % kind)
		check(hung.position.y + extent.position.y * hung.scale.y > 0.0, "%s ends above the floor" % kind)
		check(MapProps.on_ceiling(hung), "%s is anchored on the ceiling" % kind)
	check_hung_placement()
	check_drawbridge_placement()
	check(app.window.views.has("53"), "The open fixture room is built")
	if app.window.views.has("53"):
		var open_room: MapRoomView = app.window.views["53"]
		var placed_open: Array = open_room.get_node("Props").get_meta("records", []) if open_room.has_node("Props") else []
		var unplaced_open: Array = open_room.get_node("Props").get_meta("unplaced", []) if open_room.has_node("Props") else []
		check(not placed_open.any(func(r: Dictionary) -> bool: return r["kind"] == "hedge") and "hedge" in unplaced_open,
			"A hedge in a room open on all four sides stands nowhere: placed %s, unplaced %s" % [str(placed_open.size()), str(unplaced_open)])
		var sides: Array[Dictionary] = []
		for side: int in range(4):
			sides.append({"kind": "hedge", "opening": true})
		check(PropSlots.find_slot(open_room, sides, PropNames.kind_row("hedge"), [], RandomNumberGenerator.new()).is_empty(),
			"The slot finder gives a closed_only kind no slot on open sides")
		var closed: Array[Dictionary] = []
		for side: int in range(4):
			closed.append({"kind": "stone", "opening": false})
		var wanted: Array = [["lumber", "north", Vector2(0.0, -1.0)], ["lumber", "west", Vector2(-1.0, 0.0)],
			["lumber", "southeast", Vector2(1.0, 1.0)], ["standing_stone", "east", Vector2(1.0, 0.0)],
			["standing_stone", "northwest", Vector2(-1.0, -1.0)], ["campfire", "south", Vector2(0.0, 1.0)],
			["fence_run", "south", Vector2(0.0, 1.0)]]
		for row: Array in wanted:
			for attempt: int in range(4):
				var rng := RandomNumberGenerator.new()
				rng.seed = attempt
				var slot: Dictionary = PropSlots.find_slot(open_room, closed, PropNames.kind_row(str(row[0])), [], rng, -1, str(row[1]))
				var at: Vector3 = slot.get("position", Vector3.ZERO)
				var way: Vector2 = row[2]
				var fits: bool = not slot.is_empty() and (way.x == 0.0 or at.x * way.x > 2.5) and (way.y == 0.0 or at.z * way.y > 2.5)
				check(fits, "%s@%s stands to the %s: %s" % [row[0], row[1], row[1], str(at)])

func check_wagon_placement() -> void:
	if not app.window.views.has("66") or not app.window.views["66"].has_node("Props"):
		return
	var view: MapRoomView = app.window.views["66"]
	var spec: Dictionary = PropNames.kind_row("wagon")
	var holder: Node3D = null
	for child: Node in view.get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == "wagon":
			holder = child as Node3D
	check(holder != null, "The wagon room builds a wagon")
	if holder == null:
		return
	var slot: Dictionary = {"position": Vector3(holder.position.x, 0.0, holder.position.z), "yaw": holder.rotation.y}
	var circles: Array[Vector3] = PropSlots.footprints(spec, slot)
	check(circles.size() >= 3, "The wagon's footprint is a row along its length: %d circles" % circles.size())
	for circle: Vector3 in circles:
		var point := Vector3(circle.x, 0.0, circle.y)
		check(RoomArea.of(view).keeps_clear(point, circle.z), "The wagon keeps off the active area and its ways at %s" % str(point))
		check(not PropSlots.in_stairwell(view, point, circle.z), "The wagon keeps out of the stairwell at %s" % str(point))
		check(absf(point.x) + circle.z <= Grid.SIZE / 2 and absf(point.z) + circle.z <= Grid.SIZE / 2,
			"The wagon stands inside the room at %s" % str(point))
	var quarter: float = fposmod(holder.rotation.y, PI / 2)
	check(quarter < 0.01 or quarter > PI / 2 - 0.01, "The wagon stands along a side: yaw %.2f" % holder.rotation.y)
	var extent: AABB = holder.get_meta("extent", AABB())
	check(absf(extent.position.y) < 0.06, "The wagon stands on the ground: its underside at %.3f" % extent.position.y)
	check(extent.size.z > 3.6 and extent.size.z <= float(spec["length"]) + 0.05 and extent.size.x <= float(spec["footprint"]) * 2.0 + 0.05,
		"The wagon and horse fit their footprint: %s" % str(extent.size))
	check(extent.size.y > 1.6 and extent.size.y < 2.2, "The horse stands about a mob horse's height: %.2f" % extent.size.y)

func check_long_prop(id: String, kind: String) -> void:
	var holder: Node3D = prop_in(id, kind)
	check(holder != null, "Fixture room %s builds its %s" % [id, kind])
	if holder == null:
		return
	var view: MapRoomView = app.window.views[id]
	var spec: Dictionary = PropNames.kind_row(kind)
	var slot: Dictionary = {"position": Vector3(holder.position.x, 0.0, holder.position.z), "yaw": holder.rotation.y}
	var circles: Array[Vector3] = PropSlots.footprints(spec, slot)
	check(circles.size() >= 3, "The %s's footprint is a row along its length: %d circles" % [kind, circles.size()])
	for circle: Vector3 in circles:
		var point := Vector3(circle.x, 0.0, circle.y)
		check(RoomArea.of(view).keeps_clear(point, circle.z), "The %s keeps off the active area and its ways at %s" % [kind, str(point)])
		check(not PropSlots.in_stairwell(view, point, circle.z), "The %s keeps out of the stairwell at %s" % [kind, str(point)])
		check(absf(point.x) + circle.z <= Grid.SIZE / 2 and absf(point.z) + circle.z <= Grid.SIZE / 2,
			"The %s stands inside the room at %s" % [kind, str(point)])
	var quarter: float = fposmod(holder.rotation.y, PI / 2)
	check(quarter < 0.01 or quarter > PI / 2 - 0.01, "The %s stands along a side: yaw %.2f" % [kind, holder.rotation.y])
	var extent: AABB = holder.get_meta("extent", AABB())
	check(absf(extent.position.y) < 0.06, "The %s stands on the ground: its underside at %.3f" % [kind, extent.position.y])
	check(extent.has_volume() and extent.size.z <= float(spec["length"]) + 0.05 and extent.size.x <= float(spec["footprint"]) * 2.0 + 0.05,
		"The %s fits its footprint: %s" % [kind, str(extent.size)])

func check_cauldron_placement() -> void:
	var holder: Node3D = prop_in("78", "cauldron")
	check(holder != null, "The camp builds its cauldron")
	if holder == null:
		return
	var spec: Dictionary = PropNames.kind_row("cauldron")
	var radius: float = float(spec["footprint"])
	var point := Vector3(holder.position.x, 0.0, holder.position.z)
	check(RoomArea.of(app.window.views.get("78")).keeps_clear(point, radius), "The cauldron keeps off the active area and its ways at %s" % str(point))
	var extent := AABB()
	var first: bool = true
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if child.get_parent() is FireView:
			continue
		var drawn := child as MeshInstance3D
		var local: AABB = NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()
		extent = local if first else extent.merge(local)
		first = false
	check(absf(extent.position.y) < 0.06, "The cauldron stands on the ground: its underside at %.3f" % extent.position.y)
	check(extent.size.x <= radius * 2.0 + 0.05 and extent.size.z <= radius * 2.0 + 0.05 and extent.size.y > 0.6 and extent.size.y < 1.0,
		"The cauldron and its fire fit their footprint: %s" % str(extent.size))
	check(not holder.find_children("*", "FireView", true, false).is_empty(), "A fire burns under the cauldron")
	var pot_triangles: int = 0
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if child.get_parent() is FireView:
			continue
		var drawn := child as MeshInstance3D
		if drawn.mesh == null:
			continue
		for surface: int in range(drawn.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(drawn.mesh, surface)
			if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				continue
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			if indices is PackedInt32Array and not (indices as PackedInt32Array).is_empty():
				pot_triangles += (indices as PackedInt32Array).size() / 3
			else:
				pot_triangles += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	check(pot_triangles > 100, "The cauldron's pot stands over the fire: %d triangles" % pot_triangles)

func check_relief_placement() -> void:
	if not app.window.views.has("84") or not app.window.views["84"].has_node("Props"):
		return
	var view: MapRoomView = app.window.views["84"]
	var bands: int = 0
	for child: Node in view.get_node("Props").get_children():
		if str(child.get_meta("kind", "")) != "wall_relief":
			continue
		bands += 1
		var holder := child as Node3D
		var point := Vector3(holder.position.x, 0.0, holder.position.z)
		var side: int = side_near(point)
		check(not bool(view.open_sides[side]), "The relief is on a closed side, not side %d with a way out, at %s" % [side, str(point)])
		check(absf(point.x) > Grid.SIZE / 2 - 2.0 or absf(point.z) > Grid.SIZE / 2 - 2.0, "The relief stands against a wall: %s" % str(point))
		var extent: AABB = holder.get_meta("extent", AABB())
		check(extent.position.y > 1.0 and extent.end.y < 2.4, "The relief is a band at eye height: %.2f to %.2f" % [extent.position.y, extent.end.y])
		check(extent.size.x > 2.3 and extent.size.x < 2.7, "The relief runs 2.4 along its wall: %s" % str(extent.size))
		check(extent.end.z < 0.1, "Nothing of the relief stands more than 0.1 proud of its face: %.2f" % extent.end.z)
	check(bands >= 1 and bands <= 2, "The cavern carves one or two bands: %d" % bands)

func check_cocoon_placement() -> void:
	var holder: Node3D = prop_in("87", "cocoon")
	check(holder != null, "The spider's tunnel hangs its cocoons")
	if holder == null:
		return
	var spec: Dictionary = PropNames.kind_row("cocoon")
	var point := Vector3(holder.position.x, 0.0, holder.position.z)
	check(absf(point.x) > 3.0 and absf(point.z) > 3.0, "The cocoons hang in a corner: %s" % str(point))
	check(RoomArea.of(app.window.views.get("87")).keeps_clear(point, float(spec["footprint"])), "The cocoons keep off the active area and its ways at %s" % str(point))
	var extent: AABB = holder.get_meta("extent", AABB())
	var lowest: float = INF
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		lowest = minf(lowest, (NatureMeshes.relative_transform(drawn, holder) * drawn.get_aabb()).position.y)
	var drawn_top: float = RoomCeilingScript.height_over(app.window.views.get("87"), app.catalogue, app.overlay, point)
	check(lowest > PropSlots.HEAD_HEIGHT - 0.5 and lowest < drawn_top - 0.5, "The lowest cocoon hangs clear of the floor: %.2f" % lowest)
	check(absf(extent.end.y - drawn_top) < 0.2, "The web the cocoons hang from is the drawn ceiling %.2f: %.2f" % [drawn_top, extent.end.y])
	check(extent.size.x <= float(spec["footprint"]) * 2.0 + 0.1 and extent.size.z <= float(spec["footprint"]) * 2.0 + 0.1,
		"The cocoons fit their footprint: %s" % str(extent.size))

func check_hang_data(kinds: Dictionary) -> void:
	var hung_models: Dictionary = {}
	for kind: String in kinds:
		var specs: Array = [kinds[kind]]
		if kinds[kind].get("indoor") is Dictionary:
			var inside: Dictionary = (kinds[kind] as Dictionary).duplicate()
			inside.merge(kinds[kind]["indoor"], true)
			specs.append(inside)
			for piece: Dictionary in (kinds[kind]["indoor"] as Dictionary).get("pieces", []):
				for entry: Variant in piece.get("any", [piece.get("piece", "")]):
					var model: String = PropLooks.model_name(entry)
					check(NatureKit.has(model) and NatureMeshes.mesh(model) != null, "Kind %s names %s indoors, a piece with a mesh" % [kind, model])
		for spec: Dictionary in specs:
			var entries: Array = []
			for piece: Dictionary in spec.get("pieces", []):
				entries.append(piece)
				for look: String in spec.get("appearances", {}):
					var swapped: Dictionary = piece.duplicate()
					swapped.merge(spec["appearances"][look], true)
					entries.append(swapped)
			for piece: Dictionary in entries:
				var models: Array = (piece.get("any", [piece.get("piece", "")]) as Array).map(func(entry: Variant) -> String: return PropLooks.model_name(entry))
				var hanging: Array = models.filter(func(model: Variant) -> bool: return PropSlots.model_hangs(str(model)))
				if not piece.has("hang"):
					check(hanging.is_empty(), "Kind %s stands %s on the floor, models that hang: its piece needs a `hang` height" % [kind, str(hanging)])
					continue
				check(str(spec.get("place", "edge")) == "wall", "Kind %s hangs a piece, so it is placed at a wall" % kind)
				check(not hanging.is_empty(), "Kind %s's hung piece names a model that hangs: %s" % [kind, str(models)])
				var top: float = float(piece["hang"])
				check(top <= PropSlots.HANG_HIGHEST and PropSlots.hang_top(top) <= MapRoof.BASE - MapRoof.CLEARANCE,
					"Kind %s hangs no higher than %.1f and under every lid: %.2f" % [kind, PropSlots.HANG_HIGHEST, top])
				var long: float = float(piece.get("drop", piece.get("height", 0.0)))
				check(long > 0.0 and top - long > 0.3, "Kind %s's hung piece ends over the floor: %.2f long from %.2f" % [kind, long, top])
				if str(piece.get("mount", "")) == "arm":
					check(top - long >= PropSlots.HEAD_HEIGHT - 0.001, "Kind %s's lantern or fire basket hangs over head height: its foot at %.2f" % [kind, top - long])
				for model: Variant in hanging:
					hung_models[str(model)] = true
	check(hung_models.size() >= 20, "The hang placement uses the kits' hanging models: %d" % hung_models.size())
	var lamp: Dictionary = kinds["lamp"]
	check(PropSlots.under_roof(lamp, BakedRooms.OPEN) == lamp and str(PropSlots.under_roof(lamp, BakedRooms.ROOFED)["place"]) == "wall"
		and PropSlots.hangs(PropSlots.under_roof(lamp, BakedRooms.UNDERGROUND)) and not PropSlots.hangs(lamp)
		and PropSlots.under_roof(lamp, BakedRooms.ROOFED, "elven") == lamp
		and PropSlots.hangs(PropSlots.under_roof(lamp, BakedRooms.ROOFED, "orcish")),
		"A lamp is a post under the sky and in an elven house, a hung lantern under any other roof and under rock")

func check_tree_trial(kinds: Dictionary) -> void:
	var own: Array = NatureKit.TREES["tree_broadleaf"]
	var before: String = OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "")
	check(not NatureKit.tree_trial().is_empty(), "The kit-trees trial ships on (PERF.35: the classic trees retired)")
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "0")
	check(NatureKit.tree_trial().is_empty() and NatureKit.trial_trees("117901", 0, own) == own
		and NatureKit.trial_spec("tree", kinds["tree"], "117901") == kinds["tree"], "Off, the trial's wood keeps its own trees")
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "1")
	var trial: Dictionary = NatureKit.tree_trial()
	check(not trial.is_empty() and (trial.get("rooms", []) as Array).size() > 10, "Switched on, the trial names its wood's rooms")
	if not trial.is_empty():
		var room: String = str(trial["rooms"][0])
		var models: Dictionary = {}
		for look: String in trial.get("trees", {}):
			for model: Variant in trial["trees"][look]:
				models[str(model)] = true
		for model: Variant in trial.get("prop", []):
			models[str(model)] = true
		for model: String in models:
			var tree: Mesh = NatureMeshes.mesh(model)
			var surfaces: int = TreeFoliage.SURFACES if tree != null and tree.has_meta(Palette.CANOPY_CUTOUT) else 1
			check(NatureKit.is_kit_tree(model) and tree != null and tree.get_surface_count() == surfaces,
				"The trial's %s is a tree of the kit: one textured surface, or wood and leaf cards" % model)
		check(models.size() >= 8, "The trial tries the kit's trees: %d" % models.size())
		var mixed: Array = NatureKit.trial_trees(room, 0, own)
		check(mixed != own and NatureKit.is_kit_tree(str(mixed[0])), "A broadleaf room of the wood mixes the kit's trees: " + str(mixed))
		check(NatureKit.is_kit_tree(str(NatureKit.trial_trees(room, 2, NatureKit.TREES["tree_conifer"])[0])), "Its conifers are the kit's broadleaf too")
		check(NatureKit.trial_trees("1", 0, own) != own and NatureKit.is_default_wood(NatureKit.trial_wood("1")),
			"A room outside the hand woods mixes the kit's trees too (the trial's `default`)")
		check(NatureKit.is_kit_tree(str(NatureKit.trial_trees("1", 2, NatureKit.TREES["tree_conifer"])[0])), "Its conifers are the kit's broadleaf too")
		check_trial_default(trial)
		var spec: Dictionary = NatureKit.trial_spec("tree", kinds["tree"], room)
		check(NatureKit.is_kit_tree(str(spec["pieces"][0]["piece"])) and (spec["pieces"][0]["any"] as Array).size() > 1
			and str(kinds["tree"]["pieces"][0]["piece"]) == "tree_broadleaf", "A `tree` prop of the wood is a kit's tree, the kind itself untouched")
		check(NatureKit.is_kit_tree(str(NatureKit.trial_spec("tree", kinds["tree"], "1")["pieces"][0]["piece"])) and NatureKit.trial_spec("bush", kinds["bush"], room) == kinds["bush"],
			"Any other room's `tree` prop is a kit broadleaf too (the Trees switch); no other kind changes")
		check(not NatureKit.is_kit_tree("tree_broadleaf") and not NatureKit.is_kit_tree("grove_stump_cut"), "A stump and the woods' own trees are no kit trees")
		check_trial_woods(trial, kinds)
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, before)

func check_trial_default(trial: Dictionary) -> void:
	var wood: Dictionary = trial.get("default", {})
	check(NatureKit.is_default_wood(wood) and NatureKit.trial_wood("1") == wood, "The trial has a default wood, room 1's")
	check(NatureKit.is_kit_tree(str(NatureKit.trial_spec("tree", {"pieces": [{"piece": "tree_broadleaf"}]}, "1")["pieces"][0]["piece"])),
		"The default stands a kit broadleaf as a `tree` prop")
	var deep: Dictionary = NatureKit.trial_deep("1")
	check(not deep.is_empty() and float(deep["share"]) < 1.0 and not (deep["dead"] as Array).is_empty() and NatureKit.is_kit_tree(str(deep["trees"][0])),
		"The default's dark wood stands the kit's tall trees, fewer, and its bare ones: %s" % str(deep))
	check(is_equal_approx(NatureKit.trial_crown("1", 0.7), 1.0) and is_equal_approx(NatureKit.trial_crown("1", 0.9), 1.0)
		and is_equal_approx(NatureKit.trial_crown("1", 1.6), 0.45) and is_equal_approx(NatureKit.trial_crown("1", 2.0), 0.45)
		and NatureKit.trial_crown("1", 1.25) < 1.0 and NatureKit.trial_crown("1", 1.25) > 0.45,
		"The default's crown share follows the region's tree_scale: %.2f at 1.25" % NatureKit.trial_crown("1", 1.25))
	var fangorn: String = str((trial["woods"]["fangorn"]["rooms"] as Dictionary).keys()[0])
	var chet: String = str(trial["rooms"][0])
	check(is_equal_approx(NatureKit.trial_crown(fangorn, 0.9), 0.45) and is_equal_approx(NatureKit.trial_crown(chet, 1.6), 1.0)
		and NatureKit.trial_wood(fangorn) == trial["woods"]["fangorn"], "The hand woods keep their own crown shares and win over the default")
	check(NatureKit.read_mood("A Dark Wood", "Dead trees stand all about, their bark peeling.") == "dead"
		and NatureKit.read_mood("Forest", "Twisted roots break the path.") == "gnarled"
		and NatureKit.read_mood("Forest", "Huge old oaks tower over you.") == "ancient"
		and NatureKit.read_mood("The Old Forest Road", "The road runs on.") == ""
		and NatureKit.read_mood("Forest", "A pleasant wood of beeches.") == "", "Moods read from a room's words as pick_rooms.py reads them")
	check(NatureKit.trial_mood(wood, "1", "gnarled") == "gnarled" and NatureKit.trial_mood(wood, "1") == ""
		and NatureKit.trial_mood(trial["woods"]["fangorn"], fangorn, "dead") == str(trial["woods"]["fangorn"]["rooms"][fangorn]),
		"The default wood takes the mood read from a room's words, a hand wood its own list")
	check(NatureKit.trial_tall("1", "ancient") > 1.0 and float(NatureKit.trial_deep("1", "dead")["dead_share"]) > 0.0
		and str(NatureKit.trial_trees("1", 3, [], "dead")[0]) in NatureKit.trial_models(trial["moods"]["dead"]),
		"A default room whose words name ancient trees stands them taller, dead ones more bare ones, leant on first")
	var rows: Array = trial.get("species", [])
	check(TreeSpecies.read_species("Golden Wood", "Tall mallorns rise about you.", rows) == "trees_1119_mallorn"
		and TreeSpecies.read_species("Forest", "A spruce leans over an old oak.", rows) == "trees_1119_fir"
		and TreeSpecies.read_species("Forest", "Ash trees and alders.", rows) == "m1121_ash"
		and TreeSpecies.read_species("Forest", "The first light falls.", rows) == "",
		"A room's words name its tree, the first named, through the fallbacks")
	check(str(NatureKit.trial_trees("1", 0, [], "", "", "trees_1119_willow")[0]) == "trees_1119_willow"
		and "trees_1119_mallorn" in NatureKit.trial_trees("1", 0, [], "", "lorien") and not "trees_1119_mallorn" in NatureKit.trial_trees("1", 0, [])
		and str(NatureKit.trial_trees("1", 2, [])[0]) in ["trees_1119_pine", "trees_1119_fir"],
		"A named tree leads; Lorien's mix is its mallorns; a conifer wood stands the kit's conifers")

func check_trial_woods(trial: Dictionary, kinds: Dictionary) -> void:
	var woods: Dictionary = trial.get("woods", {})
	check(woods.has("mirkwood") and woods.has("fangorn"), "The trial has a stretch of Mirkwood and one of Fangorn: " + str(woods.keys()))
	var first: String = str(trial["rooms"][0])
	check(NatureKit.trial_wood(first) == trial and NatureKit.is_default_wood(NatureKit.trial_wood("1")),
		"Chetwood's rooms are the trial's own, room 1 in no hand wood of it: the default")
	check(NatureKit.trial_trees(first, 0, []) == NatureKit.trial_models(trial["trees"]["0"]) and NatureKit.trial_deep(first).is_empty()
		and is_equal_approx(NatureKit.trial_tall(first), 1.0), "Chetwood mixes what it mixed, no mood leant on, no taller")
	var seen: Dictionary = {}
	for room: Variant in trial["rooms"]:
		seen[str(room)] = true
	var moods: Dictionary = trial.get("moods", {})
	for name: String in woods:
		var wood: Dictionary = woods[name]
		var rooms: Dictionary = wood.get("rooms", {})
		check(rooms.size() >= 24, "%s: a few dozen rooms, %d" % [name, rooms.size()])
		var counts: Dictionary = {}
		for room: String in rooms:
			check(not seen.has(room), "%s: room %s is in one wood only" % [name, room])
			seen[room] = true
			var mood: String = str(rooms[room])
			counts[mood] = int(counts.get(mood, 0)) + 1
			check(mood.is_empty() or moods.has(mood), "%s: room %s's mood is one the trial has models for: %s" % [name, room, mood])
		print("    %s: %d rooms, by what their descriptions say of their trees %s" % [name, rooms.size(), str(counts)])
		for mood: String in moods:
			for model: Variant in moods[mood]:
				check(NatureKit.is_kit_tree(str(model)) and NatureMeshes.mesh(str(model)) != null, "The %s rooms' %s is a tree of the kit" % [mood, model])
			var room: String = str(rooms.find_key(mood))
			if not rooms.values().has(mood):
				continue
			var mixed: Array = NatureKit.trial_trees(room, 3, NatureKit.TREES["tree_ancient"])
			var deep: Dictionary = NatureKit.trial_deep(room)
			var leant: Array = deep["trees"] if not deep.is_empty() else mixed
			var named: Array = NatureKit.trial_models(moods[mood])
			var share: int = leant.filter(func(model: Variant) -> bool: return model in named).size()
			check(str(leant[0]) in named and share * 2 > leant.size() and leant == (NatureKit.trial_deep(room)["trees"] if not deep.is_empty() else NatureKit.trial_trees(room, 3, [])),
				"%s: a room that names %s trees (%s) leans on the models for them, the same every time: %d of %d" % [name, mood, room, share, leant.size()])
		var plain: String = str(rooms.find_key(""))
		check(NatureKit.is_kit_tree(str(NatureKit.trial_spec("tree", kinds["tree"], plain)["pieces"][0]["piece"])), "%s: a `tree` prop is a kit's tree" % name)
		if wood.has("deep"):
			var deep: Dictionary = NatureKit.trial_deep(plain)
			check(not deep.is_empty() and not (deep["dead"] as Array).is_empty() and float(deep["share"]) < 1.0 and float(deep["dead_share"]) < 0.0,
				"%s, a dark wood: the kit's trees for its tall ones and its dead ones, fewer of them: %s" % [name, str(deep)])
			for model: Variant in (deep["trees"] as Array) + (deep["dead"] as Array):
				check(NatureKit.is_kit_tree(str(model)), "%s's %s is a tree of the kit" % [name, model])
			if rooms.values().has("dead"):
				check(float(NatureKit.trial_deep(str(rooms.find_key("dead")))["dead_share"]) > 0.0, "%s: a room that names dead trees stands more bare ones" % name)
		if rooms.values().has("ancient"):
			check(NatureKit.trial_tall(str(rooms.find_key("ancient"))) > 1.0, "%s: a room that names ancient trees stands them taller" % name)
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "0")
	var away: String = str((woods.get("mirkwood", {}) as Dictionary).get("rooms", {}).keys()[0]) if woods.has("mirkwood") else "1"
	check(NatureKit.trial_wood(away).is_empty() and NatureKit.trial_deep(away).is_empty() and is_equal_approx(NatureKit.trial_tall(away), 1.0)
		and NatureKit.trial_trees(away, 3, ["x"]) == ["x"], "Off, the further woods keep their own trees too")
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "1")

func check_kit_trees_on_map(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var before: String = OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "1")
	var trial: Dictionary = NatureKit.tree_trial()
	var hand: Dictionary = {}
	for room: Variant in trial.get("rooms", []):
		hand[str(room)] = true
	for name: String in trial.get("woods", {}):
		for room: String in (trial["woods"][name].get("rooms", {}) as Dictionary):
			hand[room] = true
	var woods: Array[String] = []
	var dark: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if hand.has(id) or catalogue.layout.frame_of(id) != MapLayout.WORLD:
			continue
		if TerrainDressing.dark_wood(catalogue, overlay, id):
			dark.append(id)
		elif str(catalogue.field(id, "terrain", "")) == "FOREST":
			woods.append(id)
	woods.sort()
	dark.sort()
	check(not woods.is_empty() and not dark.is_empty(), "The map has woods outside the hand woods: %d, and dark woods' rooms: %d" % [woods.size(), dark.size()])
	if woods.is_empty():
		OS.set_environment(NatureKit.TREE_TRIAL_ENV, before)
		return
	var sample: Array[String] = []
	for i: int in range(0, woods.size(), maxi(1, woods.size() / 36)):
		sample.append(woods[i])
	var dark_sample: Array[String] = []
	for i: int in range(0, dark.size(), maxi(1, dark.size() / 6)):
		dark_sample.append(dark[i])
	check(NatureKit.is_default_wood(NatureKit.trial_wood(sample[0])) and not NatureKit.is_default_wood(NatureKit.trial_wood(str(trial["rooms"][0]))),
		"A wood outside the hand woods is the trial's default, Chetwood's room its own")
	var kit_rooms: int = 0
	var broad_rooms: int = 0
	var bare: Array[String] = []
	var conifer_rooms: int = 0
	var conifer_kit: Array[String] = []
	var moods: Dictionary = {}
	for id: String in sample + dark_sample:
		OS.set_environment(NatureKit.TREE_TRIAL_ENV, "0")
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var own: int = trees_in(view, false)
		check(trees_in(view, true) == 0, "Off, room %s draws no kit tree" % id)
		view.free()
		OS.set_environment(NatureKit.TREE_TRIAL_ENV, "1")
		view = MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var kit: int = trees_in(view, true)
		var label: String = "%s (%s, %s, look %d)" % [id, catalogue.room_table.name_of(id), view.region, view.variant]
		if id in dark_sample:
			check(kit > 0 or own == 0, "A dark wood's room outside the Mirkwood stretch stands the kit's tall trees: %s, %d of its own %d" % [label, kit, own])
		elif view.variant == 2:
			conifer_rooms += 1
			if own > 0 and kit == 0:
				conifer_kit.append(label)
		elif own > 0:
			broad_rooms += 1
			kit_rooms += int(kit > 0)
			if kit == 0:
				bare.append("%s: own %d" % [label, own])
		if kit > 0:
			var mood: String = NatureKit.room_mood(catalogue, id)
			check(mood == NatureKit.read_mood(catalogue.room_table.name_of(id), catalogue.room_table.field(id, "description")),
				"Room %s's mood is what its words say, the same again: %s" % [id, mood])
			moods[mood] = int(moods.get(mood, 0)) + 1
		view.free()
	print("kit trees everywhere: %d of %d broadleaf, birch and old rooms with trees of their own draw kit trees, %d conifer rooms, %d dark-wood rooms; moods read %s; bare: %s"
		% [kit_rooms, broad_rooms, conifer_rooms, dark_sample.size(), str(moods), str(bare)])
	check(broad_rooms > 0 and kit_rooms == broad_rooms and bare.is_empty(), "Every sampled wood outside the hand woods that has trees of its own draws the kit's: %d of %d" % [kit_rooms, broad_rooms])
	check(conifer_kit.is_empty(), "Conifer rooms with trees draw the kit's broadleaf with the kit on (no conifer left): %s" % str(conifer_kit))
	check(moods.size() >= 2, "The sample's rooms read more than one mood from their words: %s" % str(moods))
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, before)

func trees_in(view: MapRoomView, kit: bool) -> int:
	var own: Dictionary = {}
	for kind: String in NatureKit.TREES:
		for piece: Variant in NatureKit.TREES[kind]:
			own[str(piece)] = true
	var count: int = 0
	for child: Node in view.get_children():
		if not child is MultiMeshInstance3D or not str(child.name).begins_with("Terrain_"):
			continue
		var piece: String = str(child.name).trim_prefix("Terrain_")
		if (NatureKit.is_kit_tree(piece) if kit else own.has(piece)):
			count += (child as MultiMeshInstance3D).multimesh.instance_count
	return count

func check_off_wall_of_a_scaled_room() -> void:
	for stretch: Vector2 in [Vector2.ONE, Vector2(2.0, 2.0), Vector2(1.0, 2.0), Vector2(0.625, 0.625)]:
		var field := CaveRoomField.new()
		field.columns = 17
		field.rows = 17
		field.west = -8.0
		field.north = -8.0
		field.depths.resize(17 * 17)
		for row: int in range(17):
			for column: int in range(17):
				field.depths.encode_s8(row * 17 + column, roundi((row - 2.0) * CaveRoomField.DEPTH_STEPS))
		var room := Node3D.new()
		field.stretch = stretch
		CaveRoomField.attach(room, field)
		var slot: Dictionary = CaveRoomField.on_wall(room, Vector3.ZERO, Vector3(0.0, 0.0, -1.0), {})
		var seat: Vector3 = slot["position"]
		var back: Vector3 = seat - Basis(Vector3.UP, float(slot["yaw"])).z * float(slot["off_wall"])
		check(absf(field.depth_at(back.x, back.z)) < 0.02, "A piece hung in a room drawn at %s is pushed back just to the rock: %.2f deep" % [str(stretch), field.depth_at(back.x, back.z)])
		check(CaveRoomField.on_wall(room, Vector3.ZERO, Vector3(0.0, 0.0, 1.0), {}).is_empty(), "A side with no rock before it gives no seat on a wall, in a room drawn at %s" % str(stretch))
		for turn: float in [-1.0, 1.0]:
			var beside: Vector3 = field.along_wall(seat, turn, 0.4, CaveRoomField.WALL_KEEP)
			check(absf(beside.distance_to(seat) - 0.4) < 0.1 and absf(field.depth_at(beside.x, beside.z) - CaveRoomField.WALL_KEEP) < 0.02,
				"The next seat along the wall is as far off the rock, in a room drawn at %s: %s after %s" % [str(stretch), beside, seat])
		room.free()

func check_hung(view: MapRoomView, holder: Node3D, label: String, top: float = -1.0, overhead: bool = false) -> int:
	var found: int = 0
	var half: float = Grid.SIZE / 2
	var ground: float = DrawnGround.in_room(view, Vector3(holder.position.x, 0.0, holder.position.z))
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		if not drawn.has_meta("hung"):
			continue
		found += 1
		var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
		check(CaveRoomField.of(view) != null or (box.position.x >= -half and box.end.x <= half and box.position.z >= -half and box.end.z <= half),
			"%s hangs inside the room (a shell room's rock may stand past the cell: its wall check below): %s" % [label, str(box)])
		if top >= 0.0:
			check(absf(box.end.y - ground - PropSlots.hang_top(top)) < 0.02, "%s hangs with its top at %.2f: %.2f over the ground" % [label, PropSlots.hang_top(top), box.end.y - ground])
		check(box.end.y - ground <= PropSlots.HANG_HIGHEST + 0.01 and box.end.y - ground <= MapRoof.eave_height() - MapRoof.CLEARANCE,
			"%s hangs under the lid: its top at %.2f" % [label, box.end.y - ground])
		check(box.position.y - ground > 0.3, "%s ends over the floor: %.2f" % [label, box.position.y - ground])
		if overhead:
			check(box.position.y - ground >= PropSlots.HEAD_HEIGHT - 0.02, "%s hangs over head height: its foot at %.2f" % [label, box.position.y - ground])
		var middle: Vector3 = box.get_center()
		var side: int = side_near(Vector3(holder.position.x, 0.0, holder.position.z))
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var field: CaveRoomField = CaveRoomField.of(view)
		var was: Vector3 = middle - (drawn.get_meta(HungOnRock.SHIFT, Vector3.ZERO) as Vector3)
		var out: float = (field.depth_at(was.x, was.z) - absf(Vector3(box.size.x * field.stretch.x, 0.0, box.size.z * field.stretch.y).dot(field.into(was.x, was.z))) * 0.5) if field != null else Vector3(middle.x, 0.0, middle.z).dot(normal)
		var at_wall: bool = (out > -0.3 and out < 0.35) if field != null else (out >= half - PropSlots.ROUGH_INSET - 0.7 and out <= half)
		check(at_wall, "%s hangs at its wall (a shell room: its back off the rock): %.2f, half %.1f" % [label, out, half])
		if view.open_sides[side]:
			var gap: float = PropSlots.WIDE_OPENING_HALF if side < view.wide_sides.size() and view.wide_sides[side] else PropSlots.OPENING_HALF
			var reach: float = maxf(absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)), 0.0) * 0.5
			check(absf(Vector3(middle.x, 0.0, middle.z).dot(tangent)) - reach >= gap - 0.3,
				"%s hangs clear of the way through its side: %.2f along it, the gap %.1f either way" % [label, Vector3(middle.x, 0.0, middle.z).dot(tangent), gap])
	return found

func check_hung_on_map(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var rooms: Dictionary = {}
	var posts: int = 0
	var elven_inside: int = 0
	for id: String in catalogue.room_table.ids():
		var names: Array[String] = overlay.room_props(catalogue, id)
		var asked: bool = false
		var sky: String = ""
		var culture: String = ""
		for name: String in names:
			var kind: String = PropNames.kind_of(name)
			if not kind in ["lamp", "torch", "vine", "shackles"]:
				continue
			if not asked:
				asked = true
				sky = BakedRooms.sky(catalogue, id)
				culture = BakedRooms.word(catalogue, id, "culture")
			var said: String = PropNames.appearance_of(name)
			var spec: Dictionary = PropNames.kind_row(kind)
			spec = PropSlots.under_roof(spec, sky, PropLooks.culture_appearance(spec, said, culture))
			var look: String = PropLooks.culture_appearance(spec, said, culture)
			var label: String = ""
			match kind:
				"lamp":
					if PropSlots.hangs(spec):
						label = "lanterns of the orcs' kit" if look in ["orcish", "trollish"] else "lanterns"
					else:
						posts += 1
						elven_inside += int(sky != BakedRooms.OPEN)
				"torch":
					if look == "brazier":
						label = "braziers and fire baskets"
				"vine":
					label = "ivy"
				"shackles":
					label = "hook chains of the orcs' kit" if look in ["orcish", "trollish"] else "chains"
			if label.is_empty():
				continue
			var ids: Array = rooms.get(label, [])
			if not id in ids:
				ids.append(id)
			rooms[label] = ids
	var counts: Array[String] = []
	for label: String in ["lanterns", "lanterns of the orcs' kit", "braziers and fire baskets", "chains", "hook chains of the orcs' kit", "ivy"]:
		counts.append("%s %d" % [label, (rooms.get(label, []) as Array).size()])
	print("hung at a wall, rooms: %s; lamps left as posts %d (%d of them under a roof, the elven lamp)" % [", ".join(counts), posts, elven_inside])
	check(rooms.has("lanterns") and rooms.has("ivy") and rooms.has("chains"), "Lanterns, ivy and chains hang in the rooms whose words name them: " + str(counts))
	check(posts > 0, "The lamps under the sky stay posts: %d" % posts)
	var built: int = 0
	var hung: int = 0
	var unplaced: int = 0
	var models: Dictionary = {}
	for label: String in rooms:
		var ids: Array = rooms[label]
		var step: int = maxi(1, ids.size() / 12)
		var sample: Array[int] = []
		sample.assign(range(0, ids.size(), step))
		var caves: Array[String] = ["118890", "784"]
		for cave: String in caves:
			var at: int = ids.find(cave)
			if at >= 0 and at not in sample:
				sample.append(at)
		for index: int in sample:
			var id: String = ids[index]
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(catalogue, overlay, id)
			MapProps.build(view, catalogue, overlay)
			built += 1
			if id in caves:
				print("hung at a wall, built cave %s for %s" % [id, label])
			check_shell_wall_slots(view, id)
			if view.has_node("Props"):
				for name: Variant in view.get_node("Props").get_meta("unplaced", []):
					unplaced += int(PropNames.kind_of(str(name)) in ["lamp", "torch", "vine", "shackles"])
				for child: Node in view.get_node("Props").get_children():
					var kind: String = str(child.get_meta("kind", ""))
					if not kind in ["lamp", "torch", "vine", "shackles"] or bool(child.get_meta("pinned", false)):
						continue
					hung += check_hung(view, child as Node3D, "%s of room %s (%s)" % [kind, id, catalogue.room_table.name_of(id)], -1.0,
						kind in ["lamp", "torch"])
					for drawn: Node in child.find_children("*", "MeshInstance3D", true, false):
						if drawn.has_meta("hung"):
							for model: String in HUNG_MODELS:
								if NatureMeshes.mesh(model) == (drawn as MeshInstance3D).mesh:
									models[model] = int(models.get(model, 0)) + 1
			view.free()
	print("hung at a wall, sample: %d rooms built, %d pieces hung, %d of their props found no wall; models seen: %s" % [built, hung, unplaced, JSON.stringify(models)])
	check(hung >= built / 3, "The sample's rooms hang their pieces: %d in %d rooms" % [hung, built])

func check_shell_wall_slots(view: MapRoomView, id: String) -> void:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null:
		return
	for side: int in range(view.normals.size()):
		for offset: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			var slot: Dictionary = PropSlots.wall_slot(view, view.normals[side], offset, PropSlots.ROUGH_INSET)
			if slot.is_empty():
				continue
			var at: Vector3 = slot["position"]
			check(field.depth_at(at.x, at.z) >= CaveRoomField.WALL_KEEP - 0.01,
				"A wall slot of shell room %s (side %d, %.0f along) stands in its hollow: %.2f in" % [id, side, offset, field.depth_at(at.x, at.z)])

const MOUNTED_STRIDE: int = 8
const ROCK_REACH: float = 0.3
const MOUNTED_ALWAYS: Array[String] = ["86", "6021", "12847", "9317"]

func check_mounted_on_map(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var kinds: Dictionary = PropNames.kind_rows()
	var built: int = 0
	var mounted: int = 0
	var nth: int = -1
	var faults: Array[String] = []
	var stood: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		if not catalogue.drawn(id):
			continue
		var asked: bool = false
		for name: String in overlay.room_props(catalogue, id):
			if PropNames.kind_of(name) == "mural":
				continue
			var spec: Dictionary = kinds.get(PropNames.kind_of(name), {})
			if str(spec.get("place", "")) == "wall" or (spec.get("indoor") is Dictionary and str((spec["indoor"] as Dictionary).get("place", "")) == "wall"):
				asked = true
				break
		if not asked:
			continue
		nth += 1
		if nth % MOUNTED_STRIDE != 0 and not id in MOUNTED_ALWAYS:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, catalogue, overlay)
		built += 1
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				if bool(child.get_meta("standing", false)):
					stood[str(child.get_meta("kind", ""))] = int(stood.get(str(child.get_meta("kind", "")), 0)) + 1
					if MapProps.mounted(child as Node3D):
						faults.append("%s (%s): %s stands by itself and is off the floor" % [id, catalogue.room_table.name_of(id), child.get_meta("kind", "")])
			var records: Dictionary = {}
			for record: Dictionary in view.get_node("Props").get_meta("records", []):
				records[int(record["index"])] = record
			for child: Node in view.get_node("Props").get_children():
				var holder := child as Node3D
				var record: Dictionary = records.get(int(child.get_meta("index", -1)), {})
				if holder == null or bool(holder.get_meta("pinned", false)) or str(record.get("place", "")) != "wall" or not MapProps.mounted(holder):
					continue
				var side: int = side_near(Vector3(holder.position.x, 0.0, holder.position.z))
				if (record["position"] as Vector3).dot(view.normals[side]) < Grid.SIZE * 0.5 - 2.5:
					continue
				mounted += 1
				side = side_near(-Vector3.BACK.rotated(Vector3.UP, float(record["yaw"])))
				var rock: CaveRoomField = CaveRoomField.of(view)
				var walled: bool = RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side]))
				if not walled and not (rock != null and rock_behind(rock, holder)):
					faults.append("%s (%s): %s on its %s side, a side built as '%s', its foot %.2f off the floor" % [id, catalogue.room_table.name_of(id),
						child.get_meta("kind", ""), Grid.SIDES[side], view.boundary_styles[side], (holder.get_meta("extent") as AABB).position.y])
			if id == "86":
				var left: Array = view.get_node("Props").get_meta("unplaced", [])
				var drawn: Array = []
				for child: Node in view.get_node("Props").get_children():
					drawn.append(str(child.get_meta("kind", "")))
				var torch: Node3D = null
				for child: Node in view.get_node("Props").get_children():
					if str(child.get_meta("kind", "")) == "torch":
						torch = child as Node3D
				check(not "wall_relief" in drawn and not PropWallArt.MURAL in drawn and left.size() >= 2,
					"The Marble Staircase (86) has no wall to carry its reliefs and draws none: drawn %s, not placed %s" % [str(drawn), str(left)])
				check(torch != null and bool(torch.get_meta("standing", false)) and not MapProps.mounted(torch),
					"and its torch stands by itself, a brazier on the ground (the kind's `standing`): drawn %s" % str(drawn))
		view.free()
	print("mounted on a wall: %d rooms built (every %dth of those with a wall kind), %d props mounted at a wall slot, %d with no wall behind" % [built, MOUNTED_STRIDE, mounted, faults.size()])
	check(built > 0 and mounted > 0, "The sample holds rooms with things mounted on their walls: %d rooms, %d props" % [built, mounted])
	check(faults.is_empty(), "Nothing mounted on a wall hangs where no wall stands: %d, the first %s" % [faults.size(), str(faults.slice(0, 6))])
	print("standing by themselves where no wall stands, in the sample: %s" % JSON.stringify(stood))
	check(int(stood.get("vine", 0)) > 0 and int(stood.get("hanged", 0)) >= 1 and int(stood.get("torch", 0)) >= 1,
		"Ivy, a hanged body and a torch with no wall stand by themselves and are not left out: %s" % JSON.stringify(stood))

const COLUMN_CASES: Dictionary[String, Array] = {
	"walls": ["The walls are lined with ornamental columns.", 4],
	"rows": ["Tall pillars stand at even intervals in two rows through the hall.", 5],
	"flank": ["Two stone pillars frame the archway on the north side.", 2],
	"corners": ["One marble pillar stands in each corner.", 4],
	"ring": ["A circle of tall pillars uphold the roof.", 4],
	"centre": ["In the middle of the room stands a sturdy stone pillar.", 1],
}
const SET_COUNTS: Dictionary[String, int] = {"torch": 4, "lamp": 4, "shelf": 4, "bench": 3, "table": 3, "statue": 2}

func check_arrangements() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var walls: Dictionary = {"west": "stone", "north": "stone", "east": "stone", "south": "stone"}
	var columns: Dictionary[String, String] = {}
	var sets: Dictionary[String, String] = {}
	var next: int = 1
	for arrangement: String in COLUMN_CASES:
		var id: String = str(next)
		add_room(map, id, Vector3i(next * 3, 0, 0), "INDOORS", {"description": COLUMN_CASES[arrangement][0]})
		overlay.set_room_entry(id, {"add": ["column"], "boundaries": walls})
		columns[id] = arrangement
		next += 1
	for kind: String in SET_COUNTS:
		var id: String = str(next)
		add_room(map, id, Vector3i(next * 3, 0, 0), "INDOORS")
		overlay.set_room_entry(id, {"add": [{"prop": kind, "origin": "reading", "evidence": "Room furnishings",
			"n": SET_COUNTS[kind], "where": "along the walls"}], "boundaries": walls})
		sets[id] = kind
		next += 1
	bake_made_up(map, overlay)
	check_columns(map, overlay, columns)
	check_sets(map, overlay, sets)

func check_columns(catalogue: MapCatalogue, overlay: MapOverlay, cases: Dictionary[String, String]) -> void:
	var words: Dictionary[String, Array] = {
		"the walls are lined with ornamental columns, and between each two a scene is carved.": ["walls", true, 0],
		"on either side, carven pillars extend along the length of the room.": ["walls", true, 0],
		"tall pillars stand at even intervals in two rows through the hall.": ["rows", true, 0],
		"two towering stone pillars frame the archway on the north side of the chasm.": ["flank", true, 2],
		"it has one marble pillar in each corner.": ["corners", false, 0],
		"a circle of tall pillars uphold the roof.": ["ring", true, 0],
		"in the middle of the room stands a sturdy stone pillar.": ["centre", false, 0],
		"four stone pillars support the domed ceiling.": ["", true, 4],
		"a carved column stands here.": ["", false, 0],
		"pillars hold up a vault with a sun in the middle.": ["", true, 0],
		"pillars hold up a vault, with a gleaming sun in the middle.": ["", true, 0],
		"a statue stands in each corner, and pillars hold up the roof.": ["", true, 0],
		"tall pillars line the walls and a fountain stands in the middle.": ["walls", true, 0],
		"in the middle, a ring of pillars holds up the roof.": ["ring", true, 0],
		"in the middle of the hall, four pillars rise to the roof.": ["centre", true, 4],
		"pillars with carved heads line the walls.": ["walls", true, 0],
		"the walls are lined with pillars.": ["walls", true, 0],
		"pillars hold up the roof, standing along the walls.": ["walls", true, 0],
		"the middle is a circle of stone, where five pillars burn.": ["ring", true, 5],
	}
	for text: String in words:
		var plan: Dictionary = PropArrangement.read(text)
		check(bool(plan["named"]) and str(plan["kind"]) == str(words[text][0]) and bool(plan["plural"]) == bool(words[text][1]) and int(plan["count"]) == int(words[text][2]),
			"\"%s\" reads as %s: %s" % [text, words[text], plan])
	for text: String in ["tall poplars grow here like green pillars supporting the sky.", "columns of smoke rise to the north.", "a bare room."]:
		check(not bool(PropArrangement.read(text)["named"]), "\"%s\" names no column: %s" % [text, PropArrangement.read(text)])
	var all_walls: Array[bool] = [true, true, true, true]
	var none_open: Array[bool] = [false, false, false, false]
	var normals: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	check(PropArrangement.spots({"kind": "walls", "plural": true, "count": 0}, normals, all_walls, none_open, none_open).size() == 12
		and PropArrangement.spots({"kind": "walls", "plural": true, "count": 0}, normals, all_walls, none_open, none_open, true).size() == 4,
		"against four closed walls twelve stand, four in a small room")
	check(PropArrangement.spots({"kind": "", "plural": true, "count": 4}, normals, all_walls, none_open, none_open).size() == 4
		and PropArrangement.spots({"kind": "", "plural": true, "count": 8}, normals, all_walls, none_open, none_open).size() == 8
		and PropArrangement.spots({"kind": "", "plural": false, "count": 0}, normals, all_walls, none_open, none_open).is_empty(),
		"a stated number is that number, and a singular the words do not place is left to the kind's own one place")
	for id: String in cases:
		var arrangement: String = cases[id]
		var minimum: int = int(COLUMN_CASES[arrangement][1])
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, catalogue, overlay)
		var columns: Array[Node3D] = []
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				if str(child.get_meta("kind", "")) == "column":
					columns.append(child as Node3D)
		var arranged: String = str(columns[0].get_meta("arranged", "?")) if not columns.is_empty() else "none"
		var half: float = Grid.SIZE * 0.5
		var fits: bool = true
		var ceiling: bool = true
		var spots: PackedStringArray = []
		for column: Node3D in columns:
			var at: Vector3 = column.position
			spots.append("(%.1f, %.1f)" % [at.x, at.z])
			var out: float = maxf(absf(at.x), absf(at.z))
			match arrangement:
				"walls": fits = fits and out > half - 2.0
				"rows": fits = fits and (absf(absf(at.x) - PropArrangement.ROW_ACROSS) < 0.2 or absf(absf(at.z) - PropArrangement.ROW_ACROSS) < 0.2)
				"flank": fits = fits and out > half - 2.0
				"corners": fits = fits and absf(at.x) > 5.5 and absf(at.z) > 5.5
				"ring": fits = fits and Vector2(at.x, at.z).length() > 3.5 and Vector2(at.x, at.z).length() < 5.5
				"centre": fits = fits and Vector2(at.x, at.z).length() < 0.5
			if view.sky != BakedRooms.OPEN:
				var top: float = (column.get_meta("extent") as AABB).end.y * column.scale.y + column.position.y
				var over: float = RoomCeilingScript.height_over(view, catalogue, overlay, Vector3(at.x, 0.0, at.z))
				if view.sky == BakedRooms.ROOFED and BakedRooms.flag(catalogue, id, "encloses"):
					ceiling = ceiling and top < over + 0.4
				else:
					ceiling = ceiling and absf(top - over) < 0.4
		check(columns.size() >= minimum and arranged == arrangement and fits,
			"The %s arrangement stands at least %d columns in their places: %d, %s, at %s" % [
				arrangement, minimum, columns.size(), arranged, ", ".join(spots)])
		check(ceiling, "and each reaches the ceiling over it")
		check(not view.has_node("CavePillars"), "and the rules' own four pillars give way to them")
		view.free()

func check_sets(catalogue: MapCatalogue, overlay: MapOverlay, cases: Dictionary[String, String]) -> void:
	var torches: Dictionary = PropNames.kind_row("torch")["arranged"]
	var read: Dictionary = PropArrangement.read("torches line the walls in iron sconces.", str(torches["words"]), str(torches["plural"]))
	check(bool(read["plural"]) and str(read["kind"]) == "walls", "\"torches line the walls\" reads as several along the walls: %s" % read)
	check(not bool(PropArrangement.read("a torch burns here.", str(torches["words"]), str(torches["plural"]))["plural"]), "one torch is one")
	check(PropArrangement.along_side(2, false, false).size() == 2 and PropArrangement.along_side(3, true, false).size() == 2
		and PropArrangement.along_side(1, false, false) == ([0.0] as Array[float]), "two a side, the middle of a side with a way left free, one in the middle of a closed side")
	check(OverlaySchema.valid_prop({"prop": "column", "origin": "reading", "evidence": "x", "n": 6, "where": "along the walls"})
		and not OverlaySchema.valid_prop({"prop": "column", "n": 0}), "an added item may carry a reading's count and place")
	for id: String in cases:
		var kind: String = cases[id]
		var count: int = SET_COUNTS[kind]
		var props: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		check(props.size() == 1 and props[0].get("n") == count and props[0].get("where") == "along the walls",
			"The baked %s set carries its count and placement" % kind)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, catalogue, overlay)
		var pieces: Array[Node3D] = []
		var items: Dictionary = {}
		var at_walls: bool = true
		var held: bool = true
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				if str(child.get_meta("kind", "")) != kind:
					continue
				var piece: Node3D = child as Node3D
				pieces.append(piece)
				items[str(piece.get_meta("item", ""))] = true
				var side: int = side_near(Vector3(piece.position.x, 0.0, piece.position.z))
				var field: CaveRoomField = CaveRoomField.of(view)
				var near: bool = field.depth_at(piece.position.x, piece.position.z) < 2.6 if field != null else maxf(absf(piece.position.x), absf(piece.position.z)) > Grid.SIZE * 0.5 - 2.6
				at_walls = at_walls and near and str(piece.get_meta("arranged", "")) == "walls"
				held = held and (not MapProps.mounted(piece) or RoomSides.walled(view, side, view.open_sides[side], view.doors.has(Grid.SIDES[side])))
		check(pieces.size() == count and at_walls and items.size() == 1,
			"The %s set places its %d pieces along the walls as one item: %d, items %s" % [kind, count, pieces.size(), items.keys()])
		check(held, "and what hangs of them hangs on a standing wall")
		view.free()

const RoomCeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")

const HUNG_MODELS: Array[String] = ["arcane_lantern_hanging_a", "arcane_lantern_hanging_b", "arcane_lantern_hanging_c",
	"arcane_lantern_hanging_d", "arcane_lantern_hanging_e", "arcane_lantern_hanging_f", "arcane_lantern_hanging_g",
	"arcane_lantern_jar_hanging",
	"arcane_chain_hanging_a", "arcane_chain_hanging_b", "arcane_chain_hanging_c", "arcane_chain_long_a", "arcane_chain_long_b",
	"arcane_chain_long_c", "temple_ivy_hanging_a", "temple_ivy_hanging_b", "temple_ivy_hanging_c", "temple_ivy_hanging_d",
	"dungeon_hanging_lantern_chain_a", "dungeon_hanging_lantern_chain_b", "dungeon_hook_chain_a", "dungeon_hook_chain_b"]

func of_dungeon_kit(mesh: Mesh) -> bool:
	for model: String in ["dungeon_hanging_lantern_chain_a", "dungeon_hanging_lantern_chain_b", "dungeon_hook_chain_a", "dungeon_hook_chain_b"]:
		if NatureMeshes.mesh(model) == mesh:
			return true
	return false

func check_hung_placement() -> void:
	var cellar: MapRoomView = app.window.views.get("91")
	check(cellar != null and cellar.has_node("Props") and cellar.sky != BakedRooms.OPEN, "The cellar is built under its roof: built %s, sky %s" % [cellar != null, cellar.sky if cellar != null else "-"])
	if cellar == null or not cellar.has_node("Props"):
		return
	check((cellar.get_node("Props").get_meta("unplaced", []) as Array).is_empty(), "Everything the cellar's words name found a place: " + str(cellar.get_node("Props").get_meta("unplaced", [])))
	var lantern: Node3D = prop_in("91", "lamp")
	check(lantern != null and bool(lantern.get_meta("hung", false)), "The cellar's lamp is a lantern hung at a wall")
	if lantern != null:
		check(check_hung(cellar, lantern, "The cellar's lantern", 2.7, true) == 1, "one model")
		check(lantern.find_children("*Mount*", "MeshInstance3D", true, false).size() == 2, "It hangs from a plate and an arm")
		var fires: Array[Node] = lantern.find_children("Fire", "FireView", true, false)
		check(fires.size() == 1 and (fires[0] as FireView).kind == "candle", "and a candle burns in it")
	var irons: Node3D = prop_in("91", "shackles")
	check(irons != null, "The cellar's manacles hang: %s, placed %s" % [str(app.overlay.room_props(app.catalogue, "91")), str(cellar.get_node("Props").get_meta("records", []))])
	if irons != null:
		check(check_hung(cellar, irons, "The cellar's chains", 1.75) == 2, "A pair of chains")
		check(irons.find_children("*Mount*", "MeshInstance3D", true, false).size() == 2, "each from its plate: %s" % str(irons.find_children("*", "MeshInstance3D", true, false)))
	var ivy: Node3D = prop_in("91", "vine")
	check(ivy != null, "The cellar's ivy hangs")
	if ivy != null:
		check(check_hung(cellar, ivy, "The cellar's ivy", 1.9) == 1, "one clump")
		var extent: AABB = ivy.get_meta("extent", AABB())
		check(extent.size.x <= 1.15 and extent.position.z >= -0.01, "The ivy is no wider than 1.1 and hangs in front of its wall: %s" % str(extent))
	var brazier: Node3D = prop_in("91", "torch")
	check(brazier != null and str(brazier.get_meta("appearance", "")) == "brazier", "The cellar's brazier burns")
	if brazier != null:
		check(brazier.find_children("Fire", "FireView", true, false).size() == 1, "A brazier or a fire basket holds one fire")
		if bool(brazier.get_meta("hung", false)):
			check(check_hung(cellar, brazier, "The cellar's fire basket", 2.8, true) == 1, "one basket")
	var look: Dictionary = PropNames.kind_row("torch")["appearances"]["brazier"]
	for entry: Variant in look["any"]:
		var model: String = PropLooks.model_name(entry)
		var piece: Dictionary = look.duplicate()
		piece["piece"] = model
		var node: MeshInstance3D = MapProps.kit_piece(piece, null)
		check(node != null, "The brazier's model %s is there" % model)
		if node == null:
			continue
		var box: AABB = node.transform * node.mesh.get_aabb()
		if PropSlots.model_hangs(model):
			check(absf(box.end.y - PropSlots.hang_top(2.8)) < 0.01 and absf(box.size.y - 0.85) < 0.01 and box.position.y >= PropSlots.HEAD_HEIGHT,
				"The fire basket %s hangs 0.85 long from 2.8: %s" % [model, str(box)])
			check(node.find_children("Fire", "FireView", true, false).size() == 1, "and burns")
		else:
			check(absf(box.position.y) < 0.01 and not node.has_meta("hung"), "The brazier %s stands on the floor: %s" % [model, str(box)])
		node.free()
	var den: MapRoomView = app.window.views.get("93")
	check(den != null and den.culture == "orcish", "The den is orcs' work")
	if den != null:
		for found: Array in [["lamp", "dungeon_hanging_lantern_chain", 3.0, 1], ["shackles", "dungeon_hook_chain", 2.1, 2]]:
			var holder: Node3D = prop_in("93", str(found[0]))
			check(holder != null and str(holder.get_meta("appearance", "")) == "orcish", "The den's %s is in the orcs' look" % found[0])
			if holder == null:
				continue
			check(check_hung(den, holder, "The den's " + str(found[0]), float(found[2]), found[0] == "lamp") == int(found[3]), "The den hangs %d of them" % found[3])
			for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
				if (child as MeshInstance3D).has_meta("hung"):
					check(of_dungeon_kit((child as MeshInstance3D).mesh), "and it is the dungeon kit's model")
	check(not NatureKit.entry_of("dungeon_hook_chain_a").is_empty() and str(cellar.culture) != "orcish", "The cellar is nobody's den")
	if irons != null:
		for child: Node in irons.find_children("*", "MeshInstance3D", true, false):
			if (child as MeshInstance3D).has_meta("hung"):
				check(not of_dungeon_kit((child as MeshInstance3D).mesh), "The cellar's chains are not the orcs'")
	var crossing: MapRoomView = app.window.views.get("95")
	check(crossing != null and crossing.has_node("Props"), "The crossing is built")
	if crossing != null and crossing.has_node("Props"):
		var hung: int = 0
		for child: Node in crossing.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "lamp":
				hung += check_hung(crossing, child as Node3D, "A lantern of the crossing", 2.7, true)
		check(hung == 2, "Both lanterns of the crossing hang: %d" % hung)
	var post: Node3D = prop_in("4", "lamp")
	check(post != null and not bool(post.get_meta("hung", false)) and (post.get_meta("extent", AABB()) as AABB).position.y < 0.05,
		"The street's lamp stands on the ground as a post")

func check_drawbridge_placement() -> void:
	var holder: Node3D = prop_in("89", "drawbridge")
	check(holder != null, "The road fixture builds its drawbridge: built %s, props %s" % [app.window.views.has("89"),
		str(app.window.views["89"].get_node("Props").get_meta("records", []) if app.window.views.has("89") and app.window.views["89"].has_node("Props") else [])])
	if holder == null:
		return
	var view: MapRoomView = app.window.views["89"]
	check(view.bridge, "The drawbridge room is built as a bridge")
	var inner: float = WayShape.deck_width() / 2 - 0.4
	var highest: float = 0.0
	var tall_inside: Array[String] = []
	var plank_top: float = -INF
	var walk_min_z: float = INF
	var walk_max_z: float = -INF
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		if drawn.mesh == null:
			continue
		var xform: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		var boxes: Array[AABB] = []
		for surface: int in range(drawn.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(drawn.mesh, surface)
			if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				boxes.append(xform * drawn.get_aabb())
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			var count: int = indices.size() if not indices.is_empty() else vertices.size()
			for i: int in range(0, count - 2, 3):
				var p0: Vector3 = xform * vertices[indices[i] if not indices.is_empty() else i]
				var p1: Vector3 = xform * vertices[indices[i + 1] if not indices.is_empty() else i + 1]
				var p2: Vector3 = xform * vertices[indices[i + 2] if not indices.is_empty() else i + 2]
				var lo := Vector3(minf(p0.x, minf(p1.x, p2.x)), minf(p0.y, minf(p1.y, p2.y)), minf(p0.z, minf(p1.z, p2.z)))
				var hi := Vector3(maxf(p0.x, maxf(p1.x, p2.x)), maxf(p0.y, maxf(p1.y, p2.y)), maxf(p0.z, maxf(p1.z, p2.z)))
				boxes.append(AABB(lo, hi - lo))
		for box: AABB in boxes:
			highest = maxf(highest, box.end.y)
			var over_walk: bool = box.position.z < inner and box.end.z > -inner
			if over_walk and box.end.y > 0.05:
				if tall_inside.size() < 8:
					tall_inside.append("%s up to %.2f" % [str(box.position), box.end.y])
			if over_walk and box.end.y <= 0.05:
				plank_top = maxf(plank_top, box.end.y)
				walk_min_z = minf(walk_min_z, box.position.z)
				walk_max_z = maxf(walk_max_z, box.end.z)
	check(tall_inside.is_empty(), "Nothing of the drawbridge stands over its walk: %s" % str(tall_inside))
	check(walk_max_z - walk_min_z > WayShape.deck_width() - 0.1 and absf(plank_top) < 0.06, "The drawbridge is walked at the floor's level: its planks' top at %.3f (span %.2f)" % [plank_top, walk_max_z - walk_min_z])
	check(highest > 4.0 and highest < 4.6, "Its chains run up to pulleys on its piers: %.2f" % highest)

func prop_in(id: String, kind: String) -> Node3D:
	if not app.window.views.has(id) or not app.window.views[id].has_node("Props"):
		return null
	for child: Node in app.window.views[id].get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == kind:
			return child as Node3D
	return null

func afloat_in(id: String) -> Node3D:
	if not app.window.views.has(id) or not app.window.views[id].has_node("Props"):
		return null
	for child: Node in app.window.views[id].get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == "boat_afloat":
			return child as Node3D
	return null

func check_boat_placement() -> void:
	var spec: Dictionary = PropNames.kind_row("boat_afloat")
	var half: float = Grid.SIZE / 2
	var moored: Node3D = afloat_in("70")
	check(moored != null, "The landing lays a boat afloat")
	if moored != null:
		var at: Vector3 = moored.position
		check(at.x > half + 2.0 and at.x < Grid.SIZE, "The landing's boat lies on the river across its east side, not on the landing: %s" % str(at))
		check(absf(at.y) < 0.01, "The landing's boat lies at the river's level: %.3f" % at.y)
		var quarter: float = fposmod(moored.rotation.y, PI)
		check(absf(quarter) < 0.01 or absf(quarter - PI) < 0.01, "It lies along the side it is moored to: yaw %.2f" % moored.rotation.y)
		for circle: Vector3 in PropSlots.footprints(spec, {"position": at, "yaw": moored.rotation.y}):
			check(absf(circle.y) - circle.z >= ActiveArea.WAY_HALF, "It keeps clear of the way across the side at %s" % str(circle))
			var local := Vector3(circle.x - Grid.SIZE, 0.0, circle.y)
			check(RoomArea.plain().keeps_clear(local, circle.z), "It keeps off the river room's active area and ways at %s" % str(local))
			check(absf(local.x) + circle.z <= half and absf(local.z) + circle.z <= half, "It lies inside the river room's cell at %s" % str(local))
		check(moored.has_node("Afloat") and moored.get_node("Afloat").get_script() != null, "The boat rocks on a node of its own")
		check(not app.window.views["70"].get_node("Props").get_meta("unplaced", []).has("boat_afloat"), "The landing's boat is placed")
	var own: Node3D = afloat_in("72")
	check(app.window.views.has("71") and afloat_in("71") == null and prop_in("71", "boat") == null,
		"A canoe left in the saved contents draws no boat")
	check(own != null, "The lake room lays its boat on its own water")
	if own != null:
		var view: MapRoomView = app.window.views["72"]
		check(absf(own.position.y - DrawnGround.in_room(view, own.position)) < 0.01, "The lake's boat lies at the water's level: %.3f" % own.position.y)
		for circle: Vector3 in PropSlots.footprints(spec, {"position": own.position, "yaw": own.rotation.y}):
			var point := Vector3(circle.x, 0.0, circle.y)
			check(RoomArea.of(view).keeps_clear(point, circle.z), "The lake's boat keeps off the active area and its ways at %s" % str(point))
			check(not PropSlots.in_stairwell(view, point, circle.z), "The lake's boat keeps out of the stairwell at %s" % str(point))
			check(point.x - circle.z >= -half and point.x + circle.z <= half - PropSlots.BANK and absf(point.z) + circle.z <= half - PropSlots.BANK,
				"The lake's boat keeps off the banks of its dry sides at %s" % str(point))
		var extent: AABB = own.get_meta("extent", AABB())
		check(extent.size.z > 2.5 and extent.size.z <= float(spec["length"]) + 0.2, "The boat is a rowing boat's length: %s" % str(extent.size))
		check(extent.position.y < 0.0, "The boat sits in the water, not on it: its keel at %.3f" % extent.position.y)
	if app.window.views.has("73"):
		var field: MapRoomView = app.window.views["73"]
		var kinds_there: Array[String] = []
		if field.has_node("Props"):
			for record: Dictionary in field.get_node("Props").get_meta("records", []):
				kinds_there.append(str(record["kind"]))
		check(not "boat_afloat" in kinds_there and not "boat" in kinds_there, "No boat lies on dry land: %s" % str(kinds_there))
	else:
		check(false, "The dry fixture room is built")

class Sheet extends "res://src/shared/map/world_surface.gd":
	var wet: Callable
	var tilt: float = 0.0

	func reach_at(i: int, j: int) -> int:
		var under: bool = wet.call(i, j)
		return 1 if under else 0

	func sheet_height_at(i: int, j: int) -> float:
		return 1.0 + tilt * (i + 2 * j)

	func water_sheet_at(_i: float, _j: float, _reach: int) -> float:
		return 1.0

class Slope extends GroundHeight:
	var slope: float = 0.0

	func at(x: float, z: float, _frame: StringName = MapLayout.WORLD, _storey: int = 0) -> float:
		return 1.0 + slope * minf(x, z) if slope > 0.0 else 0.0

func laid_ashore(kind: String, view: MapRoomView, map: MapCatalogue, item: Dictionary, slot: Dictionary, taken: Array[Vector3] = []) -> Dictionary:
	return PropLand.off_water(view, map, PropNames.kind_row(kind), taken, item, slot, PropLand.DryPlaces.new(view, map))

func log_laid(view: MapRoomView, map: MapCatalogue, item: Dictionary, slot: Dictionary) -> Dictionary:
	return laid_ashore("log", view, map, item, slot)

func check_growth_ashore(view: MapRoomView, map: MapCatalogue, sheet: Sheet) -> void:
	var covered: Dictionary = {"position": Vector3(0.0, 0.0, -6.0), "yaw": 0.0, "side": -1}
	for kind: String in ["tree", "bush", "flowers"]:
		var item: Dictionary = {"prop": kind, "where": "walls"}
		sheet.wet = func(_i: int, j: int) -> bool: return j <= 4
		var grid := FloatingGrid.new(view, map)
		check(grid.wet_at(Vector3(0.0, 0.0, -6.0)) and not PropLand.on_water(view, map, covered), "The drawn water covers what the painted bank calls dry")
		var grown: Dictionary = laid_ashore(kind, view, map, item, covered)
		check(not grown.is_empty() and not grid.wet_at(grown.get("position", Vector3(0.0, 0.0, -6.0)) as Vector3), "A %s grows out of dry ground, not out of the drawn water: %s" % [kind, str(grown)])
		check(laid_ashore(kind, view, map, item, grown) == grown, "A %s on dry ground keeps its place" % kind)
		sheet.wet = func(_i: int, _j: int) -> bool: return true
		check(laid_ashore(kind, view, map, item, covered).is_empty(), "A %s does not grow where water covers the whole room" % kind)

func check_log_ashore() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i.ZERO, "WATER")
	BakedFixture.room_rows(map, {"1": {}})
	var ground := Slope.new()
	var sheet := Sheet.new()
	sheet.water_levels = PackedFloat32Array([0.0, 1.0])
	ground.land.surface = sheet
	ground.land.source = GroundHeight.Source.FINE
	ground.land.per = 8
	map.layout.ground = ground
	map.layout.places.local["1"] = Vector3i.ZERO
	var view := MapRoomView.new()
	view.id = "1"
	view.surfaced = true
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var spec: Dictionary = PropNames.kind_row("log")
	var item: Dictionary = {"prop": "log", "where": "near the eroding slope", "evidence": "fallen trees lodged near the bank"}
	sheet.wet = func(_i: int, j: int) -> bool: return j >= 2 and j <= 5
	var grid := FloatingGrid.new(view, map)
	for named: Array in [["north", Vector3(0.0, 0.0, 1.0)], ["south", Vector3(0.0, 0.0, -1.0)], ["north", Vector3(0.0, 0.0, 6.4)]]:
		var toward: String = named[0]
		item["prop"] = "log@" + toward
		var first: Dictionary = {"position": named[1], "yaw": 0.0, "side": -1}
		var laid: Dictionary = log_laid(view, map, item, first)
		check(PropLand.dry(grid, spec, laid) and PropSlots.on_named_side(laid, toward),
			"A log named %s lies on dry ground on that side from %s: %s" % [toward, str(named[1]), str(laid)])
	sheet.wet = func(_i: int, j: int) -> bool: return j <= 4
	item["prop"] = "log@north"
	var covered: Dictionary = {"position": Vector3(0.0, 0.0, -6.0), "yaw": 0.0, "side": -1}
	grid = FloatingGrid.new(view, map)
	check(not PropLand.on_water(view, map, covered), "The painted bank calls the north edge dry")
	var moved: Dictionary = log_laid(view, map, item, covered)
	check(moved != covered and PropLand.dry(grid, spec, moved), "A log under the drawn water leaves the painted bank for dry ground: %s" % str(moved))
	for said: String in ["on the river's edge", "on the beach", "at the water's edge"]:
		check(PropLand.named_ashore({"prop": "log", "where": said}), "These words lay a log ashore: %s" % said)
	for said: String in ["floating logs on the water", "a large tree wedged along the north bank, dragged into the river", "logs in the stream"]:
		check(log_laid(view, map, {"prop": "log", "where": said}, covered) == covered, "A log in the water stays there: %s" % said)
	sheet.wet = func(_i: int, _j: int) -> bool: return true
	check(log_laid(view, map, item, covered) == covered, "A log in a room with no dry ground keeps its place")
	check_growth_ashore(view, map, sheet)
	sheet.wet = func(i: int, j: int) -> bool: return i < 4 or j < 4
	ground.slope = 0.2
	item["prop"] = "log"
	grid = FloatingGrid.new(view, map)
	check(grid.wet_at(Vector3(-0.5, 0.0, -0.5)), "A quad with one dry corner still draws water over the land below it")
	var shallow: Dictionary = {"position": Vector3(0.2, 0.0, 0.2), "yaw": 0.0, "side": -1}
	var up: Dictionary = log_laid(view, map, item, shallow)
	var at: Vector3 = up["position"]
	check(minf(at.x, at.z) >= 1.2 - 0.001, "A log leaves the shore's drawn water for land above it: %s" % str(at))
	view.free()

func check_drawn_level_on_mesh() -> void:
	var sheet := Sheet.new()
	sheet.loaded = true
	sheet.water_levels = PackedFloat32Array([0.0, 1.0])
	sheet.water_chunks = {Vector2i.ZERO: PackedInt32Array()}
	sheet.tilt = 0.05
	sheet.wet = func(i: int, j: int) -> bool: return i + j <= 6
	sheet.fine = Image.create_empty(16, 16, false, Image.FORMAT_RF)
	sheet.fine.fill(Color(0.5, 0.0, 0.0))
	var reaches := WaterReaches.new()
	reaches.mode = "sheets"
	reaches.configure(sheet, MapCatalogue.new(), Vector3i.ZERO)
	reaches.build_chunk(Vector2i.ZERO)
	var holder: Node3D = reaches.chunks[Vector2i.ZERO]
	var drawn := holder.get_node_or_null("Sheets") as MeshInstance3D
	check(drawn != null, "The shore chunk builds its water")
	if drawn != null:
		var arrays: Array = (drawn.mesh as ArrayMesh).surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var group: PackedInt32Array = WaterSheet.groups(sheet.water_levels.size() - 1, sheet.water_steps)
		var parted: Dictionary = WaterSheet.apart(sheet.water_steps)
		var apart: float = Grid.SIZE / 8.0
		for spot: Vector2 in [Vector2(3.25, 3.75), Vector2(3.75, 3.25), Vector2(3.6, 2.7), Vector2(2.3, 3.8), Vector2(1.5, 1.5)]:
			var from := Vector3(spot.x * apart, 100.0, spot.y * apart)
			var met: float = NAN
			for k: int in range(0, indices.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, vertices[indices[k]], vertices[indices[k + 1]], vertices[indices[k + 2]])
				if hit != null:
					var at: Vector3 = hit
					met = at.y if is_nan(met) else maxf(met, at.y)
			var level: float = WaterQuads.drawn_level(sheet, spot, group, parted)
			check(absf(level - met) < 0.001, "drawn_level() is the built water's height at %s: %.4f, mesh %.4f" % [str(spot), level, met])
	reaches.free()

func check_real_map(map_path: String) -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not loaded.error.is_empty():
		return
	var catalogue: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	check_world_prop_items(catalogue, overlay)
	check_hung_on_map(catalogue, overlay)
	PropsOnChecks.on_map(self, catalogue, overlay)
	PropsFlames.on_map(self, catalogue, overlay)
	PropsRubble.on_map(self, catalogue, overlay)
	check_mounted_on_map(catalogue, overlay)
	check_kit_trees_on_map(catalogue, overlay)

	if "--capture" in OS.get_cmdline_user_args():
		var found: Dictionary[String, String] = {}
		for id: String in catalogue.room_table.ids():
			var name: String = catalogue.room_table.name_of(id).to_lower()
			if name in ["vig's shop", "the fountain square", "an old campsite", "harlond's stable", "the cemetery"] and not found.has(name):
				found[name] = id
		await capture(catalogue, map_path, found)
	CaveWebSeats.finish_all(catalogue)

func check_world_prop_items(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var kinds: Dictionary = PropNames.kind_rows()
	var cap: int = int(PropNames.limits()["max_props"])
	var by_kind: Dictionary[String, int] = {}
	var with_props: int = 0
	var forest_looks: int = 0
	var word_props: int = 0
	for id: String in catalogue.room_table.ids():
		var look: Dictionary = overlay.resolve(catalogue, id)
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		with_props += int(not items.is_empty())
		if catalogue.field(id, "terrain", "") == "FOREST":
			forest_looks += int(int(look.get("variant", -1)) >= 0)
		var from_words: int = 0
		for item: Dictionary in items:
			var name: String = str(item["prop"])
			var kind: String = PropNames.kind_of(name)
			by_kind[kind] = by_kind.get(kind, 0) + 1
			check(kinds.has(kind), "Room %s's baked prop %s has a kind the game can draw" % [id, name])
			if item["origin"] == "words":
				from_words += 1
				check(not str(item.get("evidence", "")).is_empty(), "Room %s's derived %s carries its evidence" % [id, name])
			var side: String = PropNames.side_of(name)
			if kind in PropNames.DOORWAY_KINDS and side in Grid.SIDES:
				var opening: Dictionary = overlay.opening_on(catalogue, id, side)
				check(not opening.is_empty() and PropNames.side_of(str(opening.get("prop", ""))) == side,
					"Room %s's doorway %s answers on the side it names" % [id, name])
		check(from_words <= cap, "Room %s's word-derived props fit within their cap" % id)
		word_props += from_words
	check(with_props > 0, "The shipped room looks supply props")
	print("baked props: %d of %d rooms, %d word-derived props, %d kinds, %d forest looks" % [
		with_props, catalogue.room_table.size(), word_props, by_kind.size(), forest_looks])

func capture(catalogue: MapCatalogue, map_path: String, found: Dictionary[String, String]) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	app.startup_watch.begin_load(map_path, MapOverlay.REGIONS)
	var deadline: int = Time.get_ticks_msec() + 60000
	while app.catalogue == null and Time.get_ticks_msec() < deadline:
		await process_frame
	var extra: Array[String] = ["inn of the seven stars", "warrior barracks", "kitchen", "the armoury", "a small stable",
		"butchery", "small bakery", "the grocery", "fish shop", "tailor's shop", "jeweller", "leatherworkers", "herbalist",
		"locksmith's shop", "fletcher's workshop", "craftsmen's shop", "brewery", "pipeweed storage", "toymakers' workshop",
		"an old quarry", "training grounds", "a modest temple", "small library", "guard barracks", "hunter's guild",
		"battle training cave", "partly collapsed room", "bramble-tangled stumps", "a grassland", "dense reeds",
		"among the ferns", "cave of skulls", "crystal cave", "inside the barn"]
	var trade_kinds: Array[String] = ["butcher_block", "bread_oven", "bread_shelf", "produce", "fish_rack", "cloth_bolts", "dress_form",
		"jewel_case", "hide_frame", "apothecary_shelf", "drying_herbs", "key_rack", "bow_rack", "pottery", "vat", "lumber", "stone_blocks"]
	var seen_kinds: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		var name: String = catalogue.room_table.name_of(id).to_lower()
		if name in extra and not found.has(name):
			found[name] = id
	var console := CaptureConsole.new(app as MapExplorer, self, CaptureDir.path("props-shots").get_base_dir())
	for name: String in found:
		check(bool((await console.run("#goto %s" % found[name]))["ok"]), "The console went to %s" % found[name])
		app.camera_controller.focus_room()
		app.rig.camera.size = 26
		console.events.mark()
		var label: String = name.replace("'", "").replace(" ", "-")
		var shot: Dictionary = await console.run("#shot props-%s" % label)
		check(bool(shot["ok"]), "The console took props-%s: %s" % [label, shot.get("error", "")])
		var records: Array = []
		if app.window.views[found[name]].has_node("Props"):
			records = app.window.views[found[name]].get_node("Props").get_meta("records", [])
		var placed: PackedStringArray = []
		for record: Dictionary in records:
			placed.append(str(record["name"]))
			seen_kinds[str(record["kind"])] = true
		print("captured %s (%s): %s" % [name, found[name], ", ".join(placed)])
	for kind: String in trade_kinds:
		check(seen_kinds.has(kind), "The capture shows a %s" % kind)
	app.queue_free()
	await process_frame
