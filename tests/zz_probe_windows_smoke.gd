# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var buildings := BuildingIndex.new()
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	var owners := BuildingIndex.resolved(map, "owners")
	var policy := DiscoveryPolicy.of(map)
	var far_only: int = 0
	var spent: Array = []
	var walls: Array = []
	var first: float = -1.0
	for id: String in map.room_table.ids():
		if owners.has(id) or HouseKitCrown.owns_room(id) or not MapLayout.unit_room(map.layout, id) or not RoomWindows.inhabited(map, id):
			continue
		policy.configure(map, {}, true)
		policy.visit(id)
		if first < 0.0:
			var cold: int = Time.get_ticks_usec()
			WayObject.reads_as_wall(map, id, "north")
			first = (Time.get_ticks_usec() - cold) / 1000.0
		var woke: int = Time.get_ticks_usec()
		for side: int in range(4):
			WayObject.reads_as_wall(map, id, Grid.SIDES[side])
		walls.append([(Time.get_ticks_usec() - woke) / 1000.0, id])
		var began: int = Time.get_ticks_usec()
		for side: int in range(4):
			RoomWindows.open_outside(map, id, side)
		spent.append([(Time.get_ticks_usec() - began) / 1000.0, id])
		for side: int in range(4):
			var direction: String = Grid.SIDES[side]
			var onto_open: bool = map.layout.beside(id, side).any(func(other: Variant) -> bool:
				return str(other) != id and map.room_table.has(str(other)) and BakedRooms.look_sky(map, str(other)) == BakedRooms.OPEN)
			if not onto_open:
				continue
			var row := WayRecords.side_row(map, id, direction)
			var faces := TypedRead.dict(row, "faces")
			var here: Array = faces.values().filter(func(face: Dictionary) -> bool: return str(face.get("room", "")) == id and str(face.get("dir", "")) == direction)
			if here.any(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_conceals(face) and face.get("cover") is Dictionary):
				continue
			if not faces.values().any(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_conceals(face) and face.get("cover") is Dictionary):
				continue
			far_only += 1
			policy.configure(map, {}, true)
			var unseen: bool = RoomWindows.open_outside(map, id, side)
			var others: Array = faces.values().filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_conceals(face)).map(func(face: Dictionary) -> String: return str(face.get("room", "")))
			var whole: Array = others.map(func(room: String) -> bool: return HouseDoor.in_whole_wall(map, row, room))
			policy.visit(id)
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, loaded["overlay"], id)
			var held: int = RoomWindows.slots(view, map).filter(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side).size()
			var blind: int = RoomWindows.slots(view, map).filter(func(slot: Dictionary) -> bool: return TypedRead.int_of(slot, "side") == side and TypedRead.flag(slot, "blind")).size()
			view.free()
			print("PROBE2 %s %s whole_here=%s others=%s whole_there=%s unseen_open=%s blind_slots=%d walled_for=%s house=%s" % [id, direction,
				HouseDoor.in_whole_wall(map, row, id), others, whole, unseen, blind, HouseDoor.walled_for(map, row), MapLayout.unit_room(map.layout, id) and RoomWindows.inhabited(map, id)])
			var said: Array = here.map(func(face: Dictionary) -> String: return "secret=%s exit=%s cover=%s" % [face.get("secret"), face.get("exit"), face.get("cover") != null])
			print("PROBE %s %s here=%s shows=%s walled=%s wall=%s open=%s windows=%d leads=%s drawer=%s" % [id, direction, said,
				here.any(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_shows(face)), HouseDoor.walled_up(map, row, id),
				WayObject.reads_as_wall(map, id, direction), RoomWindows.open_outside(map, id, side), held, not map.room_table.leads(id, direction).is_empty(), row.get("drawer")])
	spent.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var total: float = 0.0
	for entry: Array in spent:
		total += entry[0]
	print("PROBE far_only %d; rooms %d; ms per room mean %.3f, over 1 ms %d, worst %s" % [far_only, spent.size(), total / maxi(1, spent.size()),
		spent.filter(func(e: Array) -> bool: return e[0] > 1.0).size(), str(spent.slice(0, 5))])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var spent_walls: float = 0.0
	for entry: Array in walls:
		spent_walls += entry[0]
	print("PROBE3 reads_as_wall first call %.3f ms; then rooms %d, mean %.4f ms per room of 4 sides, over 1 ms %d, worst %s" % [first, walls.size(), spent_walls / maxi(1, walls.size()),
		walls.filter(func(e: Array) -> bool: return e[0] > 1.0).size(), str(walls.slice(0, 5))])
	policy.configure(map, {}, false)
	end_test(0)
