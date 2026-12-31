class_name LooseStone
extends RefCounted

const FILE: String = "res://assets/house_parts/%s.glb"
const FILES: Dictionary[String, Dictionary] = {
	"pillar": {"natural": "rock/pillar", "worked": "hewn/pillar"},
	"rubble": {"natural": "rock/rubble", "worked": "hewn/rubble"},
	"stairs": {"natural": "hewn/stairs", "worked": "hewn/stairs"},
}
const ROCK: String = "rock"
const STAIRS_RISE: float = 8.6
const STAIRS_WIDTH: float = 4.0
const STAIRS_DEPTH: float = 8.0

static func file_of(piece: String, masonry: String) -> String:
	var held: Dictionary = FILES[piece]
	return TypedRead.text(held, masonry, TypedRead.text(held, WallKits.DEFAULT_FAMILY))

static func mesh(piece: String, masonry: String) -> Mesh:
	var file: String = file_of(piece, masonry)
	return CaveKit.loaded("loose_stone/" + file, FILE % file)

static func meshes() -> Array[Mesh]:
	var found: Array[Mesh] = []
	for piece: String in FILES:
		for masonry: String in FILES[piece]:
			var one: Mesh = mesh(piece, masonry)
			if one != null and not found.has(one):
				found.append(one)
	return found

static func paths() -> Array[String]:
	var found: Array[String] = []
	for held: Dictionary in FILES.values():
		for file: Variant in held.values():
			var path: String = FILE % str(file)
			if not found.has(path):
				found.append(path)
	return found

static func in_natural_rock(room: MapRoomView) -> bool:
	return WallKits.stone_of(room.wall_kit) == ROCK

static func rubble_of(room: MapRoomView) -> Mesh:
	return mesh("rubble", WallKits.DEFAULT_FAMILY if in_natural_rock(room) else room.masonry)

static func rubble_material(room: MapRoomView, rubble: Mesh) -> ShaderMaterial:
	if rubble == null or not in_natural_rock(room):
		return null
	return rock_material(rubble, room.kit_tint, room.kit_saturation)

static func rock_material(piece: Mesh, tint: Color, saturation: float) -> ShaderMaterial:
	return null if piece == null else RockSkin.shared(Palette.drawn(Palette.mean_colour(piece), tint, saturation), ROCK)

static func warm_drawn() -> Array[Dictionary]:
	var rubble: Mesh = mesh("rubble", WallKits.DEFAULT_FAMILY)
	if rubble == null:
		return []
	var laid := MeshInstance3D.new()
	laid.mesh = rubble
	laid.material_override = rock_material(rubble, Color.WHITE, 1.0)
	return [{"piece": laid}]
