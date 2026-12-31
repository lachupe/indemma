class_name SmallTown
extends RefCounted
const LapSpy_small_town = preload("res://tools/lap_spy.gd")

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
const STREET: float = 7.0
const HIGH_STREET: float = 10.0
const GATE_SHARE: float = 0.5
const FACE: float = 6.0
const TURF := Color("61703f")
const FLECK := Color("7b8449")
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


static func drawable(row: Dictionary) -> bool:
	LapSpy_small_town.lap("small_town:175")
	return HouseKitCrown.town_crowns(TypedRead.text(row, "space")).values().any(
		func(crown: Dictionary) -> bool: return not TypedRead.arr(TypedRead.dict(crown, "small"), "faces").is_empty())


static func plan_of(map: MapCatalogue, row: Dictionary) -> Plan:
	LapSpy_small_town.lap("small_town:180")
	var key := "small_town " + TypedRead.text(row, "id")
	LapSpy_small_town.lap("small_town:181")
	var kept: Variant = map.derived_get(BuildingIndex.PLANS, key)
	LapSpy_small_town.lap("small_town:182")
	if kept is Plan:
		LapSpy_small_town.lap("small_town:183")
		var known: Plan = kept
		LapSpy_small_town.lap("small_town:184")
		return known
	LapSpy_small_town.lap("small_town:185")
	var made := Plan.new()
	LapSpy_small_town.lap("small_town:186")
	made.town = SmallTown.new(map, row, HouseKitCrown.town_crowns(TypedRead.text(row, "space")))
	LapSpy_small_town.lap("small_town:187")
	map.derived_set(BuildingIndex.PLANS, key, made)
	LapSpy_small_town.lap("small_town:188")
	return made


static func stand(map: MapCatalogue, row: Dictionary, room: MapRoomView = null) -> Node3D:
	LapSpy_small_town.lap("small_town:192")
	var holder := Node3D.new()
	LapSpy_small_town.lap("small_town:193")
	holder.name = "Settlement"
	LapSpy_small_town.lap("small_town:194")
	var plan := plan_of(map, row)
	LapSpy_small_town.lap("small_town:195")
	if not plan.ready() and room != null and room.queue_prop.is_valid():
		LapSpy_small_town.lap("small_town:196")
		plan.waiting.append(room.queue_prop.bind(SmallTown.arrive.bind(holder.get_instance_id(), plan)))
		LapSpy_small_town.lap("small_town:197")
		if plan.task < 0:
			LapSpy_small_town.lap("small_town:198")
			plan.start()
		LapSpy_small_town.lap("small_town:199")
		return holder
	LapSpy_small_town.lap("small_town:200")
	if not plan.ready():
		LapSpy_small_town.lap("small_town:201")
		if plan.task < 0:
			LapSpy_small_town.lap("small_town:202")
			plan.make()
		LapSpy_small_town.lap("small_town:203")
		plan.finish()
	LapSpy_small_town.lap("small_town:204")
	plan.fill(holder)
	LapSpy_small_town.lap("small_town:205")
	return holder


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_small_town.lap("small_town:209")
	var plan := Plan.new()
	LapSpy_small_town.lap("small_town:210")
	plan.form = Form.new()
	LapSpy_small_town.lap("small_town:211")
	plan.form.fan(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD]), TURF)
	LapSpy_small_town.lap("small_town:212")
	plan.windows = HouseKitCrown.Panes.new("", false)
	LapSpy_small_town.lap("small_town:213")
	plan.windows.add(Transform3D.IDENTITY, {})
	LapSpy_small_town.lap("small_town:214")
	var holder := Node3D.new()
	LapSpy_small_town.lap("small_town:215")
	plan.fill(holder)
	LapSpy_small_town.lap("small_town:216")
	return [{"piece": holder}]


static func arrive(room: MapRoomView, id: int, plan: Plan) -> bool:
	LapSpy_small_town.lap("small_town:220")
	var holder := instance_from_id(id) as Node3D
	LapSpy_small_town.lap("small_town:221")
	if holder == null or not room.is_ancestor_of(holder) or holder.is_queued_for_deletion() or holder.get_child_count() > 0:
		LapSpy_small_town.lap("small_town:222")
		return false
	LapSpy_small_town.lap("small_town:223")
	plan.fill(holder)
	LapSpy_small_town.lap("small_town:224")
	MaterialLibrary.keep_under(holder)
	LapSpy_small_town.lap("small_town:225")
	return true


func _init(map: MapCatalogue, row: Dictionary, plans: Dictionary) -> void:
	LapSpy_small_town.lap("small_town:229")
	catalogue = map
	LapSpy_small_town.lap("small_town:230")
	space = TypedRead.text(row, "space")
	LapSpy_small_town.lap("small_town:231")
	crowns = plans
	LapSpy_small_town.lap("small_town:232")
	read_plots()
	LapSpy_small_town.lap("small_town:233")
	if held.is_empty():
		LapSpy_small_town.lap("small_town:234")
		return
	LapSpy_small_town.lap("small_town:235")
	seat(row)
	LapSpy_small_town.lap("small_town:236")
	lay_roads(row)


func settle() -> void:
	LapSpy_small_town.lap("small_town:240")
	if not held.is_empty():
		LapSpy_small_town.lap("small_town:241")
		relax()


func candidates() -> Array[String]:
	LapSpy_small_town.lap("small_town:245")
	var layout := catalogue.layout
	LapSpy_small_town.lap("small_town:246")
	var found := SpaceRead.members_of(layout, space)
	LapSpy_small_town.lap("small_town:247")
	for anchor: String in crowns:
		LapSpy_small_town.lap("small_town:248")
		for room: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			LapSpy_small_town.lap("small_town:249")
			if not found.has(room) and layout.room_table.has(room):
				LapSpy_small_town.lap("small_town:250")
				found.append(room)
	LapSpy_small_town.lap("small_town:251")
	return found


func read_plots() -> void:
	LapSpy_small_town.lap("small_town:255")
	var layout := catalogue.layout
	LapSpy_small_town.lap("small_town:256")
	var owned := {}
	LapSpy_small_town.lap("small_town:257")
	for anchor: String in crowns:
		LapSpy_small_town.lap("small_town:258")
		for room: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			LapSpy_small_town.lap("small_town:259")
			owned[room] = anchor
	LapSpy_small_town.lap("small_town:260")
	var found: Array[Plot] = []
	LapSpy_small_town.lap("small_town:261")
	for id: String in candidates():
		LapSpy_small_town.lap("small_town:262")
		var frame := layout.frame_of(id)
		LapSpy_small_town.lap("small_town:263")
		if frame != space and not (owned.has(id) and SpaceRead.within(layout, frame, space)):
			LapSpy_small_town.lap("small_town:264")
			continue
		LapSpy_small_town.lap("small_town:265")
		if not catalogue.room_table.has(id) or layout.cell_of(id).z != 0:
			LapSpy_small_town.lap("small_town:266")
			continue
		LapSpy_small_town.lap("small_town:267")
		var sky := BakedRooms.sky(catalogue, id)
		LapSpy_small_town.lap("small_town:268")
		var ways := BuildingIndex.hillside_ways(catalogue, id)
		LapSpy_small_town.lap("small_town:269")
		if ways.is_empty() and not owned.has(id) and sky != BakedRooms.OPEN:
			LapSpy_small_town.lap("small_town:270")
			continue
		LapSpy_small_town.lap("small_town:271")
		var pose := RectIndex.room_transform(layout, id, space)
		LapSpy_small_town.lap("small_town:272")
		var shrunk := 1.0 if frame == space else RectIndex.frame_in(layout, frame, space).basis.get_scale().x
		LapSpy_small_town.lap("small_town:273")
		var size := layout.dims_of(id) * Grid.SIZE * shrunk
		LapSpy_small_town.lap("small_town:274")
		var plot := Plot.new()
		LapSpy_small_town.lap("small_town:275")
		plot.id = id
		LapSpy_small_town.lap("small_town:276")
		plot.frame = frame
		LapSpy_small_town.lap("small_town:277")
		plot.floor = pose.origin.y
		LapSpy_small_town.lap("small_town:278")
		plot.rect = Rect2(Vector2(pose.origin.x, pose.origin.z) - size * 0.5, size)
		LapSpy_small_town.lap("small_town:279")
		var plan := TypedRead.dict(crowns, TypedRead.text(owned, id))
		LapSpy_small_town.lap("small_town:280")
		var turf := not ways.is_empty() and not TypedRead.flag(plan, "hillside_crown")
		LapSpy_small_town.lap("small_town:281")
		plot.kind = HOME if turf else HOUSE if owned.has(id) else OPEN
		LapSpy_small_town.lap("small_town:282")
		if plot.kind == HOME:
			LapSpy_small_town.lap("small_town:283")
			var way := BuildingIndex.front_of({"ways": ways}, [RectIndex.authored_cell(layout, id)])
			LapSpy_small_town.lap("small_town:284")
			var step := Grid.OFFSETS[TypedRead.int_val(way[1])]
			LapSpy_small_town.lap("small_town:285")
			plot.out = Vector2(step.x, -step.y)
		LapSpy_small_town.lap("small_town:286")
		found.append(plot)
	LapSpy_small_town.lap("small_town:287")
	found.sort_custom(func(a: Plot, b: Plot) -> bool: return a.floor < b.floor if a.floor != b.floor else int(a.id) < int(b.id))
	LapSpy_small_town.lap("small_town:288")
	for plot: Plot in found:
		LapSpy_small_town.lap("small_town:289")
		if not plots.any(plot.clashes):
			LapSpy_small_town.lap("small_town:290")
			plots.append(plot)
			LapSpy_small_town.lap("small_town:291")
			held[plot.id] = plot


func seat(row: Dictionary) -> void:
	LapSpy_small_town.lap("small_town:295")
	var enclosure := TypedRead.dict(row, "enclosure")
	LapSpy_small_town.lap("small_town:296")
	var lines_of := TypedRead.dict(enclosure, "lines")
	LapSpy_small_town.lap("small_town:297")
	var face := TypedRead.num(enclosure, "thick") * 0.5
	LapSpy_small_town.lap("small_town:298")
	var low := Vector2(face - TypedRead.num(lines_of, "west"), face - TypedRead.num(lines_of, "north"))
	LapSpy_small_town.lap("small_town:299")
	var high := Vector2(TypedRead.num(lines_of, "east") - face, TypedRead.num(lines_of, "south") - face)
	LapSpy_small_town.lap("small_town:300")
	var inner := high - low
	LapSpy_small_town.lap("small_town:301")
	var bounds := plots[0].rect
	LapSpy_small_town.lap("small_town:302")
	base = plots[0].floor
	LapSpy_small_town.lap("small_town:303")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:304")
		bounds = bounds.merge(plot.rect)
		LapSpy_small_town.lap("small_town:305")
		base = minf(base, plot.floor)
	LapSpy_small_town.lap("small_town:306")
	scale = minf(inner.x / bounds.size.x, inner.y / bounds.size.y)
	LapSpy_small_town.lap("small_town:307")
	rim = Rect2(bounds.get_center() - inner * 0.5 / scale, inner / scale)
	LapSpy_small_town.lap("small_town:308")
	heart = rim.position - low / scale


func stand_at(floor: float, over: float = 0.0) -> float:
	LapSpy_small_town.lap("small_town:312")
	return (floor - base) * scale * RISE + over * scale * STEEP + LIFT


func at(x: float, y: float, z: float) -> Vector3:
	LapSpy_small_town.lap("small_town:316")
	return Vector3((x - heart.x) * scale, y, (z - heart.y) * scale)


func relax() -> void:
	LapSpy_small_town.lap("small_town:320")
	across = ceili(rim.size.x / STEP)
	LapSpy_small_town.lap("small_town:321")
	down = ceili(rim.size.y / STEP)
	LapSpy_small_town.lap("small_town:322")
	var wide := across + 1
	LapSpy_small_town.lap("small_town:323")
	var pitch := rim.size / Vector2(across, down)
	LapSpy_small_town.lap("small_town:324")
	field.resize(wide * (down + 1))
	LapSpy_small_town.lap("small_town:325")
	field.fill(SUNK)
	LapSpy_small_town.lap("small_town:326")
	var sums := PackedFloat32Array()
	LapSpy_small_town.lap("small_town:327")
	var counts := PackedInt32Array()
	LapSpy_small_town.lap("small_town:328")
	sums.resize(field.size())
	LapSpy_small_town.lap("small_town:329")
	counts.resize(field.size())
	LapSpy_small_town.lap("small_town:330")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:331")
		var low := ((plot.rect.position - rim.position) / pitch).ceil()
		LapSpy_small_town.lap("small_town:332")
		var high := ((plot.rect.end - rim.position) / pitch).floor()
		LapSpy_small_town.lap("small_town:333")
		for j: int in range(maxi(int(low.y), 1), mini(int(high.y), down - 1) + 1):
			LapSpy_small_town.lap("small_town:334")
			for i: int in range(maxi(int(low.x), 1), mini(int(high.x), across - 1) + 1):
				LapSpy_small_town.lap("small_town:335")
				var behind := plot.kind == HOME and plot.along(rim.position + pitch * Vector2(i, j)).x > 0.5
				LapSpy_small_town.lap("small_town:336")
				sums[j * wide + i] += stand_at(plot.floor, LIP if behind else 0.0)
				LapSpy_small_town.lap("small_town:337")
				counts[j * wide + i] += 1
	LapSpy_small_town.lap("small_town:338")
	var free := PackedInt32Array()
	LapSpy_small_town.lap("small_town:339")
	for j: int in range(1, down):
		LapSpy_small_town.lap("small_town:340")
		for i: int in range(1, across):
			LapSpy_small_town.lap("small_town:341")
			var node := j * wide + i
			LapSpy_small_town.lap("small_town:342")
			if counts[node] > 0:
				LapSpy_small_town.lap("small_town:343")
				field[node] = sums[node] / counts[node]
			else:
				LapSpy_small_town.lap("small_town:345")
				free.append(node)
	LapSpy_small_town.lap("small_town:346")
	for sweep: int in SWEEPS:
		LapSpy_small_town.lap("small_town:347")
		for node: int in free:
			LapSpy_small_town.lap("small_town:348")
			var mean := (field[node - 1] + field[node + 1] + field[node - wide] + field[node + wide]) * 0.25
			LapSpy_small_town.lap("small_town:349")
			field[node] += (mean - field[node]) * EASE


func lay(x: float, z: float) -> float:
	LapSpy_small_town.lap("small_town:353")
	var u := clampf((x - rim.position.x) / rim.size.x, 0.0, 1.0) * across
	LapSpy_small_town.lap("small_town:354")
	var v := clampf((z - rim.position.y) / rim.size.y, 0.0, 1.0) * down
	LapSpy_small_town.lap("small_town:355")
	var i := mini(int(u), across - 1)
	LapSpy_small_town.lap("small_town:356")
	var j := mini(int(v), down - 1)
	LapSpy_small_town.lap("small_town:357")
	var node := j * (across + 1) + i
	LapSpy_small_town.lap("small_town:358")
	var near := lerpf(field[node], field[node + 1], u - i)
	LapSpy_small_town.lap("small_town:359")
	var far := lerpf(field[node + across + 1], field[node + across + 2], u - i)
	LapSpy_small_town.lap("small_town:360")
	return lerpf(near, far, v - j)


func dome(plot: Plot, point: Vector2) -> float:
	LapSpy_small_town.lap("small_town:364")
	var on := plot.along(point)
	LapSpy_small_town.lap("small_town:365")
	return (LIP + CREST * sin(PI * on.x)) * (1.0 - 0.7 * pow(on.y, 4.0))


func lay_road(from: Vector2, to: Vector2, width: float, paved: bool) -> void:
	LapSpy_small_town.lap("small_town:369")
	var road := Road.new()
	LapSpy_small_town.lap("small_town:370")
	road.rect = Rect2(from, Vector2.ZERO).expand(to).grow(width * 0.5)
	LapSpy_small_town.lap("small_town:371")
	road.paved = paved
	LapSpy_small_town.lap("small_town:372")
	roads.append(road)


func lay_roads(row: Dictionary) -> void:
	LapSpy_small_town.lap("small_town:376")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:377")
		if plot.kind != OPEN:
			LapSpy_small_town.lap("small_town:378")
			continue
		LapSpy_small_town.lap("small_town:379")
		for direction: String in Grid.SIDES:
			LapSpy_small_town.lap("small_town:380")
			for far: String in catalogue.room_table.leads(plot.id, direction):
				LapSpy_small_town.lap("small_town:381")
				if not held.has(far) or held[far].kind != OPEN or int(far) <= int(plot.id):
					LapSpy_small_town.lap("small_town:382")
					continue
				LapSpy_small_town.lap("small_town:383")
				var other := held[far]
				LapSpy_small_town.lap("small_town:384")
				var corner := Vector2(other.rect.get_center().x, plot.rect.get_center().y)
				LapSpy_small_town.lap("small_town:385")
				var width := minf(STREET, minf(minf(plot.rect.size.x, plot.rect.size.y), minf(other.rect.size.x, other.rect.size.y)))
				LapSpy_small_town.lap("small_town:386")
				var paved := BakedRooms.word(catalogue, plot.id, "floor_terrain") in PAVED and BakedRooms.word(catalogue, far, "floor_terrain") in PAVED
				LapSpy_small_town.lap("small_town:387")
				lay_road(plot.rect.get_center(), corner, width, paved)
				LapSpy_small_town.lap("small_town:388")
				lay_road(corner, other.rect.get_center(), width, paved)
	LapSpy_small_town.lap("small_town:389")
	var enclosure := TypedRead.dict(row, "enclosure")
	LapSpy_small_town.lap("small_town:390")
	for gate: Dictionary in TypedRead.arr(enclosure, "gates"):
		LapSpy_small_town.lap("small_town:391")
		var side := Grid.SIDES.find(TypedRead.text(gate, "side"))
		LapSpy_small_town.lap("small_town:392")
		var entry := entry_of(TypedRead.text(gate, "room"))
		LapSpy_small_town.lap("small_town:393")
		if side < 0 or entry == null:
			LapSpy_small_town.lap("small_town:394")
			continue
		LapSpy_small_town.lap("small_town:395")
		var out := Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)
		LapSpy_small_town.lap("small_town:396")
		var across_gate := Vector2(absf(out.y), absf(out.x))
		LapSpy_small_town.lap("small_town:397")
		var offset := TypedRead.num(gate, "offset")
		LapSpy_small_town.lap("small_town:398")
		var along := offset if out.y != 0.0 else -offset
		LapSpy_small_town.lap("small_town:399")
		var spot := heart + across_gate * along / scale
		LapSpy_small_town.lap("small_town:400")
		var edge := rim.end if out.x + out.y > 0.0 else rim.position
		LapSpy_small_town.lap("small_town:401")
		var door := edge * out.abs() + spot * across_gate
		LapSpy_small_town.lap("small_town:402")
		var goal := entry.rect.get_center()
		LapSpy_small_town.lap("small_town:403")
		var inside := door - out * minf(10.0, absf((door - goal).dot(out)))
		LapSpy_small_town.lap("small_town:404")
		var turn := inside * out.abs() + goal * across_gate
		LapSpy_small_town.lap("small_town:405")
		lay_road(door, inside, HIGH_STREET, true)
		LapSpy_small_town.lap("small_town:406")
		lay_road(inside, turn, HIGH_STREET, true)
		LapSpy_small_town.lap("small_town:407")
		lay_road(turn, goal, HIGH_STREET, true)
		LapSpy_small_town.lap("small_town:408")
		var line := TypedRead.num(TypedRead.dict(enclosure, "lines"), Grid.SIDES[side])
		LapSpy_small_town.lap("small_town:409")
		var half_gate := TypedRead.num(enclosure, "gate_width") * GATE_SHARE * 0.5
		LapSpy_small_town.lap("small_town:410")
		lay_mouth(side, along, line, absf((door - heart).dot(out)) * scale, half_gate, HIGH_STREET * scale * 0.5)


func lay_mouth(side: int, across_at: float, far: float, near: float, half_far: float, half_near: float) -> void:
	LapSpy_small_town.lap("small_town:414")
	var mouth := Mouth.new()
	LapSpy_small_town.lap("small_town:415")
	mouth.side = side
	LapSpy_small_town.lap("small_town:416")
	mouth.across = across_at
	LapSpy_small_town.lap("small_town:417")
	mouth.far = far
	LapSpy_small_town.lap("small_town:418")
	mouth.near = near
	LapSpy_small_town.lap("small_town:419")
	mouth.half_far = half_far
	LapSpy_small_town.lap("small_town:420")
	mouth.half_near = half_near
	LapSpy_small_town.lap("small_town:421")
	mouths.append(mouth)


func entry_of(outside: String) -> Plot:
	LapSpy_small_town.lap("small_town:425")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:426")
		for direction: String in Grid.SIDES:
			LapSpy_small_town.lap("small_town:427")
			if plot.kind == OPEN and catalogue.room_table.leads(plot.id, direction).has(outside):
				LapSpy_small_town.lap("small_town:428")
				return plot
	LapSpy_small_town.lap("small_town:429")
	return null


func lines(axis: int) -> PackedFloat32Array:
	LapSpy_small_town.lap("small_town:433")
	var marks := PackedFloat32Array([rim.position[axis], rim.end[axis]])
	LapSpy_small_town.lap("small_town:434")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:435")
		var low := plot.rect.position[axis]
		LapSpy_small_town.lap("small_town:436")
		var high := plot.rect.end[axis]
		LapSpy_small_town.lap("small_town:437")
		if plot.kind == HOUSE:
			LapSpy_small_town.lap("small_town:438")
			marks.append_array([low, high])
		elif plot.kind == HOME:
			LapSpy_small_town.lap("small_town:440")
			marks.append_array([low - EDGE, low + EDGE, lerpf(low, high, 0.25), lerpf(low, high, 0.5), lerpf(low, high, 0.75), high - EDGE, high + EDGE])
	LapSpy_small_town.lap("small_town:441")
	for road: Road in roads:
		LapSpy_small_town.lap("small_town:442")
		marks.append_array([road.rect.position[axis], road.rect.end[axis]])
	LapSpy_small_town.lap("small_town:443")
	marks.sort()
	LapSpy_small_town.lap("small_town:444")
	var kept := PackedFloat32Array()
	LapSpy_small_town.lap("small_town:445")
	for mark: float in marks:
		LapSpy_small_town.lap("small_town:446")
		if mark < rim.position[axis] or mark > rim.end[axis]:
			LapSpy_small_town.lap("small_town:447")
			continue
		LapSpy_small_town.lap("small_town:448")
		if not kept.is_empty():
			LapSpy_small_town.lap("small_town:449")
			var last := kept[-1]
			LapSpy_small_town.lap("small_town:450")
			if mark - last <= FINEST:
				LapSpy_small_town.lap("small_town:451")
				continue
			LapSpy_small_town.lap("small_town:452")
			var parts := ceili((mark - last) / WIDEST)
			LapSpy_small_town.lap("small_town:453")
			for part: int in range(1, parts):
				LapSpy_small_town.lap("small_town:454")
				kept.append(lerpf(last, mark, float(part) / parts))
		LapSpy_small_town.lap("small_town:455")
		kept.append(mark)
	LapSpy_small_town.lap("small_town:456")
	return kept


static func span(marks: PackedFloat32Array, low: float, high: float) -> Vector2i:
	LapSpy_small_town.lap("small_town:460")
	return Vector2i(marks.bsearch(low - 0.01), marks.bsearch(high + 0.01) - 1)


func heights(xs: PackedFloat32Array, zs: PackedFloat32Array) -> PackedFloat32Array:
	LapSpy_small_town.lap("small_town:464")
	var wide := xs.size()
	LapSpy_small_town.lap("small_town:465")
	var found := PackedFloat32Array()
	LapSpy_small_town.lap("small_town:466")
	var totals := PackedFloat32Array()
	LapSpy_small_town.lap("small_town:467")
	var sums := PackedFloat32Array()
	LapSpy_small_town.lap("small_town:468")
	found.resize(wide * zs.size())
	LapSpy_small_town.lap("small_town:469")
	totals.resize(found.size())
	LapSpy_small_town.lap("small_town:470")
	sums.resize(found.size())
	LapSpy_small_town.lap("small_town:471")
	for j: int in zs.size():
		LapSpy_small_town.lap("small_town:472")
		for i: int in wide:
			LapSpy_small_town.lap("small_town:473")
			found[j * wide + i] = lay(xs[i], zs[j])
	LapSpy_small_town.lap("small_town:474")
	var solid: Dictionary[int, float] = {}
	LapSpy_small_town.lap("small_town:475")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:476")
		if plot.kind == OPEN:
			LapSpy_small_town.lap("small_town:477")
			continue
		LapSpy_small_town.lap("small_town:478")
		var reach := plot.rect.grow(APRON)
		LapSpy_small_town.lap("small_town:479")
		var cols := span(xs, reach.position.x, reach.end.x)
		LapSpy_small_town.lap("small_town:480")
		var rows := span(zs, reach.position.y, reach.end.y)
		LapSpy_small_town.lap("small_town:481")
		for j: int in range(rows.x, rows.y + 1):
			LapSpy_small_town.lap("small_town:482")
			for i: int in range(cols.x, cols.y + 1):
				LapSpy_small_town.lap("small_town:483")
				var point := Vector2(xs[i], zs[j])
				LapSpy_small_town.lap("small_town:484")
				var near := point.clamp(plot.rect.position, plot.rect.end)
				LapSpy_small_town.lap("small_town:485")
				var away := point.distance_to(near)
				LapSpy_small_town.lap("small_town:486")
				if away >= APRON:
					LapSpy_small_town.lap("small_town:487")
					continue
				LapSpy_small_town.lap("small_town:488")
				var node := j * wide + i
				LapSpy_small_town.lap("small_town:489")
				var over := dome(plot, near) if plot.kind == HOME and plot.along(point).x >= 0.0 else 0.0
				LapSpy_small_town.lap("small_town:490")
				var foot := stand_at(plot.floor, over)
				LapSpy_small_town.lap("small_town:491")
				if away == 0.0:
					LapSpy_small_town.lap("small_town:492")
					solid[node] = foot
					LapSpy_small_town.lap("small_town:493")
					continue
				LapSpy_small_town.lap("small_town:494")
				var weight := minf((APRON - away) / (APRON - DOORSTEP), 1.0)
				LapSpy_small_town.lap("small_town:495")
				totals[node] += weight
				LapSpy_small_town.lap("small_town:496")
				sums[node] += weight * lerpf(found[node], foot, weight)
	LapSpy_small_town.lap("small_town:497")
	for node: int in found.size():
		LapSpy_small_town.lap("small_town:498")
		if solid.has(node):
			LapSpy_small_town.lap("small_town:499")
			found[node] = solid[node]
		elif totals[node] > 0.0:
			LapSpy_small_town.lap("small_town:501")
			found[node] = sums[node] / totals[node]
	LapSpy_small_town.lap("small_town:502")
	for road: Road in roads:
		LapSpy_small_town.lap("small_town:503")
		var cols := span(xs, road.rect.position.x, road.rect.end.x)
		LapSpy_small_town.lap("small_town:504")
		var rows := span(zs, road.rect.position.y, road.rect.end.y)
		LapSpy_small_town.lap("small_town:505")
		for j: int in range(rows.x, rows.y + 1):
			LapSpy_small_town.lap("small_town:506")
			for i: int in range(cols.x, cols.y + 1):
				LapSpy_small_town.lap("small_town:507")
				found[j * wide + i] = maxf(found[j * wide + i], LIFT)
	LapSpy_small_town.lap("small_town:508")
	return found


static func turf(x: float, z: float) -> Color:
	LapSpy_small_town.lap("small_town:512")
	return TURF.lerp(FLECK, (sin(x * 0.11 + cos(z * 0.09) * 2.0) + 1.0) * 0.5)


func form() -> Form:
	LapSpy_small_town.lap("small_town:516")
	var made := Form.new()
	LapSpy_small_town.lap("small_town:517")
	if held.is_empty():
		LapSpy_small_town.lap("small_town:518")
		return made
	LapSpy_small_town.lap("small_town:519")
	add_ground(made)
	LapSpy_small_town.lap("small_town:520")
	add_houses(made)
	LapSpy_small_town.lap("small_town:521")
	add_homes(made)
	LapSpy_small_town.lap("small_town:522")
	return made


func add_ground(made: Form) -> void:
	LapSpy_small_town.lap("small_town:526")
	var xs := lines(0)
	LapSpy_small_town.lap("small_town:527")
	var zs := lines(1)
	LapSpy_small_town.lap("small_town:528")
	var wide := xs.size()
	LapSpy_small_town.lap("small_town:529")
	var tall := heights(xs, zs)
	LapSpy_small_town.lap("small_town:530")
	var ground := PackedInt32Array()
	LapSpy_small_town.lap("small_town:531")
	ground.resize(tall.size())
	LapSpy_small_town.lap("small_town:532")
	for road: Road in roads:
		LapSpy_small_town.lap("small_town:533")
		var cols := span(xs, road.rect.position.x - FINEST, road.rect.end.x + FINEST)
		LapSpy_small_town.lap("small_town:534")
		var rows := span(zs, road.rect.position.y - FINEST, road.rect.end.y + FINEST)
		LapSpy_small_town.lap("small_town:535")
		for j: int in range(rows.x, rows.y):
			LapSpy_small_town.lap("small_town:536")
			for i: int in range(cols.x, cols.y):
				LapSpy_small_town.lap("small_town:537")
				if road.rect.has_point(Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) * 0.5):
					LapSpy_small_town.lap("small_town:538")
					ground[j * wide + i] = maxi(ground[j * wide + i], 2 if road.paved else 1)
	LapSpy_small_town.lap("small_town:539")
	var built := standing()
	LapSpy_small_town.lap("small_town:540")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:541")
		if not built.has(plot.id):
			LapSpy_small_town.lap("small_town:542")
			continue
		LapSpy_small_town.lap("small_town:543")
		var cols := span(xs, plot.rect.position.x, plot.rect.end.x)
		LapSpy_small_town.lap("small_town:544")
		var rows := span(zs, plot.rect.position.y, plot.rect.end.y)
		LapSpy_small_town.lap("small_town:545")
		for j: int in range(rows.x, rows.y):
			LapSpy_small_town.lap("small_town:546")
			for i: int in range(cols.x, cols.y):
				LapSpy_small_town.lap("small_town:547")
				ground[j * wide + i] = -1
	LapSpy_small_town.lap("small_town:548")
	var normals := PackedVector3Array()
	LapSpy_small_town.lap("small_town:549")
	normals.resize(tall.size())
	LapSpy_small_town.lap("small_town:550")
	for j: int in zs.size():
		LapSpy_small_town.lap("small_town:551")
		for i: int in wide:
			LapSpy_small_town.lap("small_town:552")
			var west := maxi(i - 1, 0)
			LapSpy_small_town.lap("small_town:553")
			var east := mini(i + 1, wide - 1)
			LapSpy_small_town.lap("small_town:554")
			var north := maxi(j - 1, 0)
			LapSpy_small_town.lap("small_town:555")
			var south := mini(j + 1, zs.size() - 1)
			LapSpy_small_town.lap("small_town:556")
			normals[j * wide + i] = Vector3((tall[j * wide + west] - tall[j * wide + east]) / ((xs[east] - xs[west]) * scale), 1.0,
				(tall[north * wide + i] - tall[south * wide + i]) / ((zs[south] - zs[north]) * scale)).normalized()
	LapSpy_small_town.lap("small_town:558")
	var paints: Array[Color] = [Color.WHITE, HouseScans.mean_tone("earth"), HouseScans.mean_tone(PAVING[0], PAVING[1])]
	LapSpy_small_town.lap("small_town:559")
	for j: int in zs.size() - 1:
		LapSpy_small_town.lap("small_town:560")
		for i: int in wide - 1:
			LapSpy_small_town.lap("small_town:561")
			var kind := ground[j * wide + i]
			LapSpy_small_town.lap("small_town:562")
			var corners := PackedInt32Array([(j + 1) * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i, j * wide + i, j * wide + i + 1])
			LapSpy_small_town.lap("small_town:563")
			if kind < 0 or kind == 0 and maxf(maxf(tall[corners[0]], tall[corners[1]]), maxf(tall[corners[2]], tall[corners[4]])) <= 0.0:
				LapSpy_small_town.lap("small_town:564")
				continue
			LapSpy_small_town.lap("small_town:565")
			for corner: int in corners:
				LapSpy_small_town.lap("small_town:566")
				var x := xs[corner % wide]
				LapSpy_small_town.lap("small_town:567")
				var z := zs[floori(float(corner) / wide)]
				LapSpy_small_town.lap("small_town:568")
				made.point(at(x, tall[corner], z), normals[corner], paints[kind] if kind > 0 else turf(x, z))
	LapSpy_small_town.lap("small_town:569")
	for mouth: Mouth in mouths:
		LapSpy_small_town.lap("small_town:570")
		add_mouth(made, mouth, paints[2])


static func add_mouth(made: Form, mouth: Mouth, paint: Color) -> void:
	LapSpy_small_town.lap("small_town:574")
	var out := Vector3(Grid.OFFSETS[mouth.side].x, 0.0, -Grid.OFFSETS[mouth.side].y)
	LapSpy_small_town.lap("small_town:575")
	var right := Vector3(-out.z, 0.0, out.x)
	LapSpy_small_town.lap("small_town:576")
	var spine := out.abs().cross(Vector3.UP).abs() * mouth.across + Vector3.UP * LIFT
	LapSpy_small_town.lap("small_town:577")
	var corners: Array[Vector3] = [spine + out * mouth.far - right * mouth.half_far, spine + out * mouth.far + right * mouth.half_far,
		spine + out * mouth.near + right * mouth.half_near, spine + out * mouth.near - right * mouth.half_near]
	LapSpy_small_town.lap("small_town:579")
	for i: int in [0, 1, 2, 0, 2, 3]:
		LapSpy_small_town.lap("small_town:580")
		made.point(corners[i], Vector3.UP, paint)


func stands(crown: Dictionary) -> bool:
	LapSpy_small_town.lap("small_town:584")
	var rooms := TypedRead.arr(crown, "rooms")
	LapSpy_small_town.lap("small_town:585")
	return not rooms.is_empty() and not TypedRead.arr(TypedRead.dict(crown, "small"), "faces").is_empty() and TypedRead.arr(crown, "offsets").size() == rooms.size() and rooms.all(
		func(room: String) -> bool: return held.has(room) and held[room].kind == HOUSE)


func standing() -> Dictionary[String, String]:
	LapSpy_small_town.lap("small_town:590")
	var found: Dictionary[String, String] = {}
	LapSpy_small_town.lap("small_town:591")
	for anchor: String in crowns:
		LapSpy_small_town.lap("small_town:592")
		var crown := TypedRead.dict(crowns, anchor)
		LapSpy_small_town.lap("small_town:593")
		if stands(crown):
			LapSpy_small_town.lap("small_town:594")
			for room: String in TypedRead.arr(crown, "rooms"):
				LapSpy_small_town.lap("small_town:595")
				found[room] = anchor
	LapSpy_small_town.lap("small_town:596")
	return found


func pose_of(crown: Dictionary) -> Transform3D:
	LapSpy_small_town.lap("small_town:600")
	var anchor := held[TypedRead.text_of(TypedRead.arr(crown, "rooms")[0])]
	LapSpy_small_town.lap("small_town:601")
	var middle := anchor.rect.get_center()
	LapSpy_small_town.lap("small_town:602")
	return Transform3D(Basis.from_scale(Vector3(scale, scale * STEEP, scale)), at(middle.x, stand_at(anchor.floor), middle.y))


func add_houses(made: Form) -> void:
	LapSpy_small_town.lap("small_town:606")
	for anchor: String in crowns:
		LapSpy_small_town.lap("small_town:607")
		var crown := TypedRead.dict(crowns, anchor)
		LapSpy_small_town.lap("small_town:608")
		if not stands(crown):
			LapSpy_small_town.lap("small_town:609")
			continue
		LapSpy_small_town.lap("small_town:610")
		var pose := pose_of(crown)
		LapSpy_small_town.lap("small_town:611")
		var small := TypedRead.dict(crown, "small")
		LapSpy_small_town.lap("small_town:612")
		var shade := 1.0 + HouseKitCrown.shade_of(anchor) * 1.6
		LapSpy_small_town.lap("small_town:613")
		var tones: Array[Color] = []
		LapSpy_small_town.lap("small_town:614")
		for paint: Array in TypedRead.arr(small, "paints"):
			LapSpy_small_town.lap("small_town:615")
			var tone := HouseScans.mean_tone(TypedRead.text_of(paint[0]), TypedRead.text_of(paint[1]))
			LapSpy_small_town.lap("small_town:616")
			tones.append((tone.srgb_to_linear() * Color(shade, shade, shade)).linear_to_srgb())
		LapSpy_small_town.lap("small_town:617")
		for face: Array in TypedRead.arr(small, "faces"):
			LapSpy_small_town.lap("small_town:618")
			var corners := PackedVector3Array()
			LapSpy_small_town.lap("small_town:619")
			for i: int in range(1, face.size(), 3):
				LapSpy_small_town.lap("small_town:620")
				corners.append(pose * Vector3(TypedRead.num_of(face[i]), TypedRead.num_of(face[i + 1]), TypedRead.num_of(face[i + 2])))
			LapSpy_small_town.lap("small_town:621")
			made.fan(corners, tones[TypedRead.int_val(face[0])])


static func pane_pose(pane: Array) -> Transform3D:
	LapSpy_small_town.lap("small_town:625")
	var turned := Basis(Vector3.UP, deg_to_rad(TypedRead.num_of(pane[5])))
	LapSpy_small_town.lap("small_town:626")
	var size := Vector3(TypedRead.num_of(pane[3]), TypedRead.num_of(pane[4]), 0.02)
	LapSpy_small_town.lap("small_town:627")
	var corner := Vector3(TypedRead.num_of(pane[0]), TypedRead.num_of(pane[1]), TypedRead.num_of(pane[2]))
	LapSpy_small_town.lap("small_town:628")
	return Transform3D(turned * Basis.from_scale(size), corner + turned * (size * 0.5))


static func pane_row(crown: Dictionary, own: Transform3D) -> Dictionary:
	LapSpy_small_town.lap("small_town:632")
	for row: Dictionary in TypedRead.arr(crown, "placements"):
		LapSpy_small_town.lap("small_town:633")
		if HouseKitParts.is_pane(row) and HouseKitParts.point(row, "origin").distance_to(own.origin) < SAME_WINDOW:
			LapSpy_small_town.lap("small_town:634")
			return row
	LapSpy_small_town.lap("small_town:635")
	return {"origin": [own.origin.x, own.origin.y, own.origin.z], "yaw": rad_to_deg(own.basis.get_euler().y)}


func panes() -> HouseKitCrown.Panes:
	LapSpy_small_town.lap("small_town:639")
	var made := HouseKitCrown.Panes.new(str(space), false)
	LapSpy_small_town.lap("small_town:640")
	for anchor: String in crowns:
		LapSpy_small_town.lap("small_town:641")
		var crown := TypedRead.dict(crowns, anchor)
		LapSpy_small_town.lap("small_town:642")
		if not stands(crown):
			LapSpy_small_town.lap("small_town:643")
			continue
		LapSpy_small_town.lap("small_town:644")
		var pose := pose_of(crown)
		LapSpy_small_town.lap("small_town:645")
		made.lodge(crown, anchor, WindowLight.use_of(catalogue, TypedRead.arr(crown, "rooms")))
		LapSpy_small_town.lap("small_town:646")
		for pane: Array in TypedRead.arr(TypedRead.dict(crown, "small"), "panes"):
			LapSpy_small_town.lap("small_town:647")
			var own := pane_pose(pane)
			LapSpy_small_town.lap("small_town:648")
			made.add(pose * own, pane_row(crown, own))
	LapSpy_small_town.lap("small_town:649")
	return made


func add_homes(made: Form) -> void:
	LapSpy_small_town.lap("small_town:653")
	var count := 0
	LapSpy_small_town.lap("small_town:654")
	for plot: Plot in plots:
		LapSpy_small_town.lap("small_town:655")
		if plot.kind != HOME:
			LapSpy_small_town.lap("small_town:656")
			continue
		LapSpy_small_town.lap("small_town:657")
		var foot := plot.rect.get_center() + plot.out * plot.rect.size * 0.5
		LapSpy_small_town.lap("small_town:658")
		var spot := Transform3D(Basis(Vector3(plot.out.y, 0.0, -plot.out.x) * scale, Vector3.UP * scale * STEEP,
			Vector3(plot.out.x, 0.0, plot.out.y) * scale), at(foot.x, stand_at(plot.floor), foot.y))
		LapSpy_small_town.lap("small_town:660")
		var arch := PackedVector3Array()
		LapSpy_small_town.lap("small_town:661")
		for i: int in 9:
			LapSpy_small_town.lap("small_town:662")
			var turn := PI * i / 8.0
			LapSpy_small_town.lap("small_town:663")
			arch.append(spot * Vector3(FACE * cos(turn), 3.9 * pow(maxf(sin(turn), 0.0), 0.7), EDGE + 0.1))
		LapSpy_small_town.lap("small_town:664")
		made.fan(arch, HOME_STONE)
		LapSpy_small_town.lap("small_town:665")
		add_disc(made, spot, Vector2(0.0, 1.6), 1.9, EDGE + 0.25, HOME_RIM)
		LapSpy_small_town.lap("small_town:666")
		add_disc(made, spot, Vector2(0.0, 1.5), 1.45, EDGE + 0.4, HOME_DOORS[count % HOME_DOORS.size()])
		LapSpy_small_town.lap("small_town:667")
		for u: float in [-3.8, 3.8]:
			LapSpy_small_town.lap("small_town:668")
			add_disc(made, spot, Vector2(u, 1.8), 0.95, EDGE + 0.25, HOME_RIM)
			LapSpy_small_town.lap("small_town:669")
			add_disc(made, spot, Vector2(u, 1.8), 0.65, EDGE + 0.4, HOME_LIGHT)
		LapSpy_small_town.lap("small_town:670")
		count += 1


static func add_disc(made: Form, spot: Transform3D, middle: Vector2, radius: float, proud: float, colour: Color) -> void:
	LapSpy_small_town.lap("small_town:674")
	var ring := PackedVector3Array()
	LapSpy_small_town.lap("small_town:675")
	for i: int in 12:
		LapSpy_small_town.lap("small_town:676")
		var turn := TAU * i / 12.0
		LapSpy_small_town.lap("small_town:677")
		ring.append(spot * Vector3(middle.x + radius * cos(turn), maxf(middle.y + radius * sin(turn), 0.05), proud))
	LapSpy_small_town.lap("small_town:678")
	made.fan(ring, colour)
