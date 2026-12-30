class_name MaterialLibrary
extends RefCounted

# The plain StandardMaterial3D the built shapes are drawn in, one per configuration and shared by every piece that
# asks for the same one (docs/current/architecture.md, "Core services"). A town's props (RoomObjectView), the lids' fascia
# boards (MapRoof) and the portal models (PortalIcon) made a material of their own for every piece, which the
# renderer then kept and bound apart: in Bree hundreds of them in a handful of configurations.
#
# The contract: a material from here is shared, so nothing changes it after it is handed out. A piece that wants
# another look asks for another configuration. What fades a piece swaps in a copy (PieceSurfaces.translucent_copy(),
# PieceSurfaces.see_through()) and puts this one back, which is what a faded piece's `opaque_material` meta key holds.
# A material changed per frame or per piece (a ring's alpha, a glow's pulse, the weather) never comes from here.
#
# Colours are keyed at 8 bits a channel, as Palette.shade() keys its own: a lid's tint is a product of continuous
# tints, and exact floats would give nearly every building its own entry. The first colour asked for in a step
# is the one drawn, at most half a step (1/510) from any other in it.
#
# Shaders that never die (2026-10-02; archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "followups: the long frames"). A
# StandardMaterial3D's shader is the engine's, one for each combination of its features, shared by every material of
# that combination and freed with the last of them -- and freeing a shader waits, on the calling thread, for every
# program and pipeline of it still being compiled (RendererRD: ~ShaderData -> clear_pipelines(), version_free()).
# What faded a wall, a lid or a bridge's deck made a see-through copy of its material for each piece and each time,
# and dropped it when the piece was solid again: with nothing else see-through in view that made the see-through
# shader, compiled it, destroyed it and made it again as the camera moved, and each time it was destroyed while its
# pipelines still compiled the game stood still -- for seconds with a cold shader cache on a discrete card, for 12-40 s
# on an integrated one. So:
#   - see_through(): the see-through twin of a material, one per material and opacity, kept, as Palette.faded()
#     keeps the palette's;
#   - keep(): one material of every combination of features ever seen is held for good, so its shader stays;
#   - keep_under(): the same for every material on the geometry under a node, as the window calls it for each room,
#     lid and space it builds: a room's own material of a combination nothing else is drawn in went with the room
#     (a frame freed, a storey left), and took its shader with it;
#   - pin(): a scene loaded for a figure (its meshes and materials are the scene's own) is held for good, so the last
#     orc leaving the room no longer takes the orc's shaders and meshes with it, to be read and compiled again for the
#     next.
# All three live in the one cache, by prefixed keys, and so does the props' ShapeLibrary (shapes()), the shared meshes.
#
# Threads: the cache is a plain static Dictionary, main thread only (asserted). Every caller builds its nodes on
# the main thread; the loader threads lay the map out and build no views. clear() is its reset.

## Draw both faces, for a surface with no thickness that is seen from either side.
const CULL_OFF: int = 1
## Take no light: a dark hole that stays dark, embers that glow.
const UNSHADED: int = 2
## Blend by the albedo's alpha.
const ALPHA: int = 4
## Drawn in the mesh's vertex colours, authored in sRGB (times the albedo): a skirt fading from the ground's tint into
## earth and rock (SoilSkirt).
const VERTEX_COLOURS: int = 8
## Left out of the fog: a dark depth that the fog by depth would otherwise turn its own colour (Durin's Chimney's
## bottom, ChimneyShaft).
const NO_FOG: int = 16
## No specular highlight: stone that stays matte in the dark, with no glint off a light (Durin's Chimney, the Endless
## Stair: "At least the stair might be less shiny in the dark?", the user 2026-10-25).
const MATTE: int = 32
## Turned about the vertical to face the eye (a Y billboard): a mark standing upright over a way up or down that reads
## from every side (OneWayMark).
const BILLBOARD_Y: int = 64
const FLAGS_ALL: int = 127
const GLOWS: int = 128
const KINDS_DIR: String = "res://data/render/material_kinds"
const KINDS_INDEX: String = "res://data/render/material_kinds/index.json"
const INDEX: String = "kind_index|"

static var _cache: Dictionary[String, RefCounted] = {}
## The prefixes of the cache's keys: a configuration, a see-through twin and the material it is of, a material kept
## for its shader, a scene pinned.
const STANDARD: String = "std|"
## A shader's one shared material (shaded()).
const SHADED: String = "shaded|"
const TWIN: String = "twin|"
const TWIN_OF: String = "of|"
const DARKENED: String = "dark|"
const DARKENED_OF: String = "dark_of|"
const SCALE_KEPT: String = "scaled|"
const SCALE_KEPT_OF: String = "scaled_of|"
const RESKINNED: String = "reskinned|"
const RESKINNED_OF: String = "reskinned_of|"
const KEPT: String = "keep|"
const FRONT_DEPTH: String = "front_depth|"
const FADED_MODEL: String = "faded_model|"
const FADED_FROM: StringName = &"faded_from"
const PINNED: String = "scene|"
const TEXTURE: String = "texture|"
## The procedural props' shared meshes (shapes()): one ShapeLibrary, held here so that it needs no static var of its own.
const SHAPES: String = "shapes|"
const PREFABS: String = "held|"
## A material or a mesh keep_under() has looked at, by instance id: a weak reference to it, so that it is not looked
## at again, nor held.
const SEEN: String = "seen|"
## The most of those remembered: past it they are forgotten, and looked at again when next met.
const SEEN_MOST: int = 50000
## The environment variable that switches the keeping off ("0"), for measuring what it gains: see_through() then
## gives a copy of its own each time, as before 2026-10-02, and keep(), keep_under() and pin() do nothing.
const KEEPING_ENV: String = "INDEMMA_SHADER_KEEP"
const MODE: String = "mode|"
## How many see-through copies were made with the keeping off (copies()): each one a material made to be dropped.
const COPIES: String = "copies|"
## The most twins held: past it they are all let go of (their shaders stay, kept), which a walk never reaches.
const TWINS_MOST: int = 2048
## The properties of a BaseMaterial3D that choose its shader: its switches and modes, every one stored as a bool or an
## int. Its colours, numbers and textures do not (the engine's MaterialKey). One too many only keeps a material more.
const SHADER_PROPERTIES: PackedStringArray = ["transparency", "blend_mode", "cull_mode", "depth_draw_mode", "no_depth_test",
	"depth_test", "shading_mode", "diffuse_mode", "specular_mode", "disable_ambient_light", "disable_fog",
	"disable_specular_occlusion", "vertex_color_use_as_albedo", "vertex_color_is_srgb", "albedo_texture_force_srgb",
	"albedo_texture_msdf", "metallic_texture_channel", "roughness_texture_channel", "emission_enabled", "emission_operator",
	"emission_on_uv2", "normal_enabled", "bent_normal_enabled", "rim_enabled", "clearcoat_enabled", "anisotropy_enabled",
	"ao_enabled", "ao_on_uv2", "ao_texture_channel", "heightmap_enabled", "heightmap_deep_parallax", "heightmap_flip_tangent",
	"heightmap_flip_binormal", "heightmap_flip_texture", "subsurf_scatter_enabled", "subsurf_scatter_skin_mode",
	"subsurf_scatter_transmittance_enabled", "backlight_enabled", "refraction_enabled", "refraction_texture_channel",
	"detail_enabled", "detail_blend_mode", "detail_uv_layer", "uv1_triplanar", "uv1_world_triplanar", "uv2_triplanar",
	"uv2_world_triplanar", "texture_filter", "texture_repeat", "disable_receive_shadows", "shadow_to_opacity", "billboard_mode",
	"billboard_keep_scale", "grow", "fixed_size", "use_point_size", "use_particle_trails", "use_z_clip_scale",
	"use_fov_override", "proximity_fade_enabled", "distance_fade_mode", "stencil_mode", "stencil_flags", "stencil_compare"]

static func standard(albedo: Color, roughness: float = 1.0, flags: int = 0, metallic: float = 0.0,
		emission: Color = Color.BLACK, emission_energy: float = 1.0) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var glows: bool = emission != Color.BLACK
	var key: String = "%s%s|%.3f|%d|%.3f|%s|%.3f" % [STANDARD, albedo.to_html(), roughness, flags, metallic,
		emission.to_html() if glows else "-", emission_energy if glows else 1.0]
	var found: StandardMaterial3D = _cache.get(key) as StandardMaterial3D
	if found != null:
		return found
	var made := _from_kind(standard_kind(flags, glows)) as StandardMaterial3D
	made.albedo_color = albedo
	made.roughness = roughness
	made.metallic = metallic
	if glows:
		made.emission = emission
		made.emission_energy_multiplier = emission_energy
	_cache[key] = made
	keep(made)
	return made

static func _texture_key(texture: Texture2D) -> String:
	if texture == null:
		return "-"
	if texture.resource_path.is_empty():
		return str(texture.get_instance_id())
	return texture.resource_path


static func oak_cutout(original: StandardMaterial3D, atlas: Texture2D) -> StandardMaterial3D:
	var leaves := original.duplicate() as StandardMaterial3D
	leaves.resource_name = "leaves"
	leaves.albedo_texture = atlas
	leaves.albedo_color = Color.WHITE
	leaves.vertex_color_use_as_albedo = true
	leaves.vertex_color_is_srgb = true
	leaves.roughness = 0.94
	leaves.metallic_specular = 0.15
	leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.42
	return leaves


static func bush_cutout(source: StandardMaterial3D, atlas: Texture2D) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var bush := source.duplicate() as StandardMaterial3D
	bush.albedo_texture = atlas
	bush.cull_mode = BaseMaterial3D.CULL_DISABLED
	bush.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bush.alpha_scissor_threshold = 0.42
	return bush

static func vertex_coloured(source: StandardMaterial3D, roughness: float) -> StandardMaterial3D:
	var made: StandardMaterial3D = source.duplicate() as StandardMaterial3D
	made.vertex_color_use_as_albedo = true
	made.roughness = roughness
	return made

static func textured(name: String, albedo: Texture2D, normal: Texture2D = null) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = "textured|%s|%s" % [_texture_key(albedo), _texture_key(normal)]
	var found: StandardMaterial3D = _cache.get(key) as StandardMaterial3D
	if found != null:
		return found
	var made := _from_kind(textured_kind(normal != null)) as StandardMaterial3D
	made.resource_name = name
	made.albedo_texture = albedo
	made.normal_texture = normal
	_cache[key] = made
	keep(made)
	return made

static func standard_kind(flags: int, glows: bool) -> String:
	return "standard_%d" % (flags | (GLOWS if glows else 0))

static func textured_kind(normal: bool) -> String:
	return "textured_%d" % int(normal)

static func front_depth_kind(cull: BaseMaterial3D.CullMode) -> String:
	return "front_depth_%d" % cull

static func kind_path(kind: String) -> String:
	return KINDS_DIR.path_join(kind + ".tres")

static func texture_layers(path: String) -> TextureLayered:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = TEXTURE + path
	var found: TextureLayered = _cache.get(key) as TextureLayered
	if found != null:
		return found
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var read: Resource = _read(path)
	if not read is TextureLayered:
		return null
	found = read as TextureLayered
	_cache[key] = found
	return found

static func texture(path: String) -> Texture2D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = TEXTURE + path
	var found: Texture2D = _cache.get(key) as Texture2D
	if found != null:
		return found
	if not ResourceLoader.exists(path):
		return null
	found = _read(path) as Texture2D
	if found != null:
		_cache[key] = found
	return found

static func _read(path: String) -> Resource:
	return load(path)

static func _from_kind(kind: String) -> BaseMaterial3D:
	var template := _read(kind_path(kind)) as BaseMaterial3D
	assert(template != null, "MaterialLibrary: no saved kind %s (tools/material_kinds.sh)" % kind)
	return template.duplicate() as BaseMaterial3D

static func kinds() -> Dictionary[String, BaseMaterial3D]:
	var made: Dictionary[String, BaseMaterial3D] = {}
	for flags: int in range(FLAGS_ALL + 1):
		for glows: bool in [false, true]:
			made[standard_kind(flags, glows)] = _standard_features(flags, glows)
	for normal: bool in [false, true]:
		var plain := StandardMaterial3D.new()
		plain.normal_enabled = normal
		made[textured_kind(normal)] = plain
	for cull: BaseMaterial3D.CullMode in [BaseMaterial3D.CULL_BACK, BaseMaterial3D.CULL_FRONT, BaseMaterial3D.CULL_DISABLED]:
		made[front_depth_kind(cull)] = _front_depth_features(cull)
	var keys: Dictionary[String, bool] = {}
	for kind: String in made:
		keys[shader_key(made[kind])] = true
	for kind: String in made.keys():
		if kind.begins_with("front_depth_"):
			continue
		for keeps_shadow: bool in [false, true]:
			var twin: BaseMaterial3D = _see_through_copy(made[kind], 1.0, keeps_shadow)
			var twin_key: String = shader_key(twin)
			if not keys.has(twin_key):
				keys[twin_key] = true
				made["%s_%s" % [kind, "front" if keeps_shadow else "all"]] = twin
	return made

static func kind_index() -> Dictionary:
	if not _cache.has(INDEX):
		var index := KindIndex.new()
		var read: Variant = JsonFile.read(KINDS_INDEX)
		if read is Dictionary:
			index.by_key = read
		_cache[INDEX] = index
	return (_cache[INDEX] as KindIndex).by_key

static func kind_for_key(key: String) -> BaseMaterial3D:
	var kind: String = str(kind_index().get(key, ""))
	return null if kind.is_empty() else _from_kind(kind)

class KindIndex extends RefCounted:
	var by_key: Dictionary = {}

static func _standard_features(flags: int, glows: bool) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	if flags & CULL_OFF:
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
	if flags & UNSHADED:
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if flags & ALPHA:
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if flags & VERTEX_COLOURS:
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
	if flags & NO_FOG:
		made.disable_fog = true
	if flags & MATTE:
		made.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if flags & BILLBOARD_Y:
		made.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		made.billboard_keep_scale = true
	made.emission_enabled = glows
	return made

static func _front_depth_features(cull: BaseMaterial3D.CullMode) -> StandardMaterial3D:
	var depth := StandardMaterial3D.new()
	depth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	depth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	depth.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	depth.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	depth.cull_mode = cull
	return depth

## The shared material of a shader whose whole look is its code, its uniforms' defaults and the vertex colours of what
## is drawn in it (a waterfall's sheet, src/runtime/world/waterfalls.gd): one per shader, kept, so the shader stays. Never set a
## parameter on what this returns (see the header); a look that changes per piece goes in the mesh's vertex colours.
static func shaded(shader: Shader) -> ShaderMaterial:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = SHADED + (shader.resource_path if not shader.resource_path.is_empty() else str(shader.get_instance_id()))
	var found: ShaderMaterial = _cache.get(key) as ShaderMaterial
	if found != null and found.shader == shader:
		return found
	var made := ShaderMaterial.new()
	made.shader = shader
	_cache[key] = made
	return made

## As shaded(), with uniforms of its own: one shared material per shader and set of values, kept. For a look that
## changes by a few steps, not per piece (the ice of the chasm of Unqalome by its amount, IceCoat). Never set a
## parameter on what this returns.
static func shaded_with(shader: Shader, values: Dictionary) -> ShaderMaterial:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = SHADED + (shader.resource_path if not shader.resource_path.is_empty() else str(shader.get_instance_id())) \
		+ "|" + str(values)
	var found: ShaderMaterial = _cache.get(key) as ShaderMaterial
	if found != null and found.shader == shader:
		return found
	var made := ShaderMaterial.new()
	made.shader = shader
	for name: Variant in values:
		made.set_shader_parameter(StringName(str(name)), values[name])
	_cache[key] = made
	return made

static func fresh() -> ShaderMaterial:
	return ShaderMaterial.new()

static func darkened(plain: StandardMaterial3D, by: Color) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var id: String = "%d|%.3f|%.3f|%.3f" % [plain.get_instance_id(), by.r, by.g, by.b]
	if _cache.get(DARKENED_OF + id) == plain:
		return _cache[DARKENED + id] as StandardMaterial3D
	var made := plain.duplicate() as StandardMaterial3D
	made.albedo_color = Color(made.albedo_color.r * by.r, made.albedo_color.g * by.g, made.albedo_color.b * by.b, made.albedo_color.a)
	_cache[DARKENED + id] = made
	_cache[DARKENED_OF + id] = plain
	keep(made)
	return made

## The one of a particle material that heeds each particle's own size, so that one not yet born (scale 0) is not drawn
## as a full quad.
static func scale_kept(plain: StandardMaterial3D) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var id: String = str(plain.get_instance_id())
	if _cache.get(SCALE_KEPT_OF + id) == plain:
		return _cache[SCALE_KEPT + id] as StandardMaterial3D
	var made := plain.duplicate() as StandardMaterial3D
	made.billboard_keep_scale = true
	_cache[SCALE_KEPT + id] = made
	_cache[SCALE_KEPT_OF + id] = plain
	keep(made)
	return made

static func reskinned(plain: StandardMaterial3D, skin: Texture2D, lit: float) -> StandardMaterial3D:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var id: String = "%d|%d|%s" % [plain.get_instance_id(), skin.get_instance_id(), var_to_bytes(lit).hex_encode()]
	if _cache.get(RESKINNED_OF + id) == plain:
		return _cache[RESKINNED + id] as StandardMaterial3D
	var made := plain.duplicate() as StandardMaterial3D
	made.albedo_texture = skin
	made.albedo_color = Color.WHITE
	made.emission_enabled = true
	made.emission = Color.BLACK
	made.emission_texture = skin
	made.emission_energy_multiplier = lit
	_cache[RESKINNED + id] = made
	_cache[RESKINNED_OF + id] = plain
	keep(made)
	return made

static func of_shader(shader: Shader, params: Dictionary) -> Material:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var made := ShaderMaterial.new()
	made.shader = shader
	for name: Variant in params:
		made.set_shader_parameter(StringName(str(name)), params[name])
	return made

static func see_through(material: Material, opacity: float, colour_order: int = 0) -> Material:
	var plain := material as BaseMaterial3D
	if plain == null:
		return material
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	if not keeping():
		_counter(COPIES).count += 1
		return _ordered_copy(plain, opacity, colour_order)
	var id: String = "%d|%.3f|%d" % [plain.get_instance_id(), opacity, colour_order]
	if _cache.get(TWIN_OF + id) == plain:
		return _cache[TWIN + id] as Material
	if twins() >= TWINS_MOST:
		for key: String in _cache.keys():
			if key.begins_with(TWIN) or key.begins_with(TWIN_OF):
				_cache.erase(key)
	var twin: BaseMaterial3D = _ordered_copy(plain, opacity, colour_order)
	_cache[TWIN + id] = twin
	_cache[TWIN_OF + id] = plain
	keep(twin)
	return twin

static func _ordered_copy(plain: BaseMaterial3D, opacity: float, colour_order: int) -> BaseMaterial3D:
	var twin: BaseMaterial3D = _see_through_copy(plain, opacity, colour_order == SeeThroughOrder.MODEL_COLOUR)
	if colour_order > 0:
		_nearest_only(twin, plain.cull_mode, colour_order)
	return twin

static func _see_through_copy(plain: BaseMaterial3D, opacity: float, keeps_shadow: bool) -> BaseMaterial3D:
	var twin := plain.duplicate() as BaseMaterial3D
	twin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if keeps_shadow else BaseMaterial3D.TRANSPARENCY_ALPHA
	var colour: Color = twin.albedo_color
	colour.a = opacity
	twin.albedo_color = colour
	return twin

static func _nearest_only(twin: Material, cull: BaseMaterial3D.CullMode, colour_order: int) -> void:
	twin.render_priority = colour_order
	twin.next_pass = front_depth(cull, colour_order - 1)

static func faded_model(material: Material, opacity: float) -> Material:
	var shaded := material as ShaderMaterial
	if shaded == null:
		return see_through(material, opacity, SeeThroughOrder.MODEL_COLOUR)
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	if shaded.has_meta(Palette.TWIN_OF):
		var root: ShaderMaterial = Palette.root_of(shaded)
		return Palette.with_values(faded_model(root, opacity) as ShaderMaterial, Palette.values_of(shaded))
	var layered: ShaderMaterial = Palette.faded(shaded, opacity)
	var key: String = FADED_MODEL + str(layered.get_instance_id())
	if not _cache.has(key):
		var twin := layered.duplicate() as ShaderMaterial
		twin.set_meta(FADED_FROM, layered)
		_nearest_only(twin, BaseMaterial3D.CULL_BACK, SeeThroughOrder.MODEL_COLOUR)
		_cache[key] = twin
	return _cache[key] as ShaderMaterial

static func front_depth(cull: BaseMaterial3D.CullMode, order: int) -> StandardMaterial3D:
	var key: String = "%s%d|%d" % [FRONT_DEPTH, cull, order]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var depth := _from_kind(front_depth_kind(cull)) as StandardMaterial3D
	depth.render_priority = order
	_cache[key] = depth
	return depth

## Holds one material of `material`'s combination of features for good, so that the shader of that combination is
## never freed and made again (see the header). Call it once a material made or changed in play has its features set.
static func keep(material: BaseMaterial3D) -> void:
	if material == null or not keeping():
		return
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	var key: String = KEPT + shader_key(material)
	if not _cache.has(key):
		_cache[key] = material

static func keep_under(node: Node) -> void:
	if node == null or not keeping():
		return
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var piece := child as GeometryInstance3D
		_keep_once(piece.material_override)
		var mesh: Mesh = null
		var overridden: int = 0
		var instance := piece as MeshInstance3D
		if instance != null:
			mesh = instance.mesh
			for surface: int in range(instance.get_surface_override_material_count()):
				var over: Material = instance.get_surface_override_material(surface)
				_keep_once(over)
				overridden += 1 if over != null else 0
		else:
			var batch := piece as MultiMeshInstance3D
			if batch != null and batch.multimesh != null:
				mesh = batch.multimesh.mesh
		if piece.material_override != null or mesh == null or (overridden == 0 and not _first_sight(mesh)):
			continue
		for surface: int in range(mesh.get_surface_count()):
			if overridden == 0 or instance.get_surface_override_material(surface) == null:
				_keep_once(mesh.surface_get_material(surface))

## keep(), unless this very material was looked at before.
static func _keep_once(material: Material) -> void:
	var plain := material as BaseMaterial3D
	if plain != null and _first_sight(plain):
		keep(plain)

## Whether `object` has not been looked at before; it is remembered, weakly.
static func _first_sight(object: RefCounted) -> bool:
	var key: String = SEEN + str(object.get_instance_id())
	var seen: WeakRef = _cache.get(key) as WeakRef
	if seen != null and seen.get_ref() == object:
		return false
	if _seen_count() >= SEEN_MOST:
		for old: String in _cache.keys():
			if old.begins_with(SEEN):
				_cache.erase(old)
	_cache[key] = weakref(object)
	return true

## How many are remembered as looked at: kept beside them under SEEN itself, so that it is not counted each time.
static func _seen_count() -> int:
	var counter: SeenCount = _cache.get(SEEN) as SeenCount
	if counter == null:
		counter = SeenCount.new()
		_cache[SEEN] = counter
	counter.count += 1
	if counter.count > SEEN_MOST:
		counter.count = 0
		return SEEN_MOST
	return counter.count

class SeenCount extends RefCounted:
	var count: int = 0

## The see-through copies made with the keeping off, for the probe's before and after.
static func copies() -> int:
	return _counter(COPIES).count

static func _counter(key: String) -> SeenCount:
	var counter: SeenCount = _cache.get(key) as SeenCount
	if counter == null:
		counter = SeenCount.new()
		_cache[key] = counter
	return counter

## Whether the library keeps twins, shaders and scenes (KEEPING_ENV, read once).
static func keeping() -> bool:
	var mode: SeenCount = _cache.get(MODE) as SeenCount
	if mode == null:
		mode = SeenCount.new()
		mode.count = 0 if OS.get_environment(KEEPING_ENV) == "0" else 1
		_cache[MODE] = mode
	return mode.count == 1

## What tells one shader of a BaseMaterial3D from another: its class and its SHADER_PROPERTIES.
static func shader_key(material: BaseMaterial3D) -> String:
	var values: PackedStringArray = [material.get_class()]
	for property: String in SHADER_PROPERTIES:
		values.append(str(material.get(property)))
	return "|".join(values)

## The materials kept for their shaders (keep()), one of each combination of features met: read only, for the shader
## warm-up's record of what play drew (ShaderWarmup).
static func kept_materials() -> Array[BaseMaterial3D]:
	var found: Array[BaseMaterial3D] = []
	for key: String in _cache:
		if key.begins_with(KEPT):
			found.append(_cache[key] as BaseMaterial3D)
	return found

## Holds the scene at `path` for good, where it is one of the project's (see the header): asked for again, it is
## there, with its meshes and materials as they were. Nothing for a path that is none.
static func pin(path: String) -> void:
	if path.is_empty() or _cache.has(PINNED + path) or not keeping() or not ResourceLoader.exists(path):
		return
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	_cache[PINNED + path] = _read(ModelTextures.resolve(path))

## The shared procedural shapes the built props are drawn with (ShapeLibrary, TODO P.1 L1): one library, made at the
## first asking and held in this cache, so that it goes with clear().
static func shapes() -> ShapeLibrary:
	var found: ShapeLibrary = _cache.get(SHAPES) as ShapeLibrary
	if found == null:
		assert(Threads.main(), "MaterialLibrary is main-thread only")
		found = ShapeLibrary.new()
		_cache[SHAPES] = found
	return found

static func held(key: String) -> RefCounted:
	return _cache.get(PREFABS + key)

static func hold(key: String, value: RefCounted) -> void:
	assert(Threads.main(), "MaterialLibrary is main-thread only")
	_cache[PREFABS + key] = value

## How many configurations are held, for the tests and the probe.
static func size() -> int:
	return count(STANDARD)

## How many see-through twins, materials kept for their shaders and scenes pinned are held.
static func twins() -> int:
	return count(TWIN)

static func kept() -> int:
	return count(KEPT)

static func pinned() -> int:
	return count(PINNED)

static func count(prefix: String) -> int:
	var found: int = 0
	for key: String in _cache:
		if key.begins_with(prefix):
			found += 1
	return found

## Forgets every configuration, twin, kept material, pinned scene and shared shape. The pieces already built keep what they hold.
static func clear() -> void:
	_cache.clear()
