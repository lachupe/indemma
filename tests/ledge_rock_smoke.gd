# tier: fast
extends "res://tests/test_support.gd"

# A ledge is cut in the rock of the land round it (E25 of the review of 2026-10-18: "The ledges still look greyish and not
# as rocky as they used to look"): GroundWayBuilder.ledge() on a synthetic course, no map.
#   - LAND: a way's rock is the land's own at its cell (LandRock, from land_inputs.bin's rock): the colour the land has there,
#     grey on grey and brown on brown, in a soft face's own tone, and no texture read at a corner; off the land, the dirt's tone;
#   - ROCK: a way in a natural room is drawn in it (GroundWayBuilder.rock_for()), and its facets take the land's relief light (land_lit()): a facet turned to the light is lighter than one turned from
#     it, as the land's rock is, and no vertex colour goes over 1;
#   - STRATA: the facets' shades follow the rock's strata, and only a little warmer or cooler -- no checkerboard of brown
#     and blue-grey squares (round 4's captures): the hue of every facet within HUE_MOST.
#   - TEXTURED (FIX.272, the user 2026-10-25: "This exits down, they lack some texture"): no piece of a way draws with an
#     untextured or default material. Every piece and look GroundWayBuilder.build() draws, in natural rock and in a built
#     place, and a way down's mouth: each mesh on WayMaterial's grain (WayMaterial.untextured_under() empty), its timber on
#     the timber grain and its stone on rock's; RoomWaysBuilder's Mesher keeps timber in a surface of its own; and no
#     builder of a way makes a flat StandardMaterial3D of its own.
#
#   ./run.sh --headless --script tests/ledge_rock_smoke.gd

const HUE_MOST: float = 0.06

var failed: bool = false

func run() -> void:
	# A course up a face standing south (out is +z): the foot, eight points rising across the face, the top.
	var course := PackedVector3Array([Vector3(0.0, 0.0, 4.0)])
	for i: int in range(8):
		course.append(Vector3(-6.0 + i * 1.6, 0.8 + i * 0.7, 0.0))
	course.append(Vector3(0.0, 7.0, -4.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	GroundWayBuilder.ledge(st, course)
	var arrays: Array = st.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	check(vertices.size() > 300 and colours.size() == vertices.size(), "the ledge is built in facets: %d vertices" % vertices.size())
	var cut: Array[Vector3] = GroundWayBuilder.ledge_cut(Vector3.ZERO, Vector3.BACK, 0.0)
	var inmost: float = -INF
	var lowest: float = INF
	for point: Vector3 in cut:
		if point.y < -0.5:
			inmost = maxf(inmost, -point.z)
			lowest = minf(lowest, point.y)
	check(inmost > WayShape.ledge_into() and lowest < cut[0].y, "SHELF: the underside runs from the outer foot (%.2f) down into the face: %.2f in, %.2f down"
		% [cut[0].y, inmost, lowest])
	var edges: Dictionary = {}
	for t: int in range(0, vertices.size() - 2, 3):
		for k: int in range(3):
			var ends: Array = [vertices[t + k].snapped(Vector3.ONE * 0.0001), vertices[t + (k + 1) % 3].snapped(Vector3.ONE * 0.0001)]
			ends.sort()
			edges[ends] = int(edges.get(ends, 0)) + 1
	var open_edges: int = 0
	for count: int in edges.values():
		open_edges += int(count % 2)
	check(open_edges == 0, "SHELF: the rock is closed all round, no hollow seen from below: %d open edges" % open_edges)
	var worst_hue: float = 0.0
	for c: Color in colours:
		var warmth: float = c.r / maxf(c.b, 0.001)
		worst_hue = maxf(worst_hue, absf(warmth - 1.0))
	check(worst_hue <= HUE_MOST, "STRATA: every facet within %.2f of the rock's own hue: %.3f" % [HUE_MOST, worst_hue])
	var before := PackedColorArray(colours)
	GroundWayBuilder.land_lit(arrays)
	var lit: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	# The light comes from the north-west (RoomCliffs.RELIEF_FROM): a facet facing north-west against one facing south-east.
	var toward_light: Array[float] = []
	var from_light: Array[float] = []
	var over_one: int = 0
	for t: int in range(0, vertices.size() - 2, 3):
		var own: Vector3 = -(vertices[t + 1] - vertices[t]).cross(vertices[t + 2] - vertices[t])
		if own.length() < 0.000001:
			continue
		var turn: float = lit[t].r / maxf(before[t].r, 0.001)
		var facing: float = own.normalized().dot(RoomCliffs.RELIEF_FROM.normalized())
		if facing > 0.6:
			toward_light.append(turn)
		elif facing < -0.3:
			from_light.append(turn)
		for k: int in range(3):
			over_one += int(lit[t + k].r > 1.0 or lit[t + k].g > 1.0 or lit[t + k].b > 1.0)
	var toward: float = mean(toward_light)
	var away: float = mean(from_light)
	check(toward > away * 1.15 and away > 0.0, "ROCK: a facet turned to the light is lighter than one turned from it: %.3f, %.3f" % [toward, away])
	check(over_one == 0, "ROCK: no vertex colour over 1: %d" % over_one)
	check_land_rock()
	check_textured(course)
	end_test(1 if failed else 0)

func check_land_rock() -> void:
	var folder: String = test_path("ledge_rock_land")
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open_compressed(folder.path_join(LandInputsFile.FILE), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var({"format": LandInputsFile.FORMAT, "version": LandInputsFile.VERSION, "box": Rect2(10, 20, 2, 2), "palette": {}, "plate_cuts": [],
		"held_rooms": {}, "country": PackedByteArray([0, 0, 0, 0]), "owned": PackedByteArray([0, 0, 0, 0]),
		"rock": PackedByteArray([93, 96, 100, 76, 106, 86, 81, 128, 98, 98, 94, 127, 0, 0, 0, 0])})
	file.close()
	var inputs := LandInputsFile.new()
	check(inputs.read_in(folder).is_empty(), "LAND: the made-up land is read")
	var grey: Color = inputs.rock_at(Vector3i(10, 20, 0))
	var brown: Color = inputs.rock_at(Vector3i(11, 20, 0))
	var plain: Color = inputs.rock_at(Vector3i(10, 19, 3))
	check(grey.is_equal_approx(Color8(93, 96, 100)) and brown.is_equal_approx(Color8(106, 86, 81)) and plain.is_equal_approx(Color8(98, 98, 94)),
		"LAND: a cell's rock is the land's own there: %s %s %s" % [grey, brown, plain])
	check(inputs.rock_at(Vector3i(12, 20, 0)).a == 0.0 and inputs.rock_at(Vector3i(10, 21, 0)).a == 0.0, "LAND: no rock past the land's box")
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	for rock: Color in [grey, brown, plain]:
		var material: Color = LandRock.lit(rock, cliff)
		var level: Color = RoomCliffs.cliff_colour(RoomCliffs.CLIFF_SHADE_MEAN, Vector3.UP, 1.0, 1.0)
		var drawn := Color(material.r * level.r, material.g * level.g, material.b * level.b)
		check(absf(drawn.r - rock.r) < 0.01 and absf(drawn.g - rock.g) < 0.01 and absf(drawn.b - rock.b) < 0.01,
			"LAND: a level facet of mean shade is drawn the land's colour: %s for %s" % [drawn, rock])
	check(LandInputsFile.new().rock_at(Vector3i(10, 20, 0)).a == 0.0, "LAND: a map with no land holds no rock")
	for family: String in ["", "rock", "ice"]:
		check(LandRock.family_tone(family) == Color.WHITE, "LAND: '%s' is the rock as it is" % family)
	var clay: Color = LandRock.family_tone("clay")
	check(clay.r > clay.b * 1.2 and LandRock.family_tone("bank") == clay and LandRock.family_tone("chalk").b > 1.2, "LAND: earth is warmer, chalk whiter")
	check(LandRock.side_of(Vector3(1.0, 0.0, -7.0)) == 1 and LandRock.side_of(Vector3(6.0, 9.0, 2.0)) == 2, "LAND: a way climbs the side it crosses")
	var view := MapRoomView.new()
	for cliffed: bool in [false, true]:
		var face: ShaderMaterial = view.face_material(false, cliffed)
		check(not bool(face.get_shader_parameter("use_texture")), "LAND: a face with no UV of its own reads no picture's corner")
	view.free()

## TEXTURED: every way piece GroundWayBuilder draws, and the Mesher's surfaces, on WayMaterial's grain.
func check_textured(course: PackedVector3Array) -> void:
	check(not WayMaterial.pictures().is_empty(), "TEXTURED: the land's rock and gravel pictures are installed (tools/store.sh pull)")
	var points := PackedVector3Array([Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.6, 3.0), Vector3(0.0, 1.0, 1.0), Vector3(0.0, 5.0, 0.6),
		Vector3(0.0, 5.4, -2.0), Vector3(0.0, 6.0, -5.0)])
	var faces: Array = [[2, 3]]
	var face_rock: ShaderMaterial = Palette.shade(null, Color(0.55, 0.53, 0.5), 0.2, 0.0, Palette.DETAIL_ROCK)
	var holder := Node3D.new()
	root.add_child(holder)
	var built: int = 0
	var pieces: Dictionary = {"path": [""], "steps": ["", "cut", "boulders"], "ladder": ["ladder", "holds", "crack", "scramble", "rope", "iron"],
		"ledge": [""], "rope": [""]}
	for piece: String in pieces:
		for look: String in pieces[piece]:
			for rock: Variant in [null, face_rock]:
				var node: Node3D = GroundWayBuilder.build(holder, points, piece, faces, WayShape.width(), course if piece == "ledge" else PackedVector3Array(),
					rock as Material, [], look)
				var said: String = "%s/%s in %s" % [piece, look if not look.is_empty() else "-", "natural rock" if rock != null else "a built place"]
				var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
				built += meshes.size()
				check(not meshes.is_empty(), "TEXTURED: %s draws something" % said)
				var bare: Array[String] = WayMaterial.untextured_under(node)
				check(bare.is_empty(), "TEXTURED: %s draws every mesh textured: untextured %s" % [said, bare])
				for mesh: Node in meshes:
					var stuff: String = WayMaterial.stuff_of((mesh as MeshInstance3D).material_override)
					var want: Array = [WayMaterial.TIMBER] if mesh.name == "Timber" else [WayMaterial.ROCK, WayMaterial.GRAVEL]
					check(stuff in want, "TEXTURED: %s's %s is drawn as %s: %s" % [said, mesh.name, want, stuff])
	var mouth: Node3D = GroundWayBuilder.mouth(holder, Vector3.ZERO)
	var bare_mouth: Array[String] = WayMaterial.untextured_under(mouth.get_node("Stones"))
	check(bare_mouth.is_empty(), "TEXTURED: a way down's mouth draws every mesh textured: untextured %s" % [bare_mouth])
	print("  TEXTURED: %d meshes of ways over the ground checked" % built)
	holder.queue_free()
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	mesher.ladder(Vector3.ZERO, Vector3(0.0, 3.0, 0.0), 0.6)
	mesher.box(Vector3(2.0, 0.0, 0.0), Vector3(1.0, 0.3, 1.0), "stone")
	check(mesher.timber_mesh() != null and mesher.plain_mesh() != null,
		"TEXTURED: the Mesher keeps a ladder's timber and a stone each in its own surface")
	for path: String in ["res://src/runtime/rooms/ground_way_builder.gd", "res://src/runtime/rooms/room_ways_builder.gd"]:
		var text: String = FileAccess.get_file_as_string(path)
		check(not "StandardMaterial3D.new()" in text and not "plain_material(" in text,
			"TEXTURED: %s makes no flat StandardMaterial3D for a way piece (WayMaterial.plain())" % path)

func mean(values: Array[float]) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1.0)
