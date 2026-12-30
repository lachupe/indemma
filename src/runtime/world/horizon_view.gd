class_name HorizonView
extends Node3D

# The horizon beyond the rooms around the character: the relief of the distant ranges and the
# landmarks MUME's words say can be seen from where the character stands. See docs/current/water-sky-weather.md, "The horizon".
#
# Everything is built once per map, in the background, from data/landmarks.json: one mesh for the
# relief, raised from a height field that the ranges' ridge lines are stamped into, and one mesh
# per landmark part. Nothing is built or measured per frame. On a room step the landmarks decide
# which parts are seen from there (HorizonLandmarks.visible()) and the rest are hidden, which
# costs them their draw calls too; each frame hands the one shared material the light and the
# weather, read from MapLighting and its dome and never written back.
#
# The shader does the rest. Heights grow from nothing at RAMP_NEAR to full at RAMP_FAR, measured
# from the camera, so a range stands behind the window and never in it; any height is capped at
# MAX_ANGLE on screen; landmark cells inside the window collapse, so the window's own walls stand
# for them; and everything sinks with the dome's presence, so the horizon leaves with the sky
# under a roof, under rock and as the camera pulls back to read the map. Phase 1 draws it only in
# the first-person view, whose far plane reaches the whole level.

const SHADER: Shader = preload("res://src/runtime/world/shaders/horizon_relief.gdshader")
const LandmarkData = preload("res://src/runtime/map/horizon_landmarks.gd")

## Nothing rises nearer than this, in world units: the window's farthest corner is about 192.
const RAMP_NEAR: float = 200.0
## Where a range reaches its full height. 600 rather than 900 keeps it up longer as it is
## approached (docs/current/water-sky-weather.md, "The horizon").
const RAMP_FAR: float = 600.0
## The most any height may subtend on screen (decision 1).
const MAX_ANGLE: float = 8.0 * PI / 180.0
## How far haze reaches: at this distance a range is about two thirds sky.
const HAZE_DISTANCE: float = 2500.0
const HAZE_CAP: float = 0.85
## How far below the rooms' floors the horizon's ground stands, so the flat tiles win.
const BASE: float = -0.35
## The relief's grid, in rooms: a sample every other room is fine enough for ridges hundreds of
## units away, and keeps a range under the budget's few thousand triangles.
const RELIEF_STEP: int = 2
const ROOM: float = Grid.SIZE  # FIX.800: the one home of a cell's size
## Colours: the tiles' own, so a range continues the ground it stands on; stone for the ruins.
const MOUNTAIN_COLOR: Color = Color("80827e")
const STONE_COLOR: Color = Color("807d78")
const WALL_COLOR: Color = Color("7a776f")
const KEEP_COLOR: Color = Color("86837c")
const ROOF_COLOR: Color = Color("5f5953")

var landmarks := LandmarkData.new()
var material := ShaderMaterial.new()
var relief := MeshInstance3D.new()
## One mesh per landmark part, by its key ("fornost/city").
var pieces: Dictionary[String, MeshInstance3D] = {}
## The parts seen from where the character stands, and how strongly.
var chosen: Dictionary[String, float] = {}
var outdoor: bool = false
## Drawn at all: only in the first-person view in phase 1.
var enabled: bool = false
## Whether the ranges are drawn: not where the rooms stand on the land (the world surface), whose
## mountains are there at every distance. The landmarks are drawn either way.
var ranges: bool = true
var built: bool = false
var building: bool = false
## Triangles, vertices and times of the last build, for the notes and the tests.
var stats: Dictionary = {}
var _built_for: MapCatalogue
var _task: int = -1
var _result: Dictionary = {}
var _started_ms: int = 0
var _window_cell := Vector2.ZERO
var _radius: int = 8
var _followed_window: MapWindow = null
var _followed_cell := Vector3i.ZERO
var _followed_open: bool = false

func _init() -> void:
	name = "Horizon"
	material.shader = SHADER
	material.set_shader_parameter("ramp_near", RAMP_NEAR)
	material.set_shader_parameter("ramp_far", RAMP_FAR)
	material.set_shader_parameter("max_angle", MAX_ANGLE)
	material.set_shader_parameter("haze_distance", HAZE_DISTANCE)
	material.set_shader_parameter("haze_cap", HAZE_CAP)
	material.set_shader_parameter("base", BASE)
	relief.name = "Relief"
	relief.material_override = material
	DrawReach.none(relief)
	relief.visible = false
	add_child(relief)
	visible = false

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"horizon_view")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	follow_reach()
	if building and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		building = false
		_task = -1
		apply(_result)
		_result = {}

func _exit_tree() -> void:
	if building:
		WorkerThreadPool.wait_for_task_completion(_task)
		building = false

## Builds the horizon for a map, once: the parts are resolved to cells here, on the main thread,
## and the meshes are made on a worker, taken up by _process() when done. `threaded` false builds
## at once, for the tests.
func build(catalogue: MapCatalogue, threaded: bool = true) -> void:
	if catalogue == null or is_same(catalogue, _built_for):
		return
	if building:
		WorkerThreadPool.wait_for_task_completion(_task)
		building = false
	_built_for = catalogue
	built = false
	_started_ms = Time.get_ticks_msec()
	if not landmarks.load_file():
		push_warning(landmarks.error)
		return
	landmarks.resolve(catalogue)
	stats = {"resolve_ms": Time.get_ticks_msec() - _started_ms}
	var specs: Array[Dictionary] = specs_of(landmarks)
	if threaded:
		_task = Workers.start(_run.bind(specs), null, true, "Horizon meshes")
		building = true
	else:
		apply(build_arrays(specs))

func _run(specs: Array[Dictionary]) -> void:
	_result = build_arrays(specs)

## What the worker needs of each part, as plain data: no map, no nodes.
static func specs_of(data: LandmarkData) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for part: Dictionary in data.parts:
		var entry: Dictionary = part["entry"]
		var spec: Dictionary = {"key": part["key"], "shape": part["shape"], "height": part["height"], "cells": part["cells"]}
		if entry.has("ridge"):
			spec["ridge"] = LandmarkData.points_of(entry["ridge"])
			spec["width"] = float(entry.get("width", 20.0))
			spec["snow"] = float(entry.get("snow", 0.0))
		if entry.has("line"):
			spec["line"] = LandmarkData.points_of(entry["line"])
			spec["gate"] = entry.get("gate", [])
		if entry.has("rebuilt_from_x"):
			spec["rebuilt_from_x"] = float(entry["rebuilt_from_x"])
		var rule: Dictionary = entry.get("cells", {})
		if rule.has("box"):
			spec["box"] = LandmarkData.box_of(rule["box"])
		specs.append(spec)
	return specs

## Makes every mesh's arrays: the relief from the ridges, and each landmark part by its shape.
## Pure data in, pure data out, so it runs on a worker thread.
static func build_arrays(specs: Array[Dictionary]) -> Dictionary:
	var started: int = Time.get_ticks_msec()
	var ridges: Array[Dictionary] = []
	var parts: Dictionary = {}
	for spec: Dictionary in specs:
		if spec.has("ridge"):
			ridges.append(spec)
			continue
		var mesh := MeshArrays.new()
		match str(spec["shape"]):
			"broken_walls":
				build_wall_line(mesh, spec)
			"ruined_city":
				build_city(mesh, spec)
			"keep":
				build_keep(mesh, spec)
		if mesh.count() > 0:
			parts[spec["key"]] = mesh.arrays()
	var relief_arrays: Array = build_relief(ridges)
	return {"relief": relief_arrays, "parts": parts, "ridges": ridges.map(func(r: Dictionary) -> String: return str(r["key"])),
		"arrays_ms": Time.get_ticks_msec() - started}

## Turns the arrays into meshes, on the main thread.
func apply(result: Dictionary) -> void:
	var started: int = Time.get_ticks_msec()
	for key: String in pieces:
		pieces[key].queue_free()
	pieces.clear()
	var triangles: Dictionary = {}
	relief.mesh = null
	var relief_arrays: Array = result.get("relief", [])
	if not relief_arrays.is_empty():
		relief.mesh = mesh_of(relief_arrays)
		triangles["relief"] = (relief_arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var parts: Dictionary = result.get("parts", {})
	for key: String in parts:
		var node := MeshInstance3D.new()
		node.name = key.replace("/", "_")
		node.mesh = mesh_of(parts[key])
		node.material_override = material
		DrawReach.none(node)
		node.visible = false
		add_child(node)
		pieces[key] = node
		triangles[key] = (parts[key][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	stats["arrays_ms"] = int(result.get("arrays_ms", 0))
	stats["meshes_ms"] = Time.get_ticks_msec() - started
	stats["total_ms"] = Time.get_ticks_msec() - _started_ms
	stats["triangles"] = triangles
	stats["ridges"] = result.get("ridges", [])
	built = true
	show_chosen()

static func warm_drawn() -> Array[Dictionary]:
	var shape := MeshArrays.new()
	add_box(shape, Vector3.ZERO, Vector3.ONE, 0.0, Color.WHITE, Vector2.ZERO, 1.0)
	var piece := MeshInstance3D.new()
	piece.mesh = mesh_of(shape.arrays())
	piece.material_override = MaterialLibrary.shaded(SHADER)
	return [{"piece": piece}]

static func mesh_of(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	# The shader raises and collapses vertices, so the box drawn must hold the raised shape.
	var box: AABB = mesh.get_aabb()
	mesh.custom_aabb = AABB(box.position - Vector3(0, 4, 0), box.size + Vector3(0, 4 + box.size.y, 0))
	return mesh

func follow(catalogue: MapCatalogue, window: MapWindow, id: String) -> void:
	if catalogue == null or window == null or not catalogue.room_table.has(id):
		return
	var cell: Vector3i = catalogue.room_table.coordinate(id)
	_followed_window = window
	_followed_cell = cell
	_followed_open = BakedRooms.look_sky(catalogue, id) == BakedRooms.OPEN
	step(cell, _followed_open, window.origin, window.radius)

func follow_reach() -> void:
	if not is_instance_valid(_followed_window):
		_followed_window = null
	elif _followed_window.radius != _radius:
		step(_followed_cell, _followed_open, _followed_window.origin, _followed_window.radius)

func step(cell: Vector3i, open_sky: bool, origin: Vector3i, radius: int) -> void:
	position = Vector3(-origin.x * ROOM, -origin.z * Grid.LEVEL_HEIGHT, origin.y * ROOM)
	_window_cell = Vector2(cell.x, cell.y)
	_radius = radius
	outdoor = open_sky
	chosen.clear()
	if landmarks.resolved:
		chosen = landmarks.visible(_window_cell, outdoor)
	material.set_shader_parameter("window_center", Vector2((cell.x - origin.x) * ROOM, -(cell.y - origin.y) * ROOM))
	material.set_shader_parameter("window_half", (radius + 0.5) * ROOM)
	show_chosen()

## Whether a chosen part has anything beyond the window to draw.
func drawn(key: String) -> bool:
	var part: Dictionary = landmarks.find_part(key)
	return not part.is_empty() and not LandmarkData.beyond_window(part["cells"], _window_cell, _radius).is_empty()

## Shows the chosen parts, at their strength, and hides the rest.
func show_chosen() -> void:
	visible = enabled and built
	var range_strength: float = 0.0
	for key: String in chosen:
		if key in stats.get("ridges", []):
			range_strength = maxf(range_strength, chosen[key])
	relief.visible = visible and outdoor and range_strength > 0.0 and ranges
	relief.scale = Vector3(1.0, maxf(range_strength, 0.001), 1.0)
	for key: String in pieces:
		var node: MeshInstance3D = pieces[key]
		var strength: float = float(chosen.get(key, 0.0))
		node.visible = visible and strength > 0.0 and drawn(key)
		node.scale = Vector3(1.0, maxf(strength, 0.001), 1.0)

func set_ranges(on: bool) -> void:
	ranges = on
	show_chosen()

func set_enabled(on: bool) -> void:
	if on == enabled:
		return
	enabled = on
	show_chosen()

## Each frame: the light and the weather, from MapLighting and its dome, read and never changed.
## The heights sink with the dome's presence: the room's exposure to the sky and how close the
## camera is.
func update_light(lighting: MapLighting) -> void:
	if not visible:
		return
	var exposure: float = float(lighting.sky_view.get("exposure", 0.0))
	var values: Dictionary = lighting.dome.values
	var tint: Color = lighting.tint()
	material.set_shader_parameter("fade", fade_of(lighting.closeness(), exposure))
	material.set_shader_parameter("sky_tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter("horizon_color", values.get("horizon_color", lighting.shown.get("horizon", SkyModel.DAY_HORIZON)))
	material.set_shader_parameter("glow_color", values.get("glow_color", SkyModel.WARM_HORIZON))
	material.set_shader_parameter("glow", float(values.get("glow", 0.0)))
	material.set_shader_parameter("cloud_light", values.get("cloud_light", Color(0.92, 0.93, 0.95)))
	material.set_shader_parameter("cloud", float(lighting.mix.get("cloud", 0.0)))
	material.set_shader_parameter("sun_direction", lighting.dome.sun_direction)
	material.set_shader_parameter("daylight", float(lighting.hours.get("daylight", 1.0)))

## The dome's own presence: how much of the horizon stands.
static func fade_of(closeness: float, exposure: float) -> float:
	return clampf(closeness, 0.0, 1.0) * smoothstep(0.25, 1.0, clampf(exposure, 0.0, 1.0))

# The shader's arithmetic again, for the tests: horizon_relief.gdshader must agree with these.

## Keeps a height under `cap`, linear to 60% of it and easing to it above.
static func capped(h: float, cap: float) -> float:
	var x: float = h / maxf(cap, 0.001)
	var y: float = x if x < 0.6 else 0.6 + 0.4 * (1.0 - exp(-(x - 0.6) / 0.4))
	return y * cap

## How high a relief vertex of height `raw` stands, `distance` units from the camera, on a range
## `full` units high: the whole range is scaled alike so that its peaks and saddles keep their
## shape, and nothing passes the cap.
static func relief_height(raw: float, distance: float, fade: float, full: float = -1.0) -> float:
	var cap: float = distance * tan(MAX_ANGLE)
	var ramped: float = maxf(full if full > 0.0 else raw, 0.001) * smoothstep(RAMP_NEAR, RAMP_FAR, distance)
	var scale: float = capped(ramped, cap) / maxf(ramped, 0.001)
	return minf(raw * smoothstep(RAMP_NEAR, RAMP_FAR, distance) * scale, cap) * fade

## How much a landmark piece `full` units tall is scaled, `distance` units from the camera.
static func landmark_scale(full: float, distance: float, fade: float) -> float:
	return capped(full, distance * tan(MAX_ANGLE)) / maxf(full, 0.001) * fade

## Whether a landmark cell collapses: inside the window's square, or nearer than RAMP_NEAR.
static func collapsed(cell: Vector2, window_center: Vector2, camera: Vector2, radius: int) -> bool:
	var off: Vector2 = (cell - window_center).abs()
	return maxf(off.x, off.y) <= (radius + 0.5) * ROOM or cell.distance_to(camera) < RAMP_NEAR

# Building. Map cells become world units as MapHorizon places them: x east, y north as -Z, at
# the level's floor, before the node's own shift by the window's origin.

static func world_of(cell: Vector2) -> Vector3:
	return Vector3(cell.x * ROOM, 0.0, -cell.y * ROOM)

## A small deterministic noise, 0 to 1, so every build of a map looks the same.
static func hash01(x: float, y: float) -> float:
	var h: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return h - floorf(h)

static func noise1(x: float, seed: float) -> float:
	var i: float = floorf(x)
	var f: float = x - i
	var u: float = f * f * (3.0 - 2.0 * f)
	return lerpf(hash01(i, seed), hash01(i + 1.0, seed), u)

static func noise2(x: float, y: float) -> float:
	var ix: float = floorf(x)
	var iy: float = floorf(y)
	var fx: float = x - ix
	var fy: float = y - iy
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(hash01(ix, iy), hash01(ix + 1.0, iy), ux), lerpf(hash01(ix, iy + 1.0), hash01(ix + 1.0, iy + 1.0), ux), uy)

## The height a ridge gives a point `distance` rooms from its line and `along` rooms along it:
## summits and saddles along the crest, a few sharper peaks, slopes steepest near the crest and
## easing to the foot, and spurs and gullies down them.
static func ridge_height(spec: Dictionary, distance: float, along: float, total: float, point: Vector2) -> float:
	var half: float = float(spec["width"]) * 0.5
	if distance >= half:
		return 0.0
	var t: float = distance / half
	var across: float = pow(1.0 - t, 1.8)
	var ends: float = smoothstep(0.0, 12.0, minf(along, total - along))
	var crest: float = 0.5 + 0.4 * noise1(along / 6.0, 3.0) + 0.35 * pow(noise1(along / 2.1, 11.0), 3.0)
	var rugged: float = 0.72 + 0.56 * noise2(point.x / 2.6, point.y / 2.6)
	return float(spec["height"]) * across * ends * crest * lerpf(1.0, rugged, clampf(t * 2.0, 0.0, 1.0))

## The relief mesh: the ridges stamped into one height field by maximum, a quad for every grid
## square with a raised corner, and flat skirt corners standing at the ground.
static func build_relief(ridges: Array[Dictionary]) -> Array:
	if ridges.is_empty():
		return []
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for spec: Dictionary in ridges:
		var reach := Vector2.ONE * (float(spec["width"]) * 0.5 + RELIEF_STEP * 2)
		for point: Vector2 in spec["ridge"]:
			low = low.min(point - reach)
			high = high.max(point + reach)
	var x0: int = floori(low.x / RELIEF_STEP)
	var y0: int = floori(low.y / RELIEF_STEP)
	var nx: int = ceili(high.x / RELIEF_STEP) - x0 + 1
	var ny: int = ceili(high.y / RELIEF_STEP) - y0 + 1
	var heights := PackedFloat32Array()
	heights.resize(nx * ny)
	var fulls := PackedFloat32Array()
	fulls.resize(nx * ny)
	var snows := PackedFloat32Array()
	snows.resize(nx * ny)
	for spec: Dictionary in ridges:
		var points: PackedVector2Array = spec["ridge"]
		var starts := PackedFloat32Array()
		var total: float = 0.0
		for i: int in range(points.size()):
			starts.append(total)
			if i + 1 < points.size():
				total += points[i].distance_to(points[i + 1])
		var half: float = float(spec["width"]) * 0.5
		for i: int in range(points.size() - 1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			var lo: Vector2 = a.min(b) - Vector2.ONE * half
			var hi: Vector2 = a.max(b) + Vector2.ONE * half
			for gy: int in range(maxi(floori(lo.y / RELIEF_STEP) - y0, 0), mini(ceili(hi.y / RELIEF_STEP) - y0, ny - 1) + 1):
				for gx: int in range(maxi(floori(lo.x / RELIEF_STEP) - x0, 0), mini(ceili(hi.x / RELIEF_STEP) - x0, nx - 1) + 1):
					var point := Vector2((gx + x0) * RELIEF_STEP, (gy + y0) * RELIEF_STEP)
					var ab: Vector2 = b - a
					var t: float = clampf((point - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
					var foot: Vector2 = a + ab * t
					var h: float = ridge_height(spec, point.distance_to(foot), starts[i] + ab.length() * t, total, point)
					var index: int = gy * nx + gx
					if h > heights[index]:
						heights[index] = h
						fulls[index] = float(spec["height"])
						snows[index] = float(spec["snow"])
	var mesh := MeshArrays.new()
	var vertex_of: Dictionary[int, int] = {}
	for gy: int in range(ny - 1):
		for gx: int in range(nx - 1):
			var corners: Array[int] = [gy * nx + gx, gy * nx + gx + 1, (gy + 1) * nx + gx + 1, (gy + 1) * nx + gx]
			var raised: bool = false
			for index: int in corners:
				raised = raised or heights[index] > 0.5
			if not raised:
				continue
			var ids: Array[int] = []
			for index: int in corners:
				if not vertex_of.has(index):
					var cx: int = index % nx
					var cy: int = index / nx
					var h: float = heights[index]
					var east: float = heights[cy * nx + mini(cx + 1, nx - 1)] - heights[cy * nx + maxi(cx - 1, 0)]
					var north: float = heights[mini(cy + 1, ny - 1) * nx + cx] - heights[maxi(cy - 1, 0) * nx + cx]
					var span: float = 2.0 * RELIEF_STEP * ROOM
					# World Z runs south, so the slope northwards tilts the normal towards -Z's opposite.
					var normal := Vector3(-east / span, 1.0, north / span).normalized()
					var full: float = maxf(fulls[index], 1.0)
					var color := MOUNTAIN_COLOR
					color.a = snows[index]
					vertex_of[index] = mesh.vertex(Vector3((cx + x0) * RELIEF_STEP * ROOM, h, -(cy + y0) * RELIEF_STEP * ROOM),
						normal, color, Vector2.ZERO, Vector2(0.0, full))
				ids.append(vertex_of[index])
			mesh.triangle(ids[0], ids[1], ids[2])
			mesh.triangle(ids[0], ids[2], ids[3])
	return mesh.arrays() if mesh.count() > 0 else []

## A wall along its line in pieces about a room long, some standing near full height with a
## crenellated top and some broken down to stumps, with the gateway left open between two piers.
static func build_wall_line(mesh: MeshArrays, spec: Dictionary) -> void:
	var full: float = float(spec["height"])
	var points: PackedVector2Array = spec["line"]
	var gate: Array = spec.get("gate", [])
	for i: int in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var count: int = maxi(1, ceili(a.distance_to(b)))
		for j: int in range(count):
			var p: Vector2 = a.lerp(b, (j + 0.5) / count)
			var length: float = a.distance_to(b) / count
			if gate.size() == 2 and p.x > float(gate[0]) - length * 0.5 and p.x < float(gate[1]) + length * 0.5:
				continue
			var noise: float = hash01(p.x * 1.7, p.y * 2.3)
			var height: float = full * (0.78 + 0.22 * noise) if noise > 0.42 else full * (0.25 + 0.6 * noise)
			var yaw: float = atan2(-(b.y - a.y), b.x - a.x)
			var cell: Vector2 = p.round()
			add_box(mesh, world_of(p), Vector3(length * ROOM + 0.5, height, 3.0), yaw, WALL_COLOR, cell, full)
			if noise > 0.62:
				add_merlons(mesh, world_of(p), length * ROOM, height, 3.0, yaw, WALL_COLOR, cell, full)
	if gate.size() == 2 and not points.is_empty():
		# The gatehouse: two squat blocks either side of the way in, and the arch's head over it.
		for x: float in [float(gate[0]), float(gate[1])]:
			var pier := Vector2(x, points[0].y)
			add_box(mesh, world_of(pier), Vector3(8.0, full * 1.1, 7.0), 0.0, WALL_COLOR, pier.round(), full)
			add_merlons(mesh, world_of(pier), 8.0, full * 1.1, 7.0, 0.0, WALL_COLOR, pier.round(), full)
		var middle := Vector2((float(gate[0]) + float(gate[1])) * 0.5, points[0].y)
		var span: float = (float(gate[1]) - float(gate[0])) * ROOM
		add_box(mesh, world_of(middle) + Vector3(0, full * 0.7, 0), Vector3(span, full * 0.3, 6.0), 0.0, WALL_COLOR, middle.round(), full)

## The ruined city: a wall along every edge of its outdoor city cells, broken in the ruined west
## and standing in the rebuilt east, with the shells of houses among them and roofed houses in
## the east. Low and broad, not towers.
static func build_city(mesh: MeshArrays, spec: Dictionary) -> void:
	var full: float = float(spec["height"])
	var rebuilt_from: float = float(spec.get("rebuilt_from_x", INF))
	var cells: Dictionary[Vector2i, bool] = {}
	for point: Vector2 in spec["cells"]:
		cells[Vector2i(point.round())] = true
	var sides: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for cell: Vector2i in cells:
		var here := Vector2(cell)
		var rebuilt: bool = here.x >= rebuilt_from
		var edge: bool = false
		for side: Vector2i in sides:
			if cells.has(cell + side):
				continue
			edge = true
			var noise: float = hash01(here.x * 3.1 + side.x, here.y * 1.3 + side.y * 7.0)
			var broken: float = 0.12 if rebuilt else 0.4
			var height: float = full * (0.75 + 0.25 * noise) if noise > broken else full * (0.2 + 0.4 * noise)
			var along := Vector2(absf(side.y), absf(side.x))
			var at: Vector2 = here + Vector2(side) * 0.47
			var size := Vector3(ROOM + 2.0, height, 2.4) if along.x > 0.5 else Vector3(2.4, height, ROOM + 2.0)
			add_box(mesh, world_of(at), size, 0.0, STONE_COLOR, here, full)
		if edge:
			continue
		var pick: float = hash01(here.x * 5.3, here.y * 9.1)
		if pick > 0.4:
			continue
		var offset := Vector2(hash01(here.x, here.y * 2.0) - 0.5, hash01(here.x * 2.0, here.y) - 0.5) * 0.3
		var centre: Vector3 = world_of(here + offset)
		if rebuilt:
			var height: float = full * (0.5 + 0.2 * pick)
			add_box(mesh, centre, Vector3(9.0, height, 8.0), 0.0, STONE_COLOR, here, full)
			add_box(mesh, centre + Vector3(0, height, 0), Vector3(10.0, 1.6, 9.0), 0.0, ROOF_COLOR, here, full)
		else:
			# The shell of a house: two walls meeting at a corner, open to the sky.
			var height: float = full * (0.3 + 0.4 * pick)
			add_box(mesh, centre + Vector3(0, 0, -3.5), Vector3(9.0, height, 1.6), 0.0, STONE_COLOR, here, full)
			add_box(mesh, centre + Vector3(-3.7, 0, 0), Vector3(1.6, height * 0.8, 8.0), 0.0, STONE_COLOR, here, full)

## The castle, whole: a square keep over its tower's rooms, a hall over the great hall, both
## crenellated, inside an unbroken curtain wall around the castle's cells.
static func build_keep(mesh: MeshArrays, spec: Dictionary) -> void:
	var full: float = float(spec["height"])
	var box: Rect2 = spec.get("box", Rect2(Vector2(199, -16), Vector2(4, 8)))
	var tower := Vector2(box.position.x + 1.0, box.end.y - 2.0)
	var hall := Vector2(box.position.x + 2.5, box.position.y + 1.5)
	add_box(mesh, world_of(tower), Vector3(34.0, full, 34.0), 0.0, KEEP_COLOR, tower.round(), full)
	add_merlons(mesh, world_of(tower) + Vector3(0, 0, 16.0), 34.0, full, 2.0, 0.0, KEEP_COLOR, tower.round(), full)
	add_merlons(mesh, world_of(tower) - Vector3(0, 0, 16.0), 34.0, full, 2.0, 0.0, KEEP_COLOR, tower.round(), full)
	add_merlons(mesh, world_of(tower) + Vector3(16.0, 0, 0), 34.0, full, 2.0, PI * 0.5, KEEP_COLOR, tower.round(), full)
	add_merlons(mesh, world_of(tower) - Vector3(16.0, 0, 0), 34.0, full, 2.0, PI * 0.5, KEEP_COLOR, tower.round(), full)
	var hall_height: float = full * 0.55
	add_box(mesh, world_of(hall), Vector3(46.0, hall_height, 34.0), 0.0, KEEP_COLOR, hall.round(), full)
	add_prism(mesh, world_of(hall) + Vector3(0, hall_height, 0), Vector3(48.0, full * 0.2, 36.0), ROOF_COLOR, hall.round(), full)
	var corners: Array[Vector2] = [box.position - Vector2.ONE * 0.5, Vector2(box.end.x + 0.5, box.position.y - 0.5),
		box.end + Vector2.ONE * 0.5, Vector2(box.position.x - 0.5, box.end.y + 0.5)]
	for i: int in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var count: int = maxi(1, roundi(a.distance_to(b)))
		for j: int in range(count):
			var p: Vector2 = a.lerp(b, (j + 0.5) / count)
			var length: float = a.distance_to(b) / count * ROOM + 0.6
			var yaw: float = atan2(-(b.y - a.y), b.x - a.x)
			add_box(mesh, world_of(p), Vector3(length, full * 0.36, 3.0), yaw, KEEP_COLOR, p.round(), full)
			add_merlons(mesh, world_of(p), length, full * 0.36, 3.0, yaw, KEEP_COLOR, p.round(), full)

## A box standing on the ground at `centre`, `size` wide, tall and deep, turned by `yaw` about the
## vertical; `cell` is the map cell it collapses with, `full` its part's full height.
static func add_box(mesh: MeshArrays, centre: Vector3, size: Vector3, yaw: float, color: Color, cell: Vector2, full: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var hx: Vector3 = turn.x * size.x * 0.5
	var hz: Vector3 = turn.z * size.z * 0.5
	var up := Vector3(0, size.y, 0)
	var bottom := Vector3(centre.x, centre.y - 0.6, centre.z)
	var c: Array[Vector3] = [bottom - hx - hz, bottom + hx - hz, bottom + hx + hz, bottom - hx + hz]
	var anchor: Vector2 = Vector2(world_of(cell).x, world_of(cell).z)
	# The four sides, then the top.
	for i: int in range(4):
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var normal: Vector3 = (a + b) * 0.5 - bottom
		normal.y = 0.0
		mesh.quad([a, b, b + up + Vector3(0, 0.6, 0), a + up + Vector3(0, 0.6, 0)], normal.normalized(), color, anchor, full)
	var lift := up + Vector3(0, 0.6, 0)
	mesh.quad([c[0] + lift, c[1] + lift, c[2] + lift, c[3] + lift], Vector3.UP, color, anchor, full)

## Crenellations along the top of a wall `length` long: a merlon every few units.
static func add_merlons(mesh: MeshArrays, centre: Vector3, length: float, height: float, depth: float, yaw: float, color: Color, cell: Vector2, full: float) -> void:
	var count: int = maxi(1, floori(length / 5.0))
	var turn := Basis(Vector3.UP, yaw)
	for k: int in range(count):
		var along: float = (k + 0.5) / count * length - length * 0.5
		add_box(mesh, centre + turn.x * along + Vector3(0, height + 0.6, 0), Vector3(2.2, 1.6, depth), yaw, color, cell, full)

## A pitched roof over a hall, its ridge running along X.
static func add_prism(mesh: MeshArrays, base: Vector3, size: Vector3, color: Color, cell: Vector2, full: float) -> void:
	var hx: float = size.x * 0.5
	var hz: float = size.z * 0.5
	var anchor: Vector2 = Vector2(world_of(cell).x, world_of(cell).z)
	color.a = 0.0
	var top_a := base + Vector3(-hx, size.y, 0)
	var top_b := base + Vector3(hx, size.y, 0)
	mesh.quad([base + Vector3(-hx, 0, -hz), base + Vector3(hx, 0, -hz), top_b, top_a], Vector3(0, 1, -1).normalized(), color, anchor, full)
	mesh.quad([base + Vector3(hx, 0, hz), base + Vector3(-hx, 0, hz), top_a, top_b], Vector3(0, 1, 1).normalized(), color, anchor, full)
	var n: int = mesh.vertex(base + Vector3(-hx, 0, -hz), Vector3.LEFT, color, anchor, Vector2(1.0, full))
	mesh.triangle(n, mesh.vertex(base + Vector3(-hx, 0, hz), Vector3.LEFT, color, anchor, Vector2(1.0, full)), mesh.vertex(top_a, Vector3.LEFT, color, anchor, Vector2(1.0, full)))
	n = mesh.vertex(base + Vector3(hx, 0, -hz), Vector3.RIGHT, color, anchor, Vector2(1.0, full))
	mesh.triangle(n, mesh.vertex(base + Vector3(hx, 0, hz), Vector3.RIGHT, color, anchor, Vector2(1.0, full)), mesh.vertex(top_b, Vector3.RIGHT, color, anchor, Vector2(1.0, full)))

## The arrays of one mesh as it is built: positions, normals, colours, and in UV and UV2 what the
## shader needs (see horizon_relief.gdshader).
class MeshArrays:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()

	func count() -> int:
		return indices.size()

	func vertex(position: Vector3, normal: Vector3, color: Color, uv: Vector2, uv2: Vector2) -> int:
		positions.append(position)
		normals.append(normal)
		colors.append(color)
		uvs.append(uv)
		uv2s.append(uv2)
		return positions.size() - 1

	func triangle(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	## A landmark's flat quad: every vertex carries the cell it collapses with and its full height.
	func quad(corners: Array[Vector3], normal: Vector3, color: Color, anchor: Vector2, full: float) -> void:
		# No snow on stone: the colour's alpha is the snow line, and landmarks have none.
		var stone := Color(color.r, color.g, color.b, 0.0)
		var first: int = positions.size()
		for corner: Vector3 in corners:
			vertex(corner, normal, stone, anchor, Vector2(1.0, full))
		triangle(first, first + 1, first + 2)
		triangle(first, first + 2, first + 3)

	func arrays() -> Array:
		var result: Array = []
		result.resize(Mesh.ARRAY_MAX)
		result[Mesh.ARRAY_VERTEX] = positions
		result[Mesh.ARRAY_NORMAL] = normals
		result[Mesh.ARRAY_COLOR] = colors
		result[Mesh.ARRAY_TEX_UV] = uvs
		result[Mesh.ARRAY_TEX_UV2] = uv2s
		result[Mesh.ARRAY_INDEX] = indices
		return result
