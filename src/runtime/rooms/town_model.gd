class_name TownModel
extends RefCounted
const LapSpy_town_model = preload("res://tools/lap_spy.gd")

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
	LapSpy_town_model.lap("town_model:58")
	var rng := RandomNumberGenerator.new()
	LapSpy_town_model.lap("town_model:59")
	rng.seed = ("town:" + seed).hash()
	LapSpy_town_model.lap("town_model:60")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	LapSpy_town_model.lap("town_model:61")
	var half := Vector2(across * 0.5 - WALL_INSET, deep * 0.5 - WALL_INSET)
	LapSpy_town_model.lap("town_model:62")
	var stone := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:63")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:64")
	var ground := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:65")
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The yard inside the walls, and the two streets across it from gate to gate.
	LapSpy_town_model.lap("town_model:67")
	var yard := ShapeLibrary.make_box(Vector3(half.x * 2.0 - WALL_THICK, 0.04, half.y * 2.0 - WALL_THICK))
	LapSpy_town_model.lap("town_model:68")
	Smial.add_part(ground, yard, Transform3D(Basis(), Vector3(0.0, 0.02, 0.0)), YARD)
	LapSpy_town_model.lap("town_model:69")
	for along_x: bool in [true, false]:
		LapSpy_town_model.lap("town_model:70")
		var street := ShapeLibrary.make_box(Vector3(half.x * 2.0 if along_x else STREET, 0.05, STREET if along_x else half.y * 2.0))
		LapSpy_town_model.lap("town_model:71")
		Smial.add_part(ground, street, Transform3D(Basis(), Vector3(0.0, 0.03, 0.0)), YARD * 0.82)
	# The wall, side by side, with a gap for each gate and the gatehouse's towers either side of it.
	LapSpy_town_model.lap("town_model:73")
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	LapSpy_town_model.lap("town_model:74")
	for side: int in range(4):
		LapSpy_town_model.lap("town_model:75")
		var out: Vector3 = outs[side]
		LapSpy_town_model.lap("town_model:76")
		var along := Vector3(-out.z, 0.0, out.x)
		LapSpy_town_model.lap("town_model:77")
		var reach: float = half.y if side % 2 == 0 else half.x
		LapSpy_town_model.lap("town_model:78")
		var out_by: float = half.x if side % 2 == 0 else half.y
		LapSpy_town_model.lap("town_model:79")
		var gated: bool = side in gates
		LapSpy_town_model.lap("town_model:80")
		var spans: Array[Vector2] = []
		LapSpy_town_model.lap("town_model:81")
		if gated:
			LapSpy_town_model.lap("town_model:82")
			spans.append_array([Vector2(-reach, -GATE_GAP * 0.5), Vector2(GATE_GAP * 0.5, reach)])
		else:
			LapSpy_town_model.lap("town_model:84")
			spans.append(Vector2(-reach, reach))
		LapSpy_town_model.lap("town_model:85")
		for span: Vector2 in spans:
			LapSpy_town_model.lap("town_model:86")
			wall_run(stone, out * out_by, along, span, rng)
		LapSpy_town_model.lap("town_model:87")
		if gated and great_gate and side == 1:
			LapSpy_town_model.lap("town_model:88")
			great_gatehouse(stone, out * out_by, along, out, rng)
		elif gated:
			LapSpy_town_model.lap("town_model:90")
			gatehouse(stone, out * out_by, along, out)
	# A squat tower at each corner.
	LapSpy_town_model.lap("town_model:92")
	var tower: Mesh = NatureMeshes.mesh("tower_round")
	LapSpy_town_model.lap("town_model:93")
	var towers := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:94")
	towers.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:95")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		LapSpy_town_model.lap("town_model:96")
		var at := Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		LapSpy_town_model.lap("town_model:97")
		if tower != null:
			LapSpy_town_model.lap("town_model:98")
			var rise: float = TOWER_HIGH / NatureKit.height_of("tower_round")
			LapSpy_town_model.lap("town_model:99")
			GpuReadback.append(towers, tower, 0, Transform3D(Basis.from_scale(Vector3(TOWER_ACROSS, rise, TOWER_ACROSS)), at))
		else:
			LapSpy_town_model.lap("town_model:101")
			var drum := ShapeLibrary.make_cylinder(TOWER_ACROSS * 0.55, TOWER_ACROSS * 0.5, TOWER_HIGH, 10)
			LapSpy_town_model.lap("town_model:102")
			Smial.add_part(stone, drum, Transform3D(Basis(), at + Vector3.UP * TOWER_HIGH * 0.5), Color.WHITE)
		LapSpy_town_model.lap("town_model:103")
		var cap := ShapeLibrary.make_cylinder(TOWER_ACROSS * 0.6, TOWER_ACROSS * 0.6, 0.22, 10)
		LapSpy_town_model.lap("town_model:104")
		Smial.add_part(stone, cap, Transform3D(Basis(), at + Vector3.UP * (TOWER_HIGH + 0.11)), Color.WHITE)
	LapSpy_town_model.lap("town_model:105")
	var parts: Array[Array] = []
	LapSpy_town_model.lap("town_model:106")
	var wall_material: ShaderMaterial = Palette.shade(null, tint * WALL_STONE, 1.0, 0.0, Palette.DETAIL_ROCK)
	LapSpy_town_model.lap("town_model:107")
	parts.append([GpuReadback.made(stone), wall_material, "Wall"])
	LapSpy_town_model.lap("town_model:108")
	if tower != null:
		LapSpy_town_model.lap("town_model:109")
		parts.append([GpuReadback.made(towers), Palette.shade(tower.surface_get_material(0) as StandardMaterial3D, tint * WALL_STONE, 0.12),
			"Towers"])
	LapSpy_town_model.lap("town_model:111")
	parts.append([GpuReadback.made(ground), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Yard"])
	# The houses in the four quarters between the streets, facing them, and a hall by the square.
	LapSpy_town_model.lap("town_model:113")
	var lots: Array[Dictionary] = []
	LapSpy_town_model.lap("town_model:114")
	for qx: float in [-1.0, 1.0]:
		LapSpy_town_model.lap("town_model:115")
		for qz: float in [-1.0, 1.0]:
			LapSpy_town_model.lap("town_model:116")
			lots.append_array(quarter_lots(Vector2(qx, qz), half, rng))
	# A town drawn small -- its model standing inside the room it is entered from, seven units across, as
	# Ost-in-Edhil's and the Grey Havens' do -- has no room for a house between its streets and its walls: its
	# walls, towers and gates alone. Picking the hall among none divided by nothing, and the explorer stopped.
	LapSpy_town_model.lap("town_model:120")
	if not lots.is_empty():
		LapSpy_town_model.lap("town_model:121")
		lots[rng.randi() % lots.size()]["hall"] = true
		LapSpy_town_model.lap("town_model:122")
		parts.append_array(houses(lots, look, tint, rng, seed))
	LapSpy_town_model.lap("town_model:123")
	var green: Array[Vector3] = scatter_green(half, lots, rng, 2)
	LapSpy_town_model.lap("town_model:124")
	if not green.is_empty():
		LapSpy_town_model.lap("town_model:125")
		parts.append(trees(green, rng))
	LapSpy_town_model.lap("town_model:126")
	return parts

## A stretch of wall from `span.x` to `span.y` along `along`, standing at `at`, with merlons along its
## top, a shade of difference from one stone to the next.
static func wall_run(stone: SurfaceTool, at: Vector3, along: Vector3, span: Vector2, rng: RandomNumberGenerator) -> void:
	LapSpy_town_model.lap("town_model:131")
	var length: float = span.y - span.x
	LapSpy_town_model.lap("town_model:132")
	if length <= 0.05:
		LapSpy_town_model.lap("town_model:133")
		return
	LapSpy_town_model.lap("town_model:134")
	var middle: Vector3 = at + along * (span.x + span.y) * 0.5
	LapSpy_town_model.lap("town_model:135")
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	LapSpy_town_model.lap("town_model:136")
	var run := ShapeLibrary.make_box(Vector3(length, WALL_HIGH, WALL_THICK))
	LapSpy_town_model.lap("town_model:137")
	Smial.add_part(stone, run, Transform3D(basis, middle + Vector3.UP * WALL_HIGH * 0.5), Color.WHITE)
	LapSpy_town_model.lap("town_model:138")
	var count: int = int(length / 0.7)
	LapSpy_town_model.lap("town_model:139")
	for i: int in range(count):
		LapSpy_town_model.lap("town_model:140")
		var merlon := ShapeLibrary.make_box(Vector3(0.36, 0.32, WALL_THICK + 0.04))
		LapSpy_town_model.lap("town_model:141")
		var x: float = span.x + (i + 0.5) * length / count
		LapSpy_town_model.lap("town_model:142")
		Smial.add_part(stone, merlon, Transform3D(basis, at + along * x + Vector3.UP * (WALL_HIGH + 0.16)),
			Color.WHITE * rng.randf_range(0.92, 1.04))

## A small gatehouse over a gap in the wall: two square towers either side, a lintel over the way through
## and its gates standing open.
static func gatehouse(stone: SurfaceTool, at: Vector3, along: Vector3, out: Vector3) -> void:
	LapSpy_town_model.lap("town_model:148")
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	LapSpy_town_model.lap("town_model:149")
	for side: float in [-1.0, 1.0]:
		LapSpy_town_model.lap("town_model:150")
		var post := ShapeLibrary.make_box(Vector3(0.9, WALL_HIGH + 0.7, 1.0))
		LapSpy_town_model.lap("town_model:151")
		Smial.add_part(stone, post, Transform3D(basis, at + along * side * (GATE_GAP * 0.5 + 0.45) + Vector3.UP * (WALL_HIGH + 0.7) * 0.5), Color.WHITE)
	LapSpy_town_model.lap("town_model:152")
	var lintel := ShapeLibrary.make_box(Vector3(GATE_GAP + 1.8, 0.45, 1.0))
	LapSpy_town_model.lap("town_model:153")
	Smial.add_part(stone, lintel, Transform3D(basis, at + Vector3.UP * (WALL_HIGH + 0.45)), Color.WHITE)
	LapSpy_town_model.lap("town_model:154")
	for side: float in [-1.0, 1.0]:
		LapSpy_town_model.lap("town_model:155")
		var leaf := ShapeLibrary.make_box(Vector3(GATE_GAP * 0.48, WALL_HIGH, 0.1))
		LapSpy_town_model.lap("town_model:156")
		var hinge: Vector3 = at + along * side * GATE_GAP * 0.5 + out * 0.15
		LapSpy_town_model.lap("town_model:157")
		var swung := Basis(Vector3.UP, side * 1.2) * basis
		LapSpy_town_model.lap("town_model:158")
		Smial.add_part(stone, leaf, Transform3D(swung, hinge - (swung * Vector3(side * GATE_GAP * 0.24, 0.0, 0.0)) + Vector3.UP * WALL_HIGH * 0.5),
			TIMBER / WALL_STONE)

## A great gatehouse over the main gap in the wall (the user, 2026-10-30: "city with formidable gate"; Fornost's: "double
## gates, portcullis with two gates north and south and rooms above it"): two tall square towers either side with merlons,
## standing out of the wall, the gate's own storey over the way through between them, and the portcullis half down in it.
static func great_gatehouse(stone: SurfaceTool, at: Vector3, along: Vector3, out: Vector3, rng: RandomNumberGenerator) -> void:
	LapSpy_town_model.lap("town_model:165")
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	LapSpy_town_model.lap("town_model:166")
	var tall: float = WALL_HIGH * GREAT_GATE_RISE
	LapSpy_town_model.lap("town_model:167")
	var tower := Vector3(GREAT_TOWER_ACROSS, tall, GREAT_TOWER_ACROSS)
	LapSpy_town_model.lap("town_model:168")
	for side: float in [-1.0, 1.0]:
		LapSpy_town_model.lap("town_model:169")
		var middle: Vector3 = at + along * side * (GATE_GAP * 0.5 + GREAT_TOWER_ACROSS * 0.5) + out * 0.35
		LapSpy_town_model.lap("town_model:170")
		Smial.add_part(stone, ShapeLibrary.make_box(tower), Transform3D(basis, middle + Vector3.UP * tall * 0.5), Color.WHITE)
		LapSpy_town_model.lap("town_model:171")
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			LapSpy_town_model.lap("town_model:172")
			var merlon := ShapeLibrary.make_box(Vector3(0.4, 0.36, 0.4))
			LapSpy_town_model.lap("town_model:173")
			var spot: Vector3 = middle + (basis * Vector3(corner.x, 0.0, corner.y)) * (GREAT_TOWER_ACROSS * 0.5 - 0.2)
			LapSpy_town_model.lap("town_model:174")
			Smial.add_part(stone, merlon, Transform3D(basis, spot + Vector3.UP * (tall + 0.18)), Color.WHITE * rng.randf_range(0.92, 1.04))
	# The room over the gate: a storey from the wall's top up to near the towers', the full width between them.
	LapSpy_town_model.lap("town_model:176")
	var over_low: float = WALL_HIGH * 0.95
	LapSpy_town_model.lap("town_model:177")
	var over_high: float = tall * 0.82
	LapSpy_town_model.lap("town_model:178")
	var room := ShapeLibrary.make_box(Vector3(GATE_GAP + 0.1, over_high - over_low, GREAT_TOWER_ACROSS * 0.85))
	LapSpy_town_model.lap("town_model:179")
	Smial.add_part(stone, room, Transform3D(basis, at + out * 0.35 + Vector3.UP * (over_low + over_high) * 0.5), Color.WHITE * 0.96)
	# The portcullis: iron bars down the way through, half lowered, a dark grate against the stone.
	LapSpy_town_model.lap("town_model:181")
	var bars: int = 6
	LapSpy_town_model.lap("town_model:182")
	for i: int in range(bars):
		LapSpy_town_model.lap("town_model:183")
		var x: float = -GATE_GAP * 0.5 + (i + 0.5) * GATE_GAP / bars
		LapSpy_town_model.lap("town_model:184")
		var bar := ShapeLibrary.make_box(Vector3(0.08, over_low * 0.55, 0.08))
		LapSpy_town_model.lap("town_model:185")
		Smial.add_part(stone, bar, Transform3D(basis, at + along * x + out * (GREAT_TOWER_ACROSS * 0.35) + Vector3.UP * over_low * 0.72),
			IRON / WALL_STONE)
	LapSpy_town_model.lap("town_model:187")
	for y: float in [0.55, 0.8]:
		LapSpy_town_model.lap("town_model:188")
		var rail := ShapeLibrary.make_box(Vector3(GATE_GAP, 0.07, 0.08))
		LapSpy_town_model.lap("town_model:189")
		Smial.add_part(stone, rail, Transform3D(basis, at + out * (GREAT_TOWER_ACROSS * 0.35) + Vector3.UP * over_low * y), IRON / WALL_STONE)

## The parts of a ruin round a model on a footprint `across` wide and `deep` deep (PortalIcon, a hand's `model_ruins`):
## the broken ring of an old curtain wall a little in from the footprint's edge, standing to a share of its height in
## stretches with gaps between, a few roofless house shells inside it and rubble at their feet; the middle left clear
## for the model. Fornost's Old Castle on its hill with the ruins round it (the user, 2026-10-30: "granite hill, ruined
## castle on it, ruins around"). Its seed keeps the same breaks in every build. [mesh, material, label] each.
static func ruins(across: float, deep: float, look: Dictionary, seed: String, clear: float) -> Array[Array]:
	LapSpy_town_model.lap("town_model:197")
	var rng := RandomNumberGenerator.new()
	LapSpy_town_model.lap("town_model:198")
	rng.seed = ("ruins:" + seed).hash()
	LapSpy_town_model.lap("town_model:199")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	LapSpy_town_model.lap("town_model:200")
	var half := Vector2(across * 0.5 - WALL_INSET * 0.6, deep * 0.5 - WALL_INSET * 0.6)
	LapSpy_town_model.lap("town_model:201")
	var stone := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:202")
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:203")
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	LapSpy_town_model.lap("town_model:204")
	for side: int in range(4):
		LapSpy_town_model.lap("town_model:205")
		var out: Vector3 = outs[side]
		LapSpy_town_model.lap("town_model:206")
		var along := Vector3(-out.z, 0.0, out.x)
		LapSpy_town_model.lap("town_model:207")
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		LapSpy_town_model.lap("town_model:208")
		var reach: float = half.y if side % 2 == 0 else half.x
		LapSpy_town_model.lap("town_model:209")
		var out_by: float = half.x if side % 2 == 0 else half.y
		LapSpy_town_model.lap("town_model:210")
		var x: float = -reach
		LapSpy_town_model.lap("town_model:211")
		while x < reach:
			LapSpy_town_model.lap("town_model:212")
			var length: float = minf(rng.randf_range(0.8, 2.4), reach - x)
			LapSpy_town_model.lap("town_model:213")
			if rng.randf() < RUIN_STANDING:
				LapSpy_town_model.lap("town_model:214")
				var high: float = WALL_HIGH * rng.randf_range(0.25, 1.0)
				LapSpy_town_model.lap("town_model:215")
				var run := ShapeLibrary.make_box(Vector3(length, high, WALL_THICK))
				LapSpy_town_model.lap("town_model:216")
				Smial.add_part(stone, run, Transform3D(basis, out * out_by + along * (x + length * 0.5) + Vector3.UP * high * 0.5),
					Color.WHITE * rng.randf_range(0.86, 1.02))
			else:
				LapSpy_town_model.lap("town_model:219")
				rubble(stone, out * out_by + along * (x + length * 0.5), length, rng)
			LapSpy_town_model.lap("town_model:220")
			x += length + rng.randf_range(0.0, 0.6)
	# Roofless houses between the ring and the clear middle.
	LapSpy_town_model.lap("town_model:222")
	var placed: int = 0
	LapSpy_town_model.lap("town_model:223")
	var tries: int = 0
	LapSpy_town_model.lap("town_model:224")
	while placed < RUIN_HOUSES and tries < 40:
		LapSpy_town_model.lap("town_model:225")
		tries += 1
		LapSpy_town_model.lap("town_model:226")
		var at := Vector3(rng.randf_range(-half.x + 1.2, half.x - 1.2), 0.0, rng.randf_range(-half.y + 1.2, half.y - 1.2))
		LapSpy_town_model.lap("town_model:227")
		if absf(at.x) < clear * 0.5 + 0.9 and absf(at.z) < clear * 0.5 + 0.9:
			LapSpy_town_model.lap("town_model:228")
			continue
		LapSpy_town_model.lap("town_model:229")
		placed += 1
		LapSpy_town_model.lap("town_model:230")
		var size := Vector2(rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y), rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y))
		LapSpy_town_model.lap("town_model:231")
		var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))
		LapSpy_town_model.lap("town_model:232")
		for wall: int in range(4):
			LapSpy_town_model.lap("town_model:233")
			if rng.randf() < 0.25:
				LapSpy_town_model.lap("town_model:234")
				continue
			LapSpy_town_model.lap("town_model:235")
			var long_side: bool = wall % 2 == 0
			LapSpy_town_model.lap("town_model:236")
			var high: float = HOUSE_HIGH * rng.randf_range(0.4, 1.1)
			LapSpy_town_model.lap("town_model:237")
			var piece := ShapeLibrary.make_box(Vector3(size.x if long_side else 0.22, high, 0.22 if long_side else size.y))
			LapSpy_town_model.lap("town_model:238")
			var offset := Vector3(0.0 if long_side else (size.x * 0.5 if wall == 1 else -size.x * 0.5), high * 0.5,
				0.0 if not long_side else (size.y * 0.5 if wall == 0 else -size.y * 0.5))
			LapSpy_town_model.lap("town_model:240")
			Smial.add_part(stone, piece, Transform3D(turn, at + turn * offset), PLASTER[rng.randi() % PLASTER.size()] * 0.8 / WALL_STONE)
		LapSpy_town_model.lap("town_model:241")
		rubble(stone, at + turn * Vector3(size.x * 0.6, 0.0, 0.0), 1.0, rng)
	LapSpy_town_model.lap("town_model:242")
	return [[GpuReadback.made(stone), Palette.shade(null, tint * WALL_STONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Ruins"]]

static func rubble(stone: SurfaceTool, at: Vector3, length: float, rng: RandomNumberGenerator) -> void:
	LapSpy_town_model.lap("town_model:245")
	var unit: Array = Smial.unit_box()
	LapSpy_town_model.lap("town_model:246")
	for i: int in range(maxi(1, int(length * 1.5))):
		LapSpy_town_model.lap("town_model:247")
		var block := Vector3(rng.randf_range(0.25, 0.6), rng.randf_range(0.15, 0.4), rng.randf_range(0.25, 0.6))
		LapSpy_town_model.lap("town_model:248")
		var spot: Vector3 = at + Vector3(rng.randf_range(-length * 0.5, length * 0.5), 0.1, rng.randf_range(-0.5, 0.5))
		LapSpy_town_model.lap("town_model:249")
		Smial.add_box(stone, unit, block, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)), spot), Color.WHITE * rng.randf_range(0.8, 0.98))

## Where the houses of one quarter of the town stand: lots along the two streets bounding it, turned to
## face them, in rows filling the quarter from the square outwards. Each {"at", "size", "yaw"}.
static func quarter_lots(quarter: Vector2, half: Vector2, rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_town_model.lap("town_model:254")
	var lots: Array[Dictionary] = []
	LapSpy_town_model.lap("town_model:255")
	var inner := Vector2(STREET * 0.5 + 0.35, STREET * 0.5 + 0.35)
	LapSpy_town_model.lap("town_model:256")
	var outer: Vector2 = half - Vector2(WALL_THICK + 0.35, WALL_THICK + 0.35)
	LapSpy_town_model.lap("town_model:257")
	var x: float = inner.x
	LapSpy_town_model.lap("town_model:258")
	while x < outer.x - HOUSE_SIZE.x * 0.5:
		LapSpy_town_model.lap("town_model:259")
		var z: float = inner.y
		LapSpy_town_model.lap("town_model:260")
		var width: float = rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y)
		LapSpy_town_model.lap("town_model:261")
		if x + width > outer.x:
			LapSpy_town_model.lap("town_model:262")
			break
		LapSpy_town_model.lap("town_model:263")
		while z < outer.y - HOUSE_SIZE.x * 0.5:
			LapSpy_town_model.lap("town_model:264")
			var depth: float = rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y)
			LapSpy_town_model.lap("town_model:265")
			if z + depth > outer.y:
				LapSpy_town_model.lap("town_model:266")
				break
			LapSpy_town_model.lap("town_model:267")
			if rng.randf() < 0.85:
				LapSpy_town_model.lap("town_model:268")
				var centre := Vector2(quarter.x * (x + width * 0.5), quarter.y * (z + depth * 0.5))
				# Facing the nearer street.
				LapSpy_town_model.lap("town_model:270")
				var yaw: float = 0.0 if absf(centre.y) < absf(centre.x) else PI * 0.5
				LapSpy_town_model.lap("town_model:271")
				lots.append({"at": centre, "size": Vector2(width * 0.9, depth * 0.9), "yaw": yaw})
			LapSpy_town_model.lap("town_model:272")
			z += depth + 0.25
		LapSpy_town_model.lap("town_model:273")
		x += width + 0.25
	LapSpy_town_model.lap("town_model:274")
	return lots

## The houses on their lots: walls of plaster or timber and a roof of thatch, shingles or slate, grouped
## by covering so that the roofs are a few parts, not one each. A hall stands taller.
static func houses(lots: Array[Dictionary], look: Dictionary, tint: Color, rng: RandomNumberGenerator, seed: String) -> Array[Array]:
	LapSpy_town_model.lap("town_model:279")
	var parts: Array[Array] = []
	LapSpy_town_model.lap("town_model:280")
	var walls := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:281")
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:282")
	var roofs: Dictionary[String, SurfaceTool] = {}
	LapSpy_town_model.lap("town_model:283")
	var roof: Mesh = NatureMeshes.mesh("roof_gable")
	LapSpy_town_model.lap("town_model:284")
	var names: Array = MapRoof.COVERINGS.keys()
	LapSpy_town_model.lap("town_model:285")
	for lot: Dictionary in lots:
		LapSpy_town_model.lap("town_model:286")
		var size: Vector2 = lot["size"]
		LapSpy_town_model.lap("town_model:287")
		var high: float = HOUSE_HIGH * (1.5 if lot.has("hall") else rng.randf_range(0.9, 1.15))
		LapSpy_town_model.lap("town_model:288")
		if lot.has("hall"):
			LapSpy_town_model.lap("town_model:289")
			size *= 1.3
		LapSpy_town_model.lap("town_model:290")
		var at := Vector3((lot["at"] as Vector2).x, 0.0, (lot["at"] as Vector2).y)
		LapSpy_town_model.lap("town_model:291")
		var turn := Basis(Vector3.UP, float(lot["yaw"]))
		LapSpy_town_model.lap("town_model:292")
		var box := ShapeLibrary.make_box(Vector3(size.x, high, size.y))
		LapSpy_town_model.lap("town_model:293")
		Smial.add_part(walls, box, Transform3D(turn, at + Vector3.UP * high * 0.5), PLASTER[rng.randi() % PLASTER.size()])
		LapSpy_town_model.lap("town_model:294")
		var covering: String = str(names[rng.randi() % names.size()]) if not lot.has("hall") else "slate"
		LapSpy_town_model.lap("town_model:295")
		if not roofs.has(covering):
			LapSpy_town_model.lap("town_model:296")
			roofs[covering] = SurfaceTool.new()
			LapSpy_town_model.lap("town_model:297")
			roofs[covering].begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_town_model.lap("town_model:298")
		var rise: float = size.x * rng.randf_range(0.45, 0.6)
		LapSpy_town_model.lap("town_model:299")
		if roof != null:
			LapSpy_town_model.lap("town_model:300")
			var stretch := Vector3((size.x + 0.35) / NatureKit.width_of("roof_gable"), rise / NatureKit.height_of("roof_gable"),
				(size.y + 0.35) / NatureKit.depth_of("roof_gable"))
			LapSpy_town_model.lap("town_model:302")
			GpuReadback.append(roofs[covering], roof, 0, Transform3D(turn * Basis.from_scale(stretch), at + Vector3.UP * high))
		else:
			LapSpy_town_model.lap("town_model:304")
			var prism := ShapeLibrary.make_prism(Vector3(size.x + 0.35, rise, size.y + 0.35))
			LapSpy_town_model.lap("town_model:305")
			GpuReadback.append(roofs[covering], prism, 0, Transform3D(turn, at + Vector3.UP * (high + rise * 0.5)))
	LapSpy_town_model.lap("town_model:306")
	parts.append([GpuReadback.made(walls), Palette.shade(null, tint * Color(0.9, 0.88, 0.84), 1.0, 0.0, Palette.DETAIL_NONE), "Houses"])
	LapSpy_town_model.lap("town_model:307")
	for covering: String in roofs:
		LapSpy_town_model.lap("town_model:308")
		var kind: Dictionary = MapRoof.COVERINGS[covering]
		LapSpy_town_model.lap("town_model:309")
		var shade: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (kind["tint"] as Color)
		LapSpy_town_model.lap("town_model:310")
		var source: StandardMaterial3D = roof.surface_get_material(0) as StandardMaterial3D if roof != null else null
		LapSpy_town_model.lap("town_model:311")
		parts.append([GpuReadback.made(roofs[covering]), Palette.shade(source, shade, MapRoof.ROOF_SATURATION, 0.02, int(kind["detail"])),
			"Roofs_" + covering])
	LapSpy_town_model.lap("town_model:313")
	return parts

## Where a few trees stand in the town: spots between the lots, clear of the streets.
static func scatter_green(half: Vector2, lots: Array[Dictionary], rng: RandomNumberGenerator, count: int) -> Array[Vector3]:
	LapSpy_town_model.lap("town_model:317")
	var spots: Array[Vector3] = []
	LapSpy_town_model.lap("town_model:318")
	for attempt: int in range(40):
		LapSpy_town_model.lap("town_model:319")
		if spots.size() >= count:
			LapSpy_town_model.lap("town_model:320")
			break
		LapSpy_town_model.lap("town_model:321")
		var p := Vector2(rng.randf_range(-half.x + 1.2, half.x - 1.2), rng.randf_range(-half.y + 1.2, half.y - 1.2))
		LapSpy_town_model.lap("town_model:322")
		if absf(p.x) < STREET or absf(p.y) < STREET:
			LapSpy_town_model.lap("town_model:323")
			continue
		LapSpy_town_model.lap("town_model:324")
		var clear: bool = true
		LapSpy_town_model.lap("town_model:325")
		for lot: Dictionary in lots:
			LapSpy_town_model.lap("town_model:326")
			if (lot["at"] as Vector2).distance_to(p) < 1.4:
				LapSpy_town_model.lap("town_model:327")
				clear = false
				LapSpy_town_model.lap("town_model:328")
				break
		LapSpy_town_model.lap("town_model:329")
		if clear:
			LapSpy_town_model.lap("town_model:330")
			spots.append(Vector3(p.x, 0.0, p.y))
	LapSpy_town_model.lap("town_model:331")
	return spots

## Round-crowned little trees at `spots`, their trunks and crowns in one part.
static func trees(spots: Array[Vector3], rng: RandomNumberGenerator) -> Array:
	LapSpy_town_model.lap("town_model:335")
	var surface := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:336")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:337")
	for at: Vector3 in spots:
		LapSpy_town_model.lap("town_model:338")
		var tall: float = rng.randf_range(1.6, 2.3)
		LapSpy_town_model.lap("town_model:339")
		var trunk := ShapeLibrary.make_cylinder(0.12, 0.08, tall * 0.5, 6)
		LapSpy_town_model.lap("town_model:340")
		Smial.add_part(surface, trunk, Transform3D(Basis(), at + Vector3.UP * tall * 0.25), TIMBER)
		LapSpy_town_model.lap("town_model:341")
		var crown := ShapeLibrary.make_sphere(tall * 0.32, tall * 0.56, 8, 4)
		LapSpy_town_model.lap("town_model:342")
		Smial.add_part(surface, crown, Transform3D(Basis(), at + Vector3.UP * tall * 0.68), LEAVES * rng.randf_range(0.85, 1.1))
	LapSpy_town_model.lap("town_model:343")
	if spots.is_empty():
		LapSpy_town_model.lap("town_model:344")
		var nothing := ShapeLibrary.make_box(Vector3(0.01, 0.01, 0.01))
		LapSpy_town_model.lap("town_model:345")
		Smial.add_part(surface, nothing, Transform3D(Basis(), Vector3.DOWN), LEAVES)
	LapSpy_town_model.lap("town_model:346")
	return [GpuReadback.made(surface), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Trees"]

## The parts of a village on a footprint: houses round a green inside a hedge with its gap towards -Z, a
## well on the green, garden plots and trees; `shire` for a Shire village, whose houses are little hills
## with round doors (Smial), drawn at the model's scale.
static func village(across: float, deep: float, look: Dictionary, seed: String, shire: bool) -> Array[Array]:
	LapSpy_town_model.lap("town_model:352")
	var rng := RandomNumberGenerator.new()
	LapSpy_town_model.lap("town_model:353")
	rng.seed = ("village:" + seed).hash()
	LapSpy_town_model.lap("town_model:354")
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	LapSpy_town_model.lap("town_model:355")
	var half := Vector2(across * 0.5 - 0.8, deep * 0.5 - 0.8)
	LapSpy_town_model.lap("town_model:356")
	var parts: Array[Array] = []
	# The hedge round it, a gap left towards the way in.
	LapSpy_town_model.lap("town_model:358")
	var hedge := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:359")
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:360")
	var perimeter: Array[Vector3] = []
	LapSpy_town_model.lap("town_model:361")
	var steps: int = 44
	LapSpy_town_model.lap("town_model:362")
	for i: int in range(steps):
		LapSpy_town_model.lap("town_model:363")
		var t: float = float(i) / steps
		LapSpy_town_model.lap("town_model:364")
		var p: Vector3
		LapSpy_town_model.lap("town_model:365")
		var edge: int = int(t * 4.0)
		LapSpy_town_model.lap("town_model:366")
		var f: float = t * 4.0 - edge
		LapSpy_town_model.lap("town_model:367")
		match edge:
			0: p = Vector3(lerpf(-half.x, half.x, f), 0.0, -half.y)
			1: p = Vector3(half.x, 0.0, lerpf(-half.y, half.y, f))
			2: p = Vector3(lerpf(half.x, -half.x, f), 0.0, half.y)
			_: p = Vector3(-half.x, 0.0, lerpf(half.y, -half.y, f))
		LapSpy_town_model.lap("town_model:372")
		if absf(p.z + half.y) < 0.01 and absf(p.x) < 1.4:
			LapSpy_town_model.lap("town_model:373")
			continue
		LapSpy_town_model.lap("town_model:374")
		perimeter.append(p)
	LapSpy_town_model.lap("town_model:375")
	for p: Vector3 in perimeter:
		LapSpy_town_model.lap("town_model:376")
		var radius: float = rng.randf_range(0.45, 0.6)
		LapSpy_town_model.lap("town_model:377")
		var bush := ShapeLibrary.make_sphere(radius, radius * 1.5, 7, 4)
		LapSpy_town_model.lap("town_model:378")
		Smial.add_part(hedge, bush, Transform3D(Basis(), p + Vector3.UP * bush.radius * 0.55), HEDGE * rng.randf_range(0.85, 1.12))
	# The green, and a well on it.
	LapSpy_town_model.lap("town_model:380")
	var green := ShapeLibrary.make_cylinder(2.2, 2.2, 0.04, 16)
	LapSpy_town_model.lap("town_model:381")
	var yard := SurfaceTool.new()
	LapSpy_town_model.lap("town_model:382")
	yard.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_town_model.lap("town_model:383")
	Smial.add_part(yard, green, Transform3D(Basis(), Vector3(GREEN.x, 0.02, GREEN.y)), LEAVES * 1.25)
	LapSpy_town_model.lap("town_model:384")
	var well := ShapeLibrary.make_cylinder(0.42, 0.42, 0.5, 10)
	LapSpy_town_model.lap("town_model:385")
	Smial.add_part(yard, well, Transform3D(Basis(), Vector3(GREEN.x, 0.25, GREEN.y)), WALL_STONE * 0.8)
	# Garden plots behind the houses: strips of tilled earth and green rows.
	LapSpy_town_model.lap("town_model:387")
	for i: int in range(4):
		LapSpy_town_model.lap("town_model:388")
		var plot := ShapeLibrary.make_box(Vector3(rng.randf_range(1.4, 2.2), 0.06, rng.randf_range(0.8, 1.2)))
		LapSpy_town_model.lap("town_model:389")
		var at := Vector3(rng.randf_range(-half.x + 1.5, half.x - 1.5), 0.03, rng.randf_range(half.y * 0.45, half.y - 0.9))
		LapSpy_town_model.lap("town_model:390")
		Smial.add_part(yard, plot, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), at),
			Color(0.42, 0.36, 0.26) if i % 2 == 0 else Color(0.4, 0.46, 0.3))
	LapSpy_town_model.lap("town_model:392")
	parts.append([GpuReadback.made(hedge), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Hedge"])
	LapSpy_town_model.lap("town_model:393")
	parts.append([GpuReadback.made(yard), Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), "Green"])
	LapSpy_town_model.lap("town_model:394")
	var lots: Array[Dictionary] = green_lots(half, rng)
	LapSpy_town_model.lap("town_model:395")
	if shire:
		LapSpy_town_model.lap("town_model:396")
		parts.append_array(hill_houses(lots, look, seed))
	else:
		LapSpy_town_model.lap("town_model:398")
		parts.append_array(houses(lots, look, tint, rng, seed))
	LapSpy_town_model.lap("town_model:399")
	parts.append(trees(scatter_green(half, lots, rng, 3), rng))
	LapSpy_town_model.lap("town_model:400")
	return parts

static func green_lots(half: Vector2, rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_town_model.lap("town_model:403")
	var count: int = rng.randi_range(5, 7)
	LapSpy_town_model.lap("town_model:404")
	var lots: Array[Dictionary] = []
	LapSpy_town_model.lap("town_model:405")
	for i: int in range(count):
		LapSpy_town_model.lap("town_model:406")
		var angle: float = TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / count + PI * 0.5
		LapSpy_town_model.lap("town_model:407")
		var reach := Vector2(half.x * 0.62, half.y * 0.62)
		LapSpy_town_model.lap("town_model:408")
		var at := Vector2(cos(angle) * reach.x, sin(angle) * reach.y + GREEN.y)
		LapSpy_town_model.lap("town_model:409")
		if at.y < -half.y * 0.4 and absf(at.x) < 1.6:
			LapSpy_town_model.lap("town_model:410")
			continue
		LapSpy_town_model.lap("town_model:411")
		var toward: Vector2 = GREEN - at
		LapSpy_town_model.lap("town_model:412")
		lots.append({"at": at, "size": Vector2(rng.randf_range(1.8, 2.4), rng.randf_range(1.5, 1.9)),
			"yaw": atan2(toward.x, toward.y)})
	LapSpy_town_model.lap("town_model:414")
	return lots

static func hill_place(lot: Dictionary) -> Transform3D:
	LapSpy_town_model.lap("town_model:417")
	var at: Vector2 = lot["at"]
	LapSpy_town_model.lap("town_model:418")
	return Transform3D(Basis(Vector3.UP, float(lot["yaw"]) + PI).scaled(Vector3.ONE * HILL_SCALE), Vector3(at.x, 0.0, at.y))

const GREEN := Vector2(0.0, 0.4)
const HILL_SCALE: float = 0.2
const HILL_GROUND := Rect2(-9.9, -5.9, 19.8, 15.8)
static func hill_houses(lots: Array[Dictionary], look: Dictionary, seed: String) -> Array[Array]:
	LapSpy_town_model.lap("town_model:424")
	var merged: Dictionary[String, SurfaceTool] = {}
	LapSpy_town_model.lap("town_model:425")
	var materials: Dictionary[String, Material] = {}
	LapSpy_town_model.lap("town_model:426")
	for i: int in range(lots.size()):
		LapSpy_town_model.lap("town_model:427")
		var lot: Dictionary = lots[i]
		LapSpy_town_model.lap("town_model:428")
		var spec: Dictionary = {"rect": Rect2(-6.0, -4.0, 12.0, 10.0), "sides": ["bank", "front", "bank", "bank"], "banks": [3.0, 0.0, 3.0, 3.0]}
		LapSpy_town_model.lap("town_model:429")
		var door_at := Vector3(0.0, 0.0, -4.0 - Smial.FACE_OUT)
		LapSpy_town_model.lap("town_model:430")
		var place: Transform3D = hill_place(lot)
		LapSpy_town_model.lap("town_model:431")
		var placed: Dictionary = SmialModel.choose(seed + ":" + str(i), HILL_GROUND)
		LapSpy_town_model.lap("town_model:432")
		var model_parts: Array[Array] = []
		LapSpy_town_model.lap("town_model:433")
		if not placed.is_empty():
			LapSpy_town_model.lap("town_model:434")
			model_parts = SmialModel.parts(str(placed["name"]))
		LapSpy_town_model.lap("town_model:435")
		if not model_parts.is_empty():
			LapSpy_town_model.lap("town_model:436")
			var label: String = "Model_" + str(placed["name"])
			LapSpy_town_model.lap("town_model:437")
			for each: Array in model_parts:
				LapSpy_town_model.lap("town_model:438")
				if not merged.has(label):
					LapSpy_town_model.lap("town_model:439")
					merged[label] = SurfaceTool.new()
					LapSpy_town_model.lap("town_model:440")
					merged[label].begin(Mesh.PRIMITIVE_TRIANGLES)
					LapSpy_town_model.lap("town_model:441")
					materials[label] = each[2]
				LapSpy_town_model.lap("town_model:442")
				GpuReadback.append(merged[label], each[0], 0, place * (placed["transform"] as Transform3D) * (each[1] as Transform3D))
			LapSpy_town_model.lap("town_model:443")
			continue
		LapSpy_town_model.lap("town_model:444")
		for part: Array in Smial.build([spec], door_at, Vector3.FORWARD, look, seed + ":" + str(i)):
			LapSpy_town_model.lap("town_model:445")
			var label: String = str(part[2])
			LapSpy_town_model.lap("town_model:446")
			if not merged.has(label):
				LapSpy_town_model.lap("town_model:447")
				merged[label] = SurfaceTool.new()
				LapSpy_town_model.lap("town_model:448")
				merged[label].begin(Mesh.PRIMITIVE_TRIANGLES)
				LapSpy_town_model.lap("town_model:449")
				materials[label] = part[1]
			LapSpy_town_model.lap("town_model:450")
			var mesh: Mesh = part[0]
			LapSpy_town_model.lap("town_model:451")
			for surface: int in range(mesh.get_surface_count()):
				LapSpy_town_model.lap("town_model:452")
				GpuReadback.append(merged[label], mesh, surface, place)
	LapSpy_town_model.lap("town_model:453")
	var parts: Array[Array] = []
	LapSpy_town_model.lap("town_model:454")
	for label: String in merged:
		LapSpy_town_model.lap("town_model:455")
		parts.append([GpuReadback.made(merged[label]), materials[label], "Hill" + label])
	LapSpy_town_model.lap("town_model:456")
	return parts
