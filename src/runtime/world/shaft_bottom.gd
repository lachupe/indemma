class_name ShaftBottom
extends WindowHook

const STEP: float = 2.0
const ICE_STEP: float = 1.0
const ICE_EDGE: float = 7.0
const DOWN: float = 3.0
const INSET: float = 0.6
const WANDER: float = 0.5
const GLOW_REACH: float = 48.0
const BODY_OVER: float = 0.5
const ICE_DIM := Color(0.07, 0.11, 0.15)
const ICE_LIT := Color(0.40, 0.57, 0.68)
const ROCK_DIM := Color(0.055, 0.062, 0.074)
const ROCK_LIT := Color(0.24, 0.31, 0.37)

var _key: String = ""
var _asked: Array = []
var _stands: bool = false

static func shaft_ends(layout: MapLayout, frame: StringName) -> Dictionary[Vector2i, Vector2]:
	var ends: Dictionary[Vector2i, Vector2] = {}
	var falls: Dictionary[String, Array] = {}
	var floors: Dictionary[Vector3i, bool] = {}
	StoreyRead.falls_and_floors(layout, frame, falls, floors)
	var heights: Dictionary[Vector3i, float] = {}
	for cell: Vector3i in floors:
		heights[cell] = StoreyRead.floor_height(layout, frame, cell)
	var bottoms: Dictionary[Vector2i, float] = joined_bottoms(falls.values(), heights)
	for id: String in falls:
		for cell: Vector3i in falls[id]:
			var plan := Vector2i(cell.x, cell.y)
			if bottoms.has(plan):
				ends[plan] = Vector2(maxf(ends.get(plan, Vector2(-INF, 0.0)).x, layout.ground.stand_height(id)), bottoms[plan])
	return ends

static func joined_bottoms(falls: Array, heights: Dictionary[Vector3i, float]) -> Dictionary[Vector2i, float]:
	var lowest: Dictionary[Vector2i, int] = {}
	for cells: Array in falls:
		for cell: Vector3i in cells:
			var plan := Vector2i(cell.x, cell.y)
			lowest[plan] = mini(lowest.get(plan, cell.z), cell.z)
	var caught: Dictionary[Vector2i, Vector2] = {}
	for cell: Vector3i in heights:
		var plan := Vector2i(cell.x, cell.y)
		if lowest.has(plan) and cell.z < lowest[plan] and heights[cell] < INF and (not caught.has(plan) or cell.z > caught[plan].x):
			caught[plan] = Vector2(cell.z, heights[cell])
	var bottoms: Dictionary[Vector2i, float] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	for start: Vector2i in lowest:
		if seen.has(start):
			continue
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var deepest: float = INF
		var next: int = 0
		while next < group.size():
			var plan: Vector2i = group[next]
			next += 1
			if caught.has(plan):
				deepest = minf(deepest, caught[plan].y)
			for step: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				if lowest.has(plan + step) and not seen.has(plan + step):
					seen[plan + step] = true
					group.append(plan + step)
		for plan: Vector2i in group:
			if deepest < INF and not caught.has(plan):
				bottoms[plan] = deepest
	return bottoms

static func warm_drawn() -> Array[Dictionary]:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
	tool.set_uv(Vector2.ZERO)
	for at: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]:
		tool.set_color(ROCK_LIT)
		tool.add_vertex(at)
	var piece := MeshInstance3D.new()
	piece.mesh = GpuReadback.made(tool)
	piece.material_override = CaveLight.lost_face()
	return [{"piece": piece}]

func _init() -> void:
	name = "ShaftBottom"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"world.shaft_bottom")
	if attached != null:
		follow(attached)
	FrameBudget.end(&"world.shaft_bottom")

func follow(window: MapWindow) -> void:
	var catalogue: MapCatalogue = window.catalogue
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(window.current):
		visible = false
		return
	var layout: MapLayout = catalogue.layout
	var asked: Array = [catalogue.get_instance_id(), layout.get_instance_id(), layout.version, window.current, window.active_frame, window.origin]
	if asked != _asked:
		_asked = asked
		_stands = ask(window, layout)
	visible = _stands and window.details_shown

func ask(window: MapWindow, layout: MapLayout) -> bool:
	if layout.frame_of(window.current) != window.active_frame or not StoreyRead.below_shown(layout, window.active_frame):
		return false
	var ends: Dictionary[Vector2i, Vector2] = shaft_ends(layout, window.active_frame)
	var body: float = layout.ground.stand_height(window.current)
	var open: Dictionary[Vector2i, Vector2] = {}
	for cell: Vector2i in ends:
		if body > ends[cell].y + BODY_OVER:
			open[cell] = Vector2(minf(ends[cell].x, body), ends[cell].y)
	if open.is_empty():
		return false
	var key: String = "%s|%s|%s" % [window.active_frame, window.origin, open]
	if key != _key:
		_key = key
		build(layout, window.active_frame, open, window.origin)
	return true

func build(layout: MapLayout, frame: StringName, open: Dictionary[Vector2i, Vector2], origin: Vector3i) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var noise := FastNoiseLite.new()
	noise.seed = 60221
	noise.frequency = 0.11
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
	tool.set_uv(Vector2.ZERO)
	for cell: Vector2i in open:
		var middle: Vector3 = ChimneyShaft.in_window(Vector2(cell), 0.0, origin)
		var walled: Array[Vector3] = []
		for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var beside: Vector2i = cell + side
			if not open.has(beside):
				walled.append(Vector3(side.x, 0.0, -side.y))
				var top: float = minf(open[cell].x, StoreyRead.shaft_side_top(layout, frame, beside, open[cell]))
				add_wall(tool, noise, middle, Vector3(side.x, 0.0, -side.y), top, open[cell].y)
		add_ice(tool, noise, middle, open[cell].y, walled)
	var node := MeshInstance3D.new()
	node.name = "Bottom"
	node.mesh = GpuReadback.made(tool)
	node.material_override = CaveLight.lost_face()
	DrawReach.none(node)
	add_child(node)

static func add_ice(tool: SurfaceTool, noise: FastNoiseLite, middle: Vector3, floor_y: float, walled: Array[Vector3]) -> void:
	var count: int = int(Grid.SIZE / ICE_STEP)
	var half: float = Grid.SIZE * 0.5
	for ix: int in range(count):
		for iz: int in range(count):
			var quad: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				quad.append(Vector3((ix + step.x) * ICE_STEP - half, 0.0, (iz + step.y) * ICE_STEP - half))
			for t: int in [0, 1, 2, 0, 2, 3]:
				var at: Vector3 = middle + quad[t] + Vector3.UP * floor_y
				tool.set_color(ICE_DIM.lerp(ICE_LIT, ice_light(noise, at, quad[t], half, walled)))
				tool.add_vertex(at)

static func ice_light(noise: FastNoiseLite, at: Vector3, local: Vector3, half: float, walled: Array[Vector3]) -> float:
	var light: float = 1.0
	for out: Vector3 in walled:
		light *= smoothstep(0.0, ICE_EDGE, half - local.dot(out) + 2.0 * noise.get_noise_2d(at.x * 2.0, at.z * 2.0))
	var vein: float = 1.0 - absf(noise.get_noise_2d(at.x * 4.0 + 90.0, at.z * 4.0))
	return clampf(light * (0.35 + 0.65 * pow(vein, 4.0)), 0.0, 1.0)

static func add_wall(tool: SurfaceTool, noise: FastNoiseLite, middle: Vector3, out: Vector3, top: float, foot: float) -> void:
	if top - foot < STEP:
		return
	var along := Vector3(-out.z, 0.0, out.x)
	var columns: int = int(Grid.SIZE / STEP)
	var rows: int = ceili((top - foot) / DOWN)
	for c: int in range(columns):
		for r: int in range(rows):
			var quad: Array[Vector3] = []
			for pair: Vector2i in [Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c + 1, r + 1), Vector2i(c, r + 1)]:
				var at: Vector3 = middle + out * Grid.SIZE * 0.5 + along * (pair.x * STEP - Grid.SIZE * 0.5)
				at.y = lerpf(top, foot, float(pair.y) / rows)
				quad.append(at - out * (INSET + WANDER * noise.get_noise_3d(at.x * 3.0, at.y * 3.0, at.z * 3.0)))
			for t: int in [0, 1, 2, 0, 2, 3]:
				var near: float = clampf(1.0 - (quad[t].y - foot) / GLOW_REACH, 0.0, 1.0)
				var grain: float = 0.85 + 0.7 * noise.get_noise_3d(quad[t].x * 5.0, quad[t].y * 5.0, quad[t].z * 5.0)
				tool.set_color(ROCK_DIM.lerp(ROCK_LIT, pow(near, 1.6)) * grain)
				tool.add_vertex(quad[t])
