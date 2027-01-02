# tier: map
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const TREE_ROOMS: Array[String] = ["21962", "21970", "21964"]
const LAID_FLIGHT: String = "fornost_library_portico_steps"
const FIGURE_WIDE: float = 0.8

var catalogue: MapCatalogue
var overlay: MapOverlay
var laid_line: Dictionary[String, Variant] = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map loads: %s" % laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	catalogue = laid.catalogue
	overlay = laid.overlay
	var found: Array[String] = []
	for key: Variant in catalogue.room_table.ids():
		if not flights_of(str(key)).is_empty():
			found.append(str(key))
	check(not found.is_empty(), "the map has a hand-placed flight")
	for id: String in found:
		var under: int = blocking(trees_of(id), flights_of(id))
		check(under == 0, "%s: %d trunk(s) stand on a hand-placed flight" % [id, under])
	for id: String in TREE_ROOMS:
		check(flights_of(id).is_empty(), "%s has no flight of its own" % id)
		var free: Array[Transform3D] = trees_of(id)
		check(not free.is_empty(), "%s has trees" % id)
		if free.is_empty():
			continue
		var trunk: Vector3 = free[0].origin
		laid_line = {"prop": "rug", "pieces": [LAID_FLIGHT], "anchor": "floor", "at": [trunk.x, -trunk.z], "facing": 180.0,
			"height": TypedRead.num(ImportedPieces.row(LAID_FLIGHT), "height")}
		overlay.look_rule = with_flight
		var flights: Array[Dictionary] = flights_of(id)
		var cleared: Array[Transform3D] = trees_of(id)
		overlay.look_rule = Callable()
		print("stair_trunks: room %s trees %d, %d with a flight laid over a trunk; on the flight %d before, %d after" % [
			id, free.size(), cleared.size(), blocking(free, flights), blocking(cleared, flights)])
		check(flights.size() == 1 and blocking(free, flights) > 0, "%s: the laid flight covers a trunk" % id)
		check(not cleared.is_empty() and blocking(cleared, flights) == 0, "%s keeps its trees off a flight laid by hand" % id)
	end_test(0)

func with_flight(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
	var look: Dictionary = (overlay.looks.call(id) as Dictionary).duplicate(true)
	look["hand"] = TypedRead.arr(look, "hand") + [laid_line]
	return look

func flights_of(id: String) -> Array[Dictionary]:
	var flights: Array[Dictionary] = []
	for line: Variant in TypedRead.arr(overlay.resolve(catalogue, id), "hand"):
		if not line is Dictionary:
			continue
		var item: Dictionary = line
		for piece: Variant in TypedRead.arr(item, "pieces"):
			if ImportedPieces.has(str(piece)) and bool(ImportedPieces.value(str(piece), "flight", false)):
				flights.append(item.merged({"piece": str(piece)}))
				break
	return flights

func trees_of(id: String) -> Array[Transform3D]:
	var trees: Array[Transform3D] = []
	var knowledge := RecordingKnowledge.new()
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
	if not DressingStore.dressed(catalogue, id, ground.dressed):
		return trees
	var site: DressingSite = DressingSite.of(catalogue, overlay, id, ground.facts, false)
	var plans: Dictionary = site.place()
	for name: String in ["own", "features"]:
		var plan: DressingPlan = plans.get(name)
		if plan == null:
			continue
		for row: DressingRows in plan.rows:
			if DressingKeepOuts.is_tree(row.kind, false):
				for i: int in range(row.size()):
					trees.append(row.pose(i))
	return trees

func blocking(trees: Array[Transform3D], flights: Array[Dictionary]) -> int:
	var count: int = 0
	for pose: Transform3D in trees:
		if flights.any(func(flight: Dictionary) -> bool: return off_plate(pose.origin, flight) < FIGURE_WIDE):
			count += 1
	return count

func off_plate(point: Vector3, flight: Dictionary) -> float:
	var row: Dictionary = ImportedPieces.row(str(flight["piece"]))
	var native: float = TypedRead.num(row, "height")
	var grown: float = TypedRead.num(flight, "height", native) / native
	var half: Vector2 = Vector2(TypedRead.num(row, "width"), TypedRead.num(row, "depth")) * grown * 0.5
	var at: Array = TypedRead.arr(flight, "at")
	var offset := Vector3(point.x - float(at[0]), 0.0, point.z + float(at[1]))
	var own: Vector3 = Basis(Vector3.UP, deg_to_rad(180.0 - TypedRead.num(flight, "facing"))).inverse() * offset
	if bool(row.get("foot_at_origin", false)):
		own.z += half.y
	return Vector2(maxf(absf(own.x) - half.x, 0.0), maxf(absf(own.z) - half.y, 0.0)).length()
