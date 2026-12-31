extends WindowHook

const COLOUR_TOKEN := &"map_exit_line"
const EDGE_COLOUR := Color(0.16, 0.13, 0.09, 0.5)

const OPACITY: float = 0.85
const THROUGH: float = 0.3
const CORE: float = 2.0
const EDGE: float = 1.0
const ARROW_LENGTH: float = 11.0
const ARROW_WIDTH: float = 8.0
const LIFT: float = 0.18
const STUB: float = 2.5
const FAR_REACH: float = 11.0
const FAR_FADE: float = 0.45
const LONG_LINE: float = 64.0
const LONG_END: float = 20.0
const LONG_EASE: float = 8.0
const FAINT: float = 0.4
const FADE_NEAR: float = 450.0
const FADE_FAR: float = 900.0
const FADE_RATE: float = 8.0
const PREPARE: StringName = &"exit_lines.prepare"
const STEP_REACH: int = 3
const WALL: float = 0.25
const ALONG: float = 4.0
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const OPPOSITE: Dictionary = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}

static var shown: bool = true

var lines: Array[Dictionary] = []
var inside_places: bool = false
var use_paths: bool = true
var build_count: int = 0
var build_ms: float = 0.0
var strength: float = 1.0
var mesh_instance := MeshInstance3D.new()

var _mesh := ImmediateMesh.new()
var line_colour: Color = Color.WHITE
var _material := ShaderMaterial.new()
var _through := ShaderMaterial.new()
var _applied: float = -1.0
var _corners: int = 0
var _catalogue: MapCatalogue
var _overlay: MapOverlay
var _version: int = -1
var _frame: StringName = &""
var _origin := Vector3i.ZERO
var _current: String = ""
var _desired: Array[String] = []
var _desired_seen: Array[String] = []
var _discovered: int = -1
var _jumps: Dictionary[String, Array] = {}
var _wells: Dictionary[String, Vector3] = {}
var _waiting: bool = false

const SHADER: Shader = preload("res://src/runtime/world/shaders/exit_line.gdshader")
const THROUGH_SHADER: Shader = preload("res://src/runtime/world/shaders/exit_line_through.gdshader")
const Drawn = preload("res://src/runtime/world/exit_lines.gd")

static func warm_drawn() -> Array[Dictionary]:
	var piece: Drawn = Drawn.new()
	piece.lines = [{"points": PackedVector3Array([Vector3.ZERO, Vector3.RIGHT]), "alphas": PackedFloat32Array([1.0, 1.0]), "arrow": true}]
	piece.draw()
	return [{"piece": piece}]

func _init() -> void:
	name = "ExitLines"
	mesh_instance.name = "Lines"
	mesh_instance.mesh = _mesh
	DrawReach.none(mesh_instance)
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_material.shader = SHADER
	_through.shader = THROUGH_SHADER
	for material: ShaderMaterial in [_material, _through]:
		material.set_shader_parameter("colour", line_colour)
		material.set_shader_parameter("edge_colour", EDGE_COLOUR)
		material.set_shader_parameter("core_share", CORE / (CORE + EDGE * 2.0))
	_material.next_pass = _through
	mesh_instance.material_override = _material
	add_child(mesh_instance)
	apply_strength()

func set_colour(colour: Color) -> void:
	line_colour = colour
	for material: ShaderMaterial in [_material, _through]:
		material.set_shader_parameter("colour", colour)

func toggle() -> void:
	set_shown(not shown)

func use_map(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not is_same(catalogue, _catalogue) or not is_same(overlay, _overlay):
		_jumps.clear()
		_wells.clear()
		_version = -1
	_catalogue = catalogue
	_overlay = overlay

func set_shown(on: bool) -> void:
	shown = on
	if not on:
		strength = 0.0
		apply_strength()

func is_shown() -> bool:
	return shown

func set_use_paths(on: bool) -> void:
	if on == use_paths:
		return
	use_paths = on
	_version = -1

func set_inside_places(on: bool) -> void:
	if on == inside_places:
		return
	inside_places = on
	_version = -1

static func inside_place(layout: MapLayout, from: String, to: String) -> bool:
	var frame: StringName = layout.frame_of(from)
	return frame != MapLayout.WORLD and frame == layout.frame_of(to)

func _process(delta: float) -> void:
	FrameBudget.begin(&"exit_lines")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		_waiting = true
	if _waiting and not window.budget.yield_scenery():
		var started: int = Time.get_ticks_usec()
		var ready: bool = prepare(window, window.budget.take(PREPARE))
		window.budget.spent(PREPARE, Time.get_ticks_usec() - started)
		if ready:
			_waiting = false
			rebuild()
	var wanted: float = wanted_strength()
	if absf(wanted - strength) < 0.01:
		strength = wanted
	else:
		strength = lerpf(strength, wanted, 1.0 - exp(-FADE_RATE * delta))
	apply_strength()

func wanted_strength() -> float:
	if not shown or attached == null or not attached.details_shown or lines.is_empty():
		return 0.0
	return camera_strength(get_viewport().get_camera_3d() if is_inside_tree() else null)

func at_rest() -> bool:
	return strength == wanted_strength()

func building() -> bool:
	return _waiting

static func camera_strength(camera: Camera3D) -> float:
	if camera == null:
		return 1.0
	if camera.get_parent() is FirstPersonView:
		return 0.0
	return 1.0 - clampf((camera.size - FADE_NEAR) / (FADE_FAR - FADE_NEAR), 0.0, 1.0)

func apply_strength() -> void:
	mesh_instance.visible = strength > 0.01
	if absf(strength - _applied) < 0.004:
		return
	_applied = strength
	_material.set_shader_parameter("strength", OPACITY * strength)
	_through.set_shader_parameter("strength", THROUGH * strength)

func stale(window: MapWindow) -> bool:
	var layout: MapLayout = window.catalogue.layout
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay):
		return true
	if layout.version != _version or window.active_frame != _frame or window.origin != _origin \
			or window.current != _current or DiscoveryPolicy.of(window.catalogue).map_revision != _discovered:
		return true
	if is_same(window.desired, _desired_seen):
		return false
	_desired_seen = window.desired
	return window.desired != _desired

func adopt(window: MapWindow) -> void:
	var layout: MapLayout = window.catalogue.layout
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay) or layout.version != _version:
		_jumps.clear()
		_wells.clear()
	_catalogue = window.catalogue
	_overlay = window.overlay
	_version = layout.version

func prepare(window: MapWindow, budget: int) -> bool:
	var started: int = Time.get_ticks_usec()
	adopt(window)
	for id: String in window.desired:
		if _jumps.has(id):
			continue
		if Time.get_ticks_usec() - started > budget:
			return false
		jumps_of(id)
	for id: String in window.desired:
		for way: Dictionary in shown_jumps(id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			var wells: Array[Array] = []
			if not direction in Grid.SIDES:
				wells.append([id, direction])
				if window.desired.has(to) and id in _catalogue.room_table.leads(to, OPPOSITE[direction]):
					wells.append([to, OPPOSITE[direction]])
			for well: Array in wells:
				if window.views.has(well[0]) or _wells.has("%s:%s" % well):
					continue
				if Time.get_ticks_usec() - started > budget:
					return false
				stairwell(window, well[0], well[1])
	return true

func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	var started: int = Time.get_ticks_usec()
	adopt(window)
	_frame = window.active_frame
	_origin = window.origin
	_current = window.current
	_desired_seen = window.desired
	_desired = window.desired.duplicate()
	_discovered = DiscoveryPolicy.of(window.catalogue).map_revision
	lines.clear()
	var inside: Dictionary[String, bool] = {}
	for id: String in window.desired:
		inside[id] = true
	var body := Vector3.INF
	if window.catalogue.room_table.has(window.current):
		body = window.placement(window.current).origin
	var drawn: Dictionary[String, bool] = {}
	for id: String in window.desired:
		for way: Dictionary in shown_jumps(id):
			var direction: String = way["direction"]
			var to: String = way["to"]
			var back: String = OPPOSITE[direction]
			var two_way: bool = not bool(way["fall"]) and plain_way(to, back, id) \
				and not DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, to, back)
			if two_way:
				var first: bool = int(id) < int(to) or (int(id) == int(to) and id < to)
				var key: String = "%s|%s|%s" % ([id, direction, to] if first else [to, back, id])
				if drawn.has(key):
					continue
				drawn[key] = true
			var line: Dictionary = {"from": id, "direction": direction, "to": to, "two_way": two_way,
				"fall": bool(way["fall"]), "joined": inside.has(to)}
			shape(window, line, body, inside)
			lines.append(line)
	draw()
	build_count += 1
	build_ms = (Time.get_ticks_usec() - started) / 1000.0

func shape(window: MapWindow, line: Dictionary, body: Vector3, inside: Dictionary[String, bool]) -> void:
	var from: String = line["from"]
	var to: String = line["to"]
	var direction: String = line["direction"]
	var back: String = OPPOSITE[direction]
	var arrival: String = back
	if not back in Grid.SIDES and not from in _catalogue.room_table.leads(to, back):
		arrival = ""
	line["arrival"] = arrival
	var start: PackedVector3Array = ends_at(window, from, direction)
	var points := PackedVector3Array([start[0]])
	var alphas := PackedFloat32Array([1.0])
	if start[1] != start[0]:
		points.append(start[1])
		alphas.append(1.0)
	if bool(line["joined"]):
		var finish: PackedVector3Array = ends_at(window, to, arrival)
		var run: Array = fade_long(points, alphas, finish[1])
		points = run[0]
		alphas = run[1]
		if finish[0] != finish[1]:
			points.append(finish[0])
			alphas.append(1.0)
		line["arrow"] = not bool(line["two_way"])
	else:
		points.append(start[1] + towards(start[1], window.placement(to).origin, direction) * FAR_REACH)
		alphas.append(FAR_FADE)
		line["arrow"] = true
	if body != Vector3.INF:
		var kept: Array = keep_low(points, alphas, body, Grid.SIZE * 0.5, body.y + LIFT)
		points = kept[0]
		alphas = kept[1]
	var hidden: Array = hide_inside_rooms(window, points, alphas, [from, to], inside)
	line["points"] = hidden[0]
	line["alphas"] = hidden[1]

func hide_inside_rooms(window: MapWindow, points: PackedVector3Array, alphas: PackedFloat32Array, ends: Array[String],
		inside: Dictionary[String, bool]) -> Array:
	for id: String in rooms_along(window, points, ends):
		if not inside.has(id) or not BakedRooms.indoor(_catalogue, id):
			continue
		var cut: Array = hide_inside(points, alphas, window.placement(id), Grid.SIZE * 0.5)
		points = cut[0]
		alphas = cut[1]
	return [points, alphas]

static func rooms_along(window: MapWindow, points: PackedVector3Array, ends: Array[String]) -> Array[String]:
	var layout: MapLayout = window.catalogue.layout
	var frame: StringName = layout.frame_of(ends[0])
	var into: Transform3D = (Transform3D(Basis.IDENTITY, -RectIndex.units(window.origin)) * RectIndex.frame_in(layout, frame, window.active_frame)).affine_inverse()
	var first: int = layout.cell_of(ends[0]).z
	var last: int = layout.cell_of(ends[1]).z
	var seen: Dictionary[String, bool] = {ends[0]: true, ends[1]: true}
	var found: Array[String] = []
	for at: int in range(1, points.size()):
		var from: Vector3 = into * points[at - 1]
		var to: Vector3 = into * points[at]
		var steps: int = maxi(1, ceili(from.distance_to(to) / ALONG))
		for step: int in steps:
			var spot: Vector3 = from.lerp(to, (float(step) + 0.5) / float(steps)) / Grid.SIZE
			for storey: int in range(mini(first, last), maxi(first, last) + 1):
				for id: String in RectIndex.near_point(layout, Vector2(spot.x, -spot.z), (ALONG * 0.5 + WALL) / Grid.SIZE, frame, storey):
					if not seen.has(id):
						seen[id] = true
						found.append(id)
	return found

static func hide_inside(points: PackedVector3Array, alphas: PackedFloat32Array, room: Transform3D, half: float) -> Array:
	var local: Transform3D = room.affine_inverse()
	var reach: float = half + WALL
	var shown := PackedVector3Array([points[0]])
	var shown_alphas := PackedFloat32Array([alphas[0]])
	var hid: bool = false
	for index: int in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var to: Vector3 = points[index]
		var bounds: Array[float] = [0.0]
		bounds.append_array(edge_crossings(local * from, local * to, Vector3.ZERO, reach))
		bounds.append(1.0)
		for step: int in range(1, bounds.size()):
			var middle: Vector3 = local * from.lerp(to, (bounds[step - 1] + bounds[step]) * 0.5)
			var inside: bool = absf(middle.x) < reach and absf(middle.z) < reach and absf(middle.y) < Grid.LEVEL_HEIGHT * 0.5
			hid = hid or inside
			for at: float in [bounds[step - 1], bounds[step]]:
				shown.append(from.lerp(to, at))
				shown_alphas.append(0.0 if inside else lerpf(alphas[index - 1], alphas[index], at))
	if not hid:
		return [points, alphas]
	return [shown, shown_alphas]

func ends_at(window: MapWindow, id: String, direction: String) -> PackedVector3Array:
	var place: Transform3D = window.placement(id)
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		var at: Vector3 = place * (NORMALS[side] * Grid.SIZE * 0.5) + Vector3.UP * LIFT
		var turn: Vector3 = place * (NORMALS[side] * (Grid.SIZE * 0.5 + STUB)) + Vector3.UP * LIFT
		return PackedVector3Array([at, turn])
	var climb := ModelTop.way_in_room(window.catalogue, id, direction)
	var well: Vector3 = (place * climb if climb.is_finite() else window.ground_placement(id) * stairwell(window, id, direction)) + Vector3.UP * LIFT
	return PackedVector3Array([well, well])

func stairwell(window: MapWindow, id: String, direction: String) -> Vector3:
	if direction != "up" and direction != "down":
		return Vector3.ZERO
	var key: String = id + ":" + direction
	var anchors: Dictionary = {}
	if DiscoveryPolicy.of(window.catalogue).vertical_way_hidden(window.catalogue, id, direction):
		return Vector3.ZERO
	if window.views.has(id):
		anchors = window.views[id].anchors
	elif _wells.has(key):
		return _wells[key]
	else:
		var wanted: Array[String] = [direction]
		anchors = RoomAnchors.resolve(_catalogue, _overlay, id, wanted)
	var anchor: Dictionary = anchors.get("exit:" + direction, {})
	var point := Vector3.ZERO
	if not anchor.is_empty():
		point = WayShape.in_room(direction, anchor, WayShape.mouth(anchor)) if anchor.has("way") else WayShape.point(anchor)
		point.y = float(anchor.get(WayShape.FLOOR_RISE, 0.0))
	if not window.views.has(id):
		_wells[key] = point
	return point

static func towards(from: Vector3, to: Vector3, direction: String) -> Vector3:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		if flat.length() < 0.5 or flat.normalized().dot(NORMALS[side]) < 0.2:
			return NORMALS[side]
		return flat.normalized()
	if flat.length() >= 0.5:
		return flat.normalized()
	return Vector3.UP if direction == "up" else Vector3.DOWN

static func fade_long(points: PackedVector3Array, alphas: PackedFloat32Array, to: Vector3) -> Array:
	var longer: PackedVector3Array = points.duplicate()
	var longer_alphas: PackedFloat32Array = alphas.duplicate()
	var from: Vector3 = points[points.size() - 1]
	var length: float = from.distance_to(to)
	if length >= LONG_LINE:
		for step: Array in [[LONG_END, 1.0], [LONG_END + LONG_EASE, FAINT], [length - LONG_END - LONG_EASE, FAINT],
				[length - LONG_END, 1.0]]:
			longer.append(from.lerp(to, float(step[0]) / length))
			longer_alphas.append(float(step[1]))
	longer.append(to)
	longer_alphas.append(1.0)
	return [longer, longer_alphas]

static func keep_low(points: PackedVector3Array, alphas: PackedFloat32Array, centre: Vector3, half: float,
		floor: float) -> Array:
	var kept := PackedVector3Array()
	var kept_alphas := PackedFloat32Array()
	var moved: bool = false
	for index: int in range(points.size()):
		var point: Vector3 = points[index]
		if index > 0:
			var from: Vector3 = points[index - 1]
			for t: float in edge_crossings(from, point, centre, half):
				var crossing: Vector3 = from.lerp(point, t)
				moved = moved or absf(crossing.y - floor) > 0.01
				crossing.y = floor
				kept.append(crossing)
				kept_alphas.append(lerpf(alphas[index - 1], alphas[index], t))
		if absf(point.x - centre.x) <= half and absf(point.z - centre.z) <= half:
			moved = moved or absf(point.y - floor) > 0.01
			point.y = floor
		kept.append(point)
		kept_alphas.append(alphas[index])
	if not moved:
		return [points, alphas]
	return [kept, kept_alphas]

static func edge_crossings(from: Vector3, to: Vector3, centre: Vector3, half: float) -> Array[float]:
	var found: Array[float] = []
	var enter: float = 0.0
	var leave: float = 1.0
	for axis: int in [0, 2]:
		var start: float = from[axis] - centre[axis]
		var span: float = to[axis] - from[axis]
		if absf(span) < 0.000001:
			if absf(start) > half:
				return found
			continue
		var a: float = (-half - start) / span
		var b: float = (half - start) / span
		enter = maxf(enter, minf(a, b))
		leave = minf(leave, maxf(a, b))
	if enter >= leave:
		return found
	if enter > 0.0001:
		found.append(enter)
	if leave < 0.9999:
		found.append(leave)
	return found

func draw() -> void:
	_mesh.clear_surfaces()
	_corners = 0
	var any: bool = false
	for line: Dictionary in lines:
		var points: PackedVector3Array = line["points"]
		var alphas: PackedFloat32Array = line["alphas"]
		for index: int in range(1, points.size()):
			any = any or shows(points, alphas, index)
	if not any:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Dictionary in lines:
		var points: PackedVector3Array = line["points"]
		var alphas: PackedFloat32Array = line["alphas"]
		var last := Vector3.ZERO
		for index: int in range(1, points.size()):
			if not shows(points, alphas, index):
				continue
			last = (points[index] - points[index - 1]).normalized()
			quad(points[index - 1], points[index], last, alphas[index - 1], alphas[index])
		if bool(line.get("arrow", false)) and last != Vector3.ZERO and alphas[alphas.size() - 1] > 0.0:
			arrowhead(points[points.size() - 1], last, alphas[alphas.size() - 1])
	_mesh.surface_end()

static func shows(points: PackedVector3Array, alphas: PackedFloat32Array, index: int) -> bool:
	return points[index].distance_to(points[index - 1]) >= 0.001 and (alphas[index - 1] > 0.0 or alphas[index] > 0.0)

func quad(from: Vector3, to: Vector3, along: Vector3, from_alpha: float, to_alpha: float) -> void:
	var half: float = CORE * 0.5 + EDGE
	for corner: Array in [[from, 1.0, from_alpha], [from, -1.0, from_alpha], [to, 1.0, to_alpha],
			[to, 1.0, to_alpha], [from, -1.0, from_alpha], [to, -1.0, to_alpha]]:
		vertex(corner[0], along, Vector2(0.0, half * float(corner[1])), float(corner[2]), float(corner[1]), true)

func arrowhead(tip: Vector3, along: Vector3, alpha: float) -> void:
	for grow: float in [EDGE * 1.5, 0.0]:
		var core: bool = grow == 0.0
		vertex(tip, along, Vector2(grow, 0.0), alpha, 0.0, core)
		vertex(tip, along, Vector2(-ARROW_LENGTH - grow, ARROW_WIDTH * 0.5 + grow), alpha, 0.0, core)
		vertex(tip, along, Vector2(-ARROW_LENGTH - grow, -ARROW_WIDTH * 0.5 - grow), alpha, 0.0, core)

func vertex(point: Vector3, along: Vector3, offset: Vector2, alpha: float, side: float, core: bool) -> void:
	_mesh.surface_set_normal(along)
	_mesh.surface_set_uv(offset)
	_mesh.surface_set_uv2(Vector2(side, 0.0))
	_mesh.surface_set_color(Color(1.0 if core else 0.0, 1.0, 1.0, alpha))
	_mesh.surface_add_vertex(point)
	_corners += 1

func jumps_of(id: String) -> Array:
	if _jumps.has(id):
		return _jumps[id]
	var found: Array = []
	var layout: MapLayout = _catalogue.layout
	var rooms: RoomTable = _catalogue.room_table
	var exits: Dictionary = rooms.exits(id)
	var frame: StringName = layout.frame_of(id)
	for direction: String in exits:
		if not OPPOSITE.has(direction):
			continue
		var entry: Dictionary = exits[direction]
		var flags: Array = entry.get("flags", [])
		if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
			continue
		for to: String in rooms.outgoing(id, direction):
			if to == id or not rooms.has(to) or layout.frame_of(to) != frame or not jump(layout, id, direction, to):
				continue
			if not inside_places and inside_place(layout, id, to):
				continue
			if BakedRooms.maze(_catalogue, id) or BakedRooms.maze(_catalogue, to) or BakedRooms.deathtrap(_catalogue, to):
				continue
			if use_paths and direction in Grid.SIDES:
				var path: PathRecord = layout.path_of(id, direction)
				if path != null and (path.to == to or path.from == to):
					continue
			found.append({"direction": direction, "to": to, "fall": "FALL" in flags})
	_jumps[id] = found
	return found

func shown_jumps(id: String) -> Array:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(_catalogue)
	if not policy.enabled:
		return jumps_of(id)
	if not policy.visited.has(id):
		return []
	return jumps_of(id).filter(func(way: Dictionary) -> bool:
		return policy.way_shown(_catalogue, id, str(way["to"]), str(way["direction"])))

func plain_way(from: String, direction: String, to: String) -> bool:
	var entry: Dictionary = _catalogue.room_table.exit_of(from, direction)
	var flags: Array = entry.get("flags", [])
	if "FALL" in flags or "RANDOM" in flags or "SPECIAL" in flags:
		return false
	return to in _catalogue.room_table.leads(from, direction)

static func jump(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		return not RectIndex.adjacent(layout, from, to, side)
	var offset: Vector3i = layout.cell_of(to) - layout.cell_of(from)
	var rise: int = 1 if direction == "up" else -1
	var aside: int = maxi(absi(offset.x), absi(offset.y))
	if offset.z == rise and aside <= 1:
		return false
	if offset.z == 0 and aside <= STEP_REACH:
		return false
	return true

func stats() -> Dictionary:
	var pairs: Dictionary[String, bool] = {}
	var joined: int = 0
	var arrows: int = 0
	for line: Dictionary in lines:
		var ends: Array = [str(line["from"]), str(line["to"])]
		ends.sort()
		pairs["%s|%s" % ends] = true
		joined += int(bool(line["joined"]))
		arrows += int(bool(line["arrow"]))
	return {"lines": lines.size(), "pairs": pairs.size(), "joined": joined, "far": lines.size() - joined,
		"arrows": arrows, "corners": _corners, "ms": build_ms}
