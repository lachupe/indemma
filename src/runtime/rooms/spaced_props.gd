class_name SpacedProps
extends RefCounted
const LapSpy_spaced_props = preload("res://tools/lap_spy.gd")

var kind: String
var catalogue: MapCatalogue
var overlay: MapOverlay
var memo: Dictionary
var waiting: Array[String] = []
var opened: Dictionary[String, bool] = {}

func _init(id: String, map: MapCatalogue, layers: MapOverlay, of_kind: String, spots: Dictionary) -> void:
	LapSpy_spaced_props.lap("spaced_props:12")
	kind = of_kind
	LapSpy_spaced_props.lap("spaced_props:13")
	catalogue = map
	LapSpy_spaced_props.lap("spaced_props:14")
	overlay = layers
	LapSpy_spaced_props.lap("spaced_props:15")
	memo = spots
	LapSpy_spaced_props.lap("spaced_props:16")
	waiting = neighbours(map.layout, id)

func run(until: int) -> bool:
	LapSpy_spaced_props.lap("spaced_props:19")
	while not waiting.is_empty():
		LapSpy_spaced_props.lap("spaced_props:20")
		_step(waiting[-1])
		LapSpy_spaced_props.lap("spaced_props:21")
		if Time.get_ticks_usec() >= until:
			LapSpy_spaced_props.lap("spaced_props:22")
			break
	LapSpy_spaced_props.lap("spaced_props:23")
	return waiting.is_empty()

func _step(id: String) -> void:
	LapSpy_spaced_props.lap("spaced_props:26")
	if not opened.has(id) and not memo.has(PropSlots.spaced_key(id, kind)):
		LapSpy_spaced_props.lap("spaced_props:27")
		opened[id] = true
		LapSpy_spaced_props.lap("spaced_props:28")
		if _asks_neighbours(id):
			LapSpy_spaced_props.lap("spaced_props:29")
			waiting.append_array(neighbours(catalogue.layout, id))
			LapSpy_spaced_props.lap("spaced_props:30")
			return
	LapSpy_spaced_props.lap("spaced_props:31")
	PropSlots.spaced_spots(id, catalogue, overlay, kind, memo)
	LapSpy_spaced_props.lap("spaced_props:32")
	waiting.pop_back()

func _asks_neighbours(id: String) -> bool:
	LapSpy_spaced_props.lap("spaced_props:35")
	return overlay.room_items(catalogue, id).any(func(item: Dictionary) -> bool:
		return item["origin"] != "seeded" and not item.has("at") and PropNames.kind_of(str(item["prop"])) == kind)

static func neighbours(layout: MapLayout, id: String) -> Array[String]:
	LapSpy_spaced_props.lap("spaced_props:39")
	var found: Array[String] = []
	LapSpy_spaced_props.lap("spaced_props:40")
	if layout == null:
		LapSpy_spaced_props.lap("spaced_props:41")
		return found
	LapSpy_spaced_props.lap("spaced_props:42")
	var frame: StringName = layout.frame_of(id)
	LapSpy_spaced_props.lap("spaced_props:43")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_spaced_props.lap("spaced_props:44")
	for dx: int in [-1, 0, 1]:
		LapSpy_spaced_props.lap("spaced_props:45")
		for dy: int in [-1, 0, 1]:
			LapSpy_spaced_props.lap("spaced_props:46")
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				LapSpy_spaced_props.lap("spaced_props:47")
				var neighbour: String = str(other)
				LapSpy_spaced_props.lap("spaced_props:48")
				if neighbour == id or found.has(neighbour) or not neighbour.is_valid_int() or int(neighbour) >= int(id) \
						or not layout.ground.same_band(id, neighbour) or layout.frame_of(neighbour) != frame:
					LapSpy_spaced_props.lap("spaced_props:50")
					continue
				LapSpy_spaced_props.lap("spaced_props:51")
				found.append(neighbour)
	LapSpy_spaced_props.lap("spaced_props:52")
	return found
