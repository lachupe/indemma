class_name CaveSecretFaces
extends RefCounted
## Which face of a cave shell's hidden way the character knows (DiscoveryPolicy), for the rooms that hang its door and the shell that draws it
## (CaveSecretDraw). Room code asks here; nothing here draws.

const MOST_OPEN: int = 16

## Which face of the side a door stands on while only one is known: 1 the room across (+Z of the side's frame), -1 `view`'s own, 0 both.
## `catalogue`: the map, where the view's build is over (a WayObject draws again after it).
static func face_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> int:
	var map: MapCatalogue = catalogue if catalogue != null else view.room_build.catalogue
	var back: String = back_of(view, side, map)
	if back.is_empty():
		return 0
	var own: bool = DiscoveryPolicy.of(map).way_unknown(map, view.id, Grid.SIDES[side])
	var across: bool = DiscoveryPolicy.of(map).way_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))
	return 0 if own == across else (1 if own else -1)

## "room:direction" of the same hidden way's other end in the shell, "" for none.
static func back_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> String:
	var file: TileStore = TileStore.of(catalogue if catalogue != null else view.room_build.catalogue)
	if not file.frame_of.has(view.id):
		return ""
	var row: Dictionary = ((file.frames[file.frame_of[view.id]] as Dictionary).get("secrets", {}) as Dictionary).get("%s:%s" % [view.id, Grid.SIDES[side]], {})
	return "%s:%s" % [row["other"], row["back"]] if not str(row.get("back", "")).is_empty() else ""

## Whether the character may know this end ("room:direction"): always with Discovery off.
static func known(map: MapCatalogue, key: String) -> bool:
	return not DiscoveryPolicy.of(map).way_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))

static func drawn(rows: Dictionary, known: Callable) -> Array[String]:
	var keys: Array = rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return ways_of(rows, a).size() > ways_of(rows, b).size())
	var out: Array[String] = []
	var held: Dictionary[String, bool] = {}
	for key: String in keys:
		var ways: Array = ways_of(rows, key)
		if ways.all(func(way: String) -> bool: return not held.has(way) and bool(known.call(way))):
			out.append(key)
			for way: String in ways:
				held[way] = true
	return out

static func ways_of(rows: Dictionary, key: String) -> Array:
	return (rows[key] as Dictionary).get("ways", [key])

static func openings(file_held: WeakRef, map_held: WeakRef, frame: String, storey: int, footprint: Rect2) -> Array[Array]:
	var out: Array[Array] = []
	var file: TileStore = file_held.get_ref()
	var map: MapCatalogue = map_held.get_ref()
	if file == null or map == null:
		return out
	var rows: Dictionary = (file.frames.get(frame, {}) as Dictionary).get("secrets", {})
	var near: Dictionary = {}
	for key: String in rows:
		var row: Dictionary = rows[key]
		if int(row["storey"]) == storey and rect_of(row).intersects(footprint) \
				and ways_of(rows, key).any(func(way: String) -> bool: return way.ends_with(":down")):
			near[key] = row
	if near.is_empty():
		return out
	for key: String in drawn(near, func(way: String) -> bool: return known(map, way)):
		out.append([rect_of(near[key]), file.kept_faces("open|%s|%s" % [frame, key], MOST_OPEN, floor_faces.bind(file, near[key]["block"]))])
	return out

static func rect_of(row: Dictionary) -> Rect2:
	var rect: Array = row["rect"]
	return Rect2(float(rect[0]), float(rect[1]), float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))

static func floor_faces(file: TileStore, block: Array) -> TriangleMesh:
	var held: Array[Array] = []
	for batch: Array in CaveShellMeshes.batches_of(file, block):
		if int(batch[0]) == CaveShellMeshes.FLOOR:
			held.append(batch[1])
	return GpuReadback.triangles_of(held)
