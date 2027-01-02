# tier: fast
extends "res://tests/test_support.gd"

# A door leaf per wall kit (TODO A.13; the user, 2026-10-06: every model at the size it is drawn) and the sizes that go
# with it. On made-up rooms (no map):
#
# - the registry: a kit's `own_leaf` entry (WallKits.leaf_from(), leaf_of()) is a file, a native W x H x D and single
#   or pair; none is given yet, so every kit hangs as before (hangs_leaf() unchanged, CaveKit.kit_leaf() null);
# - every leaf fills its doorway's opening as measured (WayLid.shut_clear(), CaveKit.opening(); FIX.261, the user,
#   2026-10-23: "Door leafs leave open gaps, which are way too big"): the dwarven kit's own leaf and the shared dungeon
#   leaf in the dungeon arch, jamb to jamb and up to the crown;
# - a stand-in leaf (a BoxMesh of the true size) hung as a kit's own (WayLid.hang_own_leaf()): a single dwarven leaf
#   1.38 x 2.69 x 0.25 stretched to fill the middle of the 1.44 x 2.75 opening; a pair of elven leaves 0.82 x 3.6 x 0.12,
#   the left mirrored, meeting in the middle of a 1.70 opening, each filling its half; both swing into the room and away
#   from it; a leaf too big for its opening fitted to it on each axis;
# - NatureKit's native heights of the table and the anvil: placed at the rule's 0.85 and 0.8;
# - the dwarven furniture: the same models at a dwarf's size (0.735 of a Man's) in a dwarven place, a Man's size
#   elsewhere.
#
# Not checked here: the look on screen.
#
#   ./run.sh --headless --script tests/door_leaf_kits_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const EAST: int = 2

var failed: bool = false
var warnings: WarningLog = WarningLog.new()

## The warnings pushed while the test runs that speak of a door leaf.
class WarningLog extends Logger:
	var said: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING and (code + rationale).contains("door leaf"):
			said.append(code + rationale)

func _initialize() -> void:
	OS.add_logger(warnings)
	call_deferred("run")

func run() -> void:
	check_registry()
	check_native_heights()
	if not WallKits.available("worked"):
		print("Door leaf kits smoke: the dungeon kit is not installed; the leaves were not checked")
	else:
		check_leaves()
		check_covered_courses()
	check_furniture()
	OS.remove_logger(warnings)
	print("Door leaf kits smoke: " + ("FAILED" if failed else "ok"))
	PlacePeople.reset()
	end_test(1 if failed else 0)

func check_registry() -> void:
	var single: WallKits.Leaf = WallKits.leaf_from({"file": "dwarven/door-leaf", "size": [1.38, 2.69, 0.25], "pair": false})
	check(single != null and single.path == "res://assets/wallkits/dwarven/door-leaf.glb" and single.size == Vector3(1.38, 2.69, 0.25)
		and not single.pair, "An own_leaf entry is a file, a native size and single")
	var pair: WallKits.Leaf = WallKits.leaf_from({"file": "elven/door-leaf", "size": [0.82, 3.6, 0.12], "pair": true})
	check(pair != null and pair.pair, "or a pair")
	for broken: Variant in [null, {}, {"file": "x"}, {"size": [1.0, 1.0, 1.0]}, {"file": "x", "size": [1.0, 0.0, 1.0]}, {"file": "x", "size": "1x2"}]:
		check(WallKits.leaf_from(broken) == null, "An entry that is not whole is no leaf: %s" % [broken])
	# Made 2026-10-08: every kit has its own leaf, the dwarven kits a second one for doors of iron-bound oak by name.
	for kit: String in WallKits.kits():
		var own: WallKits.Leaf = WallKits.leaf_of(kit)
		if not (WallKits.row(kit)["files"] as Dictionary).has("wall_half"):
			continue
		# A kit with no doorway of its own (cut rock: walls only) hangs its family's leaf in its family's doorway.
		if not WallKits.has_piece(kit, "gate"):
			check(own == null and WallKits.hangs_leaf(kit), "%s has no doorway and no leaf of its own" % kit)
			continue
		# The Numenorean wall (2026-11-11) hangs the base's slab in stone (`leaf: "stone"`), it has no leaf model of its own.
		check(WallKits.hangs_leaf(kit) and ((own != null and CaveKit.kit_leaf(kit) != null) or WallKits.stone_leaf(kit)),
			"%s has a leaf of its own, installed, or hangs the stone slab" % kit)
		if own != null and CaveKit.kit_leaf(kit) != null:
			check(near(CaveKit.kit_leaf(kit).get_aabb().size, own.size, 0.02), "modelled at the size its entry says: %s, %s" % [CaveKit.kit_leaf(kit).get_aabb().size, own.size])
	for name: String in ["", "stonedoor", "granite slab", "marblegate", "runed stone door"]:
		check(WallKits.leaf_of("dwarven_hall", name).path.ends_with("dwarven/door-leaf.glb"), "A dwarven door called \"%s\" is the slab of granite" % name)
	for name: String in ["door", "irongate", "Oaken Door", "gate", "heavy wooden door"]:
		check(WallKits.leaf_of("dwarven_hall", name).path.ends_with("dwarven/door-leaf-iron.glb") and CaveKit.kit_leaf("dwarven_hall", name) != CaveKit.kit_leaf("dwarven_hall"),
			"A dwarven door called \"%s\" is the iron-bound oak leaf" % name)
	check(WallKits.leaf_of("rivendell_wall", "door") == null or WallKits.leaf_of("rivendell_wall", "door").path == WallKits.leaf_of("rivendell_wall").path, "One leaf hangs on any door")
	check(WallKits.hangs_leaf(""), "The family's own doorway hangs the shared leaf, as before")
	for row: Array in [[WallKits.timber_gate_leaf(), 2.92, 3.52], [WallKits.iron_gate_leaf(), 2.70, 3.42]]:
		var gate_leaf: WallKits.Leaf = row[0]
		check(gate_leaf != null and gate_leaf.pair and ResourceLoader.exists(gate_leaf.path), "%s is a pair's leaf, installed" % ("no leaf" if gate_leaf == null else gate_leaf.path))
		if gate_leaf != null and ResourceLoader.exists(gate_leaf.path):
			var gate_mesh: Mesh = CaveKit.loaded("test/leaf/" + gate_leaf.path.get_file(), gate_leaf.path)
			check(near(gate_mesh.get_aabb().size, gate_leaf.size, 0.02), "modelled at its entry's size: %s" % gate_mesh.get_aabb().size)
			check(gate_leaf.size.x * 2.0 <= float(row[1]) and gate_leaf.size.x * 2.0 > float(row[1]) - 0.1 and gate_leaf.size.y <= float(row[2]),
				"two of them fill an opening %.2f wide and pass under %.2f" % [row[1], row[2]])
	check(WallKits.leaf_of("bree_stone_blind", "irongate").path.ends_with("mannish/gate-leaf-iron.glb") and WallKits.leaf_of("bree_stone_blind", "irongate").pair
		and WallKits.leaf_of("bree_stone_blind", "door").path.ends_with("bree/door-leaf.glb") and WallKits.leaf_of("bree_stone_blind").path.ends_with("bree/door-leaf.glb"),
		"A stone house of Men hangs the iron-barred pair for an irongate and the plank door otherwise")
	check(WallKits.leaf_of("") == null and WallKits.leaf_of("no_such_kit") == null, "No kit has no leaf")

## The rule's height is what is drawn: the native height is the merged mesh's.
func check_native_heights() -> void:
	if not NatureKit.available():
		print("Door leaf kits smoke: the nature kit is not installed; the native heights were not checked")
		return
	for row: Array in [["table", 0.85], ["anvil", 0.8]]:
		var mesh: Mesh = NatureMeshes.mesh(row[0])
		check(mesh != null, "The %s's model is there" % row[0])
		if mesh == null:
			continue
		var drawn: float = mesh.get_aabb().size.y * NatureKit.scale_for(row[0], row[1])
		check(absf(drawn - float(row[1])) < 0.005, "The %s asked %.2f high is drawn %.3f" % [row[0], row[1], drawn])
		check(absf(NatureKit.height_of(row[0]) - mesh.get_aabb().size.y) < 0.001, "its native height is its mesh's: %.4f, %.4f"
			% [NatureKit.height_of(row[0]), mesh.get_aabb().size.y])

## A dwarven delving and a town of Men, a door in each, and the furniture in a room of each.
func build_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "4", Vector3i(5, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "20", Vector3i(0, 8, 0), "CITY", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "21", Vector3i(1, 8, 0), "INDOORS", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "23", Vector3i(3, 8, 0), "INDOORS", {}, {"area": "Bree"})
	LayoutOrder.add_room(map, "24", Vector3i(5, 8, 0), "INDOORS", {}, {"area": "Bree"})
	door(map, "1", "east", "2")
	door(map, "2", "west", "1")
	door(map, "20", "east", "21")
	door(map, "21", "west", "20")
	return map

func door(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "door", "outgoing": [target]})

func build_overlay() -> MapOverlay:
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["regions"]["delving"] = {"culture": "dwarven", "masonry": "worked", "sky": "underground"}
	# Not "bree": Bree-land is a region of Men (regions.json `culture`) and wears the stone walls of Men; this is the plain town.
	overlay.data["regions"]["eriador"] = {}
	overlay.data["areas"]["Delving"] = {"region": "delving"}
	overlay.data["areas"]["Bree"] = {"region": "eriador"}
	for id: String in ["3", "23"]:
		overlay.set_room_entry(id, {"props": ["table", "chair", "chest"]})
	for id: String in ["4", "24"]:
		overlay.set_room_entry(id, {"props": ["bench", "bed"]})
	# Who built each room: the people step's record (bake/inputs/folk.py; made up here as its chain reads the delving's region, O1).
	PlacePeople.use_record({"rooms": {"1": ["dwarven", "region"], "2": ["dwarven", "region"], "3": ["dwarven", "region"], "4": ["dwarven", "region"]}})
	return overlay

func build_view(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	return view

## A leaf's bounds shut, in its side's frame (Door.frame): +Z out of the room, the opening's middle at the origin.
func shut_box(leaf: MeshInstance3D) -> AABB:
	var door: Door = Door.of(leaf)
	return door.shut_transform() * leaf.mesh.get_aabb()

## The same as it stands now, open or shut.
func now_box(leaf: MeshInstance3D) -> AABB:
	return Door.of(leaf).frame.affine_inverse() * leaf.transform * leaf.mesh.get_aabb()

func near(a: Vector3, b: Vector3, within: float = 0.01) -> bool:
	return absf(a.x - b.x) <= within and absf(a.y - b.y) <= within and absf(a.z - b.z) <= within

## The leaves hung in the way's leaf (FIX.794: WayObject's WayLeaf holds what WayLooks hung): every mesh with a Door.
func leaves_of(way: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for found: Node in way.find_children("*", "MeshInstance3D", true, false):
		if Door.of(found) != null:
			out.append(found as MeshInstance3D)
	return out

## Takes the leaves out of a way's leaf node, so a stand-in can be hung in their place.
func unhang(way: Node) -> void:
	for leaf: MeshInstance3D in leaves_of(way):
		leaf.get_parent().remove_child(leaf)
		leaf.free()

func check_leaves() -> void:
	var map: MapCatalogue = build_map()
	var overlay: MapOverlay = build_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var hall: MapRoomView = build_view(map, overlay, "1")
	var street: MapRoomView = build_view(map, overlay, "20")
	check(hall.wall_kit == "dwarven_hall", "The hall wears the dwarven kit: %s" % hall.wall_kit)

	var clear: Vector3 = DoorwayOpenings.clear("house_parts/dwarven/gate")
	check(near(clear, Vector3(0.75, 3.05, 0.45), 0.06), "The dwarven opening, measured on its doorway's throat, is 1.5 x 3.05 x 0.9: %s" % clear)
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var leaf_row: Dictionary = WayFixture.leaf_as_baked({"kind": "kit", "material": "stone"}, "dwarven_hall")
	var row: Dictionary = WayFixture.row_of(hall, EAST, "2", leaf_row, false, 2.0 * clear.x, clear.y)
	var way: WayObject = WayFixture.hang(hall, map, doors, row, overlay)
	check(way.shown == WayObject.LEAF, "A shut dwarven door shows its leaf: %s" % way.shown)
	var shared: Array[MeshInstance3D] = leaves_of(way)
	check(shared.size() == 1 and shared[0].mesh in [CaveKit.kit_leaf("dwarven_hall"), CaveKit.kit_leaf("dwarven_hall", "door")],
		"A dwarven doorway hangs one leaf, the kit's own, drawn by its look and not as a plain board: %d" % shared.size())
	check(WayFixture.pieces(way).size() == shared.size() and not WayFixture.pieces(way).is_empty(), "and nothing else stands in the window")
	doors.open(doors.key_of(map, "1"), "east", true)
	check(way.shown == WayObject.LEAF and leaves_of(way).size() == 1 and WayFixture.swung_open(way),
		"open, the same leaf stands swung open on its hinge, its collider off (ADR 0079)")
	doors.open(doors.key_of(map, "1"), "east", false)
	check(way.shown == WayObject.LEAF and leaves_of(way).size() == 1, "and shut again, the leaf")
	check(WayFixture.looked(way), "drawn by its look (a hung kit leaf), not the plain board")
	if shared.size() != 1:
		return
	shared = leaves_of(way)
	check(warnings.said.is_empty(), "and its leaf was hung without a warning: %s" % [warnings.said])

	var turn: Transform3D = Door.of(shared[0]).frame
	var surface: Node3D = shared[0].get_parent()

	unhang(way)
	var dwarven := WallKits.leaf_from({"file": "dwarven/door-leaf", "size": [1.38, 2.69, 0.25], "pair": false})
	var box := BoxMesh.new()
	box.size = Vector3(1.38, 2.69, 0.25)
	WayLid.hang_own_leaf(hall, surface, turn, false, clear, dwarven, box)
	var single: Array[MeshInstance3D] = leaves_of(way)
	check(single.size() == 1, "A single leaf is one leaf: %d" % single.size())
	if single.size() == 1:
		var shut: AABB = shut_box(single[0])
		check(absf(shut.size.x - 2.0 * clear.x) < 0.01 and absf(shut.size.y - clear.y) < 0.01, "filling the opening %.2f x %.2f: %s" % [2.0 * clear.x, clear.y, shut.size])
		check(absf(shut.get_center().x) < 0.01 and absf(shut.position.y) < 0.01 and absf(shut.position.z + clear.z) < 0.01,
			"in the middle of the opening, on the floor, its room face at the opening's: %s" % shut)
		check(shut.position.x >= -clear.x - 0.01 and shut.end.x <= clear.x + 0.01 and shut.end.y <= clear.y + 0.01, "within the opening")
		check_swing(hall, single, "the dwarven leaf")
	check(warnings.said.is_empty(), "A leaf that fits is hung without a warning: %s" % [warnings.said])

	unhang(way)
	var elven := WallKits.leaf_from({"file": "elven/door-leaf", "size": [0.82, 3.6, 0.12], "pair": true})
	var half := BoxMesh.new()
	half.size = Vector3(0.82, 3.6, 0.12)
	var archway := Vector3(0.85, 3.6, 0.7)
	WayLid.hang_own_leaf(hall, surface, turn, false, archway, elven, half)
	var two: Array[MeshInstance3D] = leaves_of(way)
	check(two.size() == 2, "A pair is two leaves: %d" % two.size())
	if two.size() == 2:
		var right: MeshInstance3D = two[0] if two[0].name == "DoorLeaf" else two[1]
		var left: MeshInstance3D = two[1] if right == two[0] else two[0]
		check(left.name == WayLid.PAIR_LEAF, "the left one %s" % WayLid.PAIR_LEAF)
		var r: AABB = shut_box(right)
		var l: AABB = shut_box(left)
		check(absf(r.size.x - 0.85) < 0.01 and absf(l.size.x - 0.85) < 0.01 and absf(r.size.y - 3.6) < 0.01 and absf(l.size.y - 3.6) < 0.01,
			"each filling its half of the opening: %s, %s" % [r.size, l.size])
		check(absf(r.position.x) < 0.01 and absf(r.end.x - 0.85) < 0.01 and absf(l.end.x) < 0.01 and absf(l.position.x + 0.85) < 0.01,
			"meeting in the middle: right %.2f..%.2f, left %.2f..%.2f" % [r.position.x, r.end.x, l.position.x, l.end.x])
		check(Door.of(left).shut_transform().basis.determinant() < 0.0 and Door.of(right).shut_transform().basis.determinant() > 0.0,
			"the left one the model mirrored")
		check(absf(Door.of(right).hinge.x - 0.85) < 0.01 and absf(Door.of(left).hinge.x + 0.85) < 0.01, "each hinged at its outer side")
		check_swing(hall, two, "the pair")
	check(warnings.said.is_empty(), "A pair that fits is hung without a warning: %s" % [warnings.said])

	unhang(way)
	var boarded := WallKits.leaf_from({"file": "../house_parts/bree/door-leaf", "size": [0.98, 2.66, 0.09], "pair": true})
	var boards: Mesh = CaveKit.loaded("bree/leaf/door-leaf", boarded.path)
	if boards != null:
		WayLid.hang_own_leaf(hall, surface, turn, false, archway, boarded, boards)
		for leaf: MeshInstance3D in leaves_of(way):
			var ring := leaf.get_node_or_null("Ring") as MeshInstance3D
			check(ring != null and leaf.get_child_count() == 1, "%s carries one ring, so it turns with it" % leaf.name)
			if ring == null:
				continue
			var board: AABB = leaf.mesh.get_aabb()
			var held: AABB = ring.transform * ring.mesh.get_aabb()
			check(held.position.z < board.position.z and held.end.z > board.end.z, "%s: the ring stands out on both faces: %s on %s" % [leaf.name, held, board])
			check(held.position.x > board.position.x and held.end.x < board.get_center().x, "%s: by the edge away from the hinge: %s" % [leaf.name, held])
			var drawn: Basis = (leaf.transform * ring.transform).basis
			check(absf(drawn.x.length() - drawn.y.length()) < 0.001, "%s: round whatever the leaf is stretched to: %s" % [leaf.name, drawn.get_scale()])
		unhang(way)
	var round_kind := WallKits.leaf_from({"file": "../house_parts/hobbit_way/door-leaf", "size": [1.98, 1.99, 0.37], "pair": false})
	var round_mesh: Mesh = CaveKit.loaded("hobbit_way/leaf/door-leaf", round_kind.path)
	if round_mesh != null:
		WayLid.hang_own_leaf(hall, surface, turn, false, Vector3(1.0, 2.0, 0.0), round_kind, round_mesh)
		for leaf: MeshInstance3D in leaves_of(way):
			check_eq(leaf.mesh.get_surface_count(), 1, "the boards of a round leaf are one surface")
			for said: String in ["Iron", "Brass"]:
				var held := leaf.get_node_or_null(said) as MeshInstance3D
				var worn := held.material_override as StandardMaterial3D if held != null else null
				check(worn != null and worn.metallic > 0.0, "%s: its %s turns with it and is metal" % [leaf.name, said])
		unhang(way)
	var bronze: Array = [0.5, 0.4, 0.3]
	var tints: Array[Color] = []
	for hung: Array in [[false, bronze], [true, bronze], [true, []], [false, []]]:
		WayLid.hang_own_leaf(hall, surface, turn, hung[0], archway, elven, half, hung[1])
		var worn: Array[MeshInstance3D] = leaves_of(way)
		check(worn.size() == 2 and worn[0].material_override == worn[1].material_override, "both leaves of a pair wear one finish")
		tints.append((worn[0].material_override as ShaderMaterial).get_shader_parameter("tint") if not worn.is_empty() else Color.BLACK)
		unhang(way)
	check(tints[0].is_equal_approx(Color(0.5, 0.4, 0.3)), "a leaf with a finish wears it: %s" % tints[0])
	check(tints[1].is_equal_approx(tints[0]), "a secret door with a finish wears it as any door does, so it is not told by its colour: %s" % tints[1])
	check(not tints[2].is_equal_approx(tints[0]) and not tints[2].is_equal_approx(tints[3]), "a secret door with none stays greyed: %s" % tints[2])
	var told: Dictionary = {"kind": "kit", "model": {"kit": "elven", "finish": bronze}}
	check(not TypedRead.dict(WayObject.unfinished(told), "model").has("finish") and TypedRead.dict(told, "model").has("finish"),
		"a leaf that covers an unfound door shows no finish, and the way's own row keeps it")
	check_ruin_doors(hall, way, surface, turn)

	var big := BoxMesh.new()
	big.size = Vector3(3.0, 3.6, 0.8)
	var too_big := WallKits.leaf_from({"file": "dwarven/door-leaf", "size": [3.0, 3.6, 0.8], "pair": false})
	WayLid.hang_own_leaf(hall, surface, turn, false, clear, too_big, big)
	var fitted: Array[MeshInstance3D] = leaves_of(way)
	check(fitted.size() == 1, "The big leaf is hung")
	if fitted.size() == 1:
		var shut: AABB = shut_box(fitted[0])
		check(absf(shut.size.x - 2.0 * clear.x) < 0.01 and absf(shut.size.y - clear.y) < 0.01, "fitted to the opening: %s in %.2f x %.2f" % [shut.size, 2.0 * clear.x, clear.y])
		check(absf(shut.get_center().x) < 0.01, "in the middle of the opening: %s" % shut)
	check(warnings.said.is_empty(), "without a warning: %s" % [warnings.said])
	unhang(way)
	var wrong := BoxMesh.new()
	wrong.size = Vector3(1.0, 2.0, 0.2)
	WayLid.hang_own_leaf(hall, surface, turn, false, clear, dwarven, wrong)
	check(warnings.said.size() == 1 and warnings.said[0].contains("entry says"), "A model not of its entry's size is warned of: %s" % [warnings.said])

	for kind: Array in [["timber_gate", "timber"], ["slab", "stone"], ["thicket", "growth"], ["boulder", "rock"], ["plank", "timber"]]:
		var other: Dictionary = WayFixture.row_of(street, EAST, "21", {"kind": kind[0], "material": kind[1]}, false, 1.6, 2.4)
		var drawn: WayObject = WayFixture.hang(street, map, doors, other, overlay)
		check(drawn.shown == WayObject.LEAF, "A shut %s door shows a leaf: %s" % [kind[0], drawn.shown])
		check(not WayFixture.pieces(drawn).is_empty(), "A %s leaf has its pieces" % kind[0])
		if kind[0] in ["slab", "thicket", "boulder"]:
			check(WayFixture.looked(drawn), "A %s leaf draws its look's pieces, not a plain board (%d pieces)" % [kind[0], WayFixture.pieces(drawn).size()])
		drawn.get_parent().remove_child(drawn)
		drawn.free()
	for view: MapRoomView in [hall, street]:
		view.queue_free()
	doors.queue_free()

func check_ruin_doors(view: MapRoomView, way: Node, surface: Node3D, turn: Transform3D) -> void:
	var kit: String = "elven_edhil_ruined"
	var own: WallKits.Leaf = WallKits.leaf_of(kit)
	var grey: Array = TypedRead.arr(TypedRead.dict(WallKits.row(kit), "own_leaf"), "finish")
	check(own != null and grey.size() == 3, "The Edhil ruin kit has a leaf and names its weathering")
	if own == null or grey.size() != 3:
		return
	var baked: Dictionary = {"kind": "kit", "model": {"kit": kit, "file": own.path, "size": [own.size.x, own.size.y, own.size.z], "pair": own.pair, "finish": grey}}
	var tints: Array[Color] = []
	for secret: bool in [false, true]:
		var told: Dictionary = WayObject.unfinished(baked) if secret else baked
		check(WayLooks.hang_model(view, TypedRead.dict(told, "model"), surface, turn, secret, Vector2(1.7, 3.6), "kit", "timber", 0.7), "The ruin's leaf is hung")
		var hung: Array[MeshInstance3D] = leaves_of(way)
		tints.append((hung[0].material_override as ShaderMaterial).get_shader_parameter("tint") if not hung.is_empty() else Color.BLACK)
		unhang(way)
	check(tints[0].is_equal_approx(Color(grey[0], grey[1], grey[2])), "an ordinary door of a ruin is hung weathered: %s" % tints[0])
	check(tints[1].is_equal_approx(WallKits.OWN_COLOUR * Color(0.74, 0.80, 0.80)), "its unfound secret door wears the secret tint and nothing else: %s" % tints[1])

## An unfound secret door in a coursed Rivendell or Edhil wall: its cover is finished as the wall beside it is (the shader kind, the tint) and
## its courses fall where the source wall's do (palette.gdshaderinc: course_tile, course_depth), on a window wider than one module
## and shallower than the wall.
func check_covered_courses() -> void:
	var map: MapCatalogue = build_map()
	DiscoveryPolicy.of(map).enabled = true
	var overlay: MapOverlay = build_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var hall: MapRoomView = build_view(map, overlay, "1")
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var drawer := SideKitDraw.new()
	var look: Array = ["", -1.0, "", [1.06, 1.06, 1.04]]
	for kit: String in ["elven_edhil_ruined", "elven_edhil_hall_ruined", "elven_edhil_blind_ruined",
			"rivendell_house", "rivendell_wall", "rivendell_terrace"]:
		var source: Mesh = CaveKit.mesh("wall", "worked", kit)
		if source == null or CaveKit.kit_of(source) != kit:
			print("Door leaf kits smoke: %s is not installed; its secret door was not checked" % kit)
			continue
		var row: Dictionary = WayFixture.row_of(hall, EAST, "2", {}, true, 5.0, 2.4)
		var cover: Dictionary = {"of": "kit", "family": "worked", "kit": kit, "reach": [0.2, 0.2], "look": look}
		row["faces"]["a"]["cover"] = cover
		var way: WayObject = WayFixture.hang(hall, map, doors, row, overlay)
		var covers: Array[MeshInstance3D] = WayFixture.pieces(way, WayObject.COVER_NODE)
		check(way.shown == WayObject.COVER and covers.size() == 1, "%s's unfound secret door is covered: %s" % [kit, way.shown])
		if covers.size() == 1:
			var tint: Color = WallKits.tint_of(kit)
			var wall: ShaderMaterial = drawer.material_of(source, kit + "wall", look, 0, {"path": WallKits.path_of(kit, "wall"), "own": [tint.r, tint.g, tint.b]})
			var over := covers[0].material_override as ShaderMaterial
			for parameter: String in ["detail_kind", "tint"]:
				check(over.get_shader_parameter(parameter) == wall.get_shader_parameter(parameter),
					"%s's cover has the wall's %s: %s, the wall %s" % [kit, parameter, over.get_shader_parameter(parameter), wall.get_shader_parameter(parameter)])
			check_course_phase(kit, source, covers[0].mesh, over, Vector2(5.0, 2.4))
		way.get_parent().remove_child(way)
		way.free()
	hall.queue_free()
	doors.queue_free()

## Every vertex of the cut wall inside the window, taken to where the shader reads its courses, is a vertex of the source wall.
func check_course_phase(kit: String, source: Mesh, cut: Mesh, material: ShaderMaterial, window: Vector2) -> void:
	var box: AABB = source.get_aabb()
	var told_tile: Variant = material.get_shader_parameter("course_tile")
	var told_depth: Variant = material.get_shader_parameter("course_depth")
	var tile: Vector4 = told_tile if told_tile != null else Vector4.ZERO
	var depth: Vector3 = told_depth if told_depth != null else Vector3(0.0, 1.0, 0.0)
	var cell := func(at: Vector3) -> Vector3i:
		var along: float = fposmod(at.x - box.position.x, box.size.x)
		return Vector3i(roundi((0.0 if along > box.size.x - 0.005 else along) * 100.0), roundi(at.y * 100.0), roundi(at.z * 100.0))
	var known: Dictionary = {}
	for surface: int in range(source.get_surface_count()):
		for point: Vector3 in GpuReadback.arrays(source, surface)[Mesh.ARRAY_VERTEX]:
			var here: Vector3i = cell.call(point)
			for x: int in [-1, 0, 1]:
				for y: int in [-1, 0, 1]:
					for z: int in [-1, 0, 1]:
						known[here + Vector3i(x, y, z)] = true
	var seen: int = 0
	var astray: int = 0
	for surface: int in range(cut.get_surface_count()):
		for point: Vector3 in GpuReadback.arrays(cut, surface)[Mesh.ARRAY_VERTEX]:
			if absf(point.x) > window.x * 0.5 - 0.01 or point.y < 0.01 or point.y > window.y - 0.01:
				continue
			var read := Vector3(point.x, point.y, (point.z - depth.x) / depth.y)
			if tile.y > 0.0:
				read.x = fposmod(read.x - tile.x, tile.y) + tile.z
				read.y = fposmod(read.y, tile.w) + depth.z
			seen += 1
			astray += 0 if known.has(cell.call(read)) else 1
	check(seen > 0 and astray == 0, "%s's cover's courses are in phase with the wall's: %d of %d vertices astray" % [kit, astray, seen])

## Turns the leaves open into the room and shuts them (the leaves' own swing, WayLid.turn_leaf(): the way's window empties at once
## when it opens, so a hung leaf's swing is only what hatches and gates use).
func check_swing(view: MapRoomView, leaves: Array[MeshInstance3D], what: String) -> void:
	var shut: Array[float] = []
	for leaf: MeshInstance3D in leaves:
		shut.append(now_box(leaf).get_center().z)
	for leaf: MeshInstance3D in leaves:
		WayLid.turn_leaf(view, Door.of(leaf).open_angle, leaf)
	for i: int in range(leaves.size()):
		var open: AABB = now_box(leaves[i])
		check(Door.of(leaves[i]).angle > 1.0 and open.get_center().z < shut[i] - 0.2, "%s swings into the room: %.2f from %.2f" % [what, open.get_center().z, shut[i]])
	for leaf: MeshInstance3D in leaves:
		WayLid.turn_leaf(view, 0.0, leaf)
	for i: int in range(leaves.size()):
		check(absf(now_box(leaves[i]).get_center().z - shut[i]) < 0.01, "%s shuts again" % what)

## The same furniture at a dwarf's size in the delving and at a Man's in the town.
func check_furniture() -> void:
	if not NatureKit.available():
		print("Door leaf kits smoke: the nature kit is not installed; the furniture was not checked")
		return
	var map: MapCatalogue = build_map()
	var overlay: MapOverlay = build_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var chest: Dictionary = PropNames.kind_row("chest")
	var chest_men: float = float(((chest.get("pieces", [{}]) as Array)[0] as Dictionary).get("height", 0.75))
	var chest_dwarf: float = float((chest.get("appearances", {}).get("dwarven", {}) as Dictionary).get("height", chest_men * 0.735))
	var heights: Dictionary = {"table": [0.85, 0.62], "chair": [0.95, 0.7], "chest": [chest_men, chest_dwarf], "bench": [0.9, 0.66]}
	var beds: Array[float] = []
	var placed: int = 0
	for row: Array in [["23", 0, ""], ["24", 0, ""], ["3", 1, "dwarven"], ["4", 1, "dwarven"]]:
		var view: MapRoomView = build_view(map, overlay, row[0])
		MapProps.build(view, map, overlay)
		for kind: String in ["table", "chair", "chest", "bench", "bed"]:
			var holder: Node3D = null
			for node: Node in view.find_children(kind, "Node3D", true, false):
				if node.has_meta("appearance"):
					holder = node as Node3D
			if holder == null:
				continue
			placed += 1
			check(str(holder.get_meta("appearance", "")) == row[2], "The %s in room %s is in the appearance \"%s\": \"%s\"" % [kind, row[0], row[2], holder.get_meta("appearance", "")])
			if kind == "bed":
				var extent := holder.get_meta("extent") as AABB
				beds.append(maxf(extent.size.x, extent.size.z))
				continue
			var drawn: Array = holder.find_children("*", "MeshInstance3D", true, false)
			check(drawn.size() == 1, "The %s is one model" % kind)
			if drawn.size() == 1:
				var piece := drawn[0] as MeshInstance3D
				var tall: float = piece.mesh.get_aabb().size.y * piece.scale.y * holder.scale.y
				var wanted: float = float(heights[kind][row[1]])
				if kind == "bench":
					var long: float = maxf(piece.mesh.get_aabb().size.x, piece.mesh.get_aabb().size.z) * piece.scale.y * holder.scale.y
					var most: float = 1.2 if row[1] == 1 else 1.6
					check(long <= most + 0.01 and long > most * 0.85 and tall <= 1.46, "The bench in room %s is at most %.1f long: %.3f (%.3f tall)" % [row[0], most, long, tall])
					continue
				check(absf(tall - wanted) < 0.01, "The %s in room %s is %.2f high: %.3f" % [kind, row[0], wanted, tall])
		view.queue_free()
	check(placed == 10, "Every piece of furniture stands, in both places: %d of 10" % placed)
	check(beds.size() == 2 and absf(beds[1] / beds[0] - 0.735) < 0.01, "The dwarven bed is the bed at 0.735 of its length: %s" % [beds])
	var found: int = 0
	for kind: String in heights:
		found += int(PropNames.kind_row(kind).get("appearances", {}).has("dwarven"))
	check(found == 4 and PropNames.kind_row("bed").get("appearances", {}).has("dwarven"), "The five kinds have a dwarven appearance")
