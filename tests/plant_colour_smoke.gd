# tier: fast
extends "res://tests/test_support.gd"

const PLANT: String = "res://assets/props/meshy-trees-1119/Tree_Birch"
const TOY: String = "res://assets/naturekit/tree_default"
const ROCK: String = "res://assets/props/meshy-models-1121/Boulder"
const OWN: Color = Color(0.6, 0.62, 0.26)
const NEAR: float = 0.002
const OAK: String = "trees_1119_broad_oak"
const MALLORN: String = "trees_1119_mallorn"
const OAK_OWN: Color = Color8(109, 116, 51)
const OAK_IN_MIRKWOOD: Color = Color8(54, 71, 46)
const OAK_TOLERANCE: float = 5.0 / 255.0
const MapFillerScript = preload("res://src/runtime/world/map_filler.gd")
const MIRKWOOD: Dictionary = {"palette": "7a8270", "saturation": 0.15}
const LORIEN: Dictionary = {"palette": "b9b291", "saturation": 0.22}

var failed: bool = false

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
	check_calmed(plant)
	check_built()
	check_straw()
	check_light()
	check_mirkwood_oak()
	check_leaf_cards()
	check_lean()
	check_side_lean()
	check_leans_by_region()
	check_side_conifers()
	check_pieces_are_named_right()
	check_scattered_mallorn()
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
	check(same(tint, PlantColours.calmed(Color(str(Palette.TONES["leafsGreen"])))), "a flat toy leaf is its tone, calmed once, in ordinary country")
	var bright: Color = Palette.shade(leaf, Palette.COUNTRY, 1.0).get_shader_parameter("tint")
	var tone: Color = Color(str(Palette.TONES["leafsGreen"]))
	check(same(bright, PlantColours.calmed(Palette.toned(tone, 1.0) * Palette.COUNTRY)), "a flat leaf retains the reduction in a strongly coloured region")
	var bark := StandardMaterial3D.new()
	bark.resource_name = "woodBark"
	var bare: Color = Palette.shade(bark, Palette.COUNTRY).get_shader_parameter("tint")
	check(same(bare, Color(str(Palette.TONES["woodBark"]))), "bark is not calmed")

func check_shared(plant: StandardMaterial3D) -> void:
	var one: ShaderMaterial = Palette.shade(plant, Palette.COUNTRY)
	check(is_same(one, Palette.shade(plant, Palette.COUNTRY)), "two pieces of one plant share a material")
	check(one.shader == Palette.SHADER, "a plant is drawn by the palette's own shader")
	var far: ShaderMaterial = Palette.foliage(one)
	check(far.get_shader_parameter("tint") == one.get_shader_parameter("tint") \
		and far.get_shader_parameter("saturation") == one.get_shader_parameter("saturation"), "a plant's twin has its colours")

func own_share(model: String) -> float:
	var table: Dictionary = TypedRead.dict_of(PlantColours.TABLE.data)
	var group: String = TypedRead.text(PlantColours.models(), PlantColours.model_in(model))
	return TypedRead.num(TypedRead.dict(TypedRead.dict(table, "groups"), group), "share", 0.0)

func chroma(colour: Color) -> float:
	return maxf(colour.r, maxf(colour.g, colour.b)) - minf(colour.r, minf(colour.g, colour.b))

func check_calmed(plant: StandardMaterial3D) -> void:
	var kept: float = PlantColours.VEGETATION
	check(is_equal_approx(kept, 0.92), "living vegetation keeps 92 percent of its neutral colour")
	check(is_equal_approx(PlantColours.share_of(plant), own_share(PLANT + "_smoke.png") * kept), "a plant's own share is calmed once")
	var flowers: StandardMaterial3D = pictured("res://assets/props/meshy-enchanted-forest/Forest_Flowers_Purple_Spikes")
	var bright: float = Palette.shade(flowers, Palette.COUNTRY, 1.0).get_shader_parameter("saturation")
	check(is_equal_approx(bright, kept), "flowers at full regional saturation still take the vegetation reduction")
	var straw: String = "res://assets/props/meshy-generated/Haystack_Pole"
	check(is_equal_approx(PlantColours.share_of(pictured(straw)), own_share(straw + "_smoke.png")), "straw is not living and keeps its share")
	var calm: Color = PlantColours.calmed(OWN)
	check(is_equal_approx(chroma(calm), chroma(OWN) * kept) and is_equal_approx(calm.get_luminance(), OWN.get_luminance()), "calming takes colour and no light")
	check_grass(kept)

func check_grass(kept: float) -> void:
	var spec: Dictionary = CoverPlan.CLUMPS["blades"]
	var foot: Color = spec["foot"]
	var tip: Color = spec["tip"]
	var tint := Color(0.82, 0.95, 0.77)
	var clump: PackedColorArray = CoverSettle.clump_arrays(spec, tint)[Mesh.ARRAY_COLOR]
	check(same(clump[0], PlantColours.calmed(foot) * tint) and same(clump[2], PlantColours.calmed(tip) * tint), "a grass clump is calmed once before its meadow tint")
	var fine: Dictionary = CoverPlan.CLUMPS["fine_grass"]
	var lush: Dictionary = fine.duplicate()
	lush["dry"] = 0.0
	lush["hue"] = 0.0
	var root_colour: Color = lush["foot"]
	for variant: int in range(CoverPlan.VARIANTS.size()):
		var grass: PackedColorArray = CoverSettle.clump_arrays(lush, Color.WHITE, variant)[Mesh.ARRAY_COLOR]
		check(is_equal_approx(chroma(grass[0]) / grass[0].get_luminance(), kept * chroma(root_colour) / root_colour.get_luminance()),
			"fine grass keeps its shade and loses eight percent chroma")

func check_built() -> void:
	for piece: String in ["bush", "m1121_tussock", "m1121_thicket_dense"]:
		var entry: Dictionary = NatureMeshes.making_entry(piece)
		var built := entry.get(NatureMeshes.FieldFoliage.MATERIAL) as StandardMaterial3D
		check(built != null and PlantColours.natural(built), "the built leaves of %s follow the plants' rule" % piece)

func check_straw() -> void:
	check(not PlantColours.takes_dye(pictured("res://assets/props/meshy-generated/Haystack_Pole")), "straw takes no dye over its own colour")
	check(PlantColours.takes_dye(pictured(PLANT)) and PlantColours.takes_dye(pictured(ROCK)), "other pieces take a kind's dye")

func check_light() -> void:
	var mallorn: StandardMaterial3D = pictured("res://assets/house_parts/lorien/mallorn-tree")
	var light: float = PlantColours.light_of(mallorn)
	check(light > 0.0 and light < 1.0, "a mallorn is dimmed by its light: %.2f" % light)
	var near: ShaderMaterial = Palette.shade(mallorn, Palette.COUNTRY)
	var tint: Color = near.get_shader_parameter("tint")
	check(same(tint, Color(light, light, light)), "a plant's light is laid into its tint in ordinary country")
	check(is_equal_approx(PlantColours.light_of(pictured(ROCK)), 1.0), "a piece that is no plant is not dimmed")
	check(Palette.foliage(near).get_shader_parameter("tint") == tint, "a far copy keeps the plant's light")

func check_scattered_mallorn() -> void:
	var tone := RoomTone.new()
	tone.region = "lorien"
	var source: Mesh = TerrainDressing.mesh_for(MALLORN)
	for deep: bool in [false, true]:
		var look: Array = DressingLook.of(tone, MALLORN, deep, Color.WHITE)
		check(look[DressingLook.MATERIAL] == null, "no single material covers a mallorn's bark and leaves")
		var shown: Mesh = look[DressingLook.SHOWN]
		check_eq(shown.get_surface_count(), source.get_surface_count(), "a scattered mallorn keeps its surfaces")
		for surface: int in range(source.get_surface_count()):
			var own := source.surface_get_material(surface) as StandardMaterial3D
			var worn := shown.surface_get_material(surface) as ShaderMaterial
			check(worn != null and worn.get_shader_parameter("source_texture") == own.albedo_texture, "%s of a scattered mallorn wears its own picture" % own.resource_name)
			if not Palette.is_leaves(source, surface):
				continue
			check(Palette.is_canopy(worn.shader), "a scattered mallorn's leaves open for the camera")
			check(is_equal_approx(TypedRead.num_of(worn.get_shader_parameter("alpha_cut")), own.alpha_scissor_threshold), "a scattered mallorn's leaves keep their cut-out")
	var ahead: Mesh = ModelMeshes.leveled(NatureMeshes.from_scene(KitLoad.scene(NatureMeshes.model_path(MALLORN)), NatureMeshes.making_entry(MALLORN)))
	check(ahead.has_meta(Palette.CANOPY_CUTOUT), "a mallorn made ahead of its room is marked as leaves too")
	var crown: Mesh = TreeLeaves.cut(source, true)
	check(crown != null and Palette.is_leaves(crown, 0), "a crown cut from a mallorn is made of its leaves")

func oak_in(region: String, patch: Dictionary) -> Color:
	var tone := RoomTone.new()
	tone.region = region
	var look: Array = Palette.for_room(patch)
	tone.tint = look[0]
	tone.saturation = float(look[1])
	var dressed: Array = DressingLook.of(tone, OAK, false, Color.WHITE)
	var mesh := dressed[DressingLook.SHOWN] as Mesh
	var result := Color.BLACK
	for surface: int in range(mesh.get_surface_count()):
		var pair: Array = look_of_mesh(mesh, surface, dressed[DressingLook.MATERIAL])
		var colour: Color = Palette.drawn(OAK_OWN, pair[0], float(pair[1]))
		if surface == 0:
			result = colour
		else:
			check(same(result, colour), "The oak's bark and leaves share the colour rule for %s" % region)
	return result

func check_mirkwood_oak() -> void:
	var home: Color = oak_in("", {})
	var dark: Color = oak_in("mirkwood", MIRKWOOD)
	var light: float = PlantColours.light_of(pictured("res://assets/props/meshy-trees-1119/Tree_Broad_Oak"))
	var want: Color = Color(OAK_IN_MIRKWOOD.r * light, OAK_IN_MIRKWOOD.g * light, OAK_IN_MIRKWOOD.b * light)
	check(absf(dark.r - want.r) < OAK_TOLERANCE and absf(dark.g - want.g) < OAK_TOLERANCE \
		and absf(dark.b - want.b) < OAK_TOLERANCE, "a broad oak in Mirkwood is 54 71 46 times its light: %s" % (dark * 255.0))
	check(dark.get_luminance() < home.get_luminance() and dark.b / dark.r > home.b / home.r, "a Mirkwood oak is darker and bluer than the one at home: %s against %s" % [dark, home])

func check_leaf_cards() -> void:
	var bark: StandardMaterial3D = pictured(PLANT)
	bark.resource_name = "wood"
	var leaves: StandardMaterial3D = pictured("res://assets/props/leaf-crowns/shared")
	leaves.resource_name = "leaves"
	leaves.set_meta(PlantColours.MODEL, PlantColours.key_of(PLANT))
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.42
	var ordinary: ShaderMaterial = Palette.shade(leaves, Palette.COUNTRY)
	leaves.set_meta(Palette.CANOPY_CUTOUT, true)
	var cards: ShaderMaterial = Palette.shade(leaves, Palette.COUNTRY)
	check(ordinary.shader == Palette.CUTOUT_SHADER and cards.shader == Palette.LEAF_CARDS_SHADER, "Only tagged cutouts open as crowns")
	check(same(seen(leaves, MIRKWOOD), seen(bark, MIRKWOOD)), "A shared atlas keeps the plant's own saturation and light")
	var closer: ShaderMaterial = Palette.foliage(cards, true)
	var high: ShaderMaterial = Palette.canopy(cards)
	for shown: ShaderMaterial in [closer, high, Palette.cut(high, 2.0)]:
		check(shown.shader == Palette.LEAF_CARDS_SHADER and is_equal_approx(float(shown.get_shader_parameter("alpha_cut")), 0.42), "Leaf cards keep their alpha threshold")
		check(shown.get_shader_parameter("source_texture") == leaves.albedo_texture, "Leaf cards keep their atlas")
	check(closer.get_shader_parameter("from_above") == false and is_equal_approx(float(closer.get_shader_parameter("in_the_way")), Palette.FADE_OPACITY),
		"Closing leaves share the line of sight rule")
	check(high.get_shader_parameter("from_above") == true and high != closer, "An overhead canopy has its own opening rule")
	var sample := Image.create_empty(2, 1, false, Image.FORMAT_RGBA8)
	sample.set_pixel(0, 0, Color.GREEN)
	sample.set_pixel(1, 0, Color(1.0, 0.0, 0.0, 0.0))
	var arrays := Array()
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.UP])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([OWN, OWN, OWN])
	var mean: PackedColorArray = WoodCrowns.card_average(arrays, leaves, sample)
	check(mean.size() == 2 and same(mean[0], Color.GREEN * OWN) and same(mean[1], Color(0.7152, 0.7152, 0.7152) * OWN), "Clumps ignore transparent pixels and tint after desaturation")
	leaves.set_meta(WoodCrowns.LEAF_TEXEL, mean)
	for first: String in ["mirkwood", ""]:
		var mesh := ArrayMesh.new()
		for source: StandardMaterial3D in [bark, leaves]:
			GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
			mesh.surface_set_material(mesh.get_surface_count() - 1, source)
		mesh.set_meta(Palette.CANOPY_CUTOUT, true)
		var clump: Mesh = TreeLeaves.cut(mesh, true)
		check(clump != null and clump.surface_get_material(0) == leaves, "A clump cut out of a tree uses just its leaves")
		for region: String in [first, "" if first == "mirkwood" else "mirkwood", first]:
			check_card_region(mesh, region)

func check_card_region(mesh: Mesh, region: String) -> void:
	var view := MapRoomView.new()
	view.kit_tint = Palette.COUNTRY
	view.region = region
	var tone: RoomTone = RoomTone.of_view(view)
	var direct: Mesh = TerrainDressing.canopy_mesh(tone, mesh, false)
	var raised: Mesh = TerrainDressing.canopy_mesh(tone, mesh, true)
	var toned: Mesh = TerrainDressing.toned_mesh(tone, mesh)
	var want: ShaderMaterial = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Palette.COUNTRY * RegionTint.of(region))
	for surface: int in range(mesh.get_surface_count()):
		for shown: Mesh in [direct, raised, toned]:
			var drawn := shown.surface_get_material(surface) as ShaderMaterial
			check(drawn != null and drawn.get_shader_parameter("tint") == want.get_shader_parameter("tint"), "Each surface keeps its tint on visits to %s" % region)
			if shown != toned:
				var shader: Shader = Palette.CANOPY_SHADER if surface == 0 else Palette.LEAF_CARDS_SHADER
				check(drawn != null and drawn.shader == shader and drawn.get_shader_parameter("from_above") == (shown == raised), "Wood and leaves open together")
	var batch := BarrierBatch.new(view, 1)
	RoomHedges.add_hedge_tree(view, batch, mesh, Transform3D.IDENTITY, true, 0)
	RoomHedges.add_hedge_tree(view, batch, mesh, Transform3D(Basis.IDENTITY, Vector3.RIGHT), true, 0)
	check(batch.commit() == 1, "Two hedge trees share a batch")
	var hedge := view.get_child(0) as MultiMeshInstance3D
	check(hedge != null and hedge.material_override == null and hedge.multimesh.mesh == direct and hedge.has_meta("fade_hides"), "A hedge uses both canopy materials and follows the wall")
	view.free()

func check_lean() -> void:
	var plant: StandardMaterial3D = pictured(PLANT)
	var tint: Color = Color(0.8, 0.7, 0.6)
	var wood: Color = Color(str(TreeSpecies.tone({}, "mirkwood", "tint", "ffffff")))
	check(wood != Color.WHITE, "Mirkwood has a tint of its own in the tree trial")
	check(RegionTint.of("mirkwood") == wood, "the region's tint is the one TreeSpecies.tone() gives")
	check(RegionTint.of("") == Color.WHITE and RegionTint.of("bree") == Color.WHITE, "Bree and a room with no region have no tint")
	check(PlantColours.lean(plant, tint, wood) == tint * wood, "a plant standing in Mirkwood takes its tint")
	check(PlantColours.lean(plant, tint, RegionTint.of("bree")) == tint and PlantColours.lean(plant, tint, RegionTint.of("")) == tint, "a plant standing in Bree takes none")
	check(PlantColours.lean(pictured(ROCK), tint, wood) == tint, "a stone in Mirkwood takes none")

func side_posed(draw: SideDraw, mesh_name: String, drawn: String, tree_row: bool, edge: int) -> Dictionary:
	var rows := PackedByteArray()
	rows.resize(SideChunks.ROW_SIZE)
	rows.encode_u16(0, 0)
	rows.encode_u16(2, 1)
	rows.encode_u16(4, edge)
	rows[6] = SideChunks.TREE_ROW if tree_row else 0
	rows.encode_u16(24, 20)
	rows.encode_u16(26, 140)
	rows[28] = 100
	rows[29] = 120
	rows[30] = 60
	var tints: Dictionary = {"mirkwood": RegionTint.factor(MIRKWOOD, "mirkwood")}
	var decoded: Dictionary = {"names": PackedStringArray([mesh_name, "frame"]), "edges": PackedStringArray(["a", "b"]),
		"game_edges": PackedInt32Array([0, 1]), "drawn": PackedStringArray([drawn]), "across": PackedVector3Array([Vector3.RIGHT, Vector3.RIGHT]),
		"rows": rows, "count": 1, "banks": [], "kits": [], "lines": [], "regions": PackedStringArray(["mirkwood", ""]), "tints": tints}
	var posed: Dictionary = SideDraw.pose_chunk(decoded, null, draw.shared_facts(), {})
	draw.make_now(posed)
	return posed

func layer_in(posed: Dictionary, region: bool) -> Dictionary:
	for key: String in posed["layers"]:
		if key.contains(SideDraw.REGION) == region:
			return posed["layers"][key]
	failed = true
	return {}

func tint_of(layer: Dictionary) -> Color:
	var mesh: Mesh = layer.get("mesh")
	var made: ShaderMaterial = mesh.surface_get_material(0) as ShaderMaterial if mesh != null and mesh.get_surface_count() > 0 else null
	if made == null:
		failed = true
		return Color.BLACK
	return made.get_shader_parameter("tint")

func instance_colour(layer: Dictionary) -> Color:
	for part: Vector2i in layer["parts"]:
		var row: PackedFloat32Array = (layer["parts"][part] as Array)[0]
		if TypedRead.flag(layer, "own") or row.size() < 16:
			check(false, "expected instance colour after the side transform")
			return Color.BLACK
		return Color(row[12], row[13], row[14], row[15])
	failed = true
	return Color.BLACK

func leans_like(mirkwood: Color, home: Color, wood: Color) -> bool:
	return home.r > 0.0 and absf(mirkwood.r / home.r - wood.r) < 0.02 and absf(mirkwood.g / home.g - wood.g) < 0.02 \
		and absf(mirkwood.b / home.b - wood.b) < 0.02

func look_of_mesh(mesh: Mesh, surface: int = 0, whole: Material = null) -> Array:
	var made := whole as ShaderMaterial
	if made == null and mesh != null and surface < mesh.get_surface_count():
		made = mesh.surface_get_material(surface) as ShaderMaterial
	if made == null:
		failed = true
		return [Color.BLACK, 0.0]
	return [made.get_shader_parameter("tint"), float(made.get_shader_parameter("saturation"))]

func same_look(a: Array, b: Array) -> bool:
	return same(a[0], b[0]) and absf(float(a[1]) - float(b[1])) < NEAR

func check_side_lean() -> void:
	var patch: Dictionary = MIRKWOOD
	var wood: Color = RegionTint.of("mirkwood")
	var draw := SideDraw.new()
	draw.region_patches = {"mirkwood": patch}
	var tree: String = OAK
	var modelled: String = ""
	for name: String in ["thicket", "tuft"]:
		if SideDraw.modelled(name):
			modelled = name
			break
	check(not modelled.is_empty(), "a modelled tuft or thicket is drawn by the side")
	draw.learn(PackedStringArray([SideDraw.FACT_TREE + tree, tree, modelled, "crown", "post", "cobble"]))
	var facts: Dictionary = draw.shared_facts()
	check(bool((facts[tree] as Dictionary)["plant"]) and bool((facts[modelled] as Dictionary)["plant"]) and bool((facts["crown"] as Dictionary)["plant"]), "a side tree, tuft and crown are learnt as plants")
	check(bool((facts["post"] as Dictionary)["shape"]) and not bool((facts["post"] as Dictionary)["plant"]), "a side post is a drawn piece and no plant")
	var in_mirkwood: Dictionary = layer_in(side_posed(draw, tree, tree, true, 0), true)
	var at_home: Dictionary = layer_in(side_posed(draw, tree, tree, true, 1), false)
	check(not in_mirkwood.is_empty() and not at_home.is_empty(), "a side oak on a Mirkwood edge is a layer of its own, one on a Bree edge is not")
	var filler_mesh: Mesh = MapFillerScript.dressed(tree, "mirkwood", patch, false)
	var tone := RoomTone.new()
	tone.region = "mirkwood"
	var palette: Array = Palette.for_room(patch)
	tone.tint = palette[0]
	tone.saturation = float(palette[1])
	var dressed: Array = DressingLook.of(tone, tree, false, Color.WHITE)
	var mesh := dressed[DressingLook.SHOWN] as Mesh
	if mesh.has_meta(Palette.CANOPY_CUTOUT):
		check(dressed[DressingLook.MATERIAL] == null, "A room uses both oak surfaces")
	for surface: int in range(mesh.get_surface_count()):
		var side: Array = look_of_mesh(in_mirkwood.get("mesh"), surface)
		var filler: Array = look_of_mesh(filler_mesh, surface)
		var room: Array = look_of_mesh(mesh, surface, dressed[DressingLook.MATERIAL])
		check(same_look(side, filler), "a side oak in Mirkwood is the filler's oak in Mirkwood: %s against %s" % [side, filler])
		check(same_look(side, room), "a side oak in Mirkwood is a room's oak in Mirkwood: %s against %s" % [side, room])
		check(not same_look(side, look_of_mesh(at_home.get("mesh"), surface)), "a side oak in Mirkwood is not the one at home")
	var thicket: Dictionary = layer_in(side_posed(draw, modelled, modelled, false, 0), true)
	var source := NatureMeshes.mesh(SideDraw.model_of(modelled)).surface_get_material(0) as StandardMaterial3D
	var want: ShaderMaterial = RegionTint.shade_for(source, patch, "mirkwood")
	check(same_look(look_of_mesh(thicket.get("mesh")), [want.get_shader_parameter("tint"), float(want.get_shader_parameter("saturation"))]), "a side thicket in Mirkwood takes the region's palette and tint")
	var crown_mirkwood: Color = instance_colour(layer_in(side_posed(draw, "crown", "crown", false, 0), false))
	var crown_home: Color = instance_colour(layer_in(side_posed(draw, "crown", "crown", false, 1), false))
	check(leans_like(crown_mirkwood, crown_home, RegionTint.factor(patch, "mirkwood")), "a side crown on a Mirkwood edge carries the region's palette and tint: %s against %s" % [crown_mirkwood, crown_home])
	var timber := HouseScans.shared_for("timber")
	for edge: int in [0, 1]:
		var post := layer_in(side_posed(draw, "post", "post", false, edge), false)
		var post_mesh := post.get("mesh") as Mesh
		check(TypedRead.flag(post, "own") and post.get("material") == null, "the post uses its own material without a region override on edge %d" % edge)
		check(post_mesh != null and post_mesh.get_surface_count() > 0 and post_mesh.surface_get_material(0) == timber, "the post keeps the house timber finish on edge %d" % edge)
	var cobble_mirkwood := instance_colour(layer_in(side_posed(draw, "cobble", "cobble", false, 0), false))
	var cobble_home := instance_colour(layer_in(side_posed(draw, "cobble", "cobble", false, 1), false))
	check(cobble_mirkwood == cobble_home, "a side cobble takes no regional tint: %s against %s" % [cobble_mirkwood, cobble_home])
	check(wood != Color.WHITE and RegionTint.sameness(patch, "mirkwood") != "" and RegionTint.sameness({}, "") == "", "a region of its own look is told from ordinary country")
	var lorien_patch: Dictionary = LORIEN
	check(RegionTint.sameness(lorien_patch, "lorien") != "", "Lorien, with no tint but a palette, is a look of its own")
	check(same(cobble_home, Color8(100, 120, 60)), "a side cobble keeps its original instance colour")
	draw.free()

func check_side_conifers() -> void:
	var map := MapCatalogue.new()
	map.room_table.add({"room_id": "7", "server_id": "321", "map_position_enu": [0, 0, 0]})
	var table := SidePieces.new()
	table.edge_index = {"7:north|": 0, "7:south|8:north": 1, "7:west|": 2, "321:north|": 3, "7:east|": 4}
	var stands: Array[Dictionary] = [
		{"server": "321", "side": "north", "model": "pine"},
		{"server": "321", "side": "south", "model": "fir"},
		{"server": "321", "side": "east", "model": "fir"},
		{"server": "321", "side": "west", "model": "missing"},
		{"server": "7", "side": "north", "model": "pine"},
	]
	var looks: Dictionary[String, Array] = {"0": ["oak", "elm"], "2": ["pine", "fir"]}
	var selected := SideDraw.conifers_of(map.room_table, table, looks, stands)
	check(selected.size() == 2 and selected.get(0) == "pine" and selected.get(4) == "fir", "only known single-room sides with available models get their conifers")
	check(SideDraw.conifers_of(map.room_table, table, {}, stands).is_empty(), "disabled tree swaps leave sides unchanged")
	for slot: int in SideDraw.TREES.size():
		var kind := SideDraw.TREES[slot]
		for pick: int in [-1, 0, 1]:
			var normal := NatureKit.trial_swap(looks, kind, pick)
			check(SideFill.tree_for(looks, selected, 1, slot, pick) == normal, "the shared side keeps its deterministic species")
			var expected := "pine" if kind.begins_with("tree_pine") else normal
			check(SideFill.tree_for(looks, selected, 0, slot, pick) == expected, "only conifer slots change on a named side")

func check_leans_by_region() -> void:
	var map := MapCatalogue.new()
	for id: String in ["101993", "102010", "5", "9", "11"]:
		map.room_table.add({"room_id": id, "map_position_enu": [int(id), 0, 0]})
	var overlay := MapOverlay.new()
	overlay.data["rooms"]["101993"] = {"region": "mirkwood"}
	overlay.data["rooms"]["9"] = {"region": "lorien"}
	overlay.data["rooms"]["11"] = {"region": "dol_guldur"}
	overlay.data["regions"]["mirkwood"] = MIRKWOOD
	overlay.data["regions"]["dol_guldur"] = MIRKWOOD
	overlay.data["regions"]["lorien"] = LORIEN
	var window := MapWindow.new()
	window.overlay = overlay
	var made := SidePieces.new()
	var keys: Array[String] = ["dress:101993:north|102010:south:foot", "5:east|102010:west", "lip:north/5#0", "dress:7:north|8:south:top", "9:east|5:west", "11:east|5:west"]
	made.edges = PackedStringArray(keys)
	made.room_a.resize(keys.size())
	made.room_b.resize(keys.size())
	for at: int in keys.size():
		var rooms_here: PackedStringArray = SidePieces.rooms_of(keys[at])
		made.room_a[at] = rooms_here[0]
		made.room_b[at] = rooms_here[1]
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = made
	draw.attached = window
	var leans: Dictionary = draw.region_leans()
	var regions: PackedStringArray = leans["regions"]
	check(regions.size() == keys.size() and regions[0] == "mirkwood", "a dressing row stands in the region of the room it dresses: %s" % [regions])
	check(regions[1].is_empty() and regions[2].is_empty() and regions[3].is_empty(), "an edge of an ordinary room, or of no known room, has none: %s" % [regions])
	check(regions[4] == "lorien", "an edge in Lorien, which has a palette and no tint, leans: %s" % [regions])
	check(regions[5] == "mirkwood", "two regions of one look share one layer name: %s" % [regions])
	check((leans["tints"] as Dictionary).has("mirkwood") and draw.region_patches.has("lorien") and not draw.region_patches.has("dol_guldur"), "the look of a region goes with its edges")
	check(SideDraw.room_of_edge(map.room_table, keys[0], made.room_a[0], made.room_b[0]) == "101993", "a dressing row belongs to the room it dresses")
	draw.free()
	window.free()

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
