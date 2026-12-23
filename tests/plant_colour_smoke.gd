# tier: fast
extends "res://tests/test_support.gd"

const PLANT: String = "res://assets/props/meshy-trees-1119/Tree_Birch"
const TOY: String = "res://assets/naturekit/tree_default"
const ROCK: String = "res://assets/props/meshy-models-1121/Boulder"
const OWN: Color = Color(0.6, 0.62, 0.26)
const NEAR: float = 0.002
const OAK: String = "trees_1119_broad_oak"
const OAK_OWN: Color = Color8(109, 116, 51)
const OAK_IN_MIRKWOOD: Color = Color8(54, 71, 46)
const OAK_TOLERANCE: float = 5.0 / 255.0
const MIRKWOOD: Dictionary = {"palette": "7a8270", "saturation": 0.15}
const LORIEN: Dictionary = {"palette": "b9b291", "saturation": 0.22}

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var plant: StandardMaterial3D = pictured(PLANT)
	var share: float = PlantColours.share_of(plant)
	check(share > Palette.SATURATION, "a birch carries a share of its own colour: %.2f" % share)
	check(PlantColours.natural(pictured(PLANT + "_LOD2")), "a far level of a plant is the same plant")
	check_country(plant, share)
	for patch: Dictionary in [MIRKWOOD, LORIEN]:
		check_region(plant, patch)
	for model: String in [TOY, ROCK]:
		check_unchanged(model)
	check_flat()
	check_shared(plant)
	check_built()
	check_straw()
	check_light()
	check_mirkwood_oak()
	check_lean()
	check_side_lean()
	check_pieces_are_named_right()
	print("Plant colour smoke: %s" % ["FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func pictured(model: String) -> StandardMaterial3D:
	var texture := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	texture.resource_path = "%s_smoke_%d.png" % [model, texture.get_instance_id()]
	var source := StandardMaterial3D.new()
	source.albedo_texture = texture
	return source

func seen(source: StandardMaterial3D, patch: Dictionary) -> Color:
	var look: Array = Palette.for_room(patch)
	var material: ShaderMaterial = Palette.shade(source, look[0], float(look[1]))
	var tint: Color = material.get_shader_parameter("tint")
	return Palette.drawn(OWN, tint, float(material.get_shader_parameter("saturation")))

func same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < NEAR and absf(a.g - b.g) < NEAR and absf(a.b - b.b) < NEAR

func check_country(plant: StandardMaterial3D, share: float) -> void:
	var found: Color = seen(plant, {})
	var light: float = PlantColours.light_of(plant)
	check(same(found, Palette.drawn(OWN, Color(light, light, light), share)), "a plant in ordinary country keeps its own mean colour within its share: %s" % found)

func check_region(plant: StandardMaterial3D, patch: Dictionary) -> void:
	var look: Array = Palette.for_room(patch)
	var light: float = PlantColours.light_of(plant)
	var lean: Color = Palette.relative(look[0]) * Color(light, light, light)
	var share: float = minf(1.0, PlantColours.share_of(plant) * Palette.kept_at(float(look[1])))
	check(same(seen(plant, patch), Palette.drawn(OWN, lean, share)), "a region leans a plant by as much as it differs from ordinary country")

func check_unchanged(model: String) -> void:
	var source: StandardMaterial3D = pictured(model)
	check(not PlantColours.natural(source), "%s is no natural plant" % model)
	for patch: Dictionary in [{}, MIRKWOOD, LORIEN]:
		var look: Array = Palette.for_room(patch)
		check(same(seen(source, patch), Palette.drawn(OWN, look[0], float(look[1]))), "%s keeps the palette's look" % model)

func check_flat() -> void:
	var leaf := StandardMaterial3D.new()
	leaf.resource_name = "leafsGreen"
	var tint: Color = Palette.shade(leaf, Palette.COUNTRY).get_shader_parameter("tint")
	check(same(tint, Color(str(Palette.TONES["leafsGreen"]))), "a flat toy leaf keeps its tone in ordinary country")

func check_shared(plant: StandardMaterial3D) -> void:
	var one: ShaderMaterial = Palette.shade(plant, Palette.COUNTRY)
	check(is_same(one, Palette.shade(plant, Palette.COUNTRY)), "two pieces of one plant share a material")
	check(one.shader == Palette.SHADER, "a plant is drawn by the palette's own shader")
	var far: ShaderMaterial = Palette.foliage(one)
	check(far.get_shader_parameter("tint") == one.get_shader_parameter("tint") \
		and far.get_shader_parameter("saturation") == one.get_shader_parameter("saturation"), "a plant's twin has its colours")

func check_built() -> void:
	for piece: String in ["bush", "m1121_tussock", "m1121_thicket_dense"]:
		var entry: Dictionary = NatureMeshes.making_entry(piece)
		var built := entry.get(NatureMeshes.FieldFoliage.MATERIAL) as StandardMaterial3D
		check(built != null and PlantColours.natural(built), "the built leaves of %s follow the plants' rule" % piece)

func check_straw() -> void:
	check(not PlantColours.takes_dye(pictured("res://assets/props/meshy-generated/Haystack_Pole")), "straw takes no dye over its own colour")
	check(PlantColours.takes_dye(pictured(PLANT)) and PlantColours.takes_dye(pictured(ROCK)), "other pieces take a kind's dye")

func check_light() -> void:
	var mallorn: StandardMaterial3D = pictured("res://assets/props/meshy-trees-1119/Tree_Mallorn")
	var light: float = PlantColours.light_of(mallorn)
	check(light > 0.0 and light < 1.0, "a mallorn is dimmed by its light: %.2f" % light)
	var near: ShaderMaterial = Palette.shade(mallorn, Palette.COUNTRY)
	var tint: Color = near.get_shader_parameter("tint")
	check(same(tint, Color(light, light, light)), "a plant's light is laid into its tint in ordinary country")
	check(is_equal_approx(PlantColours.light_of(pictured(ROCK)), 1.0), "a piece that is no plant is not dimmed")
	check(Palette.foliage(near).get_shader_parameter("tint") == tint, "a far copy keeps the plant's light")

func oak_in(region: String, patch: Dictionary) -> Color:
	var mesh: Mesh = NatureMeshes.mesh(OAK)
	var tone := RoomTone.new()
	tone.region = region
	var look: Array = Palette.for_room(patch)
	tone.tint = look[0]
	tone.saturation = float(look[1])
	var made := DressingLook.material_of(tone, OAK, mesh, true, false, false, Color.WHITE) as ShaderMaterial
	if made == null:
		failed = true
		return Color.BLACK
	return Palette.drawn(OAK_OWN, made.get_shader_parameter("tint"), float(made.get_shader_parameter("saturation")))

func check_mirkwood_oak() -> void:
	var home: Color = oak_in("", {})
	var dark: Color = oak_in("mirkwood", MIRKWOOD)
	var light: float = PlantColours.light_of(pictured("res://assets/props/meshy-trees-1119/Tree_Broad_Oak"))
	var want: Color = Color(OAK_IN_MIRKWOOD.r * light, OAK_IN_MIRKWOOD.g * light, OAK_IN_MIRKWOOD.b * light)
	check(absf(dark.r - want.r) < OAK_TOLERANCE and absf(dark.g - want.g) < OAK_TOLERANCE \
		and absf(dark.b - want.b) < OAK_TOLERANCE, "a broad oak in Mirkwood is 54 71 46 times its light: %s" % (dark * 255.0))
	check(dark.get_luminance() < home.get_luminance() and dark.b / dark.r > home.b / home.r, "a Mirkwood oak is darker and bluer than the one at home: %s against %s" % [dark, home])

func check_lean() -> void:
	var plant: StandardMaterial3D = pictured(PLANT)
	var tint: Color = Color(0.8, 0.7, 0.6)
	var wood: Color = Color(str(TreeSpecies.tone({}, "mirkwood", "tint", "ffffff")))
	check(wood != Color.WHITE, "Mirkwood has a tint of its own in the tree trial")
	check(NatureKit.region_tint("mirkwood") == wood, "the region's tint is the one TreeSpecies.tone() gives")
	check(NatureKit.region_tint("") == Color.WHITE and NatureKit.region_tint("bree") == Color.WHITE, "Bree and a room with no region have no tint")
	check(PlantColours.lean(plant, tint, wood) == tint * wood, "a plant standing in Mirkwood takes its tint")
	check(PlantColours.lean(plant, tint, NatureKit.region_tint("bree")) == tint and PlantColours.lean(plant, tint, NatureKit.region_tint("")) == tint, "a plant standing in Bree takes none")
	check(PlantColours.lean(pictured(ROCK), tint, wood) == tint, "a stone in Mirkwood takes none")

func side_colour(mesh_name: String, plant: bool, lean: Color) -> Color:
	var rows := PackedByteArray()
	rows.resize(SideChunks.ROW_SIZE)
	rows.encode_u16(0, 0)
	rows.encode_u16(2, 1)
	rows.encode_u16(4, 0)
	rows.encode_u16(24, 20)
	rows.encode_u16(26, 140)
	rows[28] = 100
	rows[29] = 120
	rows[30] = 60
	var decoded: Dictionary = {"names": PackedStringArray([mesh_name, "frame"]), "edges": PackedStringArray(["a"]),
		"game_edges": PackedInt32Array([0]), "drawn": PackedStringArray([mesh_name]), "across": PackedVector3Array([Vector3.RIGHT]),
		"rows": rows, "count": 1, "banks": [], "kits": [], "lines": [], "leans": PackedColorArray([lean])}
	var facts: Dictionary = {mesh_name: {"shape": true, "foot": 0.0, "fit": Vector2.ONE, "own": false, "palette": false, "plant": plant}}
	var posed: Dictionary = SideDraw.pose_chunk(decoded, null, facts, {})
	var layer: Dictionary = (posed["layers"] as Dictionary).get(mesh_name, {})
	if layer.is_empty():
		failed = true
		return Color.BLACK
	for part: Vector2i in layer["parts"]:
		var row: PackedFloat32Array = (layer["parts"][part] as Array)[0]
		return Color(row[12], row[13], row[14], row[15])
	failed = true
	return Color.BLACK

func check_side_lean() -> void:
	var wood: Color = NatureKit.region_tint("mirkwood")
	var undergrowth: String = str(SideDraw.UNDERGROWTH[0])
	for mesh_name: String in ["crown", undergrowth]:
		var home: Color = side_colour(mesh_name, true, NatureKit.region_tint("bree"))
		var dark: Color = side_colour(mesh_name, true, wood)
		var stone: Color = side_colour(mesh_name, false, wood)
		check(home.r > 0.0 and absf(dark.r / home.r - wood.r) < 0.02 and absf(dark.g / home.g - wood.g) < 0.02 \
			and absf(dark.b / home.b - wood.b) < 0.02, "a side %s standing in Mirkwood carries its tint: %s against %s" % [mesh_name, dark, home])
		check(stone == home, "a side %s that is no plant takes none in Mirkwood" % mesh_name)

func check_pieces_are_named_right() -> void:
	var lost: Array[String] = []
	for model: String in PlantColours.models():
		var piece: String = ""
		for name: String in ImportedPieces.names():
			if PlantColours.key_of(str(ImportedPieces.value(name, "path", ""))) == model:
				piece = name
				break
		var mesh: Mesh = NatureMeshes.mesh(piece) if not piece.is_empty() else null
		if mesh == null or not PlantColours.natural_mesh(mesh):
			lost.append(model)
	check(lost.is_empty(), "every listed model is drawn by the rule on its installed piece: %s" % [lost])
