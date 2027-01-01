# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

# Exact hand items (ADR 0210): a hand line with an `anchor` is one item, exactly where, what, how tall and what colour its line
# says, whatever else the room holds. The schema refuses an exact line missing a field or with a bad value
# (OverlaySchema.exact_hand_error()); PropAnchor.resolve() reads its anchor in the room's frame; MapProps.lay_exact() draws it,
# and nothing else drops, moves, swaps or shrinks it. Synthetic rooms under every hostile condition at once: the items' kinds
# suppressed and their ids removed, a cave, a crowded room (the words' props and a legacy hand line on the same spot), a bridge.
#
#   ./run.sh --headless --script tests/exact_hand_smoke.gd

var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, contents: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "contents": [contents]}, "exits": {}})

## Two catalogue pieces the test may draw: the first of data/props/imported_pieces.json whose model loads, and another.
func drawable_pieces() -> Array[String]:
	var found: Array[String] = []
	for name: String in ImportedPieces.rows():
		if NatureMeshes.mesh(name) != null and NatureKit.height_of(name) > 0.0:
			found.append(name)
			if found.size() == 2:
				break
	return found

func lines_of(pieces: Array[String]) -> Array[Dictionary]:
	return [
		{"prop": "throne:obsidian", "pieces": [pieces[0]], "anchor": "floor", "at": [1.5, 4.5], "facing": 180, "height": 2.6,
			"tint": "none", "evidence": "test: a floor item"},
		{"prop": "torch", "pieces": [pieces[1]], "anchor": "wall", "side": "west", "along": 0.35, "off": 0.12, "up": 2.4,
			"facing": 0, "height": 0.9, "tint": "#aa3311", "evidence": "test: a wall item"},
		{"prop": "torch", "pieces": [pieces[1]], "anchor": "wall", "side": "north", "along": 0.8, "off": 0.5, "up": 1.0,
			"facing": 30, "height": 0.6, "tint": "none", "evidence": "test: a second wall item, turned"},
		{"prop": "chest", "pieces": [pieces[0], pieces[1]], "anchor": "ceiling", "at": [-3.0, 2.0], "drop": 0.25, "facing": 90,
			"height": 1.4, "tint": "#33cc55", "evidence": "test: a ceiling item of two pieces"},
	]

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var pieces: Array[String] = drawable_pieces()
	if pieces.size() < 2:
		skip("no two catalogue pieces load here")
		return
	check_schema(pieces)
	check_overhang()
	check_resolver()
	check_lit_exact()
	check_lining_fade()
	check_on_the_rock()
	var lines: Array[Dictionary] = lines_of(pieces)
	for terrain: String in ["CAVERN", "INDOORS"]:
		for bridge: bool in [false, true]:
			check_drawn(lines, terrain, bridge)
	check_baked_walls()
	end_test(1 if failed else 0)

func check_baked_walls() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		return
	var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
	check(opened.error.is_empty(), "the baked map opens: " + opened.error)
	if not opened.error.is_empty():
		return
	var pieces: int = 0
	var moved: int = 0
	var slowest: int = 0
	for id: String in opened.catalogue.room_table.ids():
		var hung: Array = opened.overlay.resolve(opened.catalogue, id).get("hand", []).filter(func(line: Dictionary) -> bool: return line.get("anchor", "") == "wall")
		if hung.is_empty() or CaveRoomField.in_shell(TileStore.of(opened.catalogue), id) == null:
			continue
		var view := MapRoomView.new()
		get_root().add_child(view)
		view.build_map_room(opened.catalogue, opened.overlay, id)
		var from: int = Time.get_ticks_usec()
		MapProps.build(view, opened.catalogue, opened.overlay)
		slowest = maxi(slowest, Time.get_ticks_usec() - from)
		var field: CaveRoomField = CaveRoomField.of(view)
		for child: Node in view.get_node("Props").get_children():
			var line: Dictionary = {}
			for item: Dictionary in opened.overlay.room_items(opened.catalogue, id):
				if str(item["id"]) == str(child.get_meta("item", "")):
					line = item
			if not line.has("anchor") or not PropAnchor.hung_up(line) or float(line["off"]) > CaveRoomField.LOOK_MOST:
				continue
			var holder := child as Node3D
			var seat: Vector3 = holder.position + Vector3.UP * (float(line["height"]) * 0.5)
			var out: Vector3 = Basis(Vector3.UP, holder.rotation.y + deg_to_rad(float(line.get("facing", 0.0)))).z
			var met: Variant = field.rock.call(field.to_rock * (seat + out * field.clearest(seat, out)), field.to_rock * (seat - out * CaveRoomField.LOOK_MOST))
			pieces += 1
			moved += 1 if field.stand_off(PropAnchor.resolve(line)["position"], out, 1.0, 1.0) > 0.0 else 0
			check(met != null, "%s: the drawn wall is met behind the piece hung %s" % [id, line.get("side", "")])
		view.free()
	print("  hung on baked cave walls: %d pieces, %d before a wall that stands proud, slowest room's props %d us" % [pieces, moved, slowest])
	check(pieces > 0 and moved > 0, "baked cave rooms with hung pieces are found, and walls that stand proud of the plan")

func check_schema(pieces: Array[String]) -> void:
	var lines: Array[Dictionary] = lines_of(pieces)
	for line: Dictionary in lines:
		check(OverlaySchema.exact_hand_error(line).is_empty(), "a valid %s line passes: %s" % [line["anchor"], OverlaySchema.exact_hand_error(line)])
		for key: Variant in line:
			var short: Dictionary = line.duplicate(true)
			short.erase(key)
			if key == "anchor":
				continue   # without an anchor it is a legacy line, refused for its own extra fields below
			check(not OverlaySchema.exact_hand_error(short).is_empty(), "a %s line without `%s` is refused" % [line["anchor"], key])
	check(OverlaySchema.patch_error({"hand": [lines[0]]}).is_empty(), "a hand list of an exact line passes the schema")
	var cold: Dictionary = lines[0].duplicate(true)
	cold["state"] = "out"
	check(OverlaySchema.patch_error({"hand": [cold]}).is_empty(), "an exact line may say its state as a read row does: " + OverlaySchema.exact_hand_error(cold))
	check(OverlaySchema.patch_error({"hand": [{"prop": "chest", "at": [1.0, 2.0]}, "barrel"]}).is_empty(), "legacy hand lines stay readable")
	var bad: Array = [
		["n with an anchor", {"n": 2}], ["scale", {"scale": 1.2}], ["origin", {"origin": "hand"}], ["a tint name", {"tint": "red"}],
		["a short tint", {"tint": "#abc"}], ["a signed tint", {"tint": "#-12345"}], ["an unknown piece", {"pieces": ["no_such_piece_x"]}],
		["empty pieces", {"pieces": []}], ["a piece as text", {"pieces": pieces[0]}], ["no height", {"height": 0}],
		["an unknown kind", {"prop": "no_such_kind"}], ["empty evidence", {"evidence": " "}], ["an anchor word", {"anchor": "roof"}],
		["`at` with a height", {"at": [1.0, 4.5, 0.5]}], ["`at` outside the room", {"at": [9.0, 0.0]}], ["a wall field on the floor", {"side": "west"}],
		["a state no read row has", {"state": "cold"}],
	]
	for case: Array in bad:
		var line: Dictionary = lines[0].duplicate(true)
		line.merge(case[1], true)
		check(not OverlaySchema.exact_hand_error(line).is_empty(), "an exact line with %s is refused" % case[0])
		check(not OverlaySchema.patch_error({"hand": [line]}).is_empty(), "a hand list holding an exact line with %s is refused" % case[0])
	for case: Array in [["along 1.2", {"along": 1.2}], ["a side word", {"side": "up"}], ["negative off", {"off": -0.1}], ["its top under the floor", {"up": -1}]]:
		var wall: Dictionary = lines[1].duplicate(true)
		wall.merge(case[1], true)
		check(not OverlaySchema.exact_hand_error(wall).is_empty(), "a wall line with %s is refused" % case[0])
	var sunk: Dictionary = lines[1].duplicate(true)
	sunk["up"] = -0.6
	check(OverlaySchema.exact_hand_error(sunk).is_empty(), "a wall line may stand its item in the ground, its top over the floor: " + OverlaySchema.exact_hand_error(sunk))
	var ceiling: Dictionary = lines[3].duplicate(true)
	ceiling["drop"] = -0.5
	check(not OverlaySchema.exact_hand_error(ceiling).is_empty(), "a ceiling line with a negative drop is refused")
	check(not OverlaySchema.patch_error({"add": [lines[0]]}).is_empty(), "an exact line belongs in `hand`, not `add`")

func check_overhang() -> void:
	var shared: Mesh = NatureMeshes.mesh("rock_ledge")
	if shared == null:
		return
	var ledge: Mesh = NatureMeshes.mesh("overhang_rock_ledge")
	check(ledge != null and ledge.get_surface_count() == shared.get_surface_count() and ledge.get_aabb().is_equal_approx(shared.get_aabb()),
		"the overhanging ledge is the pack's one detailed model, not all its detail levels together")
	check(ledge != null and (ledge.surface_get_material(0) as StandardMaterial3D).albedo_texture != null, "the overhanging ledge has its rock texture")
	var view := MapRoomView.new()
	for rock: Color in [Color.TRANSPARENT, Color8(93, 96, 100)]:
		view.built_facts.land_rock = rock
		var drawn: MeshInstance3D = MapProps.kit_piece({"piece": "overhang_rock_ledge"}, view)
		check(drawn != null and drawn.get_surface_override_material(0) in [LandRock.skin_of(rock), Palette.loose(LandRock.skin_of(rock))],
			"the overhanging ledge is drawn in the land's own rock, colour %s" % rock)
		if drawn != null:
			drawn.free()
	check_named_rock(view)
	view.free()

func check_named_rock(view: MapRoomView) -> void:
	var skin: ShaderMaterial = LandRock.skin_of(view.built_facts.land_rock)
	var gate: MeshInstance3D = MapProps.kit_piece({"piece": "icons_goblin_town_wolfs_gate_leaned"}, view)
	if gate == null:
		return
	var named: Array = TypedRead.arr(NatureKit.entry_of("icons_goblin_town_wolfs_gate_leaned"), LandRock.KEY)
	var worn: int = 0
	for surface: int in range(gate.mesh.get_surface_count()):
		var rock: bool = gate.mesh.surface_get_material(surface).resource_name in named
		worn += int(rock)
		check((gate.get_surface_override_material(surface) in [skin, Palette.loose(skin)]) == rock,
			"a model that names its rock materials wears the land's rock on those and on no other: surface %d" % surface)
	check(worn > 0 and worn < gate.mesh.get_surface_count(), "the gate has rock of the land's and masonry of its own: %d" % worn)
	gate.free()

func check_resolver() -> void:
	var half: float = Grid.SIZE / 2.0
	var near := func(a: Vector3, b: Vector3) -> bool: return a.distance_to(b) < 0.001
	var west: Dictionary = PropAnchor.resolve({"anchor": "wall", "side": "west", "along": 0.0, "off": 0.5, "up": 2.0, "facing": 0})
	check(near.call(west["position"], Vector3(-half + 0.5, 2.0, -half)) and is_equal_approx(float(west["yaw"]), Compass.yaw_of(90.0))
		and bool(west["hung"]) and int(west["side"]) == Grid.SIDES.find("west"), "a west wall item at along 0 is at the wall's north end, facing east: %s" % [west])
	var north: Dictionary = PropAnchor.resolve({"anchor": "wall", "side": "north", "along": 0.25, "off": 1.0, "up": 0.0, "facing": 0})
	check(near.call(north["position"], Vector3(-half / 2.0, 0.0, -half + 1.0)) and is_equal_approx(float(north["yaw"]), Compass.yaw_of(180.0)),
		"a north wall item runs from the west end and faces south into the room: %s" % [north])
	var east: Dictionary = PropAnchor.resolve({"anchor": "wall", "side": "east", "along": 1.0, "off": 0.0, "up": 1.0, "facing": 90})
	check(near.call(east["position"], Vector3(half, 1.0, half)) and absf(angle_difference(float(east["yaw"]), Compass.yaw_of(0.0))) < 0.001,
		"an east wall item at along 1 is at its south end; facing 90 turns it from west to north: %s" % [east])
	var south: Dictionary = PropAnchor.resolve({"anchor": "wall", "side": "south", "along": 0.5, "off": 2.0, "up": 0.0, "facing": 0})
	check(near.call(south["position"], Vector3(0.0, 0.0, half - 2.0)), "a south wall item at along 0.5 is at the wall's middle, off into the room")
	var ledge: Dictionary = PropAnchor.resolve({"anchor": "wall", "side": "south", "along": 0.5, "off": 0.0, "up": -2.0, "facing": 0})
	check(near.call(ledge["position"], Vector3(0.0, -2.0, half)) and bool(ledge["hung"]), "a south wall item under the floor stands on the side line, held off the ground beyond it")
	var floor: Dictionary = PropAnchor.resolve({"anchor": "floor", "at": [1.5, 4.5], "facing": 270})
	check(near.call(floor["position"], PropSlots.pinned_slot([1.5, 4.5])["position"]) and is_equal_approx(float(floor["yaw"]), Compass.yaw_of(270.0))
		and not bool(floor["hung"]), "a floor item's `at` is a pinned `at`, its facing a compass bearing")

func check_lining_fade() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	var holder := Node3D.new()
	view.add_child(holder)
	var spec := {"place": "wall", "pieces": [{"piece": "rivendell_blue_oak_arc"}]}
	var slot := {"position": Vector3.ZERO, "side": 1, "exact": true, "hung": true}
	MapProps.dress(holder, spec, "", slot, view, false)
	var children: Array[int] = []
	for child: Node in holder.get_children():
		children.append(child.get_instance_id())
	var first: Array = view.side_followers.get(1, [])
	check(first.size() == 1, "the lining fades with its own wall")
	var height := MapProps.extent_of(holder).size.y
	check(MapProps.redress(view, holder.get_instance_id(), children, spec, "", slot, height),
		"the lining can be replaced when the asset arrives")
	var next: Array = view.side_followers.get(1, [])
	check(next.size() == 1 and holder.is_ancestor_of(next[0]) and not first.has(next[0]),
		"only the replacement lining follows the wall")
	view.free()


func check_lit_exact() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	var group := Node3D.new()
	group.name = "Props"
	view.add_child(group)
	for names: Array in [["hall_hearth", "beorn_hearth"], ["torch_pillar", "beorn_pillar"]]:
		var kind: String = names[0]
		var piece: String = names[1]
		var line: Dictionary = {"prop": kind, "pieces": [piece], "anchor": "floor", "at": [2.4, 4.48], "facing": 0.0,
			"height": NatureKit.height_of(piece), "tint": "none", "evidence": "test", "id": kind, "origin": "hand", "authored": true}
		var holder: Node3D = MapProps.lay_exact(group, null, null, null, line)
		check(holder != null, "%s draws a hand model" % kind)
		if holder == null:
			continue
		var box: AABB = MapProps.extent_of(holder)
		var want := Vector3(NatureKit.width_of(piece), NatureKit.height_of(piece), NatureKit.depth_of(piece))
		check((holder.scale * box.size).distance_to(want) < 0.02 and absf(box.position.y) < 0.001,
			"%s fits to the model's dimensions, even with a flame" % kind)
		var fires: Array[Node] = holder.find_children("*", "FireView", true, false)
		var lights: Array[Node] = holder.find_children("*", "OmniLight3D", true, false)
		check(fires.size() == 1 and lights.size() == 1, "%s has one flame and one lamp" % kind)
		if fires.size() == 1 and lights.size() == 1:
			var fire := fires[0] as FireView
			var lamp := lights[0] as OmniLight3D
			var anchor: Vector3 = NatureMeshes.relative_transform(fire, holder).origin
			check(fire.has_meta(PropLights.SOURCE_POINT) and absf((lamp.position - anchor).length() - 0.12) < 0.001 and float(lamp.get_meta("energy", 0.0)) > 0.0,
				"%s lamp follows the model's flame and carries energy" % kind)
	var out: Dictionary = {"prop": "hearth", "pieces": ["bmc_bloomery_furnace"], "anchor": "floor", "at": [-2.4, 4.48], "facing": 0.0,
		"height": 1.2, "tint": "none", "evidence": "test", "state": "out", "id": "cold", "origin": "hand", "authored": true}
	var cold: Node3D = MapProps.lay_exact(group, null, null, null, out)
	check(cold != null and cold.find_children("*", "FireView", true, false).is_empty()
		and cold.find_children("*", "OmniLight3D", true, false).is_empty(), "a hand hearth that is out has no flame and no lamp")
	if cold != null:
		group.remove_child(cold)
		cold.free()
	view.scale = Vector3(1.0, 1.0, 0.625)
	LocalSpaceRoot.unstretch_by(view, Vector2(1.0, 0.625))
	for node: Node in group.get_children():
		var holder := node as Node3D
		var pieces: Array = holder.get_meta("pieces", [])
		var name: String = str(pieces[0])
		var box: AABB = view.transform * holder.transform * MapProps.extent_of(holder)
		var want := Vector3(NatureKit.width_of(name), NatureKit.height_of(name), NatureKit.depth_of(name))
		check(box.size.distance_to(want) < 0.02 and absf((view.transform * holder.position).z + 2.8) < 0.001,
			"%s retains its size and its normalized hand position in a short room" % name)
	view.free()

func round_cave(radius: float) -> CaveRoomField:
	var field := CaveRoomField.new()
	field.columns = 25
	field.rows = 25
	field.west = -12.0
	field.north = -12.0
	field.depths.resize(25 * 25)
	field.floors.resize(25 * 25 * 2)
	for row: int in range(25):
		for column: int in range(25):
			var deep: float = radius - Vector2(column - 12.0, row - 12.0).length()
			field.depths.encode_s8(row * 25 + column, int(clampf(deep, -15.0, 15.0) * CaveRoomField.DEPTH_STEPS))
	return field

func check_on_the_rock() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	var line: Dictionary = {"anchor": "wall", "side": "north", "along": 0.3, "off": 0.3, "up": 2.8, "facing": 0}
	var flat: Dictionary = PropAnchor.resolve(line, view)
	check_eq(flat, PropAnchor.resolve(line), "a wall item of a room without a cave field stays on the flat wall")
	CaveRoomField.attach(view, round_cave(5.0))
	for turned: float in [0.0, 25.0]:
		line["facing"] = turned
		var seated: Dictionary = PropAnchor.resolve(line, view)
		var at: Vector3 = seated["position"]
		var from_middle := Vector2(at.x, at.z).length()
		check(from_middle <= 4.75 and from_middle >= 4.2 and is_equal_approx(at.y, 2.8), "a wall item behind the rock stands on its face, `off` before it: %s" % [at])
		check(at.x < 0.0 and at.z < 0.0, "it keeps to its own end of its own wall: %s" % [at])
		var into := Vector3(-at.x, 0.0, -at.z).normalized()
		check(absf(angle_difference(float(seated["yaw"]), atan2(into.x, into.z) - deg_to_rad(turned))) < 0.2, "it is turned with the rock, and by its own facing: %s" % [seated["yaw"]])
	line["facing"] = 0
	line["off"] = 6.0
	check_eq(PropAnchor.resolve(line, view), PropAnchor.resolve(line), "a wall item that hangs in the open hollow stays where its line says")
	check_floor_pieces(view)
	check_hung_pieces(view)
	check_hung_in_a_mouth(view)
	check_hung_under_a_low_lid(view)
	view.free()

func check_hung_in_a_mouth(view: MapRoomView) -> void:
	var tunnel: CaveRoomField = round_cave(5.0)
	for row: int in range(25):
		for column: int in range(25):
			tunnel.depths.encode_s8(row * 25 + column, int((3.0 - absf(column - 12.0)) * CaveRoomField.DEPTH_STEPS))
	CaveRoomField.attach(view, tunnel)
	var line: Dictionary = {"anchor": "wall", "side": "north", "along": 0.6, "off": 0.3, "up": 2.8, "facing": 0}
	var seated: Dictionary = PropAnchor.resolve(line, view)
	var at: Vector3 = seated["position"]
	check(at.x > 2.3 and at.x <= 2.71 and is_equal_approx(at.z, -7.7) and is_equal_approx(at.y, 2.8), "a piece hung in an open mouth goes to the rock beside it: %s" % [at])
	check(absf(angle_difference(float(seated["yaw"]), -PI / 2.0)) < 0.01, "it faces off that rock: %s" % [seated["yaw"]])
	line["up"] = 0.0
	check_eq(PropAnchor.resolve(line, view), PropAnchor.resolve(line), "a piece standing on the floor of the mouth stays where its line says")

func check_hung_under_a_low_lid(view: MapRoomView) -> void:
	var group := Node3D.new()
	view.add_child(group)
	CaveRoomField.attach(view, round_cave(5.0))
	var field: CaveRoomField = CaveRoomField.of(view)
	for lid: float in [2.0, 6.0]:
		field.rock = func(from: Vector3, to: Vector3) -> Variant: return Vector3(from.x, lid, from.z) if from.y < lid and to.y > lid else null
		var holder: Node3D = hung_box(group, 1.8)
		PropAnchor.meet_the_rock(holder, "wall", view, group)
		check(is_equal_approx(holder.position.y, minf(1.8, lid - 1.0)), "a hung piece comes down under a low ceiling and no other: lid %s, %s" % [lid, holder.position])

func leaning_wall(low: float, high: float) -> TriangleMesh:
	var arrays: Array
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-4.0, 0.0, low), Vector3(4.0, 0.0, low), Vector3(4.0, 4.0, high), Vector3(-4.0, 4.0, high)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return GpuReadback.triangles_of([arrays] as Array[Array])

func hung_box(group: Node3D, up: float) -> Node3D:
	var holder := Node3D.new()
	group.add_child(holder)
	holder.position = Vector3(0.0, up, -4.7)
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 0.4)
	block.mesh = box
	block.position = Vector3(0.0, 0.5, 0.0)
	holder.add_child(block)
	return holder

func check_hung_pieces(view: MapRoomView) -> void:
	var group := Node3D.new()
	view.add_child(group)
	CaveRoomField.attach(view, round_cave(5.0))
	var field: CaveRoomField = CaveRoomField.of(view)
	var bare: Node3D = hung_box(group, 1.0)
	PropAnchor.meet_the_rock(bare, "wall", view, group)
	check(is_equal_approx(bare.position.z, -4.7), "a hung piece of a room whose drawn rock is not held stays at its seat: %s" % [bare.position])
	for wall: Vector2 in [Vector2(-5.0, -3.5), Vector2(-3.5, -5.0), Vector2(-5.5, -5.5)]:
		var faces: TriangleMesh = leaning_wall(wall.x, wall.y)
		field.rock = func(from: Vector3, to: Vector3) -> Variant: return faces.intersect_segment(from, to).get("position")
		for up: float in [0.5, 2.5]:
			var holder: Node3D = hung_box(group, up)
			PropAnchor.meet_the_rock(holder, "wall", view, group)
			var front: float = lerpf(wall.x, wall.y, (up + 0.5) / 4.0)
			var goes_back: bool = up > PropAnchor.HUNG_OVER and front < -4.9 - CaveRoomField.GAP_LEAST
			var expected: float = (front if goes_back else maxf(front, -4.9)) + 0.2
			check(absf(holder.position.z - expected) < 0.01, "a hung piece is seated on the drawn wall at its own height, wall %s up %s: %s not %s" % [wall, up, holder.position.z, expected])
			check(is_equal_approx(holder.position.y, up) and is_equal_approx(holder.position.x, 0.0), "it comes out from the wall, never along it: %s" % [holder.position])
		var art := Node3D.new()
		group.add_child(art)
		art.position = Vector3(0.0, 1.0, -4.7)
		var placed: Transform3D = art.transform * (CaveWallArt.shell_pose(art, Vector3.ZERO, Vector2.ONE) as Transform3D)
		var proud: float = lerpf(wall.x, wall.y, 1.0 / 4.0)
		var seen: float = proud if proud < -4.8 - CaveRoomField.GAP_LEAST else maxf(proud, -4.8)
		check(absf(placed.origin.z - seen + CaveWallArt.REACH * 0.5) < 0.11, "a wall picture is thrown from in front of the drawn wall into it, before or behind its seat, wall %s: %s" % [wall, placed.origin])

func check_floor_pieces(view: MapRoomView) -> void:
	var group := Node3D.new()
	view.add_child(group)
	for stretch: Vector2 in [Vector2.ONE, Vector2(2.0, 2.0)]:
		var field: CaveRoomField = round_cave(5.0)
		field.stretch = stretch
		CaveRoomField.attach(view, field)
		check(is_equal_approx(field.depth_at(2.0, 0.0), 5.0 - 2.0 * stretch.x), "an enlarged room reads the rock at its own size: %s" % [stretch])
		for at: Vector3 in [Vector3(7.0, 0.0, -7.0), Vector3(1.0, 0.0, 0.5)]:
			var holder := Node3D.new()
			group.add_child(holder)
			holder.position = at
			var block := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.6, 1.0, 0.8)
			block.mesh = box
			block.position = Vector3(0.0, 0.5, 0.0)
			holder.add_child(block)
			var stood_free: bool = field.least_depth(at, PropAnchor.feet_of(holder)) >= 0.0
			PropAnchor.meet_the_rock(holder, "floor", view, group)
			check(field.least_depth(holder.position, PropAnchor.feet_of(holder)) >= 0.0, "a floor item's whole foot stands clear of the rock: %s" % [holder.position])
			check(holder.position.is_equal_approx(at) == stood_free, "only an item in the rock is moved: %s" % [holder.position])
			check(absf(angle_difference(atan2(holder.position.x, holder.position.z), atan2(at.x, at.z))) < 0.01, "it stays on its own line from the middle")

## The room of `terrain` with the exact lines in its hand, everything hostile at once, built alone: each line drawn once,
## as its line says.
func check_drawn(lines: Array[Dictionary], terrain: String, bridge: bool) -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), terrain,
		"A wooden chest stands in the corner.\nA large bookshelf sits against the wall.\nA throne stands here.\nA torch burns on the wall.")
	var overlay := MapOverlay.new()
	var hand: Array = lines.duplicate(true)
	hand.append({"prop": "barrel", "at": [1.5, 4.5], "evidence": "test: a legacy line on the same spot"})
	var ids: Array = []
	var counted: Dictionary[String, int] = {}
	for line: Variant in hand:
		ids.append(MapOverlay.numbered("hand", str((line as Dictionary)["prop"]), counted))
	overlay.set_room_entry("1", {"suppress": ["throne", "torch", "chest", "barrel"], "remove": ids, "hand": hand,
		"add": ["chest", "bookshelf", "throne"]})
	PropsLayerFixture.lay(overlay, map)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if view.has_node("Props"):
		var old: Node = view.get_node("Props")
		view.remove_child(old)
		old.free()
	view.bridge = bridge
	MapProps.build(view, map, overlay)
	var label: String = "%s%s" % [terrain.to_lower(), " bridge" if bridge else ""]
	var group: Node3D = view.get_node_or_null("Props")
	check(group != null, "%s: the room has its props" % label)
	if group == null:
		view.free()
		return
	for index: int in range(lines.size()):
		var line: Dictionary = lines[index]
		var id: String = str(ids[index])
		var drawn: Array[Node3D] = []
		for child: Node in group.get_children():
			if str(child.get_meta("item", "")) == id:
				drawn.append(child as Node3D)
		check(drawn.size() == 1, "%s: %s (%s) draws exactly once, got %d" % [label, id, line["anchor"], drawn.size()])
		if drawn.size() != 1:
			continue
		var holder: Node3D = drawn[0]
		var want: Dictionary = PropAnchor.resolve(line, view, map, overlay)
		var at: Vector3 = want["position"]
		var off: Vector3 = holder.position - at
		if line["anchor"] == "floor":
			off.y = 0.0   # stood on the ground under it (place()); checked below to be upright
		check(off.length() < 0.01, "%s: %s stands at its resolved place %s, drawn at %s" % [label, id, at, holder.position])
		check(absf(angle_difference(holder.rotation.y, float(want["yaw"]))) < 0.001 and is_zero_approx(holder.rotation.x) and is_zero_approx(holder.rotation.z),
			"%s: %s turns as its line says, upright" % [label, id])
		var extent: AABB = holder.get_meta("extent", AABB())
		var tall: float = extent.size.y * holder.scale.y
		check(absf(tall - float(line["height"])) <= 0.02 * float(line["height"]) and absf(extent.position.y) < 0.001,
			"%s: %s is %.2f tall from its base, its line %.2f" % [label, id, tall, float(line["height"])])
		check(str(holder.get_meta("pieces", [])) == str(line["pieces"]), "%s: %s draws its own pieces %s, drew %s" % [label, id, line["pieces"], holder.get_meta("pieces", [])])
		check(str(holder.get_meta("tint", "")) == str(line["tint"]), "%s: %s is tinted %s, drawn %s" % [label, id, line["tint"], holder.get_meta("tint", "")])
		if line["anchor"] == "ceiling":
			var ceiling: float = RoomCeiling.height_over(view, map, overlay, Vector3(at.x, 0.0, at.z))
			check(absf(holder.position.y + tall - (ceiling - float(line["drop"]))) < 0.01, "%s: %s hangs its top %.2f under the ceiling" % [label, id, float(line["drop"])])
	for child: Node in group.get_children():
		if not bool(child.get_meta("exact", false)) and str(child.get_meta("origin", "")) != "hand":
			check(not str(child.get_meta("kind", "")) in ["throne", "torch", "chest"], "%s: the words' %s is suppressed" % [label, child.get_meta("kind", "")])
	view.free()

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")
