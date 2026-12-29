extends RefCounted

const _Place = preload("res://tools/great_way_stage/place.gd")
const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const JOINT := 0.03


class Work extends RefCounted:
	var built := _Place.Built.new()
	var data: Dictionary
	var stair: Dictionary
	var bounds: Dictionary
	var colours: Dictionary

	func _init(from: Dictionary) -> void:
		data = from
		built.data = from
		stair = TypedRead.dict(from, "stair")
		bounds = TypedRead.dict(from, "bounds")
		colours = TypedRead.dict(from, "colours")

	func colour(name: String) -> Color:
		return rgb(TypedRead.arr(colours, name))

	func rgb(values: Array) -> Color:
		return Color(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]))

	func num(held: Dictionary, name: String) -> float:
		return TypedRead.num(held, name)

	static func noise(a: float, b: float) -> float:
		return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

	func at(x: float, n: float, y: float) -> Vector3:
		return Vector3(x, y, -n)

	func pool(x: float) -> float:
		var found := 0.0
		for entry: Variant in TypedRead.arr(data, "pools"):
			var held := TypedRead.dict_of(entry)
			var away := x - TypedRead.num(held, "at")
			var reach := TypedRead.arr(held, "west" if away < 0.0 else "east")
			found = maxf(found, 1.0 - smoothstep(TypedRead.num_of(reach[0]), TypedRead.num_of(reach[1]), absf(away)))
		return found

	func dim(spot: Vector3) -> float:
		var across := TypedRead.arr(data, "across")
		return pool(spot.x) * (1.0 - smoothstep(TypedRead.num_of(across[0]), TypedRead.num_of(across[1]), absf(spot.z)))

	func top_height() -> float:
		return num(stair, "rise") * num(stair, "steps") * 2.0

	func flight_long() -> float:
		return num(stair, "tread") * num(stair, "steps")

	func wear_at(n: float) -> float:
		var half := num(stair, "lane") * 0.5
		return num(stair, "wear") * maxf(0.0, 1.0 - n * n / (half * half))

	func tri(sheet: GreatWay.Sheet, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, paint: Color, tones: Vector3) -> void:
		sheet.triangle(a, b, c, toward, tones, paint)

	func flat(sheet: GreatWay.Sheet, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, paint: Color, shade: float) -> void:
		var tones := Vector4(dim(a), dim(b), dim(c), dim(d)) * shade
		tri(sheet, a, b, c, toward, paint, Vector3(tones.x, tones.y, tones.z))
		tri(sheet, a, c, d, toward, paint, Vector3(tones.x, tones.z, tones.w))

	func patch(sheet: GreatWay.Sheet, x0: float, x1: float, n0: float, n1: float, y: float, paint: Color, shade: float) -> void:
		flat(sheet, at(x0, n0, y), at(x1, n0, y), at(x1, n1, y), at(x0, n1, y), Vector3.UP, paint, shade)

	func cuts(n0: float, n1: float) -> PackedFloat32Array:
		var half := num(stair, "lane") * 0.5
		var found := PackedFloat32Array([n0])
		for i: int in range(floori(n0) + 1, ceili(n1)):
			if absf(i) <= half and i - n0 > 0.05 and n1 - i > 0.05:
				found.append(i)
		found.append(n1)
		return found

	func pieces(row: int) -> PackedVector2Array:
		var stone := num(stair, "stone")
		var half := num(stair, "width") * 0.5
		var found := PackedVector2Array()
		var from := -half
		var to := -half + (stone * 0.5 if row % 2 == 1 else stone)
		while from < half - 0.01:
			found.append(Vector2(from, minf(to, half)))
			from = to
			to += stone
		return found

	func stair_floor() -> void:
		var tread := num(stair, "tread")
		var rise := num(stair, "rise")
		var steps := roundi(num(stair, "steps"))
		var foot := num(stair, "foot")
		var second := foot + flight_long() + num(stair, "landing")
		for flight: int in 2:
			var from := foot if flight == 0 else second
			var base := 0.0 if flight == 0 else rise * steps
			for k: int in steps:
				var x0 := from + tread * k
				step(x0, x0 + tread, base + rise * k, base + rise * (k + 1), flight * steps + k)
		var row := 2 * steps
		var x := foot + flight_long()
		var deep := num(stair, "landing") / 4.0
		for i: int in 4:
			for piece: Vector2 in pieces(row + i):
				slab_top(x + deep * i, x + deep * (i + 1), piece, rise * steps, noise(row + i, piece.x))
		cheeks()

	func slab_top(x0: float, x1: float, piece: Vector2, y: float, grain: float) -> void:
		var paint := colour("stair")
		var shade := 0.9 + 0.14 * grain
		var spans := cuts(piece.x, piece.y)
		for i: int in spans.size() - 1:
			var n0 := spans[i]
			var n1 := spans[i + 1]
			if i == 0:
				sloped(x0, x1, n0, n0 + JOINT, y, paint, shade * 0.6)
				n0 += JOINT
			sloped(x0, x1, n0, n1, y, paint, shade)

	func sloped(x0: float, x1: float, n0: float, n1: float, y: float, paint: Color, shade: float) -> void:
		flat(built.paving, at(x0, n0, y - wear_at(n0)), at(x1, n0, y - wear_at(n0)), at(x1, n1, y - wear_at(n1)),
			at(x0, n1, y - wear_at(n1)), Vector3.UP, paint, shade)

	func step(x0: float, x1: float, under: float, y: float, row: int) -> void:
		var nose := num(stair, "nose")
		var lip := num(stair, "lip")
		var paint := colour("stair")
		var clear := num(stair, "lane") * 0.5
		for piece: Vector2 in pieces(row):
			var grain := noise(row, piece.x)
			var broken := minf(absf(piece.x), absf(piece.y)) >= clear and noise(piece.x, row) < 0.12
			var front := x0 + 0.09 if broken else x0 - nose
			var drop := 0.1 if broken else lip
			slab_top(front, x1, piece, y, grain)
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

	func cheeks() -> void:
		var half := num(stair, "width") * 0.5
		var wide := num(stair, "cheek")
		var over := num(stair, "cheek_high")
		var mid := top_height() * 0.5
		var foot := num(stair, "foot")
		var runs: Array[Vector4] = [Vector4(foot, foot + flight_long(), 0.0, mid),
			Vector4(foot + flight_long(), foot + flight_long() + num(stair, "landing"), mid, mid),
			Vector4(foot + flight_long() + num(stair, "landing"), num(stair, "top"), mid, top_height())]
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
		var size := num(data, "slab")
		var west := num(bounds, "west")
		var foot := num(stair, "foot")
		var half := num(bounds, "half")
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
		var flats := num(data, "hex")
		var radius := flats / sqrt(3.0)
		var half := num(bounds, "half")
		var west := num(stair, "top")
		var east := num(bounds, "east")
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

	func finish() -> void:
		var material := built.look().wall_material()
		for pair: Array in [["floors", built.paving], ["things", built.stone], ["shell", built.dressed]]:
			var sheet: GreatWay.Sheet = pair[1]
			if sheet.count() == 0:
				continue
			built.add_instance(sheet.mesh(material))
			var instance := built.root.get_child(built.root.get_child_count() - 1) as MeshInstance3D
			instance.name = TypedRead.text_of(pair[0])
			if sheet == built.dressed:
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func build(data: Dictionary) -> _Place.Built:
	var work := Work.new(data)
	work.stair_floor()
	work.hall_floor()
	work.plaza_floor()
	work.finish()
	return work.built
