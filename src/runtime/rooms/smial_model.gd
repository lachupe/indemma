class_name SmialModel
extends RefCounted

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
## How tall a cosy home's round door stands at the most, and how far across or deep the whole of it is at the most: about half
## a room's cell (Grid.SIZE, 16), where a town's house fills its cell and stands 4.15 to its eaves.
const COSY_DOOR: float = 1.7
const COSY_ACROSS: float = 8.5

## One rule for every imported house model (review 2026-10-18 E8, 2178 A Path Leading North: hobbit_mossy_house over 114942 Lomek's
## Warm And Cozy Smial stood 13.7 tall and hobbit_stone_cottage over 2176 A Small Farmhouse 9.6, in their files' own saturated orange
## and green, beside the kit's half-timbered houses at 4.15 to their eaves): the tallest one stands is a kit house of one storey, its
## eaves and its roof's rise over its rooms' floor (MapRoof.BASE + RISE), its door no taller than FolkSize.door_most(HOBBIT) (house_scale()); over
## rooms drawn in place only a model that still covers HOUSE_COVER of them at that size stands (MapRoof.build_turf_model()), else
## the hill; and its colours drawn through the palette as the kit's are, pulled toward their own brightness (Palette.shade() at
## HOUSE_SATURATION, house_material()).
## No house model stands taller than one storey and its roof: FolkSize.one_storey() of the default folk (MapRoof.BASE + RISE; the
## hobbit row's after the user's look).
const HOUSE_COVER: float = 0.9
const HOUSE_SATURATION: float = 0.4
const HOUSE_TINT := Color(0.93, 0.91, 0.86)

## The scale a house model of `height` (and a round door `door_height` tall, 0 for none known) stands at, at most `wanted`: no taller
## than FolkSize.one_storey(""), its door no taller than FolkSize.door_most(HOBBIT).
static func house_scale(wanted: float, height: float, door_height: float = 0.0) -> float:
	var scale: float = wanted
	if height > 0.0:
		scale = minf(scale, FolkSize.one_storey("") / height)
	if door_height > 0.0:
		scale = minf(scale, FolkSize.door_most(HOBBIT) / door_height)
	return scale

static func named_fit(across: float, deep: float, size: Vector3) -> float:
	return house_scale(minf(across / size.x, deep / size.z), size.y)

const OWN_FLOORS: Dictionary[String, float] = {
	"res://assets/props/meshy-houses/House_Ruined.glb": 0.469,
	"res://assets/props/meshy-moria-gate/Durins_Tower.glb": 0.153,
}

const FLOOR_PLATES: Dictionary[String, Rect2] = {
	"res://assets/props/meshy-houses/House_Ruined.glb": Rect2(-4.16, -3.76, 7.65, 6.24),
	"res://assets/props/meshy-moria-gate/Durins_Tower.glb": Rect2(-0.48, -0.5, 1.06, 1.0),
}

static var _file_bounds: Dictionary[String, AABB] = {}

static func own_floor_area(catalogue: MapCatalogue, id: String) -> Rect2:
	if catalogue.layout == null:
		return Rect2()
	var cluster: Dictionary = BuildingIndex.cluster_of(catalogue, id)
	var roof: Dictionary = TypedRead.dict(cluster, "roof")
	var named: String = MapRoof.named_model_of(cluster)
	if not FLOOR_PLATES.has(named) or not TypedRead.flag(roof, "keeps_inside") or not TypedRead.flag(roof, "model_over"):
		return Rect2()
	if not _file_bounds.has(named):
		_file_bounds[named] = MapRoof.bounds_of(MapRoof.file_parts(named))
	var bounds: AABB = _file_bounds[named]
	if not bounds.has_volume():
		return Rect2()
	var rooms: Array = cluster["rooms"]
	var cells: Array = cluster["cells"]
	var anchor: Vector3i = cells[maxi(rooms.find(str(cluster["anchor"])), 0)]
	var covered: Array[Vector3i] = []
	var present: Dictionary[Vector3i, bool] = {}
	var drawn := Rect2()
	for cell: Vector3i in cells:
		covered.append(cell)
		present[cell] = true
		var middle := Vector2(cell.x - anchor.x, anchor.y - cell.y) * Grid.SIZE
		var area: Rect2 = named_area(named, catalogue, rooms, cells, cell, anchor, Rect2(middle - Vector2.ONE * Grid.SIZE * 0.5, Vector2.ONE * Grid.SIZE))
		drawn = area if drawn.size == Vector2.ZERO else drawn.merge(area)
	var front: Array = TypedRead.dict(roof, "house").get("front", [])
	if front.is_empty():
		front = MapRoof.guessed_front(covered, present)
	var normal: Vector3 = MapRoof.front_normal(int(front[1]))
	var sideways: bool = absf(normal.x) > 0.5
	var scale: float = named_fit(drawn.size.y if sideways else drawn.size.x, drawn.size.x if sideways else drawn.size.y, bounds.size)
	var seat: Transform3D = MapRoof.model_seat(normal, Vector3(drawn.get_center().x, 0.0, drawn.get_center().y), bounds.position, bounds.end, scale)
	var plate: Rect2 = FLOOR_PLATES[named]
	var placed: AABB = seat * AABB(Vector3(plate.position.x, 0.0, plate.position.y), Vector3(plate.size.x, 0.0, plate.size.y))
	var own: Vector2 = catalogue.layout.rect_of(id).get_center()
	var shift: Vector2 = Vector2(anchor.x - own.x, own.y - anchor.y) * Grid.SIZE
	return Rect2(Vector2(placed.position.x, placed.position.z) + shift, Vector2(placed.size.x, placed.size.z))

static func floor_sink(named: String, scale: float) -> float:
	return maxf(OWN_FLOORS.get(named, 0.0) * scale - SurfaceRank.offset(SurfaceRank.Layer.COVER), 0.0)

## A house model's material drawn in the world's palette (Palette.shade() at HOUSE_SATURATION); one that is no StandardMaterial3D as
## it is.
static func house_material(material: Material) -> Material:
	if material is StandardMaterial3D:
		return Palette.shade(material as StandardMaterial3D, HOUSE_TINT, HOUSE_SATURATION)
	return material

## The parts of an imported house model (parts(), MapRoof.file_parts()) with their materials in the palette (house_material()).
static func muted(found: Array[Array]) -> Array[Array]:
	for part: Array in found:
		part[2] = house_material(part[2] as Material)
	return found

## The measured models, by name: {"path", "what", "low", "high", "door": {"x", "middle", "width", "height", "front"}}.
## Empty where the file is missing.
static func models() -> Dictionary:
	if not ResourceLoader.has_cached(DATA_PATH) and not ResourceLoader.exists(DATA_PATH):
		return {}
	var data: JSON = load(DATA_PATH) as JSON
	if data == null or not data.data is Dictionary:
		return {}
	return (data.data as Dictionary).get("models", {})

## The models whose files are installed, by name, sorted: the order choose() counts round.
static func names() -> Array[String]:
	var found: Array[String] = []
	var all: Dictionary = models()
	for name: String in all:
		if not (all[name] as Dictionary).has("retired") and ResourceLoader.exists(str((all[name] as Dictionary).get("path", ""))):
			found.append(name)
	found.sort()
	return found

static func named_area(named: String, catalogue: MapCatalogue, rooms: Array, cells: Array, cell: Vector3i, anchor: Vector3i, whole: Rect2) -> Rect2:
	if named.is_empty() or catalogue == null or catalogue.layout == null:
		return whole
	var layout: MapLayout = catalogue.layout
	var area := Rect2()
	for i: int in range(mini(cells.size(), rooms.size())):
		if cells[i] != cell or not catalogue.room_table.has(rooms[i]):
			continue
		if not cell in RectIndex.authored_cells_under(layout, rooms[i]):
			return whole
		var rect: Rect2 = RectIndex.authored_rect(layout, rooms[i])
		var seen := Rect2((rect.position.x - anchor.x) * Grid.SIZE, -(rect.end.y - anchor.y) * Grid.SIZE, rect.size.x * Grid.SIZE, rect.size.y * Grid.SIZE)
		area = seen if area.size == Vector2.ZERO else area.merge(seen)
	return area if area.size.x > 0.0 and area.size.y > 0.0 else whole

## The model whose file `path` is, or "": how a hand's `model` names one.
static func name_of(path: String) -> String:
	if path.is_empty():
		return ""
	var all: Dictionary = models()
	for name: String in all:
		# (`pool_only`: a house type of its own, stood by BuildingFront with its working door where a hand names its file)
		if str((all[name] as Dictionary).get("path", "")) == path and not (all[name] as Dictionary).has("pool_only"):
			return name
	return ""

## The model that stands for a hobbit's house on `ground` (fit()), by a hash of `seed`, the place: the one the hash
## falls on, or the next that fits counting on round them. With `hill_too` the hill is one of the choices, the last,
## and where the hash falls on it the hill stands. {} for the hill: where none fits, or none is installed.
static func choose(seed: String, ground: Rect2, hill_too: bool = false) -> Dictionary:
	var pool: Array[String] = names()
	if pool.is_empty():
		return {}
	var count: int = pool.size() + (1 if hill_too else 0)
	var start: int = absi(seed.hash()) % count
	for i: int in range(count):
		var at: int = (start + i) % count
		if at >= pool.size():
			return {}
		var placed: Dictionary = fit(pool[at], ground)
		if not placed.is_empty():
			return placed
	return {}

## The small model that stands for a hobbit's home outside the Shire on `ground`, its square (Settlements.is_home()): the
## one of COSY a hash of `seed`, the place, falls on, so a home keeps its model, or the one `hand` names (any of the
## four); drawn small (fit() with `cosy`) in the middle of the ground, its round door towards -Z. {} where none of them
## is installed.
static func cosy(seed: String, ground: Rect2, hand: String = "") -> Dictionary:
	if not hand.is_empty():
		return fit(hand, ground, true, true)
	var installed: Array[String] = names()
	var pool: Array[String] = []
	for name: String in COSY:
		if name in installed:
			pool.append(name)
	if pool.is_empty():
		return {}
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
	var entry: Dictionary = models().get(name, {})
	if entry.is_empty():
		return {}
	var low: Vector3 = as_vector(entry.get("low", []))
	var high: Vector3 = as_vector(entry.get("high", []))
	var door: Dictionary = entry.get("door", {})
	var door_x: float = float(door.get("x", 0.0))
	var door_height: float = float(door.get("height", 0.0))
	var half: float = maxf(high.x - door_x, door_x - low.x)
	var deep: float = high.z - low.z
	if door_height <= 0.0 or half <= 0.0 or deep <= 0.0 or ground.size.x <= 0.0 or ground.size.y <= 0.0:
		return {}
	var scale: float = house_scale(minf(ground.size.x * 0.5 / half, ground.size.y / deep), high.y - low.y, door_height)
	if small:
		scale = minf(scale, minf(COSY_DOOR / door_height, COSY_ACROSS / maxf(high.x - low.x, deep)))
	var size := Vector3(high.x - low.x, high.y - low.y, deep) * scale
	# a model's own least share (`fill_least`, the user of new_hobbit_hole, 2026-12-04: "Keep, seat it lower") sits into its hill
	var fill: float = float(entry.get("fill_least", FILL_LEAST))
	if not hand and (scale * door_height < FolkSize.door_least(HOBBIT) or size.x < fill * ground.size.x
			or size.z < fill * ground.size.y):
		return {}
	# Turned half round, the file's +Z front to -Z and its +X to -X.
	var middle: float = ground.get_center().x
	var front: float = ground.position.y + ((ground.size.y - size.z) * 0.5 if small else 0.0)
	var place := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * scale),
		Vector3(middle + door_x * scale, -low.y * scale, front + high.z * scale))
	var door_at := Vector3(middle, (float(door.get("middle", 0.0)) - low.y) * scale,
		front + (high.z - float(door.get("front", high.z))) * scale)
	return {"name": name, "path": str(entry.get("path", "")), "scale": scale, "transform": place, "door": door_at,
		"out": Vector3.FORWARD, "door_height": door_height * scale, "size": size}

static func as_vector(values: Variant) -> Vector3:
	var list: Array = values if values is Array else []
	return Vector3(float(list[0]), float(list[1]), float(list[2])) if list.size() >= 3 else Vector3.ZERO

## The meshes of the model `name`, each [mesh, its transform in the file, its material]; [] where its file is missing.
static func parts(name: String) -> Array[Array]:
	var path: String = str((models().get(name, {}) as Dictionary).get("path", ""))
	var found: Array[Array] = []
	var scene: PackedScene = KitLoad.scene(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	if scene == null:
		return found
	var root: Node = scene.instantiate()
	PortalIcon.model_meshes(root, Transform3D.IDENTITY, found)
	root.free()
	return muted(found)

## One of these models (in the palette, muted(), as over a hobbit's rooms) as part of a prop's
## kind, `smial` naming it: a house beside a room in the Shire (data/props/rules.json `house` shire looks). Stood `height`
## tall on the floor, centred on its place across and along, its round door (+Z in its file) to the room. null where the
## model is not installed: the built shape stands instead.
static func prop_piece(piece: Dictionary) -> Node3D:
	var name: String = str(piece["smial"])
	var entry: Dictionary = models().get(name, {})
	var found: Array[Array] = parts(name) if not entry.is_empty() else []
	if found.is_empty():
		return null
	var low: Vector3 = as_vector(entry.get("low", []))
	var high: Vector3 = as_vector(entry.get("high", []))
	var middle: Vector3 = (low + high) * 0.5
	var centred := Transform3D(Basis.IDENTITY, Vector3(-middle.x, -low.y, -middle.z))
	var holder := Node3D.new()
	for each: Array in found:
		var part := MeshInstance3D.new()
		part.mesh = each[0]
		part.transform = centred * (each[1] as Transform3D)
		part.material_override = each[2]
		holder.add_child(part)
	holder.scale = Vector3.ONE * float(piece.get("height", 2.4)) / maxf(high.y - low.y, 0.01)
	return holder
