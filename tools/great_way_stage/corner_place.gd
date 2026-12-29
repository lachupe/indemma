extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const _Carving = preload("res://tools/great_way_stage/moria_carving.gd")
const _Stones = preload("res://tools/great_way_stage/moria_stones.gd")
const METRES := _Stones.METRES


class Work extends _Carving.Carver:
	var data: Dictionary
	var lit: bool
	var figure: _Carving.Figure

	func _init(from: Dictionary, looks: Dictionary[String, Material], statue: _Carving.Figure, torch: bool) -> void:
		super(Node3D.new(), looks)
		data = from
		figure = statue
		lit = torch
		light = dim

	func num(name: String) -> float:
		return TypedRead.num(data, name)

	func dim(spot: Vector3) -> float:
		if not lit:
			return 1.0
		var light := TypedRead.dict(data, "light")
		var away := Vector2(spot.x, spot.z).length()
		return (1.0 - smoothstep(TypedRead.num(light, "near"), TypedRead.num(light, "far"), away)) \
				* (1.0 - smoothstep(TypedRead.num(light, "low"), TypedRead.num(light, "high"), spot.y))

	func beam(x: float, n0: float, n1: float, y0: float, y1: float, half: float, deep: float) -> void:
		var under: Array[Vector3] = [at(x - half, n0, y0), at(x + half, n0, y0), at(x + half, n1, y1), at(x - half, n1, y1)]
		face("body", under[0], under[1], under[2], under[3], Vector3.DOWN)
		var lift := Vector3.UP * deep
		for hand: int in 2:
			var a := under[hand]
			var b := under[3 - hand]
			face("body", a, b, b + lift, a + lift, Vector3(-1.0 if hand == 0 else 1.0, 0, 0))

	func walls() -> void:
		var west := num("west")
		var east := num("east")
		var half := num("half")
		var high := num("crown")
		var foot: Array[Vector2] = [Vector2(0.3, 0.0), Vector2(0.3, 0.75), Vector2(0.06, 1.0), Vector2(0.06, 1.08), Vector2(0.0, 1.08), Vector2(0.0, high)]
		for i: int in foot.size() - 1:
			var here := foot[i]
			var next := foot[i + 1]
			var role := "dark" if i < 4 else "body"
			for hand: float in [-1.0, 1.0]:
				var toward := Vector3(0, 0.3, hand)
				face(role, at(west, hand * (half - here.x), here.y), at(east, hand * (half - here.x), here.y),
					at(east, hand * (half - next.x), next.y), at(west, hand * (half - next.x), next.y), toward)
		var door := TypedRead.dict(data, "door")
		var open := TypedRead.num(door, "half")
		var sill := _sill()
		var top := sill + TypedRead.num(door, "high")
		var into := Vector3.LEFT
		for hand: float in [-1.0, 1.0]:
			face("body", at(east, hand * open, 0), at(east, hand * half, 0), at(east, hand * half, high), at(east, hand * open, high), into)
			var side := open + 1.0 if hand > 0.0 else -half
			solid("dark", Vector3(east - 0.3, side, 0.0), Vector3(east + 0.1, side + half - open - 1.0, 0.95), 0.12)
		face("body", at(east, -open, top), at(east, open, top), at(east, open, high), at(east, -open, high), into)
		_door(open, sill, top, TypedRead.num(door, "deep"))

	func _sill() -> float:
		var steps := TypedRead.dict(data, "steps")
		return TypedRead.num(steps, "rise") * TypedRead.num(steps, "count")

	func _door(open: float, sill: float, top: float, deep: float) -> void:
		var east := num("east")
		var end := east + deep
		for hand: float in [-1.0, 1.0]:
			face("body", at(east, hand * open, sill), at(end, hand * open, sill), at(end, hand * open, top), at(east, hand * open, top), Vector3(0, 0, hand), 0.5)
			var near := open if hand > 0.0 else -open - 1.0
			solid("body", Vector3(east - 0.7, near, sill), Vector3(east + 0.1, near + 1.0, top - 0.1), 0.06)
			solid("dark", Vector3(east - 0.8, near - 0.06, sill), Vector3(east + 0.1, near + 1.06, sill + 0.55), 0.06)
			for step: int in 2:
				var reach := 0.32 * (step + 1)
				var low := top - 0.9 + 0.4 * step
				var from := open - reach if hand > 0.0 else -open - 1.0
				solid("body", Vector3(east - 0.78 - 0.08 * step, from, low), Vector3(east + 0.1, from + 1.0 + reach, low + 0.4), 0.05)
		face("body", at(east, -open, sill), at(end, -open, sill), at(end, open, sill), at(east, open, sill), Vector3.UP, 0.4)
		face("body", at(east, -open, top), at(end, -open, top), at(end, open, top), at(east, open, top), Vector3.DOWN, 0.4)
		solid("body", Vector3(east - 1.0, -open - 1.25, top - 0.1), Vector3(east + 0.1, open + 1.25, top + 1.0), 0.09)
		solid("dark", Vector3(east - 0.86, -open - 1.0, top + 1.0), Vector3(east + 0.1, open + 1.0, top + 1.18), 0.03)
		solid("body", Vector3(east - 1.15, -open - 1.45, top + 1.18), Vector3(east + 0.1, open + 1.45, top + 1.6), 0.09)

	func ground(slabs: bool) -> void:
		var west := num("west")
		var half := num("half")
		var steps := TypedRead.dict(data, "steps")
		var from := TypedRead.num(steps, "from")
		var wide := TypedRead.num(steps, "half")
		var east := num("east")
		face("body", at(west, -half, 0), at(from, -half, 0), at(from, half, 0), at(west, half, 0), Vector3.UP)
		for hand: float in [-1.0, 1.0]:
			face("body", at(from, hand * wide, 0), at(east, hand * wide, 0), at(east, hand * half, 0), at(from, hand * half, 0), Vector3.UP)
		var rise := TypedRead.num(steps, "rise")
		for i: int in TypedRead.int_of(steps, "count"):
			solid("pale", Vector3(from + i * TypedRead.num(steps, "tread"), -wide, rise * i), Vector3(east + 0.02, wide, rise * (i + 1)), 0.03)
		if slabs:
			_joints(west, from, half)

	func _joints(west: float, east: float, half: float) -> void:
		var held := TypedRead.dict(data, "slabs")
		var long := TypedRead.num(held, "long")
		var wide := TypedRead.num(held, "wide")
		var joint := TypedRead.num(held, "joint") * 0.5
		var lift := 0.004
		var rows := ceili(half * 2.0 / wide)
		for row: int in rows:
			var n := -wide * rows * 0.5 + wide * row
			var next := minf(n + wide, half)
			if row > 0:
				face("joint", at(west, n - joint, lift), at(east, n - joint, lift), at(east, n + joint, lift), at(west, n + joint, lift), Vector3.UP)
			var x := west + long * (0.5 if row % 2 == 1 else 1.0)
			while x < east - 0.3:
				face("joint", at(x - joint, maxf(n, -half), lift), at(x + joint, maxf(n, -half), lift), at(x + joint, next, lift), at(x - joint, next, lift), Vector3.UP)
				x += long

	func vault() -> void:
		var high := num("height")
		var aisle := num("aisle")
		var half := num("half")
		var crown := num("crown")
		for entry: Variant in TypedRead.arr(data, "stations"):
			var x := TypedRead.num_of(entry)
			for hand: float in [-1.0, 1.0]:
				pier(x, aisle * hand, 0.0, high, data)
				pier(x, half * hand, 0.0, high, data)
				beam(x, aisle * hand, half * hand, high, high, 0.6, 1.2)
				beam(x, aisle * hand, 0.0, high, crown, 0.6, 1.6)

	func statues() -> void:
		var held := TypedRead.dict(data, "statue")
		var spot := TypedRead.arr(held, "at")
		var x := TypedRead.num_of(spot[0])
		var n := TypedRead.num_of(spot[1])
		var base := TypedRead.arr(held, "base")
		var half := TypedRead.num_of(base[0])
		var high := TypedRead.num_of(base[1])
		for hand: float in [1.0, -1.0]:
			var at_n := n * hand
			solid("dark", Vector3(x - half - 0.2, at_n - half - 0.2, 0.0), Vector3(x + half + 0.2, at_n + half + 0.2, high * 0.4), 0.07)
			solid("dark", Vector3(x - half, at_n - half, high * 0.4), Vector3(x + half, at_n + half, high), 0.07)
			var seat := Transform3D(Basis(Vector3.UP, -PI / 2.0), at(x, at_n, high))
			if hand > 0.0:
				stand(figure, seat, Plane(Vector3.UP, 1000.0), "guardian")
				continue
			var tilt := TypedRead.arr(held, "tilt")
			var normal := Vector3(TypedRead.num_of(tilt[0]), 1.0, TypedRead.num_of(tilt[1])).normalized()
			var plane := Plane(normal, normal.dot(Vector3.UP * TypedRead.num(held, "cut") * TypedRead.num(held, "high")))
			stand(figure, seat, plane, "stump")
			var laid := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.35) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.08), Vector3.ZERO)
			var parts := half_of(figure, -plane)
			var box := AABB(laid * parts[0], Vector3.ZERO)
			for point: Vector3 in parts:
				box = box.expand(laid * point)
			var lies := TypedRead.arr(held, "fallen")
			laid.origin = at(TypedRead.num_of(lies[0]), TypedRead.num_of(lies[1]), -0.05) - Vector3(box.get_center().x, box.position.y, box.get_center().z)
			stand(figure, laid, -plane, "fallen")

	func shards() -> void:
		for entry: Vector4 in [Vector4(5.0, -2.9, 0.34, 3), Vector4(3.9, -6.2, 0.42, 8), Vector4(3.0, -2.6, 0.2, 13), Vector4(5.0, -6.7, 0.25, 21), Vector4(2.2, -3.3, 0.14, 34)]:
			var foot := PackedVector3Array()
			var top := PackedVector3Array()
			for i: int in 5:
				var away := Vector2.from_angle(TAU * (i + 0.5 * noise(entry.w, i)) / 5.0) * entry.z * (0.8 + 0.5 * noise(entry.w, i + 9))
				foot.append(at(entry.x + away.x, entry.y + away.y, 0.0))
				top.append(at(entry.x + away.x * 0.6 + entry.z * 0.2, entry.y + away.y * 0.7, entry.z * (0.7 + 0.8 * noise(entry.w, i + 17))))
			var crown := at(entry.x, entry.y, entry.z)
			for i: int in 5:
				var j := (i + 1) % 5
				var out := (foot[i] + foot[j]) * 0.5 - at(entry.x, entry.y, 0.0)
				tri("break", foot[i], foot[j], top[j], out)
				tri("break", foot[i], top[j], top[i], out)
				tri("break", top[i], top[j], crown, Vector3.UP)

	func finish() -> void:
		hang_all()
		var night := StandardMaterial3D.new()
		night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		night.albedo_color = Color.BLACK
		night.cull_mode = BaseMaterial3D.CULL_DISABLED
		var west := num("west")
		var east := num("east") + TypedRead.num(TypedRead.dict(data, "door"), "deep")
		var half := num("half") + 0.05
		var crown := num("lid")
		var sheet := GreatWay.Sheet.new()
		sheet.quad(at(west, -half, crown), at(east, -half, crown), at(east, half, crown), at(west, half, crown), Vector3.DOWN, 0.0)
		for x: float in [west, east]:
			sheet.quad(at(x, -half, 0), at(x, half, 0), at(x, half, crown), at(x, -half, crown), Vector3.RIGHT, 0.0)
		for n: float in [-half, half]:
			sheet.quad(at(west, n, 0), at(east, n, 0), at(east, n, crown), at(west, n, crown), Vector3.BACK, 0.0)
		hang_up(sheet.mesh(night), night, "night").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func looks(stones: Dictionary[String, StandardMaterial3D], roles: Dictionary, statue: StandardMaterial3D) -> Dictionary[String, Material]:
	var found: Dictionary[String, Material] = {}
	for role: String in ["body", "dark", "pale"]:
		found[role] = stones[TypedRead.text(roles, role)]
	var body := stones[TypedRead.text(roles, "body")]
	var broken := body.duplicate() as StandardMaterial3D
	broken.roughness = 0.92
	broken.albedo_color = Color(1.35, 1.35, 1.35)
	found["break"] = broken
	var joint := body.duplicate() as StandardMaterial3D
	joint.roughness = 0.95
	joint.albedo_color = Color(0.22, 0.22, 0.22)
	found["joint"] = joint
	var figure := statue.duplicate() as StandardMaterial3D
	figure.detail_albedo = body.albedo_texture
	figure.uv2_scale = Vector3.ONE / METRES
	figure.roughness = body.roughness
	found["figure"] = figure
	return found


static func carved(model: String) -> StandardMaterial3D:
	var scene := BodyModel.load_scene(model).instantiate()
	var instance := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var source := instance.mesh.surface_get_material(0) as StandardMaterial3D
	var picture := source.albedo_texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGB8)
	var bytes := picture.get_data()
	if picture.has_mipmaps():
		bytes = bytes.slice(0, picture.get_width() * picture.get_height() * 3)
	var light := PackedByteArray()
	light.resize(floori(bytes.size() / 3.0))
	var total := 0.0
	for i: int in light.size():
		light[i] = roundi(bytes[i * 3] * 0.2126 + bytes[i * 3 + 1] * 0.7152 + bytes[i * 3 + 2] * 0.0722)
		total += light[i]
	var mean := total / light.size()
	for i: int in light.size():
		light[i] = clampi(roundi(light[i] / mean * 178.0), 30, 255)
	var grey := Image.create_from_data(picture.get_width(), picture.get_height(), false, Image.FORMAT_L8, light)
	grey.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(grey)
	made.albedo_color = Color(1.3, 1.3, 1.3)
	made.normal_enabled = source.normal_enabled
	made.normal_texture = source.normal_texture
	made.vertex_color_use_as_albedo = true
	made.detail_enabled = true
	made.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	made.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	scene.free()
	return made


static func build(data: Dictionary, materials: Dictionary[String, Material], statue: _Carving.Figure, torch: bool, slabs: bool) -> Work:
	var work := Work.new(data, materials, statue, torch)
	work.ground(slabs)
	work.walls()
	work.vault()
	work.statues()
	work.shards()
	work.finish()
	return work
