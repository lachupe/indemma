class_name Palette
extends RoomPalette

# One place that decides what colour the world is.
#
# Five asset packs, five colour maps, none of them agreeing: mint hedges, lavender rock,
# teal water, orange trunks. Tinting an albedo cannot reconcile them, because multiplying a
# colour can darken a hue but never take it out. Every kit mesh is therefore drawn through
# one shader that pulls a texture towards its own brightness before tinting it, which is
# what lets a region say what colour its part of the world is. The flat-coloured Nature Kit
# is drawn in TONES instead: a colour per kind of material, bark, leaf, moss or stone.
#
# Ordinary country shares one palette, COUNTRY; only places genuinely unlike their
# surroundings have their own.
#
# Materials are shared: rooms that ask for the same treatment get the same material, so a
# whole neighbourhood of one region still batches.

const SHADER: Shader = preload("res://src/runtime/world/shaders/palette.gdshader")
const HOUSE_WALL: Shader = preload("res://src/runtime/houses/shaders/house_wall.gdshader")
const HOUSE_WALL_FADE: Shader = preload("res://src/runtime/houses/shaders/house_wall_fade.gdshader")
const TURF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_turf.gdshader")
const HELD_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_held.gdshader")
const SCAN_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_scan.gdshader")
const SCAN_CUT_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_scan_cut.gdshader")
const CUT_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_cut.gdshader")
const FADE_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_fade.gdshader")
const SHELL_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_shell.gdshader")
const ROCK_SHADER: Shader = preload("res://src/runtime/world/shaders/rock_mass.gdshader")
const CAVE_TOP_SHADER: Shader = preload("res://src/runtime/world/shaders/cave_shell_top.gdshader")
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const CANOPY_CUTOUT: StringName = &"canopy_cutout"
const BUSH_CARDS: StringName = &"bush_cards"
const BUSH_CARDS_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_bush_cards.gdshader")
const LEAF_CARDS_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_leaf_cards.gdshader")
const CANOPY_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_canopy.gdshader")
const BOTH_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_both.gdshader")
## Cut-out cards (a source material with an alpha scissor: the MegaKit's flowering bush, NatureKit "bush_flowering"):
## from both faces, a texel under the source's cut-off left out (shade()).
const CUTOUT_SHADER: Shader = preload("res://src/runtime/world/shaders/palette_cutout.gdshader")

## How much lighter or darker, and warmer or cooler, a piece of a wall or a bank is drawn than the room's own colour
## (MapRoomView.SHADES, the bake's kit walls' shade: SideKitDraw). Five steps, so that the materials stay few and shared.
const WALL_SHADES: Array[Color] = [
	Color(0.9, 0.9, 0.91), Color(0.955, 0.95, 0.93), Color.WHITE,
	Color(1.04, 1.035, 1.01), Color(1.02, 1.035, 1.07),
]

## What colour natural things are, by the names the Nature Kit gives its flat materials.
##
## The kit colours its trees mint and its rocks orange, one flat colour per material, and
## muting those only gave pale mint crowns and pinkish stone. A flat material whose name is
## here is drawn in this colour instead: olive leaves, dark needles, brown bark, grey-brown
## rock. Each is the colour the thing has under COUNTRY; a region with a palette of its own
## leans it by as much as that palette differs, so a Mirkwood oak is darker and a Lorien one
## more golden than the same oak in the Shire. Textured packs are not affected.
const TONES: Dictionary = {
	"leafsGreen": "4c5540",
	"leafsDark": "3b463b",
	"leafsFall": "6a684f",
	"grass": "535c43",
	"woodBark": "54473a",
	"woodBarkDark": "463d35",
	"woodBirch": "8e8b80",
	"wood": "6c5a47",
	"woodDark": "58493b",
	"woodInner": "857661",
	"dirt": "68675f",
	"dirtDark": "57564f",
	# A little cooler and lighter than the rock's dirt, so the kit's grey stone_ rocks read as another stone beside it
	# rather than the same one or a white one (TODO 4.3); 77766f left them the palest thing in a field.
	"stone": "6f6e6a",
	"stoneDark": "62615b",
	"_defaultMat": "807f78",
	"water": "56666a",
	"colorRed": "7a4b40",
	"colorRedDark": "633d35",
	"colorYellow": "978552",
	"colorPurple": "6c6475",
	"colorTan": "8a775d",
	"colorWhite": "a6a499",
	"corn": "978857",
}

## The grain the palette shader lays over a piece; see surface_detail() in palette.gdshaderinc.
## NONE and ROCK are chosen from the source material, the coverings are asked for by MapRoof.
## How deep a stone piece's picture is drawn by parallax (palette.gdshader `relief`), in units.
const WALL_RELIEF: float = 0.18
const DETAIL_NONE: int = 0
const DETAIL_ROCK: int = 1
const DETAIL_THATCH: int = 2
const DETAIL_SHINGLES: int = 3
const DETAIL_SLATE: int = 4
## Flagstones on what faces up -- a stone bridge's deck -- in staggered courses, and the rock's grain on its sides.
## The others lay their courses up a face's height, and a deck is level: "Why is this bridge full white, as if
## lacking texture?"
const DETAIL_PAVING: int = 5
const DETAIL_TIMBER: int = 7
const DETAIL_MASONRY: int = 8
const DETAIL_ASHLAR: int = 9
const DETAIL_RUIN_ASHLAR: int = 10
const DETAIL_ATLAS_PATH: String = "res://assets/render/palette_detail.png"
const DETAIL_ATLAS_TILE: int = 256
const DETAIL_ATLAS_LAYERS: int = 9
static var _detail_array: Texture2DArray = null
## The Nature Kit's flat materials that are stone, and the packs whose colour map is stone, which
## take the rock grain. Everything else -- bark, leaves, timber, cloth -- takes none.
const ROCK_MATERIALS: Array[String] = ["dirt", "dirtDark", "stone", "stoneDark"]
const ROCK_PACKS: Array[String] = ["/cavekit/", "/dungeonkit/"]

static var _materials: Dictionary[String, ShaderMaterial] = {}
## What a twin (faded(), canopy(), both()) takes over from the palette material it copies.
const SHARED_PARAMETERS: Array[String] = ["use_texture", "source_texture", "tint", "saturation", "lift", "detail_kind",
	"use_normal_map", "normal_texture", "normal_depth", "base_roughness", "base_metallic", "course_tile", "course_depth", "stands_free"]
## The see-through twins (faded()), by the source material's instance id and the opacity.
const OVER_COPIES: StringName = &"over_copies"
const OVER_SHADER: StringName = &"over_shader"

static var _faded: Dictionary[String, ShaderMaterial] = {}
const LOOSE: StringName = &"loose"

## How much of a faded wall shows: palette_fade.gdshader's own default.
const FADE_OPACITY: float = 0.24
static var _canopies: Dictionary[String, ShaderMaterial] = {}
static var _both: Dictionary[int, ShaderMaterial] = {}

## A material that draws `source`'s texture in `tint`, at `saturation`.
##
## `tint` is multiplied after desaturation, so a grey tint gives grey rock however green the
## pack's own texture was. Passing white leaves the brightness alone.
##
## `detail` is the grain laid over it, one of the DETAIL_ kinds; left at -1 it follows from the
## source, rock for anything made of stone and nothing otherwise.
static func shade(source: StandardMaterial3D, tint: Color,
		saturation: float = SATURATION, lift: float = 0.0, detail: int = -1) -> ShaderMaterial:
	var share: float = PlantColours.share_of(source, kept_at(saturation), -1.0)
	if share < 0.0:
		return _shaded(source, tint, saturation, lift, detail)
	var dimmed: Color = relative(tint)
	var light: float = PlantColours.light_of(source)
	dimmed = Color(dimmed.r * light, dimmed.g * light, dimmed.b * light, dimmed.a)
	return _shaded(source, dimmed, share, lift, detail)

static func kept_at(saturation: float) -> float:
	return clampf(saturation / SATURATION, 0.0, 1.25)

static func relative(tint: Color) -> Color:
	return Color(tint.r / COUNTRY.r, tint.g / COUNTRY.g, tint.b / COUNTRY.b, tint.a)

static func own_look(source: StandardMaterial3D, tint: Color = Color.WHITE, saturation: float = 1.0) -> Array:
	return [COUNTRY, SATURATION] if PlantColours.natural(source) else [tint, saturation]

static func _shaded(source: StandardMaterial3D, tint: Color, saturation: float, lift: float, detail: int) -> ShaderMaterial:
	var texture: Texture2D = source.albedo_texture if source != null else null
	if detail < 0:
		detail = detail_of(source)
	var base: Color = source.albedo_color if source != null else Color.WHITE
	var bush: bool = texture != null and source.has_meta(BUSH_CARDS)
	if texture == null and source != null and TONES.has(source.resource_name):
		base = toned(Color(str(TONES[source.resource_name])), saturation, base.a, PlantColours.flat_kept(source.resource_name))
	elif bush or (texture == null and source != null):
		var brightness: float = base.r * 0.2126 + base.g * 0.7152 + base.b * 0.0722
		base = Color(brightness, brightness, brightness, base.a).lerp(base, saturation)
	var combined := Color(tint.r * base.r, tint.g * base.g, tint.b * base.b, tint.a * base.a)
	var normal: Texture2D = source.normal_texture if source != null and source.normal_enabled else null
	var rough: float = clampf(source.roughness, 0.15, 1.0) if source != null else 0.94
	var metal: float = clampf(source.metallic, 0.0, 0.85) if source != null else 0.0
	var cut: bool = source != null and texture != null and source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var key: String = "%s|%s|%.3f|%.3f|%d|%s|%.2f|%.2f|%.2f|%s" % [
		texture.resource_path if texture != null else "flat", str(combined), saturation, lift, detail,
		normal.resource_path if normal != null else "", source.normal_scale if normal != null else 0.0,
		rough, metal, str(source.alpha_scissor_threshold) if cut else ""]
	var cards := cut and source.has_meta(CANOPY_CUTOUT)
	var dry: bool = bush and TypedRead.flag_of(source.get_meta(BUSH_CARDS))
	if bush:
		key += "|bush|%s|%s|%d" % [str(tint), dry, texture.get_instance_id()]
	elif cards:
		key += "|leaf_cards"
	if _materials.has(key):
		return _materials[key]
	var material := ShaderMaterial.new()
	if bush:
		material.shader = BUSH_CARDS_SHADER
		material.set_shader_parameter("dry_leaves", dry)
		material.set_shader_parameter("leaf_tint", tint)
	else:
		material.shader = LEAF_CARDS_SHADER if cards else CUTOUT_SHADER if cut else SHADER
	if cards:
		material.set_shader_parameter("from_above", false)
		material.set_shader_parameter("in_the_way", 0.0)
	if cut:
		material.set_shader_parameter("alpha_cut", source.alpha_scissor_threshold)
	material.set_shader_parameter("use_texture", texture != null)
	if texture != null:
		material.set_shader_parameter("source_texture", texture)
	material.set_shader_parameter("tint", combined)
	material.set_shader_parameter("saturation", saturation)
	material.set_shader_parameter("lift", lift)
	material.set_shader_parameter("detail_kind", detail)
	if detail > DETAIL_NONE:
		ensure_detail_array()
	material.set_shader_parameter("use_normal_map", normal != null)
	if normal != null:
		material.set_shader_parameter("normal_texture", normal)
		material.set_shader_parameter("normal_depth", source.normal_scale)
	material.set_shader_parameter("base_roughness", rough)
	material.set_shader_parameter("base_metallic", metal)
	_materials[key] = material
	return material

## `material` with the parallax of the kit's own painted stone (palette.gdshader `relief`). Not on the cave and dungeon kits, whose picture is a strip of flat
## colours with no relief to read.
static func with_relief(material: ShaderMaterial) -> ShaderMaterial:
	var picture: Texture2D = material.get_shader_parameter("source_texture")
	if material.shader != SHADER or picture == null:
		return material
	for pack: String in ROCK_PACKS:
		if pack in picture.resource_path:
			return material
	material.set_shader_parameter("relief", WALL_RELIEF)
	return material

static func coursed_over(material: ShaderMaterial, tile: Vector4, depth: Vector3) -> ShaderMaterial:
	var key: String = "course|%d|%s|%s" % [material.get_instance_id(), tile, depth]
	if not _materials.has(key):
		var copy := material.duplicate() as ShaderMaterial
		copy.set_shader_parameter("course_tile", tile)
		copy.set_shader_parameter("course_depth", depth)
		_materials[key] = copy
	return _materials[key]

static func marked(name: StringName) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for key: Variant in _materials:
		if _materials[key].has_meta(name):
			found.append(_materials[key])
	return found

static func lay_scan(material: ShaderMaterial, values: Dictionary[String, Variant]) -> void:
	for held: ShaderMaterial in _with_loose(material):
		_scan(held, SCAN_SHADER, values)
		for twin_cut: ShaderMaterial in _cuts_of(held):
			_scan(twin_cut, SCAN_CUT_SHADER, values)

static func lift_scan(material: ShaderMaterial, pictures: Array) -> void:
	var none: Dictionary[String, Variant] = {}
	for name: String in pictures:
		none[name] = null
	for held: ShaderMaterial in _with_loose(material):
		_scan(held, SHADER, none)
		for twin_cut: ShaderMaterial in _cuts_of(held):
			_scan(twin_cut, CUT_SHADER, none)

static func _with_loose(material: ShaderMaterial) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = [material]
	var copy: ShaderMaterial = _faded.get(loose_key(material))
	if copy != null:
		found.append(copy)
	return found

static func _cuts_of(material: ShaderMaterial) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	var cuts_of: String = "cut|%d|" % material.get_instance_id()
	for key: String in _faded:
		if key.begins_with(cuts_of):
			found.append(_faded[key])
	return found

static func _scan(material: ShaderMaterial, shader: Shader, values: Dictionary[String, Variant]) -> void:
	material.shader = shader
	for name: String in values:
		material.set_shader_parameter(name, values[name])

## What the palette's shader makes of a texel (palette_albedo()): pulled towards its own brightness, then tinted. In
## sRGB, as every colour here. Linear in the texel, so the mean of a texture drawn is this of the texture's mean.
static func drawn(texel: Color, tint: Color, saturation: float) -> Color:
	var brightness: float = texel.r * 0.2126 + texel.g * 0.7152 + texel.b * 0.0722
	var muted: Color = Color(brightness, brightness, brightness).lerp(texel, saturation)
	return Color(muted.r * tint.r, muted.g * tint.g, muted.b * tint.b, 1.0)

## The mean colour of a mesh's texture where the mesh shows it: every triangle of `surface` read at the middle of its
## texture coordinates and weighed by its area; its flat colour where it has no texture. Remembered on the mesh.
static func mean_colour(mesh: Mesh, surface: int = 0) -> Color:
	if mesh == null or surface >= mesh.get_surface_count():
		return Color.WHITE
	var name: String = "mean_colour_%d" % surface
	if mesh.has_meta(name):
		return mesh.get_meta(name)
	var source := mesh.surface_get_material(surface) as StandardMaterial3D
	var found: Color = source.albedo_color if source != null else Color.WHITE
	var image: Image = GpuReadback.image(source.albedo_texture) if source != null and source.albedo_texture != null else null
	var arrays: Array = GpuReadback.arrays(mesh, surface)
	if image != null and not image.is_empty() and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		if image.is_compressed():
			image.decompress()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		var sum := Vector3.ZERO
		var total: float = 0.0
		var size := Vector2i(image.get_width(), image.get_height())
		for t: int in range(0, order.size() - 2, 3):
			var a: Vector3 = points[order[t]]
			var area: float = (points[order[t + 1]] - a).cross(points[order[t + 2]] - a).length()
			var uv: Vector2 = (uvs[order[t]] + uvs[order[t + 1]] + uvs[order[t + 2]]) / 3.0
			var texel: Color = image.get_pixel(clampi(int(fposmod(uv.x, 1.0) * size.x), 0, size.x - 1), clampi(int(fposmod(uv.y, 1.0) * size.y), 0, size.y - 1))
			sum += Vector3(texel.r, texel.g, texel.b) * area
			total += area
		if total > 0.0:
			found = Color(sum.x / total, sum.y / total, sum.z / total)
	mesh.set_meta(name, found)
	return found

## A material that draws `surface` of `mesh` in `colour` on the mean: its texture's light and dark only, none of its
## own hue, lifted or lowered so that its mean is `colour`. What makes a piece of another pack the same rock as the
## wall it stands in (MapRoomView.wall_rock()): a tint of the room's rock over each pack's own colours leaves two
## rocks, each pack's hue showing through at the room's saturation.
static func as_colour(mesh: Mesh, surface: int, colour: Color, detail: int = -1) -> ShaderMaterial:
	var source := mesh.surface_get_material(surface) as StandardMaterial3D
	var mean: Color = mean_colour(mesh, surface)
	var base: Color = source.albedo_color if source != null else Color.WHITE
	var textured: bool = source != null and source.albedo_texture != null
	var brightness: float = maxf(mean.r * 0.2126 + mean.g * 0.7152 + mean.b * 0.0722, 0.02) if textured else 1.0
	if not textured:
		# shade() mutes a flat colour itself, to its own brightness at saturation 0, and multiplies it in.
		brightness = maxf(base.r * 0.2126 + base.g * 0.7152 + base.b * 0.0722, 0.02)
		return _shaded(source, Color(colour.r / brightness, colour.g / brightness, colour.b / brightness), 0.0, 0.0, detail)
	return _shaded(source, Color(colour.r / (brightness * maxf(base.r, 0.02)), colour.g / (brightness * maxf(base.g, 0.02)),
		colour.b / (brightness * maxf(base.b, 0.02))), 0.0, 0.0, detail)

## Which grain a source material takes when nothing asks for one: rock for the Nature Kit's
## stone and earth and for the cave and dungeon kits, whose colour map is all stone.
static func detail_of(source: StandardMaterial3D) -> int:
	if source == null:
		return DETAIL_NONE
	if source.has_meta("detail"):
		return TypedRead.int_val(source.get_meta("detail"))
	if source.albedo_texture != null:
		var path: String = source.albedo_texture.resource_path
		for pack: String in ROCK_PACKS:
			if pack in path:
				return DETAIL_ROCK
		return DETAIL_NONE
	return DETAIL_ROCK if source.resource_name in ROCK_MATERIALS else DETAIL_NONE


static func ensure_detail_array() -> void:
	if _detail_array != null:
		return
	var image: Image = null
	var tex := ResourceLoader.load(DETAIL_ATLAS_PATH) as Texture2D
	if tex != null:
		image = tex.get_image()
	if image == null:
		image = Image.load_from_file(ProjectSettings.globalize_path(DETAIL_ATLAS_PATH))
	if image == null or image.is_empty():
		return
	if image.is_compressed():
		image.decompress()
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	var slices: Array[Image] = []
	for layer: int in range(DETAIL_ATLAS_LAYERS):
		var slice: Image = image.get_region(Rect2i(0, layer * DETAIL_ATLAS_TILE, DETAIL_ATLAS_TILE, DETAIL_ATLAS_TILE))
		slice.generate_mipmaps()
		slices.append(slice)
	var array := Texture2DArray.new()
	if array.create_from_images(slices) != OK:
		return
	_detail_array = array
	RenderingServer.global_shader_parameter_set(&"palette_detail", _detail_array)

## A tone as the base a tint then multiplies: divided by COUNTRY, so that ordinary country's
## palette gives the tone itself, and pulled towards its own brightness as much further as the
## region's saturation is below the default -- Mirkwood's leaves are greyer as well as darker.
static func toned(tone: Color, saturation: float, alpha: float = 1.0, share: float = 1.0) -> Color:
	var brightness: float = tone.r * 0.2126 + tone.g * 0.7152 + tone.b * 0.0722
	var kept: float = kept_at(saturation) * share
	var muted: Color = Color(brightness, brightness, brightness).lerp(tone, kept)
	return relative(Color(muted.r, muted.g, muted.b, alpha))

## The see-through twin of a palette material, for a wall between the camera and the room, at
## `opacity`: a wall's FADE_OPACITY, or less for the deck of a bridge over the character
## (WallFade.update_bridge()). One per material and opacity, shared.
##
## Its own shader rather than an alpha on this one: a spatial shader that writes ALPHA is
## compiled into the transparent pass whether or not anything is actually transparent, and
## every wall and tree in the world is drawn with this.
static func fades(material: ShaderMaterial) -> bool:
	return material != null and material.shader in [SHADER, SCAN_SHADER, ROCK_SHADER, CAVE_TOP_SHADER, HOUSE_WALL]

const TWIN_OF := &"twin_of"
const TWIN_VALUES := &"twin_values"
const TWINS := &"worn_twins"
const DECLARED := &"declared_uniforms"
const STOREY_UNCUT: float = 1.0e6

class Twins:
	extends RefCounted
	var owner: int = 0
	var copies: Dictionary[String, WeakRef] = {}
	var sweep_at: int = 16

static func with_values(material: ShaderMaterial, values: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var root: ShaderMaterial = root_of(material)
	var uniforms: Dictionary[StringName, bool] = uniforms_of(root.shader)
	if wears(material, values, uniforms):
		return material
	var merged: Dictionary[StringName, Variant] = {}
	if material.has_meta(TWIN_VALUES):
		merged.assign(values_of(material))
	merged.merge(values, true)
	var kept: Dictionary[StringName, Variant] = {}
	for parameter: StringName in uniforms:
		if merged.get(parameter) != null:
			kept[parameter] = merged[parameter]
	if kept.is_empty():
		return root
	var twins: Twins = twins_of(root)
	var key: String = var_to_str(kept)
	var held: WeakRef = twins.copies.get(key)
	var found: ShaderMaterial = null
	if held != null:
		found = held.get_ref()
	if found != null:
		return found
	var copy := root.duplicate() as ShaderMaterial
	for parameter: StringName in kept:
		copy.set_shader_parameter(parameter, kept[parameter])
	copy.set_meta(TWINS, null)
	copy.set_meta(TWIN_OF, root)
	copy.set_meta(TWIN_VALUES, kept)
	if twins.copies.size() >= twins.sweep_at:
		_drop_unused_twins(twins)
	twins.copies[key] = weakref(copy)
	return copy

static func twins_of(root: ShaderMaterial) -> Twins:
	if root.has_meta(TWINS):
		var held: Twins = root.get_meta(TWINS)
		if held.owner == root.get_instance_id():
			return held
	var made := Twins.new()
	made.owner = root.get_instance_id()
	root.set_meta(TWINS, made)
	return made

static func uniforms_of(shader: Shader) -> Dictionary[StringName, bool]:
	if not shader.has_meta(DECLARED):
		var names: Dictionary[StringName, bool] = {}
		for property: Dictionary in shader.get_shader_uniform_list():
			var parameter: StringName = property["name"]
			names[parameter] = true
		shader.set_meta(DECLARED, names)
	var known: Dictionary[StringName, bool] = shader.get_meta(DECLARED)
	return known

static func wears(material: ShaderMaterial, values: Dictionary[StringName, Variant], uniforms: Dictionary[StringName, bool]) -> bool:
	var present: Dictionary = {}
	if material.has_meta(TWIN_VALUES):
		present = material.get_meta(TWIN_VALUES)
	for parameter: StringName in values:
		if not uniforms.has(parameter):
			continue
		var wanted: Variant = values[parameter]
		var worn: Variant = present.get(parameter)
		if typeof(wanted) != typeof(worn) or wanted != worn:
			return false
	return true

static func wear(piece: GeometryInstance3D, material: Material) -> void:
	if piece.material_override != material:
		piece.material_override = material

static func _drop_unused_twins(twins: Twins) -> void:
	for key: String in twins.copies.keys():
		if twins.copies[key].get_ref() == null:
			twins.copies.erase(key)
	twins.sweep_at = maxi(16, twins.copies.size() * 2)

static func cut_fade(mat: Material, cut_y: float) -> Material:
	var shaded := mat as ShaderMaterial
	if shaded == null or shaded.shader not in [FADE_SHADER, HOUSE_WALL_FADE]:
		return mat
	return with_values(shaded, {&"cut_y": cut_y if cut_y < STOREY_UNCUT * 0.5 else null})

static func values_of(twinned: ShaderMaterial) -> Dictionary[StringName, Variant]:
	var values: Dictionary[StringName, Variant] = {}
	var held: Dictionary = twinned.get_meta(TWIN_VALUES)
	values.assign(held)
	return values

static func root_of(material: ShaderMaterial) -> ShaderMaterial:
	var root: ShaderMaterial = material.get_meta(TWIN_OF, material)
	return root

static func twin(material: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	var copy := ShaderMaterial.new()
	copy.shader = shader
	for name: String in SHARED_PARAMETERS:
		copy.set_shader_parameter(name, material.get_shader_parameter(name))
	return copy

static func loose(material: ShaderMaterial) -> ShaderMaterial:
	if material == null or not is_palette(material.shader) or is_canopy(material.shader) or material.has_meta(LOOSE):
		return material
	var key: String = loose_key(material)
	if not _faded.has(key):
		var copy: ShaderMaterial = material.duplicate() as ShaderMaterial
		if copy.has_meta(OVER_COPIES):
			copy.remove_meta(OVER_COPIES)
		copy.set_shader_parameter("stands_free", true)
		copy.set_meta(LOOSE, true)
		_faded[key] = copy
	return _faded[key]

static func loose_key(material: ShaderMaterial) -> String:
	return "loose|%d" % material.get_instance_id()

static func loosen(mesh: Mesh) -> void:
	for surface: int in range(mesh.get_surface_count()):
		var own := mesh.surface_get_material(surface) as ShaderMaterial
		if own != null:
			mesh.surface_set_material(surface, loose(own))

static func over_shader(material: ShaderMaterial) -> Shader:
	if material.shader == RELIEF_SHADER or material.shader == TURF_SHADER:
		return material.shader
	if not material.has_meta(OVER_SHADER):
		return null
	var over: Shader = material.get_meta(OVER_SHADER)
	return over

static func lies_over(material: ShaderMaterial) -> bool:
	return fades(material) or (material != null and over_shader(material) != null)

static func follow(material: ShaderMaterial) -> void:
	for copy: ShaderMaterial in TypedRead.arr_of(material.get_meta(OVER_COPIES, [])):
		for property: Dictionary in copy.shader.get_shader_uniform_list():
			var parameter: StringName = property["name"]
			if parameter != &"over_head":
				copy.set_shader_parameter(parameter, material.get_shader_parameter(parameter))

static func faded(material: ShaderMaterial, opacity: float = FADE_OPACITY) -> ShaderMaterial:
	if material.has_meta(TWIN_OF):
		return with_values(faded(root_of(material), opacity), values_of(material))
	if material.shader == HOUSE_WALL_FADE:
		return material
	var key: String = "%d|%.3f" % [material.get_instance_id(), opacity]
	if _faded.has(key):
		return _faded[key]
	var copy: ShaderMaterial
	var over: Shader = over_shader(material)
	if over != null:
		copy = material.duplicate() as ShaderMaterial
		copy.shader = over
		copy.set_shader_parameter("over_head", opacity)
		if copy.has_meta(OVER_COPIES):
			copy.remove_meta(OVER_COPIES)
		var copies := TypedRead.arr_of(material.get_meta(OVER_COPIES, []))
		copies.append(copy)
		material.set_meta(OVER_COPIES, copies)
		_faded[key] = copy
		return copy
	if material.shader == HOUSE_WALL:
		copy = ShaderMaterial.new()
		copy.shader = HOUSE_WALL_FADE
		for property: Dictionary in HOUSE_WALL.get_shader_uniform_list():
			var parameter: StringName = property["name"]
			var value: Variant = material.get_shader_parameter(parameter)
			if parameter != &"cut_y" and value != null:
				copy.set_shader_parameter(parameter, value)
	else:
		copy = twin(material, FADE_SHADER)
	copy.set_shader_parameter("opacity", opacity)
	_faded[key] = copy
	return copy

static func shelled(material: ShaderMaterial, opacity: float = FADE_OPACITY) -> ShaderMaterial:
	if material.has_meta(TWIN_OF):
		return with_values(shelled(root_of(material), opacity), values_of(material))
	if material.shader == HOUSE_WALL:
		return faded(material, opacity)
	var key: String = "shell|%d|%.3f" % [material.get_instance_id(), opacity]
	if _faded.has(key):
		return _faded[key]
	var copy: ShaderMaterial = twin(material, SHELL_SHADER)
	copy.set_shader_parameter("opacity", opacity)
	_faded[key] = copy
	return copy

static func cuts(material: ShaderMaterial) -> bool:
	return material != null and material.shader != null and (
		is_palette(material.shader) or material.shader in [ROCK_SHADER, CAVE_TOP_SHADER, HOUSE_WALL]
		or material.shader.resource_path.ends_with("way_piece.gdshader")
	)

static func cut(material: ShaderMaterial, cut_y: float) -> ShaderMaterial:
	if material.has_meta(TWIN_OF):
		var values: Dictionary[StringName, Variant] = values_of(material)
		values.erase(&"cut_y")
		return with_values(cut(root_of(material), cut_y), values)
	var key: String = "cut|%d|%.3f" % [material.get_instance_id(), cut_y]
	if _faded.has(key):
		return _faded[key]
	var whole: bool = material.shader in [HOUSE_WALL, SCAN_SHADER] or _cards(material.shader)
	var copy: ShaderMaterial = (material.duplicate() as ShaderMaterial) if whole else twin(material, CUT_SHADER)
	if material.shader == SCAN_SHADER:
		copy.shader = SCAN_CUT_SHADER
	if material.shader == SHADER:
		copy.set_shader_parameter("relief", material.get_shader_parameter("relief"))
	copy.set_shader_parameter("cut_y", cut_y)
	_faded[key] = copy
	return copy

static func canopy(material: ShaderMaterial, from_above: bool = true) -> ShaderMaterial:
	return leaf_twin(material, from_above, 0.0)

static func foliage(material: ShaderMaterial, closes: bool = false) -> ShaderMaterial:
	return leaf_twin(material, false, FADE_OPACITY if closes else 0.0) if material.shader == SHADER or _cards(material.shader) else material

static func leaf_twin(material: ShaderMaterial, from_above: bool, in_the_way: float) -> ShaderMaterial:
	var key: String = "%d|%s|%.3f" % [material.get_instance_id(), from_above, in_the_way]
	if _canopies.has(key):
		return _canopies[key]
	var copy: ShaderMaterial = material.duplicate() as ShaderMaterial if _cards(material.shader) else twin(material, CANOPY_SHADER)
	copy.set_shader_parameter("from_above", from_above)
	copy.set_shader_parameter("in_the_way", in_the_way)
	_canopies[key] = copy
	return copy

## How far a crown's leaf normals lean out from its middle (palette.gdshaderinc crown_vertex(); FEAT.382 A): enough to light
## the crown as one rounded mass, short of 1 so the leaves keep some grain.
const CROWN_ROUNDNESS: float = 0.55
## A source surface named so is wood, not leaves: it keeps its own normals and takes no light through it (the Nature Kit's
## woodBark, woodBarkDark, woodBirch; a model's trunk or log).
const NOT_LEAVES: Array[String] = ["wood", "bark", "trunk", "log", "stem", "branch", "_defaultmat"]

## Whether surface `surface` of `mesh` holds leaves rather than wood: wood by its material's name (NOT_LEAVES), or because the
## colour table lists its model as wood (PlantColours.wood(): a dead tree is one surface under any name). An unnamed one is
## otherwise taken as leaves: a bush or a clump of leaves is one surface.
static func is_leaves(mesh: Mesh, surface: int) -> bool:
	var own: Material = mesh.surface_get_material(surface) if mesh != null and surface < mesh.get_surface_count() else null
	var name: String = own.resource_name.to_lower() if own != null else ""
	for word: String in NOT_LEAVES:
		if word in name:
			return false
	return not PlantColours.wood(own as StandardMaterial3D)

## `material` as the leaves of surface `surface` of `mesh` (FEAT.382 A): a leaves' or crowns' twin (canopy(), foliage()) whose
## normals lean out from the middle of that surface's bounds, so the crown lights as one rounded mass, and whose leaves let a
## little sun through (palette_canopy.gdshader's backlight). Wood (is_leaves()) keeps its own normals and takes the cone at
## a prop's width; any other material comes back as it is.
## One per material and crown middle, shared, so the trees of a kind still batch.
static func crowned(material: Material, mesh: Mesh, surface: int) -> Material:
	var twin := material as ShaderMaterial
	if twin == null or twin.shader != CANOPY_SHADER or mesh == null:
		return material
	if not is_leaves(mesh, surface):
		return _woody(twin)
	var box: AABB = GpuReadback.surface_box(mesh, surface)
	var middle: Vector3 = box.get_center()
	# Kept on the twin it copies, by the crown's middle.
	var key := StringName(("crowned_%d" % hash("%.3f|%.3f|%.3f" % [middle.x, middle.y, middle.z])).replace("-", "m"))
	if twin.has_meta(key):
		return twin.get_meta(key)
	var copy := twin.duplicate() as ShaderMaterial
	for kept: StringName in copy.get_meta_list():
		if str(kept).begins_with("crowned_"):
			copy.remove_meta(kept)
	copy.set_shader_parameter("crown", Vector4(middle.x, middle.y, middle.z, CROWN_ROUNDNESS))
	if mesh.get_surface_count() == 1:
		# One surface for trunk and leaves (a kit tree; a bush loses only its foot's lean): whole from the middle up, none in the
		# lowest quarter.
		copy.set_shader_parameter("crown_floor", Vector2(middle.y, box.position.y + box.size.y * 0.25))
	twin.set_meta(key, copy)
	return copy

static func _woody(leaves: ShaderMaterial) -> ShaderMaterial:
	var key: String = "%d|wood" % leaves.get_instance_id()
	if _canopies.has(key):
		return _canopies[key]
	var copy := leaves.duplicate() as ShaderMaterial
	copy.set_shader_parameter("cone_share", SightCone.Props.RADIUS / SightCone.RADIUS)
	_canopies[key] = copy
	return copy

static func both(material: ShaderMaterial) -> ShaderMaterial:
	var key: int = material.get_instance_id()
	if _both.has(key):
		return _both[key]
	var copy: ShaderMaterial = twin(material, BOTH_SHADER)
	_both[key] = copy
	return copy

static func opens(material: ShaderMaterial) -> bool:
	return material != null and material.shader in [SHADER, BOTH_SHADER, SCAN_SHADER]

static func opened(material: ShaderMaterial, plate_top: float) -> ShaderMaterial:
	var key: String = "open|%d|%.3f" % [material.get_instance_id(), plate_top]
	if _faded.has(key):
		return _faded[key]
	var copy: ShaderMaterial = twin(material, BOTH_SHADER)
	copy.set_shader_parameter("opens", true)
	copy.set_shader_parameter("plate_top", plate_top)
	_faded[key] = copy
	return copy

static func _cards(shader: Shader) -> bool:
	return shader == LEAF_CARDS_SHADER or shader == BUSH_CARDS_SHADER

static func is_canopy(shader: Shader) -> bool:
	return shader == CANOPY_SHADER or _cards(shader)

static func is_palette(shader: Shader) -> bool:
	return is_canopy(shader) or shader in [SHADER, SCAN_SHADER, SCAN_CUT_SHADER, CUT_SHADER, FADE_SHADER, SHELL_SHADER, BOTH_SHADER, CUTOUT_SHADER, HELD_SHADER]

static func fade_sources() -> Array[String]:
	var shaders: Array[Shader] = [SHADER, SCAN_SHADER, ROCK_SHADER, SCAN_CUT_SHADER, CUT_SHADER, CANOPY_SHADER, LEAF_CARDS_SHADER, BUSH_CARDS_SHADER, BOTH_SHADER,
		CUTOUT_SHADER]
	var paths: Array[String] = []
	for shader: Shader in shaders:
		paths.append(shader.resource_path)
	return paths

static func warm_drawn() -> Array[Dictionary]:
	var cut_mat := StandardMaterial3D.new()
	cut_mat.albedo_texture = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	cut_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var leaves := cut_mat.duplicate() as StandardMaterial3D
	leaves.set_meta(CANOPY_CUTOUT, true)
	var plain: ShaderMaterial = shade(null, Color.WHITE, 1.0)
	var scanned: ShaderMaterial = plain.duplicate() as ShaderMaterial
	_scan(scanned, SCAN_SHADER, {})
	var on: Array[String] = [SHADER.resource_path]
	return [{"material": scanned, "on": on}, {"material": cut(scanned, 4.5), "on": on},
		{"material": shade(cut_mat, Color.WHITE), "on": on}, {"material": shade(leaves, Color.WHITE), "on": on},
		{"material": canopy(plain), "on": on}, {"material": both(plain), "on": on},
		{"material": cut(plain, 4.5), "on": on}, {"material": faded(plain), "on": fade_sources()},
		{"material": shelled(plain), "on": fade_sources()}]
