class_name RoomDressingFacts
extends RefCounted

var id: String = ""
var key: String = ""
var terrain: String = ""
var dial: Dictionary = {}
var on_dial: bool = false
var tier: String = ""
var counted: Array = []
var fixed: Array = []
var area: ActiveArea = null
var roads: Dictionary = {}
var wells: Array[Rect2] = []
var side: SideDressing.Wood = null
var keep_outs: DressingKeepOuts = null
var relief := PackedFloat32Array()
var edge := PackedFloat32Array()
var relief_scale: float = 1.0
var land: bool = false
var heights: Callable = Callable()
var threaded: bool = true

static func of(room: MapRoomView, catalogue: MapCatalogue, room_roads: Dictionary, area_now: ActiveArea, dialled: bool) -> RoomDressingFacts:
	var out := RoomDressingFacts.new()
	out.id = room.id
	out.key = OverlayKeys.stable_key(catalogue, room.id)
	out.terrain = room.terrain
	out.dial = DistanceDial.numbers(catalogue)
	out.on_dial = dialled
	out.tier = DistanceDial.tier_of(out.dial)
	out.counted = (room.get_meta(DialRanks.COUNTED, []) as Array).duplicate()
	out.fixed = (room.get_meta(DialRanks.FIXED, []) as Array).duplicate()
	out.area = area_now
	out.roads = room_roads
	out.wells = RoomExits.stairwells(room)
	out.side = SideDressing.state()
	out.keep_outs = DressingKeepOuts.of(room, catalogue, room_roads)
	out.relief = room.ground_facts.relief
	out.edge = room.ground_facts.land_edge
	out.relief_scale = room.ground_facts.relief_scale
	out.land = room.has_meta(Placement.LAND)
	if out.land:
		out.heights = Placement.frozen_heights(room)
		out.threaded = out.heights.is_valid()
		if not out.threaded:
			out.heights = Placement.view_heights(room)
	return out
