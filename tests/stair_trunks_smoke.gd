# tier: map
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const STAIR_ROOMS: Array[String] = ["21963", "21969"]
const PLAIN_ROOM: String = "21964"
const FIGURE_WIDE: float = 0.8

var catalogue: MapCatalogue
var overlay: MapOverlay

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
	for id: String in STAIR_ROOMS:
		check(found.has(id), "%s has a hand-placed flight" % id)
	var plain_before: Array[Transform3D] = []
	var fallen: int = 0
	var changed: int = 0
	var proven: Array[String] = []
	for id: String in found + ([PLAIN_ROOM] as Array[String]):
		var flights: Array[Dictionary] = flights_of(id)
		var ruled: Array[Transform3D] = trees_of(id)
		overlay.look_rule = without_hand
		var unruled: Array[Transform3D] = trees_of(id)
		overlay.look_rule = Callable()
		var under: int = blocking(ruled, flights)
		var under_before: int = blocking(unruled, flights)
		print("stair_trunks: room %s flights %d trees %d without the rule, %d with; on a flight %d before, %d after" % [
			id, flights.size(), unruled.size(), ruled.size(), under_before, under])
		check(under == 0, "%s: %d trunk(s) stand on a hand-placed flight" % [id, under])
		if id in STAIR_ROOMS:
			if under_before > 0:
				proven.append(id)
			check(not ruled.is_empty(), "%s keeps the trees away from its flight" % id)
		if id == PLAIN_ROOM:
			plain_before = unruled
			check(flights.is_empty() and not ruled.is_empty() and ruled == plain_before, "%s has no flight and keeps its %d trees" % [id, ruled.size()])
		elif unruled.size() != ruled.size():
			fallen += unruled.size() - ruled.size()
			changed += 1
	check(not proven.is_empty(), "without the rule a trunk stands on the flight of one of %s" % [STAIR_ROOMS])
	print("stair_trunks: %d room(s) with a hand-placed flight %s; %d lose trees, %d trees in all" % [found.size(), found, changed, fallen])
	end_test(0)

func without_hand(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
	var look: Dictionary = (overlay.looks.call(id) as Dictionary).duplicate(true)
	look.erase("hand")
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
	return Vector2(maxf(absf(own.x) - half.x, 0.0), maxf(absf(own.z) - half.y, 0.0)).length()
