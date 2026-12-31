class_name HavensCarving
extends RefCounted
const LapSpy_havens_carving = preload("res://tools/lap_spy.gd")

const STONE: String = "res://assets/house_parts/grey_havens/"
const HARBOUR: String = "res://assets/house_parts/havens_harbour/"
const WOOD: String = "res://assets/house_parts/town_finish/"
const FACES: Dictionary[String, String] = {
	STONE + "bay-window.glb": "bay-window",
	STONE + "bay-plain.glb": "bay-plain",
	STONE + "bay-half.glb": "bay-half",
	STONE + "gate.glb": "gate",
	STONE + "corner.glb": "corner",
	HARBOUR + "bay-lantern.glb": "bay-lantern",
	HARBOUR + "bay-guard-slit.glb": "bay-guard-slit",
}
const SILVER: Color = Color("e2ebec")
const LIMESTONE: Color = Color("f7f2e3")
const TIDE: Color = Color("a6b0ab")
const PATINA: Array[Color] = [Color("c7d7d1"), Color("d2dbd7"), Color("bdcfcb")]

var _tool := SurfaceTool.new()
var _plane := Transform3D.IDENTITY
var _lift: float = 1.0
var _weight: float = 1.0

static func honed(mesh: Mesh) -> StandardMaterial3D:
	LapSpy_havens_carving.lap("havens_carving:27")
	if ModelMeshes.is_stand_in(mesh) or mesh.get_surface_count() != 1:
		LapSpy_havens_carving.lap("havens_carving:28")
		return null
	LapSpy_havens_carving.lap("havens_carving:29")
	var original := mesh.surface_get_material(0) as StandardMaterial3D
	LapSpy_havens_carving.lap("havens_carving:30")
	if original == null:
		LapSpy_havens_carving.lap("havens_carving:31")
		return null
	LapSpy_havens_carving.lap("havens_carving:32")
	var finish := original.duplicate() as StandardMaterial3D
	LapSpy_havens_carving.lap("havens_carving:33")
	finish.normal_scale *= 0.18
	LapSpy_havens_carving.lap("havens_carving:34")
	return finish

static func profile(facts: Dictionary, layout: MapLayout, rooms: PackedStringArray) -> String:
	LapSpy_havens_carving.lap("havens_carving:37")
	if layout == null or rooms.is_empty() or facts.has("cut") or TypedRead.flag(facts, "box"):
		LapSpy_havens_carving.lap("havens_carving:38")
		return ""
	LapSpy_havens_carving.lap("havens_carving:39")
	for id: String in rooms:
		LapSpy_havens_carving.lap("havens_carving:40")
		if layout.space_of(id) != &"space:the-grey-havens":
			LapSpy_havens_carving.lap("havens_carving:41")
			return ""
	LapSpy_havens_carving.lap("havens_carving:42")
	var path := TypedRead.text(facts, "path")
	LapSpy_havens_carving.lap("havens_carving:43")
	if FACES.has(path):
		LapSpy_havens_carving.lap("havens_carving:44")
		return FACES[path]
	LapSpy_havens_carving.lap("havens_carving:45")
	if path in [WOOD + "pale-wood-wall.glb", WOOD + "pale-wood-wall-half.glb"]:
		LapSpy_havens_carving.lap("havens_carving:46")
		return path.get_file().get_basename()
	LapSpy_havens_carving.lap("havens_carving:47")
	return ""

static func variant(house: String, edge: String, reverse: bool) -> int:
	LapSpy_havens_carving.lap("havens_carving:50")
	var key := edge if house.is_empty() else house
	LapSpy_havens_carving.lap("havens_carving:51")
	return (key.hash() + int(reverse)) % PATINA.size()

func _rib(start: Vector2, control: Vector2, finish: Vector2, width: float) -> void:
	LapSpy_havens_carving.lap("havens_carving:54")
	var previous := PackedVector3Array()
	LapSpy_havens_carving.lap("havens_carving:55")
	for step: int in range(13):
		LapSpy_havens_carving.lap("havens_carving:56")
		var t := step / 12.0
		LapSpy_havens_carving.lap("havens_carving:57")
		var point := start.lerp(control, t).lerp(control.lerp(finish, t), t)
		LapSpy_havens_carving.lap("havens_carving:58")
		var tangent := (control - start).lerp(finish - control, t).normalized()
		LapSpy_havens_carving.lap("havens_carving:59")
		var half := width * _weight * (0.18 + 0.82 * sin(PI * t))
		LapSpy_havens_carving.lap("havens_carving:60")
		var across := _plane.basis * Vector3(tangent.y, -tangent.x, 0.0) * half
		LapSpy_havens_carving.lap("havens_carving:61")
		var at := _plane * Vector3(point.x, point.y, 0.003)
		LapSpy_havens_carving.lap("havens_carving:62")
		var peak := at - _plane.basis.z * (half * 0.65 + 0.004) * _lift
		LapSpy_havens_carving.lap("havens_carving:63")
		var section := PackedVector3Array([at - across, peak, at + across])
		LapSpy_havens_carving.lap("havens_carving:64")
		if step > 0:
			LapSpy_havens_carving.lap("havens_carving:65")
			for i: int in range(2):
				LapSpy_havens_carving.lap("havens_carving:66")
				var normal := (section[i] - previous[i]).cross(previous[i + 1] - previous[i]).normalized()
				LapSpy_havens_carving.lap("havens_carving:67")
				HouseKitCrown.emit_quad(_tool, previous[i], section[i], section[i + 1], previous[i + 1], normal)
		LapSpy_havens_carving.lap("havens_carving:68")
		previous = section

func _leaf(root: Vector2, tip: Vector2, bend: float, width: float) -> void:
	LapSpy_havens_carving.lap("havens_carving:71")
	var mid := root.lerp(tip, 0.5)
	LapSpy_havens_carving.lap("havens_carving:72")
	var bow := (tip - root).normalized().orthogonal() * bend
	LapSpy_havens_carving.lap("havens_carving:73")
	_rib(root, mid - bow, tip, width)
	LapSpy_havens_carving.lap("havens_carving:74")
	_rib(root, mid + bow, tip, width)

func _course(x: float, y: float, breadth: float, height: float, reach: float, tone: Color) -> void:
	LapSpy_havens_carving.lap("havens_carving:77")
	_tool.set_color(tone)
	LapSpy_havens_carving.lap("havens_carving:78")
	var size := Vector3(breadth, height, reach * _lift + 0.035)
	LapSpy_havens_carving.lap("havens_carving:79")
	var centre := Vector3(x, y, 0.035 - size.z * 0.5)
	LapSpy_havens_carving.lap("havens_carving:80")
	HouseKitCrown.append_box(_tool, size, _plane * Transform3D(Basis.IDENTITY, centre))

func _swell(half: float, pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:83")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:84")
		var end := Vector2(hand * half, 0.68)
		LapSpy_havens_carving.lap("havens_carving:85")
		match pick:
			0:
				LapSpy_havens_carving.lap("havens_carving:87")
				_leaf(Vector2(0, 0.68), end, 0.33, 0.028)
			1:
				LapSpy_havens_carving.lap("havens_carving:89")
				_rib(Vector2(0, 0.68), Vector2(hand * half * 0.48, 0.68 + hand * 0.24), end, 0.031)
			2:
				LapSpy_havens_carving.lap("havens_carving:91")
				_leaf(Vector2(0, 0.68), Vector2(hand * 0.41, 0.68), 0.16, 0.022)

func _window(pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:94")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:95")
		var root := Vector2(hand * 1.5, 0.47)
		LapSpy_havens_carving.lap("havens_carving:96")
		var tip := Vector2(hand * 1.5, 3.48)
		LapSpy_havens_carving.lap("havens_carving:97")
		match pick:
			0:
				LapSpy_havens_carving.lap("havens_carving:99")
				for bow: float in [0.83, 2.17]:
					LapSpy_havens_carving.lap("havens_carving:100")
					_rib(root, Vector2(hand * bow, 1.85), tip, 0.039)
				LapSpy_havens_carving.lap("havens_carving:101")
				_rib(root, Vector2(hand * 1.91, 1.68), Vector2(hand * 1.18, 2.28), 0.027)
				LapSpy_havens_carving.lap("havens_carving:102")
				_rib(Vector2(hand * 1.83, 1.84), Vector2(hand * 1.13, 2.85), tip, 0.028)
			1:
				LapSpy_havens_carving.lap("havens_carving:104")
				_leaf(Vector2(hand * 1.5, 1.0), Vector2(hand * 1.5, 2.10), 0.32, 0.031)
				LapSpy_havens_carving.lap("havens_carving:105")
				continue
			2:
				LapSpy_havens_carving.lap("havens_carving:107")
				_leaf(Vector2(hand * 1.17, 1.87), Vector2(hand * 1.66, 2.76), 0.28, 0.026)
		LapSpy_havens_carving.lap("havens_carving:108")
		_rib(Vector2(hand * 1.17, 1.87), Vector2(hand * 1.09, 3.04), Vector2(0, 3.59), 0.041)
	LapSpy_havens_carving.lap("havens_carving:109")
	_swell(1.14, pick)

func well_window() -> Mesh:
	LapSpy_havens_carving.lap("havens_carving:112")
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_havens_carving.lap("havens_carving:113")
	_window(0)
	LapSpy_havens_carving.lap("havens_carving:114")
	return GpuReadback.made(_tool)

func _sprig(y: float, span: float) -> void:
	LapSpy_havens_carving.lap("havens_carving:117")
	var root := Vector2(0, y)
	LapSpy_havens_carving.lap("havens_carving:118")
	_leaf(root, Vector2(0, y + 0.69), 0.17, 0.028)
	LapSpy_havens_carving.lap("havens_carving:119")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:120")
		_leaf(root, Vector2(hand * span, y + 0.34), 0.12, 0.024)

func _plain(half: float, pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:123")
	match pick:
		0:
			LapSpy_havens_carving.lap("havens_carving:125")
			_sprig(2.69, 0.33)
			LapSpy_havens_carving.lap("havens_carving:126")
			_swell(half * 0.71, 1)
		1:
			LapSpy_havens_carving.lap("havens_carving:128")
			_swell(0.52, 0)
		2:
			LapSpy_havens_carving.lap("havens_carving:130")
			for hand: float in [-1.0, 1.0]:
				LapSpy_havens_carving.lap("havens_carving:131")
				_rib(Vector2(0, 3.57), Vector2(hand * half * 0.56, 3.44), Vector2(hand * half * 0.72, 2.71), 0.037)
			LapSpy_havens_carving.lap("havens_carving:132")
			_swell(half, 2)

func _timber(half: float, pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:135")
	var span := half * 0.78
	LapSpy_havens_carving.lap("havens_carving:136")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:137")
		_rib(Vector2(hand * span, 0.94), Vector2(hand * span, 2.98), Vector2(0, 3.51), 0.046)
		LapSpy_havens_carving.lap("havens_carving:138")
		if pick == 0:
			LapSpy_havens_carving.lap("havens_carving:139")
			_rib(Vector2(0, 0.95), Vector2(hand * span, 1.42), Vector2(hand * span, 2.25), 0.033)
		elif pick == 2:
			LapSpy_havens_carving.lap("havens_carving:141")
			_rib(Vector2(hand * span, 0.95), Vector2(hand * span, 1.75), Vector2(0, 2.41), 0.035)
	LapSpy_havens_carving.lap("havens_carving:142")
	_tool.set_color(SILVER)
	LapSpy_havens_carving.lap("havens_carving:143")
	if pick == 0:
		LapSpy_havens_carving.lap("havens_carving:144")
		_leaf(Vector2(0, 1.41), Vector2(0, 3.16), 0.63, 0.041)
		LapSpy_havens_carving.lap("havens_carving:145")
		_leaf(Vector2(0, 1.94), Vector2(0, 2.93), 0.30, 0.026)
	else:
		LapSpy_havens_carving.lap("havens_carving:147")
		_sprig(2.18 if pick == 2 else 1.54, 0.29)

func _panel(part: String, pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:150")
	var timber := part.begins_with("pale-wood")
	LapSpy_havens_carving.lap("havens_carving:151")
	var half := 0.98 if part.ends_with("-half") else 1.96
	LapSpy_havens_carving.lap("havens_carving:152")
	var stone := SILVER if timber else LIMESTONE
	LapSpy_havens_carving.lap("havens_carving:153")
	_course(0, 0.455, half * 2.0, 0.06, 0.023, stone)
	LapSpy_havens_carving.lap("havens_carving:154")
	_course(0, 0.405, half * 2.0, 0.04, 0.016, TIDE)
	LapSpy_havens_carving.lap("havens_carving:155")
	_course(0, 0.917, half * 2.0, 0.056, 0.029, stone)
	LapSpy_havens_carving.lap("havens_carving:156")
	var brow := 3.84 if part == "bay-lantern" else 3.70
	LapSpy_havens_carving.lap("havens_carving:157")
	_course(0, brow, half * 2.0, 0.07, 0.028, stone)
	LapSpy_havens_carving.lap("havens_carving:158")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:159")
		var x := hand * (half - 0.05)
		LapSpy_havens_carving.lap("havens_carving:160")
		if part not in ["bay-plain", "bay-half"]:
			LapSpy_havens_carving.lap("havens_carving:161")
			_course(x, (brow + 0.91) * 0.5, 0.071, brow - 0.98, 0.02, stone)
		LapSpy_havens_carving.lap("havens_carving:162")
		_course(x, 0.685, 0.092, 0.4, 0.018, stone)
	LapSpy_havens_carving.lap("havens_carving:163")
	if timber:
		LapSpy_havens_carving.lap("havens_carving:164")
		_course(0, 0.2, half * 2.0, 0.37, 0.027, TIDE)
	LapSpy_havens_carving.lap("havens_carving:165")
	_tool.set_color(Color("92aba6") if timber else PATINA[pick])
	LapSpy_havens_carving.lap("havens_carving:166")
	match part:
		"bay-window":
			LapSpy_havens_carving.lap("havens_carving:168")
			_window(pick)
		"bay-lantern", "bay-guard-slit":
			LapSpy_havens_carving.lap("havens_carving:170")
			_swell(1.6, pick)
		"bay-plain", "bay-half":
			LapSpy_havens_carving.lap("havens_carving:172")
			_plain(half, pick)
		_:
			LapSpy_havens_carving.lap("havens_carving:174")
			_swell(half * 0.83, pick)
			LapSpy_havens_carving.lap("havens_carving:175")
			_timber(half, pick)

func _entry(pick: int) -> void:
	LapSpy_havens_carving.lap("havens_carving:178")
	for hand: float in [-1.0, 1.0]:
		LapSpy_havens_carving.lap("havens_carving:179")
		var x := hand * 1.68
		LapSpy_havens_carving.lap("havens_carving:180")
		_course(x, 0.46, 0.88, 0.077, 0.028, LIMESTONE)
		LapSpy_havens_carving.lap("havens_carving:181")
		_course(x, 3.62, 0.88, 0.077, 0.028, LIMESTONE)
		LapSpy_havens_carving.lap("havens_carving:182")
		_tool.set_color(PATINA[pick])
		LapSpy_havens_carving.lap("havens_carving:183")
		_leaf(Vector2(x, 0.49), Vector2(x, 3.59), 0.64, 0.046)
		LapSpy_havens_carving.lap("havens_carving:184")
		_leaf(Vector2(x, 1.32), Vector2(x, 2.93), 0.35, 0.032)
		LapSpy_havens_carving.lap("havens_carving:185")
		_rib(Vector2(x, 1.32), Vector2(hand * 2.05, 2.65), Vector2(hand * 1.25, 3.62), 0.039)

func carving(part: String, pick: int, flat: float) -> Mesh:
	LapSpy_havens_carving.lap("havens_carving:188")
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_havens_carving.lap("havens_carving:189")
	_weight = 0.87 if part.begins_with("pale-wood") or part == "gate" else 0.72
	LapSpy_havens_carving.lap("havens_carving:190")
	_lift = 1.0 if flat < 1.0 else 1.75
	LapSpy_havens_carving.lap("havens_carving:191")
	match part:
		"gate":
			LapSpy_havens_carving.lap("havens_carving:193")
			for side: int in range(2):
				LapSpy_havens_carving.lap("havens_carving:194")
				_plane = Transform3D(Basis(Vector3.UP, PI * side), Vector3(0, 0, -0.57933 if side == 0 else 0.57933))
				LapSpy_havens_carving.lap("havens_carving:195")
				_entry(pick)
		"corner":
			LapSpy_havens_carving.lap("havens_carving:197")
			for side: int in range(4):
				LapSpy_havens_carving.lap("havens_carving:198")
				var turn := Basis(Vector3.UP, PI * 0.5 * side)
				LapSpy_havens_carving.lap("havens_carving:199")
				_plane = Transform3D(turn, Vector3(-0.5, 0, -0.5) + turn * Vector3.FORWARD * 0.47)
				LapSpy_havens_carving.lap("havens_carving:200")
				_tool.set_color(PATINA[pick])
				LapSpy_havens_carving.lap("havens_carving:201")
				_leaf(Vector2(0, 1.13), Vector2(0, 2.97), 0.31, 0.035)
		_:
			LapSpy_havens_carving.lap("havens_carving:203")
			var face := 0.55
			LapSpy_havens_carving.lap("havens_carving:204")
			if part.begins_with("pale-wood"):
				LapSpy_havens_carving.lap("havens_carving:205")
				face = 0.573
			elif part in ["bay-lantern", "bay-guard-slit"]:
				LapSpy_havens_carving.lap("havens_carving:207")
				face = 0.6
			LapSpy_havens_carving.lap("havens_carving:208")
			_plane.origin.z = -face * flat
			LapSpy_havens_carving.lap("havens_carving:209")
			_panel(part, pick)
	LapSpy_havens_carving.lap("havens_carving:210")
	return GpuReadback.made(_tool)
