class_name StandingSet
extends RefCounted

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

var room: MapRoomView
var catalogue: MapCatalogue
var overlay: MapOverlay
var group: Node3D
var kind: String = ""
var name: String = ""
var text: String = ""
var item: Dictionary = {}
var index: int = -1
var spec: Dictionary = {}
var held_as: Dictionary = {}
var appearance: String = ""
var radius: float = 0.0
var piled: bool = false
var plan: Dictionary = {}
var seats: Array[Dictionary] = []
var taken: Array[Vector3] = []
var firm: Array[Vector3] = []
var records: Array[Dictionary] = []
var worn: Dictionary[Mesh, ShaderMaterial] = {}
var first: int = 0
var stood: int = 0

static func settled(count: int, before: int) -> StandingSet:
	var set_out := StandingSet.new()
	set_out.stood = count
	set_out.first = before
	return set_out

func run(until: int) -> bool:
	if seats.is_empty():
		return true
	while stood < seats.size():
		_stand(seats[stood])
		stood += 1
		if stood < seats.size() and Time.get_ticks_usec() >= until:
			return false
	_finish()
	seats = []
	return true

func _finish() -> void:
	for label: String in TerrainDressing.PILLAR_BATCHES:
		var ruled: Node = room.get_node_or_null(label)
		if ruled != null:
			room.remove_child(ruled)
			ruled.free()
	group.set_meta("arranged_" + kind, plan)

func _stand(slot: Dictionary) -> void:
	var holder: Node3D = MapProps.place(group, spec, appearance, PropLooks.tagged_slot(slot, item, room), room)
	var column: DwarvenHall.Column = MapProps.own_pillar(holder, room, catalogue, text, PropLooks.pillar_kit(spec, appearance)) if not piled else null
	if column != null:
		room.loose_hall_columns.append(holder.position)
	if not piled:
		MapProps.reach_ceiling(holder, room, catalogue, overlay, column, worn)
	if column == null:
		PropArrangement.slim(holder)
	_keep(holder, slot, held_as)

func _keep(holder: Node3D, slot: Dictionary, feet: Dictionary) -> void:
	MapProps.mark(holder, kind, name, appearance, index, item, radius, str(plan["kind"]))
	taken.append_array(PropSlots.footprints(feet, slot))
	firm.append_array(PropSlots.footprints(feet, slot))
	records.append({"name": name, "kind": kind, "position": slot["position"], "yaw": slot["yaw"], "place": "arranged",
		"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
