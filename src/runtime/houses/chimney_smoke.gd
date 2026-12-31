class_name ChimneySmoke
extends RefCounted
const LapSpy_chimney_smoke = preload("res://tools/lap_spy.gd")

enum Hearth { COLD, HOME, SMITHY }

const SHADER: Shader = preload("res://src/runtime/houses/shaders/chimney_smoke.gdshader")
const MOUTHS_PATH: String = "res://data/props/chimney_mouths.json"
const LABEL: StringName = &"ChimneySmoke"
const PUFFS: int = 20
const STEPS: int = 8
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
const LOOKS: Dictionary[Hearth, Vector2] = {Hearth.HOME: Vector2(0.52, 0.74), Hearth.SMITHY: Vector2(0.92, 0.15)}

static var _plume: ArrayMesh = null


static func hearth_of(catalogue: MapCatalogue, rooms: Array) -> Hearth:
	LapSpy_chimney_smoke.lap("chimney_smoke:30")
	if catalogue == null:
		LapSpy_chimney_smoke.lap("chimney_smoke:31")
		return Hearth.COLD
	LapSpy_chimney_smoke.lap("chimney_smoke:32")
	var lived: Array = rooms.filter(func(room: String) -> bool: return lived_in(catalogue, room))
	LapSpy_chimney_smoke.lap("chimney_smoke:33")
	if lived.any(func(room: String) -> bool:
			return smithy_told(BakedRooms.ids(catalogue, room, "services"), RoomWords.name_of(catalogue, room))):
		LapSpy_chimney_smoke.lap("chimney_smoke:35")
		return Hearth.SMITHY
	LapSpy_chimney_smoke.lap("chimney_smoke:36")
	return Hearth.COLD if lived.is_empty() else Hearth.HOME


static func lived_in(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_chimney_smoke.lap("chimney_smoke:40")
	if not catalogue.room_table.has(room):
		LapSpy_chimney_smoke.lap("chimney_smoke:41")
		return false
	LapSpy_chimney_smoke.lap("chimney_smoke:42")
	var title := WindowLight.words_of(RoomWords.name_of(catalogue, room))
	LapSpy_chimney_smoke.lap("chimney_smoke:43")
	if smithy_told(BakedRooms.ids(catalogue, room, "services"), ""):
		LapSpy_chimney_smoke.lap("chimney_smoke:44")
		return true
	LapSpy_chimney_smoke.lap("chimney_smoke:45")
	if BakedRooms.look_sky(catalogue, room) != BakedRooms.ROOFED and not dug_home(catalogue, room):
		LapSpy_chimney_smoke.lap("chimney_smoke:46")
		return false
	LapSpy_chimney_smoke.lap("chimney_smoke:47")
	var said := WindowLight.words_of(RoomWords.joined(catalogue, room))
	LapSpy_chimney_smoke.lap("chimney_smoke:48")
	return not EMPTY_WORDS.any(func(word: String) -> bool: return said.has(word)) \
		and not UNHEATED_NAMES.any(func(word: String) -> bool: return title.has(word))


static func dug_home(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_chimney_smoke.lap("chimney_smoke:53")
	if BakedRooms.flag(catalogue, room, "home"):
		LapSpy_chimney_smoke.lap("chimney_smoke:54")
		return true
	LapSpy_chimney_smoke.lap("chimney_smoke:55")
	return BakedRooms.word(catalogue, room, "culture") == "hobbit" and BakedRooms.flag(catalogue, room, "indoor") \
		and not BakedRooms.flag(catalogue, room, "cave")


static func smithy_told(services: PackedStringArray, title: String) -> bool:
	LapSpy_chimney_smoke.lap("chimney_smoke:60")
	var said := WindowLight.words_of(title)
	LapSpy_chimney_smoke.lap("chimney_smoke:61")
	if CLOTH_WORDS.any(func(word: String) -> bool: return said.has(word)):
		LapSpy_chimney_smoke.lap("chimney_smoke:62")
		return false
	LapSpy_chimney_smoke.lap("chimney_smoke:63")
	return SMITH_SERVICES.any(func(service: String) -> bool: return services.has(service)) \
		or SMITH_WORDS.any(func(word: String) -> bool: return said.has(word))


static func mouths(plan: Dictionary) -> PackedVector3Array:
	LapSpy_chimney_smoke.lap("chimney_smoke:68")
	var tops := PackedVector3Array()
	LapSpy_chimney_smoke.lap("chimney_smoke:69")
	var built_in := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MOUTHS_PATH)), "parts")
	LapSpy_chimney_smoke.lap("chimney_smoke:70")
	for item: Variant in TypedRead.arr(plan, "placements"):
		LapSpy_chimney_smoke.lap("chimney_smoke:71")
		var row := TypedRead.dict_of(item)
		LapSpy_chimney_smoke.lap("chimney_smoke:72")
		var part := TypedRead.text(row, "part")
		LapSpy_chimney_smoke.lap("chimney_smoke:73")
		var size := HouseKitParts.point(row, "size")
		LapSpy_chimney_smoke.lap("chimney_smoke:74")
		var top := HouseKitParts.point(row, "origin")
		LapSpy_chimney_smoke.lap("chimney_smoke:75")
		if part in FLUES:
			LapSpy_chimney_smoke.lap("chimney_smoke:76")
			top.y += size.y * 0.5
		elif part == STANDING_FLUE:
			LapSpy_chimney_smoke.lap("chimney_smoke:78")
			top.y += size.y
		else:
			LapSpy_chimney_smoke.lap("chimney_smoke:80")
			var seat := Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw"))), top)
			LapSpy_chimney_smoke.lap("chimney_smoke:81")
			for told: Variant in TypedRead.arr(built_in, part):
				LapSpy_chimney_smoke.lap("chimney_smoke:82")
				tops.append(seat * SmialModel.as_vector(told))
			LapSpy_chimney_smoke.lap("chimney_smoke:83")
			continue
		LapSpy_chimney_smoke.lap("chimney_smoke:84")
		var held := -1
		LapSpy_chimney_smoke.lap("chimney_smoke:85")
		for at: int in tops.size():
			LapSpy_chimney_smoke.lap("chimney_smoke:86")
			if Vector2(tops[at].x - top.x, tops[at].z - top.z).length() < SAME_STACK:
				LapSpy_chimney_smoke.lap("chimney_smoke:87")
				held = at
		LapSpy_chimney_smoke.lap("chimney_smoke:88")
		if held < 0:
			LapSpy_chimney_smoke.lap("chimney_smoke:89")
			tops.append(top)
		elif top.y > tops[held].y:
			LapSpy_chimney_smoke.lap("chimney_smoke:91")
			tops[held] = top
	LapSpy_chimney_smoke.lap("chimney_smoke:92")
	return tops


static func model_mouths(path: String, seat: Transform3D) -> PackedVector3Array:
	LapSpy_chimney_smoke.lap("chimney_smoke:96")
	var tops := PackedVector3Array()
	LapSpy_chimney_smoke.lap("chimney_smoke:97")
	var models := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MOUTHS_PATH)), "models")
	LapSpy_chimney_smoke.lap("chimney_smoke:98")
	for told: Variant in TypedRead.arr(models, path):
		LapSpy_chimney_smoke.lap("chimney_smoke:99")
		tops.append(seat * SmialModel.as_vector(told))
	LapSpy_chimney_smoke.lap("chimney_smoke:100")
	return tops


static func roof_top(plan: Dictionary) -> Vector3:
	LapSpy_chimney_smoke.lap("chimney_smoke:104")
	var best := Vector3.INF
	LapSpy_chimney_smoke.lap("chimney_smoke:105")
	for item: Variant in TypedRead.arr(plan, "placements"):
		LapSpy_chimney_smoke.lap("chimney_smoke:106")
		var row := TypedRead.dict_of(item)
		LapSpy_chimney_smoke.lap("chimney_smoke:107")
		if TypedRead.text(row, "layer") != "roof":
			LapSpy_chimney_smoke.lap("chimney_smoke:108")
			continue
		LapSpy_chimney_smoke.lap("chimney_smoke:109")
		var top := HouseKitParts.point(row, "origin")
		LapSpy_chimney_smoke.lap("chimney_smoke:110")
		top.y += HouseKitParts.point(row, "size").y * 0.5
		LapSpy_chimney_smoke.lap("chimney_smoke:111")
		if best == Vector3.INF or top.y > best.y:
			LapSpy_chimney_smoke.lap("chimney_smoke:112")
			best = top
	LapSpy_chimney_smoke.lap("chimney_smoke:113")
	return best


static func of_plan(holder: Node3D, plan: Dictionary, shift: Transform3D, hearth: Hearth, seed_key: String) -> Array[MeshInstance3D]:
	LapSpy_chimney_smoke.lap("chimney_smoke:117")
	var made: Array[MeshInstance3D] = []
	LapSpy_chimney_smoke.lap("chimney_smoke:118")
	if hearth == Hearth.COLD:
		LapSpy_chimney_smoke.lap("chimney_smoke:119")
		return made
	LapSpy_chimney_smoke.lap("chimney_smoke:120")
	var tops := mouths(plan)
	LapSpy_chimney_smoke.lap("chimney_smoke:121")
	if tops.is_empty() and hearth == Hearth.SMITHY:
		LapSpy_chimney_smoke.lap("chimney_smoke:122")
		var ridge := roof_top(plan)
		LapSpy_chimney_smoke.lap("chimney_smoke:123")
		if ridge != Vector3.INF:
			LapSpy_chimney_smoke.lap("chimney_smoke:124")
			tops.append(ridge)
	LapSpy_chimney_smoke.lap("chimney_smoke:125")
	for at: Vector3 in tops:
		LapSpy_chimney_smoke.lap("chimney_smoke:126")
		made.append(rise(holder, shift * at, hearth, seed_key))
	LapSpy_chimney_smoke.lap("chimney_smoke:127")
	return made


static func rise(holder: Node3D, at: Vector3, hearth: Hearth, seed_key: String) -> MeshInstance3D:
	LapSpy_chimney_smoke.lap("chimney_smoke:131")
	var smoke := MeshInstance3D.new()
	LapSpy_chimney_smoke.lap("chimney_smoke:132")
	smoke.name = LABEL
	LapSpy_chimney_smoke.lap("chimney_smoke:133")
	smoke.mesh = plume()
	LapSpy_chimney_smoke.lap("chimney_smoke:134")
	smoke.position = at
	LapSpy_chimney_smoke.lap("chimney_smoke:135")
	var look := LOOKS[hearth]
	LapSpy_chimney_smoke.lap("chimney_smoke:136")
	var own := float(absi(("%s|%.1f|%.1f" % [seed_key, at.x, at.z]).hash()) % STEPS) / STEPS
	LapSpy_chimney_smoke.lap("chimney_smoke:137")
	smoke.material_override = MaterialLibrary.shaded_with(SHADER, {"smoke_look": Vector3(look.x, look.y, own)})
	LapSpy_chimney_smoke.lap("chimney_smoke:138")
	DrawReach.none(smoke)
	LapSpy_chimney_smoke.lap("chimney_smoke:139")
	DrawReach.camera_end(smoke, REACH, REACH_MARGIN, true)
	LapSpy_chimney_smoke.lap("chimney_smoke:140")
	holder.add_child(smoke)
	LapSpy_chimney_smoke.lap("chimney_smoke:141")
	return smoke


static func is_smoke(node: MeshInstance3D) -> bool:
	LapSpy_chimney_smoke.lap("chimney_smoke:145")
	return node != null and node.mesh != null and node.mesh == _plume


static func plume() -> ArrayMesh:
	LapSpy_chimney_smoke.lap("chimney_smoke:149")
	if _plume != null:
		LapSpy_chimney_smoke.lap("chimney_smoke:150")
		return _plume
	LapSpy_chimney_smoke.lap("chimney_smoke:151")
	var tool := SurfaceTool.new()
	LapSpy_chimney_smoke.lap("chimney_smoke:152")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_chimney_smoke.lap("chimney_smoke:153")
	tool.set_normal(Vector3.UP)
	LapSpy_chimney_smoke.lap("chimney_smoke:154")
	for puff: int in PUFFS:
		LapSpy_chimney_smoke.lap("chimney_smoke:155")
		tool.set_uv2(Vector2(float(puff) / PUFFS, fposmod(puff * HouseKitCrown.GOLDEN, 1.0)))
		LapSpy_chimney_smoke.lap("chimney_smoke:156")
		for corner: Vector2 in [Vector2.ZERO, Vector2.ONE, Vector2.RIGHT, Vector2.ZERO, Vector2.DOWN, Vector2.ONE]:
			LapSpy_chimney_smoke.lap("chimney_smoke:157")
			tool.set_uv(corner)
			LapSpy_chimney_smoke.lap("chimney_smoke:158")
			tool.add_vertex(Vector3.ZERO)
	LapSpy_chimney_smoke.lap("chimney_smoke:159")
	_plume = GpuReadback.made(tool)
	LapSpy_chimney_smoke.lap("chimney_smoke:160")
	var wide := DRIFT + PUFF_MOST
	LapSpy_chimney_smoke.lap("chimney_smoke:161")
	_plume.custom_aabb = AABB(Vector3(-wide, -PUFF_MOST, -wide), Vector3(wide * 2.0, RISE + PUFF_MOST * 2.0, wide * 2.0))
	LapSpy_chimney_smoke.lap("chimney_smoke:162")
	return _plume


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_chimney_smoke.lap("chimney_smoke:166")
	var holder := Node3D.new()
	LapSpy_chimney_smoke.lap("chimney_smoke:167")
	rise(holder, Vector3.ZERO, Hearth.HOME, "warm")
	LapSpy_chimney_smoke.lap("chimney_smoke:168")
	return [{"piece": holder, "bare": true}]
