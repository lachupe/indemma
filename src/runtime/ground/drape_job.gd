class_name DrapeJob
extends RefCounted

const TAKEN_ROWS: int = 4
const KEYS_AT_A_TIME: int = 64

var node: Node3D
var pieces: Array[MeshInstance3D] = []
var ground: Callable
var taken: Callable
var middle: float
var limited: bool
var joined: bool
var placed: Transform3D
var up: Vector3
var place: String
var under: Rect2
var land := PackedFloat32Array()
var marked := PackedByteArray()
var parts: Array[SettlementHouses.Part] = []
var most: float = 0.0
var task: int = -1
var rows_read: int = 0
var rows_marked: int = 0
var pieces_read: int = 0
var bounded := PackedFloat32Array()
var readings: Dictionary[Vector2i, float] = {}
var wanted: Array[Vector2i] = []
var wanted_read: int = 0
var waiting: bool = false

func _init(of: Node3D, of_pieces: Array[MeshInstance3D], land_of: Callable, level: float, bounded_to_land: bool = false,
		paved: bool = false, taken_of: Callable = Callable()) -> void:
	SettlementHouses.unstand(of_pieces)
	node = of
	for piece: MeshInstance3D in of_pieces:
		if not Placement.is_foot(piece) and piece.mesh != null:
			pieces.append(piece)
	ground = land_of
	middle = level
	limited = bounded_to_land
	joined = paved
	if limited and not joined:
		taken = taken_of
	placed = node.transform
	up = node.basis.inverse() * Vector3.UP
	place = SettlementHouses.place_of(node)
	under = Placement.drape_extent(node, pieces)
	if limited:
		var count: Vector2i = Placement.bend_columns(under)
		land.resize(count.x * count.y)

static func runs_later() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	return DisplayServer.get_name() != "headless" and loop != null and loop.get_script() == null

func now() -> float:
	read()
	work()
	if waiting:
		read_wanted()
		bend()
	return apply()

func step(until: int) -> bool:
	if task < 0:
		var held: DrapeJob = self
		var then: Callable = func() -> void: held.work()
		if waiting:
			if not read_wanted(until):
				return false
			waiting = false
			then = func() -> void: held.bend()
		elif not read(until):
			return false
		task = Workers.start(then, null, true, "Settlement lay")
		return false
	if not Workers.is_done(task):
		return false
	Workers.wait_and_forget(task)
	task = -1
	if waiting:
		return false
	apply()
	return true

func cancel() -> void:
	Workers.let_go(task)
	task = -1

func read(until: int = -1) -> bool:
	var count: Vector2i = Placement.bend_columns(under)
	while limited and rows_read < count.y:
		Placement.read_land(land, under, ground, rows_read)
		rows_read += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	while taken.is_valid() and rows_marked < count.y:
		var rows: int = mini(TAKEN_ROWS, count.y - rows_marked)
		var found: PackedByteArray = taken.call(SettlementHouses.Footprint.nodes_of(under, rows_marked, rows))
		marked.append_array(found)
		rows_marked += rows
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	while pieces_read < pieces.size():
		if parts.size() == pieces_read:
			parts.append(SettlementHouses.Part.new(pieces[pieces_read]))
		var part: SettlementHouses.Part = parts[pieces_read]
		if GpuReadback.at_hand(part.built) or part.read_surface():
			pieces_read += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	return true

func read_wanted(until: int = -1) -> bool:
	while wanted_read < wanted.size():
		for key: Vector2i in wanted.slice(wanted_read, wanted_read + KEYS_AT_A_TIME):
			var spot: Vector2 = Vector2(key) * Placement.DRAPE_STEP
			readings[key] = ground.call(Vector3(spot.x, 0.0, spot.y))
		wanted_read += KEYS_AT_A_TIME
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	return true

func work() -> void:
	for part: SettlementHouses.Part in parts:
		part.read_surfaces()
	var steep: bool = Placement.span_of(land) > Placement.STEEP_SPAN
	if limited and not joined and (steep or taken.is_valid()):
		var spot := SettlementHouses.Footprint.new(under, land, marked)
		if steep or not spot.taken.is_empty():
			var stood: float = SettlementHouses.stand(parts, placed, up, spot, steep, place)
			if is_finite(stood):
				most = stood
				return
	if limited:
		bounded = Placement.bounded_land(land, Placement.bend_columns(under))
		if bounded.is_empty():
			want()
			return
	bend()

func want() -> void:
	var found: Dictionary[Vector2i, bool] = {}
	for part: SettlementHouses.Part in parts:
		for surface: Dictionary in part.surfaces:
			var arrays: Array = surface["arrays"]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				found[key_of(placed * (part.to_node * vertex))] = true
	wanted.assign(found.keys())
	waiting = true

static func key_of(in_parent: Vector3) -> Vector2i:
	return Vector2i(roundi(in_parent.x / Placement.DRAPE_STEP), roundi(in_parent.z / Placement.DRAPE_STEP))

func bend() -> void:
	var down: float = Placement.own_ground(placed, parts)
	for part: SettlementHouses.Part in parts:
		var to_node: Transform3D = part.to_node
		var back: Transform3D = to_node.affine_inverse()
		var bent := ArrayMesh.new()
		for surface: int in range(part.surfaces.size()):
			var read_surface: Dictionary = part.surfaces[surface]
			var source: Array = read_surface["arrays"]
			var arrays: Array = source.duplicate()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in range(vertices.size()):
				var in_node: Vector3 = to_node * vertices[i]
				var key: Vector2i = key_of(placed * in_node)
				if not readings.has(key):
					var spot: Vector2 = Vector2(key) * Placement.DRAPE_STEP
					var read_at: float = Placement.bounded_at(bounded, under, spot) if limited else ground.call(Vector3(spot.x, 0.0, spot.y))
					readings[key] = read_at
				var rise: float = readings[key] - middle - Placement.DRAPE_SINK - down
				most = maxf(most, absf(rise))
				vertices[i] = back * (in_node + up * rise)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			var kind: int = read_surface["primitive"]
			var primitive := kind as Mesh.PrimitiveType
			var levels: Dictionary = read_surface["levels"]
			if levels.is_empty():
				GpuReadback.add_held(bent, primitive, arrays)
			else:
				GpuReadback.add_surface(bent, primitive, arrays, [], levels)
			var material: Material = read_surface["material"]
			bent.surface_set_material(surface, material)
		part.mesh = bent

func apply() -> float:
	for part: SettlementHouses.Part in parts:
		if part.known != null:
			part.built.set_meta(SettlementHouses.SPLIT, part.known)
		if part.mesh == null and not part.turned:
			continue
		part.piece.set_meta(Placement.DRAPED, part.built)
		if part.turned:
			part.piece.set_meta(SettlementHouses.POSE, part.to_node)
			part.piece.transform = part.turn
		else:
			part.piece.mesh = part.mesh
	node.set_meta(Placement.DRAPED, most)
	return most
