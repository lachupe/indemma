extends RefCounted

const _Place = preload("res://tools/great_way_stage/place.gd")
const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const _Carving = preload("res://tools/great_way_stage/moria_carving.gd")
const _Corner = preload("res://tools/great_way_stage/corner_place.gd")
const _Stones = preload("res://tools/great_way_stage/moria_stones.gd")
const JOINT := 0.02
const STUMP := 0.7
const BRACKETS: Array[int] = [1, 3, 5, 7, 10]
const ROWS: Array[float] = [0.0, 1.0, 3.0, 6.0, 9.0, 12.0, 16.0, 20.0, 25.0, 30.0]
const PROFILE: Array[float] = [0.17, 0.2, 0.26, 0.28, 0.28, 0.2, 0.12, 0.05, 0.0, 0.0]
const RUNES: Array[Array] = [
	[Vector2(0.0, 0.5), Vector2(0.26, 0.36), Vector2(0.0, 0.34), Vector2(0.26, 0.2)],
	[Vector2(0.0, 0.5), Vector2(0.24, 0.37), Vector2(0.24, 0.37), Vector2(0.0, 0.24)],
	[Vector2(0.0, 0.3), Vector2(0.24, 0.5), Vector2(0.0, 0.3), Vector2(0.24, 0.1)],
	[Vector2(-0.16, 0.34), Vector2(0.16, 0.18)],
	[Vector2(0.26, 0.0), Vector2(0.26, 0.5), Vector2(0.0, 0.5), Vector2(0.26, 0.24)],
	[Vector2(0.0, 0.32), Vector2(0.2, 0.5), Vector2(0.0, 0.32), Vector2(-0.2, 0.5)]]


class Work extends RefCounted:
	static var _looks: Dictionary[String, Material] = {}
	static var _figure: _Carving.Figure
	var built := _Place.Built.new()
	var data: Dictionary
	var stair: Dictionary
	var bounds: Dictionary
	var colours: Dictionary
	var plaza := GreatWay.Sheet.new()
	var lines := GreatWay.Sheet.new()
	var cheek := GreatWay.Sheet.new()
	var carver: _Carving.Carver
	var over: _Carving.Carver
	var stumps: _Carving.Carver
	var night := GreatWay.Sheet.new()
	var gap_sheet := GreatWay.Sheet.new()
	var bone_sheet := GreatWay.Sheet.new()
	var tree_sheet := GreatWay.Sheet.new()
	var pool_at := 0.0
	var pool_north := 0.0
	var pool_west := Vector2.ZERO
	var pool_east := Vector2.ZERO

	func _init(from: Dictionary, room: int, carrier: Vector2) -> void:
		data = from
		built.data = from
		stair = TypedRead.dict(from, "stair")
		bounds = TypedRead.dict(from, "bounds")
		colours = TypedRead.dict(from, "colours")
		carver = _Carving.Carver.new(built.root, looks())
		over = aside("over")
		stumps = aside("stumps")
		stumps.root.visible = false
		for entry: Variant in TypedRead.arr(from, "pools"):
			var held := TypedRead.dict_of(entry)
			if TypedRead.int_of(held, "room") == room:
				pool_at = TypedRead.num(held, "at")
				pool_west = reach_of(TypedRead.arr(held, "west"))
				pool_east = reach_of(TypedRead.arr(held, "east"))
		if carrier.is_finite():
			var moved := carrier.x - pool_at
			var widest := maxf(pool_west.y, pool_east.y)
			pool_west.y = maxf(pool_west.y, minf(widest, pool_west.y + moved))
			pool_east.y = maxf(pool_east.y, minf(widest, pool_east.y - moved))
			pool_at = carrier.x
			pool_north = carrier.y
		_Stones.hang_lamp(carver.materials, Vector3(pool_at, ground(pool_at), -pool_north))

	func aside(name: String) -> _Carving.Carver:
		var place := Node3D.new()
		place.name = name
		built.root.add_child(place)
		return _Carving.Carver.new(place, carver.materials)

	func reach_of(values: Array) -> Vector2:
		return Vector2(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]))

	func colour(name: String) -> Color:
		return rgb(TypedRead.arr(colours, name))

	func rgb(values: Array) -> Color:
		return Color(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]))

	static func noise(a: float, b: float) -> float:
		return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

	func at(x: float, n: float, y: float) -> Vector3:
		return Vector3(x, y, -n)

	func pool(x: float) -> float:
		var reach := pool_west if x < pool_at else pool_east
		return 1.0 - smoothstep(reach.x, reach.y, absf(x - pool_at))

	func dim(spot: Vector3) -> float:
		var across := TypedRead.arr(data, "across")
		return pool(spot.x) * (1.0 - smoothstep(TypedRead.num_of(across[0]), TypedRead.num_of(across[1]), absf(spot.z + pool_north)))

	func top_height() -> float:
		return TypedRead.num(stair, "rise") * TypedRead.num(stair, "steps") * 2.0

	func flight_long() -> float:
		return TypedRead.num(stair, "tread") * TypedRead.num(stair, "steps")

	func wear_at(n: float) -> float:
		var half := TypedRead.num(stair, "lane") * 0.5
		return TypedRead.num(stair, "wear") * maxf(0.0, 1.0 - n * n / (half * half))

	func tri(sheet: GreatWay.Sheet, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, paint: Color, tones: Vector3) -> void:
		sheet.triangle(a, b, c, toward, tones, paint)

	func flat(sheet: GreatWay.Sheet, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, paint: Color, shade: float) -> void:
		var tones := Vector4(dim(a), dim(b), dim(c), dim(d)) * shade
		tri(sheet, a, b, c, toward, paint, Vector3(tones.x, tones.y, tones.z))
		tri(sheet, a, c, d, toward, paint, Vector3(tones.x, tones.z, tones.w))

	func patch(sheet: GreatWay.Sheet, x0: float, x1: float, n0: float, n1: float, y: float, paint: Color, shade: float) -> void:
		flat(sheet, at(x0, n0, y), at(x1, n0, y), at(x1, n1, y), at(x0, n1, y), Vector3.UP, paint, shade)

	func cuts(n0: float, n1: float) -> PackedFloat32Array:
		var half := TypedRead.num(stair, "lane") * 0.5
		var found := PackedFloat32Array([n0])
		for i: int in range(floori(n0) + 1, ceili(n1)):
			if absf(i) <= half and i - n0 > 0.05 and n1 - i > 0.05:
				found.append(i)
		found.append(n1)
		return found

	func cut_step() -> Vector2:
		var half := TypedRead.num(stair, "width") * 0.5
		return Vector2(-half, half)

	func stair_floor() -> void:
		var tread := TypedRead.num(stair, "tread")
		var rise := TypedRead.num(stair, "rise")
		var steps := roundi(TypedRead.num(stair, "steps"))
		var foot := TypedRead.num(stair, "foot")
		var second := foot + flight_long() + TypedRead.num(stair, "landing")
		for flight: int in 2:
			var from := foot if flight == 0 else second
			var base := 0.0 if flight == 0 else rise * steps
			for k: int in steps:
				var x0 := from + tread * k
				step(x0, x0 + tread, base + rise * k, base + rise * (k + 1), flight * steps + k)
		var x := foot + flight_long()
		var deep := TypedRead.num(stair, "landing") / 4.0
		for i: int in 4:
			slab_top(x + deep * i, x + deep * (i + 1), cut_step(), rise * steps)
		cheeks()

	func slab_top(x0: float, x1: float, piece: Vector2, y: float, share: float = 1.0) -> void:
		var spans := cuts(piece.x, piece.y)
		for i: int in spans.size() - 1:
			sloped(x0, x1, spans[i], spans[i + 1], y, colour("stair"), share)

	func sloped(x0: float, x1: float, n0: float, n1: float, y: float, paint: Color, shade: float) -> void:
		flat(built.paving, at(x0, n0, y - wear_at(n0)), at(x1, n0, y - wear_at(n0)), at(x1, n1, y - wear_at(n1)),
			at(x0, n1, y - wear_at(n1)), Vector3.UP, paint, shade)

	func step(x0: float, x1: float, under: float, y: float, row: int) -> void:
		var nose := TypedRead.num(stair, "nose")
		var lip := TypedRead.num(stair, "lip")
		var paint := colour("stair")
		for part: Vector3 in chipped(cut_step(), row):
			var piece := Vector2(part.x, part.y)
			var broken := part.z > 0.0
			var front := x0 + 0.09 if broken else x0 - nose
			var drop := 0.1 if broken else lip
			slab_top(front, front + TypedRead.num(stair, "edge"), piece, y)
			slab_top(front + TypedRead.num(stair, "edge"), x1, piece, y, TypedRead.num(stair, "tread_tone"))
			var spans := cuts(piece.x, piece.y)
			for i: int in spans.size() - 1:
				var n0 := spans[i]
				var n1 := spans[i + 1]
				var high0 := y - wear_at(n0)
				var high1 := y - wear_at(n1)
				if broken:
					flat(built.paving, at(front, n0, high0), at(x0, n0, high0 - drop), at(x0, n1, high1 - drop), at(front, n1, high1),
						Vector3(-1, 1, 0), paint, 0.75)
				else:
					flat(built.paving, at(front, n0, high0), at(front, n0, high0 - drop), at(front, n1, high1 - drop), at(front, n1, high1),
						Vector3.LEFT, paint, 1.0)
					flat(built.paving, at(front, n0, high0 - drop), at(x0, n0, high0 - drop), at(x0, n1, high1 - drop),
						at(front, n1, high1 - drop), Vector3.DOWN, paint, 0.3)
				flat(built.paving, at(x0, n0, under - wear_at(n0)), at(x0, n1, under - wear_at(n1)), at(x0, n1, high1 - drop),
					at(x0, n0, high0 - drop), Vector3.LEFT, paint, 0.55)

	func chipped(piece: Vector2, row: int) -> PackedVector3Array:
		var clear := TypedRead.num(stair, "lane") * 0.5
		var found := PackedVector3Array()
		var from := piece.x
		var reach := piece.x
		while reach < piece.y - 6.0:
			var wide := 0.5 + 1.1 * noise(reach, row)
			var here := reach + 0.4 + (5.0 - wide) * noise(row, reach)
			var walked := 1.0 - clampf((absf(here) - clear) / 12.0, 0.0, 1.0)
			if noise(reach + 1.0, row) < lerpf(0.12, 0.5, walked) and (here > clear or here + wide < -clear):
				found.append(Vector3(from, here, 0.0))
				found.append(Vector3(here, here + wide, 1.0))
				from = here + wide
			reach += 6.0
		found.append(Vector3(from, piece.y, 0.0))
		return found

	func cheeks() -> void:
		var half := TypedRead.num(stair, "width") * 0.5
		var wide := TypedRead.num(stair, "cheek")
		var over := TypedRead.num(stair, "cheek_high")
		var mid := top_height() * 0.5
		var foot := TypedRead.num(stair, "foot")
		var runs: Array[Vector4] = [Vector4(foot, foot + flight_long(), 0.0, mid),
			Vector4(foot + flight_long(), foot + flight_long() + TypedRead.num(stair, "landing"), mid, mid),
			Vector4(foot + flight_long() + TypedRead.num(stair, "landing"), TypedRead.num(stair, "top"), mid, top_height())]
		var paint := colour("wall")
		for run: Vector4 in runs:
			for hand: float in [-1.0, 1.0]:
				var inner := half * hand
				var outer := (half + wide) * hand
				flat(cheek, at(run.x, inner, run.z + over), at(run.y, inner, run.w + over), at(run.y, outer, run.w + over),
					at(run.x, outer, run.z + over), Vector3.UP, paint, 1.0)
				flat(cheek, at(run.x, inner, 0.0), at(run.y, inner, 0.0), at(run.y, inner, run.w + over),
					at(run.x, inner, run.z + over), Vector3(0, 0, hand), paint, 0.8)
		for hand: float in [-1.0, 1.0]:
			flat(cheek, at(foot, half * hand, 0.0), at(foot, (half + wide) * hand, 0.0), at(foot, (half + wide) * hand, over),
				at(foot, half * hand, over), Vector3.LEFT, paint, 0.8)

	func hall_floor() -> void:
		var west := TypedRead.num(bounds, "west")
		var foot := TypedRead.num(stair, "foot")
		var half := TypedRead.num(bounds, "half")
		for i: int in roundi((foot - west) / 2.0):
			for j: int in roundi(half):
				patch(built.paving, west + 2.0 * i, west + 2.0 * i + 2.0, 2.0 * j - half, 2.0 * j - half + 2.0, 0.0, colour("hall"), 1.0)

	func hall_slabs() -> void:
		carver.light = dim
		var slabs := TypedRead.dict(data, "slabs")
		carver.joints(slabs, TypedRead.num(bounds, "west"), TypedRead.num(stair, "foot"), TypedRead.num(bounds, "half"), 0.0, TypedRead.num(slabs, "tone"))

	func plaza_floor() -> void:
		var flats := TypedRead.num(data, "hex")
		var radius := flats / sqrt(3.0)
		var half := TypedRead.num(bounds, "half")
		var west := TypedRead.num(stair, "top")
		var east := TypedRead.num(bounds, "east")
		var y := top_height()
		var mouth := TypedRead.dict(data, "mouth")
		var x := TypedRead.num(mouth, "x")
		var side := TypedRead.num(mouth, "width") * 0.5
		var end := -half - TypedRead.num(mouth, "long")
		var rects: Array[PackedVector2Array] = [
			PackedVector2Array([Vector2(west, -half), Vector2(east, -half), Vector2(east, half), Vector2(west, half)]),
			PackedVector2Array([Vector2(x - side, end), Vector2(x + side, end), Vector2(x + side, -half), Vector2(x - side, -half)])]
		for i: int in roundi((east - west) / 2.0):
			for j: int in roundi(half):
				var n := -half + 2.0 * j
				patch(gap_sheet, west + 2.0 * i, west + 2.0 * i + 2.0, n, n + 2.0, y - 0.012, colour("joint"), 1.0)
		for i: int in 4:
			var n := lerpf(-half, end, i / 4.0)
			patch(gap_sheet, x - side, x + side, lerpf(-half, end, (i + 1) / 4.0), n, y - 0.012, colour("joint"), 1.0 - (i + 1) / 4.0)
		var rows := ceili(-end / (radius * 1.5)) + 1
		for row: int in range(-rows, rows + 1):
			for column: int in range(0, ceili((east - west) / flats) + 1):
				var centre := Vector2(west + flats * column + (flats * 0.5 if posmod(row, 2) == 1 else 0.0), radius * 1.5 * row)
				var hex := PackedVector2Array()
				for corner: int in 6:
					hex.append(centre + Vector2.from_angle(PI / 2.0 + PI / 3.0 * corner) * (radius - JOINT))
				for rect: PackedVector2Array in rects:
					for piece: PackedVector2Array in Geometry2D.intersect_polygons(hex, rect):
						hexagon(piece, y)
		courses(y)

	func hexagon(piece: PackedVector2Array, y: float) -> void:
		var middle := Vector2.ZERO
		for point: Vector2 in piece:
			middle += point / piece.size()
		var heart := at(middle.x, middle.y, y)
		for e: int in piece.size():
			var a := at(piece[e].x, piece[e].y, y)
			var b := at(piece[(e + 1) % piece.size()].x, piece[(e + 1) % piece.size()].y, y)
			tri(plaza, heart, a, b, Vector3.UP, colour("plaza"), Vector3(plaza_tone(heart), plaza_tone(a), plaza_tone(b)))

	func plaza_tone(spot: Vector3) -> float:
		var past := (spot.z - TypedRead.num(bounds, "half")) / TypedRead.num(TypedRead.dict(data, "mouth"), "long")
		return dim(spot) * (1.0 - clampf(past, 0.0, 1.0))

	func courses(y: float) -> void:
		var mouth := TypedRead.dict(data, "mouth")
		var held := TypedRead.dict(mouth, "courses")
		var wide := TypedRead.num(held, "wide") * 0.5
		var north := TypedRead.num(held, "north")
		var south := -TypedRead.num(bounds, "half")
		var count := roundi((north - south) / TypedRead.num(held, "long"))
		for hand: float in [-1.0, 1.0]:
			var x := TypedRead.num(mouth, "x") + TypedRead.num(held, "off") * hand
			for i: int in count:
				var far := lerpf(south, north, float(i) / count)
				var near := lerpf(south, north, float(i + 1) / count)
				patch(gap_sheet, x - wide, x + wide, far, near, y + 0.004, colour("joint"), 1.0)
				patch(plaza, x - wide + JOINT, x + wide - JOINT, far + JOINT, near - JOINT, y + 0.008, colour("course"), 1.0)

	func ground(x: float) -> float:
		var foot := TypedRead.num(stair, "foot")
		var rest := foot + flight_long()
		var again := rest + TypedRead.num(stair, "landing")
		var mid := top_height() * 0.5
		if x <= rest:
			return clampf((x - foot) / flight_long(), 0.0, 1.0) * mid
		if x <= again:
			return mid
		return mid + clampf((x - again) / flight_long(), 0.0, 1.0) * mid

	func level(x: float) -> float:
		var foot := TypedRead.num(stair, "foot")
		var again := foot + flight_long() + TypedRead.num(stair, "landing")
		var rise := TypedRead.num(stair, "rise")
		var tread := TypedRead.num(stair, "tread")
		var steps := TypedRead.num(stair, "steps")
		if x < foot:
			return 0.0
		if x >= TypedRead.num(stair, "top"):
			return top_height()
		if x < foot + flight_long():
			return rise * (floorf((x - foot) / tread) + 1.0)
		if x < again:
			return rise * steps
		return rise * (steps + floorf((x - again) / tread) + 1.0)

	func face(sheet: GreatWay.Sheet, corners: Array[Vector3], toward: Vector3, paint: Color, tones: Vector4) -> void:
		tri(sheet, corners[0], corners[1], corners[2], toward, paint, Vector3(tones.x, tones.y, tones.z))
		tri(sheet, corners[0], corners[2], corners[3], toward, paint, Vector3(tones.x, tones.z, tones.w))

	func even(sheet: GreatWay.Sheet, corners: Array[Vector3], toward: Vector3, paint: Color, tone: float) -> void:
		face(sheet, corners, toward, paint, Vector4.ONE * tone)

	func spot_on(wall: Dictionary[String, Vector2], along: float, high: float, out: float) -> Vector3:
		var from: Vector2 = wall["from"]
		var run: Vector2 = wall["run"]
		var into: Vector2 = wall["into"]
		var here := from + run * along + into * out
		return at(here.x, here.y, ground(here.x - into.x * out) + high)

	func wall_tone(wall: Dictionary[String, Vector2], along: float) -> float:
		var from: Vector2 = wall["from"]
		var run: Vector2 = wall["run"]
		var here := from + run * along
		if run.x == 0.0:
			return end_wall(wall) * (1.0 - smoothstep(10.0, 26.0, absf(here.y - pool_north)))
		return pool(here.x)

	func end_wall(wall: Dictionary[String, Vector2]) -> float:
		var from: Vector2 = wall["from"]
		var run: Vector2 = wall["run"]
		return 1.0 if run.x != 0.0 else 1.0 - smoothstep(24.0, 32.0, absf(from.x - pool_at))

	func line_tone(wall: Dictionary[String, Vector2], along: float) -> float:
		return maxf(wall_tone(wall, along), 0.25 * end_wall(wall))

	func toward_room(wall: Dictionary[String, Vector2]) -> Vector3:
		var into: Vector2 = wall["into"]
		return Vector3(into.x, 0.0, -into.y)

	func profile(high: float) -> float:
		for i: int in ROWS.size() - 1:
			if high <= ROWS[i + 1]:
				return lerpf(PROFILE[i], PROFILE[i + 1], (high - ROWS[i]) / (ROWS[i + 1] - ROWS[i]))
		return 0.0

	func pane(wall: Dictionary[String, Vector2], a: float, b: float, low: float, high: float, out: float, paint: Color, shade: float) -> void:
		var tones := Vector4(wall_tone(wall, a), wall_tone(wall, b), wall_tone(wall, b), wall_tone(wall, a))
		tones *= Vector4(profile(low), profile(low), profile(high), profile(high)) * shade
		face(built.dressed, [spot_on(wall, a, low, out), spot_on(wall, b, low, out), spot_on(wall, b, high, out),
			spot_on(wall, a, high, out)], toward_room(wall), paint, tones)

	func stretch(wall: Dictionary[String, Vector2], a: float, b: float, first: int) -> void:
		for row: int in range(first, ROWS.size() - 1):
			pane(wall, a, b, ROWS[row], ROWS[row + 1], 0.0, colour("wall"), 1.0)

	func wall_line(from: Vector2, to: Vector2, into: Vector2, breaks: PackedFloat32Array) -> Dictionary[String, Vector2]:
		var wall: Dictionary[String, Vector2] = {"from": from, "run": (to - from).normalized(), "into": into}
		var long := from.distance_to(to)
		var marks := PackedFloat32Array(breaks)
		for i: int in ceili(long / 4.0):
			marks.append(4.0 * i)
		marks.append(long)
		marks.sort()
		for i: int in marks.size() - 1:
			if marks[i + 1] - marks[i] < 0.01:
				continue
			stretch(wall, marks[i], marks[i + 1], 0)
		return wall

	func walls() -> void:
		var west := TypedRead.num(bounds, "west")
		var east := TypedRead.num(bounds, "east")
		var half := TypedRead.num(bounds, "half")
		var foot := TypedRead.num(stair, "foot")
		var mid := foot + flight_long()
		var ramp := PackedFloat32Array([foot - west, mid - west, mid + TypedRead.num(stair, "landing") - west, TypedRead.num(stair, "top") - west])
		var north := wall_line(Vector2(west, half), Vector2(east, half), Vector2(0, -1), ramp)
		var south: Dictionary[String, Vector2] = {"from": Vector2(west, -half), "run": Vector2(1, 0), "into": Vector2(0, 1)}
		var marks := PackedFloat32Array(ramp)
		var shut: Array[Vector2] = []
		for name: String in ["throat", "mouth"]:
			var door := TypedRead.dict(data, name)
			var near := TypedRead.num(door, "x") - TypedRead.num(door, "width") * 0.5 - west
			var far := near + TypedRead.num(door, "width")
			var spare := TypedRead.num(door, "pier", 0.0)
			marks.append_array(PackedFloat32Array([near, far]))
			shut.append(Vector2(near - spare, far + spare))
		marks.append(east - west)
		for i: int in ceili((east - west) / 4.0):
			marks.append(4.0 * i)
		marks.sort()
		for i: int in marks.size() - 1:
			var a := marks[i]
			var b := marks[i + 1]
			if b - a < 0.01:
				continue
			var high := opening_over(a + west, b + west)
			var first := 0
			while ROWS[first] < high:
				first += 1
			if ROWS[first] > high:
				pane(south, a, b, high, ROWS[first], 0.0, colour("wall"), 1.0)
			stretch(south, a, b, first)
		var back := wall_line(Vector2(west, -half), Vector2(west, half), Vector2(1, 0), PackedFloat32Array())
		var front := wall_line(Vector2(east, half), Vector2(east, -half), Vector2(-1, 0), PackedFloat32Array())
		for wall: Dictionary[String, Vector2] in [north, south]:
			panels(wall, east - west, shut)
		carvings(north, TypedRead.num(stair, "top") - west + 2.0, east - west - 2.0)
		carvings(front, 8.0, half * 2.0 - 8.0)
		frame(front, half * 2.0 - 7.0, 2.0, 5.0, 5.5)
		doors(back, half)
		for hand: float in [-1.0, 1.0]:
			sconce(back, half + 6.0 * hand, 7.0)

	func opening_over(a: float, b: float) -> float:
		for name: String in ["throat", "mouth"]:
			var door := TypedRead.dict(data, name)
			var half := TypedRead.num(door, "width") * 0.5
			if a > TypedRead.num(door, "x") - half - 0.01 and b < TypedRead.num(door, "x") + half + 0.01:
				return TypedRead.num(door, "high")
		return 0.0

	func line(wall: Dictionary[String, Vector2], a: Vector2, b: Vector2, thick: float, paint: Color, tone: float, out: float) -> void:
		var side := (b - a).normalized().orthogonal() * thick * 0.5
		var corners: Array[Vector3] = []
		for point: Vector2 in [a + side, b + side, b - side, a - side]:
			corners.append(spot_on(wall, point.x, point.y, out))
		even(lines, corners, toward_room(wall), paint, tone)

	func frame(wall: Dictionary[String, Vector2], along: float, low: float, wide: float, tall: float) -> void:
		var tone := line_tone(wall, along) * 0.3
		var corners := PackedVector2Array([Vector2(along, low), Vector2(along + wide, low), Vector2(along + wide, low + tall),
			Vector2(along, low + tall)])
		for i: int in 4:
			line(wall, corners[i], corners[(i + 1) % 4], 0.22, colour("rune"), tone, 0.05)

	func panels(wall: Dictionary[String, Vector2], long: float, shut: Array[Vector2]) -> void:
		var into: Vector2 = wall["into"]
		var count := floori(long / 8.0)
		for i: int in count:
			var along := 2.5 + 8.0 * i
			if into.y > 0.0 and shut.any(func(gap: Vector2) -> bool: return along + 3.0 > gap.x and along < gap.y):
				continue
			var tone := wall_tone(wall, along + 1.5)
			frame(wall, along, 3.0, 3.0, 5.0)
			for column: int in 4:
				for row: int in 6:
					var here := Vector2(along + 0.45 + 0.7 * column, 3.4 + 0.72 * row)
					var rune := RUNES[floori(noise(i * 7 + column, row) * RUNES.size()) % RUNES.size()]
					line(wall, here, here + Vector2(0.0, 0.5), 0.07, colour("rune"), tone * 0.32, 0.04)
					for stroke: int in range(0, rune.size(), 2):
						var tail: Vector2 = rune[stroke]
						var tip: Vector2 = rune[stroke + 1]
						line(wall, here + tail, here + tip, 0.06, colour("rune"), tone * 0.32, 0.045)
			if i in BRACKETS:
				sconce(wall, along + 5.5, 7.0)

	func sconce(wall: Dictionary[String, Vector2], along: float, high: float) -> void:
		var tone := maxf(wall_tone(wall, along) * 0.8, 0.04)
		var root := spot_on(wall, along, high, 0.0)
		var plate := spot_on(wall, along, high, 0.14)
		var paint := colour("fixture")
		if noise(along, high) < 0.4:
			hole(wall, along, high, tone)
			limb(built.dressed, spot_on(wall, along, high - 0.7, 0.0), spot_on(wall, along, high - 0.75, 0.35), 0.13, 0.1, 6, paint, tone)
			return
		limb(built.dressed, root, plate, 0.45, 0.4, 8, paint, tone)
		var tip := spot_on(wall, along, high + 0.35, 1.1)
		limb(built.dressed, plate, tip, 0.15, 0.13, 6, paint, tone)
		var snapped := spot_on(wall, along + 0.35, high - 0.2, 1.35)
		limb(built.dressed, tip, snapped, 0.13, 0.07, 6, paint, tone)

	func hole(wall: Dictionary[String, Vector2], along: float, high: float, tone: float) -> void:
		var middle := spot_on(wall, along, high, 0.02)
		var rim := PackedVector3Array()
		var core := PackedVector3Array()
		for i: int in 9:
			var turn := Vector2.from_angle(TAU * i / 9.0) * (0.4 + 0.45 * noise(along, i))
			rim.append(spot_on(wall, along + turn.x, high + turn.y * 0.8, 0.03))
			core.append(spot_on(wall, along + turn.x * 0.35, high + turn.y * 0.3, 0.03))
		for i: int in 9:
			var j := (i + 1) % 9
			var lit := tone * (0.7 + 0.6 * noise(i, along))
			face(built.stone, [core[i], core[j], rim[j], rim[i]], toward_room(wall), Color.WHITE, Vector4(lit * 0.3, lit * 0.3, lit, lit))
			tri(built.stone, middle, core[i], core[j], toward_room(wall), Color.WHITE, Vector3(0.03, lit * 0.3, lit * 0.3))

	func carvings(wall: Dictionary[String, Vector2], from: float, to: float) -> void:
		var along := from
		while along + 7.0 <= to:
			var tone := line_tone(wall, along + 3.5) * 0.35
			for ring: int in 3:
				var last := Vector2(along + 0.5 * ring, 8.5)
				for i: int in range(1, 9):
					var t := i / 8.0
					var here := Vector2(along + 0.5 * ring + (7.0 - ring) * t,
						8.5 + (8.0 - 1.4 * ring) * (1.0 - pow(absf(2.0 * t - 1.0), 1.7)))
					line(wall, last, here, 0.18, colour("rune"), tone, 0.06)
					last = here
			along += 8.0

	func doors(wall: Dictionary[String, Vector2], axis: float) -> void:
		var paint := colour("door")
		var lit := line_tone(wall, axis)
		var shape: Array[PackedVector2Array] = [
			PackedVector2Array([Vector2(-3.5, 0.05), Vector2(-3.5, 6.0), Vector2(-2.9, 7.6), Vector2(-1.7, 8.7), Vector2(0, 9.2),
				Vector2(1.7, 8.7), Vector2(2.9, 7.6), Vector2(3.5, 6.0), Vector2(3.5, 0.05)]),
			PackedVector2Array([Vector2(0, 0.05), Vector2(0, 9.2)]),
			PackedVector2Array([Vector2(-3.0, 0.05), Vector2(-3.0, 6.2), Vector2(-2.2, 7.6), Vector2(0, 8.6), Vector2(2.2, 7.6),
				Vector2(3.0, 6.2), Vector2(3.0, 0.05)]),
			PackedVector2Array([Vector2(-1.3, 7.0), Vector2(-1.3, 7.6), Vector2(-0.65, 7.25), Vector2(0, 7.9), Vector2(0.65, 7.25),
				Vector2(1.3, 7.6), Vector2(1.3, 7.0), Vector2(-1.3, 7.0)]),
			PackedVector2Array([Vector2(-1.1, 5.6), Vector2(1.1, 5.6), Vector2(0.45, 5.2), Vector2(0.45, 4.6), Vector2(0.9, 4.2),
				Vector2(-0.9, 4.2), Vector2(-0.45, 4.6), Vector2(-0.45, 5.2), Vector2(-1.1, 5.6)])]
		for stroke: PackedVector2Array in shape:
			for i: int in stroke.size() - 1:
				line(wall, stroke[i] + Vector2(axis, 0), stroke[i + 1] + Vector2(axis, 0), 0.13, paint, 0.42 * lit, 0.05)
		for hand: float in [-1.0, 1.0]:
			var heart := Vector2(axis + hand * 1.7, 3.0)
			for i: int in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0) * (0.85 if i % 2 == 0 else 0.45)
				line(wall, heart, heart + ray, 0.08, paint, 0.5 * lit, 0.05)

	func limb(sheet: GreatWay.Sheet, a: Vector3, b: Vector3, from: float, to: float, sides: int, paint: Color, tone: float) -> void:
		var axis := (b - a).normalized()
		var right := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.BACK).normalized()
		var up := axis.cross(right)
		for i: int in sides:
			var here := right * cos(TAU * i / sides) + up * sin(TAU * i / sides)
			var next := right * cos(TAU * (i + 1) / sides) + up * sin(TAU * (i + 1) / sides)
			var shade := tone * (0.75 + 0.25 * maxf(0.0, (here + next).normalized().y))
			even(sheet, [a + here * from, a + next * from, b + next * to, b + here * to], here + next, paint, shade)
			tri(sheet, a, a + here * from, a + next * from, -axis, paint, Vector3.ONE * tone * 0.6)
			tri(sheet, b, b + here * to, b + next * to, axis, paint, Vector3.ONE * tone)

	func vault() -> void:
		var west := TypedRead.num(bounds, "west")
		var east := TypedRead.num(bounds, "east")
		var half := TypedRead.num(bounds, "half")
		var high := TypedRead.num(bounds, "high")
		for i: int in ceili((east - west) / 16.0):
			var x0 := west + 16.0 * i
			var x1 := minf(x0 + 16.0, east)
			even(built.dressed, [at(x0, -half, high), at(x1, -half, high), at(x1, half, high), at(x0, half, high)], Vector3.DOWN,
				Color.BLACK, 0.0)
		var low := ROWS[ROWS.size() - 1]
		for x: float in [west, east]:
			even(built.dressed, [at(x, -half, low), at(x, half, low), at(x, half, high), at(x, -half, high)],
				Vector3(signf(west + east - 2.0 * x), 0, 0), Color.BLACK, 0.0)
		for n: float in [-half, half]:
			even(built.dressed, [at(west, n, low), at(east, n, low), at(east, n, high), at(west, n, high)],
				Vector3(0, 0, signf(n)), Color.BLACK, 0.0)
		var ribs := TypedRead.dict(data, "ribs")
		for along: Variant in TypedRead.arr(ribs, "along"):
			rib(TypedRead.num_of(along), ribs)

	func arch_at(n: float, ribs: Dictionary) -> float:
		return lerpf(TypedRead.num(ribs, "crown"), TypedRead.num(ribs, "spring"), pow(absf(n) / TypedRead.num(bounds, "half"), 1.7))

	func rib(x: float, ribs: Dictionary) -> void:
		var half := TypedRead.num(bounds, "half")
		var wide := TypedRead.num(ribs, "wide") * 0.5
		var deep := TypedRead.num(ribs, "deep")
		var paint := colour("wall")
		var tone := pool(x) * 0.1
		for i: int in 32:
			var n0 := -half + half * i / 16.0
			var n1 := -half + half * (i + 1) / 16.0
			var y0 := arch_at(n0, ribs)
			var y1 := arch_at(n1, ribs)
			even(built.dressed, [at(x - wide, n0, y0 - deep), at(x + wide, n0, y0 - deep), at(x + wide, n1, y1 - deep),
				at(x - wide, n1, y1 - deep)], Vector3.DOWN, paint, tone)
			for hand: float in [-1.0, 1.0]:
				even(built.dressed, [at(x + wide * hand, n0, y0 - deep), at(x + wide * hand, n1, y1 - deep), at(x + wide * hand, n1, y1),
					at(x + wide * hand, n0, y0)], Vector3(hand, 0, 0), paint, tone * 0.6)
		var pier := TypedRead.dict(ribs, "pier")
		var grow := TypedRead.num(pier, "grow")
		var stand := ground(x - TypedRead.num(pier, "foot") * grow)
		carver.light = pier_light
		over.light = pier_light
		stumps.light = pier_light
		for hand: float in [-1.0, 1.0]:
			var side := carver if hand > 0.0 else over
			side.wall_line = half + 0.01
			side.pier(x, half * hand, stand, TypedRead.num(ribs, "spring") + 0.5, pier, grow)
			side.wall_line = INF
		stumps.pier(x, -half, stand, TypedRead.num(ribs, "spring") + 0.5, pier, grow, STUMP)

	func colonnade() -> void:
		var ribs := TypedRead.dict(data, "ribs")
		var pier := TypedRead.dict(ribs, "pier")
		var held := TypedRead.dict(data, "colonnade")
		var off := TypedRead.num(held, "off")
		carver.light = colonnade_light
		for along: Variant in TypedRead.arr(held, "along"):
			for hand: float in [-1.0, 1.0]:
				carver.pier(TypedRead.num_of(along), off * hand, 0.0, arch_at(off, ribs) - TypedRead.num(ribs, "deep") + 0.1, pier, TypedRead.num(pier, "grow"))

	func pier_light(spot: Vector3) -> float:
		return minf(1.0, pool(spot.x) * profile(maxf(0.0, spot.y - ground(spot.x))) * colour("wall").r)

	func colonnade_light(spot: Vector3) -> float:
		return maxf(pier_light(spot), 0.3 * dim(spot) if spot.y - ground(spot.x) < 6.0 else 0.0)

	func load_piers() -> void:
		var mouth := TypedRead.dict(data, "mouth")
		var x := TypedRead.num(mouth, "x")
		var wide := TypedRead.num(mouth, "pier")
		var off := (TypedRead.num(mouth, "width") + wide) * 0.5
		var back := -TypedRead.num(bounds, "half")
		var top := top_height() + TypedRead.num(mouth, "bearing")
		var size := TypedRead.dict(TypedRead.dict(data, "ribs"), "pier")
		var grow := wide * 0.5 / TypedRead.num(size, "foot")
		var reach := off + TypedRead.num(size, "head") * grow
		over.light = colonnade_light
		stumps.light = colonnade_light
		for hand: float in [-1.0, 1.0]:
			over.pier(x + off * hand, back + wide * 0.5, top_height(), top, size, grow)
			stumps.pier(x + off * hand, back + wide * 0.5, top_height(), top, size, grow, STUMP)
		over.solid("body", Vector3(x - reach, back, top - 0.05), Vector3(x + reach, back + wide, top + TypedRead.num(mouth, "lintel")), 0.12)
		for part: _Carving.Carver in [over, stumps]:
			part.hang_all()
			built.own_count += part.triangles

	func throat(name: String) -> void:
		var door := TypedRead.dict(data, name)
		var half := TypedRead.num(bounds, "half")
		var x := TypedRead.num(door, "x")
		var wide := TypedRead.num(door, "width") * 0.5
		var high := TypedRead.num(door, "high")
		var long := TypedRead.num(door, "long")
		var paint := colour("wall")
		var y := ground(x)
		var lit := pool(x)
		high += y
		var pier := TypedRead.dict(TypedRead.dict(data, "ribs"), "pier")
		var grow := TypedRead.num(TypedRead.dict(data, "mouth"), "pier") * 0.5 / TypedRead.num(pier, "foot")
		var cut := y + STUMP + TypedRead.num(pier, "foot_high") * grow
		for i: int in 4:
			var n0 := -half - long * i / 4.0
			var n1 := -half - long * (i + 1) / 4.0
			var near := 0.11 * lit * (1.0 - i / 4.0)
			var far := 0.11 * lit * (1.0 - (i + 1) / 4.0)
			var tones := Vector4(near, near, far, far)
			if name == "throat":
				patch(built.paving, x - wide, x + wide, n1, n0, y, colour("hall"), 1.0 - (i + 1) / 4.0)
			face(built.dressed, [at(x - wide, n0, high), at(x + wide, n0, high), at(x + wide, n1, high), at(x - wide, n1, high)],
				Vector3.DOWN, paint, tones)
			for hand: float in [-1.0, 1.0]:
				var side := x + wide * hand
				if name == "mouth":
					face(built.dressed, [at(side, n0, y), at(side, n0, cut), at(side, n1, cut), at(side, n1, y)], Vector3(-hand, 0, 0), paint, tones)
					face(over.sheets["body"], [at(side, n0, cut), at(side, n0, high), at(side, n1, high), at(side, n1, cut)], Vector3(-hand, 0, 0), paint, tones)
				else:
					face(built.dressed, [at(side, n0, y), at(side, n0, high), at(side, n1, high), at(side, n1, y)], Vector3(-hand, 0, 0),
						paint, tones)
		var end := -half - long
		even(night, [at(x - wide, end, y), at(x + wide, end, y), at(x + wide, end, high), at(x - wide, end, high)],
			Vector3.FORWARD, Color.BLACK, 0.0)
		if name != "throat":
			return
		var front := Vector2(-half - 0.1, -half + 0.3)
		for hand: float in [-1.0, 1.0]:
			var jamb := x + (wide + 0.3) * hand
			carver.solid("dark", Vector3(jamb - 0.3, front.x, y), Vector3(jamb + 0.3, front.y, high), 0.05)
		carver.solid("dark", Vector3(x - wide - 0.75, front.x, high), Vector3(x + wide + 0.75, front.y + 0.1, high + 0.8), 0.08)

	func kept_clear(x: float, n: float) -> bool:
		var rubble := TypedRead.dict(data, "rubble")
		var line_at := TypedRead.arr(rubble, "south_line")
		if absf(n) < TypedRead.num(rubble, "clear"):
			return true
		if n < 0.0 and absf(x - TypedRead.num_of(line_at[0])) < TypedRead.num_of(line_at[1]):
			return true
		var door := TypedRead.dict(data, "throat")
		if n < 0.0 and absf(x - TypedRead.num(door, "x")) < TypedRead.num(door, "width") * 0.5:
			return true
		var statues := TypedRead.dict(data, "statues")
		var places := TypedRead.arr(statues, "stand")
		places = places + [TypedRead.arr(statues, "fallen")]
		for entry: Variant in TypedRead.arr(data, "pictures"):
			var stand := TypedRead.arr(TypedRead.dict_of(entry), "stand")
			if Vector2(x - TypedRead.num_of(stand[0]), n - TypedRead.num_of(stand[1])).length() < 1.5:
				return true
		var mouth := TypedRead.dict(data, "mouth")
		var side := (TypedRead.num(mouth, "width") + TypedRead.num(mouth, "pier")) * 0.5
		for hand: float in [-1.0, 1.0]:
			places.append([TypedRead.num(mouth, "x") + side * hand, -TypedRead.num(bounds, "half") + TypedRead.num(mouth, "pier") * 0.5])
		var piers := TypedRead.dict(data, "colonnade")
		for along: Variant in TypedRead.arr(piers, "along"):
			for hand: float in [-1.0, 1.0]:
				places.append([along, TypedRead.num(piers, "off") * hand])
		for entry: Variant in places:
			var spot := TypedRead.arr_of(entry)
			if Vector2(x - TypedRead.num_of(spot[0]), n - TypedRead.num_of(spot[1])).length() < 3.2:
				return true
		return false

	func lump(x: float, n: float, y: float, size: float, seeds: int, tone: float) -> void:
		var turn := noise(seeds, 3.0) * TAU
		var tall := size * (0.5 + 0.5 * noise(seeds, 5.0))
		var tilt := Vector2.from_angle(noise(seeds, 7.0) * TAU) * 0.22
		var foot := PackedVector3Array()
		var top := PackedVector3Array()
		for i: int in 4:
			var away := Vector2.from_angle(turn + TAU * (i + 0.3 * noise(seeds, i)) / 4.0) * size * (0.75 + 0.35 * noise(seeds, i + 11))
			var above := away * (0.6 + 0.35 * noise(seeds, i + 21)) + tilt * tall
			foot.append(at(x + away.x, n + away.y, y))
			top.append(at(x + above.x, n + above.y, y + tall * (0.75 + 0.25 * noise(seeds, i + 31)) + above.dot(tilt)))
		GreatWay.solid(built.stone, foot, top, tone * 0.65, tone * (0.85 + 0.25 * noise(seeds, 2.0)))

	func rubble() -> void:
		var held := TypedRead.dict(data, "rubble")
		var random := RandomNumberGenerator.new()
		random.seed = TypedRead.int_of(held, "seed")
		var left := TypedRead.int_of(held, "count")
		var half := TypedRead.num(stair, "width") * 0.5
		for attempt: int in left * 4:
			if left == 0:
				break
			var x := random.randf_range(-28.0, 60.0)
			var n := random.randf_range(TypedRead.num(held, "clear"), half - 1.0) * (1.0 if random.randf() < 0.5 else -1.0)
			var size := 0.1 + 0.55 * pow(random.randf(), 3.0)
			var on_stair := x > TypedRead.num(stair, "foot") and x < TypedRead.num(stair, "top")
			if kept_clear(x, n) or (not on_stair and random.randf() < 0.55):
				continue
			var y := level(x)
			if on_stair and not is_equal_approx(level(x - size), y):
				x += size
				y = level(x)
			lump(x, n, y - 0.02, size, attempt, dim(at(x, n, y)))
			left -= 1

	func bones() -> void:
		var random := RandomNumberGenerator.new()
		random.seed = TypedRead.int_of(data, "room")
		var half := TypedRead.num(bounds, "half")
		for i: int in 14:
			var x := random.randf_range(-29.0, -4.0)
			var n := half - random.randf_range(0.5, 4.5)
			var tone := dim(at(x, n, 0.0)) * random.randf_range(0.6, 1.0)
			for bone: int in 6:
				var from := at(x + random.randf_range(-0.9, 0.9), n + random.randf_range(-0.6, 0.4), 0.07)
				var way := Vector3.RIGHT.rotated(Vector3.UP, random.randf() * TAU) * random.randf_range(0.35, 0.8)
				limb(bone_sheet, from, from + way, 0.06, 0.05, 4, Color.WHITE, tone)
			if i % 2 == 0:
				var skull := at(x + 0.4, n - 0.3, 0.18)
				limb(bone_sheet, skull + Vector3.DOWN * 0.16, skull, 0.1, 0.19, 6, Color.WHITE, tone)
				limb(bone_sheet, skull, skull + Vector3.UP * 0.14, 0.19, 0.08, 6, Color.WHITE, tone)

	func tree(x: float, n: float, seeds: int) -> void:
		var tone := maxf(0.02, 0.75 * pool(x) * (1.0 - smoothstep(16.0, 36.0, absf(n - pool_north))))
		var base := at(x, n, level(x))
		var height := 7.0 + 2.5 * noise(seeds, 1.0)
		limb(tree_sheet, base, base + Vector3.UP * 0.5, 1.1, 0.8, 8, Color.WHITE, tone * 0.5)
		var fork := base + Vector3.UP * height * 0.55
		limb(tree_sheet, base + Vector3.UP * 0.5, fork, 0.55, 0.32, 7, Color.WHITE, tone)
		limb(tree_sheet, fork, base + Vector3.UP * height, 0.32, 0.06, 6, Color.WHITE, tone)
		for i: int in 6:
			var from := base + Vector3.UP * height * (0.45 + 0.07 * i)
			var turn := TAU * (i * 0.382 + noise(seeds, i))
			var out := Vector3(cos(turn), 0.0, sin(turn))
			var elbow := from + out * 1.3 + Vector3.UP * 0.8
			var tip := elbow + out * (0.8 + noise(i, seeds)) + Vector3.UP * 1.1
			limb(tree_sheet, from, elbow, 0.2, 0.12, 5, Color.WHITE, tone)
			limb(tree_sheet, elbow, tip, 0.12, 0.03, 4, Color.WHITE, tone)
			limb(tree_sheet, elbow, elbow + out.rotated(Vector3.UP, 0.9) * 0.8 + Vector3.UP * 0.9, 0.08, 0.02, 4, Color.WHITE, tone)

	func trees() -> void:
		var held := TypedRead.dict(data, "trees")
		var half := TypedRead.num(bounds, "half")
		for x: Variant in TypedRead.arr(held, "north"):
			tree(TypedRead.num_of(x), half - 5.0, roundi(TypedRead.num_of(x)))
		for n: Variant in TypedRead.arr(held, "east"):
			tree(TypedRead.num(bounds, "east") - 4.0, TypedRead.num_of(n), roundi(TypedRead.num_of(n)) + 100)

	func hang(sheet: GreatWay.Sheet, material: Material, name: String) -> MeshInstance3D:
		built.add_instance(sheet.mesh(material))
		var instance := built.root.get_child(built.root.get_child_count() - 1) as MeshInstance3D
		instance.name = name
		return instance

	func statues() -> void:
		var held := TypedRead.dict(data, "statues")
		var base := TypedRead.dict(held, "base")
		var size := TypedRead.num(base, "size") * 0.5
		var high := TypedRead.num(base, "high")
		var y := top_height()
		carver.light = dim
		var places := TypedRead.arr(held, "stand")
		for i: int in places.size():
			var spot := TypedRead.arr_of(places[i])
			var x := TypedRead.num_of(spot[0])
			var n := TypedRead.num_of(spot[1])
			carver.solid("dark", Vector3(x - size, n - size, y), Vector3(x + size, n + size, y + high * 0.5), 0.07)
			carver.solid("dark", Vector3(x - size + 0.3, n - size + 0.3, y + high * 0.5), Vector3(x + size - 0.3, n + size - 0.3, y + high), 0.07)
			var seat := Transform3D(Basis(Vector3.UP, -PI / 2.0), at(x, n, y + high))
			if i != TypedRead.int_of(held, "broken"):
				carver.stand(_figure, seat, Plane(Vector3.UP, 1000.0), "statue")
				continue
			var tilt := TypedRead.arr(held, "tilt")
			var normal := Vector3(TypedRead.num_of(tilt[0]), 1.0, TypedRead.num_of(tilt[1])).normalized()
			var plane := Plane(normal, normal.y * TypedRead.num(held, "knee") * TypedRead.num(held, "high"))
			carver.stand(_figure, seat, plane, "stump", true)
			var lies := TypedRead.arr(held, "fallen")
			var down := Transform3D(Basis(Vector3.UP, PI + 0.12) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
			var parts := carver.half_of(_figure, -plane)
			var box := AABB(down * parts[0], Vector3.ZERO)
			for point: Vector3 in parts:
				box = box.expand(down * point)
			down.origin = at(TypedRead.num_of(lies[0]), TypedRead.num_of(lies[1]), y - 0.05) \
					- Vector3(box.get_center().x, box.position.y, box.get_center().z)
			carver.stand(_figure, down, -plane, "fallen")
			for j: int in 9:
				var turn := TAU * j / 9.0
				lump(x + minf(1.8, cos(turn) * (2.3 + noise(j, 2.0))), n + sin(turn) * (2.3 + noise(j, 4.0)) - 1.0, y, 0.45, j + 800, dim(at(x, n, y)))

	func feet() -> PackedVector3Array:
		var found := PackedVector3Array()
		var piers := TypedRead.dict(data, "colonnade")
		var size := TypedRead.dict(TypedRead.dict(data, "ribs"), "pier")
		for along: Variant in TypedRead.arr(piers, "along"):
			for hand: float in [-1.0, 1.0]:
				found.append(Vector3(TypedRead.num_of(along), TypedRead.num(piers, "off") * hand, TypedRead.num(size, "foot") * TypedRead.num(size, "grow")))
		var mouth := TypedRead.dict(data, "mouth")
		var wide := TypedRead.num(mouth, "pier")
		for hand: float in [-1.0, 1.0]:
			found.append(Vector3(TypedRead.num(mouth, "x") + (TypedRead.num(mouth, "width") + wide) * 0.5 * hand,
				TypedRead.num(bounds, "half") - wide * 0.5, wide * 0.5))
		var statues := TypedRead.dict(data, "statues")
		for entry: Variant in TypedRead.arr(statues, "stand"):
			var spot := TypedRead.arr_of(entry)
			found.append(Vector3(TypedRead.num_of(spot[0]), -TypedRead.num_of(spot[1]), TypedRead.num(TypedRead.dict(statues, "base"), "size") * 0.5))
		return found

	func age() -> Dictionary[String, Variant]:
		var foot := TypedRead.num(stair, "foot")
		var found := _Stones.spread(TypedRead.dict(data, "age"),
			Vector4(TypedRead.num(bounds, "west"), TypedRead.num(bounds, "east"), TypedRead.num(bounds, "half"), 0.0), feet(),
			Vector4(foot, foot + flight_long() + TypedRead.num(stair, "landing"), TypedRead.num(stair, "tread"), flight_long()))
		found["edge"] = Vector2(TypedRead.num(stair, "nose"), TypedRead.num(stair, "edge"))
		return found

	func looks() -> Dictionary[String, Material]:
		var held := TypedRead.dict(data, "statues")
		if _figure == null:
			_figure = _Carving.Figure.new(held)
		if _looks.is_empty():
			var stones: Dictionary[String, StandardMaterial3D] = {}
			var rough := TypedRead.dict(data, "roughness")
			for name: String in rough:
				stones[name] = _Stones.stone(OS.get_environment("MORIA_STONES"), name, TypedRead.num(rough, name))
			var carved := StandardMaterial3D.new()
			if not OS.get_environment("MORIA_STONES").is_empty():
				carved = _Corner.carved(TypedRead.text(held, "model"))
			_looks = _Corner.looks(stones, {"body": "granite", "dark": "gabbro", "pale": "marble"}, carved)
			_looks["plaza"] = stones["plaza"]
			_looks["joint"] = stones["marble"]
			_Stones.polish(_looks, TypedRead.dict(data, "polish"))
			var spread := age()
			_looks["pale"] = _Stones.aged(_looks["pale"] as StandardMaterial3D,
				_Stones.stair_spread(TypedRead.dict(data, "age"), spread, TypedRead.num(stair, "foot"), TypedRead.num(stair, "top")), false)
			spread["edge"] = Vector2.ZERO
			for role: String in ["body", "dark", "plaza"]:
				_looks[role] = _Stones.aged(_looks[role] as StandardMaterial3D, spread, false)
			var base: Variant = spread["base"]
			for role: String in ["rubble", "bone", "tree"]:
				var loose := _Stones.stone("", role, 0.9)
				loose.albedo_color = colour(role)
				loose.metallic_specular = 0.2
				spread["base"] = TypedRead.num(TypedRead.dict(data, "age"), "tree_base") if role == "tree" else base
				_looks[role] = _Stones.aged(loose, _Stones.loose_spread(TypedRead.dict(data, "age"), spread), false)
			spread["base"] = base
			_looks["joint"] = _Stones.aged(_looks["joint"] as StandardMaterial3D, _Stones.joint_spread(TypedRead.dict(data, "age"), spread), false)
			_looks["break"] = _Stones.aged(_looks["break"] as StandardMaterial3D, _Stones.loose_spread(TypedRead.dict(data, "age"), spread), false)
			spread["lane_count"] = 0
			spread["foot_count"] = 0
			spread["room"] = Vector4(-1.0e6, 1.0e6, 1.0e6, 0.0)
			_looks["figure"] = _Stones.aged(_looks["figure"] as StandardMaterial3D, spread, true)
			var dark := StandardMaterial3D.new()
			dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dark.albedo_color = Color.BLACK
			_looks["night"] = dark
		return _looks

	func finish() -> void:
		var plain := built.look().wall_material()
		hang(built.paving, carver.materials["pale"], "floors")
		hang(plaza, carver.materials["plaza"], "plaza")
		hang(gap_sheet, carver.materials["joint"], "gaps")
		hang(cheek, carver.materials["body"], "cheeks")
		hang(built.stone, carver.materials["rubble"], "things")
		hang(bone_sheet, carver.materials["bone"], "bones")
		hang(tree_sheet, carver.materials["tree"], "trees")
		hang(built.dressed, carver.materials["body"], "shell").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang(lines, plain, "lines").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang(night, carver.materials["night"], "night").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		carver.hang_all()
		built.own_count += night.count() + plaza.count() + gap_sheet.count() + cheek.count() + lines.count() + bone_sheet.count() + tree_sheet.count() + carver.triangles


static func show_south(built: _Place.Built, shown: bool) -> void:
	(built.root.get_node(^"over") as Node3D).visible = shown
	(built.root.get_node(^"stumps") as Node3D).visible = not shown


static func lintel_shown(data: Dictionary, eye: Vector3, stand: Vector3) -> bool:
	var wall := TypedRead.num(TypedRead.dict(data, "bounds"), "half")
	return eye.z < wall and stand.z < wall


static func build(data: Dictionary, room: int, carrier: Vector2 = Vector2.INF) -> _Place.Built:
	var work := Work.new(data, room, carrier)
	work.stair_floor()
	work.hall_floor()
	work.hall_slabs()
	work.plaza_floor()
	work.walls()
	work.vault()
	work.colonnade()
	work.throat("throat")
	work.throat("mouth")
	work.load_piers()
	work.rubble()
	work.bones()
	work.trees()
	work.statues()
	work.finish()
	return work.built
