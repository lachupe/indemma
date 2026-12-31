class_name WayMaterial
extends RefCounted
const LapSpy_way_material = preload("res://tools/lap_spy.gd")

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
	LapSpy_way_material.lap("way_material:36")
	if base.shader == SHADER:
		LapSpy_way_material.lap("way_material:37")
		return base
	LapSpy_way_material.lap("way_material:38")
	var values: Dictionary = {"grain": int(GRAINS.get(stuff, 0))}
	LapSpy_way_material.lap("way_material:39")
	for parameter: String in Palette.SHARED_PARAMETERS:
		LapSpy_way_material.lap("way_material:40")
		var value: Variant = base.get_shader_parameter(parameter)
		LapSpy_way_material.lap("way_material:41")
		if value != null:
			LapSpy_way_material.lap("way_material:42")
			values[parameter] = value
	LapSpy_way_material.lap("way_material:43")
	var maps: Dictionary = pictures()
	LapSpy_way_material.lap("way_material:44")
	values["pictured"] = not maps.is_empty()
	LapSpy_way_material.lap("way_material:45")
	values.merge(maps)
	LapSpy_way_material.lap("way_material:46")
	return MaterialLibrary.shaded_with(SHADER, values)

## What a material made here draws its piece as (TIMBER, GRAVEL, or ROCK for rock and stone alike), "" for any other.
static func warm_drawn() -> Array[Dictionary]:
	LapSpy_way_material.lap("way_material:50")
	return [{"material": plain(Color.WHITE, ROCK), "on": [Palette.SHADER.resource_path]}]

static func stuff_of(material: Material) -> String:
	LapSpy_way_material.lap("way_material:53")
	var shader_material := material as ShaderMaterial
	LapSpy_way_material.lap("way_material:54")
	if shader_material == null or shader_material.shader != SHADER:
		LapSpy_way_material.lap("way_material:55")
		return ""
	LapSpy_way_material.lap("way_material:56")
	var grain: int = int(shader_material.get_shader_parameter("grain"))
	LapSpy_way_material.lap("way_material:57")
	return TIMBER if grain == GRAINS[TIMBER] else GRAVEL if grain == GRAINS[GRAVEL] else ROCK

## The material of a vertex-coloured piece of `stuff`: its vertex colours (sRGB, as every colour here) in the room's
## `tint` washed towards white, with the grain of what it is made of. What was RoomWaysBuilder.plain_material().
static func plain(tint: Color, stuff: String) -> ShaderMaterial:
	LapSpy_way_material.lap("way_material:62")
	var detail: int = Palette.DETAIL_NONE if stuff == TIMBER else Palette.DETAIL_ROCK
	LapSpy_way_material.lap("way_material:63")
	return over(Palette.shade(null, tint.lerp(Color.WHITE, 0.6), 1.0, 0.0, detail), stuff)

## What the rock of a way in a natural room is made of: the mountain's rock where the room's ground is rock, stones in
## the earth elsewhere.
static func rock_of(terrain: String) -> String:
	LapSpy_way_material.lap("way_material:68")
	return ROCK if terrain in ROCKY_TERRAINS else GRAVEL

## The land's pictures as the shader takes them (the resource cache holds them once loaded); empty without the mountain
## pack (WorldTerrain warns of it).
static func pictures() -> Dictionary:
	LapSpy_way_material.lap("way_material:73")
	var maps: Dictionary = {}
	LapSpy_way_material.lap("way_material:74")
	for parameter: String in MAPS:
		LapSpy_way_material.lap("way_material:75")
		var texture: Texture2D = load(MAPS[parameter]) as Texture2D if ResourceLoader.exists(MAPS[parameter]) else null
		LapSpy_way_material.lap("way_material:76")
		if texture == null:
			LapSpy_way_material.lap("way_material:77")
			return {}
		LapSpy_way_material.lap("way_material:78")
		maps[parameter] = texture
	LapSpy_way_material.lap("way_material:79")
	return maps

## Whether `material` gives a piece a grain or a texture (the rule of tests/ledge_rock_smoke.gd): one made here, or one
## that draws a picture of its own (a kit's or a model's texture). A flat StandardMaterial3D, a palette material without
## a texture, or none is untextured.
static func textured(material: Material) -> bool:
	LapSpy_way_material.lap("way_material:85")
	if material is ShaderMaterial:
		LapSpy_way_material.lap("way_material:86")
		var shader_material := material as ShaderMaterial
		LapSpy_way_material.lap("way_material:87")
		if shader_material.shader == SHADER:
			# Timber's streaks are its own; rock and gravel need the land's pictures.
			LapSpy_way_material.lap("way_material:89")
			return int(shader_material.get_shader_parameter("grain")) == GRAINS[TIMBER] or bool(shader_material.get_shader_parameter("pictured"))
		LapSpy_way_material.lap("way_material:90")
		return bool(shader_material.get_shader_parameter("use_texture")) and shader_material.get_shader_parameter("source_texture") != null
	LapSpy_way_material.lap("way_material:91")
	if material is BaseMaterial3D:
		LapSpy_way_material.lap("way_material:92")
		return (material as BaseMaterial3D).albedo_texture != null
	LapSpy_way_material.lap("way_material:93")
	return false

## Every mesh under `root` that draws untextured (textured()): by its override, else each surface's override or own
## material. Their paths from `root`, for a smoke's message.
static func untextured_under(root: Node) -> Array[String]:
	LapSpy_way_material.lap("way_material:98")
	var found: Array[String] = []
	LapSpy_way_material.lap("way_material:99")
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	LapSpy_way_material.lap("way_material:100")
	if root is MeshInstance3D:
		LapSpy_way_material.lap("way_material:101")
		meshes.append(root)
	LapSpy_way_material.lap("way_material:102")
	for node: Node in meshes:
		LapSpy_way_material.lap("way_material:103")
		var view := node as MeshInstance3D
		LapSpy_way_material.lap("way_material:104")
		if view.mesh == null:
			LapSpy_way_material.lap("way_material:105")
			continue
		LapSpy_way_material.lap("way_material:106")
		if view.material_override != null:
			LapSpy_way_material.lap("way_material:107")
			if not textured(view.material_override):
				LapSpy_way_material.lap("way_material:108")
				found.append(str(root.get_path_to(view)))
			LapSpy_way_material.lap("way_material:109")
			continue
		LapSpy_way_material.lap("way_material:110")
		for surface: int in range(view.mesh.get_surface_count()):
			LapSpy_way_material.lap("way_material:111")
			var material: Material = view.get_surface_override_material(surface)
			LapSpy_way_material.lap("way_material:112")
			if material == null:
				LapSpy_way_material.lap("way_material:113")
				material = view.mesh.surface_get_material(surface)
			LapSpy_way_material.lap("way_material:114")
			if not textured(material):
				LapSpy_way_material.lap("way_material:115")
				found.append("%s#%d" % [root.get_path_to(view), surface])
				LapSpy_way_material.lap("way_material:116")
				break
	LapSpy_way_material.lap("way_material:117")
	return found
