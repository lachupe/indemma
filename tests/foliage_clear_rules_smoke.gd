# tier: fast
extends "res://tests/test_support.gd"

# The leaves' rule (SightCone.*, sight_cone.gdshaderinc's foliage_amount(); MAPEDIT.877, 882-884), on generated
# cases, no map:
#   - At every tilt the map camera takes (the room view's included, where the palette's sight rule is off), a leaf standing
#     between the eye and the figure's head is left out wholly; a leaf behind the eye, behind the figure (on the line
#     or beside it) or well beside the line is not (FIX.672); out of the figure's eyes nothing is.
#   - Every way a tree or a crown is drawn takes the leaves' material (the canopy shader): the bake's side crowns, limbs and trees
#     and thickets (SideDraw), a wood's trees (TerrainDressing.canopy_mesh()), the leaves of Palette.foliage(). A crown drawn otherwise
#     never opened, and stood over the room at the room view's tilt.
#
#   ./run.sh --headless --script tests/foliage_clear_rules_smoke.gd

const CANOPY_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_canopy.gdshader")

var failed: bool = false

func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 877
	leaves_rule(rng)
	leaves_materials()
	wood_beside(rng)
	bare_wood()
	round_crowns()
	print("Foliage clear rules smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func leaves_rule(rng: RandomNumberGenerator) -> void:
	var missed: int = 0
	var wrongly: int = 0
	var cases: int = 0
	for case: int in range(600):
		var scale: float = 1.0 if case % 4 != 0 else rng.randf_range(0.4, 1.0)
		var turn: float = rng.randf_range(0.0, TAU)
		var tilt: float = rng.randf_range(OrbitRig.PITCH_LEAST, OrbitRig.PITCH_MOST)
		var distance: float = rng.randf_range(12.0, 160.0) * scale
		var feet := Vector3(rng.randf_range(-500.0, 500.0), rng.randf_range(-20.0, 60.0), rng.randf_range(-500.0, 500.0))
		var figure: Vector3 = SightCone.figure(feet, scale)
		var eye: Vector3 = figure + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * distance
		var radius: float = SightCone.radius(scale, false)
		check(is_equal_approx(radius, SightCone.RADIUS * scale), "At tilt %.2f the leaves' rule is on in full" % tilt)
		# The figure: a leaf between the eye and its head, a little over it and anywhere back towards the eye.
		var head: Vector3 = feet + Vector3.UP * 1.8 * scale
		var over: float = (1.0 * scale) / maxf(eye.y - head.y, 0.001)
		for sample: int in range(6):
			var share: float = rng.randf_range(0.2, 1.0 - clampf(over, 0.0, 0.8))
			cases += 1
			if SightCone.amount(eye, figure, radius, head.lerp(eye, share)) < 1.0:
				missed += 1
		# Not left out: behind the eye, anywhere behind the figure (on the line or beside it), well beside the line.
		var line: Vector3 = figure - eye
		var across: Vector3 = line.cross(Vector3.UP).normalized() if absf(line.normalized().y) < 0.99 else Vector3.RIGHT
		var share_off: float = rng.randf_range(0.1, 1.0)
		for point: Vector3 in [eye - line.normalized() * rng.randf_range(0.5, 10.0),
				figure + line.normalized() * rng.randf_range(0.05, 30.0),
				figure + line.normalized() * rng.randf_range(0.05, 30.0) + across * rng.randf_range(0.0, radius),
				eye + line * share_off + across * (radius * (SightCone.AT_EYE + share_off) + rng.randf_range(0.05, 6.0))]:
			if SightCone.amount(eye, figure, radius, point) > 0.0:
				wrongly += 1
	check(missed == 0, "Every leaf between the eye and the figure's head is left out (%d of %d were not)" % [missed, cases])
	check(wrongly == 0, "No leaf behind the eye, behind the figure or well off the line is left out (%d were)" % wrongly)
	var eye := Vector3(0.0, 20.0, 40.0)
	var middle := Vector3(0.0, 0.85, 0.0)
	var lid_radius: float = SightCone.radius(1.0, false)
	var in_front := AABB(Vector3(-3.0, 5.0, 10.0), Vector3(6.0, 4.0, 6.0))
	var behind := AABB(Vector3(-3.0, 0.0, -20.0), Vector3(6.0, 8.0, 6.0))
	var beside := AABB(Vector3(30.0, 0.0, 10.0), Vector3(6.0, 8.0, 6.0))
	check(SightCone.covers_box(eye, middle, lid_radius, in_front), "A lid on the line in front of the figure is covered")
	check(not SightCone.covers_box(eye, middle, lid_radius, behind), "A lid behind the figure is not covered")
	check(not SightCone.covers_box(eye, middle, lid_radius, beside), "A lid beside the line is not covered")
	check(not SightCone.covers_box(eye, middle, 0.0, in_front), "With the rule off no lid is covered")
	check(SightCone.radius(1.0, true) == 0.0, "Out of the figure's eyes no leaf is left out")
	model_aim()
	var cap := AABB(Vector3(-2.0, 0.0, 6.0), Vector3(4.0, 4.0, 4.0))
	check(SightCone.Model.blocks_box(cap, Vector3(0.0, 2.0, 16.0), Vector3.ZERO), "A cap between the camera and the figure blocks sight")
	check(not SightCone.Model.blocks_box(cap, Vector3(20.0, 2.0, 16.0), Vector3(20.0, 0.0, 0.0)), "A cap beside the line does not block sight")
	var mat := ShaderMaterial.new()
	SightCone.Land.cut(mat, true)
	check((mat.get_shader_parameter("cut_width") as Vector3).is_equal_approx(Vector3(SightCone.Land.RADIUS, SightCone.Land.WIDENS, SightCone.Land.PARALLEL_TIMES)), "Land cut sends its width")
	check(is_equal_approx(float(mat.get_shader_parameter("cut_under")), SightCone.Land.DEPTH_LOW), "Land cut low sets DEPTH_LOW")
	check((mat.get_shader_parameter("cut_away") as Vector2).is_equal_approx(Vector2(SightCone.Land.FROM_LOW, SightCone.Land.FULL_LOW)), "Land cut low sets FROM_LOW and FULL_LOW")
	SightCone.Land.cut(mat, false)
	check(is_equal_approx(float(mat.get_shader_parameter("cut_under")), SightCone.Land.DEPTH_HIGH), "Land cut high sets DEPTH_HIGH")
	check((mat.get_shader_parameter("cut_away") as Vector2).is_equal_approx(Vector2(SightCone.Land.FROM_HIGH, SightCone.Land.FULL_HIGH)), "Land cut high sets FROM_HIGH and FULL_HIGH")

func wood_beside(rng: RandomNumberGenerator) -> void:
	var tree := ArrayMesh.new()
	for part: String in ["wood", "leaves"]:
		var box := BoxMesh.new()
		GpuReadback.add_surface(tree, Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
		var own := StandardMaterial3D.new()
		own.resource_name = part
		tree.surface_set_material(tree.get_surface_count() - 1, own)
	var leaves: ShaderMaterial = Palette.foliage(Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE))
	var wood := Palette.crowned(leaves, tree, 0) as ShaderMaterial
	var crown := Palette.crowned(leaves, tree, 1) as ShaderMaterial
	check(wood.shader == CANOPY_SHADER and is_same(wood, Palette.crowned(leaves, tree, 0)), "Wood keeps the canopy shader, in one material")
	check(crown.get_shader_parameter("cone_share") == null and leaves.get_shader_parameter("cone_share") == null, "Leaves keep the whole width of the cone")
	var brown: ShaderMaterial = Palette.foliage(Palette.shade(null, Color(0.5, 0.4, 0.3), 1.0, 0.0, Palette.DETAIL_NONE))
	var other := Palette.crowned(brown, tree, 0) as ShaderMaterial
	check(not is_same(other, wood) and other.get_shader_parameter("tint") == brown.get_shader_parameter("tint"), "Each plant's wood keeps its own colour")
	var given: Variant = wood.get_shader_parameter("cone_share")
	var share: float = float(given) if given != null else 1.0
	var reached: int = 0
	var standing: int = 0
	for case: int in range(200):
		var turn: float = rng.randf_range(0.0, TAU)
		var tilt: float = rng.randf_range(OrbitRig.PITCH_LEAST, OrbitRig.PITCH_MOST)
		var figure: Vector3 = SightCone.figure(Vector3.ZERO)
		var eye: Vector3 = figure + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * rng.randf_range(12.0, 160.0)
		var line: Vector3 = figure - eye
		var across: Vector3 = line.cross(Vector3.UP).normalized()
		var along: float = rng.randf_range(0.2, 0.9)
		var reach: float = SightCone.RADIUS * (SightCone.AT_EYE + along)
		var beside: Vector3 = eye + line * along + across * reach * rng.randf_range(0.5, 0.95)
		if SightCone.amount(eye, figure, SightCone.RADIUS * share, beside) > 0.0:
			reached += 1
		if SightCone.amount(eye, figure, SightCone.RADIUS * share, eye + line * along) < 1.0:
			standing += 1
	check(reached == 0, "A trunk beside the line, inside the leaves' rim, stays whole (%d of 200 were cut)" % reached)
	check(standing == 0, "A trunk on the line to the figure is left out (%d of 200 stood)" % standing)

func bare_wood() -> void:
	var read: int = 0
	var leafy: PackedStringArray = []
	var listed: Dictionary = PlantColours.models()
	for model: String in listed:
		var path: String = "res://assets/props/%s.glb" % model
		if str(listed[model]) != "dead_wood" or not ResourceLoader.exists(path):
			continue
		var scene: Node = (load(path) as PackedScene).instantiate()
		var parts: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		if scene is MeshInstance3D:
			parts.append(scene)
		for part: Node in parts:
			var mesh: Mesh = (part as MeshInstance3D).mesh
			for surface: int in range(mesh.get_surface_count()):
				read += 1
				if Palette.is_leaves(mesh, surface):
					leafy.append(model.get_file())
		scene.free()
	check(read >= 7 and leafy.is_empty(), "Every model listed as dead wood is taken as wood (%d surfaces read, as leaves: %s)" % [read, ", ".join(leafy)])

func model_aim() -> void:
	var feet := Vector3(3.0, 1.5, -2.0)
	var sliver := BoxMesh.new()
	sliver.size = Vector3(1.0, 0.02, 0.02)
	var view := MeshInstance3D.new()
	view.mesh = sliver
	root.add_child(view)
	view.global_position = SightCone.figure(feet) + Vector3(0.0, 0.0, 5.0)
	var from: Vector3 = SightCone.figure(feet) + Vector3(0.0, 0.0, 10.0)
	check(SightCone.Model.covers([view], from, feet), "A model on the line to the figure's one middle covers it")
	view.global_position += Vector3.UP * 0.05
	check(not SightCone.Model.covers([view], from, feet), "A model just over that line does not cover the figure")
	var focus: Vector3 = feet + Vector3.UP * SightCone.FOCUS_OVER
	view.global_position = (from + feet + Vector3.UP * 0.1) * 0.5
	check(SightCone.Model.covers_figure([view], from, focus), "A model over the figure's feet covers it")
	check(SightCone.Model.blocks([view], sliver.get_aabb(), view.global_transform, from, focus), "A model over the figure's feet is in the way")
	view.free()

func leaves_materials() -> void:
	var plain: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
	var leaves: ShaderMaterial = Palette.foliage(plain)
	check(leaves.shader == CANOPY_SHADER and leaves.get_shader_parameter("from_above") == false,
		"Palette.foliage() draws with the canopy shader, never opened from above")
	check(Palette.canopy(plain).get_shader_parameter("from_above") != false, "A dark wood's crowns (Palette.canopy()) still open from above")
	# The bake's side crowns and trees.
	var side := SideDraw.new()
	for piece: String in SideDraw.CANOPY_PIECES:
		var shape: Mesh = side.mesh_of(piece)
		check(shape != null and leaves_drawn(side.canopy_material(shape)), "SideDraw's canopy piece %s is drawn as leaves (MAPEDIT.881)" % piece)
	for kind: String in SideDraw.TREES:
		var tree: Mesh = SideDraw.tree_mesh(kind)
		var all_leaves: bool = tree != null and tree.get_surface_count() > 0
		for surface: int in range(tree.get_surface_count() if tree != null else 0):
			all_leaves = all_leaves and leaves_drawn(tree.surface_get_material(surface))
		check(all_leaves, "SideDraw's tree %s is drawn as leaves" % kind)
	for piece: String in SideDraw.LEAFY:
		var made: Mesh = side.mesh_of(piece)
		var drawn_as_leaves: bool = made == null or not SideDraw.modelled(piece)
		if not drawn_as_leaves:
			drawn_as_leaves = true
			for surface: int in range(made.get_surface_count()):
				var material: ShaderMaterial = made.surface_get_material(surface) as ShaderMaterial
				drawn_as_leaves = drawn_as_leaves and (leaves_drawn(material) or material != null and material.shader == Palette.CUTOUT_SHADER)
		check(drawn_as_leaves, "SideDraw's %s is drawn as leaves" % piece)
	side.free()

# Round crowns (FEAT.382 A, Palette.crowned()): a leaf surface's twin leans its normals out from the surface's middle and keeps
# the leaves' sight rule; wood keeps its own normals; a material that is no leaves' twin is left as it is.
func round_crowns() -> void:
	var mesh := ArrayMesh.new()
	for name: String in ["woodBark", "leafsGreen"]:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 1.0, 1.0) if name == "woodBark" else Vector3(2.0, 1.5, 2.0)
		var arrays: Array = box.get_mesh_arrays()
		var lift: float = 0.5 if name == "woodBark" else 2.0
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(points.size()):
			points[i] += Vector3.UP * lift
		arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var own := StandardMaterial3D.new()
		own.resource_name = name
		mesh.surface_set_material(mesh.get_surface_count() - 1, own)
	var leaves: ShaderMaterial = Palette.foliage(Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE))
	check(not Palette.is_leaves(mesh, 0) and Palette.is_leaves(mesh, 1), "A woodBark surface is wood, a leafsGreen one leaves")
	check((Palette.crowned(leaves, mesh, 0) as ShaderMaterial).get_shader_parameter("crown") == null, "Bark keeps its own normals")
	var crowned := Palette.crowned(leaves, mesh, 1) as ShaderMaterial
	var crown: Vector4 = crowned.get_shader_parameter("crown")
	check(crown.w > 0.0 and crown.w < 1.0, "Leaves lean out from the crown's middle, short of wholly (%.2f)" % crown.w)
	check(crowned.shader == CANOPY_SHADER and crowned.get_shader_parameter("from_above") == false,
		"A round crown keeps the leaves' sight rule (the canopy shader, never opened from above)")
	check(Vector3(crown.x, crown.y, crown.z).is_equal_approx(Vector3(0.0, 2.0, 0.0)),
		"The crown leans from the leaves' own bounds, not the whole mesh's (%s)" % Vector3(crown.x, crown.y, crown.z))
	var before: Dictionary = GpuReadback.count()
	check(Palette.crowned(leaves, mesh, 1) == crowned, "Round crowns of one mesh share one material")
	check(GpuReadback.count() == before, "A crown asked again reads nothing back from the GPU (its surface's bounds kept on the mesh)")
	var plain: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
	check(Palette.crowned(plain, mesh, 1) == plain, "A material that is no leaves' twin is left as it is")

static func leaves_drawn(material: Material) -> bool:
	var shaded := material as ShaderMaterial
	return shaded != null and Palette.is_canopy(shaded.shader)
