# tier: fast
extends "res://tests/test_support.gd"

const CANOPY_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_canopy.gdshader")

var failed: bool = false

func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	materials()
	cone(rng)
	loose_copies()
	side_meshes()
	print("closer_sight_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func materials() -> void:
	var plain: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
	var leaves: ShaderMaterial = Palette.foliage(plain)
	var closer: ShaderMaterial = Palette.foliage(plain, true)
	check(closer.shader == CANOPY_SHADER and closer.get_shader_parameter("from_above") == false,
		"A closing leaf is drawn by the leaves' shader, never opened from above")
	check(is_equal_approx(float(closer.get_shader_parameter("in_the_way")), float(Palette.faded(plain).get_shader_parameter("opacity"))),
		"A closing leaf in the cone keeps what a faded wall shows (%s, %s)" % [closer.get_shader_parameter("in_the_way"), Palette.faded(plain).get_shader_parameter("opacity")])
	check(float(leaves.get_shader_parameter("in_the_way")) == 0.0, "A leaf that closes nothing keeps nothing of itself in the cone")
	check(Palette.foliage(plain, true) == closer and closer != leaves, "Closing leaves of one material share one twin, apart from the plain leaves")
	check(float(Palette.canopy(plain).get_shader_parameter("in_the_way")) == 0.0, "A dark wood's crowns keep their rule")

func cone(rng: RandomNumberGenerator) -> void:
	var kept_closer: int = 0
	var cleared_tree: int = 0
	var cases: int = 0
	var in_prop_cone: int = 0
	for case: int in range(400):
		var scale: float = 1.0 if case % 4 != 0 else rng.randf_range(0.4, 1.0)
		var turn: float = rng.randf_range(0.0, TAU)
		var tilt: float = rng.randf_range(OrbitRig.PITCH_LEAST, OrbitRig.PITCH_MOST)
		var feet := Vector3(rng.randf_range(-300.0, 300.0), rng.randf_range(-10.0, 40.0), rng.randf_range(-300.0, 300.0))
		var figure: Vector3 = SightCone.figure(feet, scale)
		var eye: Vector3 = figure + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * rng.randf_range(12.0, 140.0) * scale
		var radius: float = SightCone.radius(scale, false)
		var props: float = SightCone.Props.radius_for(scale, false)
		var point: Vector3 = figure.lerp(eye, rng.randf_range(0.1, 0.8))
		cases += 1
		if is_equal_approx(SightCone.Props.amount(eye, figure, props, point), 1.0):
			in_prop_cone += 1
		var closer: float = SightCone.left_out(eye, figure, radius, props, point, Palette.FADE_OPACITY)
		if is_equal_approx(1.0 - closer, Palette.FADE_OPACITY):
			kept_closer += 1
		if is_equal_approx(SightCone.left_out(eye, figure, radius, props, point, 0.0), 1.0):
			cleared_tree += 1
	check(in_prop_cone == cases, "Every case is also wholly inside the props' cone (%d of %d)" % [in_prop_cone, cases])
	check(kept_closer == cases, "A closing leaf between the eye and the figure is drawn at the walls' opacity, never left out (%d of %d)" % [kept_closer, cases])
	check(cleared_tree == cases, "A leaf that closes nothing between the eye and the figure is still left out (%d of %d)" % [cleared_tree, cases])

func loose_copies() -> void:
	var plain: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_ROCK)
	var loose: ShaderMaterial = Palette.loose(plain)
	check(loose != plain and loose.get_shader_parameter("stands_free") == true, "A free-standing prop's material is a copy of its own, marked")
	check(plain.get_shader_parameter("stands_free") != true, "What walls are drawn with stays unmarked")
	check(Palette.loose(plain) == loose and Palette.loose(loose) == loose, "One marked copy per material")
	check(Palette.faded(loose).get_shader_parameter("stands_free") == true, "The mark stays on the see-through twin")
	Palette.lay_scan(plain, {"scan_layers": Vector3(1.0, 2.0, 0.0)})
	check(loose.shader == plain.shader and loose.get_shader_parameter("scan_layers") == Vector3(1.0, 2.0, 0.0),
		"A scan laid after the copy was made reaches the copy")
	check(loose.get_shader_parameter("stands_free") == true, "and leaves it marked")
	Palette.lift_scan(plain, ["scan_layers"])
	check(loose.shader == plain.shader and loose.get_shader_parameter("scan_layers") == null, "A scan lifted leaves the copy too")
	var leaves: ShaderMaterial = Palette.foliage(plain)
	check(Palette.loose(leaves) == leaves, "Leaves keep their own rule")
	check(SightCone.Props.free_standing(Vector3(1.0, 3.0, 1.0)), "A pillar stands free")
	check(not SightCone.Props.free_standing(Vector3(4.0, 3.0, 0.4)), "A stretch of wall does not")

func side_meshes() -> void:
	check(SideDraw.shape_of("thicket" + SideDraw.VARIANT + "0" + SideDraw.CLOSING).ends_with(SideDraw.CLOSING),
		"A closing thicket's layer draws a mesh of its own")
	check(SideDraw.shape_of("stone" + SideDraw.CLOSING) == "stone", "A closing stone draws the stone's one mesh")
	var side := SideDraw.new()
	for piece: String in SideDraw.LEAFY:
		if not SideDraw.modelled(piece):
			print("closer_sight_smoke: %s has no model in this checkout, its meshes not checked" % piece)
			continue
		var closing: Mesh = side.mesh_of(piece + SideDraw.VARIANT + str(int(SideDraw.family(piece).get("closed", 0))) + SideDraw.CLOSING)
		var open: Mesh = side.mesh_of(piece + SideDraw.VARIANT + str(int(SideDraw.family(piece).get("closed", 0))))
		check(closing != null and open != null and closing != open, "A closing %s and one that closes nothing are two meshes" % piece)
		check(is_equal_approx(leaf_rule(closing), Palette.FADE_OPACITY), "Every leaf of a closing %s fades as walls do" % piece)
		check(leaf_rule(open) == 0.0, "Every leaf of a %s that closes nothing is left out in the cone" % piece)
	for kind: String in SideDraw.TREES:
		check(leaf_rule(SideDraw.tree_mesh(kind)) == 0.0, "A side's tree %s is left out in the cone" % kind)
	side.free()

static func leaf_rule(mesh: Mesh) -> float:
	var found: float = -1.0
	for surface: int in range(mesh.get_surface_count() if mesh != null else 0):
		var shaded := mesh.surface_get_material(surface) as ShaderMaterial
		if shaded == null or not Palette.is_canopy(shaded.shader):
			continue
		var kept: float = float(shaded.get_shader_parameter("in_the_way"))
		if found >= 0.0 and not is_equal_approx(found, kept):
			return -2.0
		found = kept
	return found
