# tier: capture
extends "res://tests/test_support.gd"

# The distance dial's CPU twin is its shader (FEAT.294): DistanceDial.size_at() at DistanceDial.t_at() gives the size
# distance_dial.gdshaderinc's dial_scale() draws a piece at (spread_at(): across). Rows of flat squares of every class, a room's own and extra ranks,
# stand at rising distances from the figure (focus_point) and are drawn from straight above by the palette's material; each
# square's drawn width, measured in the picture, is its size, against the twin's, at two zooms. Needs a renderer: headless it
# says SKIPPED and passes.
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --display=xvfb ... -- --script res://tests/distance_dial_twin_smoke.gd

const SIDE: float = 10.0
const SPACING: float = 20.0
const COLUMNS: int = 11
## Classes and starts of the rows: a room's own tree, an extra tree, a piece, an extra small stone, a side's line piece (FEAT.296:
## it only gets lower, so from above it keeps its width, DistanceDial.spread_at()).
const ROWS: Array[Vector2] = [Vector2(DistanceDial.TREE, 0.0), Vector2(DistanceDial.TREE, 0.3), Vector2(DistanceDial.PIECE, 0.0),
	Vector2(DistanceDial.STONE, 0.6), Vector2(DistanceDial.LINE, 0.0)]
const BACKGROUND := Color(1.0, 0.0, 1.0)

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		skip("no renderer")
		return
	root.size = Vector2i(1600, 1000)
	var world := Node3D.new()
	root.add_child(world)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var surround := WorldEnvironment.new()
	surround.environment = environment
	world.add_child(surround)
	var square := BoxMesh.new()
	square.size = Vector3(SIDE, 0.1, SIDE)
	var pieces := MultiMesh.new()
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.use_colors = true
	pieces.use_custom_data = true
	pieces.mesh = square
	pieces.instance_count = COLUMNS * ROWS.size()
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = pieces
	batch.material_override = Palette.shade(null, Color(0.2, 0.6, 0.2), 1.0)
	world.add_child(batch)
	for row: int in range(ROWS.size()):
		for column: int in range(COLUMNS):
			var i: int = row * COLUMNS + column
			pieces.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(column * SPACING, 0.0, row * SPACING)))
			pieces.set_instance_color(i, Color.WHITE)
			pieces.set_instance_custom_data(i, DistanceDial.custom(DistanceDial.numbers(), int(ROWS[row].x), ROWS[row].y))
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1000.0 / (1600.0 / ((COLUMNS - 1) * SPACING + SIDE * 2.0))
	world.add_child(camera)
	camera.global_position = Vector3((COLUMNS - 1) * SPACING * 0.5, 50.0, (ROWS.size() - 1) * SPACING * 0.5)
	camera.look_at(camera.global_position + Vector3.DOWN, Vector3.FORWARD)
	camera.current = true
	var dial: Dictionary = DistanceDial.numbers()
	var focus := Vector3(0.0, 0.0, 0.0)
	RenderingServer.global_shader_parameter_set("focus_point", focus)
	RenderingServer.global_shader_parameter_set("dial_reach", DistanceDial.reach(dial))
	RenderingServer.global_shader_parameter_set("dial_grow", DistanceDial.grow(dial))
	var per_unit: float = float(root.size.y) / camera.size
	var worst: float = 0.0
	var wrong: Array[String] = []
	for zoom: float in [0.0, 0.4]:
		RenderingServer.global_shader_parameter_set("dial_zoom", zoom)
		for k: int in range(4):
			await RenderingServer.frame_post_draw
		var picture: Image = root.get_texture().get_image()
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--shot="):
				picture.save_png(argument.trim_prefix("--shot=") + "-zoom%.1f.png" % zoom)
		for i: int in range(pieces.instance_count):
			var at: Vector3 = pieces.get_instance_transform(i).origin
			var data: Color = pieces.get_instance_custom_data(i)
			var twin: float = DistanceDial.spread_at(dial, DistanceDial.t_at(dial, at, focus, zoom), data)
			# Straight down, the picture's right is +x and its top -z.
			var middle := Vector2(picture.get_width() * 0.5 + (at.x - camera.global_position.x) * per_unit,
				picture.get_height() * 0.5 + (at.z - camera.global_position.z) * per_unit)
			var drawn: int = 0
			var reach: int = int(SIDE * 0.75 * per_unit)
			for dx: int in range(-reach, reach + 1):
				var x: int = int(middle.x) + dx
				if x >= 0 and x < picture.get_width() and not same(picture.get_pixel(x, int(middle.y)), BACKGROUND):
					drawn += 1
			var size: float = drawn / (SIDE * per_unit)
			worst = maxf(worst, absf(size - twin))
			if absf(size - twin) > 2.5 / (SIDE * per_unit):
				wrong.append("zoom %.1f piece %d (class %d start %.2f) at %.0f: drawn %.3f, twin %.3f" % [zoom, i, int(data.g), data.r, at.x, size, twin])
	check(wrong.is_empty(), "The shader draws each piece at DistanceDial.size_at()'s size (to %.1f px): %s" % [2.5, wrong.slice(0, 10)])
	print("Distance dial twin: %d pieces at 2 zooms, the worst difference %.3f of a piece's size (%.1f px a unit)" % [pieces.instance_count, worst, per_unit])
	print("Distance dial twin: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.15
