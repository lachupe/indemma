# tier: fast
extends "res://tests/test_support.gd"

# One builder of every way up or down (ARCH.15, WayBuilder; the user 2026-10-30: one builder, the look from the room's words, its
# colour washed by the region): a rule contract on made-up pieces, no map.
#
#   ./run.sh --headless --script tests/way_builder_smoke.gd
#
#   - ONE: the room view builds every way through WayBuilder, naming no other builder, and the old short flight of boxes
#     (RoomTown.build_stepped_exit / build_kit_stairs) is gone;
#   - LADDER: a ladder over the ground (GroundWayBuilder) and a room's ladder (RoomWaysBuilder's Mesher) are one ladder: the same
#     colours of WayPalette's wood, rungs the same distance apart;
#   - ROPE: a rope ladder off a deck's edge is the rooms' rope ladder (rope and wooden rungs), a rope up a face the rooms' rope;
#   - TINT: a way's timber is washed by the region's tint it is given, as a room's way's is (WayMaterial.plain());
#   - FACING: an upright stage of a climb faces the cliff its other stages lean into, in every look (holds_on(), crack_on(),
#     scramble_on(), rope_on(), iron_on(), climb_on());
#   - ONCE: a climb of several faces with planned stages draws each stage once;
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
	facing()
	once()
	end_test(1 if failed else 0)

func one() -> void:
	# Its code, not its comments.
	var view: String = ""
	for line: String in FileAccess.get_file_as_string("res://src/runtime/rooms/map_room_view.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			view += line + "\n"
	for other: String in ["GroundWayBuilder.plan(", "GroundWayBuilder.hang(", "RoomWaysBuilder.plan(", "RoomWaysBuilder.hang(",
			"build_stepped_exit", "build_kit_stairs"]:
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
	var ground: Node3D = GroundWayBuilder.hang(holder, GroundWayBuilder.plan(points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), null, [], "ladder"))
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
	var deck: Node3D = GroundWayBuilder.hang(holder, GroundWayBuilder.plan(PackedVector3Array([Vector3(0.0, 4.0, 0.0), Vector3(0.0, 0.0, 0.0)]), "rope", []))
	var timber: MeshInstance3D = timber_of(deck)
	var colours: Dictionary = colours_of(timber.mesh) if timber != null else {}
	check(colours.has(wood) and colours.has(rope_colour), "ROPE: a rope ladder off a deck is rope with wooden rungs: %s" % [colours.keys()])
	var low: Dictionary = {"head": Vector3(0.0, 0.5, 0.0), "foot": Vector3.ZERO, "base": Vector3(0.0, -0.5, 0.0)}
	timber = timber_of(GroundWayBuilder.hang(holder, GroundWayBuilder.plan(WayBuilder.sunk_ladder(low), "rope", [])))
	var bounds: AABB = timber.mesh.get_aabb() if timber != null else AABB()
	check(bounds.position.y < -0.4 and bounds.end.y > 0.4, "ROPE: a low deck's ladder goes on under the water: %s" % [bounds])
	var points := PackedVector3Array([Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 0.8), Vector3(0.0, 6.0, 0.6), Vector3(0.0, 6.0, -2.0)])
	var face_rock: ShaderMaterial = Palette.shade(null, Color(0.55, 0.53, 0.5), 0.2, 0.0, Palette.DETAIL_ROCK)
	var climb: Node3D = GroundWayBuilder.hang(holder, GroundWayBuilder.plan(points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), face_rock, [], "rope"))
	timber = timber_of(climb)
	colours = colours_of(timber.mesh) if timber != null else {}
	check(colours.has(rope_colour), "ROPE: a rope up a face is the rooms' rope (WayPalette.ROPE): %s" % [colours.keys()])
	holder.queue_free()

func tint() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var points := PackedVector3Array([Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 0.8), Vector3(0.0, 4.0, 0.6), Vector3(0.0, 4.0, -2.0)])
	var wash := Color(0.7, 0.8, 0.95)
	var node: Node3D = GroundWayBuilder.hang(holder, GroundWayBuilder.plan(points, "ladder", [[1, 2]], WayShape.width(), PackedVector3Array(), null, [], "ladder",
		"words", wash))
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

func drawn_climb(look: String) -> Dictionary:
	var stages: Array = [[Vector3(0.0, 0.0, 0.0), Vector3(0.6, 3.0, 0.0)], [Vector3(0.6, 3.0, 0.0), Vector3(0.6, 13.0, 0.0)],
		[Vector3(0.6, 13.0, 0.0), Vector3(1.2, 16.0, 0.0)]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	match look:
		"holds": GroundWayBuilder.holds_on(rock, stages, 0.42)
		"crack": GroundWayBuilder.crack_on(rock, st, stages)
		"scramble": GroundWayBuilder.scramble_on(rock, stages)
		"rope": GroundWayBuilder.rope_on(st, stages, m)
		"iron": GroundWayBuilder.iron_on(st, stages)
		"ladder": GroundWayBuilder.climb_on(st, stages, m)
	var all := PackedVector3Array()
	for builder: SurfaceTool in ([st, rock, m.timber] if m.timber_used else [st, rock]):
		var arrays: Array = builder.commit_to_arrays()
		if arrays[Mesh.ARRAY_VERTEX] != null:
			all.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	return {"all": all}

func spread(points: PackedVector3Array) -> Dictionary:
	var mean := Vector3.ZERO
	for p: Vector3 in points:
		mean += p / points.size()
	var square := Vector3.ZERO
	for p: Vector3 in points:
		square += (p - mean) * (p - mean) / points.size()
	return {"square": square}

func middle_of(points: PackedVector3Array) -> Vector3:
	var box := AABB(points[0], Vector3.ZERO)
	for p: Vector3 in points:
		box = box.expand(p)
	return box.get_center()

func within(points: PackedVector3Array, low: float, high: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector3 in points:
		if p.y >= low and p.y <= high:
			out.append(p)
	return out

func facing() -> void:
	for look: String in ["holds", "crack", "scramble", "iron", "ladder"]:
		var band: PackedVector3Array = within(drawn_climb(look)["all"], 6.0, 10.0)
		check(band.size() > 0, "FACING: %s draws the upright stage" % look)
		if band.size() > 0:
			var square: Vector3 = spread(band)["square"]
			check(square.z > square.x, "FACING: %s on an upright stage lies across the face: %.3f along it, %.3f into it" % [look, square.z, square.x])
	var rope: PackedVector3Array = within(drawn_climb("rope")["all"], 7.6, 8.4)
	check(rope.size() > 0, "FACING: rope draws the upright stage")
	if rope.size() > 0:
		var middle: Vector3 = middle_of(rope)
		check(middle.x < 0.57 and absf(middle.z) < 0.04, "FACING: the rope sags out from the face on an upright stage: %s" % middle)
	var ledges: PackedVector3Array = drawn_climb("ladder")["all"]
	for joint: float in [3.0, 13.0]:
		var under: PackedVector3Array = within(ledges, joint - GroundWayBuilder.LEDGE_SIZE.y - 0.01, joint - GroundWayBuilder.LEDGE_SIZE.y + 0.01)
		check(under.size() > 0, "FACING: a ledge stands under the joint at %.0f" % joint)
		if under.size() > 0:
			var middle: Vector3 = middle_of(under)
			check(middle.x < 0.55 and absf(middle.z) < 0.02, "FACING: the ledge at %.0f reaches out from the face: %s" % [joint, middle])

func vertices_of(node: Node3D, name: String) -> int:
	var view: MeshInstance3D = node.get_node_or_null(name) as MeshInstance3D
	var count: int = 0
	if view != null:
		for surface: int in range(view.mesh.get_surface_count()):
			count += (GpuReadback.arrays(view.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return count

func once() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var points := PackedVector3Array([Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 4.0, 3.6), Vector3(0.0, 4.0, 0.0),
		Vector3(0.0, 8.0, -0.4), Vector3(0.0, 8.0, -3.0)])
	var faces: Array = [[1, 2], [3, 4]]
	var stages: Array = [[points[1], points[2]], [points[3], points[4]]]
	for look: String in ["iron", "rope", "ladder"]:
		var one: int = vertices_of(GroundWayBuilder.hang(holder, GroundWayBuilder.plan(points, "ladder", [[1, 4]], WayShape.width(), PackedVector3Array(), null,
			stages.duplicate(), look, "words")), "Timber")
		var two: int = vertices_of(GroundWayBuilder.hang(holder, GroundWayBuilder.plan(points, "ladder", faces, WayShape.width(), PackedVector3Array(), null,
			stages.duplicate(), look, "words")), "Timber")
		check(one > 0 and two == one, "ONCE: %s on a climb of two faces draws its stages once: %d vertices against %d" % [look, two, one])
	holder.queue_free()
