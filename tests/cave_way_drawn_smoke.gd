# tier: fast
extends "res://tests/closed_bays_smoke.gd"

const CAVE_ROCK: String = "6b5a48"

class CaveSides extends RoofedSides:
	func _init(taken: int) -> void:
		super()
		kit_edges = PackedByteArray([1, 1])
		_taken = PackedByteArray([taken, 0])

func cave_town(inside: String, street: String, built: Dictionary = {}, taken: int = SidePieces.TAKEN_ROCK_WALL) -> MapCatalogue:
	var map := elven_town(inside, street)
	var sides := CaveSides.new(taken)
	sides.kit_meshes = facts()
	BakedEdges.of(map).bake_pieces = sides
	var shells := TileStore.new()
	shells.owned["lane"] = true
	shells.rock_of["lane"] = CAVE_ROCK
	map.set_meta(&"cave_shells", shells)
	if not built.is_empty():
		BakedFixture.room_rows(map, {"home": built, "lane": {"sky": BakedRooms.OPEN}, "yard": {"sky": BakedRooms.OPEN}})
	return map

func drawn_gate(map: MapCatalogue) -> bool:
	return names_drawn(map).any(func(named: String) -> bool: return named.contains("gate"))

func drawn_wall(map: MapCatalogue) -> bool:
	return names_drawn(map).any(func(named: String) -> bool: return named.contains("wall"))

func says(map: MapCatalogue, whole: bool, said: String) -> void:
	check_eq(drawn_gate(map), not whole, said + ": the drawn side %s" % ("has no frame or doorway piece" if whole else "has its doorway"))
	check(drawn_wall(map), said + ": walls are drawn")
	check_eq(halved(map), not whole, said + ": the wall %s" % ("is whole" if whole else "has its doorway"))
	for f: String in ["a", "b"]:
		var way := hung(map, f)
		check_eq(way.shown == WayObject.WALLED, whole, "%s, face %s: %s" % [said, f, way.shown])
		check(not whole or bare(way), "%s, face %s: no frame, leaf, cover or label" % [said, f])
		check_eq(way.is_found(), not whole, "%s, face %s: the way %s found" % [said, f, "is" if not whole else "is not"])
		way.get_parent().free()

func unseen_sighted_found() -> void:
	var map := cave_town("covered", "")
	var policy := DiscoveryPolicy.of(map)
	check(HouseDoor.rock_wall_on(map, "home", Grid.SIDES.find("north")), "the side between a built room and a cave room is a rock wall")
	policy.configure(map, {}, false)
	says(map, false, "a hidden way into a cave, Discovery off")
	policy.configure(map, {}, true)
	says(map, true, "a hidden way into a cave, nothing visited")
	policy.visit("home")
	says(map, true, "a hidden way into a cave, only the secret side's room visited")
	policy.visit("yard")
	says(map, true, "a hidden way into a cave, a room that tells nothing of it visited")
	policy.visit("lane")
	says(map, false, "a hidden way into a cave, the room that names it visited")
	policy.configure(map, {}, true)
	policy.learn("home", "north")
	says(map, false, "a hidden way into a cave, found")

func built_room_in_water() -> void:
	var map := cave_town("covered", "", {"sky": BakedRooms.ROOFED, "watery": true}, SidePieces.TAKEN_SHELL)
	DiscoveryPolicy.of(map).configure(map, {}, true)
	check(not HouseDoor.rock_wall_on(map, "home", Grid.SIDES.find("north")), "a watery room's side beside a cave is no hewn wall")
	check(halved(map), "its side keeps what the shell leaves")

func open_sky_way() -> void:
	var map := cave_town("covered", "", {"sky": BakedRooms.OPEN}, SidePieces.TAKEN_SHELL)
	DiscoveryPolicy.of(map).configure(map, {}, true)
	check(not HouseDoor.rock_wall_on(map, "home", Grid.SIDES.find("north")), "a way into a room under the open sky stays the shell's mouth")

func rock_worn() -> void:
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var cut: Dictionary = {"path": WallKits.path_of("cut_rock", "wall")}
	check(not TypedRead.text(cut, "path").is_empty(), "the cut rock kit has a wall")
	var worn: Array = SideKitDraw.cave_look(own, CAVE_ROCK, cut)
	check_eq(worn[0], CAVE_ROCK, "a wall of a stone kit beside a cave wears the cave's rock")
	check_eq(worn[3], [1.0, 1.0, 1.0], "and keeps no tone of its own")
	check_eq(SideKitDraw.cave_look(own, CAVE_ROCK, {"path": WallKits.path_of("dwarven_hall", "wall")}), own, "a kit of worked stone keeps its look")
	check_eq(SideKitDraw.cave_look(own, "", cut), own, "a wall of no cave keeps its look")
	var map := cave_town("covered", "")
	var pieces := BakedEdges.of(map).bake_pieces as SidePieces
	check_eq(pieces.cave_rock(TileStore.of(map), 0), CAVE_ROCK, "the rock is the cave room's own")
	check_eq(pieces.cave_rock(TileStore.of(map), 1), "", "a side between two built rooms has no cave rock")

func cave_kit_faces(spur_path: String) -> void:
	var wall: String = "kit:cavekit/template-wall-half"
	var spur: String = "kit:" + spur_path.trim_prefix("res://assets/").get_basename()
	var gate: String = "kit:cavekit/gate"
	var meshes: Dictionary = {gate: {"path": CaveKit.path_of("gate", WallKits.DEFAULT_FAMILY)}, wall: {"path": CaveKit.path_of("wall_half", WallKits.DEFAULT_FAMILY)},
		spur: {"path": spur_path}}
	var shells := TileStore.new()
	shells.owned["lane"] = true
	var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find("south"))
	var edge: String = "home:north|lane:south"
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var cave_face := Transform3D(Basis.looking_at(-out), Vector3.ZERO)
	var home_face := Transform3D(Basis.looking_at(out), Vector3.ZERO)
	var groups: Dictionary = {
		"cave": ClosedBays.laid([wall, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], wall, [cave_face]),
		"home": ClosedBays.laid([wall, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], wall, [home_face]),
		"spur": ClosedBays.laid([spur, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], spur, [Transform3D(Basis(Vector3.UP, 2.4), -out), Transform3D(Basis(Vector3.UP, 0.6), out)])}
	groups["gate"] = ClosedBays.laid([gate, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], gate, [home_face])
	var worn: Dictionary = SideKitDraw.cave_faces(groups, meshes, edge, shells, CAVE_ROCK, Vector3.ZERO)
	check(worn.has("gate|cave") and not worn.has("gate"), "a gate turned to the built room wears the cave's rock, as the cave sees it too")
	var along: Vector3 = out * 20.0
	var alone: Dictionary = {"spur": ClosedBays.laid([spur, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], spur,
		[Transform3D(Basis.IDENTITY, along - out), Transform3D(Basis.IDENTITY, along + out)])}
	var lone: Dictionary = SideKitDraw.cave_faces(alone, meshes, edge, shells, CAVE_ROCK, along)
	check_eq(SideKitDraw.poses_of(lone["spur|cave"][4]).size() if lone.has("spur|cave") else 0, 1, "spurs alone in a tile are judged against the side's line")
	check(worn.has("cave|cave") and not worn.has("cave"), "a cave kit wall towards the cave wears its rock")
	check(worn.has("home") and not worn.has("home|cave") and worn["home"][1] == own, "towards the built room it keeps its look")
	if not worn.has("spur|cave") or not worn.has("spur"):
		check(false, "a rotated spur batch splits across the cave wall: %s" % spur)
		return
	check_eq(SideKitDraw.poses_of(worn["spur|cave"][4])[0].origin, -out, "a spur on the cave's side of the line wears it")
	check_eq(SideKitDraw.poses_of(worn["spur"][4])[0].origin, out, "and a spur on the other side does not")
	var piece := BoxMesh.new()
	piece.material = StandardMaterial3D.new()
	var kits := SideKitDraw.new()
	var spur_facts := TypedRead.dict(meshes, spur)
	var original := kits.material_of(piece, spur, own, 1, spur_facts)
	var inside := kits.material_of(piece, spur, SideKitDraw.cave_look(worn["spur|cave"][1], CAVE_ROCK, spur_facts), 1, spur_facts)
	var outside := kits.material_of(piece, spur, SideKitDraw.cave_look(worn["spur"][1], CAVE_ROCK, spur_facts), 1, spur_facts)
	var shell := RockMass.shell_rock(Color.html(CAVE_ROCK), [])
	check_eq(painted(inside), painted(shell), "the cave spur matches its shell: %s" % spur)
	check_eq(painted(outside), painted(original), "the built spur keeps its original finish: %s" % spur)
	check(painted(inside) != painted(outside), "opposite spurs have contrasting finishes: %s" % spur)
	if worn.has("cave|cave"):
		check_eq(worn["cave|cave"][1][0], CAVE_ROCK, "the rock is the cave's")
	check_eq(SideKitDraw.cave_faces(groups, meshes, edge, shells, "", Vector3.ZERO), groups, "a side of no cave rock is left")

func painted(material: ShaderMaterial) -> Array:
	return [material.get_shader_parameter(&"tint"), material.get_shader_parameter(&"saturation")]

func worked_stair_stone() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.9, 0.85, 0.7)
	var flight := BoxMesh.new()
	flight.material = stone
	var view := MapRoomView.new()
	view.wall_kit = "dwarven_hall"
	view.built_facts.shell_face = RockMass.shell_rock(Color.html(CAVE_ROCK), [])
	view.masonry = "worked"
	check(RoomWaysBuilder.stair_stone(view, flight, 0, "worked") == view.built_facts.shell_face, "a flight in a worked room the shell draws is of its walls' stone")
	view.masonry = "natural"
	check(RoomWaysBuilder.stair_stone(view, flight, 0, "natural") != view.built_facts.shell_face, "a flight in a natural cave keeps the stone it had")
	view.masonry = "worked"
	view.built_facts.shell_face = null
	check(RoomWaysBuilder.stair_stone(view, flight, 0, "worked") != null, "and so does one in a room no shell draws")
	view.free()

func cave_rock_paint() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.5, 0.5, 0.5)
	var piece := BoxMesh.new()
	piece.material = stone
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var cave: Dictionary = {"path": CaveKit.path_of("wall_half", WallKits.DEFAULT_FAMILY)}
	var face := Transform3D(Basis.looking_at(-RectIndex.side_normal(Grid.SIDES.find("south"))), Vector3.ZERO)
	var key: String = "kit:cavekit/template-wall-half"
	var groups: Dictionary = {"cave": ClosedBays.laid([key, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], key, [face])}
	var shells := TileStore.new()
	shells.owned["lane"] = true
	var worn: Dictionary = SideKitDraw.cave_faces(groups, {key: cave}, "home:north|lane:south", shells, CAVE_ROCK, Vector3.ZERO)
	check(worn.has("cave|cave"), "the piece faces the cave")
	if not worn.has("cave|cave"):
		return
	var kit: ShaderMaterial = SideKitDraw.new().material_of(piece, key, SideKitDraw.cave_look(worn["cave|cave"][1], CAVE_ROCK, cave), 0, cave)
	var shell: ShaderMaterial = RockMass.shell_rock(Color.html(CAVE_ROCK), [])
	check_eq(painted(kit), painted(shell), "a cave kit piece wears the cave's rock in the colour of the shell beside it")
	var cut: Dictionary = {"path": WallKits.path_of("cut_rock", "wall")}
	var hewn: ShaderMaterial = SideKitDraw.new().material_of(piece, "kit:cut_rock/wall", SideKitDraw.cave_look(own, CAVE_ROCK, cut), 2, cut)
	var rock := Color.html(CAVE_ROCK)
	var tint: Color = hewn.get_shader_parameter(&"tint")
	check(tint.is_equal_approx(Color(rock.r * 0.5, rock.g * 0.5, rock.b * 0.5)), "a hewn wall beside a cave keeps its own paint, not %s" % tint)

func scanned_cave_paint() -> void:
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find("south"))
	var cave_face := Transform3D(Basis.looking_at(-out), Vector3.ZERO)
	var home_face := Transform3D(Basis.looking_at(out), Vector3.ZERO)
	var shells := TileStore.new()
	shells.owned["lane"] = true
	for part: String in ["wall", "gate"]:
		var facts: Dictionary = {"path": WallKits.path_of("dwarven_cavern", part)}
		var file: String = str(facts["path"]).trim_prefix("res://assets/").get_basename()
		check(WallKits.bare_rock(file), "the dwarven cavern's %s is bare rock: %s" % [part, file])
		var stone := StandardMaterial3D.new()
		stone.resource_name = "dwarven_stone"
		var piece := BoxMesh.new()
		piece.material = stone
		check(HouseScans.piece_material(piece) != null, "a dwarven cavern piece has a scanned finish of its own")
		var key: String = "kit:" + file
		var groups: Dictionary = {"side": ClosedBays.laid([key, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], key, [cave_face, home_face])}
		var worn: Dictionary = SideKitDraw.cave_faces(groups, {key: facts}, "home:north|lane:south", shells, CAVE_ROCK, Vector3.ZERO)
		check(worn.has("side|cave"), "the dwarven cavern's %s faces the cave" % part)
		check_eq(worn.has("side"), part == "wall", "only its wall keeps a face to the built room")
		for group: String in worn:
			var look: Array = SideKitDraw.cave_look(worn[group][1], CAVE_ROCK, facts)
			var made: ShaderMaterial = SideKitDraw.new().material_of(piece, key, look, 0, facts)
			check_eq(made.shader == Palette.ROCK_SHADER, group == "side|cave", "%s %s wears the cave's rock only towards the cave" % [part, group])
			if group == "side|cave":
				check_eq(painted(made), painted(RockMass.shell_rock(Color.html(CAVE_ROCK), [])), "%s in the colour of the shell beside it" % part)

func cave_corner_faces() -> void:
	var facts: Dictionary = {"path": WallKits.path_of("dwarven_cavern", "corner")}
	var key: String = "kit:corner"
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var shells := TileStore.new()
	shells.owned["lane"] = true
	var body := Vector3(-0.5, 0.0, -0.5)
	for edge: String in ["home:north|lane:south", "home:south|lane:north", "home:east|lane:west", "home:west|lane:east"]:
		var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find(edge.get_slice(":", 2)))
		for turn: int in 4:
			var pose := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO)
			var groups: Dictionary = {"corner": ClosedBays.laid([key, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], key, [pose])}
			var worn: Dictionary = SideKitDraw.cave_faces(groups, {key: facts}, edge, shells, CAVE_ROCK, Vector3.ZERO)
			check_eq(worn.has("corner|cave"), (pose * body).dot(out) < 0.0, "%s: a corner turned %d quarters wears the rock when its body stands in the cave" % [edge, turn])

func cave_post_faces() -> void:
	var facts: Dictionary = {"path": WallKits.path_of("orc_rock", "corner")}
	var key: String = "kit:post"
	var own: Array = ["afab98", 0.2, "", [1.06, 1.06, 1.04]]
	var shells := TileStore.new()
	shells.owned["lane"] = true
	var out: Vector3 = RectIndex.side_normal(Grid.SIDES.find("south"))
	for turn: int in 8:
		for reach: float in [-1.0, 1.0]:
			var pose := Transform3D(Basis(Vector3.UP, turn * PI * 0.25 + 0.2), out * reach)
			var groups: Dictionary = {"post": ClosedBays.laid([key, own, 1, 0, PackedFloat32Array(), 1.0, Rect2(), false], key, [pose])}
			var worn: Dictionary = SideKitDraw.cave_faces(groups, {key: facts}, "home:north|lane:south", shells, CAVE_ROCK, Vector3.ZERO)
			check_eq(worn.has("post|cave"), reach < 0.0, "a corner post %.0f m out of the cave, turned %d eighths, wears the rock by where it stands" % [reach, turn])

func run() -> void:
	own_plans()
	unseen_sighted_found()
	built_room_in_water()
	open_sky_way()
	rock_worn()
	cave_kit_faces(WallKits.ROOT % "cavekit/template-detail")
	cave_kit_faces(WallKits.path_of(WallKits.stand_in(WallKits.DEFAULT_FAMILY), "spur"))
	cave_rock_paint()
	worked_stair_stone()
	scanned_cave_paint()
	cave_corner_faces()
	cave_post_faces()
	JsonFile.forget()
	print("cave_way_drawn_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
