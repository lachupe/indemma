class_name SmallTown
extends RefCounted

const HOUSE: int = 0
const HOME: int = 1
const OPEN: int = 2
const EDGE: float = 0.6
const APRON: float = 5.0
const DOORSTEP: float = 2.0
const STEP: float = 8.0
const SWEEPS: int = 40
const EASE: float = 1.7
const STEEP: float = 1.4
const RISE: float = 4.0
const FINEST: float = 1.1
const WIDEST: float = 14.0
const LIFT: float = 0.03
const SUNK: float = -0.03
const LIP: float = 3.6
const CREST: float = 1.6
const VERGE: float = 10.0
const CORE: float = 3.0
const EDGE_CLIP: float = -0.015
const WORN: float = 0.5
const ROAD_RAISE: float = 0.006
const ROAD_LAYER: float = 0.0004
const ROAD_STEP: float = 4.0
const CURVE: float = 6.0
const CURVE_STEPS: int = 4
const STREET: float = 2.8
const HIGH_STREET: float = 4.0
const GATE_SHARE: float = 0.5
const FACE: float = 6.0
const DETAIL_REACH: float = 30.0
const LEAF_STOP: float = 1.5
const DIKE_WIDTH: float = 0.4
const DIKE_OFF: float = 0.25
const DIKE_RAISE: float = 0.01
const DIKE_GRID: float = 2.0
const DIKE_GATE_GAP: float = 0.2
const DIKE_EARTH := Color(0.40, 0.46, 0.25)
const TURF := Color("6e7c43")
const FLECK := Color("7d8a4c")
const GRASS_CELL: float = 1.5
const ROOMY: float = 0.15
const EAVES: float = 1.7
const HOME_STONE := Color("85807a")
const HOME_RIM := Color("b8b1a2")
const HOME_LIGHT := Color("f2cc73")
const HOME_DOORS: Array[Color] = [Color("40603a"), Color("36506a"), Color("6e3b2c")]
const PAVING: Array[String] = ["rubble", "a39a8c"]
const SAME_WINDOW: float = 0.6
const PAVED: Array[String] = ["CITY", "ROAD"]


class Plot:
	extends RefCounted

	var id: String
	var kind: int
	var floor: float
	var rect: Rect2
	var frame: StringName
	var out := Vector2.ZERO

	func clashes(other: Plot) -> bool:
		return other.rect.grow(-0.1).intersects(rect) and not in_street(other) and not other.in_street(self)

	func in_street(other: Plot) -> bool:
		return kind == HOUSE and other.kind == OPEN and frame != other.frame and other.rect.grow(0.1).encloses(rect)

	func along(at: Vector2) -> Vector2:
		var side := Vector2(out.y, out.x)
		var from := at - rect.get_center()
		return Vector2(0.5 - from.dot(out) / absf(rect.size.dot(out)), 2.0 * from.dot(side) / absf(rect.size.dot(side)))


class Road:
	extends RefCounted

	var points := PackedVector2Array()
	var width: float
	var paved: bool


class Mouth:
	extends RefCounted

	var side: int
	var across: float
	var half_far: float
	var half_near: float
	var far: float
	var near: float


class Plan:
	extends RefCounted

	var town: SmallTown
	var map: MapCatalogue
	var row: Dictionary
	var form: Form
	var windows: HouseKitCrown.Panes
	var detail: Form
	var drawn: ArrayMesh
	var drawn_detail: ArrayMesh
	var task: int = -1
	var waiting: Array[Callable] = []

	func make() -> void:
		var space := TypedRead.text(row, "space")
		town = SmallTown.new(map, row, HouseKitCrown.town_plans(map, space))
		town.settle()
		form = town.form()
		detail = town.fine
		windows = town.panes()

	func start() -> void:
		var own := self
		task = Workers.start(func() -> void:
			own.make()
			(func() -> void: own.finish()).call_deferred(), null, false, "SmallTown plan")
		Workers.owe(task)

	func finish() -> void:
		if task >= 0:
			Workers.wait(task)
			Workers.forget(task)
			task = -1
		town = null
		for draw: Callable in waiting:
			if draw.is_valid():
				draw.call()
		waiting.clear()

	func ready() -> bool:
		return task < 0 and form != null or drawn != null

	func fill(holder: Node3D) -> void:
		if drawn == null:
			if form.vertices.is_empty():
				return
			drawn = form.mesh()
			form = null
			if detail != null and not detail.vertices.is_empty():
				drawn_detail = detail.mesh()
			detail = null
		var body := MeshInstance3D.new()
		body.name = "Town"
		body.mesh = drawn
		body.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
		body.set_meta("opaque_material", body.material_override)
		DrawReach.cast(body)
		holder.add_child(body)
		if drawn_detail != null:
			var fine := MeshInstance3D.new()
			fine.name = "TownDetail"
			fine.mesh = drawn_detail
			fine.material_override = body.material_override
			DrawReach.cast(fine)
			DrawReach.within(fine, DETAIL_REACH)
			holder.add_child(fine)
		if not windows.poses.is_empty():
			var panes := windows.node()
			DrawReach.within(panes, DETAIL_REACH)
			holder.add_child(panes)


class Form:
	extends RefCounted

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()

	func fan(corners: PackedVector3Array, colour: Color) -> void:
		for i: int in range(1, corners.size() - 1):
			var normal := (corners[i] - corners[0]).cross(corners[i + 1] - corners[0]).normalized()
			for corner: Vector3 in [corners[0], corners[i + 1], corners[i]]:
				point(corner, normal, colour)

	func point(at: Vector3, normal: Vector3, colour: Color) -> void:
		vertices.append(at)
		normals.append(normal)
		colours.append(colour)

	func mesh() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		var made := ArrayMesh.new()
		GpuReadback.add_shown(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made


var catalogue: MapCatalogue
var space: StringName
var crowns: Dictionary
var grow: float = 0.0
var plots: Array[Plot] = []
var held: Dictionary[String, Plot] = {}
var roads: Array[Road] = []
var mouths: Array[Mouth] = []
var scale: float = 0.0
var base: float = 0.0
var rim: Rect2
var heart: Vector2
var field := PackedFloat32Array()
var across: int = 0
var down: int = 0
var ring: Dictionary = {}
var fine := Form.new()
var verges := PackedVector2Array()
var gate_width: float = 0.0
var dike := {}


static func drawable(map: MapCatalogue, row: Dictionary) -> bool:
	if map == null:
		return false
	var key := "small_drawable " + TypedRead.text(row, "id")
	var kept: Variant = map.derived_get(BuildingIndex.PLANS, key)
	if kept is bool:
		var known: bool = kept
		return known
	var found := HouseKitCrown.small_drawable(map, TypedRead.text(row, "space"))
	map.derived_set(BuildingIndex.PLANS, key, found)
	return found


static func plan_of(map: MapCatalogue, row: Dictionary) -> Plan:
	var key := "small_town " + TypedRead.text(row, "id")
	var kept: Variant = map.derived_get(BuildingIndex.PLANS, key)
	if kept is Plan:
		var known: Plan = kept
		return known
	var made := Plan.new()
	made.map = map
	made.row = row
	map.derived_set(BuildingIndex.PLANS, key, made)
	return made


static func stand(map: MapCatalogue, row: Dictionary, room: MapRoomView = null) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Settlement"
	var plan := plan_of(map, row)
	if not plan.ready() and room != null and room.queue_prop.is_valid():
		plan.waiting.append(room.queue_prop.bind(SmallTown.arrive.bind(holder.get_instance_id(), plan)))
		if plan.task < 0:
			plan.start()
		return holder
	if not plan.ready():
		if plan.task < 0:
			plan.make()
		plan.finish()
	plan.fill(holder)
	return holder


static func warm_drawn() -> Array[Dictionary]:
	var plan := Plan.new()
	plan.form = Form.new()
	plan.form.fan(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD]), TURF)
	plan.windows = HouseKitCrown.Panes.new("", false)
	plan.windows.add(Transform3D.IDENTITY, {})
	var holder := Node3D.new()
	plan.fill(holder)
	return [{"piece": holder}]


static func arrive(room: MapRoomView, id: int, plan: Plan) -> bool:
	var holder := instance_from_id(id) as Node3D
	if holder == null or not room.is_ancestor_of(holder) or holder.is_queued_for_deletion() or holder.get_child_count() > 0:
		return false
	plan.fill(holder)
	MaterialLibrary.keep_under(holder)
	return true


func _init(map: MapCatalogue, row: Dictionary, plans: Dictionary) -> void:
	catalogue = map
	space = TypedRead.text(row, "space")
	crowns = plans
	ring = SmallRing.of(space)
	gate_width = TypedRead.num(TypedRead.dict(row, "enclosure"), "gate_width")
	grow = TypedRead.num(row, "grow")
	dike = {"ditch": TypedRead.dict(row, "ditch"), "enclosure": TypedRead.dict(row, "enclosure")}
	read_plots()
	if held.is_empty():
		return
	seat(row)
	lay_roads(row)
	lay_verges()


func settle() -> void:
	if not held.is_empty():
		relax()


func candidates() -> Array[String]:
	var layout := catalogue.layout
	var found := SpaceRead.members_of(layout, space)
	for anchor: String in crowns:
		for room: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			if not found.has(room) and layout.room_table.has(room):
				found.append(room)
	return found


func read_plots() -> void:
	var layout := catalogue.layout
	var owned := {}
	for anchor: String in crowns:
		for room: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			owned[room] = anchor
	var found: Array[Plot] = []
	for id: String in candidates():
		var frame := layout.frame_of(id)
		if frame != space and not (owned.has(id) and SpaceRead.within(layout, frame, space)):
			continue
		if not catalogue.room_table.has(id) or layout.cell_of(id).z != 0:
			continue
		var sky := BakedRooms.sky(catalogue, id)
		var ways := BuildingIndex.hillside_ways(catalogue, id)
		if ways.is_empty() and not owned.has(id) and sky != BakedRooms.OPEN:
			continue
		var pose := RectIndex.room_transform(layout, id, space)
		var shrunk := 1.0 if frame == space else RectIndex.frame_in(layout, frame, space).basis.get_scale().x
		var size := layout.dims_of(id) * Grid.SIZE * shrunk
		var plot := Plot.new()
		plot.id = id
		plot.frame = frame
		plot.floor = pose.origin.y
		plot.rect = Rect2(Vector2(pose.origin.x, pose.origin.z) - size * 0.5, size)
		plot.kind = HOME if not ways.is_empty() else HOUSE if owned.has(id) else OPEN
		if plot.kind == HOME:
			var way := BuildingIndex.front_of({"ways": ways}, [RectIndex.authored_cell(layout, id)])
			var step := Grid.OFFSETS[TypedRead.int_val(way[1])]
			plot.out = Vector2(step.x, -step.y)
		found.append(plot)
	found.sort_custom(func(a: Plot, b: Plot) -> bool: return a.floor < b.floor if a.floor != b.floor else int(a.id) < int(b.id))
	for plot: Plot in found:
		if not plots.any(plot.clashes):
			plots.append(plot)
			held[plot.id] = plot


func padded(plot: Plot) -> Rect2:
	return plot.rect.grow(EAVES) if grow > 1.0 and plot.kind == HOUSE else plot.rect


func crop_start(axis: int, first: float, window: float) -> float:
	var starts: Array[float] = [first]
	for plot: Plot in plots:
		starts.append(padded(plot).position[axis])
	var best := first
	var most := -1.0
	for start: float in starts:
		var score := 0.0
		for plot: Plot in plots:
			if padded(plot).position[axis] >= start - 0.01 and padded(plot).end[axis] <= start + window + 0.01:
				score += plot.rect.get_area() * (ROOMY if plot.kind == OPEN else 1.0)
		if score > most + 0.001:
			most = score
			best = start
	return best


func crop(inner: Vector2) -> void:
	var bounds := padded(plots[0])
	for plot: Plot in plots:
		bounds = bounds.merge(padded(plot))
	var window := inner / (minf(inner.x / bounds.size.x, inner.y / bounds.size.y) * grow)
	var low := bounds.position
	for axis: int in 2:
		if bounds.size[axis] > window[axis]:
			low[axis] = crop_start(axis, bounds.position[axis], window[axis])
	var keep := Rect2(low, window).grow(0.01)
	var lost: Dictionary[String, bool] = {}
	for plot: Plot in plots:
		if not keep.encloses(padded(plot)):
			lost[plot.id] = true
	for anchor: String in crowns:
		var rooms := TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms")
		if rooms.any(func(room: String) -> bool: return lost.has(room)):
			for room: String in rooms:
				lost[room] = true
	var kept: Array[Plot] = []
	for plot: Plot in plots:
		if not lost.has(plot.id):
			kept.append(plot)
	if kept.is_empty():
		return
	plots = kept
	held.clear()
	for plot: Plot in plots:
		held[plot.id] = plot


func seat(row: Dictionary) -> void:
	var enclosure := TypedRead.dict(row, "enclosure")
	var lines_of := TypedRead.dict(enclosure, "lines")
	var face := TypedRead.num(enclosure, "thick") * 0.5
	var low := Vector2(face - TypedRead.num(lines_of, "west"), face - TypedRead.num(lines_of, "north"))
	var high := Vector2(TypedRead.num(lines_of, "east") - face, TypedRead.num(lines_of, "south") - face)
	var inner := high - low
	if grow > 1.0:
		crop(inner)
	var bounds := padded(plots[0])
	if not ring.is_empty():
		bounds = bounds.merge(SmallRing.bounds(ring))
	base = plots[0].floor
	for plot: Plot in plots:
		bounds = bounds.merge(padded(plot))
		base = minf(base, plot.floor)
	scale = minf(inner.x / bounds.size.x, inner.y / bounds.size.y)
	rim = Rect2(bounds.get_center() - inner * 0.5 / scale, inner / scale)
	heart = rim.position - low / scale


func stand_at(floor: float, over: float = 0.0) -> float:
	return (floor - base) * scale * RISE + over * scale * STEEP + LIFT


func at(x: float, y: float, z: float) -> Vector3:
	return Vector3((x - heart.x) * scale, y, (z - heart.y) * scale)


func relax() -> void:
	across = ceili(rim.size.x / STEP)
	down = ceili(rim.size.y / STEP)
	var wide := across + 1
	var pitch := rim.size / Vector2(across, down)
	field.resize(wide * (down + 1))
	field.fill(SUNK)
	var sums := PackedFloat32Array()
	var counts := PackedInt32Array()
	sums.resize(field.size())
	counts.resize(field.size())
	for plot: Plot in plots:
		var low := ((plot.rect.position - rim.position) / pitch).ceil()
		var high := ((plot.rect.end - rim.position) / pitch).floor()
		for j: int in range(maxi(int(low.y), 1), mini(int(high.y), down - 1) + 1):
			for i: int in range(maxi(int(low.x), 1), mini(int(high.x), across - 1) + 1):
				var behind := plot.kind == HOME and plot.along(rim.position + pitch * Vector2(i, j)).x > 0.5
				sums[j * wide + i] += stand_at(plot.floor, LIP if behind else 0.0)
				counts[j * wide + i] += 1
	var free := PackedInt32Array()
	for j: int in range(1, down):
		for i: int in range(1, across):
			var node := j * wide + i
			if counts[node] > 0:
				field[node] = sums[node] / counts[node]
			else:
				free.append(node)
	for sweep: int in SWEEPS:
		for i: int in range(1, across):
			field[i] = field[wide + i]
		for node: int in free:
			var mean := (field[node - 1] + field[node + 1] + field[node - wide] + field[node + wide]) * 0.25
			field[node] += (mean - field[node]) * EASE
	for i: int in range(1, across):
		field[i] = field[wide + i]


func lay(x: float, z: float) -> float:
	var u := clampf((x - rim.position.x) / rim.size.x, 0.0, 1.0) * across
	var v := clampf((z - rim.position.y) / rim.size.y, 0.0, 1.0) * down
	var i := mini(int(u), across - 1)
	var j := mini(int(v), down - 1)
	var node := j * (across + 1) + i
	var near := lerpf(field[node], field[node + 1], u - i)
	var far := lerpf(field[node + across + 1], field[node + across + 2], u - i)
	return lerpf(near, far, v - j)


func dome(plot: Plot, point: Vector2) -> float:
	var on := plot.along(point)
	return (LIP + CREST * sin(PI * on.x)) * (1.0 - 0.7 * pow(on.y, 4.0))


func lay_road(path: Array[Vector2], width: float, paved: bool) -> void:
	var road := Road.new()
	road.points = PackedVector2Array(path)
	road.width = width
	road.paved = paved
	roads.append(road)


func joined_root(links: Dictionary[String, String], id: String) -> String:
	var root := id
	while links.has(root):
		root = links[root]
	return root


func lay_roads(row: Dictionary) -> void:
	var links: Dictionary[String, String] = {}
	var degree: Dictionary[String, int] = {}
	var all: Array[PackedStringArray] = []
	for plot: Plot in plots:
		if plot.kind != OPEN:
			continue
		for direction: String in Grid.SIDES:
			for far: String in catalogue.room_table.leads(plot.id, direction):
				if not held.has(far) or held[far].kind != OPEN or int(far) <= int(plot.id) or covered_way(plot.id, far):
					continue
				all.append(PackedStringArray([plot.id, far]))
				degree[plot.id] = (degree[plot.id] if degree.has(plot.id) else 0) + 1
				degree[far] = (degree[far] if degree.has(far) else 0) + 1
	var chosen: Array[PackedStringArray] = []
	for pair: PackedStringArray in all:
		var low := joined_root(links, pair[0])
		var high := joined_root(links, pair[1])
		if low != high:
			links[low] = high
			chosen.append(pair)
	var entries: Dictionary[String, bool] = {}
	for gate: Dictionary in gates_of(TypedRead.dict(row, "enclosure")):
		var near := entry_of(TypedRead.text(gate, "room"))
		if near == null and gate.has("point"):
			var spot: Vector2 = gate["point"]
			near = nearest_open(spot)
		if near != null:
			entries[near.id] = true
	var pruned := true
	while pruned:
		pruned = false
		var used: Dictionary[String, int] = {}
		for pair: PackedStringArray in chosen:
			used[pair[0]] = (used[pair[0]] if used.has(pair[0]) else 0) + 1
			used[pair[1]] = (used[pair[1]] if used.has(pair[1]) else 0) + 1
		for pair: PackedStringArray in chosen:
			for end: int in 2:
				var id := pair[end]
				if used[id] == 1 and degree[id] > 1 and not entries.has(id):
					chosen.erase(pair)
					pruned = true
					break
			if pruned:
				break
	for pair: PackedStringArray in chosen:
		var plot := held[pair[0]]
		var other := held[pair[1]]
		var corner := Vector2(other.rect.get_center().x, plot.rect.get_center().y)
		var width := minf(STREET, minf(minf(plot.rect.size.x, plot.rect.size.y), minf(other.rect.size.x, other.rect.size.y)))
		var paved := BakedRooms.word(catalogue, plot.id, "floor_terrain") in PAVED and BakedRooms.word(catalogue, pair[1], "floor_terrain") in PAVED
		lay_road([plot.rect.get_center(), corner, other.rect.get_center()], width, paved)
	var enclosure := TypedRead.dict(row, "enclosure")
	for gate: Dictionary in gates_of(enclosure):
		var side := Grid.SIDES.find(TypedRead.text(gate, "side"))
		if side < 0:
			continue
		var entry := entry_of(TypedRead.text(gate, "room"))
		if entry == null and gate.has("point"):
			var spot: Vector2 = gate["point"]
			entry = nearest_open(spot)
		if entry == null:
			continue
		var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
		var across_gate := Vector2(absf(out.y), absf(out.x))
		var door: Vector2 = bed_door(gate)
		var along: float = (door - heart).dot(across_gate) * scale
		if not gate.has("point"):
			var offset := TypedRead.num(gate, "offset")
			along = offset if out.y != 0.0 else -offset
		var goal := entry.rect.get_center()
		var inside := door - out * minf(10.0, absf((door - goal).dot(out)))
		var turn := inside * out.abs() + goal * across_gate
		var path: Array[Vector2] = [door, inside, turn, goal]
		var shut := gate.has("point") and not TypedRead.text(gate, "leaf").is_empty()
		if shut:
			path = [door - out * LEAF_STOP, inside, turn, goal]
		if gate.has("point") and not TypedRead.flag(gate, "inside"):
			var bed := bed_entry(enclosure, TypedRead.text(gate, "side"), door)
			var reach := door + out * LEAF_STOP if shut else door
			var outer: Array[Vector2] = []
			if bed.is_finite():
				outer = [bed, door * across_gate + bed * out.abs(), reach]
			else:
				var limit := rim.end if out.x + out.y > 0.0 else rim.position
				outer = [door + out * clampf(absf((limit - door).dot(out)) - 0.5, 0.0, VERGE - 1.0), reach]
			if shut:
				lay_road(outer, HIGH_STREET, true)
			else:
				path = outer + path.slice(1)
		lay_road(path, HIGH_STREET, true)
		if gate.has("point"):
			continue
		var line := TypedRead.num(TypedRead.dict(enclosure, "lines"), Grid.SIDES[side])
		var half_gate := TypedRead.num(enclosure, "gate_width") * GATE_SHARE * 0.5
		lay_mouth(side, along, line, absf((door - heart).dot(out)) * scale, half_gate, HIGH_STREET * scale * 0.5)


func bed_door(gate: Dictionary) -> Vector2:
	if gate.has("point"):
		var point: Vector2 = gate["point"]
		return point
	var side := Grid.SIDES.find(TypedRead.text(gate, "side"))
	var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
	var across_gate := Vector2(absf(out.y), absf(out.x))
	var offset := TypedRead.num(gate, "offset")
	var along := offset if out.y != 0.0 else -offset
	var spot := heart + across_gate * along / scale
	var edge := rim.end if out.x + out.y > 0.0 else rim.position
	return edge * out.abs() + spot * across_gate


func bed_entry(enclosure: Dictionary, side: String, door: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	for way: Variant in TypedRead.arr(enclosure, "gates"):
		var row := TypedRead.dict_of(way)
		if TypedRead.text(row, "side") != side:
			continue
		var spot := bed_door(row)
		if not best.is_finite() or spot.distance_to(door) < best.distance_to(door):
			best = spot
	return best


func covered_way(low: String, high: String) -> bool:
	for pair: Variant in TypedRead.arr(ring, "covered_ways"):
		var ends: Array = TypedRead.arr_of(pair)
		if (str(ends[0]) == low and str(ends[1]) == high) or (str(ends[0]) == high and str(ends[1]) == low):
			return true
	return false


func gates_of(enclosure: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var enclosing := false
	for gate: Variant in TypedRead.arr(ring, "gates"):
		var made := TypedRead.dict_of(gate).duplicate()
		made["point"] = SmallRing.point_of(made["at"])
		made["room"] = TypedRead.text(made, "to")
		enclosing = enclosing or not TypedRead.flag(made, "inside")
		found.append(made)
	if not enclosing:
		for gate: Variant in TypedRead.arr(enclosure, "gates"):
			found.append(TypedRead.dict_of(gate))
	return found


func lay_verges() -> void:
	for run: Variant in TypedRead.arr(ring, "runs"):
		var points: Array = TypedRead.arr(TypedRead.dict_of(run), "points")
		for i: int in range(points.size() - 1):
			verges.append(SmallRing.point_of(points[i]))
			verges.append(SmallRing.point_of(points[i + 1]))


func lay_mouth(side: int, across_at: float, far: float, near: float, half_far: float, half_near: float) -> void:
	var mouth := Mouth.new()
	mouth.side = side
	mouth.across = across_at
	mouth.far = far
	mouth.near = near
	mouth.half_far = half_far
	mouth.half_near = half_near
	mouths.append(mouth)


func nearest_open(spot: Vector2) -> Plot:
	var best: Plot = null
	for plot: Plot in plots:
		if plot.kind == OPEN and (best == null or plot.rect.get_center().distance_to(spot) < best.rect.get_center().distance_to(spot)):
			best = plot
	return best


func entry_of(outside: String) -> Plot:
	for plot: Plot in plots:
		for direction: String in Grid.SIDES:
			if plot.kind == OPEN and catalogue.room_table.leads(plot.id, direction).has(outside):
				return plot
	return null


func lines(axis: int) -> PackedFloat32Array:
	var marks := PackedFloat32Array([rim.position[axis], rim.end[axis]])
	for plot: Plot in plots:
		var low := plot.rect.position[axis]
		var high := plot.rect.end[axis]
		if plot.kind == HOUSE:
			marks.append_array([low, high])
		elif plot.kind == HOME:
			marks.append_array([low - EDGE, low + EDGE, lerpf(low, high, 0.25), lerpf(low, high, 0.5), lerpf(low, high, 0.75), high - EDGE, high + EDGE])
	marks.sort()
	var kept := PackedFloat32Array()
	for mark: float in marks:
		if mark < rim.position[axis] or mark > rim.end[axis]:
			continue
		if not kept.is_empty():
			var last := kept[-1]
			if mark - last <= FINEST:
				continue
			var parts := ceili((mark - last) / WIDEST)
			for part: int in range(1, parts):
				kept.append(lerpf(last, mark, float(part) / parts))
		kept.append(mark)
	return kept


static func span(marks: PackedFloat32Array, low: float, high: float) -> Vector2i:
	return Vector2i(marks.bsearch(low - 0.01), marks.bsearch(high + 0.01) - 1)


func heights(xs: PackedFloat32Array, zs: PackedFloat32Array) -> PackedFloat32Array:
	var wide := xs.size()
	var found := PackedFloat32Array()
	var totals := PackedFloat32Array()
	var sums := PackedFloat32Array()
	found.resize(wide * zs.size())
	totals.resize(found.size())
	sums.resize(found.size())
	for j: int in zs.size():
		for i: int in wide:
			found[j * wide + i] = lay(xs[i], zs[j])
	var solid: Dictionary[int, float] = {}
	for plot: Plot in plots:
		if plot.kind == OPEN:
			continue
		var reach := plot.rect.grow(APRON)
		var cols := span(xs, reach.position.x, reach.end.x)
		var rows := span(zs, reach.position.y, reach.end.y)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				var point := Vector2(xs[i], zs[j])
				var near := point.clamp(plot.rect.position, plot.rect.end)
				var away := point.distance_to(near)
				if away >= APRON:
					continue
				var node := j * wide + i
				var over := dome(plot, near) if plot.kind == HOME and plot.along(point).x >= 0.0 else 0.0
				var foot := stand_at(plot.floor, over)
				if away == 0.0:
					solid[node] = foot
					continue
				var weight := minf((APRON - away) / (APRON - DOORSTEP), 1.0)
				totals[node] += weight
				sums[node] += weight * lerpf(found[node], foot, weight)
	for node: int in found.size():
		if solid.has(node):
			found[node] = solid[node]
		elif totals[node] > 0.0:
			found[node] = sums[node] / totals[node]
	for k: int in range(0, verges.size() - 1, 2):
		var reach := Rect2(verges[k], Vector2.ZERO).expand(verges[k + 1]).grow(VERGE)
		var cols := span(xs, reach.position.x, reach.end.x)
		var rows := span(zs, reach.position.y, reach.end.y)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				var away := Geometry2D.get_closest_point_to_segment(Vector2(xs[i], zs[j]), verges[k], verges[k + 1]).distance_to(Vector2(xs[i], zs[j]))
				var share := clampf((VERGE - away) / (VERGE - CORE), 0.0, 1.0)
				found[j * wide + i] = maxf(found[j * wide + i], LIFT * share)
	return found


static func turf(x: float, z: float) -> Color:
	var cell := Vector2(floorf(x / GRASS_CELL), floorf(z / GRASS_CELL))
	return TURF.lerp(FLECK, fposmod(sin(cell.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0) * 0.6)


func form() -> Form:
	var made := Form.new()
	if held.is_empty():
		return made
	add_ground(made)
	add_houses(made)
	add_homes(made)
	if not ring.is_empty():
		SmallRing.draw(self, made, ring, gate_width)
	add_dike(made)
	return made


func dike_cuts(side: String, reach: float) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	var ditch := TypedRead.dict(dike, "ditch")
	for gap: Variant in TypedRead.arr(ditch, "gaps"):
		var stated := TypedRead.arr_of(gap)
		if TypedRead.text_of(stated[0]) == side:
			cuts.append(Vector2(TypedRead.num_of(stated[1]), TypedRead.num_of(stated[2])))
	for gate: Variant in TypedRead.arr(TypedRead.dict(dike, "enclosure"), "gates"):
		var opening := TypedRead.dict_of(gate)
		if TypedRead.text(opening, "side") == side:
			var middle := TypedRead.num(opening, "offset")
			var half := gate_width * 0.5 + DIKE_GATE_GAP
			cuts.append(Vector2(middle - half, middle + half))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var kept: Array[Vector2] = []
	var from := -reach
	for cut: Vector2 in cuts:
		if cut.x > from:
			kept.append(Vector2(from, minf(cut.x, reach)))
		from = maxf(from, cut.y)
	if from < reach:
		kept.append(Vector2(from, reach))
	return kept


func dike_height(side: String, distance: float) -> float:
	var depth := TypedRead.num(TypedRead.dict(dike, "ditch"), "depth")
	var lip := TypedRead.num(TypedRead.dict(TypedRead.dict(dike, "enclosure"), "lines"), side)
	return DIKE_RAISE - depth * clampf((distance - lip) / DIKE_GRID, 0.0, 1.0)


func add_dike(made: Form) -> void:
	var ditch := TypedRead.dict(dike, "ditch")
	var enclosure := TypedRead.dict(dike, "enclosure")
	var lines_of := TypedRead.dict(enclosure, "lines")
	if ditch.is_empty() or lines_of.is_empty():
		return
	var face := TypedRead.num(enclosure, "thick") * 0.5
	var out: Dictionary[String, float] = {}
	for side: String in ["west", "east", "north", "south"]:
		out[side] = TypedRead.num(lines_of, side) + face + DIKE_OFF
	for named: Variant in TypedRead.arr(ditch, "side"):
		var side := TypedRead.text_of(named)
		var upright := side == "east" or side == "west"
		var way := 1.0 if side == "east" or side == "south" else -1.0
		var near: float = out[side] - DIKE_WIDTH * 0.5
		var far: float = out[side] + DIKE_WIDTH * 0.5
		var low := dike_height(side, near)
		var high := dike_height(side, far)
		var reach: float = out["north"] if upright else out["east"]
		for cut: Vector2 in dike_cuts(side, reach):
			var stretch := Vector2(-cut.y, -cut.x) if upright else cut
			var corners := PackedVector3Array()
			if upright:
				corners.append(Vector3(way * near, low, stretch.x))
				corners.append(Vector3(way * near, low, stretch.y))
				corners.append(Vector3(way * far, high, stretch.y))
				corners.append(Vector3(way * far, high, stretch.x))
			else:
				corners.append(Vector3(stretch.x, low, way * near))
				corners.append(Vector3(stretch.x, high, way * far))
				corners.append(Vector3(stretch.y, high, way * far))
				corners.append(Vector3(stretch.y, low, way * near))
			var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0])
			if normal.y < 0.0:
				corners.reverse()
			made.fan(corners, DIKE_EARTH)


func add_ground(made: Form) -> void:
	var xs := lines(0)
	var zs := lines(1)
	var wide := xs.size()
	var tall := heights(xs, zs)
	var ground := PackedInt32Array()
	ground.resize(tall.size())
	var built := standing()
	for plot: Plot in plots:
		if not built.has(plot.id):
			continue
		var cols := span(xs, plot.rect.position.x, plot.rect.end.x)
		var rows := span(zs, plot.rect.position.y, plot.rect.end.y)
		for j: int in range(rows.x, rows.y):
			for i: int in range(cols.x, cols.y):
				ground[j * wide + i] = -1
	var normals := PackedVector3Array()
	normals.resize(tall.size())
	for j: int in zs.size():
		for i: int in wide:
			var west := maxi(i - 1, 0)
			var east := mini(i + 1, wide - 1)
			var north := maxi(j - 1, 0)
			var south := mini(j + 1, zs.size() - 1)
			normals[j * wide + i] = Vector3((tall[j * wide + west] - tall[j * wide + east]) / ((xs[east] - xs[west]) * scale), 1.0,
				(tall[north * wide + i] - tall[south * wide + i]) / ((zs[south] - zs[north]) * scale)).normalized()
	var paints: Array[Color] = [Color.WHITE, HouseScans.mean_tone("earth"), HouseScans.mean_tone(PAVING[0], PAVING[1]), HouseScans.mean_tone("earth").lerp(TURF, 0.5)]
	for j: int in zs.size() - 1:
		for i: int in wide - 1:
			var kind := ground[j * wide + i]
			var corners := PackedInt32Array([(j + 1) * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i, j * wide + i, j * wide + i + 1])
			if kind < 0:
				continue
			for half: int in 2:
				var trio := corners.slice(half * 3, half * 3 + 3)
				var lowest := minf(minf(tall[trio[0]], tall[trio[1]]), tall[trio[2]])
				var highest := maxf(maxf(tall[trio[0]], tall[trio[1]]), tall[trio[2]])
				if kind == 0 and highest <= EDGE_CLIP:
					continue
				var points: Array[Vector4] = []
				for node: int in trio:
					points.append(Vector4(xs[node % wide], tall[node], zs[floori(float(node) / wide)], float(node)))
				if kind == 0 and lowest <= EDGE_CLIP:
					points = clip_ground(points)
				for corner: Vector4 in points:
					var node := int(corner.w)
					var paint := turf(corner.x, corner.z)
					made.point(at(corner.x, corner.y, corner.z), normals[node], paint)
	for road: Road in roads:
		add_road(made, road, xs, zs, tall, paints, roads.find(road))
	for mouth: Mouth in mouths:
		add_mouth(made, mouth, paints[2])


func add_road(made: Form, road: Road, xs: PackedFloat32Array, zs: PackedFloat32Array, tall: PackedFloat32Array, paints: Array[Color], layer: int) -> void:
	var path := rounded(road.points)
	var samples: Array[Vector2] = []
	for n: int in path.size() - 1:
		var steps := maxi(ceili(path[n].distance_to(path[n + 1]) / ROAD_STEP), 1)
		for step: int in steps:
			var spot := path[n].lerp(path[n + 1], float(step) / steps)
			if samples.is_empty() or samples[samples.size() - 1].distance_to(spot) > 0.05:
				samples.append(spot)
	var last := path[path.size() - 1]
	if samples.is_empty() or samples[samples.size() - 1].distance_to(last) > 0.05:
		samples.append(last)
	if samples.size() < 2:
		return
	var half := road.width * 0.5
	var shares: Array[float] = [-half - WORN, -half, half, half + WORN]
	var tones: Array[Color] = [paints[3], paints[2] if road.paved else paints[1], paints[2] if road.paved else paints[1], paints[3]]
	var rows: Array[PackedVector3Array] = []
	for n: int in samples.size():
		var before := samples[maxi(n - 1, 0)]
		var after := samples[mini(n + 1, samples.size() - 1)]
		var side := (after - before).normalized().rotated(PI * 0.5)
		var row := PackedVector3Array()
		for share: float in shares:
			var spot := samples[n] + side * share
			row.append(Vector3(spot.x, maxf(ground_at(xs, zs, tall, spot), 0.0) + ROAD_RAISE + ROAD_LAYER * layer, spot.y))
		rows.append(row)
	for n: int in rows.size() - 1:
		for strip: int in 3:
			var corners: Array[Vector3] = [rows[n][strip], rows[n][strip + 1], rows[n + 1][strip + 1], rows[n + 1][strip]]
			var colours: Array[Color] = [tones[strip], tones[strip + 1], tones[strip + 1], tones[strip]]
			for k: int in [0, 2, 1, 0, 3, 2]:
				made.point(at(corners[k].x, corners[k].y, corners[k].z), Vector3.UP, colours[k])


func ground_at(xs: PackedFloat32Array, zs: PackedFloat32Array, tall: PackedFloat32Array, spot: Vector2) -> float:
	var wide := xs.size()
	var i := clampi(xs.bsearch(spot.x) - 1, 0, wide - 2)
	var j := clampi(zs.bsearch(spot.y) - 1, 0, zs.size() - 2)
	var u := clampf((spot.x - xs[i]) / maxf(xs[i + 1] - xs[i], 0.001), 0.0, 1.0)
	var v := clampf((spot.y - zs[j]) / maxf(zs[j + 1] - zs[j], 0.001), 0.0, 1.0)
	return lerpf(lerpf(tall[j * wide + i], tall[j * wide + i + 1], u), lerpf(tall[(j + 1) * wide + i], tall[(j + 1) * wide + i + 1], u), v)


static func rounded(points: PackedVector2Array) -> PackedVector2Array:
	var made := PackedVector2Array([points[0]])
	for n: int in range(1, points.size() - 1):
		var corner := points[n]
		var back := (points[n - 1] - corner)
		var ahead := (points[n + 1] - corner)
		var reach := minf(CURVE, minf(back.length(), ahead.length()) * 0.5)
		if reach < 0.01 or absf(back.normalized().cross(ahead.normalized())) < 0.01:
			made.append(corner)
			continue
		var start := corner + back.normalized() * reach
		var end := corner + ahead.normalized() * reach
		for step: int in range(0, CURVE_STEPS + 1):
			var t := float(step) / CURVE_STEPS
			made.append(start.lerp(corner, t).lerp(corner.lerp(end, t), t))
	made.append(points[points.size() - 1])
	return made


static func clip_ground(points: Array[Vector4]) -> Array[Vector4]:
	var kept: Array[Vector4] = []
	for n: int in points.size():
		var here := points[n]
		var next := points[(n + 1) % points.size()]
		if here.y > EDGE_CLIP:
			kept.append(here)
		if (here.y > EDGE_CLIP) != (next.y > EDGE_CLIP):
			var share := (EDGE_CLIP - here.y) / (next.y - here.y)
			var cut := here.lerp(next, share)
			cut.w = here.w if share < 0.5 else next.w
			kept.append(cut)
	var fan: Array[Vector4] = []
	for n: int in range(1, kept.size() - 1):
		fan.append_array([kept[0], kept[n], kept[n + 1]])
	return fan


static func add_mouth(made: Form, mouth: Mouth, paint: Color) -> void:
	var out := Vector3(Grid.OFFSETS[mouth.side].x, 0.0, -Grid.OFFSETS[mouth.side].y)
	var right := Vector3(-out.z, 0.0, out.x)
	var spine := out.abs().cross(Vector3.UP).abs() * mouth.across + Vector3.UP * LIFT
	var corners: Array[Vector3] = [spine + out * mouth.far - right * mouth.half_far, spine + out * mouth.far + right * mouth.half_far,
		spine + out * mouth.near + right * mouth.half_near, spine + out * mouth.near - right * mouth.half_near]
	for i: int in [0, 1, 2, 0, 2, 3]:
		made.point(corners[i], Vector3.UP, paint)


func stands(crown: Dictionary) -> bool:
	var rooms := TypedRead.arr(crown, "rooms")
	if rooms.is_empty() or TypedRead.arr(TypedRead.dict(crown, "small"), "faces").is_empty() or TypedRead.arr(crown, "offsets").size() != rooms.size():
		return false
	var grounded := rooms.filter(func(room: String) -> bool: return catalogue.room_table.has(room) and catalogue.layout.cell_of(room).z == 0)
	return not grounded.is_empty() and grounded.all(func(room: String) -> bool: return held.has(room) and held[room].kind == HOUSE)


func standing() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		if stands(crown):
			for room: String in TypedRead.arr(crown, "rooms"):
				found[room] = anchor
	return found


func pose_of(crown: Dictionary) -> Transform3D:
	var anchor := held[TypedRead.text_of(TypedRead.arr(crown, "rooms")[0])]
	var middle := anchor.rect.get_center()
	return Transform3D(Basis.from_scale(Vector3(scale, scale * STEEP, scale)), at(middle.x, stand_at(anchor.floor), middle.y))


static func unblued(tone: Color) -> Color:
	if tone.b > tone.r and tone.b > tone.g * 0.95:
		return HouseScans.mean_tone("plaster", "cbbb9f")
	return tone


func add_houses(made: Form) -> void:
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		if not stands(crown):
			continue
		var pose := pose_of(crown)
		var small := TypedRead.dict(crown, "small")
		var shade := 1.0 + HouseKitCrown.shade_of(anchor) * 1.6
		var tones: Array[Color] = []
		for paint: Array in TypedRead.arr(small, "paints"):
			var tone := unblued(HouseScans.mean_tone(TypedRead.text_of(paint[0]), TypedRead.text_of(paint[1])))
			tones.append((tone.srgb_to_linear() * Color(shade, shade, shade)).linear_to_srgb())
		for face: Array in TypedRead.arr(small, "faces"):
			var corners := PackedVector3Array()
			for i: int in range(1, face.size(), 3):
				corners.append(pose * Vector3(TypedRead.num_of(face[i]), TypedRead.num_of(face[i + 1]), TypedRead.num_of(face[i + 2])))
			made.fan(corners, tones[TypedRead.int_val(face[0])])


static func pane_pose(pane: Array) -> Transform3D:
	var turned := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(pane[5])))
	var size := Vector3(TypedRead.num_of(pane[3]), TypedRead.num_of(pane[4]), 0.02)
	var corner := Vector3(TypedRead.num_of(pane[0]), TypedRead.num_of(pane[1]), TypedRead.num_of(pane[2]))
	return Transform3D(turned * Basis.from_scale(size), corner + turned * (size * 0.5))


static func pane_row(crown: Dictionary, own: Transform3D) -> Dictionary:
	for row: Dictionary in TypedRead.arr(crown, "placements"):
		if HouseKitParts.is_pane(row) and HouseKitParts.point(row, "origin").distance_to(own.origin) < SAME_WINDOW:
			return row
	return {"origin": [own.origin.x, own.origin.y, own.origin.z], "yaw": rad_to_deg(own.basis.get_euler().y)}


func panes() -> HouseKitCrown.Panes:
	var made := HouseKitCrown.Panes.new(str(space), false)
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		if not stands(crown):
			continue
		var pose := pose_of(crown)
		made.house = WindowLight.house_name(crown, anchor)
		made.use = WindowLight.use_of(catalogue, TypedRead.arr(crown, "rooms"))
		for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
			var own := pane_pose(pane)
			made.add(pose * own, pane_row(crown, own))
	return made


func add_homes(made: Form) -> void:
	var count := 0
	for plot: Plot in plots:
		if plot.kind != HOME:
			continue
		var foot := plot.rect.get_center() + plot.out * plot.rect.size * 0.5
		var spot := Transform3D(Basis(Vector3(plot.out.y, 0.0, -plot.out.x) * scale, Vector3.UP * scale * STEEP,
			Vector3(plot.out.x, 0.0, plot.out.y) * scale), at(foot.x, stand_at(plot.floor), foot.y))
		var arch := PackedVector3Array()
		for i: int in 9:
			var turn := PI * i / 8.0
			arch.append(spot * Vector3(FACE * cos(turn), 3.9 * pow(maxf(sin(turn), 0.0), 0.7), EDGE + 0.1))
		made.fan(arch, HOME_STONE)
		add_disc(made, spot, Vector2(0.0, 1.6), 1.9, EDGE + 0.25, HOME_RIM)
		add_disc(made, spot, Vector2(0.0, 1.5), 1.45, EDGE + 0.4, HOME_DOORS[count % HOME_DOORS.size()])
		for u: float in [-3.8, 3.8]:
			add_disc(made, spot, Vector2(u, 1.8), 0.95, EDGE + 0.25, HOME_RIM)
			add_disc(made, spot, Vector2(u, 1.8), 0.65, EDGE + 0.4, HOME_LIGHT)
		count += 1


static func add_disc(made: Form, spot: Transform3D, middle: Vector2, radius: float, proud: float, colour: Color) -> void:
	var ring := PackedVector3Array()
	for i: int in 12:
		var turn := TAU * i / 12.0
		ring.append(spot * Vector3(middle.x + radius * cos(turn), maxf(middle.y + radius * sin(turn), 0.05), proud))
	made.fan(ring, colour)
