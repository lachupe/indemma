extends RefCounted
const LapSpy_thorn_meshes = preload("res://tools/lap_spy.gd")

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
	LapSpy_thorn_meshes.lap("thorn_meshes:134")
	var drawn: Array[Dictionary] = []
	LapSpy_thorn_meshes.lap("thorn_meshes:135")
	for species: String in SPECIES:
		LapSpy_thorn_meshes.lap("thorn_meshes:136")
		for reduced: bool in [false, true]:
			LapSpy_thorn_meshes.lap("thorn_meshes:137")
			var made: ArrayMesh = mesh(species, reduced)
			LapSpy_thorn_meshes.lap("thorn_meshes:138")
			if made == null:
				LapSpy_thorn_meshes.lap("thorn_meshes:139")
				continue
			LapSpy_thorn_meshes.lap("thorn_meshes:140")
			var bush := MeshInstance3D.new()
			LapSpy_thorn_meshes.lap("thorn_meshes:141")
			bush.mesh = made
			LapSpy_thorn_meshes.lap("thorn_meshes:142")
			drawn.append({"piece": bush})
	LapSpy_thorn_meshes.lap("thorn_meshes:143")
	return drawn

static func species_of(piece: String) -> String:
	LapSpy_thorn_meshes.lap("thorn_meshes:146")
	var species: String = TypedRead.text(NatureKit.entry_of(piece), "thorn_species")
	LapSpy_thorn_meshes.lap("thorn_meshes:147")
	return species if SPECIES.has(species) else ""

static func supports(piece: String) -> bool:
	LapSpy_thorn_meshes.lap("thorn_meshes:150")
	return not species_of(piece).is_empty()

static func available() -> bool:
	LapSpy_thorn_meshes.lap("thorn_meshes:153")
	return MaterialLibrary.texture(FieldFoliage.LEAF_ATLAS) != null

static func mesh(piece: String, reduced: bool = false) -> ArrayMesh:
	LapSpy_thorn_meshes.lap("thorn_meshes:156")
	var species: String = species_of(piece)
	LapSpy_thorn_meshes.lap("thorn_meshes:157")
	if species.is_empty():
		LapSpy_thorn_meshes.lap("thorn_meshes:158")
		return null
	LapSpy_thorn_meshes.lap("thorn_meshes:159")
	var rng := RandomNumberGenerator.new()
	LapSpy_thorn_meshes.lap("thorn_meshes:160")
	rng.seed = 736 + SPECIES.find(species)
	LapSpy_thorn_meshes.lap("thorn_meshes:161")
	var levels: Array[PlantLevel] = [PlantLevel.new(NEAR), PlantLevel.new(MIDDLE), PlantLevel.new(FAR)]
	LapSpy_thorn_meshes.lap("thorn_meshes:162")
	for i: int in CANES:
		LapSpy_thorn_meshes.lap("thorn_meshes:163")
		_cane(species, i, levels, rng)
	LapSpy_thorn_meshes.lap("thorn_meshes:164")
	var bounds := levels[NEAR].bounds()
	LapSpy_thorn_meshes.lap("thorn_meshes:165")
	var height: float = TypedRead.num(ImportedPieces.row(species), "height", 0.0)
	LapSpy_thorn_meshes.lap("thorn_meshes:166")
	if height <= 0.0:
		LapSpy_thorn_meshes.lap("thorn_meshes:167")
		return null
	LapSpy_thorn_meshes.lap("thorn_meshes:168")
	var size := bounds.size * (height / bounds.size.y)
	LapSpy_thorn_meshes.lap("thorn_meshes:169")
	if species in FIELD_BERRIES:
		LapSpy_thorn_meshes.lap("thorn_meshes:170")
		size.x = NatureKit.width_of(species)
		LapSpy_thorn_meshes.lap("thorn_meshes:171")
		size.z = NatureKit.depth_of(species)
	LapSpy_thorn_meshes.lap("thorn_meshes:172")
	var target := AABB(Vector3(-0.5 * size.x, 0.0, -0.5 * size.z), size)
	LapSpy_thorn_meshes.lap("thorn_meshes:173")
	var matte := MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.MATTE | MaterialLibrary.CULL_OFF)
	LapSpy_thorn_meshes.lap("thorn_meshes:174")
	var atlas: Texture2D = MaterialLibrary.texture(FieldFoliage.LEAF_ATLAS)
	LapSpy_thorn_meshes.lap("thorn_meshes:175")
	if atlas == null:
		LapSpy_thorn_meshes.lap("thorn_meshes:176")
		return null
	LapSpy_thorn_meshes.lap("thorn_meshes:177")
	var cards := MaterialLibrary.bush_cutout(matte, atlas)
	LapSpy_thorn_meshes.lap("thorn_meshes:178")
	cards.set_meta(PlantColours.MODEL, PlantColours.key_of(FieldFoliage.BUSH_MODEL))
	LapSpy_thorn_meshes.lap("thorn_meshes:179")
	cards.set_meta(Palette.CANOPY_CUTOUT, true)
	LapSpy_thorn_meshes.lap("thorn_meshes:180")
	cards.set_meta(Palette.BUSH_CARDS, false)
	LapSpy_thorn_meshes.lap("thorn_meshes:181")
	var keys: Array[float] = NatureMeshes.lod_keys(height, 1 if reduced else 2, NatureMeshes.BUSH_PIXELS_FROM_MIDDLE if reduced else NatureMeshes.BUSH_PIXELS)
	LapSpy_thorn_meshes.lap("thorn_meshes:182")
	var base: Array = levels[MIDDLE].surfaces(target) if reduced else levels[NEAR].surfaces(target)
	LapSpy_thorn_meshes.lap("thorn_meshes:183")
	var coarse: Array = levels[FAR].surfaces(target)
	LapSpy_thorn_meshes.lap("thorn_meshes:184")
	return NatureMeshes.with_lod_blocks(base, [coarse] if reduced else [levels[MIDDLE].surfaces(target), coarse], [matte, cards],
		[Mesh.PRIMITIVE_TRIANGLES, Mesh.PRIMITIVE_TRIANGLES], keys, ["canes", "sprays"])

static func _cane(piece: String, index: int, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	LapSpy_thorn_meshes.lap("thorn_meshes:188")
	var angle := float(index) * TURN + rng.randf_range(-0.25, 0.25)
	LapSpy_thorn_meshes.lap("thorn_meshes:189")
	var out := Vector3(cos(angle), 0.0, sin(angle))
	LapSpy_thorn_meshes.lap("thorn_meshes:190")
	var side := out.cross(Vector3.UP)
	LapSpy_thorn_meshes.lap("thorn_meshes:191")
	var radius := sqrt((float(index) + 0.2) / float(CANES))
	LapSpy_thorn_meshes.lap("thorn_meshes:192")
	var stretch := rng.randf_range(0.91, 1.10)
	LapSpy_thorn_meshes.lap("thorn_meshes:193")
	var root := out * (radius * 0.12)
	LapSpy_thorn_meshes.lap("thorn_meshes:194")
	if piece in ["wild_rose", "blackberry"]:
		LapSpy_thorn_meshes.lap("thorn_meshes:195")
		root = side * sin(angle * 2.5) * 0.16 - out * 0.07
	LapSpy_thorn_meshes.lap("thorn_meshes:196")
	var bark := BARK[piece].lightened(rng.randf_range(0.0, 0.13))
	LapSpy_thorn_meshes.lap("thorn_meshes:197")
	var thick := 0.022 if piece == "hawthorn" else 0.015
	LapSpy_thorn_meshes.lap("thorn_meshes:198")
	var last := root
	LapSpy_thorn_meshes.lap("thorn_meshes:199")
	var far_base := root
	LapSpy_thorn_meshes.lap("thorn_meshes:200")
	for step: int in range(1, STEPS + 1):
		LapSpy_thorn_meshes.lap("thorn_meshes:201")
		var t := float(step) / float(STEPS)
		LapSpy_thorn_meshes.lap("thorn_meshes:202")
		var sign_ := -1.0 if (step + index) % 2 == 0 else 1.0
		LapSpy_thorn_meshes.lap("thorn_meshes:203")
		var sway := sin(angle + t * 5.2) * 0.095
		LapSpy_thorn_meshes.lap("thorn_meshes:204")
		var p := root
		LapSpy_thorn_meshes.lap("thorn_meshes:205")
		match piece:
			"blackthorn":
				LapSpy_thorn_meshes.lap("thorn_meshes:207")
				var kink := rng.randf_range(0.037, 0.091) * sign_
				LapSpy_thorn_meshes.lap("thorn_meshes:208")
				p += out * (radius * t * 0.82 + kink) + side * (sway - kink)
				LapSpy_thorn_meshes.lap("thorn_meshes:209")
				p.y = t * (1.22 - 0.38 * radius) * stretch + rng.randf_range(-0.06, 0.06)
			"hawthorn":
				LapSpy_thorn_meshes.lap("thorn_meshes:211")
				p += out * radius * (0.73 * t + 0.12 * sin(t * PI)) + side * sway
				LapSpy_thorn_meshes.lap("thorn_meshes:212")
				p.y = (1.66 - 0.56 * radius * radius) * t * stretch
			"raspberry":
				LapSpy_thorn_meshes.lap("thorn_meshes:214")
				p += out * radius * (0.32 * t + 0.22 * t * t) + side * sway * 0.52
				LapSpy_thorn_meshes.lap("thorn_meshes:215")
				p.y = (1.55 - 0.30 * radius) * sin(t * 1.36) * stretch
			"gooseberry":
				LapSpy_thorn_meshes.lap("thorn_meshes:217")
				p += out * radius * t * 0.88 + side * sway
				LapSpy_thorn_meshes.lap("thorn_meshes:218")
				p.y = (1.10 - 0.55 * radius) * sin(t * (1.45 + 0.95 * radius)) * stretch
			"currant":
				LapSpy_thorn_meshes.lap("thorn_meshes:220")
				p += out * radius * (0.80 * t + 0.16 * sin(t * PI)) + side * sway
				LapSpy_thorn_meshes.lap("thorn_meshes:221")
				p.y = (1.42 - 0.45 * radius) * t * stretch
			"blackberry":
				LapSpy_thorn_meshes.lap("thorn_meshes:223")
				var arch := 1.68 + 0.45 * radius + sin(angle * 2.1) * 0.18
				LapSpy_thorn_meshes.lap("thorn_meshes:224")
				var sweep := sin(t * 3.2 + angle) * 0.13 + t * sin(angle * 1.7) * 0.09
				LapSpy_thorn_meshes.lap("thorn_meshes:225")
				p += out * (0.32 + radius * 0.70) * t + side * sweep
				LapSpy_thorn_meshes.lap("thorn_meshes:226")
				p.y = sin(t * arch) * (0.83 - radius * 0.43) * stretch + t * 0.06
			"wild_rose":
				LapSpy_thorn_meshes.lap("thorn_meshes:228")
				var rise := 1.18 - radius * 0.87
				LapSpy_thorn_meshes.lap("thorn_meshes:229")
				var lean := 0.28 + radius * 0.78
				LapSpy_thorn_meshes.lap("thorn_meshes:230")
				var arch := 1.75 + 0.66 * radius + sin(angle * 1.7) * 0.31
				LapSpy_thorn_meshes.lap("thorn_meshes:231")
				var sweep := sin(t * 3.65) * cos(angle * 1.8) * 0.22 + t * sin(angle * 2.3) * 0.11
				LapSpy_thorn_meshes.lap("thorn_meshes:232")
				p += out * (lean * t) + side * sweep
				LapSpy_thorn_meshes.lap("thorn_meshes:233")
				p.y = sin(t * arch) * rise * stretch + t * 0.10
		LapSpy_thorn_meshes.lap("thorn_meshes:234")
		var width := thick * (1.15 - t)
		LapSpy_thorn_meshes.lap("thorn_meshes:235")
		for level: PlantLevel in [levels[NEAR], levels[MIDDLE]]:
			LapSpy_thorn_meshes.lap("thorn_meshes:236")
			level.stem(last, p, width + thick / float(STEPS), width, bark)
		LapSpy_thorn_meshes.lap("thorn_meshes:237")
		if step % 2 == 0 or (piece == "wild_rose" and step == STEPS - 1):
			LapSpy_thorn_meshes.lap("thorn_meshes:238")
			levels[FAR].stem(far_base, p, width + thick * 0.42, width, bark)
			LapSpy_thorn_meshes.lap("thorn_meshes:239")
			far_base = p
		LapSpy_thorn_meshes.lap("thorn_meshes:240")
		if step > 1:
			LapSpy_thorn_meshes.lap("thorn_meshes:241")
			var branch := (p - last).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:242")
			var reach := out * rng.randf_range(0.14, 0.65) + side * sign_ + Vector3.UP * rng.randf_range(0.15, 0.83)
			LapSpy_thorn_meshes.lap("thorn_meshes:243")
			if piece in ["wild_rose", "blackberry"]:
				LapSpy_thorn_meshes.lap("thorn_meshes:244")
				reach.y *= 0.65 if step % 2 == 0 else -0.27
			LapSpy_thorn_meshes.lap("thorn_meshes:245")
			var tip := p + reach.normalized() * rng.randf_range(0.13, 0.28)
			LapSpy_thorn_meshes.lap("thorn_meshes:246")
			var axis := (tip - p).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:247")
			for level: PlantLevel in [levels[NEAR], levels[MIDDLE]]:
				LapSpy_thorn_meshes.lap("thorn_meshes:248")
				level.stem(p, tip, thick * 0.43, 0.002, bark)
			LapSpy_thorn_meshes.lap("thorn_meshes:249")
			var spur := (out - side * sign_ * 0.27 - branch * 0.42).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:250")
			var thorn_length := 0.12 if piece == "blackthorn" else 0.075 if piece == "blackberry" else 0.046
			LapSpy_thorn_meshes.lap("thorn_meshes:251")
			if piece != "currant":
				LapSpy_thorn_meshes.lap("thorn_meshes:252")
				levels[NEAR].thorn(p, p + spur * thorn_length, bark)
			LapSpy_thorn_meshes.lap("thorn_meshes:253")
			_fan(piece, p, tip, out, levels, rng)
			LapSpy_thorn_meshes.lap("thorn_meshes:254")
			_flower_or_fruit(piece, tip, (out + axis + Vector3.UP * rng.randf_range(0.1, 0.8)).normalized(), levels, rng)
		LapSpy_thorn_meshes.lap("thorn_meshes:255")
		last = p

static func _fan(piece: String, collar: Vector3, tip: Vector3, out: Vector3, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	LapSpy_thorn_meshes.lap("thorn_meshes:258")
	var phase := rng.randf_range(0.0, TAU)
	LapSpy_thorn_meshes.lap("thorn_meshes:259")
	var size := 0.265 if piece == "hawthorn" else 0.215 if piece != "blackberry" else 0.29
	LapSpy_thorn_meshes.lap("thorn_meshes:260")
	var light := rng.randf_range(0.70, 0.97)
	LapSpy_thorn_meshes.lap("thorn_meshes:261")
	var tint := GREEN[piece]
	LapSpy_thorn_meshes.lap("thorn_meshes:262")
	for i: int in 11:
		LapSpy_thorn_meshes.lap("thorn_meshes:263")
		var azimuth := phase + float(i) * TURN
		LapSpy_thorn_meshes.lap("thorn_meshes:264")
		var spread := Vector3(cos(azimuth), 0.0, sin(azimuth))
		LapSpy_thorn_meshes.lap("thorn_meshes:265")
		var growth := (spread + out * 0.34 + Vector3.UP * rng.randf_range(-0.55, 1.36)).normalized()
		LapSpy_thorn_meshes.lap("thorn_meshes:266")
		var right := growth.cross(Vector3.UP).normalized().rotated(growth, rng.randf_range(-1.22, 1.22))
		LapSpy_thorn_meshes.lap("thorn_meshes:267")
		var normal := (right.cross(growth) + out * 0.71 + Vector3.UP * 0.65).normalized()
		LapSpy_thorn_meshes.lap("thorn_meshes:268")
		var along := rng.randf_range(0.12, 0.86)
		LapSpy_thorn_meshes.lap("thorn_meshes:269")
		var length := size * rng.randf_range(0.84, 1.21)
		LapSpy_thorn_meshes.lap("thorn_meshes:270")
		var width := length * rng.randf_range(0.62, 0.80)
		LapSpy_thorn_meshes.lap("thorn_meshes:271")
		var root := collar.lerp(tip, along)
		LapSpy_thorn_meshes.lap("thorn_meshes:272")
		var shade := tint.darkened(1.0 - light * rng.randf_range(0.77, 1.02))
		LapSpy_thorn_meshes.lap("thorn_meshes:273")
		var tile := rng.randi_range(0, 3)
		LapSpy_thorn_meshes.lap("thorn_meshes:274")
		levels[NEAR].spray(root, growth * length, right * width, normal, shade, tile)
		LapSpy_thorn_meshes.lap("thorn_meshes:275")
		if i < 6:
			LapSpy_thorn_meshes.lap("thorn_meshes:276")
			levels[MIDDLE].spray(root - growth * length * 0.09, growth * length * 1.19, right * width * 1.45, normal, shade, tile)
		LapSpy_thorn_meshes.lap("thorn_meshes:277")
		if i < 2:
			LapSpy_thorn_meshes.lap("thorn_meshes:278")
			var along_shoot := (tip - collar).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:279")
			var center := collar.lerp(tip, 0.43)
			LapSpy_thorn_meshes.lap("thorn_meshes:280")
			var direction := along_shoot if i == 0 else (growth + Vector3.UP * 0.74).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:281")
			var axis := direction * size * 1.90
			LapSpy_thorn_meshes.lap("thorn_meshes:282")
			var across := direction.cross(Vector3.UP).normalized().rotated(direction, 0.57 if i == 0 else -0.57)
			LapSpy_thorn_meshes.lap("thorn_meshes:283")
			levels[FAR].spray(center - axis * 0.48, axis, across * size * 1.70, normal, tint.darkened(1.0 - light * 0.91), tile)

static func _flower_or_fruit(piece: String, tip: Vector3, normal: Vector3, levels: Array[PlantLevel], rng: RandomNumberGenerator) -> void:
	LapSpy_thorn_meshes.lap("thorn_meshes:286")
	var right := normal.cross(Vector3.UP).normalized().rotated(normal, rng.randf_range(0.0, TAU))
	LapSpy_thorn_meshes.lap("thorn_meshes:287")
	var far_tint: Color
	LapSpy_thorn_meshes.lap("thorn_meshes:288")
	var radius: float
	LapSpy_thorn_meshes.lap("thorn_meshes:289")
	if piece == "blackthorn":
		LapSpy_thorn_meshes.lap("thorn_meshes:290")
		far_tint = Color("53648c")
		LapSpy_thorn_meshes.lap("thorn_meshes:291")
		radius = 0.040
		LapSpy_thorn_meshes.lap("thorn_meshes:292")
		for i: int in 3:
			LapSpy_thorn_meshes.lap("thorn_meshes:293")
			var center := tip + right.rotated(normal, float(i) * TAU / 3.0) * 0.021 - Vector3.UP * 0.012
			LapSpy_thorn_meshes.lap("thorn_meshes:294")
			var sloe := far_tint.darkened(0.11 * float(i))
			LapSpy_thorn_meshes.lap("thorn_meshes:295")
			levels[NEAR].berry(center, 0.019, sloe)
			LapSpy_thorn_meshes.lap("thorn_meshes:296")
			if i < 2:
				LapSpy_thorn_meshes.lap("thorn_meshes:297")
				levels[MIDDLE].berry(center, 0.023, sloe)
	elif piece == "raspberry":
		LapSpy_thorn_meshes.lap("thorn_meshes:299")
		far_tint = Color("b82e48")
		LapSpy_thorn_meshes.lap("thorn_meshes:300")
		radius = 0.044
		LapSpy_thorn_meshes.lap("thorn_meshes:301")
		for i: int in 4:
			LapSpy_thorn_meshes.lap("thorn_meshes:302")
			var offset := Vector3.RIGHT.rotated(Vector3.UP, float(i) * PI * 0.5)
			LapSpy_thorn_meshes.lap("thorn_meshes:303")
			levels[NEAR].berry(tip + offset * 0.014 - Vector3.UP * 0.014, 0.019, far_tint.lightened(0.05 * float(i)))
		LapSpy_thorn_meshes.lap("thorn_meshes:304")
		levels[NEAR].berry(tip - Vector3.UP * 0.035, 0.018, far_tint)
		LapSpy_thorn_meshes.lap("thorn_meshes:305")
		levels[MIDDLE].berry(tip - Vector3.UP * 0.019, 0.034, far_tint)
	elif piece == "gooseberry":
		LapSpy_thorn_meshes.lap("thorn_meshes:307")
		far_tint = Color("bbbe59").lerp(Color("87983e"), rng.randf())
		LapSpy_thorn_meshes.lap("thorn_meshes:308")
		radius = 0.032
		LapSpy_thorn_meshes.lap("thorn_meshes:309")
		var berry := tip - Vector3.UP * 0.026
		LapSpy_thorn_meshes.lap("thorn_meshes:310")
		levels[NEAR].berry(berry, 0.029, far_tint)
		LapSpy_thorn_meshes.lap("thorn_meshes:311")
		levels[MIDDLE].berry(berry, 0.032, far_tint)
	elif piece == "currant":
		LapSpy_thorn_meshes.lap("thorn_meshes:313")
		far_tint = Color("a32935")
		LapSpy_thorn_meshes.lap("thorn_meshes:314")
		radius = 0.039
		LapSpy_thorn_meshes.lap("thorn_meshes:315")
		var fall := (Vector3.DOWN + right * 0.22).normalized()
		LapSpy_thorn_meshes.lap("thorn_meshes:316")
		for i: int in 5:
			LapSpy_thorn_meshes.lap("thorn_meshes:317")
			var center := tip + fall * (0.012 + 0.021 * float(i))
			LapSpy_thorn_meshes.lap("thorn_meshes:318")
			var offset := normal * (0.006 if i % 2 == 0 else -0.006)
			LapSpy_thorn_meshes.lap("thorn_meshes:319")
			levels[NEAR].berry(center + offset, 0.016, far_tint.lightened(0.035 * float(i)))
		LapSpy_thorn_meshes.lap("thorn_meshes:320")
		levels[MIDDLE].berry(tip + fall * 0.020, 0.025, far_tint)
		LapSpy_thorn_meshes.lap("thorn_meshes:321")
		levels[MIDDLE].berry(tip + fall * 0.063, 0.022, far_tint)
	elif piece == "blackberry":
		LapSpy_thorn_meshes.lap("thorn_meshes:323")
		far_tint = Color("352448")
		LapSpy_thorn_meshes.lap("thorn_meshes:324")
		radius = 0.042
		LapSpy_thorn_meshes.lap("thorn_meshes:325")
		for i: int in 5:
			LapSpy_thorn_meshes.lap("thorn_meshes:326")
			var center := tip + right.rotated(normal, float(i) * TAU / 5.0) * 0.027 - Vector3.UP * 0.015
			LapSpy_thorn_meshes.lap("thorn_meshes:327")
			var berry := far_tint.lightened(0.09 * float(i % 3))
			LapSpy_thorn_meshes.lap("thorn_meshes:328")
			levels[NEAR].berry(center, 0.018, berry)
			LapSpy_thorn_meshes.lap("thorn_meshes:329")
			if i == 0 or i == 2:
				LapSpy_thorn_meshes.lap("thorn_meshes:330")
				levels[MIDDLE].berry(center, 0.027, berry)
	elif piece == "hawthorn":
		LapSpy_thorn_meshes.lap("thorn_meshes:332")
		far_tint = Color("fff4d8")
		LapSpy_thorn_meshes.lap("thorn_meshes:333")
		radius = 0.070
		LapSpy_thorn_meshes.lap("thorn_meshes:334")
		for i: int in 4:
			LapSpy_thorn_meshes.lap("thorn_meshes:335")
			var offset := right.rotated(normal, float(i) * PI * 0.5)
			LapSpy_thorn_meshes.lap("thorn_meshes:336")
			var flower := tip + offset * 0.034 + normal * 0.012
			LapSpy_thorn_meshes.lap("thorn_meshes:337")
			var facing := (normal + offset * 0.48).normalized()
			LapSpy_thorn_meshes.lap("thorn_meshes:338")
			var axis := offset.cross(normal)
			LapSpy_thorn_meshes.lap("thorn_meshes:339")
			levels[NEAR].bloom(flower, facing, axis * 0.038, far_tint, false)
			LapSpy_thorn_meshes.lap("thorn_meshes:340")
			if i < 3:
				LapSpy_thorn_meshes.lap("thorn_meshes:341")
				levels[MIDDLE].disk(flower, facing, axis * 0.040, far_tint, 5)
	else:
		LapSpy_thorn_meshes.lap("thorn_meshes:343")
		far_tint = Color("f49db4").lerp(Color("ffe3dc"), rng.randf_range(0.0, 0.65))
		LapSpy_thorn_meshes.lap("thorn_meshes:344")
		radius = rng.randf_range(0.056, 0.078)
		LapSpy_thorn_meshes.lap("thorn_meshes:345")
		levels[NEAR].bloom(tip, normal, right * radius, far_tint, true)
		LapSpy_thorn_meshes.lap("thorn_meshes:346")
		levels[MIDDLE].disk(tip, normal, right * radius, far_tint, 10)
		LapSpy_thorn_meshes.lap("thorn_meshes:347")
		levels[MIDDLE].disk(tip + normal * radius * 0.10, normal, right * radius * 0.27, Color("f6b748"), 5)
	LapSpy_thorn_meshes.lap("thorn_meshes:348")
	var first := levels[FAR].solid.points.size()
	LapSpy_thorn_meshes.lap("thorn_meshes:349")
	for i: int in 3:
		LapSpy_thorn_meshes.lap("thorn_meshes:350")
		levels[FAR].solid.solid(tip + right.rotated(normal, float(i) * TAU / 3.0) * (radius * 1.14), normal, far_tint)
	LapSpy_thorn_meshes.lap("thorn_meshes:351")
	levels[FAR].triangle(first, first + 2, first + 1)
