class_name RoomGroundFacts
extends RefCounted

var shaped: RefCounted = null
var relief := PackedFloat32Array()
var land_edge := PackedFloat32Array()
var relief_scale: float = 1.0
var road_lines: Dictionary = {}
var land_spans: Array = [[], [], [], []]
var on_slope: bool = false
var catalogue_read: Callable
var _land_spans_set: bool = false
var _cell := Vector3i.MAX

static func of(room: Object) -> RoomGroundFacts:
	var kept: Object = room.get("ground_facts") if room != null else null
	var facts: RoomGroundFacts = kept as RoomGroundFacts
	return facts if facts != null else RoomGroundFacts.new()

func has_relief() -> bool:
	return not relief.is_empty()

func has_land_edge() -> bool:
	return not land_edge.is_empty()

func has_land_spans() -> bool:
	return _land_spans_set

func set_land_spans(spans: Array) -> void:
	land_spans = spans
	_land_spans_set = true

func has_cell() -> bool:
	return _cell != Vector3i.MAX

func set_cell(cell: Vector3i) -> void:
	_cell = cell

func cell(missing: Vector3i = Vector3i.MAX) -> Vector3i:
	return _cell if _cell != Vector3i.MAX else missing

func take(other: RoomGroundFacts) -> void:
	relief = other.relief
	land_edge = other.land_edge
	relief_scale = other.relief_scale
	road_lines = other.road_lines
	land_spans = other.land_spans
	on_slope = other.on_slope
	_land_spans_set = other.has_land_spans()
	_cell = other.cell()
