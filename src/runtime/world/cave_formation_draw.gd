class_name CaveFormationDraw
extends Node3D

const REACH: float = 160.0
const ASKED_MOST: int = 2
const TAKEN_A_FRAME: int = 2
const ROOM_HEAD: int = 18
const WAY_MARGIN: float = 0.4

var file: TileStore = null
var _built: Dictionary[String, Node3D] = {}
var _asked: Dictionary[String, bool] = {}
var _jobs := JobQueue.new()
var _shapes: Array = []
var _shown: Array = []
var _inside: bool = false
var _material: ShaderMaterial = null

func follow(shells: TileStore, frame: String, storeys: Array[int], origin: Vector3i, inside: bool, at: Vector3, window: MapWindow) -> void:
	if window == null or not window.budget.yield_scenery():
		_jobs.poll(1 if window != null and window.budget.pacing.online else TAKEN_A_FRAME)
	if shells != file:
		file = shells
		_shapes = []
		_jobs.bump(&"cave_formations")
		_asked.clear()
	if inside != _inside:
		_inside = inside
		for key: String in _built:
			show_inside(_built[key])
	var state: Array = [frame, storeys, origin]
	if state != _shown:
		_shown = state.duplicate(true)
		for key: String in _built:
			place(key)
	if file == null or window == null or not file.frames.has(frame):
		return
	if _shapes.size() < file.formation_kinds.size():
		var left: int = window.budget.take(&"cave_formations.shapes", MapWindow.PRIORITY_FILL)
		if left <= 0:
			return
		var started: int = Time.get_ticks_usec()
		FrameBudget.begin(&"cave_formations.shapes")
		make_shapes(RoomFill.of(window.catalogue), started + left)
		FrameBudget.end(&"cave_formations.shapes")
		FrameBudget.charge(&"cave_formations.shapes", Time.get_ticks_usec() - started)
	if _shapes.size() == file.formation_kinds.size() and not window.budget.yield_scenery():
		ask_near(frame, storeys, at, window)

func make_shapes(fill: RoomFill, until: int) -> void:
	var kinds: Array = file.formation_kinds
	while _shapes.size() < kinds.size():
		_shapes.append(fill.formation(str(kinds[_shapes.size()])))
		if Time.get_ticks_usec() >= until:
			return

func place(key: String) -> void:
	var cut: PackedStringArray = key.split("|")
	var storeys: Array[int] = _shown[1]
	var origin: Vector3i = _shown[2]
	_built[key].visible = cut[0] == str(_shown[0]) and int(cut[1]) in storeys
	_built[key].position = Vector3(-origin.x * Grid.SIZE, (int(cut[1]) - origin.z) * Grid.LEVEL_HEIGHT, origin.y * Grid.SIZE)

func ask_near(frame: String, storeys: Array[int], at: Vector3, window: MapWindow) -> void:
	if _asked.size() >= ASKED_MOST:
		return
	var rows: Dictionary = (file.frames[frame] as Dictionary).get("formations", {})
	var wanted: Array = []
	for storey: int in storeys:
		var cells: Dictionary = rows.get(str(storey), {})
		for cell: String in cells:
			var key: String = "%s|%d|%s" % [frame, storey, cell]
			if _built.has(key) or _asked.has(key):
				continue
			var tx: int = cell.get_slice(",", 0).to_int()
			var tz: int = cell.get_slice(",", 1).to_int()
			var off := Vector2(maxf(maxf(tx * file.tile - at.x, at.x - (tx + 1) * file.tile), 0.0),
				maxf(maxf(tz * file.tile - at.z, at.z - (tz + 1) * file.tile), 0.0))
			if off.length() <= REACH:
				wanted.append([off.length_squared(), key, cells[cell]])
	wanted.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for row: Array in wanted.slice(0, ASKED_MOST - _asked.size()):
		_asked[row[1]] = true
		_jobs.run(&"cave_formations", _jobs.stamp(&"cave_formations"), CaveFormationDraw.read_tile.bind(file, row[2]), read.bind(str(row[1]), window))

static func read_tile(from: TileStore, row: Array) -> Array:
	var raw: PackedByteArray = from.section(row)
	var out: Array = []
	if raw.size() < 2:
		return out
	var at: int = 2
	for index: int in range(raw.decode_u16(0)):
		if at + ROOM_HEAD > raw.size() or at + ROOM_HEAD + raw.decode_u16(at + 16) * CaveRoomField.PIECE > raw.size():
			from.fault("a room's formations run past their section's end")
			break
		var count: int = raw.decode_u16(at + 16)
		out.append([str(raw.decode_u32(at)), raw.decode_float(at + 4), raw.decode_float(at + 8), raw.decode_float(at + 12),
			raw.slice(at + ROOM_HEAD, at + ROOM_HEAD + count * CaveRoomField.PIECE)])
		at += ROOM_HEAD + count * CaveRoomField.PIECE
	return out

func read(rooms: Variant, key: String, window: MapWindow) -> void:
	if not _asked.has(key) or not rooms is Array or not is_instance_valid(window):
		_asked.erase(key)
		return
	var kept: Dictionary = {}
	for row: Array in (rooms as Array):
		kept[row[0]] = ways_of(str(row[0]), window)
	_jobs.run(&"cave_formations", _jobs.stamp(&"cave_formations"), CaveFormationDraw.assemble.bind(rooms, kept, _shapes, Color.html(str(file.frames[key.get_slice("|", 0)]["rock"]))), take_up.bind(key))

static func ways_of(id: String, window: MapWindow) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var vertical: Array[String] = []
	for direction: String in ["up", "down"]:
		if KnownWays.shown(window.catalogue, id, direction, DiscoveryPolicy.of(window.catalogue)):
			vertical.append(direction)
	if vertical.is_empty():
		return out
	var anchors: Dictionary = RoomAnchors.resolve(window.catalogue, window.overlay, id, vertical)
	for direction: String in vertical:
		var anchor: Dictionary = anchors.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		if WayShape.drawn_room_end(anchor):
			out.append(WayShape.stairwell_rect(direction, anchor).grow(WAY_MARGIN))
		elif direction == "down" and WayShape.has_down_opening(anchor):
			var cut: Rect2 = RoomSpots.hole_rect(anchor)
			if cut.has_area():
				out.append(cut.grow(WAY_MARGIN))
	return out

static func assemble(rooms: Array, ways: Dictionary, shapes: Array, rock: Color) -> Array:
	var low: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedVector2Array(), PackedColorArray()]
	var high: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedVector2Array(), PackedColorArray()]
	for row: Array in rooms:
		var pieces: PackedByteArray = row[4]
		var rects: Array = ways.get(row[0], [])
		for at: int in range(0, pieces.size() - CaveRoomField.PIECE + 1, CaveRoomField.PIECE):
			if pieces[at] >= shapes.size():
				continue
			var shape: Array = shapes[pieces[at]]
			var spot := Vector3(pieces.decode_s16(at + 2), pieces.decode_s16(at + 6), pieces.decode_s16(at + 4)) / CaveRoomField.FLOOR_STEPS
			var size: float = pieces[at + 8] / CaveFormations.SCALE_STEPS
			if not (shape.size() > 8 and bool(shape[8])) and stands_in(rects, Vector2(spot.x, spot.z), float(shape[3]) * size):
				continue
			var basis := Basis(Vector3.UP, pieces[at + 1] / CaveFormations.YAW_STEPS * TAU).scaled(Vector3(size, size * pieces[at + 9] / CaveFormations.SCALE_STEPS, size))
			var pose := Transform3D(basis, Vector3(float(row[1]) + spot.x, float(row[3]) + spot.y, float(row[2]) + spot.z))
			var shade: float = 1.0 + CaveFormations.VARY * (pieces[at + 1] / 127.5 - 1.0)
			add_piece(high if bool(shape[4]) else low, shape, pose, rock.lerp(Color.WHITE, CaveFormations.FOOT_LIFT) * shade, rock.lerp(CaveFormations.TIP, CaveFormations.TIP_SHARE).lerp(Color.WHITE, CaveFormations.FOOT_LIFT) * shade)
	return [low, high]

static func add_piece(into: Array, shape: Array, pose: Transform3D, foot: Color, tip: Color) -> void:
	var first: int = into[0].size()
	into[0].append_array(pose * (shape[0] as PackedVector3Array))
	var turned: PackedVector3Array = Transform3D(pose.basis.inverse().transposed(), Vector3.ZERO) * (shape[1] as PackedVector3Array)
	for k: int in range(turned.size()):
		turned[k] = turned[k].normalized()
	into[1].append_array(turned)
	into[3].append_array(shape[5])
	var ramp: PackedFloat32Array = shape[6]
	var reach: float = float(shape[7]) * pose.basis.get_scale().y / CaveFormations.ROOT
	var low: float = CaveFormations.LOW_SHADE if reach < CaveFormations.LOW_REACH else 1.0
	## A loose stone has no root in the floor, and the root tone is far darker than the floor it lies on: full alpha, never the root.
	var lies_loose: bool = shape.size() > 9 and bool(shape[9])
	var colours := PackedColorArray()
	colours.resize(ramp.size())
	for k: int in range(ramp.size()):
		var c: Color = foot.lerp(tip, ramp[k] * minf(reach, 1.0)) * low
		c.a = 1.0 if lies_loose else minf(ramp[k] * reach, 1.0)
		colours[k] = c
	into[4].append_array(colours)
	var indices: PackedInt32Array = (shape[2] as PackedInt32Array).duplicate()
	for k: int in range(indices.size()):
		indices[k] += first
	into[2].append_array(indices)

static func stands_in(rects: Array, at: Vector2, radius: float) -> bool:
	for rect: Rect2 in rects:
		if rect.grow(radius).has_point(at):
			return true
	return false

func take_up(sets: Variant, key: String) -> void:
	if not _asked.erase(key) or not sets is Array:
		return
	var node := Node3D.new()
	node.name = "Formations_%d" % _built.size()
	for layer: int in range(2):
		var one: Array = (sets as Array)[layer]
		if (one[2] as PackedInt32Array).is_empty():
			continue
		var part := MeshInstance3D.new()
		part.name = "inside" if layer == 1 else "map"
		part.mesh = layer_mesh(one)
		part.material_override = material()
		part.set_instance_shader_parameter(&"shell_storey", float(key.get_slice("|", 1)))
		DrawReach.none(part)
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.add_child(part)
	_built[key] = node
	show_inside(node)
	add_child(node)
	place(key)

static func layer_mesh(one: Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = one[0]
	arrays[Mesh.ARRAY_NORMAL] = one[1]
	arrays[Mesh.ARRAY_INDEX] = one[2]
	arrays[Mesh.ARRAY_TEX_UV] = one[3]
	arrays[Mesh.ARRAY_COLOR] = one[4]
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func warm_drawn() -> Array[Dictionary]:
	var one: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedVector2Array(), PackedColorArray()]
	add_piece(one, CaveFormations.make(str(CaveFormations.SHAPES.keys()[0])), Transform3D.IDENTITY, Color.WHITE, Color.WHITE)
	var piece := MeshInstance3D.new()
	piece.mesh = layer_mesh(one)
	piece.material_override = CaveFormations.material()
	return [{"piece": piece}]

func material() -> ShaderMaterial:
	if _material == null:
		_material = CaveFormations.material().duplicate() as ShaderMaterial
	return _material

func show_inside(node: Node3D) -> void:
	var layer: Node3D = node.get_node_or_null("inside") as Node3D
	if layer != null:
		layer.visible = _inside

func forget(frame: String) -> void:
	for key: String in _asked.keys():
		if key.get_slice("|", 0) == frame:
			_asked.erase(key)
	for key: String in _built.keys():
		if key.get_slice("|", 0) == frame:
			_built[key].queue_free()
			_built.erase(key)

func _exit_tree() -> void:
	_jobs.drain(false)
