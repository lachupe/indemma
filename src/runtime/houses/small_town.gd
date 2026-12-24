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
const VERGE: float = 8.0
const STREET: float = 2.8
const HIGH_STREET: float = 4.0
const GATE_SHARE: float = 0.5
const FACE: float = 6.0
const TURF := Color("61703f")
const FLECK := Color("7b8449")
const HOME_STONE := Color("85807a")
const HOME_RIM := Color("b8b1a2")
const HOME_LIGHT := Color("f2cc73")
const HOME_DOORS: Array[Color] = [Color("40603a"), Color("36506a"), Color("6e3b2c")]
const PAVING: Array[String] = ["rubble", "a39a8c"]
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

	var rect: Rect2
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
	var form: Form
	var windows: HouseKitCrown.Panes
	var drawn: ArrayMesh
	var task: int = -1
	var waiting: Array[Callable] = []

	func make() -> void:
		town.settle()
		form = town.form()
		windows = town.panes()

	func start() -> void:
		var own := self
		task = Workers.start(func() -> void:
			own.make()
			(func() -> void: own.finish()).call_deferred(), null, false, "SmallTown plan")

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
		var body := MeshInstance3D.new()
		body.name = "Town"
		body.mesh = drawn
		body.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
		body.set_meta("opaque_material", body.material_override)
		DrawReach.cast(body)
		holder.add_child(body)
		if not windows.poses.is_empty():
			holder.add_child(windows.node())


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
var verges: Array[Rect2] = []
var gate_width: float = 0.0


static func drawable(row: Dictionary) -> bool:
	return HouseKitCrown.town_crowns(TypedRead.text(row, "space")).values().any(
		func(crown: Dictionary) -> bool: return not TypedRead.arr(TypedRead.dict(crown, "small"), "faces").is_empty())


static func plan_of(map: MapCatalogue, row: Dictionary) -> Plan:
	var key := "small_town " + TypedRead.text(row, "id")
	var kept: Variant = map.derived_get(BuildingIndex.PLANS, key)
	if kept is Plan:
		var known: Plan = kept
		return known
	var made := Plan.new()
	made.town = SmallTown.new(map, row, HouseKitCrown.town_plans(map, TypedRead.text(row, "space")))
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
	plan.windows.add(Transform3D.IDENTITY)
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
			if not found.has(room) and layout.rooms.has(room):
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
		if not catalogue.rooms.has(id) or layout.cell_of(id).z != 0:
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


func seat(row: Dictionary) -> void:
	var enclosure := TypedRead.dict(row, "enclosure")
	var lines_of := TypedRead.dict(enclosure, "lines")
	var face := TypedRead.num(enclosure, "thick") * 0.5
	var low := Vector2(face - TypedRead.num(lines_of, "west"), face - TypedRead.num(lines_of, "north"))
	var high := Vector2(TypedRead.num(lines_of, "east") - face, TypedRead.num(lines_of, "south") - face)
	var inner := high - low
	var bounds := plots[0].rect
	if not ring.is_empty():
		bounds = bounds.merge(SmallRing.bounds(ring))
	base = plots[0].floor
	for plot: Plot in plots:
		bounds = bounds.merge(plot.rect)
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
		for node: int in free:
			var mean := (field[node - 1] + field[node + 1] + field[node - wide] + field[node + wide]) * 0.25
			field[node] += (mean - field[node]) * EASE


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


func lay_road(from: Vector2, to: Vector2, width: float, paved: bool) -> void:
	var road := Road.new()
	road.rect = Rect2(from, Vector2.ZERO).expand(to).grow(width * 0.5)
	road.paved = paved
	roads.append(road)


func joined_root(links: Dictionary[String, String], id: String) -> String:
	var root := id
	while links.has(root):
		root = links[root]
	return root


func lay_roads(row: Dictionary) -> void:
	var links: Dictionary[String, String] = {}
	for plot: Plot in plots:
		if plot.kind != OPEN:
			continue
		for direction: String in Grid.SIDES:
			for far: String in ExitRule.of_room(catalogue.rooms, plot.id, direction):
				if not held.has(far) or held[far].kind != OPEN or int(far) <= int(plot.id):
					continue
				var other := held[far]
				var low := joined_root(links, plot.id)
				var high := joined_root(links, far)
				if low == high:
					continue
				links[low] = high
				var corner := Vector2(other.rect.get_center().x, plot.rect.get_center().y)
				var width := minf(STREET, minf(minf(plot.rect.size.x, plot.rect.size.y), minf(other.rect.size.x, other.rect.size.y)))
				var paved := BakedRooms.word(catalogue, plot.id, "floor_terrain") in PAVED and BakedRooms.word(catalogue, far, "floor_terrain") in PAVED
				lay_road(plot.rect.get_center(), corner, width, paved)
				lay_road(corner, other.rect.get_center(), width, paved)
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
		var door: Vector2
		var along: float
		if gate.has("point"):
			var point: Vector2 = gate["point"]
			door = point
			along = (point - heart).dot(across_gate) * scale
		else:
			var offset := TypedRead.num(gate, "offset")
			along = offset if out.y != 0.0 else -offset
			var spot := heart + across_gate * along / scale
			var edge := rim.end if out.x + out.y > 0.0 else rim.position
			door = edge * out.abs() + spot * across_gate
		var goal := entry.rect.get_center()
		var inside := door - out * minf(10.0, absf((door - goal).dot(out)))
		var turn := inside * out.abs() + goal * across_gate
		lay_road(door, inside, HIGH_STREET, true)
		lay_road(inside, turn, HIGH_STREET, true)
		lay_road(turn, goal, HIGH_STREET, true)
		if gate.has("point"):
			if not TypedRead.flag(gate, "inside"):
				lay_road(door, door + out * (VERGE - 1.0), HIGH_STREET, true)
			continue
		var line := TypedRead.num(TypedRead.dict(enclosure, "lines"), Grid.SIDES[side])
		var half_gate := TypedRead.num(enclosure, "gate_width") * GATE_SHARE * 0.5
		lay_mouth(side, along, line, absf((door - heart).dot(out)) * scale, half_gate, HIGH_STREET * scale * 0.5)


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
			verges.append(Rect2(SmallRing.point_of(points[i]), Vector2.ZERO).expand(SmallRing.point_of(points[i + 1])).grow(VERGE))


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
			if plot.kind == OPEN and ExitRule.of_room(catalogue.rooms, plot.id, direction).has(outside):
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
	for road: Road in roads:
		marks.append_array([road.rect.position[axis], road.rect.end[axis]])
	for verge: Rect2 in verges:
		marks.append_array([verge.position[axis], verge.end[axis]])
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
	for road: Road in roads:
		var cols := span(xs, road.rect.position.x, road.rect.end.x)
		var rows := span(zs, road.rect.position.y, road.rect.end.y)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				found[j * wide + i] = maxf(found[j * wide + i], LIFT)
	for verge: Rect2 in verges:
		var cols := span(xs, verge.position.x, verge.end.x)
		var rows := span(zs, verge.position.y, verge.end.y)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				found[j * wide + i] = maxf(found[j * wide + i], LIFT)
	return found


static func turf(x: float, z: float) -> Color:
	return TURF.lerp(FLECK, (sin(x * 0.11 + cos(z * 0.09) * 2.0) + 1.0) * 0.5)


func form() -> Form:
	var made := Form.new()
	if held.is_empty():
		return made
	add_ground(made)
	add_houses(made)
	add_homes(made)
	if not ring.is_empty():
		SmallRing.draw(self, made, ring, gate_width)
	return made


func add_ground(made: Form) -> void:
	var xs := lines(0)
	var zs := lines(1)
	var wide := xs.size()
	var tall := heights(xs, zs)
	var ground := PackedInt32Array()
	ground.resize(tall.size())
	for road: Road in roads:
		var cols := span(xs, road.rect.position.x - FINEST, road.rect.end.x + FINEST)
		var rows := span(zs, road.rect.position.y - FINEST, road.rect.end.y + FINEST)
		for j: int in range(rows.x, rows.y):
			for i: int in range(cols.x, cols.y):
				if road.rect.has_point(Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) * 0.5):
					ground[j * wide + i] = maxi(ground[j * wide + i], 2 if road.paved else 1)
	var worn := PackedByteArray()
	worn.resize(tall.size())
	for road: Road in roads:
		var cols := span(xs, road.rect.position.x - FINEST, road.rect.end.x + FINEST)
		var rows := span(zs, road.rect.position.y - FINEST, road.rect.end.y + FINEST)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				if road.rect.grow(FINEST).has_point(Vector2(xs[i], zs[j])) and not road.rect.grow(-FINEST).has_point(Vector2(xs[i], zs[j])):
					worn[j * wide + i] = 1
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
	var paints: Array[Color] = [Color.WHITE, HouseKitCrown.mean_tone("earth"), HouseKitCrown.mean_tone(PAVING[0], PAVING[1]), HouseKitCrown.mean_tone("earth").lerp(TURF, 0.5)]
	for j: int in zs.size() - 1:
		for i: int in wide - 1:
			var kind := ground[j * wide + i]
			var corners := PackedInt32Array([(j + 1) * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i, j * wide + i, j * wide + i + 1])
			if kind < 0 or kind == 0 and maxf(maxf(tall[corners[0]], tall[corners[1]]), maxf(tall[corners[2]], tall[corners[4]])) <= 0.0:
				continue
			for corner: int in corners:
				var x := xs[corner % wide]
				var z := zs[floori(float(corner) / wide)]
				var paint := paints[kind] if kind > 0 else (paints[3] if worn[corner] == 1 else turf(x, z))
				made.point(at(x, tall[corner], z), normals[corner], paint)
	for mouth: Mouth in mouths:
		add_mouth(made, mouth, paints[2])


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
	var grounded := rooms.filter(func(room: String) -> bool: return catalogue.layout.rooms.has(room) and catalogue.layout.cell_of(room).z == 0)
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
			var tone := HouseKitCrown.mean_tone(TypedRead.text_of(paint[0]), TypedRead.text_of(paint[1]))
			tones.append((tone.srgb_to_linear() * Color(shade, shade, shade)).linear_to_srgb())
		for face: Array in TypedRead.arr(small, "faces"):
			var corners := PackedVector3Array()
			for i: int in range(1, face.size(), 3):
				corners.append(pose * Vector3(TypedRead.num_of(face[i]), TypedRead.num_of(face[i + 1]), TypedRead.num_of(face[i + 2])))
			made.fan(corners, tones[TypedRead.int_val(face[0])])


func panes() -> HouseKitCrown.Panes:
	var made := HouseKitCrown.Panes.new(str(space), false)
	for anchor: String in crowns:
		var crown := TypedRead.dict(crowns, anchor)
		if not stands(crown):
			continue
		var pose := pose_of(crown)
		for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
			var turned := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(pane[5])))
			var size := Vector3(TypedRead.num_of(pane[3]), TypedRead.num_of(pane[4]), 0.02)
			var corner := Vector3(TypedRead.num_of(pane[0]), TypedRead.num_of(pane[1]), TypedRead.num_of(pane[2]))
			made.add(pose * Transform3D(turned * Basis.from_scale(size), corner + turned * (size * 0.5)))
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
