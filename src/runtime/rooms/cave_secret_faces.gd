class_name CaveSecretFaces
extends RefCounted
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
	var back: String = back_of(map, id, side)
	if back.is_empty():
		return 0
	var own: bool = DiscoveryPolicy.of(map).way_unknown(map, id, Grid.SIDES[side])
	var across: bool = DiscoveryPolicy.of(map).way_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))
	return 0 if own == across else (1 if own else -1)

## "room:direction" of the same hidden way's other end in the shell, "" for none.
static func back_of(map: MapCatalogue, id: String, side: int) -> String:
	var file: TileStore = TileStore.of(map)
	if not file.frame_of.has(id):
		return ""
	var row: Dictionary = ((file.frames[file.frame_of[id]] as Dictionary).get("secrets", {}) as Dictionary).get("%s:%s" % [id, Grid.SIDES[side]], {})
	return "%s:%s" % [row["other"], row["back"]] if not str(row.get("back", "")).is_empty() else ""

## Whether the character may know this end ("room:direction"): always with Discovery off.
static func known(map: MapCatalogue, key: String) -> bool:
	return not DiscoveryPolicy.of(map).way_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))

static func opened(map: MapCatalogue, store: TileStore, way: String) -> bool:
	if not known(map, way):
		return false
	var id: String = way.get_slice(":", 0)
	if not store.frame_of.has(id):
		return true
	var rows: Dictionary = (store.frames[store.frame_of[id]] as Dictionary).get("secrets", {})
	var lip: String = str((rows.get(way, {}) as Dictionary).get("lip", ""))
	return lip.is_empty() or DiscoveryPolicy.of(map).mapped(id) or known(map, lip)

static func closes(map: MapCatalogue, room: String, side: String) -> bool:
	var file: TileStore = TileStore.of(map)
	if not file.frame_of.has(room):
		return false
	return TypedRead.dict(TypedRead.dict(file.frames, file.frame_of[room]), "secrets").has("%s:%s" % [room, side])

static func openings(store: TileStore, catalogue: MapCatalogue, id: String, storey: int) -> Callable:
	var held := OpenFloors.new()
	held.file = weakref(store)
	held.map = weakref(catalogue)
	held.frame = store.frame_of[id]
	var rows: Dictionary = (store.frames[held.frame] as Dictionary).get("secrets", {})
	for way: String in floor_ways(store, id, storey):
		if not walked(catalogue, way):
			continue
		held.ways.append(way)
		held.rects.append(floor_rect(store, id, way))
		held.blocks.append((rows[way] as Dictionary)["block"])
	return Callable() if held.ways.is_empty() else shown_floors.bind(held)

static func floor_ways(store: TileStore, id: String, storey: int) -> Array[String]:
	var ways: Array[String] = []
	var rows: Dictionary = (store.frames[store.frame_of[id]] as Dictionary).get("secrets", {})
	for way: String in rows:
		var row: Dictionary = rows[way]
		if not row.has("ways") and int(row["storey"]) == storey and upper_of(way, row) == id:
			ways.append(way)
	return ways

static func floor_rect(store: TileStore, id: String, way: String) -> Rect2:
	var rows: Dictionary = (store.frames[store.frame_of[id]] as Dictionary)["secrets"]
	var rect: Array = (rows[way] as Dictionary)["rect"]
	return Rect2(float(rect[0]), float(rect[1]), float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))

static func upper_of(way: String, row: Dictionary) -> String:
	if way.ends_with(":down"):
		return way.get_slice(":", 0)
	return str(row.get("other", "")) if way.ends_with(":up") else ""

static func walked(catalogue: MapCatalogue, way: String) -> bool:
	var anchor: Dictionary = WayRecords.of(catalogue).anchor_of(way.get_slice(":", 0), way.get_slice(":", 1))
	return TypedRead.text(TypedRead.dict(anchor, "ground_way"), "piece") in WALKED_PIECES

static func shown_floors(held: OpenFloors) -> Array[Array]:
	var store: TileStore = held.file.get_ref()
	var catalogue: MapCatalogue = held.map.get_ref()
	if store == null or catalogue == null:
		return CaveRoomField.NO_FLOORS
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if policy.map_revision == held.revision and policy.enabled == held.discovering:
		return held.shown
	held.revision = policy.map_revision
	held.discovering = policy.enabled
	var mask: int = 0
	for i: int in range(held.ways.size()):
		if opened(catalogue, store, held.ways[i]):
			mask |= 1 << i
	if mask == held.mask:
		return held.shown
	held.mask = mask
	var shown: Array[Array] = []
	for i: int in range(held.ways.size()):
		if mask & (1 << i):
			shown.append([held.rects[i], store.kept_faces("open|%s|%s" % [held.frame, held.ways[i]], MOST_OPEN, floor_faces.bind(store, held.blocks[i]))])
	held.shown = shown
	return shown

static func floor_faces(store: TileStore, block: Array) -> TriangleMesh:
	var batches: Array[Array] = []
	for batch: Array in CaveShellMeshes.batches_of(store, block):
		if CaveShellMeshes.is_floor(int(batch[0])):
			batches.append(batch[1])
	return GpuReadback.triangles_of(batches)
