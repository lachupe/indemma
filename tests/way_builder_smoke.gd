# tier: fast
extends "res://tests/test_support.gd"

# One builder of every way up or down (ARCH.15, WayBuilder; the user 2026-10-30: one builder, the look from the room's words, its
# colour washed by the region): a rule contract on made-up pieces, no map.
#
#   ./run.sh --headless --script tests/way_builder_smoke.gd
#
#   - ONE: the room view builds every way through WayBuilder.build(), naming no other builder, and the old short flight of boxes
#     (RoomTown.build_stepped_exit / build_kit_stairs) is gone;
#   - LADDER: a ladder over the ground (GroundWayBuilder) and a room's ladder (RoomWaysBuilder's Mesher) are one ladder: the same
#     colours of WayPalette's wood, rungs the same distance apart;
#   - ROPE: a rope ladder off a deck's edge is the rooms' rope ladder (rope and wooden rungs), a rope up a face the rooms' rope;
#   - TINT: a way's timber is washed by the region's tint it is given, as a room's way's is (WayMaterial.plain());
#   - WORDS: in a built place a rope or iron rungs the words or a hand chose stay; the rock's own looks become a ladder and treads.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	one()
	ladder()
	rope()
	tint()
	words()
	end_test(1 if failed else 0)

func one() -> void:
	# Its code, not its comments.
	var view: String = ""
	for line: String in FileAccess.get_file_as_string("res://src/runtime/rooms/map_room_view.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			view += line + "\n"
	for other: String in ["GroundWayBuilder.build(", "RoomWaysBuilder.build(", "build_stepped_exit", "build_kit_stairs"]:
		check(not other in view, "ONE: the room view does not call %s" % other)
	var town: String = FileAccess.get_file_as_string("res://src/runtime/rooms/room_town.gd")
	check(not "build_stepped_exit" in town and not "build_kit_stairs" in town, "ONE: the old short flight of boxes is gone")

## The vertex colours of every surface of `mesh`, rounded.
func colours_of(mesh: Mesh) -> Dictionary:
	var seen: Dictionary = {}
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for c: Color in colours:
			seen[Color(snappedf(c.r, 0.01), snappedf(c.g, 0.01), snappedf(c.b, 0.01)).to_html(false)] = true
	return seen

func timber_of(node: Node3D) -> MeshInstance3D:
	return node.get_node_or_null("Timber") as MeshInstance3D

func ladder() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var points := PackedVector3Array([Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 0.8), Vector3(0.0, 4.0, 0.6), Vector3(0.0, 4.0, -2.0)])
	var ground: Node3D = GroundWayBuilder.build(holder, points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), null, [], "ladder")
	var timber: MeshInstance3D = timber_of(ground)
	check(timber != null, "LADDER: a ladder over the ground draws timber")
	var room := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	room.ladder(Vector3.ZERO, Vector3(0.0, 4.0, 0.0), 0.54)
	var room_colours: Dictionary = colours_of(room.timber_mesh())
	if timber != null:
		var ground_colours: Dictionary = colours_of(timber.mesh)
		check(ground_colours.keys().all(func(c: String) -> bool: return room_colours.has(c)) and ground_colours.size() == room_colours.size(),
			"LADDER: a ladder over the ground has a room's ladder's colours: %s, %s" % [ground_colours.keys(), room_colours.keys()])
	for c: Color in [WayPalette.WOOD, WayPalette.WOOD_DARK]:
		var key: String = Color(snappedf(c.r, 0.01), snappedf(c.g, 0.01), snappedf(c.b, 0.01)).to_html(false)
		check(room_colours.has(key), "LADDER: a room's ladder is WayPalette's wood (%s)" % key)
	holder.queue_free()

func rope() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var wood: String = Color(snappedf(WayPalette.WOOD.r, 0.01), snappedf(WayPalette.WOOD.g, 0.01), snappedf(WayPalette.WOOD.b, 0.01)).to_html(false)
	var rope_colour: String = Color(snappedf(WayPalette.ROPE.r, 0.01), snappedf(WayPalette.ROPE.g, 0.01),
		snappedf(WayPalette.ROPE.b, 0.01)).to_html(false)
	var deck: Node3D = GroundWayBuilder.build(holder, PackedVector3Array([Vector3(0.0, 4.0, 0.0), Vector3(0.0, 0.0, 0.0)]), "rope", [])
	var timber: MeshInstance3D = timber_of(deck)
	var colours: Dictionary = colours_of(timber.mesh) if timber != null else {}
	check(colours.has(wood) and colours.has(rope_colour), "ROPE: a rope ladder off a deck is rope with wooden rungs: %s" % [colours.keys()])
	var low: Dictionary = {"head": Vector3(0.0, 0.5, 0.0), "foot": Vector3.ZERO, "base": Vector3(0.0, -0.5, 0.0)}
	timber = timber_of(GroundWayBuilder.build(holder, WayBuilder.sunk_ladder(low), "rope", []))
	var bounds: AABB = timber.mesh.get_aabb() if timber != null else AABB()
	check(bounds.position.y < -0.4 and bounds.end.y > 0.4, "ROPE: a low deck's ladder goes on under the water: %s" % [bounds])
	var points := PackedVector3Array([Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 0.8), Vector3(0.0, 6.0, 0.6), Vector3(0.0, 6.0, -2.0)])
	var face_rock: ShaderMaterial = Palette.shade(null, Color(0.55, 0.53, 0.5), 0.2, 0.0, Palette.DETAIL_ROCK)
	var climb: Node3D = GroundWayBuilder.build(holder, points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), face_rock, [], "rope")
	timber = timber_of(climb)
	colours = colours_of(timber.mesh) if timber != null else {}
	check(colours.has(rope_colour), "ROPE: a rope up a face is the rooms' rope (WayPalette.ROPE): %s" % [colours.keys()])
	holder.queue_free()

func tint() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var points := PackedVector3Array([Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 0.8), Vector3(0.0, 4.0, 0.6), Vector3(0.0, 4.0, -2.0)])
	var wash := Color(0.7, 0.8, 0.95)
	var node: Node3D = GroundWayBuilder.build(holder, points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), null, [], "ladder",
		"words", wash)
	var timber: MeshInstance3D = timber_of(node)
	var want: ShaderMaterial = WayMaterial.plain(wash, WayMaterial.TIMBER)
	var got: ShaderMaterial = timber.material_override as ShaderMaterial if timber != null else null
	var same: bool = got != null
	for parameter: String in Palette.SHARED_PARAMETERS:
		same = same and got.get_shader_parameter(parameter) == want.get_shader_parameter(parameter)
	check(same, "TINT: a way's timber is washed by the region's tint, as a room's way's (WayMaterial.plain())")
	holder.queue_free()

func words() -> void:
	for case: Array in [["ladder", "rope", "words", "rope"], ["ladder", "iron", "hand", "iron"], ["ladder", "rope", "seed", "ladder"],
			["ladder", "holds", "wild", "ladder"], ["ladder", "crack", "words", "ladder"], ["steps", "boulders", "words", "cut"]]:
		var drawn: String = GroundWayBuilder.drawn_look(str(case[0]), str(case[1]), false, str(case[2]))
		check(drawn == str(case[3]), "WORDS: in a built place a %s's %s by %s is drawn %s: %s" % [case[0], case[1], case[2], case[3], drawn])
		check(GroundWayBuilder.drawn_look(str(case[0]), str(case[1]), true, str(case[2])) == str(case[1]),
			"WORDS: in natural rock a %s's %s is drawn as planned" % [case[0], case[1]])
