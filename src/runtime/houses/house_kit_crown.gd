class_name HouseKitCrown
extends RefCounted
const LapSpy_house_kit_crown = preload("res://tools/lap_spy.gd")

const PATH: String = "res://data/house_kit/bree_crowns.json"
const ROOM_CROWNS_PATH: String = "res://data/house_kit/beorn_crowns.json"
const SHACK_CROWNS_PATH: String = "res://data/house_kit/shack_crowns.json"
const ROOF_CROWNS_PATH: String = "res://data/house_kit/roof_crowns.json"
const FORNOST_PATH: String = "res://data/house_kit/fornost_crowns.json"
const STREETS_PATH := "res://data/house_kit/street_widths.json"
const RING_PATH := "res://data/house_kit/ring_houses.json"
const OUTER_PATH: String = "res://data/house_kit/outer_crowns.json"
const OUTER_FILES: Array[String] = [OUTER_PATH, "res://data/house_kit/outer/forts.json", "res://data/house_kit/outer/homes.json",
	"res://data/house_kit/outer/hobbit.json", "res://data/house_kit/outer/rock_homes.json",
	"res://data/house_kit/outer/ruins.json"]
const PLAIN_FOLDER: String = "res://data/house_kit/plain/"
const HOBBIT_FOLDER: String = "res://data/house_kit/hobbit/"
const PLAN_FOLDERS: Array[String] = [PLAIN_FOLDER, HOBBIT_FOLDER]
const DETAIL_PATH: String = "res://data/house_kit/detail_levels.json"
const PLOT_FOLDER: String = "res://data/house_kit/plots/"
const SHELL_FOLDER: String = "res://data/house_kit/shells/"
const DOOR_SIDE_META: StringName = &"house_kit_door_side"
const DOOR_FOOT_META: StringName = &"house_kit_door_foot"
const NO_LAMP_META: StringName = &"house_kit_no_lamp"
const PLAN_FOOT_META: StringName = &"house_kit_plan_foot"
const TURF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_turf.gdshader")
const TURF_FALLBACK: Color = Color("6f8a4a")
const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")
const PROUD: float = 0.46
const OLD: float = 0.55
const GROUND_PARTS: Array[String] = ["home_foot", "home_foot_corner", "home_wood_stack", "home_fallen_boards"]
const GROUND_STONE: String = "home_stone"
const GOLDEN: float = 0.6180339887498949
const LAP: float = 0.01
const LAP_STEP: float = 0.016
const ROOM_WALL_PARTS: Array[String] = ["tower_wall", "ashlar"]
const ROOM_WALL: float = 2.0
const BESIDE := "beside_the_roof"
const WALLED := "walls_its_room"
const ANNEX: String = "TowerAnnex"
const WALL_BODY_PARTS: Array[String] = [
	"wall", "wall_half", "base_course", "ashlar", "ashlar_half", "ashlar_end",
	"pier_corner", "pier_wall", "pier_inner",
]


static func detail_levels() -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:47")
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(DETAIL_PATH)), "levels")


static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	LapSpy_house_kit_crown.lap("house_kit_crown:51")
	if v is float:
		LapSpy_house_kit_crown.lap("house_kit_crown:52")
		var fv: float = v
		LapSpy_house_kit_crown.lap("house_kit_crown:53")
		return fv
	LapSpy_house_kit_crown.lap("house_kit_crown:54")
	if v is int:
		LapSpy_house_kit_crown.lap("house_kit_crown:55")
		var iv: int = v
		LapSpy_house_kit_crown.lap("house_kit_crown:56")
		return float(iv)
	LapSpy_house_kit_crown.lap("house_kit_crown:57")
	return fallback


static func _as_int(v: Variant, fallback: int = 0) -> int:
	LapSpy_house_kit_crown.lap("house_kit_crown:61")
	if v is int:
		LapSpy_house_kit_crown.lap("house_kit_crown:62")
		var iv: int = v
		LapSpy_house_kit_crown.lap("house_kit_crown:63")
		return iv
	LapSpy_house_kit_crown.lap("house_kit_crown:64")
	if v is float:
		LapSpy_house_kit_crown.lap("house_kit_crown:65")
		var fv: float = v
		LapSpy_house_kit_crown.lap("house_kit_crown:66")
		return int(fv)
	LapSpy_house_kit_crown.lap("house_kit_crown:67")
	return fallback


static func _as_vec3(v: Variant) -> Vector3:
	LapSpy_house_kit_crown.lap("house_kit_crown:71")
	if v is Array:
		LapSpy_house_kit_crown.lap("house_kit_crown:72")
		var a: Array = v
		LapSpy_house_kit_crown.lap("house_kit_crown:73")
		if a.size() >= 3:
			LapSpy_house_kit_crown.lap("house_kit_crown:74")
			return Vector3(_as_float(a[0]), _as_float(a[1]), _as_float(a[2]))
	LapSpy_house_kit_crown.lap("house_kit_crown:75")
	return Vector3.ZERO


static func _room_groups() -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:79")
	var doc: Dictionary = JsonFile.fixed(FORNOST_PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:80")
	return TypedRead.dict(doc, "room_groups")


static func wall_plans(map_data: MapCatalogue) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:84")
	var plans := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "crowns").duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:85")
	for row: Variant in BakedEdges.plots_on(map_data):
		LapSpy_house_kit_crown.lap("house_kit_crown:86")
		var plot := TypedRead.dict_of(row)
		LapSpy_house_kit_crown.lap("house_kit_crown:87")
		var rooms := TypedRead.arr(plot, "rooms")
		LapSpy_house_kit_crown.lap("house_kit_crown:88")
		var plan := stood_on(rooms, TypedRead.dict_of(JsonFile.fixed(PLOT_FOLDER + TypedRead.text(plot, "design") + ".json")))
		LapSpy_house_kit_crown.lap("house_kit_crown:89")
		if not plan.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:90")
			plans[rooms[0]] = plan
	LapSpy_house_kit_crown.lap("house_kit_crown:91")
	plans.merge(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROOM_CROWNS_PATH)), "crowns"), true)
	LapSpy_house_kit_crown.lap("house_kit_crown:92")
	plans.merge(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(SHACK_CROWNS_PATH)), "crowns"), true)
	LapSpy_house_kit_crown.lap("house_kit_crown:93")
	return plans


static func stood_on(rooms: Array, design: Dictionary) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:97")
	var cells := TypedRead.arr(design, "rooms")
	LapSpy_house_kit_crown.lap("house_kit_crown:98")
	if rooms.is_empty() or cells.size() != rooms.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:99")
		push_error("a plot house of %d rooms stands on %s" % [cells.size(), rooms])
		LapSpy_house_kit_crown.lap("house_kit_crown:100")
		return {}
	LapSpy_house_kit_crown.lap("house_kit_crown:101")
	var plan := design.duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:102")
	var made := TypedRead.dict(design, "frames")
	LapSpy_house_kit_crown.lap("house_kit_crown:103")
	var frames := {}
	LapSpy_house_kit_crown.lap("house_kit_crown:104")
	for i: int in rooms.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:105")
		if made.has(cells[i]):
			LapSpy_house_kit_crown.lap("house_kit_crown:106")
			frames[rooms[i]] = made[cells[i]]
	LapSpy_house_kit_crown.lap("house_kit_crown:107")
	plan["rooms"] = rooms
	LapSpy_house_kit_crown.lap("house_kit_crown:108")
	plan["frames"] = frames
	LapSpy_house_kit_crown.lap("house_kit_crown:109")
	if design.has(HouseWays.DOORS):
		LapSpy_house_kit_crown.lap("house_kit_crown:110")
		plan[HouseWays.DOORS] = HouseWays.on_rooms(design, rooms)
	LapSpy_house_kit_crown.lap("house_kit_crown:111")
	if design.has(HouseWays.PAINTED):
		LapSpy_house_kit_crown.lap("house_kit_crown:112")
		plan[HouseWays.PAINTED] = HouseWays.part_on_rooms(TypedRead.dict(design, HouseWays.PAINTED), cells, rooms)
	LapSpy_house_kit_crown.lap("house_kit_crown:113")
	return plan


static func town_crowns(space: StringName) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:117")
	for path: String in [PATH, FORNOST_PATH]:
		LapSpy_house_kit_crown.lap("house_kit_crown:118")
		var doc := TypedRead.dict_of(JsonFile.fixed(path))
		LapSpy_house_kit_crown.lap("house_kit_crown:119")
		if TypedRead.text(doc, "space") == space:
			LapSpy_house_kit_crown.lap("house_kit_crown:120")
			return TypedRead.dict(doc, "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:121")
	return {}


# Authored widths in metres at each end and the centre. An unspecified
# end opens into the adjoining square. The floor and both curbs share this profile.
static func street_profile(room: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:127")
	var doc: Dictionary = JsonFile.fixed(STREETS_PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:128")
	return TypedRead.dict(doc, room)

static func street_widths(room: String) -> Vector4:
	LapSpy_house_kit_crown.lap("house_kit_crown:131")
	var profile := street_profile(room)
	LapSpy_house_kit_crown.lap("house_kit_crown:132")
	if profile.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:133")
		return Vector4.ZERO
	LapSpy_house_kit_crown.lap("house_kit_crown:134")
	var east_west := TypedRead.text(profile, "axis") == "ew"
	LapSpy_house_kit_crown.lap("house_kit_crown:135")
	return Vector4(TypedRead.num(profile, "west" if east_west else "north"), TypedRead.num(profile, "centre"),
		TypedRead.num(profile, "east" if east_west else "south"), 1.0 if east_west else 0.0)


static func gate_model(edge: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:140")
	var doc: Dictionary = JsonFile.fixed(PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:141")
	return TypedRead.dict(TypedRead.dict(doc, "gate_models"), edge)


static func ironwork(size: Vector3, bars: int) -> ArrayMesh:
	LapSpy_house_kit_crown.lap("house_kit_crown:145")
	var tool := SurfaceTool.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:146")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_house_kit_crown.lap("house_kit_crown:147")
	var rail := size.z
	LapSpy_house_kit_crown.lap("house_kit_crown:148")
	var pitch := (size.x - rail) / (bars - 1)
	LapSpy_house_kit_crown.lap("house_kit_crown:149")
	for i: int in bars:
		LapSpy_house_kit_crown.lap("house_kit_crown:150")
		var x := pitch * (i - (bars - 1) * 0.5)
		LapSpy_house_kit_crown.lap("house_kit_crown:151")
		var width := rail if i == 0 or i == bars - 1 else rail * 0.72
		LapSpy_house_kit_crown.lap("house_kit_crown:152")
		_append_box(tool, Vector3(width, size.y, rail * 0.62), Transform3D(Basis.IDENTITY, Vector3(x, size.y * 0.5, 0)))
		LapSpy_house_kit_crown.lap("house_kit_crown:153")
		for y: float in [0.19, 0.76]:
			LapSpy_house_kit_crown.lap("house_kit_crown:154")
			_append_box(tool, Vector3(rail, rail * 1.38, rail), Transform3D(Basis.IDENTITY, Vector3(x, size.y * y, 0)))
	LapSpy_house_kit_crown.lap("house_kit_crown:155")
	for y: float in [0.07, 0.19, 0.76, 0.95]:
		LapSpy_house_kit_crown.lap("house_kit_crown:156")
		_append_box(tool, Vector3(size.x, rail, rail * 0.8), Transform3D(Basis.IDENTITY, Vector3(0, size.y * y, 0)))
	LapSpy_house_kit_crown.lap("house_kit_crown:157")
	var mesh := GpuReadback.made(tool)
	LapSpy_house_kit_crown.lap("house_kit_crown:158")
	mesh.surface_set_material(0, MaterialLibrary.standard(Color("484448"), 0.64, 0, 0.55))
	LapSpy_house_kit_crown.lap("house_kit_crown:159")
	return mesh


static func outer_row(key: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:163")
	for path: String in OUTER_FILES:
		LapSpy_house_kit_crown.lap("house_kit_crown:164")
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		LapSpy_house_kit_crown.lap("house_kit_crown:165")
		if spaces.has(key):
			LapSpy_house_kit_crown.lap("house_kit_crown:166")
			return TypedRead.dict(spaces, key)
	LapSpy_house_kit_crown.lap("house_kit_crown:167")
	return {}


static func portal_plan(space_id: String, way: String = "", whole: bool = true) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:171")
	var of_way := outer_row(space_id + "|" + way)
	LapSpy_house_kit_crown.lap("house_kit_crown:172")
	var row := outer_row(space_id) if whole and of_way.is_empty() else of_way
	LapSpy_house_kit_crown.lap("house_kit_crown:173")
	return {} if TypedRead.flag(row, "legend") else row


static func gem_plan(space_id: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:177")
	var src := outer_row(space_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:178")
	return src if TypedRead.flag(src, "gem") else {}


static func portal_ids() -> Array[String]:
	LapSpy_house_kit_crown.lap("house_kit_crown:182")
	var found: Array[String] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:183")
	for path: String in OUTER_FILES:
		LapSpy_house_kit_crown.lap("house_kit_crown:184")
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		LapSpy_house_kit_crown.lap("house_kit_crown:185")
		for key: String in spaces:
			LapSpy_house_kit_crown.lap("house_kit_crown:186")
			if not TypedRead.flag(TypedRead.dict(spaces, key), "gem"):
				LapSpy_house_kit_crown.lap("house_kit_crown:187")
				found.append(key)
	LapSpy_house_kit_crown.lap("house_kit_crown:188")
	return found


static func way_ids() -> Array[String]:
	LapSpy_house_kit_crown.lap("house_kit_crown:192")
	var found: Array[String] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:193")
	for key: String in portal_ids():
		LapSpy_house_kit_crown.lap("house_kit_crown:194")
		if not key.contains("|") and portal_plan(key).has("way"):
			LapSpy_house_kit_crown.lap("house_kit_crown:195")
			found.append(key)
	LapSpy_house_kit_crown.lap("house_kit_crown:196")
	return found


static func has_space(space_id: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:200")
	return not portal_plan(space_id).is_empty()


static func _roof_cap(tool: SurfaceTool, size: Vector3, pose: Transform3D, straw: bool) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:204")
	var profile := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, -0.3),
		Vector2(0.35, 1), Vector2(-0.35, 1), Vector2(-1, -0.3)])
	LapSpy_house_kit_crown.lap("house_kit_crown:206")
	if straw:
		LapSpy_house_kit_crown.lap("house_kit_crown:207")
		profile.clear()
		LapSpy_house_kit_crown.lap("house_kit_crown:208")
		for i: int in 10:
			LapSpy_house_kit_crown.lap("house_kit_crown:209")
			var angle := TAU * i / 10.0
			LapSpy_house_kit_crown.lap("house_kit_crown:210")
			profile.append(Vector2(cos(angle), sin(angle) / sin(TAU * 0.2)))
	LapSpy_house_kit_crown.lap("house_kit_crown:211")
	var verts: Array[Vector3] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:212")
	var faces: Array = []
	LapSpy_house_kit_crown.lap("house_kit_crown:213")
	var count := profile.size()
	LapSpy_house_kit_crown.lap("house_kit_crown:214")
	for sign_x: float in [-1.0, 1.0]:
		LapSpy_house_kit_crown.lap("house_kit_crown:215")
		var end: Array[int] = []
		LapSpy_house_kit_crown.lap("house_kit_crown:216")
		for pt: Vector2 in profile:
			LapSpy_house_kit_crown.lap("house_kit_crown:217")
			end.append(verts.size())
			LapSpy_house_kit_crown.lap("house_kit_crown:218")
			verts.append(size * Vector3(sign_x, pt.y, pt.x) * 0.5)
		LapSpy_house_kit_crown.lap("house_kit_crown:219")
		faces.append(end)
	LapSpy_house_kit_crown.lap("house_kit_crown:220")
	for i: int in count:
		LapSpy_house_kit_crown.lap("house_kit_crown:221")
		var j := (i + 1) % count
		LapSpy_house_kit_crown.lap("house_kit_crown:222")
		faces.append([i, j, count + j, count + i])
	LapSpy_house_kit_crown.lap("house_kit_crown:223")
	_hull_faces(tool, verts, faces, pose, size.x)


static func _append_hull(tool: SurfaceTool, points_v: Variant, faces_v: Variant, xform: Transform3D, fall: Dictionary, face_uv: Array) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:227")
	if not points_v is Array or not faces_v is Array:
		LapSpy_house_kit_crown.lap("house_kit_crown:228")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:229")
	var points_arr: Array = points_v
	LapSpy_house_kit_crown.lap("house_kit_crown:230")
	var at: Array[Vector3] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:231")
	for pv: Variant in points_arr:
		LapSpy_house_kit_crown.lap("house_kit_crown:232")
		at.append(_as_vec3(pv))
	LapSpy_house_kit_crown.lap("house_kit_crown:233")
	var faces: Array = faces_v
	LapSpy_house_kit_crown.lap("house_kit_crown:234")
	_hull_faces(tool, at, faces, xform, 0.0, fall, face_uv)


static func _hull_faces(tool: SurfaceTool, at: Array[Vector3], faces_arr: Array, xform: Transform3D, cap_length: float, fall: Dictionary = {}, face_uv: Array = []) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:238")
	if at.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:239")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:240")
	var centre := Vector3.ZERO
	LapSpy_house_kit_crown.lap("house_kit_crown:241")
	for pt: Vector3 in at:
		LapSpy_house_kit_crown.lap("house_kit_crown:242")
		centre += pt
	LapSpy_house_kit_crown.lap("house_kit_crown:243")
	centre /= float(at.size())
	LapSpy_house_kit_crown.lap("house_kit_crown:244")
	var ties := maxf(1.0, roundf(cap_length / 0.92))
	LapSpy_house_kit_crown.lap("house_kit_crown:245")
	var basis: Basis = xform.basis
	LapSpy_house_kit_crown.lap("house_kit_crown:246")
	for index: int in faces_arr.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:247")
		var fv: Variant = faces_arr[index]
		LapSpy_house_kit_crown.lap("house_kit_crown:248")
		if not fv is Array:
			LapSpy_house_kit_crown.lap("house_kit_crown:249")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:250")
		var face: Array = fv
		LapSpy_house_kit_crown.lap("house_kit_crown:251")
		if face.size() < 3:
			LapSpy_house_kit_crown.lap("house_kit_crown:252")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:253")
		var marks: Array = []
		LapSpy_house_kit_crown.lap("house_kit_crown:254")
		if not face_uv.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:255")
			marks = face_uv[index]
		LapSpy_house_kit_crown.lap("house_kit_crown:256")
		var mid := Vector3.ZERO
		LapSpy_house_kit_crown.lap("house_kit_crown:257")
		var low := INF
		LapSpy_house_kit_crown.lap("house_kit_crown:258")
		var high := -INF
		LapSpy_house_kit_crown.lap("house_kit_crown:259")
		for iv: Variant in face:
			LapSpy_house_kit_crown.lap("house_kit_crown:260")
			var vertex := at[_as_int(iv)]
			LapSpy_house_kit_crown.lap("house_kit_crown:261")
			mid += vertex
			LapSpy_house_kit_crown.lap("house_kit_crown:262")
			low = minf(low, vertex.y)
			LapSpy_house_kit_crown.lap("house_kit_crown:263")
			high = maxf(high, vertex.y)
		LapSpy_house_kit_crown.lap("house_kit_crown:264")
		mid /= float(face.size())
		LapSpy_house_kit_crown.lap("house_kit_crown:265")
		var top := high
		LapSpy_house_kit_crown.lap("house_kit_crown:266")
		if not fall.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:267")
			low = _as_float(fall["eave"])
			LapSpy_house_kit_crown.lap("house_kit_crown:268")
			high = _as_float(fall["ridge"])
		LapSpy_house_kit_crown.lap("house_kit_crown:269")
		var first: Vector3 = at[_as_int(face[0])]
		LapSpy_house_kit_crown.lap("house_kit_crown:270")
		for k: int in range(1, face.size() - 1):
			LapSpy_house_kit_crown.lap("house_kit_crown:271")
			var b: Vector3 = at[_as_int(face[k])]
			LapSpy_house_kit_crown.lap("house_kit_crown:272")
			var c: Vector3 = at[_as_int(face[k + 1])]
			LapSpy_house_kit_crown.lap("house_kit_crown:273")
			var normal: Vector3 = (b - first).cross(c - first)
			LapSpy_house_kit_crown.lap("house_kit_crown:274")
			if normal.length() < 1e-9:
				LapSpy_house_kit_crown.lap("house_kit_crown:275")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:276")
			normal = normal.normalized()
			LapSpy_house_kit_crown.lap("house_kit_crown:277")
			var outward: bool = normal.dot(mid - centre) > 0.0
			LapSpy_house_kit_crown.lap("house_kit_crown:278")
			if not outward:
				LapSpy_house_kit_crown.lap("house_kit_crown:279")
				normal = -normal
			LapSpy_house_kit_crown.lap("house_kit_crown:280")
			var wn: Vector3 = (basis * normal).normalized()
			LapSpy_house_kit_crown.lap("house_kit_crown:281")
			for corner: int in [0, k + 1 if outward else k, k if outward else k + 1]:
				LapSpy_house_kit_crown.lap("house_kit_crown:282")
				var pt: Vector3 = at[_as_int(face[corner])]
				LapSpy_house_kit_crown.lap("house_kit_crown:283")
				tool.set_normal(wn)
				LapSpy_house_kit_crown.lap("house_kit_crown:284")
				if cap_length > 0.0:
					LapSpy_house_kit_crown.lap("house_kit_crown:285")
					tool.set_uv2(Vector2(-1, (pt.x / cap_length + 0.5) * ties))
				else:
					LapSpy_house_kit_crown.lap("house_kit_crown:287")
					tool.set_uv2(Vector2(pt.y - low, high - pt.y))
				LapSpy_house_kit_crown.lap("house_kit_crown:288")
				if not fall.is_empty():
					LapSpy_house_kit_crown.lap("house_kit_crown:289")
					tool.set_uv(_course_mark(fall, pt, xform * pt, top, wn))
				elif not marks.is_empty():
					LapSpy_house_kit_crown.lap("house_kit_crown:291")
					var mark: Array = marks[corner]
					LapSpy_house_kit_crown.lap("house_kit_crown:292")
					tool.set_uv(Vector2(_as_float(mark[0]), _as_float(mark[1])))
				LapSpy_house_kit_crown.lap("house_kit_crown:293")
				tool.add_vertex(xform * pt)
	LapSpy_house_kit_crown.lap("house_kit_crown:294")
	tool.set_uv2(Vector2.ZERO)
	LapSpy_house_kit_crown.lap("house_kit_crown:295")
	if not fall.is_empty() or not face_uv.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:296")
		tool.set_uv(Vector2.ZERO)


static func _course_mark(fall: Dictionary, at: Vector3, laid: Vector3, top: float, normal: Vector3) -> Vector2:
	LapSpy_house_kit_crown.lap("house_kit_crown:300")
	if normal.y < 0.05 or normal.y > 0.999:
		LapSpy_house_kit_crown.lap("house_kit_crown:301")
		return Vector2.ZERO
	LapSpy_house_kit_crown.lap("house_kit_crown:302")
	var down := Vector3.UP.cross(normal).normalized().cross(normal)
	LapSpy_house_kit_crown.lap("house_kit_crown:303")
	var along := _as_float(fall["run"]) + (top - at.y) / -down.y
	LapSpy_house_kit_crown.lap("house_kit_crown:304")
	var valley := TypedRead.arr(fall, "valley")
	LapSpy_house_kit_crown.lap("house_kit_crown:305")
	var near := _as_float(valley[0]) + _as_float(valley[1]) * at.x + _as_float(valley[2]) * at.z if valley.size() == 3 else 0.0
	LapSpy_house_kit_crown.lap("house_kit_crown:306")
	return Vector2(near, along - laid.dot(down))


static func _append_primitive(tool: SurfaceTool, arrays: Array, xform: Transform3D) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:310")
	if arrays.size() <= Mesh.ARRAY_NORMAL:
		LapSpy_house_kit_crown.lap("house_kit_crown:311")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:312")
	var verts_v: Variant = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_house_kit_crown.lap("house_kit_crown:313")
	var norms_v: Variant = arrays[Mesh.ARRAY_NORMAL]
	LapSpy_house_kit_crown.lap("house_kit_crown:314")
	if not verts_v is PackedVector3Array or not norms_v is PackedVector3Array:
		LapSpy_house_kit_crown.lap("house_kit_crown:315")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:316")
	var verts: PackedVector3Array = verts_v
	LapSpy_house_kit_crown.lap("house_kit_crown:317")
	var norms: PackedVector3Array = norms_v
	LapSpy_house_kit_crown.lap("house_kit_crown:318")
	var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
	LapSpy_house_kit_crown.lap("house_kit_crown:319")
	var basis: Basis = xform.basis
	LapSpy_house_kit_crown.lap("house_kit_crown:320")
	if idx_v is PackedInt32Array:
		LapSpy_house_kit_crown.lap("house_kit_crown:321")
		var idx: PackedInt32Array = idx_v
		LapSpy_house_kit_crown.lap("house_kit_crown:322")
		if idx.size() > 0:
			LapSpy_house_kit_crown.lap("house_kit_crown:323")
			for i: int in range(idx.size()):
				LapSpy_house_kit_crown.lap("house_kit_crown:324")
				var k: int = idx[i]
				LapSpy_house_kit_crown.lap("house_kit_crown:325")
				tool.set_normal((basis * norms[k]).normalized())
				LapSpy_house_kit_crown.lap("house_kit_crown:326")
				tool.add_vertex(xform * verts[k])
			LapSpy_house_kit_crown.lap("house_kit_crown:327")
			return
	LapSpy_house_kit_crown.lap("house_kit_crown:328")
	for k: int in range(verts.size()):
		LapSpy_house_kit_crown.lap("house_kit_crown:329")
		tool.set_normal((basis * norms[k]).normalized())
		LapSpy_house_kit_crown.lap("house_kit_crown:330")
		tool.add_vertex(xform * verts[k])


const HEAD_DEEP: float = 0.32
const HEAD_BACK: float = 0.18


static func bearing_mesh(roof: MapRoof) -> ArrayMesh:
	LapSpy_house_kit_crown.lap("house_kit_crown:338")
	var tool := SurfaceTool.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:339")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_house_kit_crown.lap("house_kit_crown:340")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	LapSpy_house_kit_crown.lap("house_kit_crown:341")
	var any := false
	LapSpy_house_kit_crown.lap("house_kit_crown:342")
	var gable := TypedRead.num(roof.wall_head, "deep")
	LapSpy_house_kit_crown.lap("house_kit_crown:343")
	var deep := gable if gable > 0.0 else HEAD_DEEP
	LapSpy_house_kit_crown.lap("house_kit_crown:344")
	var back := 0.0 if gable > 0.0 else HEAD_BACK
	LapSpy_house_kit_crown.lap("house_kit_crown:345")
	var plan := TypedRead.dict(BuildingIndex.resolved(roof.map_catalogue, "crowns"), roof.anchor_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:346")
	for i: int in roof.rooms.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:347")
		var ground := BuildingIndex.room_rect(plan, roof.rooms[i])
		LapSpy_house_kit_crown.lap("house_kit_crown:348")
		var planned := ground.has_area()
		LapSpy_house_kit_crown.lap("house_kit_crown:349")
		if planned and roof.rooms.find(roof.rooms[i]) != i:
			LapSpy_house_kit_crown.lap("house_kit_crown:350")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:351")
		var plot := (ground.size if planned else BuildingIndex.plot_of(plan)) * Grid.SIZE / Vector2(roof.own_measure.x, roof.own_measure.z)
		LapSpy_house_kit_crown.lap("house_kit_crown:352")
		var heights: PackedFloat32Array = roof.bearings.get(roof.rooms[i], PackedFloat32Array())
		LapSpy_house_kit_crown.lap("house_kit_crown:353")
		for side: int in heights.size():
			LapSpy_house_kit_crown.lap("house_kit_crown:354")
			var foot := heights[side]
			LapSpy_house_kit_crown.lap("house_kit_crown:355")
			if foot <= 0.0 or foot >= roof.base or is_equal_approx(foot, roof.base):
				LapSpy_house_kit_crown.lap("house_kit_crown:356")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:357")
			var step := Grid.OFFSETS[side]
			LapSpy_house_kit_crown.lap("house_kit_crown:358")
			if BuildingIndex.room_beyond(plan, roof.rooms[i], side) if planned else roof.cells.has(roof.cells[i] + step):
				LapSpy_house_kit_crown.lap("house_kit_crown:359")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:360")
			var out := MapRoof.offset(step).normalized()
			LapSpy_house_kit_crown.lap("house_kit_crown:361")
			var middle := Vector3(ground.get_center().x, 0.0, -ground.get_center().y) * Grid.SIZE if planned else MapRoof.offset(roof.cells[i] - anchor)
			LapSpy_house_kit_crown.lap("house_kit_crown:362")
			middle.y = (roof.base + foot) * 0.5
			LapSpy_house_kit_crown.lap("house_kit_crown:363")
			middle += out * ((plot.x if step.x else plot.y) * 0.5 - back)
			LapSpy_house_kit_crown.lap("house_kit_crown:364")
			var size := Vector3(deep, roof.base - foot, plot.y) if step.x else Vector3(plot.x, roof.base - foot, deep)
			LapSpy_house_kit_crown.lap("house_kit_crown:365")
			_append_box(tool, size, Transform3D(Basis.IDENTITY, middle))
			LapSpy_house_kit_crown.lap("house_kit_crown:366")
			any = true
	LapSpy_house_kit_crown.lap("house_kit_crown:367")
	return GpuReadback.made(tool) if any else null


static func lapped(boards: Array[AABB], out: Vector3) -> Array[AABB]:
	LapSpy_house_kit_crown.lap("house_kit_crown:371")
	var laid: Array[AABB] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:372")
	for i: int in boards.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:373")
		var before := maxi(i - 1, 0)
		LapSpy_house_kit_crown.lap("house_kit_crown:374")
		var after := mini(i + 1, boards.size() - 1)
		LapSpy_house_kit_crown.lap("house_kit_crown:375")
		var way := (boards[after].get_center() - boards[before].get_center()).abs()
		LapSpy_house_kit_crown.lap("house_kit_crown:376")
		var axis := Vector3.AXIS_X if way.x > way.z else Vector3.AXIS_Z
		LapSpy_house_kit_crown.lap("house_kit_crown:377")
		var board := boards[i]
		LapSpy_house_kit_crown.lap("house_kit_crown:378")
		var wide := maxf(board.size[axis], way[axis] / maxi(after - before, 1) + LAP)
		LapSpy_house_kit_crown.lap("house_kit_crown:379")
		var lap := (wide - board.size[axis]) * 0.5
		LapSpy_house_kit_crown.lap("house_kit_crown:380")
		var rising := boards[after].get_center()[axis] > boards[before].get_center()[axis]
		LapSpy_house_kit_crown.lap("house_kit_crown:381")
		var below := (i > 0) if rising else (i < boards.size() - 1)
		LapSpy_house_kit_crown.lap("house_kit_crown:382")
		var above := (i < boards.size() - 1) if rising else (i > 0)
		LapSpy_house_kit_crown.lap("house_kit_crown:383")
		if below:
			LapSpy_house_kit_crown.lap("house_kit_crown:384")
			board.position[axis] -= lap
			LapSpy_house_kit_crown.lap("house_kit_crown:385")
			board.size[axis] += lap
		LapSpy_house_kit_crown.lap("house_kit_crown:386")
		if above:
			LapSpy_house_kit_crown.lap("house_kit_crown:387")
			board.size[axis] += lap
		LapSpy_house_kit_crown.lap("house_kit_crown:388")
		board.position += out * LAP_STEP * (i % 2)
		LapSpy_house_kit_crown.lap("house_kit_crown:389")
		laid.append(board)
	LapSpy_house_kit_crown.lap("house_kit_crown:390")
	return laid


static func add_course(holder: Node3D, label: String, boxes: Array[AABB], material: Material) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:394")
	var beams: Array[Transform3D] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:395")
	for box: AABB in boxes:
		LapSpy_house_kit_crown.lap("house_kit_crown:396")
		beams.append(Transform3D(Basis.from_scale(box.size), box.get_center()))
	LapSpy_house_kit_crown.lap("house_kit_crown:397")
	add_beams(holder, label, beams, material)

static func add_beams(holder: Node3D, label: String, beams: Array[Transform3D], material: Material) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:400")
	var tool := SurfaceTool.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:401")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_house_kit_crown.lap("house_kit_crown:402")
	for beam: Transform3D in beams:
		LapSpy_house_kit_crown.lap("house_kit_crown:403")
		_append_box(tool, Vector3.ONE, beam)
	LapSpy_house_kit_crown.lap("house_kit_crown:404")
	var course := MeshInstance3D.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:405")
	course.name = label
	LapSpy_house_kit_crown.lap("house_kit_crown:406")
	course.mesh = GpuReadback.made(tool)
	LapSpy_house_kit_crown.lap("house_kit_crown:407")
	course.material_override = material
	LapSpy_house_kit_crown.lap("house_kit_crown:408")
	course.set_meta("opaque_material", material)
	LapSpy_house_kit_crown.lap("house_kit_crown:409")
	holder.add_child(course)

static func append_box(tool: SurfaceTool, size: Vector3, xform: Transform3D) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:412")
	_append_box(tool, size, xform)


static func _append_box(tool: SurfaceTool, size: Vector3, xform: Transform3D) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:416")
	var hx: float = size.x * 0.5
	LapSpy_house_kit_crown.lap("house_kit_crown:417")
	var hy: float = size.y * 0.5
	LapSpy_house_kit_crown.lap("house_kit_crown:418")
	var hz: float = size.z * 0.5
	LapSpy_house_kit_crown.lap("house_kit_crown:419")
	var c0: Vector3 = xform * Vector3(-hx, -hy, -hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:420")
	var c1: Vector3 = xform * Vector3(hx, -hy, -hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:421")
	var c2: Vector3 = xform * Vector3(hx, hy, -hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:422")
	var c3: Vector3 = xform * Vector3(-hx, hy, -hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:423")
	var c4: Vector3 = xform * Vector3(-hx, -hy, hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:424")
	var c5: Vector3 = xform * Vector3(hx, -hy, hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:425")
	var c6: Vector3 = xform * Vector3(hx, hy, hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:426")
	var c7: Vector3 = xform * Vector3(-hx, hy, hz)
	LapSpy_house_kit_crown.lap("house_kit_crown:427")
	var b: Basis = xform.basis
	LapSpy_house_kit_crown.lap("house_kit_crown:428")
	var nx: Vector3 = (b * Vector3.RIGHT).normalized()
	LapSpy_house_kit_crown.lap("house_kit_crown:429")
	var ny: Vector3 = (b * Vector3.UP).normalized()
	LapSpy_house_kit_crown.lap("house_kit_crown:430")
	var nz: Vector3 = (b * Vector3.BACK).normalized()
	LapSpy_house_kit_crown.lap("house_kit_crown:431")
	_emit_quad(tool, c4, c5, c6, c7, nz)
	LapSpy_house_kit_crown.lap("house_kit_crown:432")
	_emit_quad(tool, c1, c0, c3, c2, -nz)
	LapSpy_house_kit_crown.lap("house_kit_crown:433")
	_emit_quad(tool, c5, c1, c2, c6, nx)
	LapSpy_house_kit_crown.lap("house_kit_crown:434")
	_emit_quad(tool, c0, c4, c7, c3, -nx)
	LapSpy_house_kit_crown.lap("house_kit_crown:435")
	_emit_quad(tool, c7, c6, c2, c3, ny)
	LapSpy_house_kit_crown.lap("house_kit_crown:436")
	_emit_quad(tool, c0, c1, c5, c4, -ny)


static func storey_shade(shade: Array, y: float) -> Color:
	LapSpy_house_kit_crown.lap("house_kit_crown:440")
	var up := fposmod(y + 0.001, Grid.LEVEL_HEIGHT) / Grid.LEVEL_HEIGHT
	LapSpy_house_kit_crown.lap("house_kit_crown:441")
	var tone := lerpf(_as_float(shade[0]), _as_float(shade[1]), up)
	LapSpy_house_kit_crown.lap("house_kit_crown:442")
	return Color(tone, tone, tone)


static func _append_shaded(tool: SurfaceTool, size: Vector3, pose: Transform3D, shade: Array) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:446")
	var half := size * 0.5
	LapSpy_house_kit_crown.lap("house_kit_crown:447")
	for axis: int in 3:
		LapSpy_house_kit_crown.lap("house_kit_crown:448")
		for hand: float in [-1.0, 1.0]:
			LapSpy_house_kit_crown.lap("house_kit_crown:449")
			var out := Vector3.ZERO
			LapSpy_house_kit_crown.lap("house_kit_crown:450")
			out[axis] = hand
			LapSpy_house_kit_crown.lap("house_kit_crown:451")
			var u := Vector3.ZERO
			LapSpy_house_kit_crown.lap("house_kit_crown:452")
			u[(axis + 1) % 3] = 1.0
			LapSpy_house_kit_crown.lap("house_kit_crown:453")
			var v := out.cross(u)
			LapSpy_house_kit_crown.lap("house_kit_crown:454")
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				LapSpy_house_kit_crown.lap("house_kit_crown:455")
				var at := pose * ((out + u * corner.x + v * corner.y) * half)
				LapSpy_house_kit_crown.lap("house_kit_crown:456")
				tool.set_color(storey_shade(shade, at.y))
				LapSpy_house_kit_crown.lap("house_kit_crown:457")
				tool.set_normal((pose.basis * out).normalized())
				LapSpy_house_kit_crown.lap("house_kit_crown:458")
				tool.add_vertex(at)
	LapSpy_house_kit_crown.lap("house_kit_crown:459")
	tool.set_color(Color.WHITE)


static func _pane_mesh() -> ArrayMesh:
	LapSpy_house_kit_crown.lap("house_kit_crown:463")
	var tool := SurfaceTool.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:464")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_house_kit_crown.lap("house_kit_crown:465")
	var f0 := Vector3(-0.5, -0.5, 0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:466")
	var f1 := Vector3(0.5, -0.5, 0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:467")
	var f2 := Vector3(0.5, 0.5, 0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:468")
	var f3 := Vector3(-0.5, 0.5, 0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:469")
	var b0 := Vector3(-0.5, -0.5, -0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:470")
	var b1 := Vector3(0.5, -0.5, -0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:471")
	var b2 := Vector3(0.5, 0.5, -0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:472")
	var b3 := Vector3(-0.5, 0.5, -0.5)
	LapSpy_house_kit_crown.lap("house_kit_crown:473")
	_emit_uv_quad(tool, f0, f1, f2, f3, Vector3.BACK)
	LapSpy_house_kit_crown.lap("house_kit_crown:474")
	_emit_uv_quad(tool, b1, b0, b3, b2, Vector3.FORWARD)
	LapSpy_house_kit_crown.lap("house_kit_crown:475")
	return GpuReadback.made(tool)


static func _emit_uv_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:479")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:480")
	tool.set_uv(Vector2(0.0, 1.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:481")
	tool.add_vertex(a)
	LapSpy_house_kit_crown.lap("house_kit_crown:482")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:483")
	tool.set_uv(Vector2(1.0, 0.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:484")
	tool.add_vertex(c)
	LapSpy_house_kit_crown.lap("house_kit_crown:485")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:486")
	tool.set_uv(Vector2(1.0, 1.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:487")
	tool.add_vertex(b)
	LapSpy_house_kit_crown.lap("house_kit_crown:488")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:489")
	tool.set_uv(Vector2(0.0, 1.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:490")
	tool.add_vertex(a)
	LapSpy_house_kit_crown.lap("house_kit_crown:491")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:492")
	tool.set_uv(Vector2(0.0, 0.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:493")
	tool.add_vertex(d)
	LapSpy_house_kit_crown.lap("house_kit_crown:494")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:495")
	tool.set_uv(Vector2(1.0, 0.0))
	LapSpy_house_kit_crown.lap("house_kit_crown:496")
	tool.add_vertex(c)


static func emit_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:500")
	_emit_quad(tool, a, b, c, d, n)


static func _emit_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:504")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:505")
	tool.add_vertex(a)
	LapSpy_house_kit_crown.lap("house_kit_crown:506")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:507")
	tool.add_vertex(c)
	LapSpy_house_kit_crown.lap("house_kit_crown:508")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:509")
	tool.add_vertex(b)
	LapSpy_house_kit_crown.lap("house_kit_crown:510")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:511")
	tool.add_vertex(a)
	LapSpy_house_kit_crown.lap("house_kit_crown:512")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:513")
	tool.add_vertex(d)
	LapSpy_house_kit_crown.lap("house_kit_crown:514")
	tool.set_normal(n)
	LapSpy_house_kit_crown.lap("house_kit_crown:515")
	tool.add_vertex(c)


static func owns_room(room_id: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:519")
	return _room_groups().has(room_id)


static func stone_crown(room_id: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:523")
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:524")
	for member: Variant in TypedRead.arr(_room_groups(), room_id):
		LapSpy_house_kit_crown.lap("house_kit_crown:525")
		if TypedRead.text(TypedRead.dict(crowns, str(member)), "family") == "castle":
			LapSpy_house_kit_crown.lap("house_kit_crown:526")
			return true
	LapSpy_house_kit_crown.lap("house_kit_crown:527")
	return false


static func owned_in(room_ids: PackedStringArray) -> PackedStringArray:
	LapSpy_house_kit_crown.lap("house_kit_crown:531")
	var groups: Dictionary = _room_groups()
	LapSpy_house_kit_crown.lap("house_kit_crown:532")
	var seen: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:533")
	var out := PackedStringArray()
	LapSpy_house_kit_crown.lap("house_kit_crown:534")
	for rid: String in room_ids:
		LapSpy_house_kit_crown.lap("house_kit_crown:535")
		var gv: Variant = groups.get(rid)
		LapSpy_house_kit_crown.lap("house_kit_crown:536")
		if gv is Array:
			LapSpy_house_kit_crown.lap("house_kit_crown:537")
			var glist: Array = gv
			LapSpy_house_kit_crown.lap("house_kit_crown:538")
			for member_v: Variant in glist:
				LapSpy_house_kit_crown.lap("house_kit_crown:539")
				var member: String = str(member_v)
				LapSpy_house_kit_crown.lap("house_kit_crown:540")
				if not seen.has(member):
					LapSpy_house_kit_crown.lap("house_kit_crown:541")
					seen[member] = true
					LapSpy_house_kit_crown.lap("house_kit_crown:542")
					out.append(member)
	LapSpy_house_kit_crown.lap("house_kit_crown:543")
	return out


const SHADE_STEPS: int = 16

static func shade_of(house: String) -> float:
	LapSpy_house_kit_crown.lap("house_kit_crown:549")
	var spread := TypedRead.num(TypedRead.dict(HouseScans.spec_doc(), "variation"), "house")
	LapSpy_house_kit_crown.lap("house_kit_crown:550")
	var step: float = minf(floorf(fposmod(house.hash() * GOLDEN, 1.0) * SHADE_STEPS), SHADE_STEPS - 1)
	LapSpy_house_kit_crown.lap("house_kit_crown:551")
	return spread * (2.0 * step / (SHADE_STEPS - 1) - 1.0)


static func turf_material(crowned: bool = false) -> Material:
	LapSpy_house_kit_crown.lap("house_kit_crown:555")
	var maps: Dictionary[String, Variant] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:556")
	for parameter: String in LandTable.GROUND_MAPS:
		LapSpy_house_kit_crown.lap("house_kit_crown:557")
		var layers := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS[parameter])
		LapSpy_house_kit_crown.lap("house_kit_crown:558")
		if layers == null:
			LapSpy_house_kit_crown.lap("house_kit_crown:559")
			return Smial.turf_material(TURF_FALLBACK)
		LapSpy_house_kit_crown.lap("house_kit_crown:560")
		maps[parameter] = layers
	LapSpy_house_kit_crown.lap("house_kit_crown:561")
	if crowned:
		LapSpy_house_kit_crown.lap("house_kit_crown:562")
		maps["crowned"] = 1.0
	LapSpy_house_kit_crown.lap("house_kit_crown:563")
	return MaterialLibrary.shaded_with(TURF_SHADER, maps)


static func crown_material(kind: String, colour: String) -> Material:
	LapSpy_house_kit_crown.lap("house_kit_crown:567")
	if kind == "turf":
		LapSpy_house_kit_crown.lap("house_kit_crown:568")
		return turf_material()
	LapSpy_house_kit_crown.lap("house_kit_crown:569")
	var mat := HouseScans.material_for(kind, colour)
	LapSpy_house_kit_crown.lap("house_kit_crown:570")
	if mat is ShaderMaterial:
		LapSpy_house_kit_crown.lap("house_kit_crown:571")
		var values := course_values(kind)
		LapSpy_house_kit_crown.lap("house_kit_crown:572")
		for field: String in values:
			LapSpy_house_kit_crown.lap("house_kit_crown:573")
			(mat as ShaderMaterial).set_shader_parameter(field, values[field])
	LapSpy_house_kit_crown.lap("house_kit_crown:574")
	return mat


static func shared_crown_material(kind: String, colour: String) -> Material:
	LapSpy_house_kit_crown.lap("house_kit_crown:578")
	if kind == "turf":
		LapSpy_house_kit_crown.lap("house_kit_crown:579")
		return turf_material()
	LapSpy_house_kit_crown.lap("house_kit_crown:580")
	var values := HouseScans.scan_values(kind, colour)
	LapSpy_house_kit_crown.lap("house_kit_crown:581")
	if values.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:582")
		return HouseScans.plain_for(kind, colour)
	LapSpy_house_kit_crown.lap("house_kit_crown:583")
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, values.merged(course_values(kind), true))


static func course_values(kind: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:587")
	var entry := TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), kind)
	LapSpy_house_kit_crown.lap("house_kit_crown:588")
	var values: Dictionary = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:589")
	if TypedRead.flag(entry, "courses"):
		LapSpy_house_kit_crown.lap("house_kit_crown:590")
		values["roof_courses"] = true
		LapSpy_house_kit_crown.lap("house_kit_crown:591")
		values["scatter"] = TypedRead.num(entry, "scatter")
		LapSpy_house_kit_crown.lap("house_kit_crown:592")
		values["course_height"] = TypedRead.num(entry, "course_height")
	LapSpy_house_kit_crown.lap("house_kit_crown:593")
	if TypedRead.flag(entry, "own_grain"):
		LapSpy_house_kit_crown.lap("house_kit_crown:594")
		values["own_grain"] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:595")
	return values


static func _emit_piece(tool: SurfaceTool, p: Dictionary, part: String, kind: String, sz: Vector3, xform: Transform3D,
		stock: HouseKitParts.Stock) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:600")
	if kind == "box" and part in ["thatch_eave", "thatch_ridge", "ridge"]:
		LapSpy_house_kit_crown.lap("house_kit_crown:601")
		_roof_cap(tool, sz, xform, part != "ridge")
	elif kind == "box":
		LapSpy_house_kit_crown.lap("house_kit_crown:603")
		var shades := TypedRead.dict(HouseScans.spec_doc(), "shades")
		LapSpy_house_kit_crown.lap("house_kit_crown:604")
		if shades.has(part):
			LapSpy_house_kit_crown.lap("house_kit_crown:605")
			_append_shaded(tool, sz, xform, TypedRead.arr(shades, part))
		else:
			LapSpy_house_kit_crown.lap("house_kit_crown:607")
			_append_box(tool, sz, xform)
	elif kind in ["hull", "profile"]:
		LapSpy_house_kit_crown.lap("house_kit_crown:609")
		_append_hull(tool, p.get("points"), p.get("faces"), xform, TypedRead.dict(p, "fall"), TypedRead.arr(p, "face_uv"))
	else:
		LapSpy_house_kit_crown.lap("house_kit_crown:611")
		_append_primitive(tool, stock.solid(p, sz), xform)


class Pour:
	extends RefCounted

	var tools: Dictionary[String, SurfaceTool] = {}
	var plain: Dictionary[String, SurfaceTool] = {}
	var middle: Dictionary[String, SurfaceTool] = {}
	var far: Dictionary[String, SurfaceTool] = {}
	var only_near: Dictionary[String, SurfaceTool] = {}
	var near_middle: Dictionary[String, SurfaceTool] = {}
	var parts: Dictionary[String, Array] = {}
	var kinds: Dictionary[String, PackedStringArray] = {}
	var materials: Dictionary[String, Material] = {}
	var pressed: Dictionary[String, Sheet] = {}
	var meshes: Dictionary[String, ArrayMesh] = {}
	var waits := PackedStringArray()
	var lanterns := PackedVector3Array()
	var only_shown: bool = false
	var lod_scale: float = 1.0
	var beside: bool = false

	func _init(shown: bool = false) -> void:
		only_shown = shown

	func key_of(kind: String, colour: String, stands: bool = false) -> String:
		var marks := PackedStringArray([kind, colour])
		if stands:
			marks.append("stands")
		if beside:
			marks.append(HouseKitCrown.BESIDE)
		var key := "|".join(marks)
		if not kinds.has(key):
			kinds[key] = marks
		return key

	func material_of(key: String) -> Material:
		if not materials.has(key):
			materials[key] = HouseKitCrown.crown_material(kinds[key][0], kinds[key][1])
		return materials[key]

	func tool_of(kind: String, colour: String, held: Dictionary[String, SurfaceTool] = tools, stands: bool = false) -> SurfaceTool:
		var key := key_of(kind, colour, stands)
		if not held.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_uv(Vector2.ZERO)
			tool.set_uv2(Vector2.ZERO)
			tool.set_color(Color.WHITE)
			held[key] = tool
		return held[key]

	func lay(laid: HouseKitParts.Laid, stands: bool = false) -> void:
		var key := key_of(laid.material, laid.colour, stands)
		if not parts.has(key):
			parts[key] = []
		parts[key].append(laid)

	func press() -> void:
		for key: String in kinds:
			pressed[key] = Sheet.new(self, key)

	func mesh_of(key: String) -> ArrayMesh:
		if not meshes.has(key):
			var sheet: Sheet = pressed[key] if pressed.has(key) else Sheet.new(self, key)
			pressed.erase(key)
			meshes[key] = sheet.mesh(only_shown)
			ModelMeshes.mark(meshes[key], waits)
		return meshes[key]

	func nodes() -> Array[MeshInstance3D]:
		var made: Array[MeshInstance3D] = []
		for key: String in kinds:
			var mesh := mesh_of(key)
			if mesh.get_surface_count() == 0:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = material_of(key)
			node.set_meta("opaque_material", material_of(key))
			if kinds[key].has("stands"):
				node.set_meta(MapRoof.STANDS_WALL, true)
			if kinds[key].has(HouseKitCrown.BESIDE):
				node.set_meta(HouseKitCrown.BESIDE, true)
			DrawReach.cast(node)
			made.append(node)
		return made


class Sheet:
	extends RefCounted

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var marks := PackedVector2Array()
	var tones := PackedColorArray()
	var arrays: Array = []
	var levels: Dictionary = {}
	var lod: float = 1.0
	var middle_error: float = 0.0
	var far_error: float = 0.0

	func _init(pour: Pour, key: String) -> void:
		if pour.tools.has(key) and not (pour.parts.has(key) or pour.plain.has(key) or pour.middle.has(key) or pour.far.has(key) or pour.only_near.has(key) or pour.near_middle.has(key)):
			arrays = pour.tools[key].commit_to_arrays()
		else:
			layer(pour, key)

	func mesh(only_shown: bool) -> ArrayMesh:
		var made := ArrayMesh.new()
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			return made
		if only_shown:
			GpuReadback.add_shown(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		elif levels.is_empty():
			GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		return made

	func reach(errors: Array[float]) -> void:
		middle_error = maxf(middle_error, errors[0])
		far_error = maxf(far_error, errors[1])

	func boxes(held: Dictionary[String, SurfaceTool], key: String) -> PackedInt32Array:
		var from := vertices.size()
		if held.has(key):
			var drawn: Array = held[key].commit_to_arrays()
			if drawn[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				var points: PackedVector3Array = drawn[Mesh.ARRAY_VERTEX]
				var facing: PackedVector3Array = drawn[Mesh.ARRAY_NORMAL]
				var slides: PackedVector2Array = drawn[Mesh.ARRAY_TEX_UV]
				var courses: PackedVector2Array = drawn[Mesh.ARRAY_TEX_UV2]
				var painted: PackedColorArray = drawn[Mesh.ARRAY_COLOR]
				vertices.append_array(points)
				normals.append_array(facing)
				marks.append_array(courses)
				coords.append_array(slides)
				tones.append_array(painted)
				reach(HouseKitParts.LEVEL_ERRORS)
		return PackedInt32Array(range(from, vertices.size()))

	static func drawable(index: PackedInt32Array) -> PackedInt32Array:
		return PackedInt32Array([0, 0, 0]) if index.is_empty() else index

	func layer(pour: Pour, key: String) -> void:
		lod = pour.lod_scale
		var whole := boxes(pour.tools, key)
		var held_middle := boxes(pour.near_middle, key)
		var held_near := boxes(pour.only_near, key)
		var near := whole.duplicate()
		near.append_array(held_middle)
		near.append_array(held_near)
		var middle := whole.duplicate()
		middle.append_array(held_middle)
		var far := whole.duplicate()
		var held: Array = pour.parts.get(key, [])
		for laid: HouseKitParts.Laid in held:
			var from := vertices.size()
			vertices.append_array(laid.vertices)
			normals.append_array(laid.normals)
			coords.append_array(laid.coords)
			tones.append_array(laid.tones)
			match laid.only:
				"near":
					reach(laid.errors)
					for at: int in laid.index:
						near.append(from + at)
					continue
				"middle":
					for at: int in laid.index:
						middle.append(from + at)
					continue
				"far":
					for at: int in laid.index:
						far.append(from + at)
					continue
			reach(laid.errors)
			for at: int in laid.index:
				near.append(from + at)
			for at: int in laid.bold:
				middle.append(from + at)
			for at: int in laid.core if laid.alone else PackedInt32Array():
				far.append(from + at)
			for at: int in laid.far:
				far.append(from + at)
		marks.resize(vertices.size())
		var simple := boxes(pour.plain, key)
		middle.append_array(simple)
		middle.append_array(boxes(pour.middle, key))
		far.append_array(simple)
		far.append_array(boxes(pour.far, key))
		if vertices.is_empty():
			return
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = coords
		arrays[Mesh.ARRAY_TEX_UV2] = marks
		arrays[Mesh.ARRAY_COLOR] = tones
		arrays[Mesh.ARRAY_INDEX] = drawable(near)
		var under := drawable(near).size()
		for level: Array in [[middle_error * lod, drawable(middle)], [far_error * lod, drawable(far)]]:
			var index: PackedInt32Array = level[1]
			if index.size() < under:
				levels[level[0]] = index
				under = index.size()


class Panes:
	extends RefCounted

	var poses: Array[Transform3D] = []
	var data: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	var all_lit: bool = false
	var house: String
	var use := WindowLight.Use.HOME
	var glass_rooms: Dictionary[String, String] = {}

	func _init(name: String, lit: bool) -> void:
		rng.seed = (name + "|kitwin").hash()
		all_lit = lit
		house = name

	func lodge(crown: Dictionary, fallback: String, wanted: WindowLight.Use) -> void:
		house = WindowLight.house_name(crown, fallback)
		use = wanted
		glass_rooms = WindowLight.rooms_of(crown)

	func add(pose: Transform3D, row: Dictionary) -> void:
		poses.append(pose)
		var light: Color = Color(1.0, rng.randf(), 0.0, 0.0) if all_lit else WindowLight.kit_pane(house, use, row, glass_rooms)
		data.append(light)

	func node() -> MultiMeshInstance3D:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = HouseKitCrown._pane_mesh()
		var rows := WindowLight.lay(batch, poses, data)
		var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(poses))
		view.name = "HouseKitWindowPanes"
		view.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
		WindowLight.follow_night(view, rows)
		return view


static func append_plan(src: Dictionary, shift: Vector3, body: Pour, foot: Pour, panes: Panes, icon: PortalIcon = null,
		stock: HouseKitParts.Stock = HouseKitParts.Stock.new()) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:863")
	var placements := TypedRead.arr(src, "placements")
	LapSpy_house_kit_crown.lap("house_kit_crown:864")
	var filled := HouseKitParts.fill(src, stock)
	LapSpy_house_kit_crown.lap("house_kit_crown:865")
	if not stock.parts_short.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:866")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:867")
	var levels := detail_levels()
	LapSpy_house_kit_crown.lap("house_kit_crown:868")
	body.waits.append_array(filled.waits)
	LapSpy_house_kit_crown.lap("house_kit_crown:869")
	foot.waits.append_array(filled.waits)
	LapSpy_house_kit_crown.lap("house_kit_crown:870")
	for at: Vector3 in filled.lanterns:
		LapSpy_house_kit_crown.lap("house_kit_crown:871")
		body.lanterns.append(at + shift)
	LapSpy_house_kit_crown.lap("house_kit_crown:872")
	for laid: HouseKitParts.Laid in filled.laid:
		LapSpy_house_kit_crown.lap("house_kit_crown:873")
		laid.vertices = Transform3D(Basis.IDENTITY, shift) * laid.vertices
		LapSpy_house_kit_crown.lap("house_kit_crown:874")
		var row := TypedRead.dict_of(placements[laid.rows[0]])
		LapSpy_house_kit_crown.lap("house_kit_crown:875")
		var held_by := TypedRead.text(row, "part")
		LapSpy_house_kit_crown.lap("house_kit_crown:876")
		(foot if held_by in GROUND_PARTS or laid.material == GROUND_STONE else body).lay(laid, curtain_wall(src, row))
	LapSpy_house_kit_crown.lap("house_kit_crown:877")
	for at: int in placements.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:878")
		var p := TypedRead.dict_of(placements[at])
		LapSpy_house_kit_crown.lap("house_kit_crown:879")
		var sz: Vector3 = _as_vec3(p.get("size"))
		LapSpy_house_kit_crown.lap("house_kit_crown:880")
		var kind: String = str(p.get("shape", "box"))
		LapSpy_house_kit_crown.lap("house_kit_crown:881")
		if kind == "anchor" and filled.taken.has(at):
			LapSpy_house_kit_crown.lap("house_kit_crown:882")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:883")
		if kind != "hull" and (sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001):
			LapSpy_house_kit_crown.lap("house_kit_crown:884")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:885")
		var part: String = str(p.get("part", ""))
		LapSpy_house_kit_crown.lap("house_kit_crown:886")
		var rot := Vector3(
			deg_to_rad(_as_float(p.get("pitch", 0.0))),
			deg_to_rad(_as_float(p.get("yaw", 0.0))),
			deg_to_rad(_as_float(p.get("roll", 0.0))),
		)
		LapSpy_house_kit_crown.lap("house_kit_crown:891")
		var pos: Vector3 = _as_vec3(p.get("origin")) + shift
		LapSpy_house_kit_crown.lap("house_kit_crown:892")
		if part == "door_leaf" and icon != null:
			LapSpy_house_kit_crown.lap("house_kit_crown:893")
			portal_leaf(icon, src, p, sz, Transform3D(Basis.from_euler(rot), pos))
			LapSpy_house_kit_crown.lap("house_kit_crown:894")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:895")
		var mat_name: String = str(p.get("material", "plaster"))
		LapSpy_house_kit_crown.lap("house_kit_crown:896")
		if HouseKitParts.is_pane(p):
			LapSpy_house_kit_crown.lap("house_kit_crown:897")
			if filled.panes.has(at):
				LapSpy_house_kit_crown.lap("house_kit_crown:898")
				panes.add(Transform3D(Basis.IDENTITY, shift) * filled.panes[at], p)
				LapSpy_house_kit_crown.lap("house_kit_crown:899")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:900")
			var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
			LapSpy_house_kit_crown.lap("house_kit_crown:901")
			panes.add(Transform3D(Basis.from_euler(rot) * Basis.from_scale(scale_v), pos), p)
			LapSpy_house_kit_crown.lap("house_kit_crown:902")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:903")
		var pour := foot if part == "plinth" else body
		LapSpy_house_kit_crown.lap("house_kit_crown:904")
		var held := pour.tools
		LapSpy_house_kit_crown.lap("house_kit_crown:905")
		var colour := str(p.get("colour", ""))
		LapSpy_house_kit_crown.lap("house_kit_crown:906")
		var pose := Transform3D(Basis.from_euler(rot), pos)
		LapSpy_house_kit_crown.lap("house_kit_crown:907")
		var stands := curtain_wall(src, p)
		LapSpy_house_kit_crown.lap("house_kit_crown:908")
		if filled.taken.has(at):
			LapSpy_house_kit_crown.lap("house_kit_crown:909")
			if filled.taken[at] == HouseKitParts.Level.RELIEF:
				LapSpy_house_kit_crown.lap("house_kit_crown:910")
				_append_relief(pour.tool_of(mat_name, colour, pour.middle, stands), sz, pose, true)
				LapSpy_house_kit_crown.lap("house_kit_crown:911")
				_append_relief(pour.tool_of(mat_name, colour, pour.far, stands), sz, pose, false)
				LapSpy_house_kit_crown.lap("house_kit_crown:912")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:913")
			if filled.taken[at] == HouseKitParts.Level.FORM:
				LapSpy_house_kit_crown.lap("house_kit_crown:914")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:915")
			held = pour.far if filled.taken[at] == HouseKitParts.Level.FAR else pour.plain
		else:
			LapSpy_house_kit_crown.lap("house_kit_crown:917")
			var level := TypedRead.int_of(p, "detail", TypedRead.int_of(levels, "whole"))
			LapSpy_house_kit_crown.lap("house_kit_crown:918")
			if level == TypedRead.int_of(levels, "near"):
				LapSpy_house_kit_crown.lap("house_kit_crown:919")
				held = pour.only_near
			elif level == TypedRead.int_of(levels, "middle"):
				LapSpy_house_kit_crown.lap("house_kit_crown:921")
				held = pour.near_middle
		LapSpy_house_kit_crown.lap("house_kit_crown:922")
		_emit_piece(pour.tool_of(mat_name, colour, held, stands), p, part, kind, sz, pose, stock)


static func walls_a_room(src: Dictionary) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:926")
	return TypedRead.arr(src, "placements").any(func(item: Variant) -> bool:
		var piece := TypedRead.dict_of(item)
		return curtain_wall(src, piece) and TypedRead.text(piece, "part") in ROOM_WALL_PARTS \
			and _vertical_span(piece, _as_vec3(piece.get("origin"))).y >= ROOM_WALL)


static func curtain_wall(src: Dictionary, piece: Dictionary) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:933")
	return TypedRead.text(src, "family") == "castle" and TypedRead.text(piece, "layer") in ["wall", "walls"]


static func _append_relief(tool: SurfaceTool, size: Vector3, pose: Transform3D, sides: bool) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:937")
	var half := size * 0.5
	LapSpy_house_kit_crown.lap("house_kit_crown:938")
	var back := -half.z if sides else half.z
	LapSpy_house_kit_crown.lap("house_kit_crown:939")
	var corners: Array[Vector3] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:940")
	for at: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		LapSpy_house_kit_crown.lap("house_kit_crown:941")
		corners.append(pose * Vector3(at.x * half.x, at.y * half.y, half.z))
	LapSpy_house_kit_crown.lap("house_kit_crown:942")
	_emit_quad(tool, corners[0], corners[1], corners[2], corners[3], pose.basis.z.normalized())
	LapSpy_house_kit_crown.lap("house_kit_crown:943")
	if not sides:
		LapSpy_house_kit_crown.lap("house_kit_crown:944")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:945")
	var deep := pose.basis.z * (back - half.z)
	LapSpy_house_kit_crown.lap("house_kit_crown:946")
	var upright := size.y > size.x
	LapSpy_house_kit_crown.lap("house_kit_crown:947")
	for i: int in ([1, 3] if upright else [0, 2]):
		LapSpy_house_kit_crown.lap("house_kit_crown:948")
		var a := corners[i]
		LapSpy_house_kit_crown.lap("house_kit_crown:949")
		var b := corners[(i + 1) % 4]
		LapSpy_house_kit_crown.lap("house_kit_crown:950")
		var facing := (pose.basis.x if upright else -pose.basis.y) * (1.0 if i < 2 else -1.0)
		LapSpy_house_kit_crown.lap("house_kit_crown:951")
		_emit_quad(tool, a + deep, b + deep, b, a, facing.normalized())


static func _room_offset(catalogue: MapCatalogue, anchor: String, room: String) -> Vector3:
	LapSpy_house_kit_crown.lap("house_kit_crown:955")
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	LapSpy_house_kit_crown.lap("house_kit_crown:956")
	if layout == null or not layout.room_table.has(anchor) or not layout.room_table.has(room):
		LapSpy_house_kit_crown.lap("house_kit_crown:957")
		return Vector3.ZERO
	LapSpy_house_kit_crown.lap("house_kit_crown:958")
	var delta: Vector2 = layout.centre_of(room) - layout.centre_of(anchor)
	LapSpy_house_kit_crown.lap("house_kit_crown:959")
	return Vector3(delta.x * Grid.SIZE, 0.0, -delta.y * Grid.SIZE)

static func _home_in(key: String, homes: Dictionary) -> String:
	LapSpy_house_kit_crown.lap("house_kit_crown:962")
	var home := key.get_base_dir()
	LapSpy_house_kit_crown.lap("house_kit_crown:963")
	while not home.is_empty() and not homes.has(home):
		LapSpy_house_kit_crown.lap("house_kit_crown:964")
		home = home.get_base_dir()
	LapSpy_house_kit_crown.lap("house_kit_crown:965")
	return home


static func _storey_box(piece: Dictionary) -> AABB:
	LapSpy_house_kit_crown.lap("house_kit_crown:969")
	var size := _as_vec3(piece.get("size"))
	LapSpy_house_kit_crown.lap("house_kit_crown:970")
	var centre := _as_vec3(piece.get("origin")) + Vector3.UP * Grid.LEVEL_HEIGHT
	LapSpy_house_kit_crown.lap("house_kit_crown:971")
	return Transform3D(HouseKitParts.turn_of(piece), centre) * AABB(-size * 0.5, size)


static func shut_bays(catalogue: MapCatalogue, crown: Dictionary) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:975")
	var homes: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:976")
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		LapSpy_house_kit_crown.lap("house_kit_crown:977")
		var way := TypedRead.arr(twin, "way")
		LapSpy_house_kit_crown.lap("house_kit_crown:978")
		if way.size() == 2 and HouseDoor.kept_from_outside(catalogue, str(way[0]), str(way[1])):
			LapSpy_house_kit_crown.lap("house_kit_crown:979")
			homes[TypedRead.text(twin, "key").get_base_dir()] = false
	LapSpy_house_kit_crown.lap("house_kit_crown:980")
	if homes.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:981")
		return crown
	LapSpy_house_kit_crown.lap("house_kit_crown:982")
	var kept: Array = []
	LapSpy_house_kit_crown.lap("house_kit_crown:983")
	for piece: Dictionary in TypedRead.arr(crown, "placements"):
		LapSpy_house_kit_crown.lap("house_kit_crown:984")
		var home := _home_in(TypedRead.text(piece, "key"), homes)
		LapSpy_house_kit_crown.lap("house_kit_crown:985")
		if home.is_empty() or TypedRead.text(piece, "key").get_file() == "backing":
			LapSpy_house_kit_crown.lap("house_kit_crown:986")
			kept.append(piece)
		else:
			LapSpy_house_kit_crown.lap("house_kit_crown:988")
			homes[home] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:989")
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		LapSpy_house_kit_crown.lap("house_kit_crown:990")
		var home := _home_in(TypedRead.text(twin, "key"), homes)
		LapSpy_house_kit_crown.lap("house_kit_crown:991")
		if not home.is_empty() and homes[home]:
			LapSpy_house_kit_crown.lap("house_kit_crown:992")
			kept.append(twin)
	LapSpy_house_kit_crown.lap("house_kit_crown:993")
	return crown.merged({"placements": kept}, true)


static func ways_seen(catalogue: MapCatalogue, rooms: Array) -> Array:
	LapSpy_house_kit_crown.lap("house_kit_crown:997")
	if catalogue == null or not catalogue.discovering():
		LapSpy_house_kit_crown.lap("house_kit_crown:998")
		return []
	LapSpy_house_kit_crown.lap("house_kit_crown:999")
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:1000")
	return rooms.filter(func(room: String) -> bool: return fornost.has(room)).map(func(room: String) -> Array: return crown_openings(catalogue, TypedRead.dict(fornost, room))) \
			+ rooms.map(func(room: String) -> Array: return TowerWays.doorways(catalogue, TypedRead.dict(BuildingIndex.tower_bodies(), room)))


static func crown_openings(catalogue: MapCatalogue, crown: Dictionary) -> Array[AABB]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1005")
	var openings: Array[AABB] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1006")
	var members := TypedRead.arr(crown, "rooms")
	LapSpy_house_kit_crown.lap("house_kit_crown:1007")
	for member: String in members:
		LapSpy_house_kit_crown.lap("house_kit_crown:1008")
		var delta := _room_offset(catalogue, str(members[0]), member)
		LapSpy_house_kit_crown.lap("house_kit_crown:1009")
		for gap: AABB in storey_openings(catalogue, member):
			LapSpy_house_kit_crown.lap("house_kit_crown:1010")
			openings.append(AABB(gap.position + delta, gap.size))
	LapSpy_house_kit_crown.lap("house_kit_crown:1011")
	return openings


static func storey_target(catalogue: MapCatalogue, crown: Dictionary, offset: Vector3) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:1015")
	var openings := crown_openings(catalogue, crown)
	LapSpy_house_kit_crown.lap("house_kit_crown:1016")
	return storey_plan(shut_bays(catalogue, crown), offset, openings)


static func storey_plan(crown: Dictionary, offset: Vector3, openings: Array[AABB]) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:1020")
	var skin := crown.duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:1021")
	var rows := TypedRead.arr(crown, "placements")
	LapSpy_house_kit_crown.lap("house_kit_crown:1022")
	var fitted := _fitted_bays(rows, openings)
	LapSpy_house_kit_crown.lap("house_kit_crown:1023")
	var pieces: Array = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1024")
	var broken: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1025")
	for home: String in fitted:
		LapSpy_house_kit_crown.lap("house_kit_crown:1026")
		pieces.append_array(fitted[home])
	LapSpy_house_kit_crown.lap("house_kit_crown:1027")
	for piece: Dictionary in rows:
		LapSpy_house_kit_crown.lap("house_kit_crown:1028")
		if TypedRead.flag(piece, "ground"):
			LapSpy_house_kit_crown.lap("house_kit_crown:1029")
			var key := TypedRead.text(piece, "key")
			LapSpy_house_kit_crown.lap("house_kit_crown:1030")
			if not _home_in(key, fitted).is_empty():
				LapSpy_house_kit_crown.lap("house_kit_crown:1031")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1032")
			if TypedRead.text(piece, "shape") == "anchor":
				LapSpy_house_kit_crown.lap("house_kit_crown:1033")
				pieces.append(piece)
				LapSpy_house_kit_crown.lap("house_kit_crown:1034")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1035")
			var box := _storey_box(piece).grow(-HouseKitParts.LEAST)
			LapSpy_house_kit_crown.lap("house_kit_crown:1036")
			if openings.any(func(gap: AABB) -> bool: return gap.intersects(box)):
				LapSpy_house_kit_crown.lap("house_kit_crown:1037")
				broken[key.get_base_dir()] = true
				LapSpy_house_kit_crown.lap("house_kit_crown:1038")
				continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1039")
		pieces.append(piece)
	LapSpy_house_kit_crown.lap("house_kit_crown:1040")
	skin["placements"] = pieces.filter(func(piece: Dictionary) -> bool:
		return TypedRead.text(piece, "shape") != "anchor" or not broken.has(TypedRead.text(piece, "key").get_base_dir()))
	LapSpy_house_kit_crown.lap("house_kit_crown:1042")
	return {"crown": skin, "shift": offset + Vector3.UP * Grid.LEVEL_HEIGHT}


static func _fitted_bays(rows: Array, openings: Array[AABB]) -> Dictionary[String, Array]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1046")
	var fitted: Dictionary[String, Array] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1047")
	var bays := HouseKitParts.bays_in(rows)
	LapSpy_house_kit_crown.lap("house_kit_crown:1048")
	for home: String in bays:
		LapSpy_house_kit_crown.lap("house_kit_crown:1049")
		var bay := bays[home]
		LapSpy_house_kit_crown.lap("house_kit_crown:1050")
		var anchor := TypedRead.dict_of(rows[bay.anchor])
		LapSpy_house_kit_crown.lap("house_kit_crown:1051")
		var part := TypedRead.text(anchor, "part")
		LapSpy_house_kit_crown.lap("house_kit_crown:1052")
		var field := HouseKitParts._row_at(rows, bay, "field-left")
		LapSpy_house_kit_crown.lap("house_kit_crown:1053")
		if not TypedRead.flag(anchor, "ground") or not part in ["window", "door"] or field.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1054")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1055")
		var turn := HouseKitParts.turn_of(anchor)
		LapSpy_house_kit_crown.lap("house_kit_crown:1056")
		var foot := HouseKitParts.point(anchor, "origin")
		LapSpy_house_kit_crown.lap("house_kit_crown:1057")
		var half := HouseKitParts.point(anchor, "size").x * 0.5
		LapSpy_house_kit_crown.lap("house_kit_crown:1058")
		var top := HouseKitParts.point(field, "origin").y + HouseKitParts.point(field, "size").y * 0.5 - foot.y
		LapSpy_house_kit_crown.lap("house_kit_crown:1059")
		var span := AABB(Vector3(-half, 0.0, -1.0), Vector3(half * 2.0, top, 2.0))
		LapSpy_house_kit_crown.lap("house_kit_crown:1060")
		var way := AABB()
		LapSpy_house_kit_crown.lap("house_kit_crown:1061")
		for gap: AABB in openings:
			LapSpy_house_kit_crown.lap("house_kit_crown:1062")
			var here := Transform3D(turn, foot + Vector3.UP * Grid.LEVEL_HEIGHT).affine_inverse() * gap
			LapSpy_house_kit_crown.lap("house_kit_crown:1063")
			if here.intersects(span):
				LapSpy_house_kit_crown.lap("house_kit_crown:1064")
				way = here
		LapSpy_house_kit_crown.lap("house_kit_crown:1065")
		if not way.has_volume():
			LapSpy_house_kit_crown.lap("house_kit_crown:1066")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1067")
		var lintel := HouseKitParts._row_at(rows, bay, "lintel")
		LapSpy_house_kit_crown.lap("house_kit_crown:1068")
		var post := HouseKitParts.point(HouseKitParts._row_at(rows, bay, "jamb-left"), "size").x
		LapSpy_house_kit_crown.lap("house_kit_crown:1069")
		var beam := HouseKitParts.point(lintel, "size")
		LapSpy_house_kit_crown.lap("house_kit_crown:1070")
		var over := turn.inverse() * (HouseKitParts.point(lintel, "origin") - foot)
		LapSpy_house_kit_crown.lap("house_kit_crown:1071")
		var clear := AABB(Vector3(over.x - beam.x * 0.5, 0.0, -1.0), Vector3(beam.x, over.y - beam.y * 0.5, 2.0))
		LapSpy_house_kit_crown.lap("house_kit_crown:1072")
		if lintel.is_empty() or part == "door" and clear.grow(HouseKitParts.LEAST).encloses(way):
			LapSpy_house_kit_crown.lap("house_kit_crown:1073")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1074")
		var areas := _doorway_areas(half, top, way, post, beam.y)
		LapSpy_house_kit_crown.lap("house_kit_crown:1075")
		anchor = anchor.duplicate()
		LapSpy_house_kit_crown.lap("house_kit_crown:1076")
		anchor["part"] = "door"
		LapSpy_house_kit_crown.lap("house_kit_crown:1077")
		var made: Array = [anchor]
		LapSpy_house_kit_crown.lap("house_kit_crown:1078")
		for tail: String in areas:
			LapSpy_house_kit_crown.lap("house_kit_crown:1079")
			var area := areas[tail]
			LapSpy_house_kit_crown.lap("house_kit_crown:1080")
			var source := HouseKitParts._row_at(rows, bay, tail)
			LapSpy_house_kit_crown.lap("house_kit_crown:1081")
			if source.is_empty() or area.size.x <= HouseKitParts.LEAST or area.size.y <= HouseKitParts.LEAST:
				LapSpy_house_kit_crown.lap("house_kit_crown:1082")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1083")
			made.append(_fitted_row(source, anchor, area))
			LapSpy_house_kit_crown.lap("house_kit_crown:1084")
			var plinth := HouseKitParts._row_at(rows, bay, tail + "/plinth")
			LapSpy_house_kit_crown.lap("house_kit_crown:1085")
			if is_zero_approx(area.position.y) and not plinth.is_empty():
				LapSpy_house_kit_crown.lap("house_kit_crown:1086")
				var deep := HouseKitParts.point(plinth, "size").y
				LapSpy_house_kit_crown.lap("house_kit_crown:1087")
				var low := HouseKitParts.point(plinth, "origin").y - foot.y - deep * 0.5
				LapSpy_house_kit_crown.lap("house_kit_crown:1088")
				made.append(_fitted_row(plinth, anchor, Rect2(area.position.x, low, area.size.x, deep)))
		LapSpy_house_kit_crown.lap("house_kit_crown:1089")
		fitted[home] = made
	LapSpy_house_kit_crown.lap("house_kit_crown:1090")
	return fitted


static func _doorway_areas(half: float, top: float, way: AABB, post: float, beam: float) -> Dictionary[String, Rect2]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1094")
	var left := way.position.x
	LapSpy_house_kit_crown.lap("house_kit_crown:1095")
	var right := way.end.x
	LapSpy_house_kit_crown.lap("house_kit_crown:1096")
	var head := way.end.y + beam
	LapSpy_house_kit_crown.lap("house_kit_crown:1097")
	return {
		"jamb-left": Rect2(left - post, 0.0, post, head),
		"jamb-right": Rect2(right, 0.0, post, head),
		"lintel": Rect2(left, way.end.y, right - left, beam),
		"field-left": Rect2(-half, 0.0, left - post + half, top),
		"field-right": Rect2(right + post, 0.0, half - right - post, top),
		"field-head": Rect2(left - post, head, right - left + post * 2.0, top - head),
	}


static func _fitted_row(row: Dictionary, anchor: Dictionary, area: Rect2) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:1108")
	var turn := HouseKitParts.turn_of(anchor)
	LapSpy_house_kit_crown.lap("house_kit_crown:1109")
	var foot := HouseKitParts.point(anchor, "origin")
	LapSpy_house_kit_crown.lap("house_kit_crown:1110")
	var out := (turn.inverse() * (HouseKitParts.point(row, "origin") - foot)).z
	LapSpy_house_kit_crown.lap("house_kit_crown:1111")
	var at := foot + turn * Vector3(area.get_center().x, area.get_center().y, out)
	LapSpy_house_kit_crown.lap("house_kit_crown:1112")
	var made := row.duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:1113")
	made["origin"] = [at.x, at.y, at.z]
	LapSpy_house_kit_crown.lap("house_kit_crown:1114")
	made["size"] = [area.size.x, area.size.y, HouseKitParts.point(row, "size").z]
	LapSpy_house_kit_crown.lap("house_kit_crown:1115")
	return made


static func storey_openings(catalogue: MapCatalogue, room: String) -> Array[AABB]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1119")
	var openings: Array[AABB] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1120")
	if catalogue == null or not WayRecords.ours(catalogue):
		LapSpy_house_kit_crown.lap("house_kit_crown:1121")
		return openings
	LapSpy_house_kit_crown.lap("house_kit_crown:1122")
	var dims := catalogue.layout.dims_of(room) if catalogue.layout != null else Vector2.ONE
	LapSpy_house_kit_crown.lap("house_kit_crown:1123")
	for side: String in Grid.SIDES:
		LapSpy_house_kit_crown.lap("house_kit_crown:1124")
		if HouseDoor.kept_from_outside(catalogue, room, side):
			LapSpy_house_kit_crown.lap("house_kit_crown:1125")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1126")
		var face := HouseDoor.entry_face(catalogue, room, side)
		LapSpy_house_kit_crown.lap("house_kit_crown:1127")
		var window := TypedRead.dict(face, "window")
		LapSpy_house_kit_crown.lap("house_kit_crown:1128")
		var size := Vector2(TypedRead.num(window, "width"), TypedRead.num(window, "height"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1129")
		if size.x > 0.0 and size.y > 0.0:
			LapSpy_house_kit_crown.lap("house_kit_crown:1130")
			var pose := WayObject.window_transform(face)
			LapSpy_house_kit_crown.lap("house_kit_crown:1131")
			pose.origin *= Vector3(dims.x, 1.0, dims.y)
			LapSpy_house_kit_crown.lap("house_kit_crown:1132")
			openings.append(pose * AABB(Vector3(-size.x * 0.5, 0, -1), Vector3(size.x, size.y, 2)))
	LapSpy_house_kit_crown.lap("house_kit_crown:1133")
	return openings


static func roofs_over(roof: MapRoof, anchor_id: String) -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1137")
	var none: Array[Dictionary] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1138")
	return none if BuildingIndex.resolved(roof.map_catalogue, "crowns").has(anchor_id) else HouseKitRoofs.over(roof)


static func build(roof: MapRoof, anchor_id: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1142")
	var over := roofs_over(roof, anchor_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:1143")
	var targets := plans_on(roof, anchor_id, over)
	LapSpy_house_kit_crown.lap("house_kit_crown:1144")
	var drawn := not targets.is_empty() and draw_plans(roof, HouseKitRoofs.block_of(over, anchor_id), targets)
	LapSpy_house_kit_crown.lap("house_kit_crown:1145")
	HouseKitRoofs.keep_true(roof, over)
	LapSpy_house_kit_crown.lap("house_kit_crown:1146")
	return drawn and not leaves_cells(roof, targets)


static func plans_on(roof: MapRoof, anchor_id: String, over: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1150")
	var targets := (over if not over.is_empty() else crowns_on(roof, anchor_id)).duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:1151")
	targets.append_array(bodies_beside(roof, anchor_id, over, targets))
	LapSpy_house_kit_crown.lap("house_kit_crown:1152")
	if leaves_cells(roof, targets):
		LapSpy_house_kit_crown.lap("house_kit_crown:1153")
		for target: Dictionary in targets:
			LapSpy_house_kit_crown.lap("house_kit_crown:1154")
			target[BESIDE] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:1155")
	return targets


static func annex_of(anchor_id: String) -> Array:
	LapSpy_house_kit_crown.lap("house_kit_crown:1159")
	return TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), anchor_id), "annex")


static func draw_annex(roof: MapRoof, anchor_id: String) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1163")
	var rows := annex_of(anchor_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:1164")
	if rows.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1165")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:1166")
	var plan: Array[Dictionary] = [{"crown": {"rooms": [anchor_id], "family": "castle", "placements": rows}, "shift": Vector3.ZERO}]
	LapSpy_house_kit_crown.lap("house_kit_crown:1167")
	var holder := Node3D.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1168")
	holder.name = ANNEX
	LapSpy_house_kit_crown.lap("house_kit_crown:1169")
	roof.add_child(holder)
	LapSpy_house_kit_crown.lap("house_kit_crown:1170")
	for node: MeshInstance3D in HouseDraft.ready_for(null, anchor_id, HouseDraft.used_by(roof, plan), true).pour.nodes():
		LapSpy_house_kit_crown.lap("house_kit_crown:1171")
		PieceSurfaces.dress(node, {&"house_shade": shade_of(anchor_id)})
		LapSpy_house_kit_crown.lap("house_kit_crown:1172")
		holder.add_child(node)
		LapSpy_house_kit_crown.lap("house_kit_crown:1173")
		roof.pieces.append(node)
		LapSpy_house_kit_crown.lap("house_kit_crown:1174")
		roof.labels.append(ANNEX)
		LapSpy_house_kit_crown.lap("house_kit_crown:1175")
		roof.annex_stands = roof.annex_stands or node.has_meta(MapRoof.STANDS_WALL)


static func bodies_beside(roof: MapRoof, anchor_id: String, over: Array[Dictionary], primary: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1179")
	var found: Array[Dictionary] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1180")
	if roof.anchor_id != anchor_id or roof.rooms.size() != roof.cells.size() or roof.rooms.size() < 2 \
			or BuildingIndex.resolved(roof.map_catalogue, "crowns").has(anchor_id):
		LapSpy_house_kit_crown.lap("house_kit_crown:1182")
		return found
	LapSpy_house_kit_crown.lap("house_kit_crown:1183")
	var drawn: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1184")
	var lidded := TypedRead.dict(TypedRead.dict(over[0], "crown"), "at") if not over.is_empty() else {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1185")
	if not lidded.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1186")
		for room: String in lidded:
			LapSpy_house_kit_crown.lap("house_kit_crown:1187")
			drawn[room] = true
	elif not over.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1189")
		for cell: Vector3i in roof.covered_cells:
			LapSpy_house_kit_crown.lap("house_kit_crown:1190")
			drawn[roof.rooms[roof.cells.find(cell)]] = true
	else:
		LapSpy_house_kit_crown.lap("house_kit_crown:1192")
		for target: Dictionary in primary:
			LapSpy_house_kit_crown.lap("house_kit_crown:1193")
			for room: String in TypedRead.arr(TypedRead.dict(target, "crown"), "rooms"):
				LapSpy_house_kit_crown.lap("house_kit_crown:1194")
				drawn[room] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:1195")
	var shown: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1196")
	for target: Dictionary in primary:
		LapSpy_house_kit_crown.lap("house_kit_crown:1197")
		not_yet_shown(TypedRead.arr(TypedRead.dict(target, "crown"), "placements"), shown)
	LapSpy_house_kit_crown.lap("house_kit_crown:1198")
	var towers := BuildingIndex.tower_bodies()
	LapSpy_house_kit_crown.lap("house_kit_crown:1199")
	var anchor := roof.cells[roof.rooms.find(anchor_id)]
	LapSpy_house_kit_crown.lap("house_kit_crown:1200")
	for i: int in roof.rooms.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:1201")
		var room := roof.rooms[i]
		LapSpy_house_kit_crown.lap("house_kit_crown:1202")
		var tower := TypedRead.dict(towers, room)
		LapSpy_house_kit_crown.lap("house_kit_crown:1203")
		if drawn.has(room) or TypedRead.arr(tower, "placements").is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1204")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1205")
		drawn[room] = true
		LapSpy_house_kit_crown.lap("house_kit_crown:1206")
		var shift := MapRoof.offset(roof.cells[i] - anchor)
		LapSpy_house_kit_crown.lap("house_kit_crown:1207")
		if not lidded.is_empty() and TypedRead.flag(TypedRead.dict(over[0], "crown"), "true_size"):
			LapSpy_house_kit_crown.lap("house_kit_crown:1208")
			var layout := roof.map_catalogue.layout
			LapSpy_house_kit_crown.lap("house_kit_crown:1209")
			var from_origin := layout.centre_of(room) - Vector2(anchor.x, anchor.y) - LidPlacement.drawn_over(layout, roof.rooms, roof.cells, anchor).position
			LapSpy_house_kit_crown.lap("house_kit_crown:1210")
			shift = Vector3(from_origin.x * Grid.SIZE, shift.y, -from_origin.y * Grid.SIZE)
		LapSpy_house_kit_crown.lap("house_kit_crown:1211")
		var body := shut_plan(roof.map_catalogue, TowerWays.opened(roof.map_catalogue, tower), house_under(roof, anchor_id))
		LapSpy_house_kit_crown.lap("house_kit_crown:1212")
		var own := body.merged({"placements": not_yet_shown(TypedRead.arr(body, "placements"), shown)}, true)
		LapSpy_house_kit_crown.lap("house_kit_crown:1213")
		found.append({"crown": own, "shift": shift, BESIDE: true, "body_of": room, WALLED: walls_a_room(body)})
		LapSpy_house_kit_crown.lap("house_kit_crown:1214")
		var annex := TypedRead.arr(tower, "annex")
		LapSpy_house_kit_crown.lap("house_kit_crown:1215")
		if room != anchor_id and not annex.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1216")
			found.append({"crown": {"rooms": [room], "family": "castle", "placements": annex}, "shift": shift, BESIDE: true, "body_of": room})
	LapSpy_house_kit_crown.lap("house_kit_crown:1217")
	return found


static func not_yet_shown(rows: Array, shown: Dictionary[String, bool]) -> Array:
	LapSpy_house_kit_crown.lap("house_kit_crown:1221")
	var fresh := rows.filter(func(row: Variant) -> bool: return not shown.has(TypedRead.text(TypedRead.dict_of(row), "of")))
	LapSpy_house_kit_crown.lap("house_kit_crown:1222")
	for row: Variant in fresh:
		LapSpy_house_kit_crown.lap("house_kit_crown:1223")
		var of := TypedRead.text(TypedRead.dict_of(row), "of")
		LapSpy_house_kit_crown.lap("house_kit_crown:1224")
		if not of.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1225")
			shown[of] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:1226")
	return fresh


static func leaves_cells(roof: MapRoof, targets: Array[Dictionary]) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1230")
	if targets.is_empty() or roof.rooms.size() != roof.cells.size() or roof.rooms.size() < 2:
		LapSpy_house_kit_crown.lap("house_kit_crown:1231")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1232")
	var towers := BuildingIndex.tower_bodies()
	LapSpy_house_kit_crown.lap("house_kit_crown:1233")
	var bodied: Dictionary[String, bool] = {}
	LapSpy_house_kit_crown.lap("house_kit_crown:1234")
	for target: Dictionary in targets:
		LapSpy_house_kit_crown.lap("house_kit_crown:1235")
		var crown := TypedRead.dict(target, "crown")
		LapSpy_house_kit_crown.lap("house_kit_crown:1236")
		var room := TypedRead.text(target, "body_of", roof.anchor_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1237")
		if not target.has("body_of") and crown != TowerWays.opened(roof.map_catalogue, TypedRead.dict(towers, roof.anchor_id)) \
				and TypedRead.arr(crown, "placements") != TypedRead.arr(TypedRead.dict(towers, roof.anchor_id), "annex"):
			LapSpy_house_kit_crown.lap("house_kit_crown:1239")
			return false
		LapSpy_house_kit_crown.lap("house_kit_crown:1240")
		bodied[room] = true
	LapSpy_house_kit_crown.lap("house_kit_crown:1241")
	return roof.covered_cells.any(func(cell: Vector3i) -> bool: return not bodied.has(roof.rooms[roof.cells.find(cell)]))


static func crowns_on(roof: MapRoof, anchor_id: String) -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1245")
	var crowns := BuildingIndex.resolved(roof.map_catalogue, "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:1246")
	var targets: Array[Dictionary] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1247")
	if crowns.has(anchor_id):
		LapSpy_house_kit_crown.lap("house_kit_crown:1248")
		targets.append({"crown": TypedRead.dict(crowns, anchor_id), "shift": Vector3.ZERO})
	else:
		LapSpy_house_kit_crown.lap("house_kit_crown:1250")
		var roof_plan := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROOF_CROWNS_PATH)), "crowns"), anchor_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1251")
		if not roof_plan.is_empty() and roof.map_catalogue != null and roof.anchor_id == anchor_id and roof.rooms.size() == 1 and roof.rooms[0] == anchor_id \
				and roof.cells.size() == 1 and roof.covered_cells.size() == 1 and not roof.dug_in and not roof.model_over and roof.named_model.is_empty() \
				and TypedRead.arr(roof_plan, "rooms") == [anchor_id] and not TypedRead.arr(roof_plan, "placements").is_empty() \
				and HouseKitRoofs.fits(roof.map_catalogue.layout, anchor_id, roof_plan):
			LapSpy_house_kit_crown.lap("house_kit_crown:1255")
			targets.append({"crown": roof_plan, "shift": Vector3.ZERO})
			LapSpy_house_kit_crown.lap("house_kit_crown:1256")
			return targets
		LapSpy_house_kit_crown.lap("house_kit_crown:1257")
		var tower := TypedRead.dict(BuildingIndex.tower_bodies(), anchor_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1258")
		if roof.anchor_id == anchor_id and not TypedRead.arr(tower, "placements").is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1259")
			targets.append({"crown": TowerWays.opened(roof.map_catalogue, tower), "shift": Vector3.ZERO})
			LapSpy_house_kit_crown.lap("house_kit_crown:1260")
			return targets
		LapSpy_house_kit_crown.lap("house_kit_crown:1261")
		var legacy: Dictionary = JsonFile.fixed(FORNOST_PATH)
		LapSpy_house_kit_crown.lap("house_kit_crown:1262")
		var outside := TypedRead.dict(legacy, "crowns")
		LapSpy_house_kit_crown.lap("house_kit_crown:1263")
		var used: Dictionary[String, bool] = {}
		LapSpy_house_kit_crown.lap("house_kit_crown:1264")
		if not roof.rooms.is_empty() and roof.rooms.size() == roof.cells.size():
			LapSpy_house_kit_crown.lap("house_kit_crown:1265")
			var anchor_cell: Vector3i = roof.cells[maxi(roof.rooms.find(anchor_id), 0)]
			LapSpy_house_kit_crown.lap("house_kit_crown:1266")
			for i: int in roof.rooms.size():
				LapSpy_house_kit_crown.lap("house_kit_crown:1267")
				var rid: String = roof.rooms[i]
				LapSpy_house_kit_crown.lap("house_kit_crown:1268")
				if used.has(rid) or not outside.has(rid):
					LapSpy_house_kit_crown.lap("house_kit_crown:1269")
					continue
				LapSpy_house_kit_crown.lap("house_kit_crown:1270")
				var crown := TypedRead.dict(outside, rid)
				LapSpy_house_kit_crown.lap("house_kit_crown:1271")
				for member: String in TypedRead.arr(crown, "rooms"):
					LapSpy_house_kit_crown.lap("house_kit_crown:1272")
					used[member] = true
				LapSpy_house_kit_crown.lap("house_kit_crown:1273")
				var delta: Vector3i = roof.cells[i] - anchor_cell
				LapSpy_house_kit_crown.lap("house_kit_crown:1274")
				var shift := Vector3(float(delta.x) * Grid.SIZE, 0.0, -float(delta.y) * Grid.SIZE)
				LapSpy_house_kit_crown.lap("house_kit_crown:1275")
				targets.append(storey_target(roof.map_catalogue, crown, shift))
		elif outside.has(anchor_id):
			LapSpy_house_kit_crown.lap("house_kit_crown:1277")
			targets.append(storey_target(roof.map_catalogue, TypedRead.dict(outside, anchor_id), Vector3.ZERO))
	LapSpy_house_kit_crown.lap("house_kit_crown:1278")
	for target: Dictionary in targets:
		LapSpy_house_kit_crown.lap("house_kit_crown:1279")
		target["crown"] = shut_plan(roof.map_catalogue, TypedRead.dict(target, "crown"), house_under(roof, anchor_id))
	LapSpy_house_kit_crown.lap("house_kit_crown:1280")
	return targets


static func house_under(roof: MapRoof, anchor_id: String) -> Array:
	LapSpy_house_kit_crown.lap("house_kit_crown:1284")
	if roof.rooms.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1285")
		return [anchor_id]
	LapSpy_house_kit_crown.lap("house_kit_crown:1286")
	return roof.rooms


static func shut_plan(catalogue: MapCatalogue, crown: Dictionary, rooms: Array) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:1290")
	var board := TypedRead.arr(crown, "board")
	LapSpy_house_kit_crown.lap("house_kit_crown:1291")
	if board.is_empty() or not unknown_under(catalogue, rooms):
		LapSpy_house_kit_crown.lap("house_kit_crown:1292")
		return crown
	LapSpy_house_kit_crown.lap("house_kit_crown:1293")
	return crown.merged({"placements": TypedRead.arr(crown, "placements") + board}, true)


static func unknown_under(catalogue: MapCatalogue, rooms: Array) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1297")
	return catalogue != null and rooms.any(func(room: String) -> bool: return HouseWays.inside_unknown(catalogue, room))


static func boarded(catalogue: MapCatalogue, rooms: Array) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1301")
	if not unknown_under(catalogue, rooms):
		LapSpy_house_kit_crown.lap("house_kit_crown:1302")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1303")
	var planned := BuildingIndex.resolved(catalogue, "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:1304")
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:1305")
	return rooms.any(func(room: String) -> bool:
		return not TypedRead.arr(TypedRead.dict(planned if planned.has(room) else fornost, room), "board").is_empty() \
				or not TypedRead.arr(HouseKitRoofs.lid_plan(room), "board").is_empty())


static func stand_house(holder: Node3D, design: String, centre: Vector3, edge: String,
		stretch: Vector3 = Vector3(0.85, 1.0, 0.85), finish: String = "") -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1312")
	var designs: Dictionary = JsonFile.fixed(RING_PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:1313")
	var plan := TypedRead.dict(designs, design)
	LapSpy_house_kit_crown.lap("house_kit_crown:1314")
	if plan.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1315")
		push_error("Missing ring house design " + design)
		LapSpy_house_kit_crown.lap("house_kit_crown:1316")
		return
	LapSpy_house_kit_crown.lap("house_kit_crown:1317")
	var house := MapRoof.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1318")
	house.name = "RingHouse"
	LapSpy_house_kit_crown.lap("house_kit_crown:1319")
	house.position = centre
	LapSpy_house_kit_crown.lap("house_kit_crown:1320")
	house.scale = stretch
	LapSpy_house_kit_crown.lap("house_kit_crown:1321")
	if not finish.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1322")
		plan = plan.duplicate(true)
		LapSpy_house_kit_crown.lap("house_kit_crown:1323")
		for piece: Dictionary in TypedRead.arr(plan, "placements"):
			LapSpy_house_kit_crown.lap("house_kit_crown:1324")
			if TypedRead.text(piece, "part") in ["base_course", "backing", "gable"]:
				LapSpy_house_kit_crown.lap("house_kit_crown:1325")
				piece["material"] = finish
				LapSpy_house_kit_crown.lap("house_kit_crown:1326")
				piece.erase("colour")
	LapSpy_house_kit_crown.lap("house_kit_crown:1327")
	holder.add_child(house)
	LapSpy_house_kit_crown.lap("house_kit_crown:1328")
	house.add_to_group(MapRoof.STANDING_HOUSE)
	LapSpy_house_kit_crown.lap("house_kit_crown:1329")
	draw_plans(house, edge, [{"crown": plan, "shift": Vector3.ZERO}])


static func _vertical_span(p: Dictionary, origin: Vector3) -> Vector2:
	LapSpy_house_kit_crown.lap("house_kit_crown:1333")
	if str(p.get("shape", "box")) == "hull":
		LapSpy_house_kit_crown.lap("house_kit_crown:1334")
		var lo: float = INF
		LapSpy_house_kit_crown.lap("house_kit_crown:1335")
		var hi: float = -INF
		LapSpy_house_kit_crown.lap("house_kit_crown:1336")
		var points_v: Variant = p.get("points")
		LapSpy_house_kit_crown.lap("house_kit_crown:1337")
		if points_v is Array:
			LapSpy_house_kit_crown.lap("house_kit_crown:1338")
			for point_v: Variant in points_v:
				LapSpy_house_kit_crown.lap("house_kit_crown:1339")
				var point: Vector3 = _as_vec3(point_v)
				LapSpy_house_kit_crown.lap("house_kit_crown:1340")
				lo = minf(lo, origin.y + point.y)
				LapSpy_house_kit_crown.lap("house_kit_crown:1341")
				hi = maxf(hi, origin.y + point.y)
		LapSpy_house_kit_crown.lap("house_kit_crown:1342")
		return Vector2(lo, hi)
	LapSpy_house_kit_crown.lap("house_kit_crown:1343")
	var size: Vector3 = _as_vec3(p.get("size"))
	LapSpy_house_kit_crown.lap("house_kit_crown:1344")
	return Vector2(origin.y - size.y * 0.5, origin.y + size.y * 0.5)


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1348")
	var doc: Dictionary = JsonFile.fixed(PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:1349")
	var crowns := TypedRead.dict(doc, "crowns")
	LapSpy_house_kit_crown.lap("house_kit_crown:1350")
	var designs: Dictionary = JsonFile.fixed(RING_PATH)
	LapSpy_house_kit_crown.lap("house_kit_crown:1351")
	var drawn: Array[Dictionary] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1352")
	for faded: bool in [false, true]:
		LapSpy_house_kit_crown.lap("house_kit_crown:1353")
		var holder := Node3D.new()
		LapSpy_house_kit_crown.lap("house_kit_crown:1354")
		for anchor: String in crowns:
			LapSpy_house_kit_crown.lap("house_kit_crown:1355")
			var roof := MapRoof.new()
			LapSpy_house_kit_crown.lap("house_kit_crown:1356")
			holder.add_child(roof)
			LapSpy_house_kit_crown.lap("house_kit_crown:1357")
			draw_plans(roof, anchor, [{"crown": TypedRead.dict(crowns, anchor), "shift": Vector3.ZERO}])
		LapSpy_house_kit_crown.lap("house_kit_crown:1358")
		for design: String in designs:
			LapSpy_house_kit_crown.lap("house_kit_crown:1359")
			stand_house(holder, design, Vector3.ZERO, design)
		LapSpy_house_kit_crown.lap("house_kit_crown:1360")
		for node: Node in holder.find_children("*", "Node3D", true, false):
			LapSpy_house_kit_crown.lap("house_kit_crown:1361")
			if node is MapRoof:
				LapSpy_house_kit_crown.lap("house_kit_crown:1362")
				(node as MapRoof).set_faded(faded)
		LapSpy_house_kit_crown.lap("house_kit_crown:1363")
		drawn.append({"piece": holder, "bare": true})
	LapSpy_house_kit_crown.lap("house_kit_crown:1364")
	var leaves := Node3D.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1365")
	for folder: String in PLAN_FOLDERS:
		LapSpy_house_kit_crown.lap("house_kit_crown:1366")
		for file: String in DirAccess.get_files_at(folder):
			LapSpy_house_kit_crown.lap("house_kit_crown:1367")
			if file.get_extension() != "json":
				LapSpy_house_kit_crown.lap("house_kit_crown:1368")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1369")
			var plan: Dictionary = JsonFile.fixed(folder + file)
			LapSpy_house_kit_crown.lap("house_kit_crown:1370")
			for part: Array in plan_parts(plan, Pour.new()):
				LapSpy_house_kit_crown.lap("house_kit_crown:1371")
				if str(part[3]).is_empty():
					LapSpy_house_kit_crown.lap("house_kit_crown:1372")
					continue
				LapSpy_house_kit_crown.lap("house_kit_crown:1373")
				var mesh: Mesh = part[0]
				LapSpy_house_kit_crown.lap("house_kit_crown:1374")
				var material: Material = part[2]
				LapSpy_house_kit_crown.lap("house_kit_crown:1375")
				var leaf := MeshInstance3D.new()
				LapSpy_house_kit_crown.lap("house_kit_crown:1376")
				leaf.mesh = mesh
				LapSpy_house_kit_crown.lap("house_kit_crown:1377")
				leaf.material_override = material
				LapSpy_house_kit_crown.lap("house_kit_crown:1378")
				leaves.add_child(leaf)
	LapSpy_house_kit_crown.lap("house_kit_crown:1379")
	drawn.append({"piece": leaves})
	LapSpy_house_kit_crown.lap("house_kit_crown:1380")
	for faded: bool in [false, true]:
		LapSpy_house_kit_crown.lap("house_kit_crown:1381")
		var portal := PortalIcon.new()
		LapSpy_house_kit_crown.lap("house_kit_crown:1382")
		for path: String in OUTER_FILES:
			LapSpy_house_kit_crown.lap("house_kit_crown:1383")
			for space_id: String in TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces"):
				LapSpy_house_kit_crown.lap("house_kit_crown:1384")
				build_portal(portal, space_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1385")
		for file: String in DirAccess.get_files_at(SHELL_FOLDER):
			LapSpy_house_kit_crown.lap("house_kit_crown:1386")
			if file.get_extension() == "json":
				LapSpy_house_kit_crown.lap("house_kit_crown:1387")
				portal.place_shell(SHELL_FOLDER + file, null, "Shell")
		LapSpy_house_kit_crown.lap("house_kit_crown:1388")
		portal.set_faded(faded)
		LapSpy_house_kit_crown.lap("house_kit_crown:1389")
		drawn.append({"piece": portal})
	LapSpy_house_kit_crown.lap("house_kit_crown:1390")
	return drawn


static func frame_of(finish: Dictionary, room: String, side: String) -> Dictionary:
	LapSpy_house_kit_crown.lap("house_kit_crown:1394")
	return TypedRead.dict(TypedRead.dict(TypedRead.dict(TypedRead.dict(finish, "plan"), "frames"), room), side)


static func frame_out(finish: Dictionary, room: String, side: String) -> float:
	LapSpy_house_kit_crown.lap("house_kit_crown:1398")
	return TypedRead.num(frame_of(finish, room, side), "out")


static func ground_frame(finish: Dictionary, room: String, side: String, window: Dictionary) -> Array:
	LapSpy_house_kit_crown.lap("house_kit_crown:1402")
	var plan := TypedRead.dict(finish, "plan")
	LapSpy_house_kit_crown.lap("house_kit_crown:1403")
	var frame := frame_of(finish, room, side)
	LapSpy_house_kit_crown.lap("house_kit_crown:1404")
	var planned := TypedRead.arr(frame, "way")
	LapSpy_house_kit_crown.lap("house_kit_crown:1405")
	var way: Array = [] if window.is_empty() else TypedRead.arr(window, "at") + [window.get("width"), window.get("height")]
	LapSpy_house_kit_crown.lap("house_kit_crown:1406")
	if frame.is_empty() or way.size() != planned.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:1407")
		return []
	LapSpy_house_kit_crown.lap("house_kit_crown:1408")
	for i: int in way.size():
		LapSpy_house_kit_crown.lap("house_kit_crown:1409")
		if absf(TypedRead.num_of(way[i]) - TypedRead.num_of(planned[i])) > 0.01:
			LapSpy_house_kit_crown.lap("house_kit_crown:1410")
			return []
	LapSpy_house_kit_crown.lap("house_kit_crown:1411")
	var ground := TypedRead.arr(plan, "miniature_ground")
	LapSpy_house_kit_crown.lap("house_kit_crown:1412")
	return TypedRead.arr(frame, "rows").map(func(at: Variant) -> Dictionary: return TypedRead.dict_of(ground[_as_int(at)]))


static func stand_frame(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, cuts := HouseKitParts.Cuts.new()) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1416")
	stand_rows(holder, finish, rows, centre, "GroundFrame", cuts)


static func stand_rows(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, label: String, cuts := HouseKitParts.Cuts.new()) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1420")
	var offset := TypedRead.arr(finish, "offset")
	LapSpy_house_kit_crown.lap("house_kit_crown:1421")
	var pour := Pour.new(true)
	LapSpy_house_kit_crown.lap("house_kit_crown:1422")
	var shift := centre - Vector3(_as_float(offset[0]), 0.0, -_as_float(offset[1])) * Grid.SIZE
	LapSpy_house_kit_crown.lap("house_kit_crown:1423")
	append_plan({"placements": rows, "family": TypedRead.dict(finish, "plan").get("family", "")}, shift, pour, pour, Panes.new("", false), null,
		HouseKitParts.Stock.new(true, cuts))
	LapSpy_house_kit_crown.lap("house_kit_crown:1425")
	for node: MeshInstance3D in pour.nodes():
		LapSpy_house_kit_crown.lap("house_kit_crown:1426")
		node.name = label
		LapSpy_house_kit_crown.lap("house_kit_crown:1427")
		holder.add_child(node, true)


static func draw_plans(roof: MapRoof, anchor_id: String, targets: Array[Dictionary]) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1431")
	var holder := Node3D.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1432")
	holder.name = "HouseKitCrown"
	LapSpy_house_kit_crown.lap("house_kit_crown:1433")
	roof.add_child(holder)
	LapSpy_house_kit_crown.lap("house_kit_crown:1434")
	var draft := HouseDraft.ready_under(roof, anchor_id, targets)
	LapSpy_house_kit_crown.lap("house_kit_crown:1435")
	var pour := draft.pour
	LapSpy_house_kit_crown.lap("house_kit_crown:1436")
	var panes := draft.panes
	LapSpy_house_kit_crown.lap("house_kit_crown:1437")
	var is_old: bool = false
	LapSpy_house_kit_crown.lap("house_kit_crown:1438")
	var wall_top: float = 0.0
	LapSpy_house_kit_crown.lap("house_kit_crown:1439")
	var grounded: bool = false
	LapSpy_house_kit_crown.lap("house_kit_crown:1440")
	roof.stands_walls = false
	LapSpy_house_kit_crown.lap("house_kit_crown:1441")
	roof.walls_room = false
	LapSpy_house_kit_crown.lap("house_kit_crown:1442")
	roof.walled_rooms.clear()
	LapSpy_house_kit_crown.lap("house_kit_crown:1443")
	roof.bodied.clear()
	LapSpy_house_kit_crown.lap("house_kit_crown:1444")
	for entry: Dictionary in targets:
		LapSpy_house_kit_crown.lap("house_kit_crown:1445")
		var src: Dictionary = entry["crown"]
		LapSpy_house_kit_crown.lap("house_kit_crown:1446")
		var beside := TypedRead.flag(entry, BESIDE)
		LapSpy_house_kit_crown.lap("house_kit_crown:1447")
		if beside:
			LapSpy_house_kit_crown.lap("house_kit_crown:1448")
			var room := TypedRead.text(entry, "body_of", roof.anchor_id)
			LapSpy_house_kit_crown.lap("house_kit_crown:1449")
			roof.bodied.append(room)
			LapSpy_house_kit_crown.lap("house_kit_crown:1450")
			if TypedRead.flag(entry, WALLED) or walls_a_room(src):
				LapSpy_house_kit_crown.lap("house_kit_crown:1451")
				roof.walled_rooms.append(room)
		else:
			LapSpy_house_kit_crown.lap("house_kit_crown:1453")
			roof.walls_room = roof.walls_room or walls_a_room(src)
			LapSpy_house_kit_crown.lap("house_kit_crown:1454")
			wall_top = maxf(wall_top, _as_float(src.get("wall_top", 0.0)))
		LapSpy_house_kit_crown.lap("house_kit_crown:1455")
		if not beside and src.has("wall_head"):
			LapSpy_house_kit_crown.lap("house_kit_crown:1456")
			roof.wall_head = TypedRead.dict(src, "wall_head")
		LapSpy_house_kit_crown.lap("house_kit_crown:1457")
		var shift: Vector3 = entry["shift"]
		LapSpy_house_kit_crown.lap("house_kit_crown:1458")
		if src.get("old", false) == true:
			LapSpy_house_kit_crown.lap("house_kit_crown:1459")
			is_old = true
		LapSpy_house_kit_crown.lap("house_kit_crown:1460")
		var rows := TypedRead.arr(src, "placements")
		LapSpy_house_kit_crown.lap("house_kit_crown:1461")
		var ground_crown: bool = rows.any(func(item: Variant) -> bool:
			return TypedRead.flag(TypedRead.dict_of(item), "ground"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1463")
		for item: Variant in ([] if beside else rows):
			LapSpy_house_kit_crown.lap("house_kit_crown:1464")
			if not item is Dictionary:
				LapSpy_house_kit_crown.lap("house_kit_crown:1465")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1466")
			var piece: Dictionary = item
			LapSpy_house_kit_crown.lap("house_kit_crown:1467")
			if not ground_crown and not TypedRead.flag(piece, "ground"):
				LapSpy_house_kit_crown.lap("house_kit_crown:1468")
				continue
			LapSpy_house_kit_crown.lap("house_kit_crown:1469")
			if TypedRead.flag(piece, "ground"):
				LapSpy_house_kit_crown.lap("house_kit_crown:1470")
				grounded = true
			LapSpy_house_kit_crown.lap("house_kit_crown:1471")
			var part: String = str(piece.get("part", ""))
			LapSpy_house_kit_crown.lap("house_kit_crown:1472")
			if part in WALL_BODY_PARTS:
				LapSpy_house_kit_crown.lap("house_kit_crown:1473")
				wall_top = maxf(wall_top, _vertical_span(piece, _as_vec3(piece.get("origin")) + shift).y)
	LapSpy_house_kit_crown.lap("house_kit_crown:1474")
	var bounds := AABB()
	LapSpy_house_kit_crown.lap("house_kit_crown:1475")
	var first: bool = true
	LapSpy_house_kit_crown.lap("house_kit_crown:1476")
	for node: MeshInstance3D in pour.nodes():
		LapSpy_house_kit_crown.lap("house_kit_crown:1477")
		if is_old:
			LapSpy_house_kit_crown.lap("house_kit_crown:1478")
			PieceSurfaces.dress(node, {&"house_age": OLD})
		LapSpy_house_kit_crown.lap("house_kit_crown:1479")
		PieceSurfaces.dress(node, {&"house_shade": shade_of(anchor_id)})
		LapSpy_house_kit_crown.lap("house_kit_crown:1480")
		holder.add_child(node)
		LapSpy_house_kit_crown.lap("house_kit_crown:1481")
		var b: AABB = node.get_aabb()
		LapSpy_house_kit_crown.lap("house_kit_crown:1482")
		bounds = b if first else bounds.merge(b)
		LapSpy_house_kit_crown.lap("house_kit_crown:1483")
		first = false
		LapSpy_house_kit_crown.lap("house_kit_crown:1484")
		roof.pieces.append(node)
		LapSpy_house_kit_crown.lap("house_kit_crown:1485")
		roof.labels.append("HouseKitCrown")
		LapSpy_house_kit_crown.lap("house_kit_crown:1486")
		roof.stands_walls = roof.stands_walls or node.has_meta(MapRoof.STANDS_WALL)
	LapSpy_house_kit_crown.lap("house_kit_crown:1487")
	for at: Vector3 in pour.lanterns:
		LapSpy_house_kit_crown.lap("house_kit_crown:1488")
		roof.glows.append(PropLights.attach_porch(holder, at))
	LapSpy_house_kit_crown.lap("house_kit_crown:1489")
	for entry: Dictionary in targets:
		LapSpy_house_kit_crown.lap("house_kit_crown:1490")
		var crown := TypedRead.dict(entry, "crown")
		LapSpy_house_kit_crown.lap("house_kit_crown:1491")
		var own := TypedRead.arr(crown, "rooms")
		LapSpy_house_kit_crown.lap("house_kit_crown:1492")
		var lived := ChimneySmoke.hearth_of(roof.map_catalogue, house_under(roof, anchor_id) if own.is_empty() else own)
		LapSpy_house_kit_crown.lap("house_kit_crown:1493")
		var laid_at: Vector3 = entry["shift"]
		LapSpy_house_kit_crown.lap("house_kit_crown:1494")
		roof.glows.append_array(ChimneySmoke.of_plan(holder, crown, Transform3D(Basis.IDENTITY, laid_at), lived, anchor_id))
	LapSpy_house_kit_crown.lap("house_kit_crown:1495")
	if not panes.poses.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1496")
		roof.window_panes = panes.node()
		LapSpy_house_kit_crown.lap("house_kit_crown:1497")
		holder.add_child(roof.window_panes)
	LapSpy_house_kit_crown.lap("house_kit_crown:1498")
	roof.extent = bounds
	LapSpy_house_kit_crown.lap("house_kit_crown:1499")
	if wall_top > 0.0:
		LapSpy_house_kit_crown.lap("house_kit_crown:1500")
		roof.base = wall_top
		LapSpy_house_kit_crown.lap("house_kit_crown:1501")
		roof.fits_wall_top = not grounded
	LapSpy_house_kit_crown.lap("house_kit_crown:1502")
	return true


static func portal_leaf(icon: PortalIcon, src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1506")
	for part: Array in leaf_parts(src, piece, size, pose):
		LapSpy_house_kit_crown.lap("house_kit_crown:1507")
		var mesh: Mesh = part[0]
		LapSpy_house_kit_crown.lap("house_kit_crown:1508")
		var hung: Transform3D = part[1]
		LapSpy_house_kit_crown.lap("house_kit_crown:1509")
		var material: Material = part[2]
		LapSpy_house_kit_crown.lap("house_kit_crown:1510")
		var leaf := icon.add_piece(mesh, hung, material, "HouseKitDoor")
		LapSpy_house_kit_crown.lap("house_kit_crown:1511")
		leaf.set_meta(HouseDoor.LEAF, part[3])
		LapSpy_house_kit_crown.lap("house_kit_crown:1512")
		leaf.set_meta(HouseDoor.AXIS, part[4])
		LapSpy_house_kit_crown.lap("house_kit_crown:1513")
		var way := TypedRead.arr(piece, "way")
		LapSpy_house_kit_crown.lap("house_kit_crown:1514")
		if way.size() == 2:
			LapSpy_house_kit_crown.lap("house_kit_crown:1515")
			leaf.set_meta(HouseDoor.OUT, part[5])
			LapSpy_house_kit_crown.lap("house_kit_crown:1516")
			var adopted: Array[MeshInstance3D] = [leaf]
			LapSpy_house_kit_crown.lap("house_kit_crown:1517")
			var catalogue := icon.catalogue_of()
			LapSpy_house_kit_crown.lap("house_kit_crown:1518")
			if catalogue != null:
				LapSpy_house_kit_crown.lap("house_kit_crown:1519")
				HouseDoor.adopt_leaves(catalogue, icon, str(way[0]), str(way[1]), icon.drop_piece, adopted)


static func leaf_count(kind: String, piece: Dictionary, width: float) -> int:
	LapSpy_house_kit_crown.lap("house_kit_crown:1523")
	if not TypedRead.text(piece, "file").is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1524")
		return 1
	LapSpy_house_kit_crown.lap("house_kit_crown:1525")
	return DoorwayOpenings.leaves(kind, width)


static func leaf_parts(src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> Array[Array]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1529")
	var made: Array[Array] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1530")
	var kind := TypedRead.text(src, "leaf_kind")
	LapSpy_house_kit_crown.lap("house_kit_crown:1531")
	if kind in ["", "none"]:
		LapSpy_house_kit_crown.lap("house_kit_crown:1532")
		return made
	LapSpy_house_kit_crown.lap("house_kit_crown:1533")
	var count := leaf_count(kind, piece, size.x)
	LapSpy_house_kit_crown.lap("house_kit_crown:1534")
	var hinge := _as_vec3(piece.get("pivot"))
	LapSpy_house_kit_crown.lap("house_kit_crown:1535")
	var axis := _as_float(piece["axis"])
	LapSpy_house_kit_crown.lap("house_kit_crown:1536")
	var across := pose.basis.x * axis
	LapSpy_house_kit_crown.lap("house_kit_crown:1537")
	for i: int in count:
		LapSpy_house_kit_crown.lap("house_kit_crown:1538")
		var pivot := hinge if i == 0 else hinge + across * size.x
		LapSpy_house_kit_crown.lap("house_kit_crown:1539")
		var centre := pose.origin + across * size.x * ((float(i) + 0.5) / count - 0.5)
		LapSpy_house_kit_crown.lap("house_kit_crown:1540")
		for each: Array in _leaf_meshes(src, piece, Vector3(size.x / count, size.y, size.z), (axis > 0.0) == (i == 0),
				Transform3D(pose.basis, centre - pivot)):
			LapSpy_house_kit_crown.lap("house_kit_crown:1542")
			made.append([each[0], Transform3D(Basis.IDENTITY, pivot), HouseScans.material_for(str(each[1]), str(each[2])), str(piece["key"]),
				Vector3.UP * (axis if i == 0 else -axis), pose.basis.z])
	LapSpy_house_kit_crown.lap("house_kit_crown:1544")
	return made


static func is_plan(path: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1548")
	for folder: String in PLAN_FOLDERS:
		LapSpy_house_kit_crown.lap("house_kit_crown:1549")
		if path.begins_with(folder):
			LapSpy_house_kit_crown.lap("house_kit_crown:1550")
			return true
	LapSpy_house_kit_crown.lap("house_kit_crown:1551")
	return false


static func is_shell(path: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1555")
	return path.begins_with(SHELL_FOLDER)


static func plan_foot(plan: Dictionary) -> Vector3:
	LapSpy_house_kit_crown.lap("house_kit_crown:1559")
	return _as_vec3(plan.get("door_foot"))


static func plan_box(plan: Dictionary) -> AABB:
	LapSpy_house_kit_crown.lap("house_kit_crown:1563")
	return AABB(_as_vec3(plan.get("low")), _as_vec3(plan.get("size")))


static func plan_walls(plan: Dictionary) -> Array[Dictionary]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1567")
	var walls := plan.duplicate()
	LapSpy_house_kit_crown.lap("house_kit_crown:1568")
	walls["placements"] = TypedRead.arr(plan, "placements").filter(func(row: Variant) -> bool:
		return TypedRead.text(TypedRead.dict_of(row), "part") != "door_leaf")
	LapSpy_house_kit_crown.lap("house_kit_crown:1570")
	return [{"crown": walls, "shift": Vector3.ZERO}]


static func plan_parts(plan: Dictionary, pour: Pour) -> Array[Array]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1574")
	var made: Array[Array] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1575")
	for row_v: Variant in TypedRead.arr(plan, "placements"):
		LapSpy_house_kit_crown.lap("house_kit_crown:1576")
		var row := TypedRead.dict_of(row_v)
		LapSpy_house_kit_crown.lap("house_kit_crown:1577")
		if TypedRead.text(row, "part") == "door_leaf":
			LapSpy_house_kit_crown.lap("house_kit_crown:1578")
			var turn := Basis(Vector3.UP, deg_to_rad(_as_float(row.get("yaw"))))
			LapSpy_house_kit_crown.lap("house_kit_crown:1579")
			made.append_array(leaf_parts(plan, row, _as_vec3(row.get("size")), Transform3D(turn, _as_vec3(row.get("origin")))))
	LapSpy_house_kit_crown.lap("house_kit_crown:1580")
	for leaf: Array in made:
		LapSpy_house_kit_crown.lap("house_kit_crown:1581")
		var mesh: Mesh = leaf[0]
		LapSpy_house_kit_crown.lap("house_kit_crown:1582")
		ModelMeshes.mark(mesh, pour.waits)
	LapSpy_house_kit_crown.lap("house_kit_crown:1583")
	for key: String in pour.kinds:
		LapSpy_house_kit_crown.lap("house_kit_crown:1584")
		var mesh := pour.mesh_of(key)
		LapSpy_house_kit_crown.lap("house_kit_crown:1585")
		if mesh.get_surface_count() > 0:
			LapSpy_house_kit_crown.lap("house_kit_crown:1586")
			made.append([mesh, Transform3D.IDENTITY, pour.material_of(key), ""])
	LapSpy_house_kit_crown.lap("house_kit_crown:1587")
	return made


static func _leaf_meshes(src: Dictionary, piece: Dictionary, size: Vector3, hinge_left: bool, pose: Transform3D) -> Array[Array]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1591")
	var pour := Pour.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1592")
	var kind := TypedRead.text(piece, "material")
	LapSpy_house_kit_crown.lap("house_kit_crown:1593")
	var colour := TypedRead.text(piece, "colour")
	LapSpy_house_kit_crown.lap("house_kit_crown:1594")
	KitLoad.open_scope()
	LapSpy_house_kit_crown.lap("house_kit_crown:1595")
	var laid := HouseKitParts.leaf(piece, size, hinge_left, HouseKitParts.kit_of(src))
	LapSpy_house_kit_crown.lap("house_kit_crown:1596")
	pour.waits = KitLoad.close_scope()
	LapSpy_house_kit_crown.lap("house_kit_crown:1597")
	var keys: Array[String] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1598")
	if laid.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1599")
		_append_box(pour.tool_of(kind, colour), size, pose)
		LapSpy_house_kit_crown.lap("house_kit_crown:1600")
		keys.append(pour.key_of(kind, colour))
	else:
		LapSpy_house_kit_crown.lap("house_kit_crown:1602")
		for each: HouseKitParts.Laid in laid:
			LapSpy_house_kit_crown.lap("house_kit_crown:1603")
			each.vertices = pose * each.vertices
			LapSpy_house_kit_crown.lap("house_kit_crown:1604")
			each.normals = Transform3D(pose.basis, Vector3.ZERO) * each.normals
			LapSpy_house_kit_crown.lap("house_kit_crown:1605")
			pour.lay(each)
			LapSpy_house_kit_crown.lap("house_kit_crown:1606")
			var key := pour.key_of(each.material, each.colour)
			LapSpy_house_kit_crown.lap("house_kit_crown:1607")
			if not keys.has(key):
				LapSpy_house_kit_crown.lap("house_kit_crown:1608")
				keys.append(key)
		LapSpy_house_kit_crown.lap("house_kit_crown:1609")
		_append_box(pour.tool_of(kind, colour, pour.far), size, pose)
		LapSpy_house_kit_crown.lap("house_kit_crown:1610")
		if not keys.has(pour.key_of(kind, colour)):
			LapSpy_house_kit_crown.lap("house_kit_crown:1611")
			keys.append(pour.key_of(kind, colour))
	LapSpy_house_kit_crown.lap("house_kit_crown:1612")
	var made: Array[Array] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1613")
	for key: String in keys:
		LapSpy_house_kit_crown.lap("house_kit_crown:1614")
		made.append([pour.mesh_of(key), pour.kinds[key][0], pour.kinds[key][1]])
	LapSpy_house_kit_crown.lap("house_kit_crown:1615")
	return made


static func portal_fits(src: Dictionary, row: Dictionary, space_id: String, catalogue: MapCatalogue) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1619")
	if not src.has("way") or row.get("key") != src["way"] or WayObject.model_space(row) != space_id or not WayRecords.shuts(row):
		LapSpy_house_kit_crown.lap("house_kit_crown:1620")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1621")
	if TypedRead.text(TypedRead.dict(row, "leaf"), "kind") != src["leaf_kind"]:
		LapSpy_house_kit_crown.lap("house_kit_crown:1622")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1623")
	var panels := TypedRead.arr(src, "placements").filter(func(p: Dictionary) -> bool: return p.get("part") == "door_leaf")
	LapSpy_house_kit_crown.lap("house_kit_crown:1624")
	if panels.size() != 1:
		LapSpy_house_kit_crown.lap("house_kit_crown:1625")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1626")
	var planned := TypedRead.arr(src, "way_opening") if src.has("way_opening") else TypedRead.arr(TypedRead.dict_of(panels[0]), "size")
	LapSpy_house_kit_crown.lap("house_kit_crown:1627")
	var faces := TypedRead.dict(row, "faces")
	LapSpy_house_kit_crown.lap("house_kit_crown:1628")
	var inside := false
	LapSpy_house_kit_crown.lap("house_kit_crown:1629")
	for key: String in faces:
		LapSpy_house_kit_crown.lap("house_kit_crown:1630")
		var face := TypedRead.dict(faces, key)
		LapSpy_house_kit_crown.lap("house_kit_crown:1631")
		if TypedRead.arr(src, "rooms").has(face.get("room")):
			LapSpy_house_kit_crown.lap("house_kit_crown:1632")
			inside = face.get("dir") == src["door_side"] and TypedRead.flag(face, "exit")
		LapSpy_house_kit_crown.lap("house_kit_crown:1633")
		var opening := WayObject.opening_of(row, key, catalogue)
		LapSpy_house_kit_crown.lap("house_kit_crown:1634")
		if not is_equal_approx(TypedRead.num_of(planned[0]), _as_float(opening.get("width"))) or not is_equal_approx(TypedRead.num_of(planned[1]), _as_float(opening.get("height"))):
			LapSpy_house_kit_crown.lap("house_kit_crown:1635")
			return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1636")
	return inside and faces.size() == 2


const GEM_LOD: float = 0.5
static func gem_draft(kept: Dictionary, space_id: String) -> HouseDraft:
	LapSpy_house_kit_crown.lap("house_kit_crown:1641")
	if not kept.has(space_id):
		LapSpy_house_kit_crown.lap("house_kit_crown:1642")
		var src := gem_plan(space_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1643")
		if src.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1644")
			return null
		LapSpy_house_kit_crown.lap("house_kit_crown:1645")
		var made := HouseDraft.new(space_id, plan_walls(src), false)
		LapSpy_house_kit_crown.lap("house_kit_crown:1646")
		made.lay_scale = GEM_LOD
		LapSpy_house_kit_crown.lap("house_kit_crown:1647")
		made.meshes_ahead = true
		LapSpy_house_kit_crown.lap("house_kit_crown:1648")
		kept[space_id] = made
	LapSpy_house_kit_crown.lap("house_kit_crown:1649")
	return kept[space_id]


static func warm_gems(kept: Dictionary, spaces: Array[String], until: int) -> Array[String]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1653")
	var left: Array[String] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1654")
	for space_id: String in spaces:
		LapSpy_house_kit_crown.lap("house_kit_crown:1655")
		var draft := gem_draft(kept, space_id)
		LapSpy_house_kit_crown.lap("house_kit_crown:1656")
		if draft != null and not draft.step(until):
			LapSpy_house_kit_crown.lap("house_kit_crown:1657")
			left.append(space_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:1658")
	return left


static func gem_ids() -> Array[String]:
	LapSpy_house_kit_crown.lap("house_kit_crown:1662")
	var found: Array[String] = []
	LapSpy_house_kit_crown.lap("house_kit_crown:1663")
	for path: String in OUTER_FILES:
		LapSpy_house_kit_crown.lap("house_kit_crown:1664")
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		LapSpy_house_kit_crown.lap("house_kit_crown:1665")
		for key: String in spaces:
			LapSpy_house_kit_crown.lap("house_kit_crown:1666")
			if not key.contains("|") and TypedRead.flag(TypedRead.dict(spaces, key), "gem"):
				LapSpy_house_kit_crown.lap("house_kit_crown:1667")
				found.append(key)
	LapSpy_house_kit_crown.lap("house_kit_crown:1668")
	return found


class Hang:
	extends Node3D

	const BUDGET: StringName = &"gem.hang"
	var draft: HouseDraft
	var aged: bool = false

	func start(held: HouseDraft, old: bool) -> void:
		draft = held
		aged = old
		set_process(not _hung())

	func _process(_delta: float) -> void:
		var began: int = Time.get_ticks_usec()
		if _hung():
			set_process(false)
		FrameBudget.charge(BUDGET, Time.get_ticks_usec() - began)

	func _hung() -> bool:
		if not draft.step(Time.get_ticks_usec() + FrameBudget.left_now(BUDGET)):
			return false
		for node: MeshInstance3D in draft.pour.nodes():
			if aged:
				PieceSurfaces.dress(node, {&"house_age": HouseKitCrown.OLD})
			add_child(node)
		return true


static func stand_gem(kept: Dictionary, space_id: String) -> Node3D:
	LapSpy_house_kit_crown.lap("house_kit_crown:1700")
	var src := gem_plan(space_id)
	LapSpy_house_kit_crown.lap("house_kit_crown:1701")
	if src.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1702")
		return null
	LapSpy_house_kit_crown.lap("house_kit_crown:1703")
	var holder := Hang.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1704")
	holder.name = "Fort"
	LapSpy_house_kit_crown.lap("house_kit_crown:1705")
	holder.start(gem_draft(kept, space_id), TypedRead.flag(src, "old"))
	LapSpy_house_kit_crown.lap("house_kit_crown:1706")
	return holder


static func plan_foot_depth(src: Dictionary) -> float:
	LapSpy_house_kit_crown.lap("house_kit_crown:1710")
	var deep := 0.0
	LapSpy_house_kit_crown.lap("house_kit_crown:1711")
	for item: Variant in TypedRead.arr(src, "placements"):
		LapSpy_house_kit_crown.lap("house_kit_crown:1712")
		var row := TypedRead.dict_of(item)
		LapSpy_house_kit_crown.lap("house_kit_crown:1713")
		if TypedRead.text(row, "part") != "plinth":
			LapSpy_house_kit_crown.lap("house_kit_crown:1714")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1715")
		var origin := _as_vec3(row.get("origin"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1716")
		var size := _as_vec3(row.get("size"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1717")
		deep = maxf(deep, size.y * 0.5 - origin.y)
	LapSpy_house_kit_crown.lap("house_kit_crown:1718")
	return deep


static func sink_plan_foot(icon: PortalIcon, depth: float) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1722")
	for child: Node in icon.get_children():
		LapSpy_house_kit_crown.lap("house_kit_crown:1723")
		if child is MeshInstance3D and Placement.is_foot(child) and child.has_meta(PLAN_FOOT_META):
			LapSpy_house_kit_crown.lap("house_kit_crown:1724")
			var node := child as MeshInstance3D
			LapSpy_house_kit_crown.lap("house_kit_crown:1725")
			var built := _as_float(node.get_meta(PLAN_FOOT_META))
			LapSpy_house_kit_crown.lap("house_kit_crown:1726")
			if depth > built:
				LapSpy_house_kit_crown.lap("house_kit_crown:1727")
				node.mesh = _deepened(node.mesh as ArrayMesh, depth / built)
				LapSpy_house_kit_crown.lap("house_kit_crown:1728")
				node.set_meta(PLAN_FOOT_META, depth)


static func _deepened(built: ArrayMesh, factor: float) -> ArrayMesh:
	LapSpy_house_kit_crown.lap("house_kit_crown:1732")
	var made := ArrayMesh.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1733")
	for surface: int in built.get_surface_count():
		LapSpy_house_kit_crown.lap("house_kit_crown:1734")
		var arrays := GpuReadback.arrays(built, surface)
		LapSpy_house_kit_crown.lap("house_kit_crown:1735")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_house_kit_crown.lap("house_kit_crown:1736")
		for i: int in points.size():
			LapSpy_house_kit_crown.lap("house_kit_crown:1737")
			if points[i].y < 0.0:
				LapSpy_house_kit_crown.lap("house_kit_crown:1738")
				points[i].y *= factor
		LapSpy_house_kit_crown.lap("house_kit_crown:1739")
		arrays[Mesh.ARRAY_VERTEX] = points
		LapSpy_house_kit_crown.lap("house_kit_crown:1740")
		var levels := GpuReadback.held_levels(built, surface)
		LapSpy_house_kit_crown.lap("house_kit_crown:1741")
		if levels.is_empty():
			LapSpy_house_kit_crown.lap("house_kit_crown:1742")
			GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			LapSpy_house_kit_crown.lap("house_kit_crown:1744")
			GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
	LapSpy_house_kit_crown.lap("house_kit_crown:1745")
	ModelMeshes.mark(made, KitLoad.paths_of(built))
	LapSpy_house_kit_crown.lap("house_kit_crown:1746")
	return made


static func _place_props(icon: PortalIcon, src: Dictionary) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1750")
	for prop: Variant in TypedRead.arr(src, "props"):
		LapSpy_house_kit_crown.lap("house_kit_crown:1751")
		if not prop is Dictionary:
			LapSpy_house_kit_crown.lap("house_kit_crown:1752")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1753")
		var row: Dictionary = prop
		LapSpy_house_kit_crown.lap("house_kit_crown:1754")
		var at: Array = TypedRead.arr(row, "at")
		LapSpy_house_kit_crown.lap("house_kit_crown:1755")
		var shift := Vector2(_as_float(at[0]), _as_float(at[1])) if at.size() >= 2 else Vector2.ZERO
		LapSpy_house_kit_crown.lap("house_kit_crown:1756")
		icon.place_model(TypedRead.text(row, "model"), TypedRead.num(row, "across"), TypedRead.num(row, "deep"),
			TypedRead.num(row, "tall"), 0.0, false, "Prop", shift, false)


static func _await_parts(holder: Node3D, waits: PackedStringArray) -> void:
	LapSpy_house_kit_crown.lap("house_kit_crown:1761")
	var held := MeshInstance3D.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1762")
	held.mesh = ArrayMesh.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1763")
	ModelMeshes.mark(held.mesh, waits)
	LapSpy_house_kit_crown.lap("house_kit_crown:1764")
	holder.add_child(held)

static func build_portal(icon: PortalIcon, space_id: String) -> bool:
	LapSpy_house_kit_crown.lap("house_kit_crown:1767")
	var src := portal_plan(space_id, "%s:%s" % [icon.outside_room(), TypedRead.text(icon.way_in(), "dir")], icon.kind != PortalIcon.WAYMARK)
	LapSpy_house_kit_crown.lap("house_kit_crown:1768")
	if src.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1769")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1770")
	src = shut_bays(icon.catalogue_of(), src)
	LapSpy_house_kit_crown.lap("house_kit_crown:1771")
	if src.has("way") and icon.catalogue_of() != null:
		LapSpy_house_kit_crown.lap("house_kit_crown:1772")
		var row := WayRecords.side_row(icon.catalogue_of(), icon.outside_room(), TypedRead.text(icon.way_in(), "dir"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1773")
		if not portal_fits(src, row, space_id, icon.catalogue_of()):
			LapSpy_house_kit_crown.lap("house_kit_crown:1774")
			return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1775")
	var body := Pour.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1776")
	var foot := Pour.new()
	LapSpy_house_kit_crown.lap("house_kit_crown:1777")
	var panes := Panes.new(space_id, true)
	LapSpy_house_kit_crown.lap("house_kit_crown:1778")
	append_plan(src, Vector3.ZERO, body, foot, panes, icon)
	LapSpy_house_kit_crown.lap("house_kit_crown:1779")
	if body.kinds.is_empty() and body.waits.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1780")
		return false
	LapSpy_house_kit_crown.lap("house_kit_crown:1781")
	var is_old: bool = src.get("old", false) == true
	LapSpy_house_kit_crown.lap("house_kit_crown:1782")
	for mkey: String in body.kinds:
		LapSpy_house_kit_crown.lap("house_kit_crown:1783")
		var mesh := body.mesh_of(mkey)
		LapSpy_house_kit_crown.lap("house_kit_crown:1784")
		if mesh.get_surface_count() == 0:
			LapSpy_house_kit_crown.lap("house_kit_crown:1785")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1786")
		var node: MeshInstance3D = icon.add_piece(mesh, Transform3D.IDENTITY, body.material_of(mkey), "HouseKit")
		LapSpy_house_kit_crown.lap("house_kit_crown:1787")
		DrawReach.cast(node)
		LapSpy_house_kit_crown.lap("house_kit_crown:1788")
		if is_old:
			LapSpy_house_kit_crown.lap("house_kit_crown:1789")
			PieceSurfaces.dress(node, {&"house_age": OLD})
	LapSpy_house_kit_crown.lap("house_kit_crown:1790")
	var sunk := plan_foot_depth(src)
	LapSpy_house_kit_crown.lap("house_kit_crown:1791")
	for mkey: String in foot.kinds:
		LapSpy_house_kit_crown.lap("house_kit_crown:1792")
		var mesh := foot.mesh_of(mkey)
		LapSpy_house_kit_crown.lap("house_kit_crown:1793")
		if mesh.get_surface_count() == 0:
			LapSpy_house_kit_crown.lap("house_kit_crown:1794")
			continue
		LapSpy_house_kit_crown.lap("house_kit_crown:1795")
		var plinth := MeshInstance3D.new()
		LapSpy_house_kit_crown.lap("house_kit_crown:1796")
		plinth.name = Placement.FOOT
		LapSpy_house_kit_crown.lap("house_kit_crown:1797")
		plinth.mesh = mesh
		LapSpy_house_kit_crown.lap("house_kit_crown:1798")
		plinth.material_override = foot.material_of(mkey)
		LapSpy_house_kit_crown.lap("house_kit_crown:1799")
		plinth.set_meta("opaque_material", foot.material_of(mkey))
		LapSpy_house_kit_crown.lap("house_kit_crown:1800")
		plinth.set_meta("label", Placement.FOOT)
		LapSpy_house_kit_crown.lap("house_kit_crown:1801")
		DrawReach.cast(plinth)
		LapSpy_house_kit_crown.lap("house_kit_crown:1802")
		if is_old:
			LapSpy_house_kit_crown.lap("house_kit_crown:1803")
			PieceSurfaces.dress(plinth, {&"house_age": OLD})
		LapSpy_house_kit_crown.lap("house_kit_crown:1804")
		icon.add_child(plinth)
		LapSpy_house_kit_crown.lap("house_kit_crown:1805")
		if sunk > 0.0:
			LapSpy_house_kit_crown.lap("house_kit_crown:1806")
			plinth.set_meta(PLAN_FOOT_META, sunk)
			LapSpy_house_kit_crown.lap("house_kit_crown:1807")
			icon.set_meta(PLAN_FOOT_META, sunk)
	LapSpy_house_kit_crown.lap("house_kit_crown:1808")
	if not panes.poses.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1809")
		icon.add_child(panes.node())
	LapSpy_house_kit_crown.lap("house_kit_crown:1810")
	icon.glows.append_array(ChimneySmoke.of_plan(icon, src, Transform3D.IDENTITY, icon.hearth(), space_id))
	LapSpy_house_kit_crown.lap("house_kit_crown:1811")
	_place_props(icon, src)
	LapSpy_house_kit_crown.lap("house_kit_crown:1812")
	if src.get("lamp", true) == false or TypedRead.flag(TypedRead.dict(src, "look"), "blind"):
		LapSpy_house_kit_crown.lap("house_kit_crown:1813")
		icon.set_meta(NO_LAMP_META, true)
	LapSpy_house_kit_crown.lap("house_kit_crown:1814")
	if src.has("door_foot"):
		LapSpy_house_kit_crown.lap("house_kit_crown:1815")
		icon.set_meta(DOOR_SIDE_META, TypedRead.text(src, "door_side"))
		LapSpy_house_kit_crown.lap("house_kit_crown:1816")
		icon.set_meta(DOOR_FOOT_META, _as_vec3(src.get("door_foot")))
	LapSpy_house_kit_crown.lap("house_kit_crown:1817")
	if not body.waits.is_empty():
		LapSpy_house_kit_crown.lap("house_kit_crown:1818")
		_await_parts(icon, body.waits)
	LapSpy_house_kit_crown.lap("house_kit_crown:1819")
	return true
