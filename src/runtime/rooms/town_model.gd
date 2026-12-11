class_name TownModel
extends RefCounted

# A town or a village drawn as its model on one footprint (PortalIcon, the "town" and "village"
# icons): not the gate of a town, which said "a gate stands here" where a whole town stood beyond it.
#
# A town is a square: a low wall of dressed stone with merlons along its top, a squat round tower at
# each corner, and a few small gatehouses in it, the main one towards the room the town is entered
# from; inside, two streets crossing at a little square and the roofs of the houses along them,
# thatched, shingled or slated, one larger hall by the square, and a tree or two. A village has no
# wall: its houses stand round a green inside a hedge with a gap towards the way in, a well on the
# green and garden plots behind; in the Shire its houses are little hills with round doors (Smial), and some of them
# the Shire's hobbit-hole models (SmialModel).
#
# It is a symbol at the scale of the map, as the tower and the cave's mouth are: sixteen units across
# holds all of Bree, so a house is a couple of units wide. Everything comes from the space's seed, so a
# town keeps its streets and its roofs in every build. Built as a few merged parts, each with one
# material from the palette of the room it stands by, which PortalIcon adds as its pieces and fades.
#
# Asked for: "Bree should look like a city from the outside. ... Like one square that symbolizes
# square walls a few smallish gates and roofs of the buildings."

## How far in from the footprint's edge the wall stands, how tall it is, how thick, and how wide a gate
## is left in it.
const WALL_INSET: float = 1.0
const WALL_HIGH: float = 1.7
const WALL_THICK: float = 0.5
const GATE_GAP: float = 2.0
## A great gatehouse (great_gatehouse()): its towers across, how many times the wall's height they stand, and the iron of
## its portcullis.
const GREAT_TOWER_ACROSS: float = 1.6
const GREAT_GATE_RISE: float = 2.3
const IRON := Color(0.24, 0.23, 0.22)
## A ruin's ring (ruins()): the share of its stretches still standing, and how many roofless houses stand in it.
const RUIN_STANDING: float = 0.6
const RUIN_HOUSES: int = 3
## The corner towers: across, and how tall.
const TOWER_ACROSS: float = 1.7
const TOWER_HIGH: float = 2.7
## A house: its walls' height, and the least and most a house is across.
const HOUSE_HIGH: float = 1.25
const HOUSE_SIZE := Vector2(1.5, 2.5)
## The streets, and how far from them the houses stand.
const STREET: float = 1.6
## What a town's walls, its houses and its ground are, before the palette of the room it stands by.
const WALL_STONE := Color(0.74, 0.72, 0.67)
const PLASTER: Array[Color] = [Color(0.86, 0.82, 0.72), Color(0.78, 0.72, 0.62), Color(0.7, 0.62, 0.5), Color(0.83, 0.8, 0.74)]
const TIMBER := Color(0.42, 0.33, 0.24)
const YARD := Color(0.47, 0.43, 0.36)
const LEAVES := Color(0.33, 0.42, 0.27)
const HEDGE := Color(0.3, 0.38, 0.24)

## The parts of a walled town on a footprint `across` wide and `deep` deep, its main gate towards -Z
## (the way in) and gatehouses on the sides named in `gates` as well (0 west, 1 north = -Z, 2 east,
## 3 south), in the palette `look` ({"tint", "saturation"}). [mesh, material, label] each.
## With `great_gate` the main gate is a great gatehouse (great_gatehouse()): Fornost's (FIX.308).
static func walled(across: float, deep: float, look: Dictionary, seed: String, gates: Array[int] = [1, 3], great_gate: bool = false) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("town:" + seed).hash()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	var half := Vector2(across * 0.5 - WALL_INSET, deep * 0.5 - WALL_INSET)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The yard inside the walls, and the two streets across it from gate to gate.
	var yard := ShapeLibrary.make_box(Vector3(half.x * 2.0 - WALL_THICK, 0.04, half.y * 2.0 - WALL_THICK))
	Smial.add_part(ground, yard, Transform3D(Basis(), Vector3(0.0, 0.02, 0.0)), YARD)
	for along_x: bool in [true, false]:
		var street := ShapeLibrary.make_box(Vector3(half.x * 2.0 if along_x else STREET, 0.05, STREET if along_x else half.y * 2.0))
		Smial.add_part(ground, street, Transform3D(Basis(), Vector3(0.0, 0.03, 0.0)), YARD * 0.82)
	# The wall, side by side, with a gap for each gate and the gatehouse's towers either side of it.
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	for side: int in range(4):
		var out: Vector3 = outs[side]
		var along := Vector3(-out.z, 0.0, out.x)
		var reach: float = half.y if side % 2 == 0 else half.x
		var out_by: float = half.x if side % 2 == 0 else half.y
		var gated: bool = side in gates
		var spans: Array[Vector2] = []
		if gated:
			spans.append_array([Vector2(-reach, -GATE_GAP * 0.5), Vector2(GATE_GAP * 0.5, reach)])
		else:
			spans.append(Vector2(-reach, reach))
		for span: Vector2 in spans:
			wall_run(stone, out * out_by, along, span, rng)
		if gated and great_gate and side == 1:
			great_gatehouse(stone, out * out_by, along, out, rng)
		elif gated:
			gatehouse(stone, out * out_by, along, out)
	# A squat tower at each corner.
	var tower: Mesh = NatureMeshes.mesh("tower_round")
	var towers := SurfaceTool.new()
	towers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		if tower != null:
			var rise: float = TOWER_HIGH / NatureKit.height_of("tower_round")
			GpuReadback.append(towers, tower, 0, Transform3D(Basis.from_scale(Vector3(TOWER_ACROSS, rise, TOWER_ACROSS)), at))
		else:
			var drum := ShapeLibrary.make_cylinder(TOWER_ACROSS * 0.55, TOWER_ACROSS * 0.5, TOWER_HIGH, 10)
			Smial.add_part(stone, drum, Transform3D(Basis(), at + Vector3.UP * TOWER_HIGH * 0.5), Color.WHITE)
		var cap := ShapeLibrary.make_cylinder(TOWER_ACROSS * 0.6, TOWER_ACROSS * 0.6, 0.22, 10)
		Smial.add_part(stone, cap, Transform3D(Basis(), at + Vector3.UP * (TOWER_HIGH + 0.11)), Color.WHITE)
	var parts: Array[Array] = []
	var wall_material: ShaderMaterial = Palette.shade(null, tint * WALL_STONE, 1.0, 0.0, Palette.DETAIL_ROCK)
	parts.append([GpuReadback.made(stone), wall_material, "Wall"])
	if tower != null:
		parts.append([GpuReadback.made(towers), Palette.shade(tower.surface_get_material(0) as StandardMaterial3D, tint * WALL_STONE, 0.12),
			"Towers"])
	parts.append([GpuReadback.made(ground), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Yard"])
	# The houses in the four quarters between the streets, facing them, and a hall by the square.
	var lots: Array[Dictionary] = []
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			lots.append_array(quarter_lots(Vector2(qx, qz), half, rng))
	# A town drawn small -- its model standing inside the room it is entered from, seven units across, as
	# Ost-in-Edhil's and the Grey Havens' do -- has no room for a house between its streets and its walls: its
	# walls, towers and gates alone. Picking the hall among none divided by nothing, and the explorer stopped.
	if not lots.is_empty():
		lots[rng.randi() % lots.size()]["hall"] = true
		parts.append_array(houses(lots, look, tint, rng, seed))
	var green: Array[Vector3] = scatter_green(half, lots, rng, 2)
	if not green.is_empty():
		parts.append(trees(green, rng))
	return parts

## A stretch of wall from `span.x` to `span.y` along `along`, standing at `at`, with merlons along its
## top, a shade of difference from one stone to the next.
static func wall_run(stone: SurfaceTool, at: Vector3, along: Vector3, span: Vector2, rng: RandomNumberGenerator) -> void:
	var length: float = span.y - span.x
	if length <= 0.05:
		return
	var middle: Vector3 = at + along * (span.x + span.y) * 0.5
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var run := ShapeLibrary.make_box(Vector3(length, WALL_HIGH, WALL_THICK))
	Smial.add_part(stone, run, Transform3D(basis, middle + Vector3.UP * WALL_HIGH * 0.5), Color.WHITE)
	var count: int = int(length / 0.7)
	for i: int in range(count):
		var merlon := ShapeLibrary.make_box(Vector3(0.36, 0.32, WALL_THICK + 0.04))
		var x: float = span.x + (i + 0.5) * length / count
		Smial.add_part(stone, merlon, Transform3D(basis, at + along * x + Vector3.UP * (WALL_HIGH + 0.16)),
			Color.WHITE * rng.randf_range(0.92, 1.04))

## A small gatehouse over a gap in the wall: two square towers either side, a lintel over the way through
## and its gates standing open.
static func gatehouse(stone: SurfaceTool, at: Vector3, along: Vector3, out: Vector3) -> void:
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	for side: float in [-1.0, 1.0]:
		var post := ShapeLibrary.make_box(Vector3(0.9, WALL_HIGH + 0.7, 1.0))
		Smial.add_part(stone, post, Transform3D(basis, at + along * side * (GATE_GAP * 0.5 + 0.45) + Vector3.UP * (WALL_HIGH + 0.7) * 0.5), Color.WHITE)
	var lintel := ShapeLibrary.make_box(Vector3(GATE_GAP + 1.8, 0.45, 1.0))
	Smial.add_part(stone, lintel, Transform3D(basis, at + Vector3.UP * (WALL_HIGH + 0.45)), Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var leaf := ShapeLibrary.make_box(Vector3(GATE_GAP * 0.48, WALL_HIGH, 0.1))
		var hinge: Vector3 = at + along * side * GATE_GAP * 0.5 + out * 0.15
		var swung := Basis(Vector3.UP, side * 1.2) * basis
		Smial.add_part(stone, leaf, Transform3D(swung, hinge - (swung * Vector3(side * GATE_GAP * 0.24, 0.0, 0.0)) + Vector3.UP * WALL_HIGH * 0.5),
			TIMBER / WALL_STONE)

## A great gatehouse over the main gap in the wall (the user, 2026-10-30: "city with formidable gate"; Fornost's: "double
## gates, portcullis with two gates north and south and rooms above it"): two tall square towers either side with merlons,
## standing out of the wall, the gate's own storey over the way through between them, and the portcullis half down in it.
static func great_gatehouse(stone: SurfaceTool, at: Vector3, along: Vector3, out: Vector3, rng: RandomNumberGenerator) -> void:
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var tall: float = WALL_HIGH * GREAT_GATE_RISE
	var tower := Vector3(GREAT_TOWER_ACROSS, tall, GREAT_TOWER_ACROSS)
	for side: float in [-1.0, 1.0]:
		var middle: Vector3 = at + along * side * (GATE_GAP * 0.5 + GREAT_TOWER_ACROSS * 0.5) + out * 0.35
		Smial.add_part(stone, ShapeLibrary.make_box(tower), Transform3D(basis, middle + Vector3.UP * tall * 0.5), Color.WHITE)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var merlon := ShapeLibrary.make_box(Vector3(0.4, 0.36, 0.4))
			var spot: Vector3 = middle + (basis * Vector3(corner.x, 0.0, corner.y)) * (GREAT_TOWER_ACROSS * 0.5 - 0.2)
			Smial.add_part(stone, merlon, Transform3D(basis, spot + Vector3.UP * (tall + 0.18)), Color.WHITE * rng.randf_range(0.92, 1.04))
	# The room over the gate: a storey from the wall's top up to near the towers', the full width between them.
	var over_low: float = WALL_HIGH * 0.95
	var over_high: float = tall * 0.82
	var room := ShapeLibrary.make_box(Vector3(GATE_GAP + 0.1, over_high - over_low, GREAT_TOWER_ACROSS * 0.85))
	Smial.add_part(stone, room, Transform3D(basis, at + out * 0.35 + Vector3.UP * (over_low + over_high) * 0.5), Color.WHITE * 0.96)
	# The portcullis: iron bars down the way through, half lowered, a dark grate against the stone.
	var bars: int = 6
	for i: int in range(bars):
		var x: float = -GATE_GAP * 0.5 + (i + 0.5) * GATE_GAP / bars
		var bar := ShapeLibrary.make_box(Vector3(0.08, over_low * 0.55, 0.08))
		Smial.add_part(stone, bar, Transform3D(basis, at + along * x + out * (GREAT_TOWER_ACROSS * 0.35) + Vector3.UP * over_low * 0.72),
			IRON / WALL_STONE)
	for y: float in [0.55, 0.8]:
		var rail := ShapeLibrary.make_box(Vector3(GATE_GAP, 0.07, 0.08))
		Smial.add_part(stone, rail, Transform3D(basis, at + out * (GREAT_TOWER_ACROSS * 0.35) + Vector3.UP * over_low * y), IRON / WALL_STONE)

## The parts of a ruin round a model on a footprint `across` wide and `deep` deep (PortalIcon, a hand's `model_ruins`):
## the broken ring of an old curtain wall a little in from the footprint's edge, standing to a share of its height in
## stretches with gaps between, a few roofless house shells inside it and rubble at their feet; the middle left clear
## for the model. Fornost's Old Castle on its hill with the ruins round it (the user, 2026-10-30: "granite hill, ruined
## castle on it, ruins around"). Its seed keeps the same breaks in every build. [mesh, material, label] each.
static func ruins(across: float, deep: float, look: Dictionary, seed: String, clear: float) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("ruins:" + seed).hash()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	var half := Vector2(across * 0.5 - WALL_INSET * 0.6, deep * 0.5 - WALL_INSET * 0.6)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	for side: int in range(4):
		var out: Vector3 = outs[side]
		var along := Vector3(-out.z, 0.0, out.x)
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		var reach: float = half.y if side % 2 == 0 else half.x
		var out_by: float = half.x if side % 2 == 0 else half.y
		var x: float = -reach
		while x < reach:
			var length: float = minf(rng.randf_range(0.8, 2.4), reach - x)
			if rng.randf() < RUIN_STANDING:
				var high: float = WALL_HIGH * rng.randf_range(0.25, 1.0)
				var run := ShapeLibrary.make_box(Vector3(length, high, WALL_THICK))
				Smial.add_part(stone, run, Transform3D(basis, out * out_by + along * (x + length * 0.5) + Vector3.UP * high * 0.5),
					Color.WHITE * rng.randf_range(0.86, 1.02))
			else:
				rubble(stone, out * out_by + along * (x + length * 0.5), length, rng)
			x += length + rng.randf_range(0.0, 0.6)
	# Roofless houses between the ring and the clear middle.
	var placed: int = 0
	var tries: int = 0
	while placed < RUIN_HOUSES and tries < 40:
		tries += 1
		var at := Vector3(rng.randf_range(-half.x + 1.2, half.x - 1.2), 0.0, rng.randf_range(-half.y + 1.2, half.y - 1.2))
		if absf(at.x) < clear * 0.5 + 0.9 and absf(at.z) < clear * 0.5 + 0.9:
			continue
		placed += 1
		var size := Vector2(rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y), rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y))
		var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))
		for wall: int in range(4):
			if rng.randf() < 0.25:
				continue
			var long_side: bool = wall % 2 == 0
			var high: float = HOUSE_HIGH * rng.randf_range(0.4, 1.1)
			var piece := ShapeLibrary.make_box(Vector3(size.x if long_side else 0.22, high, 0.22 if long_side else size.y))
			var offset := Vector3(0.0 if long_side else (size.x * 0.5 if wall == 1 else -size.x * 0.5), high * 0.5,
				0.0 if not long_side else (size.y * 0.5 if wall == 0 else -size.y * 0.5))
			Smial.add_part(stone, piece, Transform3D(turn, at + turn * offset), PLASTER[rng.randi() % PLASTER.size()] * 0.8 / WALL_STONE)
		rubble(stone, at + turn * Vector3(size.x * 0.6, 0.0, 0.0), 1.0, rng)
	return [[GpuReadback.made(stone), Palette.shade(null, tint * WALL_STONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Ruins"]]

## A few fallen blocks along `length` at `at`.
static func rubble(stone: SurfaceTool, at: Vector3, length: float, rng: RandomNumberGenerator) -> void:
	for i: int in range(maxi(1, int(length * 1.5))):
		var block := ShapeLibrary.make_box(Vector3(rng.randf_range(0.25, 0.6), rng.randf_range(0.15, 0.4), rng.randf_range(0.25, 0.6)))
		var spot: Vector3 = at + Vector3(rng.randf_range(-length * 0.5, length * 0.5), 0.1, rng.randf_range(-0.5, 0.5))
		Smial.add_part(stone, block, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)), spot), Color.WHITE * rng.randf_range(0.8, 0.98))

## Where the houses of one quarter of the town stand: lots along the two streets bounding it, turned to
## face them, in rows filling the quarter from the square outwards. Each {"at", "size", "yaw"}.
static func quarter_lots(quarter: Vector2, half: Vector2, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var lots: Array[Dictionary] = []
	var inner := Vector2(STREET * 0.5 + 0.35, STREET * 0.5 + 0.35)
	var outer: Vector2 = half - Vector2(WALL_THICK + 0.35, WALL_THICK + 0.35)
	var x: float = inner.x
	while x < outer.x - HOUSE_SIZE.x * 0.5:
		var z: float = inner.y
		var width: float = rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y)
		if x + width > outer.x:
			break
		while z < outer.y - HOUSE_SIZE.x * 0.5:
			var depth: float = rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y)
			if z + depth > outer.y:
				break
			if rng.randf() < 0.85:
				var centre := Vector2(quarter.x * (x + width * 0.5), quarter.y * (z + depth * 0.5))
				# Facing the nearer street.
				var yaw: float = 0.0 if absf(centre.y) < absf(centre.x) else PI * 0.5
				lots.append({"at": centre, "size": Vector2(width * 0.9, depth * 0.9), "yaw": yaw})
			z += depth + 0.25
		x += width + 0.25
	return lots

## The houses on their lots: walls of plaster or timber and a roof of thatch, shingles or slate, grouped
## by covering so that the roofs are a few parts, not one each. A hall stands taller.
static func houses(lots: Array[Dictionary], look: Dictionary, tint: Color, rng: RandomNumberGenerator, seed: String) -> Array[Array]:
	var parts: Array[Array] = []
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs: Dictionary[String, SurfaceTool] = {}
	var roof: Mesh = NatureMeshes.mesh("roof_gable")
	var names: Array = MapRoof.COVERINGS.keys()
	for lot: Dictionary in lots:
		var size: Vector2 = lot["size"]
		var high: float = HOUSE_HIGH * (1.5 if lot.has("hall") else rng.randf_range(0.9, 1.15))
		if lot.has("hall"):
			size *= 1.3
		var at := Vector3((lot["at"] as Vector2).x, 0.0, (lot["at"] as Vector2).y)
		var turn := Basis(Vector3.UP, float(lot["yaw"]))
		var box := ShapeLibrary.make_box(Vector3(size.x, high, size.y))
		Smial.add_part(walls, box, Transform3D(turn, at + Vector3.UP * high * 0.5), PLASTER[rng.randi() % PLASTER.size()])
		var covering: String = str(names[rng.randi() % names.size()]) if not lot.has("hall") else "slate"
		if not roofs.has(covering):
			roofs[covering] = SurfaceTool.new()
			roofs[covering].begin(Mesh.PRIMITIVE_TRIANGLES)
		var rise: float = size.x * rng.randf_range(0.45, 0.6)
		if roof != null:
			var stretch := Vector3((size.x + 0.35) / NatureKit.width_of("roof_gable"), rise / NatureKit.height_of("roof_gable"),
				(size.y + 0.35) / NatureKit.depth_of("roof_gable"))
			GpuReadback.append(roofs[covering], roof, 0, Transform3D(turn * Basis.from_scale(stretch), at + Vector3.UP * high))
		else:
			var prism := ShapeLibrary.make_prism(Vector3(size.x + 0.35, rise, size.y + 0.35))
			GpuReadback.append(roofs[covering], prism, 0, Transform3D(turn, at + Vector3.UP * (high + rise * 0.5)))
	parts.append([GpuReadback.made(walls), Palette.shade(null, tint * Color(0.9, 0.88, 0.84), 1.0, 0.0, Palette.DETAIL_NONE), "Houses"])
	for covering: String in roofs:
		var kind: Dictionary = MapRoof.COVERINGS[covering]
		var shade: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (kind["tint"] as Color)
		var source: StandardMaterial3D = roof.surface_get_material(0) as StandardMaterial3D if roof != null else null
		parts.append([GpuReadback.made(roofs[covering]), Palette.shade(source, shade, MapRoof.ROOF_SATURATION, 0.02, int(kind["detail"])),
			"Roofs_" + covering])
	return parts

## Where a few trees stand in the town: spots between the lots, clear of the streets.
static func scatter_green(half: Vector2, lots: Array[Dictionary], rng: RandomNumberGenerator, count: int) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for attempt: int in range(40):
		if spots.size() >= count:
			break
		var p := Vector2(rng.randf_range(-half.x + 1.2, half.x - 1.2), rng.randf_range(-half.y + 1.2, half.y - 1.2))
		if absf(p.x) < STREET or absf(p.y) < STREET:
			continue
		var clear: bool = true
		for lot: Dictionary in lots:
			if (lot["at"] as Vector2).distance_to(p) < 1.4:
				clear = false
				break
		if clear:
			spots.append(Vector3(p.x, 0.0, p.y))
	return spots

## Round-crowned little trees at `spots`, their trunks and crowns in one part.
static func trees(spots: Array[Vector3], rng: RandomNumberGenerator) -> Array:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in spots:
		var tall: float = rng.randf_range(1.6, 2.3)
		var trunk := ShapeLibrary.make_cylinder(0.12, 0.08, tall * 0.5, 6)
		Smial.add_part(surface, trunk, Transform3D(Basis(), at + Vector3.UP * tall * 0.25), TIMBER)
		var crown := ShapeLibrary.make_sphere(tall * 0.32, tall * 0.56, 8, 4)
		Smial.add_part(surface, crown, Transform3D(Basis(), at + Vector3.UP * tall * 0.68), LEAVES * rng.randf_range(0.85, 1.1))
	if spots.is_empty():
		var nothing := ShapeLibrary.make_box(Vector3(0.01, 0.01, 0.01))
		Smial.add_part(surface, nothing, Transform3D(Basis(), Vector3.DOWN), LEAVES)
	return [GpuReadback.made(surface), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Trees"]

## The parts of a village on a footprint: houses round a green inside a hedge with its gap towards -Z, a
## well on the green, garden plots and trees; `shire` for a Shire village, whose houses are little hills
## with round doors (Smial), drawn at the model's scale.
static func village(across: float, deep: float, look: Dictionary, seed: String, shire: bool) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("village:" + seed).hash()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	var half := Vector2(across * 0.5 - 0.8, deep * 0.5 - 0.8)
	var parts: Array[Array] = []
	# The hedge round it, a gap left towards the way in.
	var hedge := SurfaceTool.new()
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perimeter: Array[Vector3] = []
	var steps: int = 44
	for i: int in range(steps):
		var t: float = float(i) / steps
		var p: Vector3
		var edge: int = int(t * 4.0)
		var f: float = t * 4.0 - edge
		match edge:
			0: p = Vector3(lerpf(-half.x, half.x, f), 0.0, -half.y)
			1: p = Vector3(half.x, 0.0, lerpf(-half.y, half.y, f))
			2: p = Vector3(lerpf(half.x, -half.x, f), 0.0, half.y)
			_: p = Vector3(-half.x, 0.0, lerpf(half.y, -half.y, f))
		if absf(p.z + half.y) < 0.01 and absf(p.x) < 1.4:
			continue
		perimeter.append(p)
	for p: Vector3 in perimeter:
		var bush := SphereMesh.new()
		bush.radius = rng.randf_range(0.45, 0.6)
		bush.height = bush.radius * 1.5
		bush.radial_segments = 7
		bush.rings = 4
		Smial.add_part(hedge, bush, Transform3D(Basis(), p + Vector3.UP * bush.radius * 0.55), HEDGE * rng.randf_range(0.85, 1.12))
	# The green, and a well on it.
	var green := ShapeLibrary.make_cylinder(2.2, 2.2, 0.04, 16)
	var yard := SurfaceTool.new()
	yard.begin(Mesh.PRIMITIVE_TRIANGLES)
	Smial.add_part(yard, green, Transform3D(Basis(), Vector3(0.0, 0.02, 0.4)), LEAVES * 1.25)
	var well := ShapeLibrary.make_cylinder(0.42, 0.42, 0.5, 10)
	Smial.add_part(yard, well, Transform3D(Basis(), Vector3(0.0, 0.25, 0.4)), WALL_STONE * 0.8)
	# Garden plots behind the houses: strips of tilled earth and green rows.
	for i: int in range(4):
		var plot := ShapeLibrary.make_box(Vector3(rng.randf_range(1.4, 2.2), 0.06, rng.randf_range(0.8, 1.2)))
		var at := Vector3(rng.randf_range(-half.x + 1.5, half.x - 1.5), 0.03, rng.randf_range(half.y * 0.45, half.y - 0.9))
		Smial.add_part(yard, plot, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), at),
			Color(0.42, 0.36, 0.26) if i % 2 == 0 else Color(0.4, 0.46, 0.3))
	parts.append([GpuReadback.made(hedge), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Hedge"])
	parts.append([GpuReadback.made(yard), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Green"])
	# The houses round the green, their fronts towards it.
	var count: int = rng.randi_range(5, 7)
	var lots: Array[Dictionary] = []
	for i: int in range(count):
		var angle: float = TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / count + PI * 0.5
		var reach := Vector2(half.x * 0.62, half.y * 0.62)
		var at := Vector2(cos(angle) * reach.x, sin(angle) * reach.y + 0.4)
		# Not in the way in.
		if at.y < -half.y * 0.4 and absf(at.x) < 1.6:
			continue
		lots.append({"at": at, "size": Vector2(rng.randf_range(1.8, 2.4), rng.randf_range(1.5, 1.9)),
			"yaw": atan2(-at.x, -(at.y - 0.4))})
	if shire:
		parts.append_array(hill_houses(lots, look, seed))
	else:
		parts.append_array(houses(lots, look, tint, rng, seed))
	parts.append(trees(scatter_green(half, lots, rng, 3), rng))
	return parts

## A Shire village's houses: a smial each, made at full size (Smial.build) and drawn at the model's
## scale, its round door facing the green; the parts of all of them merged by what they are made of. Beside the
## hills, they are the Shire's hobbit-house models (SmialModel.choose(); the hill only where none fits), on the ground the
## hill would cover (HILL_GROUND), the same house the same model in every build.
const HILL_SCALE: float = 0.2
## The ground a village's smial covers at full size, its face at the front: the hill's rect, Rect2(-6, -4, 12, 10), and
## its banks, WALL_OUT and 3 more either side and behind, its face FACE_OUT before it.
const HILL_GROUND := Rect2(-9.9, -5.9, 19.8, 15.8)
static func hill_houses(lots: Array[Dictionary], look: Dictionary, seed: String) -> Array[Array]:
	var merged: Dictionary[String, SurfaceTool] = {}
	var materials: Dictionary[String, Material] = {}
	for i: int in range(lots.size()):
		var lot: Dictionary = lots[i]
		var spec: Dictionary = {"rect": Rect2(-6.0, -4.0, 12.0, 10.0), "sides": ["bank", "front", "bank", "bank"], "banks": [3.0, 0.0, 3.0, 3.0]}
		var door_at := Vector3(0.0, 0.0, -4.0 - Smial.FACE_OUT)
		var place := Transform3D(Basis(Vector3.UP, float(lot["yaw"])).scaled(Vector3.ONE * HILL_SCALE),
			Vector3((lot["at"] as Vector2).x, 0.0, (lot["at"] as Vector2).y))
		var placed: Dictionary = SmialModel.choose(seed + ":" + str(i), HILL_GROUND)
		var model_parts: Array[Array] = []
		if not placed.is_empty():
			model_parts = SmialModel.parts(str(placed["name"]))
		if not model_parts.is_empty():
			var label: String = "Model_" + str(placed["name"])
			for each: Array in model_parts:
				if not merged.has(label):
					merged[label] = SurfaceTool.new()
					merged[label].begin(Mesh.PRIMITIVE_TRIANGLES)
					materials[label] = each[2]
				GpuReadback.append(merged[label], each[0], 0, place * (placed["transform"] as Transform3D) * (each[1] as Transform3D))
			continue
		for part: Array in Smial.build([spec], door_at, Vector3.FORWARD, look, seed + ":" + str(i)):
			var label: String = str(part[2])
			if not merged.has(label):
				merged[label] = SurfaceTool.new()
				merged[label].begin(Mesh.PRIMITIVE_TRIANGLES)
				materials[label] = part[1]
			var mesh: Mesh = part[0]
			for surface: int in range(mesh.get_surface_count()):
				GpuReadback.append(merged[label], mesh, surface, place)
	var parts: Array[Array] = []
	for label: String in merged:
		parts.append([GpuReadback.made(merged[label]), materials[label], "Hill" + label])
	return parts
