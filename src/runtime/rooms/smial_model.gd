class_name SmialModel
extends RefCounted
const LapSpy_smial_model = preload("res://tools/lap_spy.gd")

# The Shire's hobbit-houses as models: nine from Meshy's community the user downloaded (CC0 as marked there;
# data/asset-provenance.json, meshy-community-hobbit-houses-2026-10-10; the four of 2026-10-07 were "too catrooney and
# bright") -- turf domes and mossy mounds with round doors, a stone cottage under turf, a round house woven with roots,
# small thatched round houses -- in place of the hill Smial makes where a hobbit's house is drawn as its model
# (PortalIcon), among a Shire village's houses (TownModel), and over the rooms of one drawn in place (MapRoof's
# build_turf_model(), off while the character is inside), where Settlements.is_smial() says a hole, which is in the Shire. Outside the Shire, a
# home named a hobbit hole or a smial (Settlements.is_home(): two in Bree-land) is one of the two small ones, drawn small
# on its square (cosy()), since 2026-10-07: "I guess we can lift my rule, but may be pick some very small very cozy
# model for such a home and make it an instance or so?"
#
# Measured by tools/blender/hobbit_hole_measure.py into DATA_PATH: each one's bounds in its file's units (+Y up, its
# front +Z, as Meshy makes them) and its round door. Each stands whole, as it was made: the yard some of them have
# before the door -- a path, a low fence, a garden plot -- lies on the house's own ground, and the door stands back
# from the ground's front by as much.
#
# Which one stands for a house: a hand's, where the space's `model` names one of the four; else by a hash of the
# place (choose()), the first that fits counting on from there round the four, so a house keeps its model in every
# build and after every restart, and houses vary. A model fits (fit()) when, scaled alike every way, it stays on the
# ground the hill would have covered, its door is a door's size (FolkSize.door_least(HOBBIT) to door_most(HOBBIT)) and it fills enough of that
# ground (FILL_LEAST): a long or odd footprint keeps the hill.
#
# Over the rooms of a house drawn in place (MapRoof), the model covers the rooms whole, scaled past a door's size, and
# is put away while the character is inside, as the Prancing Pony's shell is (the user, 2026-10-10: "Models
# everywhere"); a house with other ways out, or whose rooms no model's shape suits, keeps the hill.
#
# Asked for: "Process all of them" (the four models); "Hobbits belong to shire only!"

## The models' measurements (tools/blender/hobbit_hole_measure.py). Read through load(), whose resource cache keeps
## the parsed file.
const DATA_PATH: String = "res://data/props/hobbit_holes.json"
## How tall a model's round door may stand, at the least and the most: the hobbit row of data/folk_sizes.json (FolkSize.door_least(),
## door_most() of HOBBIT, ADR 0215; today's 1.6 and 3.6 until the user's look at Fable's 1.4 and 2.3, its `proposed`).
const HOBBIT: String = "hobbit"
## How much of the hill's ground, across and deep, a model must fill to stand for it.
const FILL_LEAST: float = 0.55

## The small, cosy ones, which stand for a hobbit's home outside the Shire (cosy()): the two small thatched round houses
## (the mossy burrow, bright green with a red door, was "too bright, we should remove this model", 2026-10-10).
const COSY: Array[String] = ["new_hobbit_low_thatch", "new_hobbit_thatched_cottage"]
const COSY_DOOR: float = 1.7
const COSY_ACROSS: float = 8.5

const HOUSE_COVER: float = 0.9
const HOUSE_SATURATION: float = 0.4
const HOUSE_TINT := Color(0.93, 0.91, 0.86)

## The scale a house model of `height` (and a round door `door_height` tall, 0 for none known) stands at, at most `wanted`: no taller
## than FolkSize.one_storey(""), its door no taller than FolkSize.door_most(HOBBIT).
static func house_scale(wanted: float, height: float, door_height: float = 0.0) -> float:
	LapSpy_smial_model.lap("smial_model:53")
	var scale: float = wanted
	LapSpy_smial_model.lap("smial_model:54")
	if height > 0.0:
		LapSpy_smial_model.lap("smial_model:55")
		scale = minf(scale, FolkSize.one_storey("") / height)
	LapSpy_smial_model.lap("smial_model:56")
	if door_height > 0.0:
		LapSpy_smial_model.lap("smial_model:57")
		scale = minf(scale, FolkSize.door_most(HOBBIT) / door_height)
	LapSpy_smial_model.lap("smial_model:58")
	return scale

static func named_fit(across: float, deep: float, size: Vector3) -> float:
	LapSpy_smial_model.lap("smial_model:61")
	return house_scale(minf(across / size.x, deep / size.z), size.y)

const OWN_FLOORS: Dictionary[String, float] = {
	"res://assets/props/meshy-houses/House_Ruined.glb": 0.469,
	"res://assets/props/meshy-moria-gate/Durins_Tower.glb": 0.153,
}

const FLOOR_PLATES: Dictionary[String, Rect2] = {
	"res://assets/props/meshy-houses/House_Ruined.glb": Rect2(-4.16, -3.76, 7.65, 6.24),
	"res://assets/props/meshy-moria-gate/Durins_Tower.glb": Rect2(-0.48, -0.5, 1.06, 1.0),
}

static func own_floor_area(catalogue: MapCatalogue, id: String, file_bounds: Dictionary[String, AABB]) -> Rect2:
	LapSpy_smial_model.lap("smial_model:74")
	if catalogue.layout == null:
		LapSpy_smial_model.lap("smial_model:75")
		return Rect2()
	LapSpy_smial_model.lap("smial_model:76")
	var cluster: Dictionary = BuildingIndex.cluster_of(catalogue, id)
	LapSpy_smial_model.lap("smial_model:77")
	var roof: Dictionary = TypedRead.dict(cluster, "roof")
	LapSpy_smial_model.lap("smial_model:78")
	var named: String = MapRoof.named_model_of(cluster)
	LapSpy_smial_model.lap("smial_model:79")
	if not FLOOR_PLATES.has(named) or not TypedRead.flag(roof, "keeps_inside") or not TypedRead.flag(roof, "model_over"):
		LapSpy_smial_model.lap("smial_model:80")
		return Rect2()
	LapSpy_smial_model.lap("smial_model:81")
	if not file_bounds.has(named):
		LapSpy_smial_model.lap("smial_model:82")
		file_bounds[named] = MapRoof.bounds_of(MapRoof.file_parts(named))
	LapSpy_smial_model.lap("smial_model:83")
	var bounds: AABB = file_bounds[named]
	LapSpy_smial_model.lap("smial_model:84")
	if not bounds.has_volume():
		LapSpy_smial_model.lap("smial_model:85")
		return Rect2()
	LapSpy_smial_model.lap("smial_model:86")
	var rooms: Array = cluster["rooms"]
	LapSpy_smial_model.lap("smial_model:87")
	var cells: Array = cluster["cells"]
	LapSpy_smial_model.lap("smial_model:88")
	var anchor: Vector3i = cells[maxi(rooms.find(str(cluster["anchor"])), 0)]
	LapSpy_smial_model.lap("smial_model:89")
	var covered: Array[Vector3i] = []
	LapSpy_smial_model.lap("smial_model:90")
	var present: Dictionary[Vector3i, bool] = {}
	LapSpy_smial_model.lap("smial_model:91")
	var drawn := Rect2()
	LapSpy_smial_model.lap("smial_model:92")
	for at: int in cells.size():
		LapSpy_smial_model.lap("smial_model:93")
		var cell: Vector3i = cells[at]
		LapSpy_smial_model.lap("smial_model:94")
		covered.append(cell)
		LapSpy_smial_model.lap("smial_model:95")
		present[cell] = true
		LapSpy_smial_model.lap("smial_model:96")
		if not MapRoof.stood_on(TypedRead.dict(roof, "house"), str(rooms[at])):
			LapSpy_smial_model.lap("smial_model:97")
			continue
		LapSpy_smial_model.lap("smial_model:98")
		var middle := Vector2(cell.x - anchor.x, anchor.y - cell.y) * Grid.SIZE
		LapSpy_smial_model.lap("smial_model:99")
		var area: Rect2 = named_area(named, catalogue, rooms, cells, cell, anchor, Rect2(middle - Vector2.ONE * Grid.SIZE * 0.5, Vector2.ONE * Grid.SIZE))
		LapSpy_smial_model.lap("smial_model:100")
		drawn = area if drawn.size == Vector2.ZERO else drawn.merge(area)
	LapSpy_smial_model.lap("smial_model:101")
	var front: Array = TypedRead.dict(roof, "house").get("front", [])
	LapSpy_smial_model.lap("smial_model:102")
	if front.is_empty():
		LapSpy_smial_model.lap("smial_model:103")
		front = MapRoof.guessed_front(covered, present)
	LapSpy_smial_model.lap("smial_model:104")
	var normal: Vector3 = MapRoof.front_normal(int(front[1]))
	LapSpy_smial_model.lap("smial_model:105")
	var sideways: bool = absf(normal.x) > 0.5
	LapSpy_smial_model.lap("smial_model:106")
	var scale: float = named_fit(drawn.size.y if sideways else drawn.size.x, drawn.size.x if sideways else drawn.size.y, bounds.size)
	LapSpy_smial_model.lap("smial_model:107")
	var seat: Transform3D = MapRoof.model_seat(normal, Vector3(drawn.get_center().x, 0.0, drawn.get_center().y), bounds.position, bounds.end, scale)
	LapSpy_smial_model.lap("smial_model:108")
	var plate: Rect2 = FLOOR_PLATES[named]
	LapSpy_smial_model.lap("smial_model:109")
	var placed: AABB = seat * AABB(Vector3(plate.position.x, 0.0, plate.position.y), Vector3(plate.size.x, 0.0, plate.size.y))
	LapSpy_smial_model.lap("smial_model:110")
	var own: Vector2 = catalogue.layout.rect_of(id).get_center()
	LapSpy_smial_model.lap("smial_model:111")
	var shift: Vector2 = Vector2(anchor.x - own.x, own.y - anchor.y) * Grid.SIZE
	LapSpy_smial_model.lap("smial_model:112")
	return Rect2(Vector2(placed.position.x, placed.position.z) + shift, Vector2(placed.size.x, placed.size.z))

static func floor_sink(named: String, scale: float) -> float:
	LapSpy_smial_model.lap("smial_model:115")
	return maxf(OWN_FLOORS.get(named, 0.0) * scale - SurfaceRank.offset(SurfaceRank.Layer.COVER), 0.0)

## A house model's material drawn in the world's palette (Palette.shade() at HOUSE_SATURATION); one that is no StandardMaterial3D as
## it is.
static func house_material(material: Material) -> Material:
	LapSpy_smial_model.lap("smial_model:120")
	if material is StandardMaterial3D:
		LapSpy_smial_model.lap("smial_model:121")
		return Palette.shade(material as StandardMaterial3D, HOUSE_TINT, HOUSE_SATURATION)
	LapSpy_smial_model.lap("smial_model:122")
	return material

## The parts of an imported house model (parts(), MapRoof.file_parts()) with their materials in the palette (house_material()).
static func muted(found: Array[Array]) -> Array[Array]:
	LapSpy_smial_model.lap("smial_model:126")
	for part: Array in found:
		LapSpy_smial_model.lap("smial_model:127")
		part[2] = house_material(part[2] as Material)
	LapSpy_smial_model.lap("smial_model:128")
	return found

## The measured models, by name: {"path", "what", "low", "high", "door": {"x", "middle", "width", "height", "front"}}.
## Empty where the file is missing.
static func models() -> Dictionary:
	LapSpy_smial_model.lap("smial_model:133")
	if not ResourceLoader.has_cached(DATA_PATH) and not ResourceLoader.exists(DATA_PATH):
		LapSpy_smial_model.lap("smial_model:134")
		return {}
	LapSpy_smial_model.lap("smial_model:135")
	var data: JSON = load(DATA_PATH) as JSON
	LapSpy_smial_model.lap("smial_model:136")
	if data == null or not data.data is Dictionary:
		LapSpy_smial_model.lap("smial_model:137")
		return {}
	LapSpy_smial_model.lap("smial_model:138")
	return (data.data as Dictionary).get("models", {})

## The models whose files are installed, by name, sorted: the order choose() counts round.
static func names() -> Array[String]:
	LapSpy_smial_model.lap("smial_model:142")
	var found: Array[String] = []
	LapSpy_smial_model.lap("smial_model:143")
	var all: Dictionary = models()
	LapSpy_smial_model.lap("smial_model:144")
	for name: String in all:
		LapSpy_smial_model.lap("smial_model:145")
		if not (all[name] as Dictionary).has("retired") and ResourceLoader.exists(str((all[name] as Dictionary).get("path", ""))):
			LapSpy_smial_model.lap("smial_model:146")
			found.append(name)
	LapSpy_smial_model.lap("smial_model:147")
	found.sort()
	LapSpy_smial_model.lap("smial_model:148")
	return found

static func named_area(named: String, catalogue: MapCatalogue, rooms: Array, cells: Array, cell: Vector3i, anchor: Vector3i, whole: Rect2) -> Rect2:
	LapSpy_smial_model.lap("smial_model:151")
	if named.is_empty() or catalogue == null or catalogue.layout == null:
		LapSpy_smial_model.lap("smial_model:152")
		return whole
	LapSpy_smial_model.lap("smial_model:153")
	var layout: MapLayout = catalogue.layout
	LapSpy_smial_model.lap("smial_model:154")
	var area := Rect2()
	LapSpy_smial_model.lap("smial_model:155")
	for i: int in range(mini(cells.size(), rooms.size())):
		LapSpy_smial_model.lap("smial_model:156")
		if cells[i] != cell or not catalogue.room_table.has(rooms[i]):
			LapSpy_smial_model.lap("smial_model:157")
			continue
		LapSpy_smial_model.lap("smial_model:158")
		if not cell in RectIndex.authored_cells_under(layout, rooms[i]):
			LapSpy_smial_model.lap("smial_model:159")
			return whole
		LapSpy_smial_model.lap("smial_model:160")
		var rect: Rect2 = RectIndex.authored_rect(layout, rooms[i])
		LapSpy_smial_model.lap("smial_model:161")
		var seen := Rect2((rect.position.x - anchor.x) * Grid.SIZE, -(rect.end.y - anchor.y) * Grid.SIZE, rect.size.x * Grid.SIZE, rect.size.y * Grid.SIZE)
		LapSpy_smial_model.lap("smial_model:162")
		area = seen if area.size == Vector2.ZERO else area.merge(seen)
	LapSpy_smial_model.lap("smial_model:163")
	return area if area.size.x > 0.0 and area.size.y > 0.0 else whole

## The model whose file `path` is, or "": how a hand's `model` names one.
static func name_of(path: String) -> String:
	LapSpy_smial_model.lap("smial_model:167")
	if path.is_empty():
		LapSpy_smial_model.lap("smial_model:168")
		return ""
	LapSpy_smial_model.lap("smial_model:169")
	var all: Dictionary = models()
	LapSpy_smial_model.lap("smial_model:170")
	for name: String in all:
		# (`pool_only`: a house type of its own, stood by BuildingFront with its working door where a hand names its file)
		LapSpy_smial_model.lap("smial_model:172")
		if str((all[name] as Dictionary).get("path", "")) == path and not (all[name] as Dictionary).has("pool_only"):
			LapSpy_smial_model.lap("smial_model:173")
			return name
	LapSpy_smial_model.lap("smial_model:174")
	return ""

## The model that stands for a hobbit's house on `ground` (fit()), by a hash of `seed`, the place: the one the hash
## falls on, or the next that fits counting on round them. With `hill_too` the hill is one of the choices, the last,
## and where the hash falls on it the hill stands. {} for the hill: where none fits, or none is installed.
static func choose(seed: String, ground: Rect2, hill_too: bool = false) -> Dictionary:
	LapSpy_smial_model.lap("smial_model:180")
	var pool: Array[String] = names()
	LapSpy_smial_model.lap("smial_model:181")
	if pool.is_empty():
		LapSpy_smial_model.lap("smial_model:182")
		return {}
	LapSpy_smial_model.lap("smial_model:183")
	var count: int = pool.size() + (1 if hill_too else 0)
	LapSpy_smial_model.lap("smial_model:184")
	var start: int = absi(seed.hash()) % count
	LapSpy_smial_model.lap("smial_model:185")
	for i: int in range(count):
		LapSpy_smial_model.lap("smial_model:186")
		var at: int = (start + i) % count
		LapSpy_smial_model.lap("smial_model:187")
		if at >= pool.size():
			LapSpy_smial_model.lap("smial_model:188")
			return {}
		LapSpy_smial_model.lap("smial_model:189")
		var placed: Dictionary = fit(pool[at], ground)
		LapSpy_smial_model.lap("smial_model:190")
		if not placed.is_empty():
			LapSpy_smial_model.lap("smial_model:191")
			return placed
	LapSpy_smial_model.lap("smial_model:192")
	return {}

## The small model that stands for a hobbit's home outside the Shire on `ground`, its square (Settlements.is_home()): the
## one of COSY a hash of `seed`, the place, falls on, so a home keeps its model, or the one `hand` names (any of the
## four); drawn small (fit() with `cosy`) in the middle of the ground, its round door towards -Z. {} where none of them
## is installed.
static func cosy(seed: String, ground: Rect2, hand: String = "") -> Dictionary:
	LapSpy_smial_model.lap("smial_model:199")
	if not hand.is_empty():
		LapSpy_smial_model.lap("smial_model:200")
		return fit(hand, ground, true, true)
	LapSpy_smial_model.lap("smial_model:201")
	var installed: Array[String] = names()
	LapSpy_smial_model.lap("smial_model:202")
	var pool: Array[String] = []
	LapSpy_smial_model.lap("smial_model:203")
	for name: String in COSY:
		LapSpy_smial_model.lap("smial_model:204")
		if name in installed:
			LapSpy_smial_model.lap("smial_model:205")
			pool.append(name)
	LapSpy_smial_model.lap("smial_model:206")
	if pool.is_empty():
		LapSpy_smial_model.lap("smial_model:207")
		return {}
	LapSpy_smial_model.lap("smial_model:208")
	return fit(pool[absi(seed.hash()) % pool.size()], ground, true, true)

## How the model `name` stands on `ground`, the ground a hobbit's house stands on as its model (PortalIcon
## .smial_ground()): in that frame, from its front at ground.position.y, where the hill's round door is, back to the
## feet of its banks, across to their feet either side. The model is turned so that its front faces -Z, its front on
## the front of the ground, its door in the middle of it, and scaled alike every way to the largest that keeps it on
## the ground and its door no taller than FolkSize.door_most(HOBBIT). {"name", "path", "scale", "transform" (the file's frame
## to the ground's), "door" (its door's middle), "out" (the way it faces), "door_height", "size"}; {} where it does not
## fit: its door smaller than FolkSize.door_least(HOBBIT), or it fills less than FILL_LEAST of the ground across or deep. `hand` for a
## hand's choice, which stands whatever it fills. `small` for a cosy home (cosy()): its door no taller than COSY_DOOR,
## the whole no more than COSY_ACROSS across, and standing in the middle of the ground, not at its front.
static func fit(name: String, ground: Rect2, hand: bool = false, small: bool = false) -> Dictionary:
	LapSpy_smial_model.lap("smial_model:220")
	var entry: Dictionary = models().get(name, {})
	LapSpy_smial_model.lap("smial_model:221")
	if entry.is_empty():
		LapSpy_smial_model.lap("smial_model:222")
		return {}
	LapSpy_smial_model.lap("smial_model:223")
	var low: Vector3 = as_vector(entry.get("low", []))
	LapSpy_smial_model.lap("smial_model:224")
	var high: Vector3 = as_vector(entry.get("high", []))
	LapSpy_smial_model.lap("smial_model:225")
	var door: Dictionary = entry.get("door", {})
	LapSpy_smial_model.lap("smial_model:226")
	var door_x: float = float(door.get("x", 0.0))
	LapSpy_smial_model.lap("smial_model:227")
	var door_height: float = float(door.get("height", 0.0))
	LapSpy_smial_model.lap("smial_model:228")
	var half: float = maxf(high.x - door_x, door_x - low.x)
	LapSpy_smial_model.lap("smial_model:229")
	var deep: float = high.z - low.z
	LapSpy_smial_model.lap("smial_model:230")
	if door_height <= 0.0 or half <= 0.0 or deep <= 0.0 or ground.size.x <= 0.0 or ground.size.y <= 0.0:
		LapSpy_smial_model.lap("smial_model:231")
		return {}
	LapSpy_smial_model.lap("smial_model:232")
	var scale: float = house_scale(minf(ground.size.x * 0.5 / half, ground.size.y / deep), high.y - low.y, door_height)
	LapSpy_smial_model.lap("smial_model:233")
	if small:
		LapSpy_smial_model.lap("smial_model:234")
		scale = minf(scale, minf(COSY_DOOR / door_height, COSY_ACROSS / maxf(high.x - low.x, deep)))
	LapSpy_smial_model.lap("smial_model:235")
	var size := Vector3(high.x - low.x, high.y - low.y, deep) * scale
	# a model's own least share (`fill_least`, the user of new_hobbit_hole, 2026-12-04: "Keep, seat it lower") sits into its hill
	LapSpy_smial_model.lap("smial_model:237")
	var fill: float = float(entry.get("fill_least", FILL_LEAST))
	LapSpy_smial_model.lap("smial_model:238")
	if not hand and (scale * door_height < FolkSize.door_least(HOBBIT) or size.x < fill * ground.size.x
			or size.z < fill * ground.size.y):
		LapSpy_smial_model.lap("smial_model:240")
		return {}
	# Turned half round, the file's +Z front to -Z and its +X to -X.
	LapSpy_smial_model.lap("smial_model:242")
	var middle: float = ground.get_center().x
	LapSpy_smial_model.lap("smial_model:243")
	var front: float = ground.position.y + ((ground.size.y - size.z) * 0.5 if small else 0.0)
	LapSpy_smial_model.lap("smial_model:244")
	var place := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * scale),
		Vector3(middle + door_x * scale, -low.y * scale, front + high.z * scale))
	LapSpy_smial_model.lap("smial_model:246")
	var door_at := Vector3(middle, (float(door.get("middle", 0.0)) - low.y) * scale,
		front + (high.z - float(door.get("front", high.z))) * scale)
	LapSpy_smial_model.lap("smial_model:248")
	return {"name": name, "path": str(entry.get("path", "")), "scale": scale, "transform": place, "door": door_at,
		"out": Vector3.FORWARD, "door_height": door_height * scale, "size": size}

static func as_vector(values: Variant) -> Vector3:
	LapSpy_smial_model.lap("smial_model:252")
	var list: Array = values if values is Array else []
	LapSpy_smial_model.lap("smial_model:253")
	return Vector3(float(list[0]), float(list[1]), float(list[2])) if list.size() >= 3 else Vector3.ZERO

## The meshes of the model `name`, each [mesh, its transform in the file, its material]; [] where its file is missing.
static func parts(name: String) -> Array[Array]:
	LapSpy_smial_model.lap("smial_model:257")
	var path: String = str((models().get(name, {}) as Dictionary).get("path", ""))
	LapSpy_smial_model.lap("smial_model:258")
	var found: Array[Array] = []
	LapSpy_smial_model.lap("smial_model:259")
	var scene: PackedScene = KitLoad.scene(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	LapSpy_smial_model.lap("smial_model:260")
	if scene == null:
		LapSpy_smial_model.lap("smial_model:261")
		return found
	LapSpy_smial_model.lap("smial_model:262")
	var root: Node = scene.instantiate()
	LapSpy_smial_model.lap("smial_model:263")
	PortalIcon.model_meshes(root, Transform3D.IDENTITY, found)
	LapSpy_smial_model.lap("smial_model:264")
	root.free()
	LapSpy_smial_model.lap("smial_model:265")
	return muted(found)

## One of these models (in the palette, muted(), as over a hobbit's rooms) as part of a prop's
## kind, `smial` naming it: a house beside a room in the Shire (data/props/rules.json `house` shire looks). Stood `height`
## tall on the floor, centred on its place across and along, its round door (+Z in its file) to the room. null where the
## model is not installed: the built shape stands instead.
static func prop_piece(piece: Dictionary) -> Node3D:
	LapSpy_smial_model.lap("smial_model:272")
	var name: String = str(piece["smial"])
	LapSpy_smial_model.lap("smial_model:273")
	var entry: Dictionary = models().get(name, {})
	LapSpy_smial_model.lap("smial_model:274")
	var found: Array[Array] = []
	LapSpy_smial_model.lap("smial_model:275")
	if not entry.is_empty():
		LapSpy_smial_model.lap("smial_model:276")
		found = parts(name)
	LapSpy_smial_model.lap("smial_model:277")
	if found.is_empty():
		LapSpy_smial_model.lap("smial_model:278")
		return null
	LapSpy_smial_model.lap("smial_model:279")
	var low: Vector3 = as_vector(entry.get("low", []))
	LapSpy_smial_model.lap("smial_model:280")
	var high: Vector3 = as_vector(entry.get("high", []))
	LapSpy_smial_model.lap("smial_model:281")
	var middle: Vector3 = (low + high) * 0.5
	LapSpy_smial_model.lap("smial_model:282")
	var centred := Transform3D(Basis.IDENTITY, Vector3(-middle.x, -low.y, -middle.z))
	LapSpy_smial_model.lap("smial_model:283")
	var holder := Node3D.new()
	LapSpy_smial_model.lap("smial_model:284")
	for each: Array in found:
		LapSpy_smial_model.lap("smial_model:285")
		var part := MeshInstance3D.new()
		LapSpy_smial_model.lap("smial_model:286")
		part.mesh = each[0]
		LapSpy_smial_model.lap("smial_model:287")
		part.transform = centred * (each[1] as Transform3D)
		LapSpy_smial_model.lap("smial_model:288")
		part.material_override = each[2]
		LapSpy_smial_model.lap("smial_model:289")
		holder.add_child(part)
	LapSpy_smial_model.lap("smial_model:290")
	holder.scale = Vector3.ONE * float(piece.get("height", 2.4)) / maxf(high.y - low.y, 0.01)
	LapSpy_smial_model.lap("smial_model:291")
	return holder
