class_name FillerPose
extends RefCounted

const CHUNK: int = 8
const LAYER_CELL: float = 32.0
const FACT_KIND: String = "kind:"
const DEAD: String = "tree_dead"

static func pose_chunk(job: Dictionary) -> Dictionary:
	var missing: Dictionary = {}
	var found: Variant = job["pieces"]
	if found == null:
		found = measure(job, missing)
	if not missing.is_empty():
		return {"missing": PackedStringArray(missing.keys())}
	var facts: Dictionary = job["facts"]
	var dial_on: bool = DistanceDial.on(job["dial"] as Dictionary)
	var own_of: Dictionary[String, Array] = {}
	var extra_of: Dictionary[String, Array] = {}
	for piece: Array in found as Array:
		var key: String = piece[0]
		if not facts.has(key):
			missing[key] = true
			continue
		var custom: Color = piece[3]
		var into: Dictionary[String, Array] = extra_of if custom.r > 0.0 or custom.a < 0.0 else own_of
		if not into.has(key):
			into[key] = []
		into[key].append(piece)
	if not missing.is_empty():
		return {"missing": PackedStringArray(missing.keys())}
	var groups: Array = []
	var palettes: Dictionary[String, bool] = {}
	for key: String in own_of.keys() + extra_of.keys().filter(func(k: String) -> bool: return not own_of.has(k)):
		var palette: bool = bool((facts[key] as Dictionary)["palette"])
		palettes[key] = palette
		var on: bool = dial_on and palette
		var own: Array = own_of.get(key, [])
		var extra: Array = extra_of.get(key, []) if on else []
		extra.sort_custom(func(a: Array, b: Array) -> bool: return (a[3] as Color).r < (b[3] as Color).r)
		groups.append({"key": key, "on": on, "own": own, "extra": extra, "layers": layers_of(own, extra, on)})
	return {"missing": PackedStringArray(), "pieces": found, "groups": groups, "palettes": palettes}

static func measure(job: Dictionary, missing: Dictionary) -> Array:
	var found: Array = []
	var chunk: Vector2i = job["chunk"]
	var facts: Dictionary = job["facts"]
	var dial: Dictionary = job["dial"]
	var looks: Dictionary = job["looks"]
	var word: String = job["word"]
	var ground: GroundHeight = job["ground"]
	var image: Image = job["classes"]
	var box: Array = job["surface"]
	var land: Callable = Callable()
	var open: Callable = Callable()
	if ground != null:
		land = func(p: Vector2) -> float: return ground.at(p.x * Grid.SIZE, -p.y * Grid.SIZE)
		open = func(p: Vector2) -> bool: return stands_open(ground, image, box, p)
	var foot_of: Callable = func(kind: String, tall: float) -> float:
		var fact: Dictionary = facts.get(FACT_KIND + kind, {})
		if fact.is_empty():
			missing[FACT_KIND + kind] = true
			return 0.0
		return float(fact["radius"]) * rise_by(kind, tall, float(fact["height"]))
	var corner := Vector3(chunk.x * CHUNK, 0.0, chunk.y * CHUNK)
	for row: Array in job["cells"] as Array:
		var cell: Vector2i = row[0]
		var entry: Array = row[1]
		var beyond: bool = row[2]
		var spec: Dictionary = row[3]
		var region: String = entry[1]
		var canopy: bool = bool(spec.get("canopy", false))
		var tier: Dictionary = (job["tier"] as Dictionary).duplicate()
		tier["trees"] = row[4]
		var own: Array = ForestBand.cell_pieces(cell, entry, spec, tier, land, open)
		var pieces: Array = own + FillerRanks.extras(cell, own, dial, open, land, foot_of, word)
		for n: int in range(pieces.size()):
			var piece: Array = pieces[n]
			var kind: String = NatureKit.trial_swap(looks, str(piece[0]), cell.x * 7919 + cell.y * 104729 + n)
			var fact: Dictionary = facts.get(FACT_KIND + kind, {})
			if fact.is_empty():
				missing[FACT_KIND + kind] = true
				continue
			var at: Vector3 = piece[1]
			var local := Vector3((at.x - corner.x) * Grid.SIZE, at.y, -(at.z - corner.z) * Grid.SIZE)
			var rise: float = rise_by(kind, float(piece[2]), float(fact["height"]))
			var spread: float = rise / (TerrainPlacing.DEEP_STRETCH if canopy and kind != DEAD else 1.0)
			var basis := Basis(Vector3.UP, float(piece[3])).scaled(Vector3(spread, rise, spread))
			var start: float = float(piece[5]) if piece.size() > 5 else 0.0
			var custom: Color = PiecePlacer.tree_custom(dial, start, DistanceDial.BEYOND if beyond else 0.0)
			if beyond and custom.g < 0.5:
				continue
			found.append([region + "|" + kind, Transform3D(basis, local), cell, custom])
	return found

static func rise_by(kind: String, tall: float, height: float) -> float:
	return tall if kind == DEAD else tall / maxf(height, 0.001)

static func layers_of(own: Array, extras: Array, on: bool) -> Array:
	var band_extras: Array = extras.filter(func(p: Array) -> bool: return (p[3] as Color).a >= 0.0)
	var beyond: Array = extras.filter(func(p: Array) -> bool: return (p[3] as Color).a < 0.0)
	return cells_of(own + band_extras, own.size(), on, false) + cells_of(beyond, 0, on, true)

static func cells_of(pieces: Array, base: int, on: bool, beyond: bool) -> Array:
	var made: Array = []
	if pieces.is_empty():
		return made
	var cells: Dictionary[Vector2i, Array] = FarLevels.cells_of(pieces.map(func(piece: Array) -> Vector3: return (piece[1] as Transform3D).origin), LAYER_CELL)
	var stride: int = 20 if on else 12
	for cell: Vector2i in cells:
		var chosen: Array = cells[cell]
		var rows := PackedFloat32Array()
		rows.resize(chosen.size() * stride)
		var poses: Array = []
		var custom_of := PackedColorArray()
		var own: int = 0
		var at: int = 0
		for k: int in chosen:
			var pose: Transform3D = pieces[k][1]
			poses.append(pose)
			if k < base:
				own += 1
			var b: Basis = pose.basis
			rows[at] = b.x.x; rows[at + 1] = b.y.x; rows[at + 2] = b.z.x; rows[at + 3] = pose.origin.x
			rows[at + 4] = b.x.y; rows[at + 5] = b.y.y; rows[at + 6] = b.z.y; rows[at + 7] = pose.origin.y
			rows[at + 8] = b.x.z; rows[at + 9] = b.y.z; rows[at + 10] = b.z.z; rows[at + 11] = pose.origin.z
			at += 12
			if on:
				rows[at] = 1.0; rows[at + 1] = 1.0; rows[at + 2] = 1.0; rows[at + 3] = 1.0
				var custom: Color = pieces[k][3]
				custom_of.append(custom)
				rows[at + 4] = custom.r; rows[at + 5] = custom.g; rows[at + 6] = custom.b; rows[at + 7] = custom.a
				at += 8
		made.append([rows, chosen.size(), own, FarLevels.bias_of(poses), poses, beyond, DialLevels.far_of(custom_of)])
	return made

static func stands_open(ground: GroundHeight, image: Image, box: Array, p: Vector2) -> bool:
	if image != null and not ForestBand.open_class(sample(image, box, p)):
		return false
	var at := Vector2(p.x * Grid.SIZE, -p.y * Grid.SIZE)
	return not CoverSettle.in_drawn_water(ground, at, ground.at(at.x, at.y))

static func sample(image: Image, box: Array, p: Vector2) -> Color:
	var per: float = float(image.get_width()) / maxf(float(box[2]), 1.0)
	var u: float = (p.x - float(box[0]) + 0.5) * per - 0.5
	var v: float = (float(box[1]) - p.y + 0.5) * per - 0.5
	return image.get_pixel(clampi(roundi(u), 0, image.get_width() - 1), clampi(roundi(v), 0, image.get_height() - 1))
