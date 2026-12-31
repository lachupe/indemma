class_name CaveSecretFaces
extends RefCounted
const LapSpy_cave_secret_faces = preload("res://tools/lap_spy.gd")
## Which face of a cave shell's hidden way the character knows (DiscoveryPolicy), for the rooms that hang its door and the shell that draws it
## (CaveSecretDraw). Room code asks here; nothing here draws.

const MOST_OPEN: int = 16
const WALKED_PIECES: Array[String] = ["steps", "path"]

class OpenFloors:
	extends RefCounted

	var file: WeakRef
	var map: WeakRef
	var frame: String = ""
	var ways: Array[String] = []
	var rects: Array[Rect2] = []
	var blocks: Array[Array] = []
	var shown: Array[Array] = []
	var mask: int = 0
	var revision: int = -1
	var discovering: bool = false

## Which face of the side a door stands on while only one is known: 1 the room across (+Z of the side's frame), -1 `id`'s own, 0 both.
static func face_of(map: MapCatalogue, id: String, side: int) -> int:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:25")
	var back: String = back_of(map, id, side)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:26")
	if back.is_empty():
		LapSpy_cave_secret_faces.lap("cave_secret_faces:27")
		return 0
	LapSpy_cave_secret_faces.lap("cave_secret_faces:28")
	var own: bool = DiscoveryPolicy.of(map).way_unknown(map, id, Grid.SIDES[side])
	LapSpy_cave_secret_faces.lap("cave_secret_faces:29")
	var across: bool = DiscoveryPolicy.of(map).way_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))
	LapSpy_cave_secret_faces.lap("cave_secret_faces:30")
	return 0 if own == across else (1 if own else -1)

## "room:direction" of the same hidden way's other end in the shell, "" for none.
static func back_of(map: MapCatalogue, id: String, side: int) -> String:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:34")
	var file: TileStore = TileStore.of(map)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:35")
	if not file.frame_of.has(id):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:36")
		return ""
	LapSpy_cave_secret_faces.lap("cave_secret_faces:37")
	var row: Dictionary = ((file.frames[file.frame_of[id]] as Dictionary).get("secrets", {}) as Dictionary).get("%s:%s" % [id, Grid.SIDES[side]], {})
	LapSpy_cave_secret_faces.lap("cave_secret_faces:38")
	return "%s:%s" % [row["other"], row["back"]] if not str(row.get("back", "")).is_empty() else ""

## Whether the character may know this end ("room:direction"): always with Discovery off.
static func known(map: MapCatalogue, key: String) -> bool:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:42")
	return not DiscoveryPolicy.of(map).way_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))

static func openings(store: TileStore, catalogue: MapCatalogue, id: String, storey: int) -> Callable:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:45")
	var held := OpenFloors.new()
	LapSpy_cave_secret_faces.lap("cave_secret_faces:46")
	held.file = weakref(store)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:47")
	held.map = weakref(catalogue)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:48")
	held.frame = store.frame_of[id]
	LapSpy_cave_secret_faces.lap("cave_secret_faces:49")
	var rows: Dictionary = (store.frames[held.frame] as Dictionary).get("secrets", {})
	LapSpy_cave_secret_faces.lap("cave_secret_faces:50")
	for way: String in floor_ways(store, id, storey):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:51")
		if not walked(catalogue, way):
			LapSpy_cave_secret_faces.lap("cave_secret_faces:52")
			continue
		LapSpy_cave_secret_faces.lap("cave_secret_faces:53")
		held.ways.append(way)
		LapSpy_cave_secret_faces.lap("cave_secret_faces:54")
		held.rects.append(floor_rect(store, id, way))
		LapSpy_cave_secret_faces.lap("cave_secret_faces:55")
		held.blocks.append((rows[way] as Dictionary)["block"])
	LapSpy_cave_secret_faces.lap("cave_secret_faces:56")
	return Callable() if held.ways.is_empty() else shown_floors.bind(held)

static func floor_ways(store: TileStore, id: String, storey: int) -> Array[String]:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:59")
	var ways: Array[String] = []
	LapSpy_cave_secret_faces.lap("cave_secret_faces:60")
	var rows: Dictionary = (store.frames[store.frame_of[id]] as Dictionary).get("secrets", {})
	LapSpy_cave_secret_faces.lap("cave_secret_faces:61")
	for way: String in rows:
		LapSpy_cave_secret_faces.lap("cave_secret_faces:62")
		var row: Dictionary = rows[way]
		LapSpy_cave_secret_faces.lap("cave_secret_faces:63")
		if not row.has("ways") and int(row["storey"]) == storey and upper_of(way, row) == id:
			LapSpy_cave_secret_faces.lap("cave_secret_faces:64")
			ways.append(way)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:65")
	return ways

static func floor_rect(store: TileStore, id: String, way: String) -> Rect2:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:68")
	var rows: Dictionary = (store.frames[store.frame_of[id]] as Dictionary)["secrets"]
	LapSpy_cave_secret_faces.lap("cave_secret_faces:69")
	var rect: Array = (rows[way] as Dictionary)["rect"]
	LapSpy_cave_secret_faces.lap("cave_secret_faces:70")
	return Rect2(float(rect[0]), float(rect[1]), float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))

static func upper_of(way: String, row: Dictionary) -> String:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:73")
	if way.ends_with(":down"):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:74")
		return way.get_slice(":", 0)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:75")
	return str(row.get("other", "")) if way.ends_with(":up") else ""

static func walked(catalogue: MapCatalogue, way: String) -> bool:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:78")
	var anchor: Dictionary = WayRecords.of(catalogue).anchor_of(way.get_slice(":", 0), way.get_slice(":", 1))
	LapSpy_cave_secret_faces.lap("cave_secret_faces:79")
	return TypedRead.text(TypedRead.dict(anchor, "ground_way"), "piece") in WALKED_PIECES

static func shown_floors(held: OpenFloors) -> Array[Array]:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:82")
	var store: TileStore = held.file.get_ref()
	LapSpy_cave_secret_faces.lap("cave_secret_faces:83")
	var catalogue: MapCatalogue = held.map.get_ref()
	LapSpy_cave_secret_faces.lap("cave_secret_faces:84")
	if store == null or catalogue == null:
		LapSpy_cave_secret_faces.lap("cave_secret_faces:85")
		return CaveRoomField.NO_FLOORS
	LapSpy_cave_secret_faces.lap("cave_secret_faces:86")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_cave_secret_faces.lap("cave_secret_faces:87")
	if policy.map_revision == held.revision and policy.enabled == held.discovering:
		LapSpy_cave_secret_faces.lap("cave_secret_faces:88")
		return held.shown
	LapSpy_cave_secret_faces.lap("cave_secret_faces:89")
	held.revision = policy.map_revision
	LapSpy_cave_secret_faces.lap("cave_secret_faces:90")
	held.discovering = policy.enabled
	LapSpy_cave_secret_faces.lap("cave_secret_faces:91")
	var mask: int = 0
	LapSpy_cave_secret_faces.lap("cave_secret_faces:92")
	for i: int in range(held.ways.size()):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:93")
		if known(catalogue, held.ways[i]):
			LapSpy_cave_secret_faces.lap("cave_secret_faces:94")
			mask |= 1 << i
	LapSpy_cave_secret_faces.lap("cave_secret_faces:95")
	if mask == held.mask:
		LapSpy_cave_secret_faces.lap("cave_secret_faces:96")
		return held.shown
	LapSpy_cave_secret_faces.lap("cave_secret_faces:97")
	held.mask = mask
	LapSpy_cave_secret_faces.lap("cave_secret_faces:98")
	var shown: Array[Array] = []
	LapSpy_cave_secret_faces.lap("cave_secret_faces:99")
	for i: int in range(held.ways.size()):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:100")
		if mask & (1 << i):
			LapSpy_cave_secret_faces.lap("cave_secret_faces:101")
			shown.append([held.rects[i], store.kept_faces("open|%s|%s" % [held.frame, held.ways[i]], MOST_OPEN, floor_faces.bind(store, held.blocks[i]))])
	LapSpy_cave_secret_faces.lap("cave_secret_faces:102")
	held.shown = shown
	LapSpy_cave_secret_faces.lap("cave_secret_faces:103")
	return shown

static func floor_faces(store: TileStore, block: Array) -> TriangleMesh:
	LapSpy_cave_secret_faces.lap("cave_secret_faces:106")
	var batches: Array[Array] = []
	LapSpy_cave_secret_faces.lap("cave_secret_faces:107")
	for batch: Array in CaveShellMeshes.batches_of(store, block):
		LapSpy_cave_secret_faces.lap("cave_secret_faces:108")
		if int(batch[0]) == CaveShellMeshes.FLOOR:
			LapSpy_cave_secret_faces.lap("cave_secret_faces:109")
			batches.append(batch[1])
	LapSpy_cave_secret_faces.lap("cave_secret_faces:110")
	return GpuReadback.triangles_of(batches)
