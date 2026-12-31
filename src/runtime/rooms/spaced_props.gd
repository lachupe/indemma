class_name SpacedProps
extends RefCounted

var kind: String
var catalogue: MapCatalogue
var overlay: MapOverlay
var memo: Dictionary
var waiting: Array[String] = []
var opened: Dictionary[String, bool] = {}

func _init(id: String, map: MapCatalogue, layers: MapOverlay, of_kind: String, spots: Dictionary) -> void:
	kind = of_kind
	catalogue = map
	overlay = layers
	memo = spots
	waiting = neighbours(map.layout, id)

func run(until: int) -> bool:
	while not waiting.is_empty():
		_step(waiting[-1])
		if Time.get_ticks_usec() >= until:
			break
	return waiting.is_empty()

func _step(id: String) -> void:
	if not opened.has(id) and not memo.has(PropSlots.spaced_key(id, kind)):
		opened[id] = true
		if _asks_neighbours(id):
			waiting.append_array(neighbours(catalogue.layout, id))
			return
	PropSlots.spaced_spots(id, catalogue, overlay, kind, memo)
	waiting.pop_back()

func _asks_neighbours(id: String) -> bool:
	return overlay.room_items(catalogue, id).any(func(item: Dictionary) -> bool:
		return item["origin"] != "seeded" and not item.has("at") and PropNames.kind_of(str(item["prop"])) == kind)

static func neighbours(layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	if layout == null:
		return found
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				var neighbour: String = str(other)
				if neighbour == id or found.has(neighbour) or not neighbour.is_valid_int() or int(neighbour) >= int(id) \
						or not layout.ground.same_band(id, neighbour) or layout.frame_of(neighbour) != frame:
					continue
				found.append(neighbour)
	return found
