extends SceneTree

# How a slope of a room's ground and the same slope of the land beside it are shaded, drawn off screen with
# the two shaders themselves (terrain.gdshader, world_terrain.gdshader) and read back off the picture: the
# review of 2026-09-30's T6, "two slope-lighting models", a step of brightness along the wandering line
# where a sloping room meets the land. Run inside a virtual display, so nothing opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method forward_plus --script tools/slope_light_probe.gd -- [--out=DIR] [--degrees=15]
#       [--limit=0.02]
#
# (`--rendering-method gl_compatibility --rendering-driver opengl3` for the fallback.) A level piece of each
# ground and, for each of eight ways a slope of --degrees may face, a piece of each tilted that way, all of one
# colour under the open sky's noon (MapLighting.SKIES, the sun where MapLighting puts it), seen from straight
# above. The room's piece is its floor turned; the land's lies flat as the land near the character does and
# takes its slope from the surface's heights, as the land does. For each way it prints how much the slope
# changes the room's brightness and the land's (slope over level, in the picture's own sRGB values) and the
# step between the two, and it exits 1 when a step is over --limit. Without --limit the limit is STEP_LIMITS':
# 2 % up to 30 degrees, 4 % up to 40, where the land's sun normal is capped (SLOPE_SUN_LEAN in
# slope_light.gdshaderinc); a steeper slope is past the cap, its step is printed and never fails the run.
# --out saves the picture.
#
# --cliff (round 8 of the relief reading, docs/current/map-knowledge.md, "The relief reading": "one rock") compares, in place of the room's pieces,
# a CLIFF's rock with the land's rock at the same normal: for each way a facet of a cliff as MapRoomView.build_cliff()
# colours and lights it (the face's material in the tone "cliff", the facet's lit normal, RoomCliffs.cliff_colour()
# at the mean shade of a face, in the Misty Mountains' palette) and a piece of the land in the mountains' rock, on a
# slope of --degrees (40 by default: the steepest normal either takes the sun by, RoomWaysBuilder.LIT_LEAN and
# SLOPE_SUN_LEAN, which is the normal a cliff's facet is lit and shaded by). It prints the cliff over the land for
# each way and exits 1 when one is more than CLIFF_LIMIT off 1 at 40 degrees or less; on a steeper slope the land's
# relief light goes on turning and the cliff's does not, the numbers are printed and never fail the run.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const TerrainShader: Shader = preload("res://src/runtime/world/shaders/terrain.gdshader")
const LandShader: Shader = preload("res://src/runtime/world/shaders/world_terrain_sampled.gdshader")
const WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")

const PIECE: float = 12.0
const PITCH: float = 16.0
## The ways the slopes face: the compass points their normals lean towards (x east, z south).
const FACING: Array[Array] = [
	["north", Vector2(0, -1)], ["north-east", Vector2(1, -1)], ["east", Vector2(1, 0)], ["south-east", Vector2(1, 1)],
	["south", Vector2(0, 1)], ["south-west", Vector2(-1, 1)], ["west", Vector2(-1, 0)], ["north-west", Vector2(-1, -1)],
]
const GROUND := Color(0.42, 0.45, 0.34)
## The largest step allowed, by the slope's degrees: [up to, limit], in rising order; none beyond the last, which is
## the cap of the land's sun normal. Measured on 2026-10-01 with the cap at 40 degrees: 0.38 %, 0.73 % and 2.70 % at
## 15, 30 and 40 on Forward+, 0.45 %, 0.71 % and 2.96 % on Compatibility. tests/terrain_smoke.gd holds these.
const STEP_LIMITS: Array[Array] = [[30.0, 0.02], [40.0, 0.04]]

var camera: Camera3D
var sun: DirectionalLight3D
var environment: Environment
var pieces: Array[Dictionary] = []
var failed: bool = false
## --cliff: how far the cliff's rock may be off the land's at the same normal.
const CLIFF_LIMIT: float = 0.08
var cliff: bool = false

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("slope_light_probe: needs a display (xvfb-run); the headless renderer draws nothing")
		failed = true
		quit(1)
		return
	cliff = HeadlessWorld.flag("cliff")
	var degrees: float = float(HeadlessWorld.argument("degrees", "40" if cliff else "15"))
	var limit: float = float(HeadlessWorld.argument("limit")) if not HeadlessWorld.argument("limit").is_empty() else step_limit(degrees)
	root.size = Vector2i(1280, 800)
	build(degrees)
	for frame: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var out_folder: String = HeadlessWorld.argument("out")
	if not out_folder.is_empty():
		DirAccess.make_dir_recursive_absolute(out_folder)
		image.save_png(out_folder.path_join("slope-light-probe.png"))
	if cliff:
		report_cliff(image, degrees)
	else:
		report(image, degrees, limit)
	quit(1 if failed else 0)

## The largest step a slope of `degrees` may show (STEP_LIMITS), or -1 past the cap, where none is asked.
static func step_limit(degrees: float) -> float:
	for entry: Array in STEP_LIMITS:
		if degrees <= float(entry[0]) + 0.001:
			return float(entry[1])
	return -1.0

func build(degrees: float) -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.1, 0.1, 0.1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = MapLighting.SKIES[SkyRule.OPEN]["ambient_color"]
	environment.ambient_light_energy = float(MapLighting.SKIES[SkyRule.OPEN]["ambient"])
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_color = MapLighting.SKIES[SkyRule.OPEN]["sun_color"]
	sun.light_energy = float(MapLighting.SKIES[SkyRule.OPEN]["sun"]) * RenderPath.sun_gain()
	sun.shadow_enabled = false
	root.add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 96.0
	camera.position = Vector3(0.0, 60.0, 0.0)
	camera.rotation_degrees = Vector3(-90, 0, 0)
	camera.near = 1.0
	camera.far = 200.0
	root.add_child(camera)
	camera.make_current()
	var rise: float = tan(deg_to_rad(degrees))
	# Nine columns: the level pieces, then one for each way; the rooms' pieces in the north row, the land's south.
	for column: int in range(FACING.size() + 1):
		var x: float = (float(column) - float(FACING.size()) * 0.5) * PITCH
		var gradient := Vector2.ZERO
		var name: String = "level"
		if column > 0:
			name = FACING[column - 1][0]
			# The ground falls the way it faces.
			gradient = -(FACING[column - 1][1] as Vector2).normalized() * rise
		if cliff:
			# The facet of a cliff looking that way at the slope asked for (round 9: a cliff leans, and takes the relief
			# light on its own normal as the land does; the renderer lights it by its lit normal, 40 degrees at the
			# most, as the land's sun normal), or a tread of it on the level; and the land's rock on the same slope.
			var way: Vector2 = (FACING[column - 1][1] as Vector2).normalized() if column > 0 else Vector2.ZERO
			var facet := Vector3(way.x * rise, 1.0, way.y * rise).normalized() if column > 0 else Vector3.UP
			pieces.append({"name": name, "room": cliff_piece(Vector3(x, 0.0, -PITCH * 0.5), facet), "land": land_piece(Vector3(x, 0.0, PITCH * 0.5), gradient, land_rock())})
			continue
		pieces.append({"name": name, "room": room_piece(Vector3(x, 0.0, -PITCH * 0.5), gradient), "land": land_piece(Vector3(x, 0.0, PITCH * 0.5), gradient)})

## The land's rock: the mountains' ground in the shipped layers (WorldTerrain.palette_for()), else the land's own.
static func land_rock() -> Color:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	var patch: Dictionary = ((data as Dictionary).get("terrain", {}) as Dictionary).get("MOUNTAINS", {}) if data is Dictionary else {}
	return Color(str(patch.get("ground_color", WorldTerrain.PALETTE["rock_color"])))

## The Misty Mountains' palette and saturation in the shipped layers: [tint, saturation]; ordinary country's without.
static func mountain_palette() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	var region: Dictionary = ((data as Dictionary).get("regions", {}) as Dictionary).get("misty_mountains", {}) if data is Dictionary else {}
	return [Color(str(region.get("palette", Palette.COUNTRY.to_html(false)))), float(region.get("saturation", Palette.SATURATION))]

## A facet of a cliff facing `normal`, laid flat to be seen from above: its light is its lit normal's, as the
## renderer lights a cliff's facet, and its colour MapRoomView.cliff_colour()'s at the mean shade of a face.
func cliff_piece(at: Vector3, normal: Vector3) -> MeshInstance3D:
	var lit: Vector3 = RoomWaysBuilder.lit_normal(normal.normalized())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = PIECE * 0.5
	var corners: Array[Vector3] = [Vector3(-half, 0.0, -half), Vector3(half, 0.0, -half), Vector3(half, 0.0, half), Vector3(-half, 0.0, half)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(lit)
		tool.set_color(RoomCliffs.cliff_colour(RoomCliffs.cliff_shade_mean(), RoomCliffs.relief_normal(normal.normalized()), 1.0, 1.0))
		tool.add_vertex(corners[index])
	var view := MapRoomView.new()
	var palette: Array = mountain_palette()
	view.kit_tint = palette[0]
	view.kit_saturation = palette[1]
	var piece := MeshInstance3D.new()
	piece.mesh = tool.commit()
	piece.material_override = view.face_material(false, true)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = at
	view.free()
	root.add_child(piece)
	return piece

func plane() -> PlaneMesh:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(PIECE, PIECE)
	mesh.subdivide_width = 5
	mesh.subdivide_depth = 5
	return mesh

## A room's floor of grass, turned so that it rises by `gradient` (height per unit east and south).
func room_piece(at: Vector3, gradient: Vector2) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = TerrainShader
	material.set_shader_parameter("ground_color", GROUND)
	material.set_shader_parameter("terrain_type", 0)
	# Its relief is read off UV2, which a plane has none of: nothing but the slope shades it.
	material.set_shader_parameter("relief_in_uv2", true)
	var piece := MeshInstance3D.new()
	piece.mesh = plane()
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var normal := Vector3(-gradient.x, 1.0, -gradient.y).normalized()
	piece.position = at
	if not normal.is_equal_approx(Vector3.UP):
		piece.quaternion = Quaternion(Vector3.UP, normal)
	root.add_child(piece)
	return piece

## A piece of the land in the same colour, over a surface that rises by `gradient` everywhere.
func land_piece(at: Vector3, gradient: Vector2, ground: Color = GROUND) -> MeshInstance3D:
	var cells: int = 32
	var heights := Image.create(cells, cells, false, Image.FORMAT_RF)
	for j: int in range(cells):
		for i: int in range(cells):
			# The texel (i, j) is the cell whose middle is ((i - cells / 2) * 16, (j - cells / 2) * 16).
			heights.set_pixel(i, j, Color(40.0 + gradient.x * (float(i) - cells * 0.5) * 16.0 + gradient.y * (float(j) - cells * 0.5) * 16.0, 0.0, 0.0))
	var material := ShaderMaterial.new()
	material.shader = LandShader
	material.set_shader_parameter("world_height", ImageTexture.create_from_image(heights))
	material.set_shader_parameter("world_box", Vector4(-cells * 0.5, cells * 0.5, cells, cells))
	material.set_shader_parameter("world_origin", Vector2.ZERO)
	material.set_shader_parameter("world_on", 0.0)
	material.set_shader_parameter("world_classes", flat_image(Color(0, 0, 0, 0)))
	material.set_shader_parameter("room_mask", flat_image(Color(0, 0, 0, 0)))
	material.set_shader_parameter("noise_map", flat_image(Color(0.5, 0.5, 0.5, 0.5)))
	material.set_shader_parameter("detail", 0.0)
	material.set_shader_parameter("edge_cells", 0.001)
	material.set_shader_parameter("ring_half", 4096.0)
	material.set_shader_parameter("base", 0.0)
	for name: String in ["grass_color", "meadow_color", "brush_color"]:
		material.set_shader_parameter(name, ground)
	if cliff:
		# The land's rock whatever the slope: its scree and its stone are that colour too.
		for name: String in ["rock_color", "scree_color"]:
			material.set_shader_parameter(name, ground)
	var ambient: Color = environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	var key: Color = sun.light_color.srgb_to_linear() * sun.light_energy
	MapHorizon.apply_light(material, {
		"ambient": Vector3(ambient.r, ambient.g, ambient.b), "sun": Vector3(key.r, key.g, key.b),
		"way": sun.transform.basis.z.normalized(), "split": 0.0,
	}, 1.0)
	var piece := MeshInstance3D.new()
	piece.mesh = plane()
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = at
	piece.extra_cull_margin = 100.0
	root.add_child(piece)
	return piece

func flat_image(colour: Color) -> ImageTexture:
	var image := Image.create(8, 8, true, Image.FORMAT_RGBA8)
	image.fill(colour)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

## The mean of the picture over the middle of a piece, as the picture's own values (sRGB), r + g + b over 3.
func brightness(image: Image, piece: MeshInstance3D) -> float:
	var mean: Color = mean_colour(image, piece)
	return (mean.r + mean.g + mean.b) / 3.0

## The mean colour of the picture over the middle of a piece (sRGB).
func mean_colour(image: Image, piece: MeshInstance3D) -> Color:
	var reach: float = PIECE * 0.3
	var low: Vector2 = camera.unproject_position(piece.position + Vector3(-reach, 0.0, -reach))
	var high: Vector2 = camera.unproject_position(piece.position + Vector3(reach, 0.0, reach))
	var sum := Vector3.ZERO
	var count: int = 0
	for y: int in range(int(minf(low.y, high.y)), int(maxf(low.y, high.y))):
		for x: int in range(int(minf(low.x, high.x)), int(maxf(low.x, high.x))):
			var pixel: Color = image.get_pixel(x, y)
			sum += Vector3(pixel.r, pixel.g, pixel.b)
			count += 1
	sum /= float(maxi(count, 1))
	return Color(sum.x, sum.y, sum.z)

## --cliff: the cliff's rock over the land's rock at the same normal, way by way; each colour of the level pair too,
## which is what the tone "cliff" (NatureKit.ROCK_TONES) is set by.
func report_cliff(image: Image, degrees: float) -> void:
	var level_cliff: Color = mean_colour(image, pieces[0]["room"])
	var level_land: Color = mean_colour(image, pieces[0]["land"])
	print("cliff over land, %s, the land on a slope of %s degrees. Level: cliff (%.3f, %.3f, %.3f), land (%.3f, %.3f, %.3f): by colour %.3f, %.3f, %.3f" % [
		RenderingServer.get_current_rendering_method(), str(degrees), level_cliff.r, level_cliff.g, level_cliff.b, level_land.r, level_land.g, level_land.b,
		level_cliff.r / level_land.r, level_cliff.g / level_land.g, level_cliff.b / level_land.b])
	var worst: float = 0.0
	for index: int in range(pieces.size()):
		var rock: float = brightness(image, pieces[index]["room"])
		var land: float = brightness(image, pieces[index]["land"])
		var ratio: float = rock / land
		worst = maxf(worst, absf(ratio - 1.0))
		print("  facing %-10s cliff %.4f  land %.4f  cliff over land %.3f" % [pieces[index]["name"], rock, land, ratio])
	if degrees > 40.001:
		print("cliff over land: the furthest from 1 is %.1f %% (no limit past 40 degrees, where the land's relief light turns on and a cliff's does not)" % (worst * 100.0))
		return
	print("cliff over land: the furthest from 1 is %.1f %% (limit %.0f %%)" % [worst * 100.0, CLIFF_LIMIT * 100.0])
	if worst > CLIFF_LIMIT:
		failed = true

func report(image: Image, degrees: float, limit: float) -> void:
	var level_room: float = brightness(image, pieces[0]["room"])
	var level_land: float = brightness(image, pieces[0]["land"])
	print("slope light, %s, a slope of %s degrees: level room %.4f, level land %.4f (land over room %+.1f %%)" % [
		RenderingServer.get_current_rendering_method(), str(degrees), level_room, level_land, (level_land / level_room - 1.0) * 100.0])
	var worst: float = 0.0
	for index: int in range(1, pieces.size()):
		var room: float = brightness(image, pieces[index]["room"]) / level_room
		var land: float = brightness(image, pieces[index]["land"]) / level_land
		var step: float = land / room - 1.0
		worst = maxf(worst, absf(step))
		print("  facing %-10s room %.4f  land %.4f  step %+.2f %%" % [pieces[index]["name"], room, land, step * 100.0])
	if limit < 0.0:
		print("slope light: the largest step %.2f %% (no limit past the cap of %s degrees)" % [worst * 100.0, str(STEP_LIMITS[-1][0])])
		return
	print("slope light: the largest step %.2f %% (limit %.2f %%)" % [worst * 100.0, limit * 100.0])
	if worst > limit:
		failed = true
