class_name HavensCarving
extends RefCounted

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
const PATINA: Array[Color] = [Color("77958f"), Color("528082"), Color("6b928f")]

var _tool := SurfaceTool.new()
var _plane := Transform3D.IDENTITY
var _lift: float = 1.0

static func honed(mesh: Mesh) -> StandardMaterial3D:
	if ModelMeshes.is_stand_in(mesh) or mesh.get_surface_count() != 1:
		return null
	var original := mesh.surface_get_material(0) as StandardMaterial3D
	if original == null:
		return null
	var finish := original.duplicate() as StandardMaterial3D
	finish.normal_scale *= 0.18
	return finish

static func profile(facts: Dictionary, layout: MapLayout, rooms: PackedStringArray) -> String:
	if layout == null or rooms.is_empty() or facts.has("cut") or TypedRead.flag(facts, "box"):
		return ""
	for id: String in rooms:
		if layout.space_of(id) != &"space:the-grey-havens":
			return ""
	var path := TypedRead.text(facts, "path")
	if FACES.has(path):
		return FACES[path]
	if path in [WOOD + "pale-wood-wall.glb", WOOD + "pale-wood-wall-half.glb"]:
		return path.get_file().get_basename()
	return ""

static func variant(house: String, edge: String, reverse: bool) -> int:
	var key := edge if house.is_empty() else house
	return (key.hash() + int(reverse)) % PATINA.size()

func _rib(start: Vector2, control: Vector2, finish: Vector2, width: float) -> void:
	var previous := PackedVector3Array()
	for step: int in range(13):
		var t := step / 12.0
		var point := start.lerp(control, t).lerp(control.lerp(finish, t), t)
		var tangent := (control - start).lerp(finish - control, t).normalized()
		var half := width * (0.18 + 0.82 * sin(PI * t))
		var across := _plane.basis * Vector3(tangent.y, -tangent.x, 0.0) * half
		var at := _plane * Vector3(point.x, point.y, 0.003)
		var peak := at - _plane.basis.z * (half * 0.65 + 0.004) * _lift
		var section := PackedVector3Array([at - across, peak, at + across])
		if step > 0:
			for i: int in range(2):
				var normal := (section[i] - previous[i]).cross(previous[i + 1] - previous[i]).normalized()
				HouseKitCrown.emit_quad(_tool, previous[i], section[i], section[i + 1], previous[i + 1], normal)
		previous = section

func _leaf(root: Vector2, tip: Vector2, bend: float, width: float) -> void:
	var mid := root.lerp(tip, 0.5)
	var bow := (tip - root).normalized().orthogonal() * bend
	_rib(root, mid - bow, tip, width)
	_rib(root, mid + bow, tip, width)

func _course(x: float, y: float, breadth: float, height: float, reach: float, tone: Color) -> void:
	_tool.set_color(tone)
	var size := Vector3(breadth, height, reach * _lift + 0.035)
	var centre := Vector3(x, y, 0.035 - size.z * 0.5)
	HouseKitCrown._append_box(_tool, size, _plane * Transform3D(Basis.IDENTITY, centre))

func _swell(half: float, pick: int) -> void:
	for hand: float in [-1.0, 1.0]:
		var end := Vector2(hand * half, 0.68)
		_leaf(Vector2(0, 0.68), end, 0.33, 0.028)
		if pick == 1:
			_rib(Vector2(0, 0.68), Vector2(hand * half * 0.45, 0.99), Vector2(hand * half * 0.55, 0.68), 0.022)

func _window(pick: int) -> void:
	for hand: float in [-1.0, 1.0]:
		var root := Vector2(hand * 1.5, 0.47)
		var tip := Vector2(hand * 1.5, 3.48)
		for bow: float in [0.83, 2.17]:
			_rib(root, Vector2(hand * bow, 1.85), tip, 0.039)
		match pick:
			0:
				_rib(root, Vector2(hand * 1.91, 1.68), Vector2(hand * 1.18, 2.28), 0.027)
				_rib(Vector2(hand * 1.83, 1.84), Vector2(hand * 1.13, 2.85), tip, 0.028)
			1:
				_leaf(Vector2(hand * 1.5, 1.28), Vector2(hand * 1.5, 2.94), 0.38, 0.031)
			2:
				_rib(root, Vector2(hand * 0.78, 2.24), Vector2(hand * 1.8, 2.6), 0.035)
				_rib(Vector2(hand * 1.17, 1.96), Vector2(hand * 1.98, 1.72), tip, 0.032)
		_rib(Vector2(hand * 1.17, 1.87), Vector2(hand * 1.09, 3.04), Vector2(0, 3.59), 0.041)
	_swell(1.14, pick)

func well_window() -> Mesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_window(0)
	return GpuReadback.made(_tool)

func _lancet(half: float, pick: int, timber: bool) -> void:
	var root := Vector2(0, 0.95)
	var crown := Vector2(0, 3.51)
	var span := half * 0.78
	for hand: float in [-1.0, 1.0]:
		var shoulder := Vector2(hand * span, 2.25)
		_rib(Vector2(hand * span, 0.94), Vector2(hand * span, 2.98), crown, 0.053)
		_rib(root, Vector2(hand * span, 1.42), shoulder, 0.037)
		if timber or pick == 2:
			_rib(Vector2(hand * span, 0.95), Vector2(hand * span, 1.75), Vector2(0, 2.41), 0.04)
		if pick == 1:
			_leaf(Vector2(0, 1.85), Vector2(hand * span * 0.6, 2.45), 0.18, 0.029)
	if timber:
		_tool.set_color(SILVER)
		_leaf(Vector2(0, 1.41), Vector2(0, 3.16), 0.76, 0.049)
		_leaf(Vector2(0, 1.94), Vector2(0, 2.93), 0.34, 0.032)
	elif pick != 1:
		_leaf(Vector2(0, 1.38), Vector2(0, 3.13), span * 0.74, 0.038)
	else:
		_leaf(Vector2(0, 1.85), Vector2(0, 3.12), 0.29, 0.034)

func _panel(part: String, pick: int) -> void:
	var timber := part.begins_with("pale-wood")
	var half := 0.98 if part.ends_with("-half") else 1.96
	var stone := SILVER if timber else LIMESTONE
	_course(0, 0.455, half * 2.0, 0.06, 0.023, stone)
	_course(0, 0.405, half * 2.0, 0.04, 0.016, TIDE)
	_course(0, 0.917, half * 2.0, 0.056, 0.029, stone)
	var brow := 3.84 if part == "bay-lantern" else 3.70
	_course(0, brow, half * 2.0, 0.07, 0.028, stone)
	for hand: float in [-1.0, 1.0]:
		var x := hand * (half - 0.05)
		_course(x, (brow + 0.91) * 0.5, 0.071, brow - 0.98, 0.02, stone)
		_course(x, 0.685, 0.092, 0.4, 0.018, stone)
	if timber:
		_course(0, 0.2, half * 2.0, 0.37, 0.027, TIDE)
	_tool.set_color(PATINA[pick])
	match part:
		"bay-window":
			_window(pick)
		"bay-lantern", "bay-guard-slit":
			_swell(1.6, pick)
		_:
			_swell(half * 0.83, pick)
			_lancet(half, pick, timber)

func _entry(pick: int) -> void:
	for hand: float in [-1.0, 1.0]:
		var x := hand * 1.68
		_course(x, 0.46, 0.88, 0.077, 0.028, LIMESTONE)
		_course(x, 3.62, 0.88, 0.077, 0.028, LIMESTONE)
		_tool.set_color(PATINA[pick])
		_leaf(Vector2(x, 0.49), Vector2(x, 3.59), 0.64, 0.046)
		_leaf(Vector2(x, 1.32), Vector2(x, 2.93), 0.35, 0.032)
		_rib(Vector2(x, 1.32), Vector2(hand * 2.05, 2.65), Vector2(hand * 1.25, 3.62), 0.039)

func carving(part: String, pick: int, flat: float) -> Mesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lift = 1.0 if flat < 1.0 else 1.75
	match part:
		"gate":
			for side: int in range(2):
				_plane = Transform3D(Basis(Vector3.UP, PI * side), Vector3(0, 0, -0.57933 if side == 0 else 0.57933))
				_entry(pick)
		"corner":
			for side: int in range(4):
				var turn := Basis(Vector3.UP, PI * 0.5 * side)
				_plane = Transform3D(turn, Vector3(-0.5, 0, -0.5) + turn * Vector3.FORWARD * 0.47)
				_tool.set_color(PATINA[pick])
				_leaf(Vector2(0, 1.13), Vector2(0, 2.97), 0.31, 0.035)
		_:
			var face := 0.55
			if part.begins_with("pale-wood"):
				face = 0.573
			elif part in ["bay-lantern", "bay-guard-slit"]:
				face = 0.6
			_plane.origin.z = -face * flat
			_panel(part, pick)
	return GpuReadback.made(_tool)
