class_name TrackMarks
extends Node3D

const FLOOR_LIFT: float = 0.055
const CHECK_SECONDS: float = 0.5
const PLAIN_COLOUR := Color(0.95, 0.72, 0.24)
const BLOODY_COLOUR := Color(0.86, 0.19, 0.19)
const RIM_COLOUR := Color(0.08, 0.08, 0.09)
const VERTICALS: PackedStringArray = ["up", "down"]
const FALLBACK_DIRS: Dictionary = {
	"north": Vector3(0.0, 0.0, -1.0),
	"east": Vector3(1.0, 0.0, 0.0),
	"south": Vector3(0.0, 0.0, 1.0),
	"west": Vector3(-1.0, 0.0, 0.0),
}

var _source: TrackState = null
var _room_now: Callable
var _view_now: Callable
var _center_now: Callable
var _doorway_now: Callable
var _shown: String = ""
var _wait: float = 0.0

func _init() -> void:
	name = "TrackMarks"

func bind(source: TrackState, room_now: Callable, view_now: Callable, center_now: Callable, doorway_now: Callable) -> void:
	if _source != null and _source.changed.is_connected(refresh):
		_source.changed.disconnect(refresh)
	_source = source
	_room_now = room_now
	_view_now = view_now
	_center_now = center_now
	_doorway_now = doorway_now
	_shown = ""
	if _source != null:
		_source.changed.connect(refresh)
	refresh()

func _process(delta: float) -> void:
	FrameBudget.begin(&"world.track_marks")
	process_frame_work(delta)
	FrameBudget.end(&"world.track_marks")

func process_frame_work(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_SECONDS
	refresh()

func refresh() -> void:
	if _source == null:
		_clear_nodes()
		_shown = ""
		return
	var snap: Dictionary = _source.ground_snapshot()
	var room_id: String = str(_room_now.call()) if _room_now.is_valid() else ""
	var view: Node = _view_now.call(room_id) if _view_now.is_valid() and not room_id.is_empty() else null
	var key: String = "%s|%d|%s" % [room_id, 1 if view != null else 0, str(snap)]
	if key == _shown:
		return
	_shown = key
	_clear_nodes()
	if room_id.is_empty() or str(snap.get("current_room", "")) != room_id:
		return
	var center: Vector3 = _center_now.call(room_id) if _center_now.is_valid() else Vector3.ZERO
	var tracking: bool = bool(snap.get("tracking", false))
	var active_dir: String = str(snap.get("direction", "")).strip_edges().to_lower()
	if tracking and not active_dir.is_empty():
		var strength: float = clampf(float(snap.get("strength", 0.55)), 0.2, 1.0)
		var bloody: bool = bool(snap.get("bloody", false))
		_spawn_active_trail(active_dir, strength, bloody, center, view)
	var grouped: Dictionary = {}
	var has_out: Dictionary = {}
	var has_in: Dictionary = {}
	for raw: Variant in TypedRead.arr(snap, "room_tracks"):
		if not raw is Dictionary:
			continue
		var entry: Dictionary = raw
		var dir: String = TypedRead.text(entry, "dir").strip_edges().to_lower()
		if dir.is_empty():
			continue
		var is_from: bool = TypedRead.flag(entry, "from")
		var group_key: String = "%s|%d" % [dir, 1 if is_from else 0]
		var strength: float = clampf(TypedRead.num(entry, "strength", 0.55), 0.2, 1.0)
		var bloody: bool = TypedRead.flag(entry, "bloody")
		if not grouped.has(group_key):
			grouped[group_key] = {"dir": dir, "from": is_from, "strength": strength, "bloody": bloody}
		else:
			var prev: Dictionary = grouped[group_key]
			prev["strength"] = maxf(float(prev["strength"]), strength)
			prev["bloody"] = bool(prev["bloody"]) or bloody
		if is_from:
			has_in[dir] = true
		else:
			has_out[dir] = true
	for group_key: Variant in grouped:
		var item: Dictionary = grouped[group_key]
		var dir: String = str(item["dir"])
		var is_from: bool = bool(item["from"])
		if tracking and dir == active_dir and not is_from:
			continue
		var both: bool = has_in.has(dir) and has_out.has(dir)
		_spawn_room_group(dir, is_from, float(item["strength"]), bool(item["bloody"]), both, center, view)

func _spawn_active_trail(dir: String, strength: float, bloody: bool, center: Vector3, view: Node) -> void:
	var exit_pos: Vector3 = _way_pos(dir, center)
	var alpha: float = clampf(0.42 + 0.58 * strength, 0.42, 1.0)
	if dir in VERTICALS:
		_spawn_vertical(dir, false, bloody, alpha, 1.05 + 0.25 * strength, exit_pos + Vector3.UP * 0.9, "trail")
		return
	var fwd: Vector3 = _flat_forward(dir, center, exit_pos)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var scale_val: float = 0.78 + 0.34 * strength
	for i: int in range(5):
		var t: float = 0.18 + float(i) * 0.16
		var stagger: float = 0.22 if i % 2 == 0 else -0.22
		var world_pos: Vector3 = center.lerp(exit_pos, t) + side * stagger
		var yaw_off: float = 0.08 if i % 2 == 0 else -0.08
		_spawn_print(false, bloody, alpha, scale_val, _floor_point(world_pos, view, center), fwd, yaw_off, dir, "trail")
	var tip_pos: Vector3 = center.lerp(exit_pos, 0.90)
	_spawn_chevron(bloody, alpha, scale_val, _floor_point(tip_pos, view, center), fwd, dir)

func _spawn_room_group(dir: String, is_from: bool, strength: float, bloody: bool, both: bool, center: Vector3, view: Node) -> void:
	var exit_pos: Vector3 = _way_pos(dir, center)
	var alpha: float = clampf(0.40 + 0.60 * strength, 0.40, 1.0)
	var kind: String = "coming" if is_from else "leading"
	if dir in VERTICALS:
		var lat := Vector3((-0.45 if is_from else 0.45) if both else 0.0, 0.9, 0.0)
		_spawn_vertical(dir, is_from, bloody, alpha, 0.85 + 0.25 * strength, exit_pos + lat, kind)
		return
	var fwd: Vector3 = _flat_forward(dir, center, exit_pos)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var lat: Vector3 = side * (-0.38 if is_from else 0.38) if both else Vector3.ZERO
	var scale_val: float = 0.66 + 0.28 * strength
	if is_from:
		var inward: Vector3 = -fwd
		var ts: PackedFloat32Array = [0.80, 0.62]
		for i: int in range(ts.size()):
			var stagger: float = 0.16 if i % 2 == 0 else -0.16
			var world_pos: Vector3 = center.lerp(exit_pos, ts[i]) + lat + side * stagger
			var yaw_off: float = 0.07 if i % 2 == 0 else -0.07
			_spawn_print(true, bloody, alpha, scale_val, _floor_point(world_pos, view, center), inward, yaw_off, dir, kind)
	else:
		var ts: PackedFloat32Array = [0.52, 0.68, 0.84]
		for i: int in range(ts.size()):
			var stagger: float = 0.16 if i % 2 == 0 else -0.16
			var world_pos: Vector3 = center.lerp(exit_pos, ts[i]) + lat + side * stagger
			var yaw_off: float = 0.07 if i % 2 == 0 else -0.07
			_spawn_print(false, bloody, alpha, scale_val, _floor_point(world_pos, view, center), fwd, yaw_off, dir, kind)

func _spawn_print(hollow: bool, bloody: bool, alpha: float, scale_val: float, at: Vector3, fwd: Vector3, yaw_off: float, dir: String, kind: String) -> void:
	var node := MeshInstance3D.new()
	var key: String = "track_print|%d|%d" % [1 if hollow else 0, 1 if bloody else 0]
	node.mesh = MaterialLibrary.shapes().built(key, func() -> Mesh: return _make_print_mesh(hollow, bloody))
	node.material_override = _mark_material(alpha, false)
	DrawReach.none(node)
	node.position = at
	node.scale = Vector3.ONE * scale_val
	node.rotation.y = Vector3.FORWARD.signed_angle_to(Vector3(fwd.x, 0.0, fwd.z), Vector3.UP) + yaw_off
	node.set_meta("track_kind", kind)
	node.set_meta("track_dir", dir)
	node.set_meta("track_bloody", bloody)
	node.set_meta("track_hollow", hollow)
	add_child(node)

func _spawn_chevron(bloody: bool, alpha: float, scale_val: float, at: Vector3, fwd: Vector3, dir: String) -> void:
	var node := MeshInstance3D.new()
	var key: String = "track_chevron|%d" % [1 if bloody else 0]
	node.mesh = MaterialLibrary.shapes().built(key, func() -> Mesh: return _make_chevron_mesh(bloody))
	node.material_override = _mark_material(alpha, false)
	DrawReach.none(node)
	node.position = at
	node.scale = Vector3.ONE * scale_val
	node.rotation.y = Vector3.FORWARD.signed_angle_to(Vector3(fwd.x, 0.0, fwd.z), Vector3.UP)
	node.set_meta("track_kind", "chevron")
	node.set_meta("track_dir", dir)
	node.set_meta("track_bloody", bloody)
	node.set_meta("track_hollow", false)
	add_child(node)

func _spawn_vertical(dir: String, hollow: bool, bloody: bool, alpha: float, scale_val: float, at: Vector3, kind: String) -> void:
	var node := MeshInstance3D.new()
	var up: bool = dir == "up"
	var key: String = "track_vert|%d|%d|%d" % [1 if up else 0, 1 if hollow else 0, 1 if bloody else 0]
	node.mesh = MaterialLibrary.shapes().built(key, func() -> Mesh: return _make_vertical_mesh(up, hollow, bloody))
	node.material_override = _mark_material(alpha, true)
	DrawReach.none(node)
	node.position = at
	node.scale = Vector3.ONE * scale_val
	node.set_meta("track_kind", kind)
	node.set_meta("track_dir", dir)
	node.set_meta("track_bloody", bloody)
	node.set_meta("track_hollow", hollow)
	node.set_meta("track_vertical", true)
	add_child(node)

func _way_pos(dir: String, center: Vector3) -> Vector3:
	if _doorway_now.is_valid():
		var pt: Vector3 = _doorway_now.call(dir)
		if pt.distance_squared_to(center) > 0.01 or dir in VERTICALS:
			return pt
	var offset: Vector3 = FALLBACK_DIRS.get(dir, Vector3.ZERO)
	return center + offset * 4.0

func _flat_forward(dir: String, center: Vector3, exit_pos: Vector3) -> Vector3:
	var delta := Vector3(exit_pos.x - center.x, 0.0, exit_pos.z - center.z)
	if delta.length_squared() > 0.001:
		return delta.normalized()
	return FALLBACK_DIRS.get(dir, Vector3.FORWARD)

func _floor_point(world_pos: Vector3, view: Node, center: Vector3) -> Vector3:
	if view is Node3D:
		var room_node: Node3D = view
		if room_node.is_inside_tree():
			var local_pos: Vector3 = room_node.global_transform.affine_inverse() * world_pos
			var ground_y: float = DrawnGround.in_room(room_node, local_pos)
			var on_floor: Vector3 = room_node.global_transform * Vector3(local_pos.x, ground_y, local_pos.z)
			return Vector3(on_floor.x, on_floor.y + FLOOR_LIFT, on_floor.z)
		var local_rel: Vector3 = world_pos - center
		return Vector3(world_pos.x, center.y + DrawnGround.in_room(room_node, local_rel) + FLOOR_LIFT, world_pos.z)
	return Vector3(world_pos.x, world_pos.y + FLOOR_LIFT, world_pos.z)

func _clear_nodes() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

static func _mark_material(alpha: float, billboard: bool) -> Material:
	var flags: int = MaterialLibrary.UNSHADED | MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF
	if billboard:
		flags |= MaterialLibrary.BILLBOARD_Y
	if alpha < 0.99:
		flags |= MaterialLibrary.ALPHA
	return MaterialLibrary.standard(Color(1.0, 1.0, 1.0, alpha), 1.0, flags)

# The flat and the standing mark, solid and faded: every kind of material the marks draw, for the shader warm-up.
static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for alpha: float in [1.0, 0.5]:
		for billboard: bool in [false, true]:
			var piece := MeshInstance3D.new()
			piece.mesh = _make_vertical_mesh(true, false, false) if billboard else _make_print_mesh(false, false)
			piece.material_override = _mark_material(alpha, billboard)
			drawn.append({"piece": piece})
	return drawn

static func _make_print_mesh(hollow: bool, bloody: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Color = BLOODY_COLOUR if bloody else PLAIN_COLOUR
	for layer: int in range(2):
		var grow: float = 0.04 if layer == 0 else 0.0
		var colour: Color = RIM_COLOUR if layer == 0 else base
		var lift: float = 0.008 * float(layer)
		if hollow:
			_add_oval_ring(surface, colour, Vector2(0.0, 0.16), 0.16 + grow, 0.25 + grow, 0.055 + grow * 0.5, lift)
			_add_oval_ring(surface, colour, Vector2(0.0, -0.26), 0.11 + grow, 0.13 + grow, 0.05 + grow * 0.5, lift)
		else:
			_add_oval_fill(surface, colour, Vector2(0.0, 0.16), 0.16 + grow, 0.25 + grow, lift)
			_add_oval_fill(surface, colour, Vector2(0.0, -0.26), 0.11 + grow, 0.13 + grow, lift)
	return GpuReadback.made(surface)

static func _make_chevron_mesh(bloody: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Color = BLOODY_COLOUR if bloody else PLAIN_COLOUR
	for layer: int in range(2):
		var grow: float = 0.045 if layer == 0 else 0.0
		var colour: Color = RIM_COLOUR if layer == 0 else base
		var lift: float = 0.008 * float(layer)
		_add_strip_flat(surface, colour, Vector2(-0.36, -0.18), Vector2(0.0, 0.24), 0.12 + 2.0 * grow, lift)
		_add_strip_flat(surface, colour, Vector2(0.36, -0.18), Vector2(0.0, 0.24), 0.12 + 2.0 * grow, lift)
	return GpuReadback.made(surface)

static func _make_vertical_mesh(up: bool, hollow: bool, bloody: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Color = BLOODY_COLOUR if bloody else PLAIN_COLOUR
	var sign_y: float = 1.0 if up else -1.0
	for layer: int in range(2):
		var grow: float = 0.04 if layer == 0 else 0.0
		var colour: Color = RIM_COLOUR if layer == 0 else base
		var lift: float = 0.008 * float(layer)
		var tip := Vector2(0.0, 0.56 * sign_y)
		var left := Vector2(-0.34, 0.04 * sign_y)
		var right := Vector2(0.34, 0.04 * sign_y)
		if hollow:
			_add_strip_upright(surface, colour, tip, left, 0.09 + 2.0 * grow, lift)
			_add_strip_upright(surface, colour, left, right, 0.09 + 2.0 * grow, lift)
			_add_strip_upright(surface, colour, right, tip, 0.09 + 2.0 * grow, lift)
		else:
			_add_tri_upright(surface, colour, Vector2(0.0, (0.56 + grow * 1.4) * sign_y),
				Vector2(-0.34 - grow * 1.3, (0.04 - grow) * sign_y),
				Vector2(0.34 + grow * 1.3, (0.04 - grow) * sign_y), lift)
		_add_strip_upright(surface, colour, Vector2(0.0, 0.04 * sign_y), Vector2(0.0, -0.46 * sign_y), 0.11 + 2.0 * grow, lift)
	return GpuReadback.made(surface)

static func _add_oval_fill(surface: SurfaceTool, colour: Color, center: Vector2, rx: float, ry: float, lift: float) -> void:
	var sides: int = 8
	for i: int in range(sides):
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var p0 := Vector2(center.x + cos(a0) * rx, center.y + sin(a0) * ry)
		var p1 := Vector2(center.x + cos(a1) * rx, center.y + sin(a1) * ry)
		_add_tri_flat(surface, colour, center, p0, p1, lift)

static func _add_oval_ring(surface: SurfaceTool, colour: Color, center: Vector2, rx: float, ry: float, width: float, lift: float) -> void:
	var sides: int = 8
	for i: int in range(sides):
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var p0 := Vector2(center.x + cos(a0) * rx, center.y + sin(a0) * ry)
		var p1 := Vector2(center.x + cos(a1) * rx, center.y + sin(a1) * ry)
		_add_strip_flat(surface, colour, p0, p1, width, lift)

static func _add_tri_flat(surface: SurfaceTool, colour: Color, a: Vector2, b: Vector2, c: Vector2, lift: float) -> void:
	for p: Vector2 in [a, b, c]:
		surface.set_color(colour)
		surface.add_vertex(Vector3(p.x, lift, -p.y))

static func _add_strip_flat(surface: SurfaceTool, colour: Color, from: Vector2, to: Vector2, width: float, lift: float) -> void:
	var across: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	_add_tri_flat(surface, colour, from - across, from + across, to + across, lift)
	_add_tri_flat(surface, colour, from - across, to + across, to - across, lift)

static func _add_tri_upright(surface: SurfaceTool, colour: Color, a: Vector2, b: Vector2, c: Vector2, lift: float) -> void:
	for p: Vector2 in [a, b, c]:
		surface.set_color(colour)
		surface.add_vertex(Vector3(p.x, p.y, lift))

static func _add_strip_upright(surface: SurfaceTool, colour: Color, from: Vector2, to: Vector2, width: float, lift: float) -> void:
	var across: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	_add_tri_upright(surface, colour, from - across, from + across, to + across, lift)
	_add_tri_upright(surface, colour, from - across, to + across, to - across, lift)
