extends RefCounted

const _Place = preload("res://tools/great_way_stage/place.gd")
const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const _Carving = preload("res://tools/great_way_stage/moria_carving.gd")
const _Corner = preload("res://tools/great_way_stage/corner_place.gd")
const _Stones = preload("res://tools/great_way_stage/moria_stones.gd")
const BENDS := 12
const PROPPED := 0.1
const LIP := 0.035
const SNAPS := 9
const WINDOW := 128


class Wall extends RefCounted:
	var from: Vector2
	var run: Vector2
	var into: Vector2
	var long: float

	func _init(start: Vector2, end: Vector2, inward: Vector2) -> void:
		from = start
		run = (end - start).normalized()
		long = start.distance_to(end)
		into = inward

	func spot(along: float, high: float, out: float = 0.0) -> Vector3:
		var here := from + run * along + into * out
		return Vector3(here.x, high, -here.y)

	func facing() -> Vector3:
		return Vector3(into.x, 0.0, -into.y)


class Work extends _Carving.Carver:
	static var _looks: Dictionary[String, Material] = {}
	var data: Dictionary
	var bounds: Dictionary
	var stair: Dictionary
	var carrier: Vector2
	var by_day: bool
	var hall: float

	func _init(from: Dictionary, holder: Vector2, day: bool) -> void:
		super(Node3D.new(), _looks)
		data = from
		bounds = TypedRead.dict(from, "bounds")
		stair = TypedRead.dict(from, "stair")
		carrier = holder
		by_day = day
		hall = TypedRead.num(bounds, "floor")
		materials = looks()
		light = tone
		_Stones.hang_lamp(materials, Vector3(carrier.x, ground(carrier.x), -carrier.y))

	func apart(name: String, make: Callable) -> void:
		var whole := root
		if not name.is_empty():
			root = Node3D.new()
			root.name = name
			whole.add_child(root)
		for role: String in materials:
			sheets[role] = GreatWay.Sheet.new()
		make.call()
		hang_all()
		root = whole

	func bound(name: String) -> float:
		return TypedRead.num(bounds, name)

	func part(name: String) -> Dictionary:
		return TypedRead.dict(data, name)

	func ground(x: float) -> float:
		var foot := TypedRead.num(stair, "foot")
		return hall * clampf((x - foot) / (TypedRead.num(stair, "top") - foot), 0.0, 1.0)

	func tone(spot: Vector3) -> float:
		var held := part("light")
		var away := Vector2(spot.x, -spot.z).distance_to(carrier)
		var lamp := (1.0 - smoothstep(TypedRead.num(held, "near"), TypedRead.num(held, "far"), away)) \
				* (1.0 - smoothstep(TypedRead.num(held, "low"), TypedRead.num(held, "high"), spot.y - ground(spot.x)))
		if not by_day:
			return lamp
		return maxf(lamp, TypedRead.num(held, "day") * smoothstep(TypedRead.num(held, "day_from"), TypedRead.num(held, "day_full"), spot.x))

	func looks() -> Dictionary[String, Material]:
		if not _looks.is_empty():
			return _looks
		var stones: Dictionary[String, StandardMaterial3D] = {}
		var rough := part("roughness")
		for name: String in rough:
			stones[name] = _Stones.stone(OS.get_environment("MORIA_STONES"), name, TypedRead.num(rough, name))
		var clean := _Corner.looks(stones, part("roles"), StandardMaterial3D.new())
		clean.erase("figure")
		clean["joint"] = clean["pale"]
		clean["floor"] = clean["pale"]
		_Stones.polish(clean, part("polish"))
		var foot := TypedRead.num(stair, "foot")
		var spread := _Stones.spread(part("age"), Vector4(bound("west"), bound("east"), bound("half"), 0.0), feet(),
			Vector4(foot, 1.0e6, tread(), TypedRead.num(stair, "top") - foot))
		for role: String in clean:
			spread["edge"] = Vector2(0.0, TypedRead.num(stair, "edge")) if role == "pale" else Vector2.ZERO
			var asked := spread
			if role == "pale":
				asked = _Stones.stair_spread(part("age"), spread, foot, TypedRead.num(stair, "top"))
			elif role == "joint":
				asked = _Stones.joint_spread(part("age"), spread)
			elif role == "break":
				asked = _Stones.loose_spread(part("age"), spread)
			_looks[role] = _Stones.aged(clean[role] as StandardMaterial3D, asked, false)
		_looks["night"] = bare(Color.BLACK)
		_looks["sky"] = bare(Color(0.86, 0.92, 1.0))
		return _looks

	func bare(paint: Color) -> StandardMaterial3D:
		var made := StandardMaterial3D.new()
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		made.albedo_color = paint
		return made

	func feet() -> PackedVector3Array:
		var found := PackedVector3Array()
		var held := part("piers")
		var reach := TypedRead.num(held, "foot") * TypedRead.num(held, "grow")
		for along: Variant in TypedRead.arr(held, "along"):
			for hand: float in [-1.0, 1.0]:
				found.append(Vector3(TypedRead.num_of(along), TypedRead.num(held, "off") * hand, reach))
		return found

	func tread() -> float:
		return (TypedRead.num(stair, "top") - TypedRead.num(stair, "foot")) / TypedRead.num(stair, "steps")

	func half_of_step(k: int) -> float:
		var narrow := TypedRead.num(stair, "clear") + TypedRead.num(stair, "kerb")
		var from := TypedRead.num(stair, "flare_from")
		return lerpf(narrow, bound("half"), smoothstep(from, TypedRead.num(stair, "steps") - 1.0, k))

	func floors() -> void:
		var west := bound("west")
		var east := bound("east")
		var half := bound("half")
		var top := TypedRead.num(stair, "top")
		var shade := TypedRead.num(data, "hall_tone")
		var slabs := part("slabs")
		face("floor", at(west, -half, 0), at(top, -half, 0), at(top, half, 0), at(west, half, 0), Vector3.UP, shade)
		joints(slabs, west, top, half, 0.0, TypedRead.num(slabs, "tone"))
		face("floor", at(top, -half, hall), at(east, -half, hall), at(east, half, hall), at(top, half, hall), Vector3.UP, shade)
		joints(slabs, top, east, half, hall, TypedRead.num(slabs, "tone"))

	func steps() -> void:
		var rise := TypedRead.num(stair, "rise")
		var kerb := TypedRead.num(stair, "kerb")
		var last := TypedRead.num(stair, "clear") + kerb
		for k: int in TypedRead.int_of(stair, "steps"):
			var x0 := TypedRead.num(stair, "foot") + tread() * k
			var x1 := x0 + tread()
			var y := rise * (k + 1)
			var half := half_of_step(k)
			face("pale", at(x0, -half, y), at(x1, -half, y), at(x1, half, y), at(x0, half, y), Vector3.UP)
			var lip := y - LIP
			face("pale", at(x0, -half, y - rise), at(x0, half, y - rise), at(x0, half, lip), at(x0, -half, lip), Vector3.LEFT, 0.75)
			face("pale", at(x0, -half, lip), at(x0, half, lip), at(x0, half, y), at(x0, -half, y), Vector3.LEFT, 0.25)
			for hand: float in [-1.0, 1.0]:
				if half > last and k > 0:
					face("body", at(x0, hand * last, 0), at(x0, hand * half, 0), at(x0, hand * half, y - rise), at(x0, hand * last, y - rise), Vector3.LEFT)
				if is_equal_approx(half, bound("half")):
					continue
				face("body", at(x0, hand * half, 0), at(x1, hand * half, 0), at(x1, hand * half, y), at(x0, hand * half, y), Vector3(0, 0, -hand))
				var inner := hand * (half - kerb)
				solid("dark", Vector3(x0, minf(inner, hand * half), y - 0.02), Vector3(x1, maxf(inner, hand * half), y + TypedRead.num(stair, "kerb_high")), 0.04)
			last = half

	func pierced(wall: Wall, from: float, to: float, low: float, high: float, holes: Array[Rect2]) -> void:
		var columns: Array[float] = [from, to]
		var rows: Array[float] = [low, high]
		for hole: Rect2 in holes:
			for x: float in [hole.position.x, hole.end.x]:
				if x > from and x < to:
					columns.append(x)
			for y: float in [hole.position.y, hole.end.y]:
				if y > low and y < high:
					rows.append(y)
		columns.sort()
		rows.sort()
		for i: int in columns.size() - 1:
			for j: int in rows.size() - 1:
				var middle := Vector2(columns[i] + columns[i + 1], rows[j] + rows[j + 1]) * 0.5
				if columns[i + 1] - columns[i] < 0.001 or rows[j + 1] - rows[j] < 0.001 \
						or holes.any(func(hole: Rect2) -> bool: return hole.has_point(middle)):
					continue
				face("body", wall.spot(columns[i], rows[j]), wall.spot(columns[i + 1], rows[j]), wall.spot(columns[i + 1], rows[j + 1]),
					wall.spot(columns[i], rows[j + 1]), wall.facing())

	func reveal(wall: Wall, hole: Rect2, deep: float, climb: float, end: String, floored: bool) -> void:
		var near: Array[Vector3] = [wall.spot(hole.position.x, hole.position.y), wall.spot(hole.end.x, hole.position.y),
			wall.spot(hole.end.x, hole.end.y), wall.spot(hole.position.x, hole.end.y)]
		var far: Array[Vector3] = []
		for corner: Vector3 in near:
			far.append(corner - wall.facing() * deep + Vector3.UP * climb)
		var heart := (near[0] + near[2]) * 0.5
		for i: int in 4:
			var j := (i + 1) % 4
			var role := "floor" if i == 0 and floored else "body"
			face(role, near[i], near[j], far[j], far[i], heart - (near[i] + near[j]) * 0.5, 1.0 if i == 0 and floored else 0.5)
		face(end, far[0], far[1], far[2], far[3], wall.facing())

	func box(wall: Wall, role: String, along: Vector2, high: Vector2, out: float, bevel: float, back: float = 0.05) -> void:
		var a := wall.from + wall.run * along.x - wall.into * back
		var b := wall.from + wall.run * along.y + wall.into * out
		solid(role, Vector3(minf(a.x, b.x), minf(a.y, b.y), high.x), Vector3(maxf(a.x, b.x), maxf(a.y, b.y), high.y), bevel)

	func courses(wall: Wall, from: float, to: float, low: float, gaps: Array[Vector2]) -> void:
		var held := part("wall")
		var marks: Array[float] = [from]
		for gap: Vector2 in gaps:
			marks.append_array([gap.x, gap.y])
		marks.append(to)
		for i: int in range(0, marks.size(), 2):
			box(wall, "dark", Vector2(marks[i], marks[i + 1]), Vector2(low, low + TypedRead.num(held, "base")), 0.22, 0.08)
		var string := TypedRead.num(held, "string")
		box(wall, "dark", Vector2(from, to), Vector2(string, string + 0.5), 0.28, 0.1)

	func frame(wall: Wall, hole: Rect2) -> void:
		var wide := 0.6
		for x: float in [hole.position.x - wide, hole.end.x]:
			box(wall, "dark", Vector2(x, x + wide), Vector2(hole.position.y, hole.end.y), 0.3, 0.05)
		box(wall, "dark", Vector2(hole.position.x - wide - 0.15, hole.end.x + wide + 0.15), Vector2(hole.end.y, hole.end.y + 0.8), 0.4, 0.08)

	func side(hand: float) -> void:
		var west := bound("west")
		var east := bound("east")
		var half := bound("half")
		var top := TypedRead.num(stair, "top") - west
		var north := part("north")
		var x := TypedRead.num(north, "x") - west
		var open := TypedRead.num(north, "half")
		var way := Rect2(x - open, hall, open * 2.0, TypedRead.num(north, "high"))
		var wall := Wall.new(Vector2(west, half * hand), Vector2(east, half * hand), Vector2(0, -hand))
		var holes: Array[Rect2] = []
		var gaps: Array[Vector2] = []
		if hand > 0.0:
			holes.append(way)
			gaps.append(Vector2(way.position.x - 0.6, way.end.x + 0.6))
		pierced(wall, 0.0, top, 0.0, arch(half), holes)
		pierced(wall, top, wall.long, hall, arch(half), holes)
		courses(wall, 0.0, top, 0.0, [])
		courses(wall, top, wall.long, hall, gaps)
		for along: Variant in TypedRead.arr(part("piers"), "along"):
			var middle := TypedRead.num_of(along) - west
			var wide := TypedRead.num(part("wall"), "respond")
			box(wall, "body", Vector2(middle - wide, middle + wide), Vector2(hall, arch(half)), TypedRead.num(part("wall"), "out"), 0.08)
		if hand > 0.0:
			frame(wall, way)
			reveal(wall, way, TypedRead.num(north, "long"), 0.0, "night", true)

	func iron_door() -> void:
		var half := bound("half")
		var held := part("iron_door")
		var open := TypedRead.num(held, "half")
		var high := TypedRead.num(held, "high")
		var deep := TypedRead.num(held, "deep")
		var wall := Wall.new(Vector2(bound("west"), -half), Vector2(bound("west"), half), Vector2(1, 0))
		var hole := Rect2(half - open, 0.0, open * 2.0, high)
		pierced(wall, 0.0, wall.long, 0.0, bound("crown"), [hole])
		courses(wall, 0.0, wall.long, 0.0, [Vector2(hole.position.x - 0.6, hole.end.x + 0.6)])
		frame(wall, hole)
		reveal(wall, hole, deep, 0.0, "dark", true)
		for hand: int in 2:
			var from := hole.position.x + open * hand
			for row: int in 4:
				var y := 0.5 + 1.6 * row
				box(wall, "dark", Vector2(from + 0.12, from + open - 0.12), Vector2(y, y + 0.35), 0.12 - deep, 0.03, deep)

	func east_end() -> void:
		var half := bound("half")
		var wall := Wall.new(Vector2(bound("east"), -half), Vector2(bound("east"), half), Vector2(-1, 0))
		var held := part("east_door")
		var open := TypedRead.num(held, "half")
		var door := Rect2(half - open, hall, open * 2.0, TypedRead.num(held, "high"))
		var end := "sky" if by_day else "night"
		var holes: Array[Rect2] = [door]
		var shafts := part("shafts")
		var wide := TypedRead.num(shafts, "half")
		for off: Variant in TypedRead.arr(shafts, "off"):
			holes.append(Rect2(half + TypedRead.num_of(off) - wide, TypedRead.num(shafts, "low"), wide * 2.0, TypedRead.num(shafts, "high")))
		pierced(wall, 0.0, wall.long, hall, bound("crown"), holes)
		courses(wall, 0.0, wall.long, hall, [Vector2(door.position.x - 0.6, door.end.x + 0.6)])
		frame(wall, door)
		reveal(wall, door, TypedRead.num(held, "long"), 0.0, "night", true)
		for i: int in range(1, holes.size()):
			reveal(wall, holes[i], TypedRead.num(shafts, "long"), TypedRead.num(shafts, "climb"), end, false)
		var leaf := Vector3(0.3, TypedRead.num(held, "high") - 0.3, open - 0.1)
		var east := bound("east")
		block("dark", Transform3D(Basis(Vector3.UP, 1.12) * Basis(Vector3.BACK, 0.07), at(east - 1.8, open + 0.95, hall + leaf.y * 0.5 - 0.02)), leaf)
		var lifted := leaf.y * sin(PROPPED)
		var prop := Vector3(0.8, lifted * 0.8, 0.6)
		var seat := Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.BACK, PI * 0.5 - PROPPED),
			at(east - 9.0, -open - 2.6, hall + (lifted + leaf.x) * 0.5 - 0.02))
		var under := seat * Vector3(0.0, leaf.y * 0.3, 0.0)
		snapped_leaf(seat, leaf)
		block("break", Transform3D(Basis(Vector3.UP, 0.8), Vector3(under.x, hall + prop.y * 0.5 - 0.02, under.z)), prop)
		for i: int in 14:
			var size := 0.15 + 0.35 * pow(noise(i, 3.0), 2.0)
			var spot := at(east - 1.0 - 7.0 * noise(i, 1.0), (3.4 + 5.0 * noise(i, 2.0)) * (1.0 if i % 3 == 0 else -1.0), hall + size * 0.35)
			block("break", Transform3D(Basis(Vector3(noise(i, 5.0), 1.0, noise(i, 6.0)).normalized(), TAU * noise(i, 4.0)), spot), Vector3(size, size * 0.8, size * 1.3))

	func snapped_leaf(seat: Transform3D, size: Vector3) -> void:
		var half := size * 0.5
		var ends: Array[float] = []
		for i: int in SNAPS + 1:
			ends.append(half.y - (0.15 if i % 2 == 0 else 0.55) - 0.7 * noise(i, 9.0))
		for hand: float in [-1.0, 1.0]:
			var out := seat.basis * Vector3(hand, 0.0, 0.0)
			for i: int in SNAPS:
				var z0 := lerpf(-half.z, half.z, float(i) / SNAPS)
				var z1 := lerpf(-half.z, half.z, float(i + 1) / SNAPS)
				var x := half.x * hand
				face("dark", seat * Vector3(x, -half.y, z0), seat * Vector3(x, -half.y, z1), seat * Vector3(x, ends[i + 1], z1),
					seat * Vector3(x, ends[i], z0), out)
			var edge := half.z * hand
			var end := ends[0] if hand < 0.0 else ends[SNAPS]
			face("dark", seat * Vector3(-half.x, -half.y, edge), seat * Vector3(half.x, -half.y, edge), seat * Vector3(half.x, end, edge),
				seat * Vector3(-half.x, end, edge), seat.basis * Vector3(0.0, 0.0, hand))
		face("dark", seat * Vector3(-half.x, -half.y, -half.z), seat * Vector3(half.x, -half.y, -half.z), seat * Vector3(half.x, -half.y, half.z),
			seat * Vector3(-half.x, -half.y, half.z), seat.basis * Vector3.DOWN)
		for i: int in SNAPS:
			var z0 := lerpf(-half.z, half.z, float(i) / SNAPS)
			var z1 := lerpf(-half.z, half.z, float(i + 1) / SNAPS)
			face("break", seat * Vector3(-half.x, ends[i], z0), seat * Vector3(half.x, ends[i], z0), seat * Vector3(half.x, ends[i + 1], z1),
				seat * Vector3(-half.x, ends[i + 1], z1), seat.basis * Vector3.UP)

	func block(role: String, seat: Transform3D, size: Vector3) -> void:
		for axis: int in 3:
			for hand: float in [-1.0, 1.0]:
				var out := Vector3.ZERO
				var right := Vector3.ZERO
				var up := Vector3.ZERO
				out[axis] = size[axis] * 0.5 * hand
				right[(axis + 1) % 3] = size[(axis + 1) % 3] * 0.5
				up[(axis + 2) % 3] = size[(axis + 2) % 3] * 0.5
				face(role, seat * (out - right - up), seat * (out + right - up), seat * (out + right + up), seat * (out - right + up), seat.basis * out)

	func arch(n: float) -> float:
		var off := TypedRead.num(part("piers"), "off")
		var spring := bound("spring")
		if absf(n) <= off:
			return lerpf(bound("crown"), spring, pow(absf(n) / off, 1.7))
		return spring + TypedRead.num(part("ribs"), "aisle_rise") * sin(PI * 0.5 * (absf(n) - off) / (bound("half") - off))

	func bends() -> Array[float]:
		var off := TypedRead.num(part("piers"), "off")
		var half := bound("half")
		var found: Array[float] = [-half]
		for i: int in range(1, 4):
			found.append(lerpf(-half, -off, i / 4.0))
		for i: int in BENDS + 1:
			found.append(lerpf(-off, off, float(i) / BENDS))
		for i: int in range(1, 5):
			found.append(lerpf(off, half, i / 4.0))
		return found

	func vault() -> void:
		var curve := bends()
		var held := part("ribs")
		var wide := TypedRead.num(held, "half")
		var deep := TypedRead.num(held, "deep")
		var piers := part("piers")
		for i: int in curve.size() - 1:
			var n0 := curve[i]
			var n1 := curve[i + 1]
			var y0 := arch(n0)
			var y1 := arch(n1)
			face("body", at(bound("west"), n0, y0), at(bound("east"), n0, y0), at(bound("east"), n1, y1), at(bound("west"), n1, y1), Vector3.DOWN)
			for along: Variant in TypedRead.arr(piers, "along"):
				var x := TypedRead.num_of(along)
				face("body", at(x - wide, n0, y0 - deep), at(x + wide, n0, y0 - deep), at(x + wide, n1, y1 - deep), at(x - wide, n1, y1 - deep), Vector3.DOWN)
				for hand: float in [-1.0, 1.0]:
					face("body", at(x + wide * hand, n0, y0 - deep), at(x + wide * hand, n1, y1 - deep), at(x + wide * hand, n1, y1),
						at(x + wide * hand, n0, y0), Vector3(hand, 0, 0), 0.6)

	func within() -> void:
		floors()
		steps()
		vault()
		piers()

	func piers() -> void:
		var held := part("piers")
		var off := TypedRead.num(held, "off")
		var top := bound("spring") - TypedRead.num(part("ribs"), "deep") + 0.1
		for along: Variant in TypedRead.arr(held, "along"):
			for hand: float in [-1.0, 1.0]:
				pier(TypedRead.num_of(along), off * hand, hall, top, held, TypedRead.num(held, "grow"))

	func window_shape(half: Array, soft: float) -> ImageTexture:
		var picture := Image.create(WINDOW, WINDOW, true, Image.FORMAT_RGB8)
		for y: int in WINDOW:
			for x: int in WINDOW:
				var off := (Vector2(x + 0.5, y + 0.5) / WINDOW * 2.0 - Vector2.ONE).abs()
				var across := 1.0 - smoothstep(-soft, soft, off.x - TypedRead.num_of(half[0]))
				var down := 1.0 - smoothstep(-soft, soft, off.y - TypedRead.num_of(half[1]))
				picture.set_pixel(x, y, Color.WHITE * (across * down))
		picture.generate_mipmaps()
		return ImageTexture.create_from_image(picture)

	func sun() -> void:
		var held := part("sun")
		var shafts := part("shafts")
		var paint := TypedRead.arr(held, "colour")
		var opening := window_shape(TypedRead.arr(held, "patch"), TypedRead.num(held, "soft"))
		var high := TypedRead.num(shafts, "low") + TypedRead.num(shafts, "high") * 0.5
		for off: Variant in TypedRead.arr(shafts, "off"):
			var n := TypedRead.num_of(off)
			var beam := SpotLight3D.new()
			beam.light_color = Color(TypedRead.num_of(paint[0]), TypedRead.num_of(paint[1]), TypedRead.num_of(paint[2]))
			beam.light_energy = TypedRead.num(held, "energy")
			beam.spot_range = TypedRead.num(held, "range")
			beam.spot_angle = TypedRead.num(held, "angle")
			beam.spot_angle_attenuation = 0.15
			beam.shadow_enabled = true
			beam.light_projector = opening
			var from := at(bound("east") - 0.2, n, high)
			beam.transform = Transform3D(Basis.IDENTITY, from).looking_at(at(bound("east") - TypedRead.num(held, "reach"), n - TypedRead.num(held, "aside"), hall), Vector3.UP)
			root.add_child(beam)


static func show_sides(built: _Place.Built, eye: Vector3, whole: bool) -> void:
	for name: String in ["north", "south", "west", "east"]:
		(built.root.get_node(NodePath(name)) as Node3D).visible = true
	if not whole:
		for side: Node3D in hidden_sides(built, eye):
			side.visible = false


static func hidden_sides(built: _Place.Built, eye: Vector3) -> Array[Node3D]:
	var bounds := TypedRead.dict(built.data, "bounds")
	var half := TypedRead.num(bounds, "half")
	var beyond: Dictionary[String, bool] = {"north": eye.z < -half, "south": eye.z > half,
		"west": eye.x < TypedRead.num(bounds, "west"), "east": eye.x > TypedRead.num(bounds, "east")}
	var found: Array[Node3D] = []
	for name: String in beyond:
		if beyond[name]:
			found.append(built.root.get_node(NodePath(name)) as Node3D)
	return found


static func build(data: Dictionary, carrier: Vector2, day: bool) -> _Place.Built:
	var built := _Place.Built.new()
	var spare := built.root
	var work := Work.new(data, carrier, day)
	built.root = work.root
	spare.free()
	built.data = data
	work.apart("", work.within)
	work.apart("north", work.side.bind(1.0))
	work.apart("south", work.side.bind(-1.0))
	work.apart("west", work.iron_door)
	work.apart("east", work.east_end)
	if day:
		work.sun()
	built.own_count = work.triangles
	return built
