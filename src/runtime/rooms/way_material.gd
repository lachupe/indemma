class_name WayMaterial
extends RefCounted

# The one material path of the pieces of a way up or down (FIX.272): the steps, stones, ledges, holds, boulders, ladders
# and a way down's mouth that GroundWayBuilder and RoomWaysBuilder build from vertex colours. Each is drawn on
# way_piece.gdshader with the grain of what it is made of -- the land's own rock or gravel pictures (the store's mountain
# pack, assets/mountain/README.md), or timber's streaks -- over the palette colour it had, so that a step cut in a
# mountain reads as the mountain's rock. Before, they were a flat vertex-coloured StandardMaterial3D or the face's
# flat Nature Kit stone, and stood as plain cream and grey primitives beside the textured land (the user, 2026-10-25:
# "This exits down, they lack some texture"). tests/ledge_rock_smoke.gd's TEXTURED holds every piece to it.

const SHADER: Shader = preload("res://src/runtime/world/shaders/way_piece.gdshader")

## What a piece is made of, and the grain way_piece.gdshader lays on it for each.
const ROCK: String = "rock"
const GRAVEL: String = "gravel"
const STONE: String = "stone"
const TIMBER: String = "timber"
const GRAINS: Dictionary[String, int] = {ROCK: 0, STONE: 0, GRAVEL: 1, TIMBER: 2}

## The mountain pack.s pictures, by the shader parameter they go to.
const MAPS: Dictionary[String, String] = {
	"rock_map": "res://assets/mountain/rock_albedo_height.png",
	"gravel_map": "res://assets/mountain/scree_albedo_height.png",
	"grain_normals": "res://assets/mountain/mountain_normals.png",
}

## The terrains whose ground is rock, where a way's rock is the mountain's (ROCK); a natural room elsewhere (a field, a
## wood) has its way's rock as stones in the earth (GRAVEL).
const ROCKY_TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "TUNNEL", "CAVERN"]

## A material that draws as `base` (a palette material: Palette.shade(), MapRoomView.face_material()) with the grain
## of `stuff`: its parameters (Palette.SHARED_PARAMETERS) on the way's shader, one shared material per look, kept
## (MaterialLibrary.shaded_with()). A material already made here is returned as it is.
static func over(base: ShaderMaterial, stuff: String) -> ShaderMaterial:
	if base.shader == SHADER:
		return base
	var values: Dictionary = {"grain": int(GRAINS.get(stuff, 0))}
	for parameter: String in Palette.SHARED_PARAMETERS:
		var value: Variant = base.get_shader_parameter(parameter)
		if value != null:
			values[parameter] = value
	var maps: Dictionary = pictures()
	values["pictured"] = not maps.is_empty()
	values.merge(maps)
	return MaterialLibrary.shaded_with(SHADER, values)

## What a material made here draws its piece as (TIMBER, GRAVEL, or ROCK for rock and stone alike), "" for any other.
static func warm_drawn() -> Array[Dictionary]:
	var rock: ShaderMaterial = plain(Color.WHITE, ROCK)
	var on: Array = [Palette.SHADER.resource_path]
	return [{"material": rock, "on": on}, {"material": Palette.lensed(rock), "on": on}]

static func stuff_of(material: Material) -> String:
	var shader_material := material as ShaderMaterial
	if shader_material == null or shader_material.shader != SHADER:
		return ""
	var grain: int = int(shader_material.get_shader_parameter("grain"))
	return TIMBER if grain == GRAINS[TIMBER] else GRAVEL if grain == GRAINS[GRAVEL] else ROCK

## The material of a vertex-coloured piece of `stuff`: its vertex colours (sRGB, as every colour here) in the room's
## `tint` washed towards white, with the grain of what it is made of. What was RoomWaysBuilder.plain_material().
static func plain(tint: Color, stuff: String) -> ShaderMaterial:
	var detail: int = Palette.DETAIL_NONE if stuff == TIMBER else Palette.DETAIL_ROCK
	return over(Palette.shade(null, tint.lerp(Color.WHITE, 0.6), 1.0, 0.0, detail), stuff)

## What the rock of a way in a natural room is made of: the mountain's rock where the room's ground is rock, stones in
## the earth elsewhere.
static func rock_of(terrain: String) -> String:
	return ROCK if terrain in ROCKY_TERRAINS else GRAVEL

## The land's pictures as the shader takes them (the resource cache holds them once loaded); empty without the mountain
## pack (WorldTerrain warns of it).
static func pictures() -> Dictionary:
	var maps: Dictionary = {}
	for parameter: String in MAPS:
		var texture: Texture2D = load(MAPS[parameter]) as Texture2D if ResourceLoader.exists(MAPS[parameter]) else null
		if texture == null:
			return {}
		maps[parameter] = texture
	return maps

## Whether `material` gives a piece a grain or a texture (the rule of tests/ledge_rock_smoke.gd): one made here, or one
## that draws a picture of its own (a kit's or a model's texture). A flat StandardMaterial3D, a palette material without
## a texture, or none is untextured.
static func textured(material: Material) -> bool:
	if material is ShaderMaterial:
		var shader_material := material as ShaderMaterial
		if shader_material.shader == SHADER:
			# Timber's streaks are its own; rock and gravel need the land's pictures.
			return int(shader_material.get_shader_parameter("grain")) == GRAINS[TIMBER] or bool(shader_material.get_shader_parameter("pictured"))
		return bool(shader_material.get_shader_parameter("use_texture")) and shader_material.get_shader_parameter("source_texture") != null
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).albedo_texture != null
	return false

## Every mesh under `root` that draws untextured (textured()): by its override, else each surface's override or own
## material. Their paths from `root`, for a smoke's message.
static func untextured_under(root: Node) -> Array[String]:
	var found: Array[String] = []
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node: Node in meshes:
		var view := node as MeshInstance3D
		if view.mesh == null:
			continue
		if view.material_override != null:
			if not textured(view.material_override):
				found.append(str(root.get_path_to(view)))
			continue
		for surface: int in range(view.mesh.get_surface_count()):
			var material: Material = view.get_surface_override_material(surface)
			if material == null:
				material = view.mesh.surface_get_material(surface)
			if not textured(material):
				found.append("%s#%d" % [root.get_path_to(view), surface])
				break
	return found
