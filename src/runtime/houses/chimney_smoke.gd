class_name ChimneySmoke
extends RefCounted

enum Hearth { COLD, HOME, SMITHY }

const SHADER: Shader = preload("res://src/runtime/houses/shaders/chimney_smoke.gdshader")
const MOUTHS_PATH: String = "res://data/props/chimney_mouths.json"
const LABEL: StringName = &"ChimneySmoke"
const PUFFS: int = 20
const RISE: float = 9.0
const DRIFT: float = 4.5
const PUFF_MOST: float = 3.8
const REACH: float = 150.0
const REACH_MARGIN: float = 25.0
const SAME_STACK: float = 1.2
const FLUES: Array[String] = ["chimney", "chimney_cap", "chimney_pot"]
const STANDING_FLUE: String = "home_chimney"
const SMITH_SERVICES: Array[String] = ["weapon shop", "armour shop"]
const SMITH_WORDS: Array[String] = ["forge", "smithy", "blacksmith", "weaponsmith", "armourer", "armourers", "metalworker"]
const EMPTY_WORDS: Array[String] = ["ruin", "ruins", "ruined", "abandoned", "deserted", "burned", "burnt", "haunted", "collapsed", "wreck", "wrecked", "desolate", "charred"]
const UNHEATED_NAMES: Array[String] = ["crypt", "crypts", "tomb", "tombs", "barrow", "catacomb", "catacombs", "mausoleum", "grave", "shed", "outhouse", "barn", "cellar", "dungeon", "prison", "sewer", "sewers"]
const CLOTH_WORDS: Array[String] = ["tailor", "tailors", "clothes"]
const LOOKS: Dictionary[Hearth, Vector2] = {Hearth.HOME: Vector2(0.52, 0.74), Hearth.SMITHY: Vector2(0.92, 0.07)}

static var _plume: ArrayMesh = null


static func hearth_of(catalogue: MapCatalogue, rooms: Array) -> Hearth:
	if catalogue == null:
		return Hearth.COLD
	var lived: Array = rooms.filter(func(room: String) -> bool: return lived_in(catalogue, room))
	if lived.any(func(room: String) -> bool:
			return smithy_told(BakedRooms.ids(catalogue, room, "services"), RoomWords.name_of(catalogue, room))):
		return Hearth.SMITHY
	return Hearth.COLD if lived.is_empty() else Hearth.HOME


static func lived_in(catalogue: MapCatalogue, room: String) -> bool:
	if not catalogue.room_table.has(room):
		return false
	var title := WindowLight.words_of(RoomWords.name_of(catalogue, room))
	if smithy_told(BakedRooms.ids(catalogue, room, "services"), ""):
		return true
	if BakedRooms.look_sky(catalogue, room) != BakedRooms.ROOFED and not dug_home(catalogue, room):
		return false
	var said := WindowLight.words_of(RoomWords.joined(catalogue, room))
	return not EMPTY_WORDS.any(func(word: String) -> bool: return said.has(word)) \
		and not UNHEATED_NAMES.any(func(word: String) -> bool: return title.has(word))


static func dug_home(catalogue: MapCatalogue, room: String) -> bool:
	if BakedRooms.flag(catalogue, room, "home"):
		return true
	return BakedRooms.word(catalogue, room, "culture") == "hobbit" and BakedRooms.flag(catalogue, room, "indoor") \
		and not BakedRooms.flag(catalogue, room, "cave")


static func smithy_told(services: PackedStringArray, title: String) -> bool:
	var said := WindowLight.words_of(title)
	if CLOTH_WORDS.any(func(word: String) -> bool: return said.has(word)):
		return false
	return SMITH_SERVICES.any(func(service: String) -> bool: return services.has(service)) \
		or SMITH_WORDS.any(func(word: String) -> bool: return said.has(word))


static func mouths(plan: Dictionary) -> PackedVector3Array:
	var tops := PackedVector3Array()
	var built_in := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MOUTHS_PATH)), "parts")
	for item: Variant in TypedRead.arr(plan, "placements"):
		var row := TypedRead.dict_of(item)
		var part := TypedRead.text(row, "part")
		var size := HouseKitParts.point(row, "size")
		var top := HouseKitParts.point(row, "origin")
		if part in FLUES:
			top.y += size.y * 0.5
		elif part == STANDING_FLUE:
			top.y += size.y
		else:
			var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw"))), top)
			for told: Variant in TypedRead.arr(built_in, part):
				tops.append(seat * SmialModel.as_vector(told))
			continue
		var held := -1
		for at: int in tops.size():
			if Vector2(tops[at].x - top.x, tops[at].z - top.z).length() < SAME_STACK:
				held = at
		if held < 0:
			tops.append(top)
		elif top.y > tops[held].y:
			tops[held] = top
	return tops


static func model_mouths(path: String, seat: Transform3D) -> PackedVector3Array:
	var tops := PackedVector3Array()
	var models := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MOUTHS_PATH)), "models")
	for told: Variant in TypedRead.arr(models, path):
		tops.append(seat * SmialModel.as_vector(told))
	return tops


static func roof_top(plan: Dictionary) -> Vector3:
	var best := Vector3.INF
	for item: Variant in TypedRead.arr(plan, "placements"):
		var row := TypedRead.dict_of(item)
		if TypedRead.text(row, "layer") != "roof":
			continue
		var top := HouseKitParts.point(row, "origin")
		top.y += HouseKitParts.point(row, "size").y * 0.5
		if best == Vector3.INF or top.y > best.y:
			best = top
	return best


static func of_plan(holder: Node3D, plan: Dictionary, shift: Transform3D, hearth: Hearth, seed_key: String) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	if hearth == Hearth.COLD:
		return made
	var tops := mouths(plan)
	if tops.is_empty() and hearth == Hearth.SMITHY:
		var ridge := roof_top(plan)
		if ridge != Vector3.INF:
			tops.append(ridge)
	for at: Vector3 in tops:
		made.append(rise(holder, shift * at, hearth, seed_key))
	return made


static func rise(holder: Node3D, at: Vector3, hearth: Hearth, seed_key: String) -> MeshInstance3D:
	var smoke := MeshInstance3D.new()
	smoke.name = LABEL
	smoke.mesh = plume()
	smoke.material_override = MaterialLibrary.shaded(SHADER)
	smoke.position = at
	var look := LOOKS[hearth]
	var own := float(absi(("%s|%.1f|%.1f" % [seed_key, at.x, at.z]).hash()) % 997) / 997.0
	smoke.set_instance_shader_parameter("smoke_look", Vector3(look.x, look.y, own))
	DrawReach.none(smoke)
	DrawReach.camera_end(smoke, REACH, REACH_MARGIN, true)
	holder.add_child(smoke)
	return smoke


static func is_smoke(node: MeshInstance3D) -> bool:
	return node != null and node.mesh != null and node.mesh == _plume


static func plume() -> ArrayMesh:
	if _plume != null:
		return _plume
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for puff: int in PUFFS:
		tool.set_uv2(Vector2(float(puff) / PUFFS, fposmod(puff * HouseKitCrown.GOLDEN, 1.0)))
		for corner: Vector2 in [Vector2.ZERO, Vector2.ONE, Vector2.RIGHT, Vector2.ZERO, Vector2.DOWN, Vector2.ONE]:
			tool.set_uv(corner)
			tool.add_vertex(Vector3.ZERO)
	_plume = GpuReadback.made(tool)
	var wide := DRIFT + PUFF_MOST
	_plume.custom_aabb = AABB(Vector3(-wide, -PUFF_MOST, -wide), Vector3(wide * 2.0, RISE + PUFF_MOST * 2.0, wide * 2.0))
	return _plume


static func warm_drawn() -> Array[Dictionary]:
	var holder := Node3D.new()
	rise(holder, Vector3.ZERO, Hearth.HOME, "warm")
	return [{"piece": holder, "bare": true}]
