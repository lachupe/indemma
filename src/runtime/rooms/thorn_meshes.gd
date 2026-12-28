extends RefCounted

const _BushSprays = preload("res://src/runtime/rooms/bush_sprays.gd")
const FieldFoliage = preload("res://src/runtime/rooms/field_foliage.gd")
const FIELD_BERRIES: Array[String] = ["raspberry", "gooseberry", "currant"]
const SPECIES: Array[String] = ["blackthorn", "hawthorn", "wild_rose", "blackberry", "raspberry", "gooseberry", "currant"]
const BARK: Dictionary[String, Color] = {
	"blackthorn": Color("443935"), "hawthorn": Color("69513b"), "wild_rose": Color("77503b"), "blackberry": Color("574436"),
	"raspberry": Color("89583f"), "gooseberry": Color("675339"), "currant": Color("735544"),
}
const GREEN: Dictionary[String, Color] = {
	"blackthorn": Color(0.61, 0.74, 0.97), "hawthorn": Color(0.89, 0.96, 0.75), "wild_rose": Color(0.70, 0.90, 0.86), "blackberry": Color(0.56, 0.72, 0.48),
	"raspberry": Color(0.69, 0.88, 0.72), "gooseberry": Color(0.86, 0.93, 0.58), "currant": Color(0.53, 0.78, 0.59),
}
const NEAR := 0
const MIDDLE := 1
const FAR := 2
const CANES := 9
const STEPS := 6
const TURN := 2.39996323

class PlantLevel:
	var detail: int
	var leaves := _BushSprays.Sprays.new()
	var solid := _BushSprays.Sprays.new()

	func _init(level: int) -> void:
		detail = level

	func triangle(a: int, b: int, c: int) -> void:
		solid.indices.append_array(PackedInt32Array([a, b, c]))

	func stem(base: Vector3, end: Vector3, width: float, taper: float, bark: Color) -> void:
		var direction := (end - base).normalized()
		var right := direction.cross(Vector3.FORWARD).normalized()
		var ring := solid.points.size()
		if detail == FAR:
			solid.solid(base - right * width, Vector3.UP, bark)
			solid.solid(base + right * width, Vector3.UP, bark)
			solid.solid(end - right * taper, Vector3.UP, bark)
			solid.solid(end + right * taper, Vector3.UP, bark)
			triangle(ring, ring + 1, ring + 2)
			triangle(ring + 2, ring + 1, ring + 3)
			return
		var sides := 4 if detail == NEAR else 3
		for i: int in sides:
			var side := right.rotated(direction, TAU * float(i) / float(sides))
			var next := ring + ((i + 1) % sides) * 2
			var here := ring + i * 2
			solid.solid(base + side * width, side, bark.darkened(0.10))
			solid.solid(end + side * taper, side, bark)
			triangle(here, here + 1, next)
			triangle(next, here + 1, next + 1)

	func thorn(base: Vector3, tip: Vector3, bark: Color) -> void:
		var axis := (tip - base).normalized()
		var right := axis.cross(Vector3.UP).normalized()
		var first := solid.points.size()
		solid.solid(tip, axis, bark.lightened(0.22))
		for i: int in 3:
			var side := right.rotated(axis, TAU * float(i) / 3.0)
			solid.solid(base + side * 0.007, side, bark)
			triangle(first + 1 + i, first, first + 1 + ((i + 1) % 3))

	func spray(root: Vector3, growth: Vector3, width: Vector3, facing: Vector3, tint: Color, tile: int) -> void:
		leaves.row(root, width, facing, tint.darkened(0.20), tile, 0.0)
		if detail == NEAR:
			leaves.row(root + growth * 0.51 + facing * growth.length() * 0.10, width, facing, tint, tile, 0.5)
		leaves.row(root + growth, width, (facing + growth.normalized() * 0.25).normalized(), tint, tile, 1.0)

	func berry(center: Vector3, radius: float, colour: Color) -> void:
		var start := solid.points.size()
		solid.solid(center + Vector3.UP * radius, Vector3.UP, colour.lightened(0.22))
		solid.solid(center + Vector3.DOWN * radius, Vector3.DOWN, colour.darkened(0.12))
		for i: int in 4:
			var side := Vector3.RIGHT.rotated(Vector3.UP, float(i) * PI * 0.5)
			solid.solid(center + side * radius, side, colour)
			var next := start + 2 + (i + 1) % 4
			triangle(start + 2 + i, start, next)
			triangle(start + 2 + i, next, start + 1)

	func disk(center: Vector3, normal: Vector3, axis: Vector3, colour: Color, sides: int) -> void:
		var start := solid.points.size()
		solid.solid(center, normal, colour.darkened(0.16))
		for i: int in sides:
			var tip := axis.rotated(normal, float(i) * TAU / float(sides))
			solid.solid(center + tip, normal, colour)
			triangle(start, start + 1 + ((i + 1) % sides), start + 1 + i)

	func bloom(center: Vector3, normal: Vector3, axis: Vector3, colour: Color, rose: bool) -> void:
		var rays := 4 if rose else 2
		for i: int in 5:
			var petal := axis.rotated(normal, float(i) * TAU / 5.0)
			var side := normal.cross(petal)
			var start := solid.points.size()
			solid.solid(center, normal, colour.darkened(0.32))
			for j: int in range(rays + 1):
				var angle := PI * (float(j) / float(rays) - 0.5)
				var offset := petal * (0.63 + 0.38 * cos(angle)) + side * (0.46 * sin(angle))
				var curl := 0.14 + 0.16 * absf(sin(angle))
				solid.solid(center + offset + normal * (curl * axis.length()), (normal - offset.normalized() * 0.25).normalized(), colour)
				if j > 0:
					triangle(start, start + j + 1, start + j)
		disk(center + normal * (axis.length() * 0.15), normal, axis * 0.27, Color("f6b748"), 5 if rose else 3)

	func bounds() -> AABB:
		var box := AABB(solid.points[0], Vector3.ZERO)
		for point: Vector3 in solid.points:
			box = box.expand(point)
		for point: Vector3 in leaves.points:
			box = box.expand(point)
		return box

	func surfaces(target: AABB) -> Array[Array]:
		var box := bounds()
		var scale := target.size / box.size
		var result: Array[Array] = []
		for part: _BushSprays.Sprays in [solid, leaves]:
			var data := Array()
			data.resize(Mesh.ARRAY_MAX)
			for i: int in part.points.size():
				part.points[i] = target.position + (part.points[i] - box.position) * scale
				part.normals[i] = (part.normals[i] / scale).normalized()
			data[Mesh.ARRAY_VERTEX] = part.points
			data[Mesh.ARRAY_NORMAL] = part.normals
			data[Mesh.ARRAY_COLOR] = part.colours
			data[Mesh.ARRAY_INDEX] = part.indices
			if part == leaves:
				data[Mesh.ARRAY_TEX_UV] = part.uv
			result.append(data)
		return result

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for species: String in SPECIES:
		for reduced: bool in [false, true]:
			var made: ArrayMesh = mesh(species, reduced)
			if made == null:
				continue
			var bush := MeshInstance3D.new()
			bush.mesh = made
			drawn.append({"piece": bush})
	return drawn

static func species_of(piece: String) -> String:
	var species: String = TypedRead.text(NatureKit.entry_of(piece), "thorn_species")
	return species if SPECIES.has(species) else ""

static func supports(piece: String) -> bool:
	return not species_of(piece).is_empty()

static func available() -> bool:
	return MaterialLibrary.texture(FieldFoliage.LEAF_ATLAS) != null

static func mesh(piece: String, reduced: bool = false) -> ArrayMesh:
	var species: String = species_of(piece)
	if species.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = 736 + SPECIES.find(species)
	var levels: Array[PlantLevel] = [PlantLevel.new(NEAR), PlantLevel.new(MIDDLE), PlantLevel.new(FAR)]
	for i: int in CANES:
		_cane(species, i, levels, rng)
	var bounds := levels[NEAR].bounds()
	var height: float = TypedRead.num(ImportedPieces.row(species), "height", 0.0)
	if height <= 0.0:
		return null
	var size := bounds.size * (height / bounds.size.y)
	if species in FIELD_BERRIES:
		size.x = NatureKit.width_of(species)
		size.z = NatureKit.depth_of(species)
	var target := AABB(Vector3(-0.5 * size.x, 0.0, -0.5 * size.z), size)
	var matte := MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE | MaterialLibrary.CULL_OFF)
	var atlas: Texture2D = MaterialLibrary.texture(FieldFoliage.LEAF_ATLAS)
	if atlas == null:
		return null
	var cards := MaterialLibrary.bush_cutout(matte, atlas)
	cards.set_meta(PlantColours.MODEL, PlantColours.key_of(FieldFoliage.BUSH_MODEL))
	cards.set_meta(Palette.CANOPY_CUTOUT, true)
	cards.set_meta(Palette.BUSH_CARDS, false)
	var keys: Array[float] = NatureMeshes.lod_keys(height, 1 if reduced else 2, NatureMeshes.BUSH_PIXELS_FROM_MIDDLE if reduced else NatureMeshes.BUSH_PIXELS)
	var base: Array = levels[MIDDLE].surfaces(target) if reduced else levels[NEAR].surfaces(target)
	var coarse: Array = levels[FAR].surfaces(target)
	return NatureMeshes.with_lod_blocks(base, [coarse] if reduced else [levels[MIDDLE].surfaces(target), coarse], [matte, cards],
		[Mesh.PRIMITIVE_TRIANGLES, Mesh.PRIMITIVE_TRIANGLES], keys, ["canes", "sprays"])

static func _cane(piece: String, index: int, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	var angle := float(index) * TURN + rng.randf_range(-0.25, 0.25)
	var out := Vector3(cos(angle), 0.0, sin(angle))
	var side := out.cross(Vector3.UP)
	var radius := sqrt((float(index) + 0.2) / float(CANES))
	var stretch := rng.randf_range(0.91, 1.10)
	var root := out * (radius * 0.12)
	if piece in ["wild_rose", "blackberry"]:
		root = side * sin(angle * 2.5) * 0.16 - out * 0.07
	var bark := BARK[piece].lightened(rng.randf_range(0.0, 0.13))
	var thick := 0.022 if piece == "hawthorn" else 0.015
	var last := root
	var far_base := root
	for step: int in range(1, STEPS + 1):
		var t := float(step) / float(STEPS)
		var sign_ := -1.0 if (step + index) % 2 == 0 else 1.0
		var sway := sin(angle + t * 5.2) * 0.095
		var p := root
		match piece:
			"blackthorn":
				var kink := rng.randf_range(0.037, 0.091) * sign_
				p += out * (radius * t * 0.82 + kink) + side * (sway - kink)
				p.y = t * (1.22 - 0.38 * radius) * stretch + rng.randf_range(-0.06, 0.06)
			"hawthorn":
				p += out * radius * (0.73 * t + 0.12 * sin(t * PI)) + side * sway
				p.y = (1.66 - 0.56 * radius * radius) * t * stretch
			"raspberry":
				p += out * radius * (0.32 * t + 0.22 * t * t) + side * sway * 0.52
				p.y = (1.55 - 0.30 * radius) * sin(t * 1.36) * stretch
			"gooseberry":
				p += out * radius * t * 0.88 + side * sway
				p.y = (1.10 - 0.55 * radius) * sin(t * (1.45 + 0.95 * radius)) * stretch
			"currant":
				p += out * radius * (0.80 * t + 0.16 * sin(t * PI)) + side * sway
				p.y = (1.42 - 0.45 * radius) * t * stretch
			"blackberry":
				var arch := 1.68 + 0.45 * radius + sin(angle * 2.1) * 0.18
				var sweep := sin(t * 3.2 + angle) * 0.13 + t * sin(angle * 1.7) * 0.09
				p += out * (0.32 + radius * 0.70) * t + side * sweep
				p.y = sin(t * arch) * (0.83 - radius * 0.43) * stretch + t * 0.06
			"wild_rose":
				var rise := 1.18 - radius * 0.87
				var lean := 0.28 + radius * 0.78
				var arch := 1.75 + 0.66 * radius + sin(angle * 1.7) * 0.31
				var sweep := sin(t * 3.65) * cos(angle * 1.8) * 0.22 + t * sin(angle * 2.3) * 0.11
				p += out * (lean * t) + side * sweep
				p.y = sin(t * arch) * rise * stretch + t * 0.10
		var width := thick * (1.15 - t)
		for level: PlantLevel in [levels[NEAR], levels[MIDDLE]]:
			level.stem(last, p, width + thick / float(STEPS), width, bark)
		if step % 2 == 0 or (piece == "wild_rose" and step == STEPS - 1):
			levels[FAR].stem(far_base, p, width + thick * 0.42, width, bark)
			far_base = p
		if step > 1:
			var branch := (p - last).normalized()
			var reach := out * rng.randf_range(0.14, 0.65) + side * sign_ + Vector3.UP * rng.randf_range(0.15, 0.83)
			if piece in ["wild_rose", "blackberry"]:
				reach.y *= 0.65 if step % 2 == 0 else -0.27
			var tip := p + reach.normalized() * rng.randf_range(0.13, 0.28)
			var axis := (tip - p).normalized()
			for level: PlantLevel in [levels[NEAR], levels[MIDDLE]]:
				level.stem(p, tip, thick * 0.43, 0.002, bark)
			var spur := (out - side * sign_ * 0.27 - branch * 0.42).normalized()
			var thorn_length := 0.12 if piece == "blackthorn" else 0.075 if piece == "blackberry" else 0.046
			if piece != "currant":
				levels[NEAR].thorn(p, p + spur * thorn_length, bark)
			_fan(piece, p, tip, out, levels, rng)
			_flower_or_fruit(piece, tip, (out + axis + Vector3.UP * rng.randf_range(0.1, 0.8)).normalized(), levels, rng)
		last = p

static func _fan(piece: String, collar: Vector3, tip: Vector3, out: Vector3, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	var phase := rng.randf_range(0.0, TAU)
	var size := 0.265 if piece == "hawthorn" else 0.215 if piece != "blackberry" else 0.29
	var light := rng.randf_range(0.70, 0.97)
	var tint := GREEN[piece]
	for i: int in 11:
		var azimuth := phase + float(i) * TURN
		var spread := Vector3(cos(azimuth), 0.0, sin(azimuth))
		var growth := (spread + out * 0.34 + Vector3.UP * rng.randf_range(-0.55, 1.36)).normalized()
		var right := growth.cross(Vector3.UP).normalized().rotated(growth, rng.randf_range(-1.22, 1.22))
		var normal := (right.cross(growth) + out * 0.71 + Vector3.UP * 0.65).normalized()
		var along := rng.randf_range(0.12, 0.86)
		var length := size * rng.randf_range(0.84, 1.21)
		var width := length * rng.randf_range(0.62, 0.80)
		var root := collar.lerp(tip, along)
		var shade := tint.darkened(1.0 - light * rng.randf_range(0.77, 1.02))
		var tile := rng.randi_range(0, 3)
		levels[NEAR].spray(root, growth * length, right * width, normal, shade, tile)
		if i < 6:
			levels[MIDDLE].spray(root - growth * length * 0.09, growth * length * 1.19, right * width * 1.45, normal, shade, tile)
		if i < 2:
			var along_shoot := (tip - collar).normalized()
			var center := collar.lerp(tip, 0.43)
			var direction := along_shoot if i == 0 else (growth + Vector3.UP * 0.74).normalized()
			var axis := direction * size * 1.90
			var across := direction.cross(Vector3.UP).normalized().rotated(direction, 0.57 if i == 0 else -0.57)
			levels[FAR].spray(center - axis * 0.48, axis, across * size * 1.70, normal, tint.darkened(1.0 - light * 0.91), tile)

static func _flower_or_fruit(piece: String, tip: Vector3, normal: Vector3, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	var right := normal.cross(Vector3.UP).normalized().rotated(normal, rng.randf_range(0.0, TAU))
	var far_tint: Color
	var radius: float
	if piece == "blackthorn":
		far_tint = Color("53648c")
		radius = 0.040
		for i: int in 3:
			var center := tip + right.rotated(normal, float(i) * TAU / 3.0) * 0.021 - Vector3.UP * 0.012
			var sloe := far_tint.darkened(0.11 * float(i))
			levels[NEAR].berry(center, 0.019, sloe)
			if i < 2:
				levels[MIDDLE].berry(center, 0.023, sloe)
	elif piece == "raspberry":
		far_tint = Color("b82e48")
		radius = 0.044
		for i: int in 4:
			var offset := Vector3.RIGHT.rotated(Vector3.UP, float(i) * PI * 0.5)
			levels[NEAR].berry(tip + offset * 0.014 - Vector3.UP * 0.014, 0.019, far_tint.lightened(0.05 * float(i)))
		levels[NEAR].berry(tip - Vector3.UP * 0.035, 0.018, far_tint)
		levels[MIDDLE].berry(tip - Vector3.UP * 0.019, 0.034, far_tint)
	elif piece == "gooseberry":
		far_tint = Color("bbbe59").lerp(Color("87983e"), rng.randf())
		radius = 0.032
		var berry := tip - Vector3.UP * 0.026
		levels[NEAR].berry(berry, 0.029, far_tint)
		levels[MIDDLE].berry(berry, 0.032, far_tint)
	elif piece == "currant":
		far_tint = Color("a32935")
		radius = 0.039
		var fall := (Vector3.DOWN + right * 0.22).normalized()
		for i: int in 5:
			var center := tip + fall * (0.012 + 0.021 * float(i))
			var offset := normal * (0.006 if i % 2 == 0 else -0.006)
			levels[NEAR].berry(center + offset, 0.016, far_tint.lightened(0.035 * float(i)))
		levels[MIDDLE].berry(tip + fall * 0.020, 0.025, far_tint)
		levels[MIDDLE].berry(tip + fall * 0.063, 0.022, far_tint)
	elif piece == "blackberry":
		far_tint = Color("352448")
		radius = 0.042
		for i: int in 5:
			var center := tip + right.rotated(normal, float(i) * TAU / 5.0) * 0.027 - Vector3.UP * 0.015
			var berry := far_tint.lightened(0.09 * float(i % 3))
			levels[NEAR].berry(center, 0.018, berry)
			if i == 0 or i == 2:
				levels[MIDDLE].berry(center, 0.027, berry)
	elif piece == "hawthorn":
		far_tint = Color("fff4d8")
		radius = 0.070
		for i: int in 4:
			var offset := right.rotated(normal, float(i) * PI * 0.5)
			var flower := tip + offset * 0.034 + normal * 0.012
			var facing := (normal + offset * 0.48).normalized()
			var axis := offset.cross(normal)
			levels[NEAR].bloom(flower, facing, axis * 0.038, far_tint, false)
			if i < 3:
				levels[MIDDLE].disk(flower, facing, axis * 0.040, far_tint, 5)
	else:
		far_tint = Color("f49db4").lerp(Color("ffe3dc"), rng.randf_range(0.0, 0.65))
		radius = rng.randf_range(0.056, 0.078)
		levels[NEAR].bloom(tip, normal, right * radius, far_tint, true)
		levels[MIDDLE].disk(tip, normal, right * radius, far_tint, 10)
		levels[MIDDLE].disk(tip + normal * radius * 0.10, normal, right * radius * 0.27, Color("f6b748"), 5)
	var first := levels[FAR].solid.points.size()
	for i: int in 3:
		levels[FAR].solid.solid(tip + right.rotated(normal, float(i) * TAU / 3.0) * (radius * 1.14), normal, far_tint)
	levels[FAR].triangle(first, first + 2, first + 1)
