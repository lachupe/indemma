class_name RoomGroundFacts
extends RefCounted
## What a room's floor was built from and drawn as, kept on the room (MapRoomView.ground_facts) for what asks after
## the build: set once, by MapTerrain, where the ground is laid. It replaces the Node metas "relief", "land_edge",
## "relief_scale", "road_lines", "land_spans" and "cell", which the rooms' builders read with a default of their own each.
## An empty field is a room without that fact, as the absent meta was.

## The window's list of shaped rooms (a ShapedRooms; held as RefCounted, the ground layer not naming the rooms one) this room is entered in when its ground is shaped (MapTerrain.build()),
## given by MapWindow.make_room(); null for a view made alone.
var shaped: RefCounted = null
## The hills' height field the room's floor is drawn from (TerrainFacts.relief_of()); empty for flat ground.
var relief := PackedFloat32Array()
## Where the floor eases down to the land beyond it in steep country (TerrainFacts.land_edge()); empty for none.
var land_edge := PackedFloat32Array()
## How much of the land's scale a mild miniature's ground keeps (ReliefScale); 1.0 where it keeps all.
var relief_scale: float = 1.0
## The roads as they are drawn on the floor (MapTerrain.road_record()); empty for a room with none.
var road_lines: Dictionary = {}
## The stretches of each side the land lies across (MapRoomView.land_spans_of()), four lists; see has_land_spans().
var land_spans: Array = [[], [], [], []]
var _land_spans_set: bool = false
var _cell := Vector3i.MAX

## A room's ground facts: its `ground_facts` (a MapRoomView keeps them), a fresh, empty one for any other node. For the files that
## cannot name MapRoomView (GroundHeight, GroundField, MapTerrain's surface queries).
static func of(room: Object) -> RoomGroundFacts:
	var kept: Variant = room.get("ground_facts") if room != null else null
	return kept as RoomGroundFacts if kept is RoomGroundFacts else RoomGroundFacts.new()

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

## The room's cell in its own frame's grid (MapLayout.cell_of()), `missing` for a room whose floor was not laid.
func cell(missing: Vector3i = Vector3i.MAX) -> Vector3i:
	return _cell if _cell != Vector3i.MAX else missing
