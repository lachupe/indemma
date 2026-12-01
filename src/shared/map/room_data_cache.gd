class_name RoomDataCache
extends RefCounted
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
## A memo of the map data a room's build reads most (the user, 2026-10-09/10: "build the cache", TODO P.9/P.16): the top
## accessors BuildClock found, each answer kept by its arguments. One per layout (MapLayout.data_cache), so a map laid
## out again (LayoutPipeline.relayout(), the geometry editor's relayout) or another map starts with an empty one. On with
## "fast rooms" (FastRooms, on by default since 2026-10-10); INDEMMA_ROOM_DATA_CACHE=0|1 or `--room-data-cache` decides
## on its own (wanted()).
##
## Served: TerrainFacts.relief_of(), MapPresentation.boundary() (by its `across` and `own_way` too), MapPresentation.is_indoor()
## (no layout given), MapElevation.by_cell(). A boundary is handed out as a copy, since callers change what they get
## (build_map_room() sets its "opening"): a shallow one, its values being a kind and flags (P.19, 2026-10-23: the deep
## copy cost 0.15 ms a side).
##
## MapOverlay.resolve() is deliberately not served (FIX.126): the overlay keeps its own memo
## (MapOverlay._resolved) that remembers the patches each answer was merged from and merges afresh
## when the overlay's data no longer says them -- an entry replaced by any route, an edit through the
## overlay or a hand writing `data` itself. A second memo here could only be right by re-reading what
## the first already knows, and a stamp that cannot see a direct write would answer stale (which the
## props_smoke checks "a room's own props replace the derived ones" caught on a45b52eb, 2026-10-10).
##
## Forgotten whole (clear()) when, at the next read, any of these moved since the memo was filled (stale()):
##   the layout's counts of changes (version, places.version, surface_version, elevation_version: an edit in place);
##   the overlay read (another one) or its forget_resolved() count (`forgotten`: any edit through set_room_entry(),
##   set_space_entry(), a reload);
##   Discovery: the mode switched, or its revision (a room entered or seen, a secret found, another profile's knowledge).
##   boundary() reads which rooms beside are drawn, so with the mode on any of them changes what it says; with it off
##   the revision stands still and the memo keeps.
## And when it holds MOST entries (about 1000 rooms at the ~16 a room measured: ten windows' worth, a few MB).
##
## Owner thread only (claim(), ARCH.27 S2): another thread's call goes through to the accessor itself. The thread that made
## the cache owns it; LayoutPipeline.commit() gives it to the main thread with the layout.

## How many answers it keeps before it forgets them all: ~16 a room built (bake_probe --cache-compare, 2026-10-09),
## so about 1000 rooms, ten times a window's 90; at ~200 bytes an answer as var_to_bytes(), a few MB at the most.
const MOST: int = 16384

var hits: int = 0
var misses: int = 0
## The time the misses took, in microseconds: what filling it cost.
var miss_usec: int = 0
## How many times stale() or the cap forgot everything.
var clears: int = 0
var _owner: int = Threads.id()
var _stamp: PackedInt64Array = []
var _relief: Dictionary[String, PackedFloat32Array] = {}
var _boundary: Dictionary[String, Dictionary] = {}
var _indoor: Dictionary[String, bool] = {}
var _by_cell: Dictionary[String, bool] = {}

## Whether a new layout should carry one: the environment or the command line says so, or "fast rooms" (FastRooms) does
## and neither says otherwise.
static func wanted() -> bool:
	return FastRooms.part_on("INDEMMA_ROOM_DATA_CACHE", "--room-data-cache")

func clear() -> void:
	_relief.clear()
	_boundary.clear()
	_indoor.clear()
	_by_cell.clear()

func entries() -> int:
	return _relief.size() + _boundary.size() + _indoor.size() + _by_cell.size()

## Its size as the bytes of its tables (var_to_bytes()): a stand-in for its memory.
func bytes() -> int:
	var total: int = 0
	for table: Dictionary in [_relief, _boundary, _indoor, _by_cell]:
		total += var_to_bytes(table).size()
	return total

## What the memo was filled under: the layout's counts of changes, the overlay and its forget count, Discovery's state.
## -1 for a part not given (by_cell() knows the layout alone), which no stamp is compared on.
static func stamp_of(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> PackedInt64Array:
	var seen: bool = catalogue != null and catalogue.discovery != null
	return PackedInt64Array([layout.version, layout.places.version, layout.surface_version, layout.elevation_version,
		overlay.get_instance_id() if overlay != null else -1, overlay.forgotten if overlay != null else -1,
		(1 if catalogue.discovery.enabled else 0) if seen else -1, catalogue.discovery.revision if seen else -1])

## Makes the calling thread the owner of the memo.
func claim() -> void:
	_owner = Threads.id()

## Whether this call may use the memo (the owner thread), having forgotten everything if what it was filled under moved.
func usable(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if Threads.id() != _owner:
		return false
	var now: PackedInt64Array = stamp_of(layout, catalogue, overlay)
	if _stamp.is_empty():
		_stamp = now
		return true
	var moved: bool = false
	for k: int in range(now.size()):
		if now[k] == -1:
			continue
		if _stamp[k] != now[k]:
			moved = moved or _stamp[k] != -1
			_stamp[k] = now[k]
	if moved:
		clear()
		clears += 1
	return true

func _keep(at: int) -> void:
	misses += 1
	miss_usec += Time.get_ticks_usec() - at
	if entries() > MOST:
		clear()
		clears += 1

func relief_of(catalogue: MapCatalogue, id: String, hills: bool) -> PackedFloat32Array:
	if not usable(catalogue.layout, catalogue, null):
		return TerrainFacts._relief_of_body(catalogue, id, hills)
	var key: String = id + ("|h" if hills else "|f")
	if _relief.has(key):
		hits += 1
		return _relief[key]
	var at: int = Time.get_ticks_usec()
	var found: PackedFloat32Array = TerrainFacts._relief_of_body(catalogue, id, hills)
	_relief[key] = found
	_keep(at)
	return found

## `across` and `own_way` as MapPresentation.boundary() takes them (null: the rooms beside), part of the key. Handed out as a
## shallow copy: an answer's values are a kind and flags, and its callers set keys of it, never change a value in place.
func boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true) -> Dictionary:
	if not usable(catalogue.layout, catalogue, overlay):
		return MapPresentation._boundary_body(catalogue, overlay, id, side, across, own_way)
	var key: String = "%s|%d" % [id, side]
	if across != null or not own_way:
		key += "|%d|%s" % [int(own_way), "*" if across == null else ",".join(PackedStringArray(across as Array))]
	if _boundary.has(key):
		hits += 1
		return _boundary[key].duplicate()
	var at: int = Time.get_ticks_usec()
	var found: Dictionary = MapPresentation._boundary_body(catalogue, overlay, id, side, across, own_way)
	_boundary[key] = found.duplicate()
	_keep(at)
	return found

func is_indoor(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if not usable(catalogue.layout, catalogue, overlay):
		return MapPresentation._is_indoor_body(catalogue, overlay, id)
	if _indoor.has(id):
		hits += 1
		return _indoor[id]
	var at: int = Time.get_ticks_usec()
	var found: bool = MapPresentation._is_indoor_body(catalogue, overlay, id)
	_indoor[id] = found
	_keep(at)
	return found

func by_cell(layout: MapLayout, id: String) -> bool:
	if not usable(layout, null, null):
		return MapElevation._by_cell_body(layout, id)
	if _by_cell.has(id):
		hits += 1
		return _by_cell[id]
	var at: int = Time.get_ticks_usec()
	var found: bool = MapElevation._by_cell_body(layout, id)
	_by_cell[id] = found
	_keep(at)
	return found
