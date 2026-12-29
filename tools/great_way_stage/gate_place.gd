extends RefCounted

const _Place = preload("res://tools/great_way_stage/place.gd")
const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const JOINT := 0.03
const ROWS: Array[float] = [0.0, 1.0, 3.0, 6.0, 9.0, 12.0, 16.0, 20.0, 25.0, 30.0]
const PROFILE: Array[float] = [0.0, 0.02, 0.18, 0.28, 0.28, 0.2, 0.12, 0.05, 0.0, 0.0]
const RUNES: Array[Array] = [
	[Vector2(0.0, 0.5), Vector2(0.26, 0.36), Vector2(0.0, 0.34), Vector2(0.26, 0.2)],
	[Vector2(0.0, 0.5), Vector2(0.24, 0.37), Vector2(0.24, 0.37), Vector2(0.0, 0.24)],
	[Vector2(0.0, 0.3), Vector2(0.24, 0.5), Vector2(0.0, 0.3), Vector2(0.24, 0.1)],
	[Vector2(-0.16, 0.34), Vector2(0.16, 0.18)],
	[Vector2(0.26, 0.0), Vector2(0.26, 0.5), Vector2(0.0, 0.5), Vector2(0.26, 0.24)],
	[Vector2(0.0, 0.32), Vector2(0.2, 0.5), Vector2(0.0, 0.32), Vector2(-0.2, 0.5)]]
const ARMS: Array[String] = ["Arm", "ForeArm", "Hand"]


class Work extends RefCounted:
	var built := _Place.Built.new()
	var data: Dictionary
	var stair: Dictionary
	var bounds: Dictionary
	var colours: Dictionary
	var pool_at := 0.0
	var pool_west := Vector2.ZERO
	var pool_east := Vector2.ZERO

	func _init(from: Dictionary, room: int) -> void:
		data = from
		built.data = from
		stair = TypedRead.dict(from, "stair")
		bounds = TypedRead.dict(from, "bounds")
		colours = TypedRead.dict(from, "colours")
		for entry: Variant in TypedRead.arr(from, "pools"):
			var held := TypedRead.dict_of(entry)
			if TypedRead.int_of(held, "room") == room:
				pool_at = TypedRead.num(held, "at")
				pool_west = reach_of(TypedRead.arr(held, "west"))
				pool_east = reach_of(TypedRead.arr(held, "east"))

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
		return pool(spot.x) * (1.0 - smoothstep(TypedRead.num_of(across[0]), TypedRead.num_of(across[1]), absf(spot.z)))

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

	func pieces(row: int) -> PackedVector2Array:
		var stone := TypedRead.num(stair, "stone")
		var half := TypedRead.num(stair, "width") * 0.5
		var found := PackedVector2Array()
		var from := -half
		var to := -half + (stone * 0.5 if row % 2 == 1 else stone)
		while from < half - 0.01:
			found.append(Vector2(from, minf(to, half)))
			from = to
			to += stone
		return found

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
		var row := 2 * steps
		var x := foot + flight_long()
		var deep := TypedRead.num(stair, "landing") / 4.0
		for i: int in 4:
			for piece: Vector2 in pieces(row + i):
				slab_top(x + deep * i, x + deep * (i + 1), piece, rise * steps, noise(row + i, piece.x))
		cheeks()

	func slab_top(x0: float, x1: float, piece: Vector2, y: float, grain: float, share: float = 1.0, joint: float = JOINT) -> void:
		var paint := colour("stair")
		var shade := (0.9 + 0.14 * grain) * share
		var spans := cuts(piece.x, piece.y)
		for i: int in spans.size() - 1:
			var n0 := spans[i]
			var n1 := spans[i + 1]
			if i == 0 and joint > 0.0:
				sloped(x0, x1, n0, n0 + joint, y, paint, shade * TypedRead.num(stair, "joint_tone"))
				n0 += joint
			sloped(x0, x1, n0, n1, y, paint, shade)

	func sloped(x0: float, x1: float, n0: float, n1: float, y: float, paint: Color, shade: float) -> void:
		flat(built.paving, at(x0, n0, y - wear_at(n0)), at(x1, n0, y - wear_at(n0)), at(x1, n1, y - wear_at(n1)),
			at(x0, n1, y - wear_at(n1)), Vector3.UP, paint, shade)

	func step(x0: float, x1: float, under: float, y: float, row: int) -> void:
		var nose := TypedRead.num(stair, "nose")
		var lip := TypedRead.num(stair, "lip")
		var paint := colour("stair")
		var stones := pieces(row)
		for part: Vector3 in chipped(stones, row):
			var piece := Vector2(part.x, part.y)
			var grain := noise(row, stone_of(stones, piece.x))
			var broken := part.z > 0.0
			var joint := JOINT if is_equal_approx(stone_of(stones, piece.x), piece.x) else 0.0
			var front := x0 + 0.09 if broken else x0 - nose
			var drop := 0.1 if broken else lip
			slab_top(front, front + TypedRead.num(stair, "edge"), piece, y, grain, 1.0, joint)
			slab_top(front + TypedRead.num(stair, "edge"), x1, piece, y, grain, TypedRead.num(stair, "tread_tone"), joint)
			var spans := cuts(piece.x, piece.y)
			for i: int in spans.size() - 1:
				var n0 := spans[i]
				var n1 := spans[i + 1]
				var high0 := y - wear_at(n0)
				var high1 := y - wear_at(n1)
				var shade := 0.9 + 0.14 * grain
				if broken:
					flat(built.paving, at(front, n0, high0), at(x0, n0, high0 - drop), at(x0, n1, high1 - drop), at(front, n1, high1),
						Vector3(-1, 1, 0), paint, shade * 0.75)
				else:
					flat(built.paving, at(front, n0, high0), at(front, n0, high0 - drop), at(front, n1, high1 - drop), at(front, n1, high1),
						Vector3.LEFT, paint, shade * 1.1)
					flat(built.paving, at(front, n0, high0 - drop), at(x0, n0, high0 - drop), at(x0, n1, high1 - drop),
						at(front, n1, high1 - drop), Vector3.DOWN, paint, shade * 0.3)
				flat(built.paving, at(x0, n0, under - wear_at(n0)), at(x0, n1, under - wear_at(n1)), at(x0, n1, high1 - drop),
					at(x0, n0, high0 - drop), Vector3.LEFT, paint, shade * 0.55)

	func stone_of(stones: PackedVector2Array, n: float) -> float:
		for stone: Vector2 in stones:
			if n < stone.y - 0.001:
				return stone.x
		return n

	func chipped(stones: PackedVector2Array, row: int) -> PackedVector3Array:
		var clear := TypedRead.num(stair, "lane") * 0.5
		var found := PackedVector3Array()
		for stone: Vector2 in stones:
			var outside := stone.x >= clear or stone.y <= -clear
			var wide := 0.5 + 1.1 * noise(stone.y, row)
			if not outside or stone.y - stone.x < wide + 1.0 or noise(stone.x, row) > 0.3:
				found.append(Vector3(stone.x, stone.y, 0.0))
				continue
			var from := lerpf(stone.x + 0.4, stone.y - 0.4 - wide, noise(row, stone.y))
			found.append(Vector3(stone.x, from, 0.0))
			found.append(Vector3(from, from + wide, 1.0))
			found.append(Vector3(from + wide, stone.y, 0.0))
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
				flat(built.paving, at(run.x, inner, run.z + over), at(run.y, inner, run.w + over), at(run.y, outer, run.w + over),
					at(run.x, outer, run.z + over), Vector3.UP, paint, 1.0)
				flat(built.paving, at(run.x, inner, 0.0), at(run.y, inner, 0.0), at(run.y, inner, run.w + over),
					at(run.x, inner, run.z + over), Vector3(0, 0, hand), paint, 0.8)
		for hand: float in [-1.0, 1.0]:
			flat(built.paving, at(foot, half * hand, 0.0), at(foot, (half + wide) * hand, 0.0), at(foot, (half + wide) * hand, over),
				at(foot, half * hand, over), Vector3.LEFT, paint, 0.8)

	func hall_floor() -> void:
		var size := TypedRead.num(data, "slab")
		var west := TypedRead.num(bounds, "west")
		var foot := TypedRead.num(stair, "foot")
		var half := TypedRead.num(bounds, "half")
		var paint := colour("hall")
		for i: int in roundi((foot - west) / size):
			var x0 := west + size * i
			var from := -half - (size * 0.5 if i % 2 == 1 else 0.0)
			while from < half:
				var n0 := maxf(from, -half)
				var n1 := minf(from + size, half)
				var shade := 0.86 + 0.2 * noise(i, from)
				patch(built.paving, x0, x0 + JOINT, n0, n1, 0.0, paint, shade * 0.55)
				patch(built.paving, x0 + JOINT, x0 + size, n0, n0 + JOINT, 0.0, paint, shade * 0.55)
				for u: int in 2:
					for v: int in 2:
						patch(built.paving, x0 + lerpf(JOINT, size, u * 0.5), x0 + lerpf(JOINT, size, (u + 1) * 0.5),
							lerpf(n0 + JOINT, n1, v * 0.5), lerpf(n0 + JOINT, n1, (v + 1) * 0.5), 0.0, paint, shade)
				from += size

	func plaza_floor() -> void:
		var flats := TypedRead.num(data, "hex")
		var radius := flats / sqrt(3.0)
		var half := TypedRead.num(bounds, "half")
		var west := TypedRead.num(stair, "top")
		var east := TypedRead.num(bounds, "east")
		var y := top_height()
		var rect := PackedVector2Array([Vector2(west, -half), Vector2(east, -half), Vector2(east, half), Vector2(west, half)])
		var hexes := TypedRead.arr(colours, "hex")
		for i: int in roundi((east - west) / 2.0):
			for j: int in roundi(half):
				var n := -half + 2.0 * j
				patch(built.paving, west + 2.0 * i, west + 2.0 * i + 2.0, n, n + 2.0, y - 0.012, colour("joint"), 1.0)
		var rows := ceili(half / (radius * 1.5)) + 1
		for row: int in range(-rows, rows + 1):
			for column: int in range(0, ceili((east - west) / flats) + 1):
				var centre := Vector2(west + flats * column + (flats * 0.5 if posmod(row, 2) == 1 else 0.0), radius * 1.5 * row)
				var hex := PackedVector2Array()
				for corner: int in 6:
					hex.append(centre + Vector2.from_angle(PI / 2.0 + PI / 3.0 * corner) * (radius - JOINT))
				var pick := int(noise(row, column) * hexes.size()) % hexes.size()
				var paint := rgb(TypedRead.arr_of(hexes[pick]))
				var shade := 0.9 + 0.15 * noise(column, row)
				for piece: PackedVector2Array in Geometry2D.intersect_polygons(hex, rect):
					var middle := Vector2.ZERO
					for point: Vector2 in piece:
						middle += point / piece.size()
					var heart := at(middle.x, middle.y, y)
					for e: int in piece.size():
						var a := at(piece[e].x, piece[e].y, y)
						var b := at(piece[(e + 1) % piece.size()].x, piece[(e + 1) % piece.size()].y, y)
						tri(built.paving, heart, a, b, Vector3.UP, paint, Vector3(dim(heart), dim(a), dim(b)) * shade)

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

	func seen(x: float) -> float:
		return maxf(pool(x), 0.25)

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
			return 1.0 - smoothstep(10.0, 26.0, absf(here.y))
		return pool(here.x)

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
			var course := floori(ROWS[row] / 6.0)
			var shade := 0.85 + 0.25 * noise(course, floorf((a + 4.0 * posmod(course, 2)) / 8.0))
			pane(wall, a, b, ROWS[row], ROWS[row + 1], 0.0, colour("wall"), shade)
			if ROWS[row] > 0.0 and is_zero_approx(fmod(ROWS[row], 6.0)):
				pane(wall, a, b, ROWS[row], ROWS[row] + 0.08, 0.02, colour("joint"), 1.0)
			if posmod(floori((a + 4.0 * posmod(course, 2)) / 4.0), 2) == 0:
				pane(wall, a, a + 0.08, ROWS[row], ROWS[row + 1], 0.02, colour("joint"), 1.0)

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
		var door := TypedRead.dict(data, "throat")
		var near := TypedRead.num(door, "x") - TypedRead.num(door, "width") * 0.5 - west
		var far := near + TypedRead.num(door, "width")
		var south: Dictionary[String, Vector2] = {"from": Vector2(west, -half), "run": Vector2(1, 0), "into": Vector2(0, 1)}
		var marks := PackedFloat32Array(ramp)
		marks.append_array(PackedFloat32Array([near, far, east - west]))
		for i: int in ceili((east - west) / 4.0):
			marks.append(4.0 * i)
		marks.sort()
		var high := TypedRead.num(door, "high")
		for i: int in marks.size() - 1:
			var a := marks[i]
			var b := marks[i + 1]
			if b - a < 0.01:
				continue
			if a > near - 0.01 and b < far + 0.01:
				pane(south, a, b, high, 6.0, 0.0, colour("wall"), 1.0)
				stretch(south, a, b, ROWS.find(6.0))
			else:
				stretch(south, a, b, 0)
		var back := wall_line(Vector2(west, -half), Vector2(west, half), Vector2(1, 0), PackedFloat32Array())
		var front := wall_line(Vector2(east, half), Vector2(east, -half), Vector2(-1, 0), PackedFloat32Array())
		for wall: Dictionary[String, Vector2] in [north, south]:
			panels(wall, east - west, near, far)
		carvings(north, TypedRead.num(stair, "top") - west + 2.0, east - west - 2.0)
		carvings(front, 8.0, half * 2.0 - 8.0)
		frame(front, half * 2.0 - 7.0, 2.0, 5.0, 5.5)
		doors(back, half)
		for hand: float in [-1.0, 1.0]:
			sconce(back, half + 6.0 * hand, 7.0)
			lamp(back, half + 10.0 * hand, 6.0)
		window(back, half)

	func line(wall: Dictionary[String, Vector2], a: Vector2, b: Vector2, thick: float, paint: Color, tone: float, out: float) -> void:
		var side := (b - a).normalized().orthogonal() * thick * 0.5
		var corners: Array[Vector3] = []
		for point: Vector2 in [a + side, b + side, b - side, a - side]:
			corners.append(spot_on(wall, point.x, point.y, out))
		even(built.dressed, corners, toward_room(wall), paint, tone)

	func frame(wall: Dictionary[String, Vector2], along: float, low: float, wide: float, tall: float) -> void:
		var tone := maxf(wall_tone(wall, along), 0.25) * 0.3
		var corners := PackedVector2Array([Vector2(along, low), Vector2(along + wide, low), Vector2(along + wide, low + tall),
			Vector2(along, low + tall)])
		for i: int in 4:
			line(wall, corners[i], corners[(i + 1) % 4], 0.22, colour("rune"), tone, 0.05)

	func panels(wall: Dictionary[String, Vector2], long: float, near: float, far: float) -> void:
		var into: Vector2 = wall["into"]
		var count := floori(long / 8.0)
		for i: int in count:
			var along := 2.5 + 8.0 * i
			if into.y > 0.0 and along + 3.0 > near and along < far:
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
			sconce(wall, along + 1.5, 9.4)
			if noise(i, into.y) < 0.3:
				hole(wall, along + 5.5, 4.0 + 5.0 * noise(into.y, i))
			if i < 5:
				lamp(wall, along + 4.5, 6.5)

	func sconce(wall: Dictionary[String, Vector2], along: float, high: float) -> void:
		var tone := maxf(wall_tone(wall, along) * 0.3, 0.04)
		var at_wall := spot_on(wall, along, high, 0.0)
		var tip := spot_on(wall, along, high + 0.25, 0.6)
		limb(built.dressed, at_wall, tip, 0.09, 0.09, 4, colour("wall"), tone)
		limb(built.dressed, tip, tip + Vector3.UP * 0.45, 0.12, 0.34, 6, colour("wall"), tone)

	func lamp(wall: Dictionary[String, Vector2], along: float, high: float) -> void:
		var tone := maxf(wall_tone(wall, along) * 0.3, 0.04)
		var held := spot_on(wall, along, high, 0.7)
		limb(built.dressed, spot_on(wall, along, high + 1.0, 0.0), held + Vector3.UP * 0.9, 0.05, 0.05, 3, colour("wall"), tone)
		limb(built.dressed, held + Vector3.UP * 0.9, held + Vector3.UP * 0.45, 0.03, 0.03, 3, colour("wall"), tone)
		limb(built.dressed, held + Vector3.UP * 0.45, held, 0.1, 0.3, 6, colour("wall"), tone * 1.2)
		limb(built.dressed, held, held + Vector3.DOWN * 0.25, 0.3, 0.05, 6, colour("wall"), tone * 0.7)

	func hole(wall: Dictionary[String, Vector2], along: float, high: float) -> void:
		var middle := spot_on(wall, along, high, 0.03)
		var rim := PackedVector3Array()
		for i: int in 7:
			var reach := 0.35 + 0.35 * noise(along, i)
			var turn := Vector2.from_angle(TAU * i / 7.0) * reach
			rim.append(spot_on(wall, along + turn.x, high + turn.y * 0.8, 0.03))
		for i: int in 7:
			tri(built.dressed, middle, rim[i], rim[(i + 1) % 7], toward_room(wall), Color.BLACK, Vector3.ZERO)

	func carvings(wall: Dictionary[String, Vector2], from: float, to: float) -> void:
		var along := from
		while along + 7.0 <= to:
			var tone := maxf(wall_tone(wall, along + 3.5), 0.25) * 0.35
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
				line(wall, stroke[i] + Vector2(axis, 0), stroke[i + 1] + Vector2(axis, 0), 0.13, paint, 0.42, 0.05)
		for hand: float in [-1.0, 1.0]:
			var heart := Vector2(axis + hand * 1.7, 3.0)
			for i: int in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0) * (0.85 if i % 2 == 0 else 0.45)
				line(wall, heart, heart + ray, 0.08, paint, 0.5, 0.05)

	func window(wall: Dictionary[String, Vector2], axis: float) -> void:
		var outline := PackedVector2Array([Vector2(-4.0, 13.0), Vector2(4.0, 13.0), Vector2(4.0, 19.0), Vector2(2.8, 21.4),
			Vector2(0, 23.0), Vector2(-2.8, 21.4), Vector2(-4.0, 19.0)])
		var glass := GreatWay.Sheet.new()
		var heart := spot_on(wall, axis, 17.5, 0.03)
		var rim := PackedVector3Array()
		for point: Vector2 in outline:
			rim.append(spot_on(wall, axis + point.x, point.y, 0.03))
		for i: int in rim.size():
			tri(glass, heart, rim[i], rim[(i + 1) % rim.size()], toward_room(wall), Color.WHITE, Vector3.ONE)
		var day := TypedRead.flag_of(data["day"])
		var instance := hang(glass, MaterialLibrary.standard(colour("day" if day else "night"), 1.0, MaterialLibrary.UNSHADED), "window")
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		built.own_count += glass.count()
		for i: int in outline.size():
			var a := outline[i] + Vector2(axis, 0)
			var b := outline[(i + 1) % outline.size()] + Vector2(axis, 0)
			line(wall, a, b, 0.5, colour("wall"), 0.22, 0.08)
		for x: float in [-2.0, 0.0, 2.0]:
			line(wall, Vector2(axis + x, 13.0), Vector2(axis + x, 21.5 if x != 0.0 else 23.0), 0.22, colour("wall"), 0.1, 0.07)
		for y: float in [16.0, 19.0]:
			line(wall, Vector2(axis - 4.0, y), Vector2(axis + 4.0, y), 0.22, colour("wall"), 0.1, 0.07)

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
		for hand: float in [-1.0, 1.0]:
			var wall: Dictionary[String, Vector2] = {"from": Vector2(x, half * hand), "run": Vector2(1, 0), "into": Vector2(0, -hand)}
			var top := TypedRead.num(ribs, "spring") - ground(x)
			for edge: float in [-1.0, 1.0]:
				pane(wall, wide * edge - 0.06, wide * edge + 0.06, 1.0, 12.0, deep + 0.02, colour("rune"), 0.7)
			for part: Vector2 in [Vector2(0.0, 3.0), Vector2(3.0, 9.0), Vector2(9.0, 16.0), Vector2(16.0, top)]:
				pane(wall, -wide, wide, part.x, part.y, deep, paint, 1.1)
				for edge: float in [-1.0, 1.0]:
					var tones := Vector4(profile(part.x), profile(part.x), profile(part.y), profile(part.y)) * wall_tone(wall, 0.0) * 0.7
					face(built.dressed, [spot_on(wall, wide * edge, part.x, 0.0), spot_on(wall, wide * edge, part.x, deep),
						spot_on(wall, wide * edge, part.y, deep), spot_on(wall, wide * edge, part.y, 0.0)], Vector3(edge, 0, 0), paint, tones)

	func throat() -> void:
		var door := TypedRead.dict(data, "throat")
		var half := TypedRead.num(bounds, "half")
		var x := TypedRead.num(door, "x")
		var wide := TypedRead.num(door, "width") * 0.5
		var high := TypedRead.num(door, "high")
		var long := TypedRead.num(door, "long")
		var paint := colour("wall")
		for i: int in 4:
			var n0 := -half - long * i / 4.0
			var n1 := -half - long * (i + 1) / 4.0
			var near := 0.11 * (1.0 - i / 4.0)
			var far := 0.11 * (1.0 - (i + 1) / 4.0)
			var tones := Vector4(near, near, far, far)
			even(built.paving, [at(x - wide, n0, 0), at(x + wide, n0, 0), at(x + wide, n1, 0), at(x - wide, n1, 0)], Vector3.UP,
				colour("hall"), 0.0)
			face(built.dressed, [at(x - wide, n0, high), at(x + wide, n0, high), at(x + wide, n1, high), at(x - wide, n1, high)],
				Vector3.DOWN, paint, tones)
			for hand: float in [-1.0, 1.0]:
				var side := x + wide * hand
				face(built.dressed, [at(side, n0, 0), at(side, n0, high), at(side, n1, high), at(side, n1, 0)], Vector3(-hand, 0, 0),
					paint, Vector4(0.0, near, far, 0.0))
		var end := -half - long
		even(built.dressed, [at(x - wide, end, 0), at(x + wide, end, 0), at(x + wide, end, high), at(x - wide, end, high)],
			Vector3.FORWARD, Color.BLACK, 0.0)
		var mouth: Dictionary[String, Vector2] = {"from": Vector2(x - wide, -half), "run": Vector2(1, 0), "into": Vector2(0, 1)}
		for stroke: Array in [[Vector2(-0.25, 0), Vector2(-0.25, high + 0.25)], [Vector2(-0.25, high + 0.25), Vector2(wide * 2 + 0.25, high + 0.25)],
				[Vector2(wide * 2 + 0.25, high + 0.25), Vector2(wide * 2 + 0.25, 0)]]:
			line(mouth, stroke[0], stroke[1], 0.5, paint, 0.16, 0.05)

	func block(x: float, n: float, y: float, size: Vector3, yaw: float, paint: Color, tone: float) -> void:
		var foot := PackedVector3Array()
		var top := PackedVector3Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var turned := (corner * Vector2(size.x, size.z) * 0.5).rotated(yaw)
			foot.append(at(x + turned.x, n + turned.y, y))
			top.append(at(x + turned.x, n + turned.y, y + size.y))
		GreatWay.solid(built.stone, foot, top, tone * 0.7, tone, paint)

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
		GreatWay.solid(built.stone, foot, top, tone * 0.65, tone * (0.85 + 0.25 * noise(seeds, 2.0)), colour("rubble"))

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
		var paint := colour("bone")
		for i: int in 14:
			var x := random.randf_range(-29.0, -4.0)
			var n := half - random.randf_range(0.5, 4.5)
			var tone := random.randf_range(0.14, 0.3)
			for bone: int in 6:
				var from := at(x + random.randf_range(-0.9, 0.9), n + random.randf_range(-0.6, 0.4), 0.07)
				var way := Vector3.RIGHT.rotated(Vector3.UP, random.randf() * TAU) * random.randf_range(0.35, 0.8)
				limb(built.stone, from, from + way, 0.06, 0.05, 4, paint, tone)
			if i % 2 == 0:
				var skull := at(x + 0.4, n - 0.3, 0.18)
				limb(built.stone, skull + Vector3.DOWN * 0.16, skull, 0.1, 0.19, 6, paint, tone)
				limb(built.stone, skull, skull + Vector3.UP * 0.14, 0.19, 0.08, 6, paint, tone)

	func tree(x: float, n: float, seeds: int) -> void:
		var paint := colour("tree")
		var tone := seen(x) * 0.24
		var base := at(x, n, level(x))
		var height := 7.0 + 2.5 * noise(seeds, 1.0)
		limb(built.stone, base, base + Vector3.UP * 0.5, 1.1, 0.8, 8, paint, tone * 0.5)
		var fork := base + Vector3.UP * height * 0.55
		limb(built.stone, base + Vector3.UP * 0.5, fork, 0.55, 0.32, 7, paint, tone)
		limb(built.stone, fork, base + Vector3.UP * height, 0.32, 0.06, 6, paint, tone)
		for i: int in 6:
			var from := base + Vector3.UP * height * (0.45 + 0.07 * i)
			var turn := TAU * (i * 0.382 + noise(seeds, i))
			var out := Vector3(cos(turn), 0.0, sin(turn))
			var elbow := from + out * 1.3 + Vector3.UP * 0.8
			var tip := elbow + out * (0.8 + noise(i, seeds)) + Vector3.UP * 1.1
			limb(built.stone, from, elbow, 0.2, 0.12, 5, paint, tone)
			limb(built.stone, elbow, tip, 0.12, 0.03, 4, paint, tone)
			limb(built.stone, elbow, elbow + out.rotated(Vector3.UP, 0.9) * 0.8 + Vector3.UP * 0.9, 0.08, 0.02, 4, paint, tone)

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
		var size := TypedRead.num(base, "size")
		var high := TypedRead.num(base, "high") * 0.5
		var y := top_height()
		var figure := Figure.new(held)
		var places := TypedRead.arr(held, "stand")
		for i: int in places.size():
			var spot := TypedRead.arr_of(places[i])
			var x := TypedRead.num_of(spot[0])
			var n := TypedRead.num_of(spot[1])
			var tone := dim(at(x, n, y))
			block(x, n, y, Vector3(size, high, size), 0.0, colour("wall"), tone)
			block(x, n, y + high, Vector3(size - 0.6, high, size - 0.6), 0.0, colour("wall"), tone * 1.15)
			var seat := Transform3D(Basis(Vector3.UP, -PI / 2.0), at(x, n, y + high * 2.0))
			if i != TypedRead.int_of(held, "broken"):
				stand_figure(figure, seat, 0.0, INF, tone, "statue")
				continue
			var knee := TypedRead.num(held, "knee") * TypedRead.num(held, "high")
			stand_figure(figure, seat, 0.0, knee, tone, "stump")
			var lies := TypedRead.arr(held, "fallen")
			var there := at(TypedRead.num_of(lies[0]), TypedRead.num_of(lies[1]), y)
			var laid := Basis(Vector3.UP, PI + 0.12) * Basis(Vector3.RIGHT, -PI / 2.0)
			var down := Transform3D(laid, Vector3.ZERO)
			var box := figure.bounds(down, knee, INF)
			down.origin = there - Vector3(box.get_center().x, box.position.y, box.get_center().z)
			stand_figure(figure, down, knee, INF, dim(there), "fallen")
			for j: int in 9:
				var turn := TAU * j / 9.0
				lump(x + cos(turn) * 0.7, n + sin(turn) * 0.7, y + high * 2.0 + knee - 0.25, 0.4, j + 700, tone)
				lump(x + minf(1.8, cos(turn) * (2.3 + noise(j, 2.0))), n + sin(turn) * (2.3 + noise(j, 4.0)) - 1.0, y, 0.45, j + 800, tone)

	func stand_figure(figure: Figure, seat: Transform3D, low: float, high: float, tone: float, name: String) -> void:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var chosen := figure.cut(low, high)
		var count := floori(chosen.size() / 3.0)
		for i: int in range(0, chosen.size(), 3):
			for corner: int in 3:
				var index := chosen[i + corner]
				tool.set_color(Color(tone, tone, tone))
				tool.set_uv(figure.uvs[index])
				tool.set_normal(seat.basis * figure.normals[index])
				tool.add_vertex(seat * figure.points[index])
		built.add_instance(GpuReadback.made(tool), figure.material)
		built.root.get_child(built.root.get_child_count() - 1).name = name
		built.own_count += count

	func finish() -> void:
		var material := built.look().wall_material()
		hang(built.paving, material, "floors")
		hang(built.stone, material, "things")
		hang(built.dressed, material, "shell").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


class Figure extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var material: Material

	func _init(held: Dictionary) -> void:
		var model := BodyModel.load_scene(TypedRead.text(held, "model")).instantiate()
		var instance := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var faces := GpuReadback.arrays(instance.mesh, 0)
		points = faces[Mesh.ARRAY_VERTEX]
		normals = faces[Mesh.ARRAY_NORMAL]
		uvs = faces[Mesh.ARRAY_TEX_UV]
		order = faces[Mesh.ARRAY_INDEX]
		lower_arms(instance.skin, skeleton, faces, deg_to_rad(TypedRead.num(held, "arms_down")))
		var source := instance.mesh.surface_get_material(0) as StandardMaterial3D
		material = Palette.shade(source, Color.WHITE)
		var low := INF
		var top := -INF
		for point: Vector3 in points:
			low = minf(low, point.y)
			top = maxf(top, point.y)
		var grow := TypedRead.num(held, "high") / (top - low)
		for i: int in points.size():
			points[i] = (points[i] - Vector3.UP * low) * grow
		model.free()

	func lower_arms(skin: Skin, skeleton: Skeleton3D, faces: Array, angle: float) -> void:
		var bones: PackedInt32Array = faces[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = faces[Mesh.ARRAY_WEIGHTS]
		var per := weights.size() / points.size()
		for side: String in ["Left", "Right"]:
			var chain := PackedInt32Array()
			var pivot := Vector3.ZERO
			for bind: int in skin.get_bind_count():
				var bone := String(skin.get_bind_name(bind))
				if bone.is_empty():
					bone = skeleton.get_bone_name(skin.get_bind_bone(bind))
				for part: String in ARMS:
					if bone == side + part:
						chain.append(bind)
						if part == "Arm":
							pivot = skin.get_bind_pose(bind).affine_inverse().origin
			var turn := angle * -signf(pivot.x)
			for i: int in points.size():
				var share := 0.0
				for k: int in per:
					if bones[i * per + k] in chain:
						share += weights[i * per + k]
				if share <= 0.0:
					continue
				var bent := Basis(Vector3.BACK, turn * share)
				points[i] = pivot + bent * (points[i] - pivot)
				normals[i] = bent * normals[i]

	func cut(low: float, high: float) -> PackedInt32Array:
		var chosen := PackedInt32Array()
		for i: int in range(0, order.size(), 3):
			var middle := (points[order[i]].y + points[order[i + 1]].y + points[order[i + 2]].y) / 3.0
			if middle >= low and middle < high:
				chosen.append_array(order.slice(i, i + 3))
		return chosen

	func bounds(seat: Transform3D, low: float, high: float) -> AABB:
		var box := AABB()
		var first := true
		for index: int in cut(low, high):
			var point := points[index]
			box = AABB(seat * point, Vector3.ZERO) if first else box.expand(seat * point)
			first = false
		return box


static func build(data: Dictionary, room: int) -> _Place.Built:
	var work := Work.new(data, room)
	work.stair_floor()
	work.hall_floor()
	work.plaza_floor()
	work.walls()
	work.vault()
	work.throat()
	work.rubble()
	work.bones()
	work.trees()
	work.statues()
	work.finish()
	return work.built
