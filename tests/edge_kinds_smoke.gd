# tier: fast
extends "res://tests/test_support.gd"


const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")
const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, door: String = "", flags: Array = []) -> Dictionary:
	var all: Array = ["EXIT"] + flags
	if not door.is_empty():
		all.append("DOOR")
	return {"flags": all, "outgoing": [target], "door_name": door, "door_flags": [], "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, description: String, exits: Dictionary, load: Array = []) -> void:
	var fields: Dictionary = {"terrain": [terrain], "description": [description]}
	if not load.is_empty():
		fields["loadflag"] = load
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": fields, "exits": exits})

func make_map() -> Array:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	add_room(map, "1", [0, 0, 0], "INDOORS", "A hall.", {"east": exit_to("2", "door"), "north": exit_to("3"), "up": exit_to("5", "hatch"),
		"south": exit_to("999")})
	add_room(map, "2", [1, 0, 0], "INDOORS", "A side room.", {"west": exit_to("1", "door")})
	add_room(map, "3", [0, 1, 0], "INDOORS", "A closet.", {})
	add_room(map, "5", [0, 0, 1], "INDOORS", "An attic.", {"down": exit_to("1", "hatch")})
	add_room(map, "10", [10, 0, 0], "FIELD", "A meadow.", {"east": exit_to("11"), "unknown": exit_to("11")})
	add_room(map, "11", [11, 0, 0], "FIELD", "Another meadow.", {"west": exit_to("10")})
	add_room(map, "20", [20, 0, 0], "ROAD", "A road.", {"east": exit_to("21", "", ["ROAD"])})
	add_room(map, "21", [21, 0, 0], "ROAD", "A road.", {"west": exit_to("20", "", ["ROAD"])})
	add_room(map, "30", [30, 0, 0], "FIELD", "A field.", {"east": exit_to("31", "", ["RANDOM"])})
	add_room(map, "31", [31, 0, 0], "FOREST", "Trees.", {})
	add_room(map, "40", [40, 0, 0], "FIELD", "A bank.", {"east": exit_to("41")})
	add_room(map, "41", [41, 0, 0], "WATER", "A river.", {"west": exit_to("40")})
	add_room(map, "50", [50, 0, 0], "INDOORS", "You plummet towards the distant earth.", {}, ["DEATHTRAP"])
	add_room(map, "60", [60, 0, 0], "CITY", "A cobbled street.", {"east": exit_to("61")})
	add_room(map, "61", [61, 0, 0], "CITY", "A cobbled street.", {"west": exit_to("60")})
	add_room(map, "62", [60, 1, 0], "CITY", "A back lane.", {})
	add_room(map, "70", [70, 0, 0], "MOUNTAINS", "A rocky shelf.", {})
	add_room(map, "71", [71, 0, 0], "MOUNTAINS", "A rocky path.", {"west": exit_to("72")})
	add_room(map, "72", [80, 0, 0], "MOUNTAINS", "A far ledge.", {"east": exit_to("71")})
	add_room(map, "80", [90, 0, 0], "FOREST", "A path in the trees.", {"east": exit_to("81")})
	add_room(map, "81", [91, 0, 0], "FOREST", "A thicket.", {"west": exit_to("82")})
	add_room(map, "82", [91, 3, 0], "FOREST", "A glade.", {"east": exit_to("81")})
	add_room(map, "90", [95, 0, 0], "FOREST", "Trees all round.", {"north": exit_to("90")})
	add_room(map, "92", [97, 0, 0], "FIELD", "A fork.", {"east": {"flags": ["EXIT"], "outgoing": ["93", "94"], "door_name": "", "door_flags": [], "fields": {}}})
	add_room(map, "93", [98, 0, 0], "FIELD", "One way.", {"west": exit_to("92")})
	add_room(map, "94", [98, 1, 0], "FIELD", "The other way.", {"west": exit_to("92")})
	add_room(map, "95", [105, 0, 0], "INDOORS", "A cellar.", {"up": exit_to("98")})
	add_room(map, "96", [106, 0, 0], "INDOORS", "Another cellar.", {"up": exit_to("98")})
	add_room(map, "98", [105, 0, 1], "INDOORS", "A hall above.", {})
	var overlay := RoomLook.adopt(MapOverlay.new())
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

func exit_records(owner: BakedEdges) -> void:
	var bent: EdgeWay = owner.record("80", "east")
	check(bent != null and bent.key == "80:east|" and bent.far == "81" and bent.bent and bent.kind != EdgeWay.VOID and bent.kind != EdgeWay.CLOSED,
		"a bent way is its own record naming its far room, never void or closed: %s" % (bent.to_dict() if bent != null else {}))
	var across: EdgeWay = owner.record("81", "west")
	check(across != null and across.far_of("81") == "82", "the far room's face keeps its own way (no first-kept wins): %s" % (across.key if across != null else "none"))
	var loop: EdgeWay = owner.record("90", "north")
	check(loop != null and loop.far == "90" and not loop.bent and loop.kind == EdgeWay.OPEN, "a way back into its own room is a loop, open: %s" % (loop.to_dict() if loop != null else {}))
	var fork: EdgeWay = owner.record("92", "east")
	check(fork != null and fork.far_of("92") == "93", "a way to two rooms leads to the first: %s" % (fork.to_dict() if fork != null else {}))
	var back: EdgeWay = owner.record("94", "west")
	check(back != null and back.far_of("94") == "92" and back.key != fork.key, "a way back into a fork from its second room is its own record: %s" % (back.key if back != null else "none"))
	for low: String in ["95", "96"]:
		var up: EdgeWay = owner.record(low, "up")
		check(up != null and up.far_of(low) == "98", "two ways up into one room: %s up is flagged on its own record naming 98 (%s)" % [low, up.key if up != null else "none"])
	var nowhere: EdgeWay = owner.record("1", "south")
	check(nowhere != null and nowhere.kind == EdgeWay.VOID and nowhere.b.is_empty(), "a way to no room of the map is the one void")

func run() -> void:
	run_closures()
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check_eq(BakedFixture.ways(map, overlay), "", "the made map's edges are baked by the edge step")
	var owner: BakedEdges = BakedEdges.of(map)
	exit_records(owner)
	_kind_of(owner, "1", "east", EdgeWay.OPENING, "a door")
	_kind_of(owner, "1", "up", EdgeWay.VERTICAL, "a hatch up")
	_kind_of(owner, "1", "south", EdgeWay.VOID, "a way to nowhere")
	_kind_of(owner, "1", "north", EdgeWay.OPEN, "a plain way")
	_kind_of(owner, "3", "east", EdgeWay.CLOSED, "no way")
	_kind_of(owner, "2", "north", EdgeWay.CLOSED, "no way")
	_kind_of(owner, "20", "east", EdgeWay.OPEN, "a road")
	_kind_of(owner, "30", "east", EdgeWay.OPEN, "a RANDOM way")
	check(owner.record("20", "east").through and owner.record("30", "east").through, "R2: a road and a RANDOM way are through-ways")
	check(not owner.record("1", "east").through, "a hall's door is no through-way")

	var touched: EdgeWay = owner.record("70", "east")
	check(touched != null and touched.kind == EdgeWay.CLOSED and touched.b.is_empty() and touched.beside == "71",
		"route A: a closed side a drawn room touches, whose own face is another record's, knows who touches it (never nothing across)")
	check_eq(owner.record("3", "east").beside, "", "route A: a side nobody is drawn against touches nobody")
	check(owner.record("10", "unknown") == null, "an unknown-direction exit is drawn on no record")

	outdoors_faces()
	roofless_buildings()
	kit_doorways()
	doorway_owner()
	baked_kit_facts()
	elven_arch_owner()
	town_sides(owner, map, overlay)
	end_test(1 if failed else 0)

func town_sides(owner: BakedEdges, map: MapCatalogue, overlay: MapOverlay) -> void:
	for face: Array in [["60", "north"], ["60", "south"], ["61", "east"], ["62", "west"]]:
		var held: EdgeWay = owner.record(str(face[0]), str(face[1]))
		check(held != null and held.kind == EdgeWay.CLOSED and str(held.closure_of(str(face[0])).get("kind", "")) == "stone",
			"FIX.530: a street's side with no way out is the town's wall: %s %s" % face)
		var facts: Dictionary = KitFace.of(map, overlay, str(face[0]), Grid.SIDES.find(str(face[1])))
		check(bool(facts.get("built", false)) and not facts.has("low"), "FIX.530: that wall is room-high, a building's: %s %s" % face)
	check_eq(str(owner.record("60", "east").closure_of("60").get("kind", "")), "none", "FIX.530: a way between two streets stays open floor")
	check_eq(str(owner.record("10", "north").closure_of("10").get("kind", "")), "none", "E1 stands in the open country: a meadow's side is the land's")
func _kind_of(owner: BakedEdges, id: String, direction: String, expected: String, why: String) -> void:
	var held: EdgeWay = owner.record(id, direction)
	check(held != null and held.kind == expected, "%s %s (%s): %s" % [id, direction, why, held.kind if held != null else "no record"])

func named_room(map: MapCatalogue, id: String, name: String, cell: Array, terrain: String, sundeath: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": name, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": [terrain], "description": ["Bare walls and the sky above."], "sundeath": [sundeath]}, "exits": exits})

func roofless_buildings() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	named_room(map, "1", "Ruined Hut", [0, 0, 0], "INDOORS", "SUNDEATH", {"east": exit_to("2")})
	named_room(map, "2", "A Muddy Field", [1, 0, 0], "FIELD", "SUNDEATH", {"west": exit_to("1")})
	named_room(map, "3", "Top of the Tower", [10, 0, 0], "INDOORS", "SUNDEATH", {})
	named_room(map, "4", "A Small Closet", [20, 0, 0], "INDOORS", "NO_SUNDEATH", {})
	add_room(map, "80", [90, 0, 0], "FOREST", "A path in the trees.", {"east": exit_to("81")})
	add_room(map, "81", [91, 0, 0], "FOREST", "A thicket.", {"west": exit_to("82")})
	add_room(map, "82", [91, 3, 0], "FOREST", "A glade.", {"east": exit_to("81")})
	add_room(map, "90", [95, 0, 0], "FOREST", "Trees all round.", {"north": exit_to("90")})
	add_room(map, "92", [97, 0, 0], "FIELD", "A fork.", {"east": {"flags": ["EXIT"], "outgoing": ["93", "94"], "door_name": "", "door_flags": [], "fields": {}}})
	add_room(map, "93", [98, 0, 0], "FIELD", "One way.", {"west": exit_to("92")})
	add_room(map, "94", [98, 1, 0], "FIELD", "The other way.", {"west": exit_to("92")})
	add_room(map, "95", [105, 0, 0], "INDOORS", "A cellar.", {"up": exit_to("98")})
	add_room(map, "96", [106, 0, 0], "INDOORS", "Another cellar.", {"up": exit_to("98")})
	add_room(map, "98", [105, 0, 1], "INDOORS", "A hall above.", {})
	var overlay := RoomLook.adopt(MapOverlay.new())
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	check(not MapPresentation.is_indoor(map, overlay, "1"), "FIX.616: the sun-flagged hut stays under the open sky (no roof)")
	check(Settlements.roofless_building(map, overlay, "1"), "FIX.616: a sun-flagged INDOORS room named a hut is a building under the sky")
	check(not Settlements.roofless_building(map, overlay, "3"), "FIX.616: a tower's top is an open place, no roofless building")
	check(not Settlements.roofless_building(map, overlay, "4") and not Settlements.roofless_building(map, overlay, "2"),
		"FIX.616: a roofed closet and a field are no roofless building")
	check(not KitFace.outdoors(map, overlay, "1") and KitFace.outdoors(map, overlay, "3"), "FIX.616: the hut's faces are a building's, the top's outdoors")
	for side: int in [0, 1, 3]:
		check_eq(str(MapPresentation.boundary(map, overlay, "1", side).get("kind", "")), "stone", "FIX.616: the hut's side %d with no exit is closed by its wall" % side)
		var face: Dictionary = KitFace.of(map, overlay, "1", side)
		check_eq(str(face.get("cause", "")), "building", "FIX.616: the hut's side %d is its kit's room-high wall, not the field's low one" % side)
	check_eq(str(MapPresentation.boundary(map, overlay, "3", 1).get("kind", "")), "none", "FIX.616: the tower's top keeps its open side")

func outdoors_faces() -> void:
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check(KitFace.outdoors(map, overlay, "50"), "B4: a deathtrap's fall under the open sky is outdoors")
	check(not KitFace.outdoors(map, overlay, "3") and not KitFace.outdoors(map, overlay, "10"), "B4: a roofed closet and a meadow are not")
	check_eq(BakedFixture.ways(map, overlay), "", "B4: the made map's edges are baked")
	var baked: BakedEdges = BakedEdges.of(map)
	var records: Dictionary = {}
	for id: String in map.room_table.ids():
		for side: int in range(4):
			var held: EdgeWay = baked.record_at(id, side)
			if held != null:
				records[held.key] = held.to_dict().merged(held.kit_facts, true)
	var marked: int = 0
	var wrong: PackedStringArray = []
	for record: Dictionary in records.values():
		var walled: bool = str(record.get("kind", "")) in KitFace.WALLED_KINDS
		for face: String in ["a", "b"]:
			var id: String = str(record.get(face, ""))
			if record.has("outdoors_" + face) != (walled and KitFace.outdoors(map, overlay, id)):
				wrong.append("%s %s" % [record["key"], face])
			marked += 1 if record.has("outdoors_" + face) else 0
		var ids: Array = [str(record.get("a", "")), str(record.get("b", ""))]
		var eased: bool = map.room_table.has(ids[0]) and map.room_table.has(ids[1]) and ElevationRead.eased_between(map.layout, ids[0], ids[1])
		var closed: bool = str(record.get("kind", "")) in [EdgeWay.CLOSED, EdgeWay.VOID]
		if record.has("eased") != (eased and walled and not closed):
			wrong.append("%s eased" % record["key"])
	check(wrong.is_empty(), "B4: outdoors_a/outdoors_b mark exactly the outdoors faces; eased only where the ground eases: %s" % ", ".join(wrong))
	check(marked >= 4, "B4: the fall's four closed sides are marked (%d)" % marked)


func kit_doorways() -> void:
	var rock_kits: Array[String] = [""]
	for kit: String in WallKits.kits():
		if WallKits.base(kit) == "natural":
			rock_kits.append(kit)
	var tried: int = 0
	for kit: String in WallKits.kits():
		if not WallKits.has_piece(kit, "gate"):
			continue
		var family: String = WallKits.base(kit)
		for other: String in rock_kits:
			for cause: String in ["cave", "building"]:
				var own: Dictionary = {"cause": cause, "family": family, "kit": kit, "look": "", "roofed": true}
				var rock: Dictionary = {"cause": "cave", "family": "natural", "kit": other, "look": "", "roofed": true}
				for faces: Array in [[own, rock], [rock, own]]:
					for way: Dictionary in [{"kind": EdgeWay.OPENING, "door": {"family": "", "flags": []}}, {"kind": EdgeWay.OPEN},
							{"kind": EdgeWay.OPEN, "narrows": true}]:
						var record: Dictionary = way.duplicate()
						record["kit_a"] = faces[0]
						record["kit_b"] = faces[1]
						record["side_kit"] = WallKits.side_kit(kit, true, other, true)
						var got: Dictionary = KitFace.doorway(record)
						tried += 1
						check(not str(got.get("file", "")).begins_with("dungeonkit/") and not str(got.get("arch", "")).begins_with("dungeonkit/"),
							"T2: %s with %s across (%s, %s) never stands the dungeon kit's doorway: %s" % [kit, other, cause, way, got])
						if family == "worked" and str(got.get("family", "")) == family and way.has("door") and str(got.get("piece", "")) == "gate":
							var gate: String = str(TypedRead.dict(WallKits.row(str(got["kit"])), "files").get("gate", ""))
							check(str(got["file"]).begins_with(WallKits.FOLDER) or (not gate.is_empty() and str(got["file"]) == WallKits.kit_file(gate)),
								"T2: %s's door stands its own doorway: %s" % [kit, got])
	check(tried > 50, "T2: the kits' doorways were asked (%d)" % tried)
	var bare: Dictionary = {"cause": "building", "family": "worked", "kit": "", "look": "", "roofed": true}
	var door: Dictionary = {"family": "", "flags": []}
	var none: Dictionary = KitFace.doorway({"kind": EdgeWay.OPENING, "door": door, "kit_a": bare, "kit_b": bare, "side_kit": ""})
	check(not str(none.get("file", "")).begins_with("dungeonkit/"), "T2: a worked face with no kit, no look and no stated dungeon: no dungeon gate (%s)" % none)
	var stated: Dictionary = bare.duplicate()
	stated["walls"] = "dungeon"
	var dungeon: Dictionary = KitFace.doorway({"kind": EdgeWay.OPENING, "door": door, "kit_a": stated, "kit_b": bare, "side_kit": ""})
	check_eq(str(dungeon.get("file", "")), "dungeonkit/gate", "T2: a place stating dungeon stands the dungeon kit's doorway")
	var timber: Dictionary = bare.duplicate()
	timber["look"] = "timber"
	var looked: Dictionary = KitFace.doorway({"kind": EdgeWay.OPENING, "door": door, "kit_a": timber, "kit_b": bare, "side_kit": ""})
	check_eq(str(looked.get("file", "")), "look/timber/gate", "T2: a face with a look stands its look's doorway")
	var orcs: Dictionary = {"cause": "cave", "family": "natural", "kit": "orcish", "look": "", "roofed": true}
	var mouth: Dictionary = KitFace.doorway({"kind": EdgeWay.OPEN, "narrows": true, "kit_a": orcs, "kit_b": orcs, "side_kit": "orcish"})
	check_eq(str(mouth.get("file", "")), "wallkits/orcish/gate", "D3b: a rock's mouth in a kit with its own doorway is that doorway")
	var cave: Dictionary = orcs.duplicate()
	cave["kit"] = "cut_rock"
	mouth = KitFace.doorway({"kind": EdgeWay.OPEN, "narrows": true, "kit_a": cave, "kit_b": cave, "side_kit": "cut_rock"})
	check_eq(str(mouth.get("file", "")), "cavekit/gate-rock", "a rock kit with no doorway keeps the cave kit's mouth")
	var rock_mouth: Dictionary = KitFace.doorway({"kind": EdgeWay.OPEN, "narrows": true, "kit_a": cave, "kit_b": cave, "side_kit": "cut_rock"})
	check_eq(CaveKit.way_source(rock_mouth), {"piece": "gate_rock", "family": "natural", "kit": ""}, "w7a: a cave mouth's piece is the cave kit's")
	var orc_mouth: Dictionary = KitFace.doorway({"kind": EdgeWay.OPEN, "narrows": true, "kit_a": orcs, "kit_b": orcs, "side_kit": "orcish"})
	check_eq(CaveKit.way_source(orc_mouth), {"piece": "gate", "family": "natural", "kit": "orcish", "file": "wallkits/orcish/gate"}, "w7a: an orcs' mouth is their own doorway")
	var ruin: Dictionary = {"cause": "building", "family": "worked", "kit": "dwarven_ruined", "look": "", "roofed": true}
	var ruin_files: Dictionary = {}
	for n: int in range(40):
		var ruined: Dictionary = KitFace.doorway({"key": "%d:east|%d:west" % [n, n + 1], "kind": EdgeWay.OPENING, "door": door, "kit_a": ruin,
			"kit_b": ruin, "side_kit": "dwarven_ruined"})
		ruin_files[str(ruined.get("file", ""))] = true
		check_eq(ruined.get("opening"), DoorwayOpenings.of(str(ruined.get("file", ""))), "F4: the opening is of the variant that stands (%d)" % n)
	check(ruin_files.size() == WallKits.variants_of("dwarven_ruined", "gate").size(),
		"F4: a ruined hall's doorways are whole or cracked, each by its edge: %s" % [ruin_files.keys()])
	check_eq(CaveKit.way_source(KitFace.doorway({"kind": EdgeWay.OPENING, "door": door, "kit_a": bare, "kit_b": bare, "side_kit": ""})), {},
		"w7a: a worked face with no kit, no look and no stated dungeon: the room builds a bare gap, no pack's arch")
	check_eq(CaveKit.way_source(looked), {"piece": "gate", "family": "worked", "kit": ""}, "w7a: a look's doorway is the family's arch, dressed in the look")
	var climb: Dictionary = KitFace.climb_doorway({"kind": EdgeWay.CLOSED, "kit_a": orcs, "kit_b": orcs, "side_kit": "orcish",
		"doorway_prop": {"kind": "archway"}})
	check_eq(CaveKit.way_source(climb), {"piece": "gate", "family": "natural", "kit": "orcish", "file": "wallkits/orcish/gate"}, "r8a: a way climbing an orcs' wall: their doorway")
	check_eq(CaveKit.way_source(KitFace.climb_doorway({"kind": EdgeWay.CLOSED, "kit_a": cave, "kit_b": cave, "side_kit": "cut_rock"})),
		{"piece": "gate_rock", "family": "natural", "kit": ""}, "r8a: a way climbing a rock kit's wall with no doorway: the cave kit's mouth")
	check_eq(KitFace.climb_doorway({"kind": EdgeWay.CLOSED}), {}, "r8a: a side with no kit facts has no climbing doorway")
	check(KitFace.void_way({"kind": EdgeWay.VOID, "a": "1", "b": "", "exit_a": true}), "w7a: a void face with an exit is a way")
	check(not KitFace.void_way({"kind": EdgeWay.VOID, "a": "1", "b": "", "exit_a": false}), "w7a: a void face with no exit is no way")
	for kit: String in WallKits.kits():
		if WallKits.has_piece(kit, "gate") and WallKits.base(kit) == "worked":
			var face: Dictionary = {"cause": "building", "family": "worked", "kit": kit, "look": "", "roofed": true}
			var void_door: Dictionary = KitFace.doorway({"kind": EdgeWay.OPENING, "kit_a": face, "side_kit": kit})
			check_eq(str(void_door.get("piece", "")), "gate", "w7a: a doorless way through %s's wall is its arch (a void way's too)" % kit)
			break


func doorway_owner() -> void:
	var dwarven: Dictionary = {"cause": "building", "family": "worked", "kit": "dwarven", "look": "", "roofed": true}
	var elven: Dictionary = {"cause": "building", "family": "worked", "kit": "elven", "look": "", "roofed": true}
	var bare: Dictionary = {"cause": "building", "family": "worked", "kit": "", "look": "", "roofed": true}
	var orcs: Dictionary = {"cause": "cave", "family": "natural", "kit": "orcish", "look": "", "roofed": true}
	var prop: Dictionary = {"kind": "archway", "dropped": false}
	for kind: String in [EdgeWay.OPEN, EdgeWay.OPENING, EdgeWay.DRAWN]:
		var road: Dictionary = KitFace.doorway({"kind": kind, "kit_a": dwarven, "kit_b": dwarven, "side_kit": "dwarven"})
		check_eq([road.get("piece"), road.get("file")], ["gate", WallKits.path_of("dwarven", "gate").trim_prefix("res://assets/").trim_suffix(".glb")], "r8a: a road (%s) through a dwarven wall is its arch" % kind)
		for faces: Array in [[dwarven, "dwarven", "gate"], [elven, "elven", "gate_open"], [orcs, "orcish", "gate"]]:
			var propped: Dictionary = KitFace.doorway({"kind": kind, "kit_a": faces[0], "kit_b": faces[0], "side_kit": faces[1], "doorway_prop": prop})
			check_eq(str(propped.get("piece", "?")), str(faces[2]), "archway prop in a %s way through %s's wall takes the kit's arch" % [kind, faces[1]])
			var bars: Dictionary = KitFace.doorway({"kind": kind, "kit_a": faces[0], "kit_b": faces[0], "side_kit": faces[1], "doorway_prop": {"kind": "portcullis", "dropped": false}})
			check_eq(str(bars.get("piece", "?")), "", "a portcullis in a %s way through %s's wall leaves the gap for RoomArches" % [kind, faces[1]])
		var mouthed: Dictionary = KitFace.doorway({"kind": kind, "narrows": true, "kit_a": orcs, "kit_b": orcs, "side_kit": "orcish", "doorway_prop": prop})
		check_eq(str(mouthed.get("piece", "?")), "gate_rock", "an archway prop in a mouth (%s) still stands its mouth piece" % kind)
		var dropped: Dictionary = KitFace.doorway({"kind": kind, "kit_a": dwarven, "kit_b": dwarven, "side_kit": "dwarven",
			"doorway_prop": {"kind": "archway", "dropped": true}})
		check_eq(str(dropped.get("piece", "")), "gate", "r8a: a dropped prop leaves the kit's arch (%s)" % kind)
	var stone: Dictionary = KitFace.doorway({"kind": EdgeWay.OPEN, "kit_a": bare, "kit_b": bare, "side_kit": "", "closure_a": {"kind": "stone"}})
	check_eq(str(stone.get("piece", "?")), "", "r8a: an open way through stone with no arch given keeps the gap, never a pack's")
	var stated: Dictionary = bare.duplicate()
	stated["walls"] = "dungeon"
	var walled: Dictionary = KitFace.doorway({"kind": EdgeWay.OPEN, "kit_a": stated, "kit_b": bare, "side_kit": "", "closure_a": {"kind": "stone"}})
	check_eq([walled.get("piece"), walled.get("file")], ["gate", "dungeonkit/gate"], "r8a: an open way through stone is the side's arch")
	for kit: String in WallKits.kits():
		if WallKits.has_piece(kit, "gate_open") and not WallKits.hangs_leaf(kit) and WallKits.base(kit) == "worked":
			var face: Dictionary = {"cause": "building", "family": "worked", "kit": kit, "look": "", "roofed": true}
			var built: Dictionary = KitFace.doorway({"kind": EdgeWay.OPENING, "door": {"family": "", "flags": []}, "kit_a": face, "kit_b": face, "side_kit": kit})
			check(str(built.get("piece", "")) == "client" and not str(built.get("file", "")).is_empty() and not CaveKit.way_source(built).is_empty(),
				"r8a: a doorway %s's room builds itself still names its file: %s" % [kit, built])
			break
	check_eq(KitFace.face_pack(orcs), str(WallKits.packs()["natural"]), "r8a: a rock kit's face falls to the cave kit")
	check_eq(KitFace.face_pack({"family": "natural", "kit": ""}), str(WallKits.packs()["natural"]), "r8a: natural rock falls to the cave kit")
	check_eq(KitFace.face_pack(stated), str(WallKits.packs()["worked"]), "r8a: a face whose place states dungeon falls to the dungeon kit")
	check_eq(KitFace.face_pack(dwarven), "", "r8a: a worked kit's face falls to no pack")
	check_eq(KitFace.face_pack(bare), "", "r8a: a worked face with no kit falls to no pack")

func baked_kit_facts() -> void:
	var parsed: EdgeWay = EdgeWay.from_dict({"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "kind": EdgeWay.OPENING,
		"doorway": {"piece": "gate", "file": "wallkits/dwarven/gate"}, "side_kit": "dwarven", "kit_a": {"kit": "dwarven", "pack": ""}})
	check(parsed.annotated and parsed.kit_facts.get("doorway", {}).get("file", "") == "wallkits/dwarven/gate" and parsed.kit_facts.has("kit_a"),
		"r8a: a baked edge keeps its doorway and kit facts: %s" % parsed.kit_facts)


func elven_arch_owner() -> void:
	var elven: Dictionary = {"cause": "building", "family": "worked", "kit": "elven", "look": "", "roofed": true}
	var street: Dictionary = {"kit": "elven", "family": "worked", "door": false, "mouth": false, "climbs": false, "wide": false, "city": true,
		"exit_here": true, "rooms": [{"wet": false, "text": "A quiet street of white stone.", "side": "east"}]}
	var cases: Dictionary = {
		"in a city": [street, true],
		"over water": [street.merged({"rooms": [{"wet": true, "text": "A quay.", "side": "east"}]}, true), false],
		"words say open": [street.merged({"rooms": [{"wet": false, "text": "The terrace is open to the sea to the east.", "side": "east"}]}, true), false],
		"a wide street": [street.merged({"wide": true}, true), false],
		"outside a city, no exit": [street.merged({"city": false, "exit_here": false}, true), false],
		"outside a city, an exit's": [street.merged({"city": false, "exit_here": true}, true), true],
	}
	for said: String in cases:
		var arch: Dictionary = DoorLook.elven_open(cases[said][0])
		check_eq(not arch.is_empty(), cases[said][1], "r8b: the user's rule (%s): %s" % [said, arch])
		for kind: String in [EdgeWay.OPEN, EdgeWay.OPENING]:
			var got: Dictionary = KitFace.doorway({"kind": kind, "kit_a": elven, "kit_b": elven, "side_kit": "elven", "arch": arch})
			if cases[said][1]:
				check(str(got.get("piece", "")) == "gate_open" and not str(got.get("file", "")).is_empty(),
					"r8b: %s (%s): the elven archway stands: %s" % [said, kind, got])
			else:
				check_eq([str(got.get("piece", "?")), str(got.get("file", "?"))], ["", ""], "r8b: %s (%s): no arch stands" % [said, kind])
	var hewn: Dictionary = elven.merged({"hewn": true}, true)
	for way: Dictionary in [{"kind": EdgeWay.OPENING, "door": {"family": "", "flags": []}}, {"kind": EdgeWay.OPEN, "arch": DoorLook.elven_open(street)}]:
		var wide: Dictionary = KitFace.doorway(way.merged({"kit_a": hewn, "kit_b": hewn, "side_kit": "elven"}))
		check_eq([wide.get("of"), wide.get("file")], ["gate_hewn", "house_parts/elven/gate-wide"], "FEAT.730: an elven hall in rock keeps a wide arch: %s" % [wide])

func run_closures() -> void:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var hidden: Dictionary = exit_to("201", "stone")
	hidden["door_flags"] = ["HIDDEN"]
	var back: Dictionary = exit_to("200", "stone")
	back["door_flags"] = ["HIDDEN"]
	add_room(map, "200", [0, 0, 0], "INDOORS", "A vault.", {"east": hidden, "north": exit_to("202")})
	add_room(map, "201", [1, 0, 0], "INDOORS", "A passage.", {"west": back})
	add_room(map, "202", [0, 1, 0], "FIELD", "A yard.", {"south": exit_to("200")})
	var overlay := RoomLook.adopt(MapOverlay.new())
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	check_eq(BakedFixture.ways(map, overlay), "", "closures: the made map's edges are baked by the edge step")
	for id: String in map.room_table.ids():
		for side: int in range(4):
			for run: Dictionary in RoomFacts.side_runs_of(map.layout, id, side, map.layout.beside(id, side)):
				for own_way: bool in [true, false]:
					check_eq(KnownExits.run_closure_on(map, id, side, run["rooms"], own_way).get("kind"),
						MapPresentation.boundary(map, overlay, id, side, run["rooms"], own_way, map.layout).get("kind"),
						"closures: %s %s %s (own way %s) is the bake's" % [id, Grid.SIDES[side], run["rooms"], own_way])
	var found: Dictionary = KnownExits.run_closure_on(map, "200", 2, ["201"], true)
	check(bool(found.get("door", false)), "closures: a secret door with Discovery off is a door: %s" % found)
	DiscoveryPolicy.of(map).enabled = true
	for room: String in map.room_table.ids():
		DiscoveryPolicy.of(map).visited[room] = true
	var unfound: Dictionary = KnownExits.run_closure_on(map, "200", 2, ["201"], true)
	check(not bool(unfound.get("door", false)) and not bool(unfound.get("opening", false)),
		"closures: a secret door not found is no door nor opening: %s" % unfound)
	var said: Dictionary = BakedEdges.OPEN_SIDE.merged(MapPresentation.boundary(map, overlay, "200", 2, ["201"], true, map.layout), true)
	for fact: String in BakedEdges.OPEN_SIDE:
		check_eq(unfound.get(fact), said.get(fact), "closures: the unfound closure's %s is what boundary() says with the secret hidden" % fact)
	DiscoveryPolicy.of(map).secrets["200"] = {"east": true}
	DiscoveryPolicy.of(map).secrets["201"] = {"west": true}
	DiscoveryPolicy.of(map).map_revision += 1
	check(bool(KnownExits.run_closure_on(map, "200", 2, ["201"], true).get("door", false)), "closures: found, the secret door is the bake's door again")
