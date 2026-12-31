class_name DiscoveryNeighbours
extends RefCounted
const LapSpy_discovery_neighbours = preload("res://tools/lap_spy.gd")
## The rooms that speak of a room found in Discovery mode, besides the room itself: the pure map reads MapWindow.show_frame(),
## RestingPool.check_resting() and DiscoveryController share (ARCH.14: moved out of MapWindow, which they never used).
## No state: the catalogue and the layout answer. (DiscoveryPolicy is of the profile layer and cannot name the rooms' types
## these read, so they are here.)

static func touched(map: MapCatalogue, visited: Array[String]) -> Array[String]:
	LapSpy_discovery_neighbours.lap("discovery_neighbours:9")
	var found: Dictionary[String, bool] = {}
	LapSpy_discovery_neighbours.lap("discovery_neighbours:10")
	var layout: MapLayout = map.layout
	LapSpy_discovery_neighbours.lap("discovery_neighbours:11")
	for id: String in visited:
		LapSpy_discovery_neighbours.lap("discovery_neighbours:12")
		if not map.room_table.has(id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:13")
			continue
		LapSpy_discovery_neighbours.lap("discovery_neighbours:14")
		for side: int in range(4):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:15")
			var way: String = BakedRooms.SIDES[side]
			LapSpy_discovery_neighbours.lap("discovery_neighbours:16")
			for other: String in layout.beside(id, side):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:17")
				if int(other) < int(id) or (other in map.known_targets(id, way)
						and not id in map.known_targets(other, BakedRooms.opposite(way))):
					LapSpy_discovery_neighbours.lap("discovery_neighbours:19")
					found[other] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:20")
		for direction: String in map.exits_of(id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:21")
			for other: String in map.room_table.leads(id, direction):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:22")
				var back: String = BakedRooms.opposite(direction)
				LapSpy_discovery_neighbours.lap("discovery_neighbours:23")
				if id in map.known_targets(other, back) and ExitSigns.shown_one_way(map, other, back, id):
					LapSpy_discovery_neighbours.lap("discovery_neighbours:24")
					found[other] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:25")
		for other: String in BakedRooms.ids(map, id, "path_rooms"):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:26")
			if other != id:
				LapSpy_discovery_neighbours.lap("discovery_neighbours:27")
				found[other] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:28")
	for other: String in spaces_beside(map, visited):
		LapSpy_discovery_neighbours.lap("discovery_neighbours:29")
		found[other] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:30")
	var result: Array[String] = []
	LapSpy_discovery_neighbours.lap("discovery_neighbours:31")
	result.assign(found.keys())
	LapSpy_discovery_neighbours.lap("discovery_neighbours:32")
	return result

static func behind_hidden_ways(map: MapCatalogue, visited: Array[String], found: Array[String]) -> Array[String]:
	LapSpy_discovery_neighbours.lap("discovery_neighbours:35")
	var near: Dictionary[String, bool] = {}
	LapSpy_discovery_neighbours.lap("discovery_neighbours:36")
	for id: String in visited + found:
		LapSpy_discovery_neighbours.lap("discovery_neighbours:37")
		for pair: Array in WayRecords.sides_of(map, id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:38")
			var row: Dictionary = TypedRead.dict(WayRecords.sides(map), str(pair[0]))
			LapSpy_discovery_neighbours.lap("discovery_neighbours:39")
			var faces: Dictionary = TypedRead.dict(row, "faces")
			LapSpy_discovery_neighbours.lap("discovery_neighbours:40")
			if not DiscoveryPolicy.row_conceals(row) or not (id in found or DiscoveryPolicy.face_shows(TypedRead.dict(faces, str(pair[1])))):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:41")
				continue
			LapSpy_discovery_neighbours.lap("discovery_neighbours:42")
			for face: Dictionary in faces.values():
				LapSpy_discovery_neighbours.lap("discovery_neighbours:43")
				near[TypedRead.text(face, "room")] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:44")
	var result: Array[String] = []
	LapSpy_discovery_neighbours.lap("discovery_neighbours:45")
	result.assign(near.keys())
	LapSpy_discovery_neighbours.lap("discovery_neighbours:46")
	return result

static func spaces_beside(map: MapCatalogue, found: Array[String]) -> Array[String]:
	LapSpy_discovery_neighbours.lap("discovery_neighbours:49")
	var near: Dictionary[String, bool] = {}
	LapSpy_discovery_neighbours.lap("discovery_neighbours:50")
	var layout: MapLayout = map.layout
	LapSpy_discovery_neighbours.lap("discovery_neighbours:51")
	for id: String in found:
		LapSpy_discovery_neighbours.lap("discovery_neighbours:52")
		if not map.room_table.has(id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:53")
			continue
		LapSpy_discovery_neighbours.lap("discovery_neighbours:54")
		var spaces: Array[StringName] = HouseReach.places_told_by(map, id)
		LapSpy_discovery_neighbours.lap("discovery_neighbours:55")
		var own: StringName = layout.space_of(id)
		LapSpy_discovery_neighbours.lap("discovery_neighbours:56")
		if own != MapLayout.WORLD and not spaces.has(own):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:57")
			spaces.append(own)
		LapSpy_discovery_neighbours.lap("discovery_neighbours:58")
		for space: StringName in spaces:
			LapSpy_discovery_neighbours.lap("discovery_neighbours:59")
			var record: Dictionary = layout.space(space)
			LapSpy_discovery_neighbours.lap("discovery_neighbours:60")
			if record.is_empty():
				LapSpy_discovery_neighbours.lap("discovery_neighbours:61")
				continue
			LapSpy_discovery_neighbours.lap("discovery_neighbours:62")
			var inside_of: String = str(layout.front_way(space).get("room", ""))
			LapSpy_discovery_neighbours.lap("discovery_neighbours:63")
			if bool(record.get("inside", false)) and map.room_table.has(inside_of):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:64")
				near[inside_of] = true
			LapSpy_discovery_neighbours.lap("discovery_neighbours:65")
			var frames: Array[StringName] = [StringName(str(record.get("parent", MapLayout.WORLD))), layout.drawn_frame(space)]
			LapSpy_discovery_neighbours.lap("discovery_neighbours:66")
			for frame: StringName in frames:
				LapSpy_discovery_neighbours.lap("discovery_neighbours:67")
				var claims: Dictionary = SpaceRead.footprints(layout, frame)
				LapSpy_discovery_neighbours.lap("discovery_neighbours:68")
				for cell: Variant in claims:
					LapSpy_discovery_neighbours.lap("discovery_neighbours:69")
					if StringName(str(claims[cell])) != space:
						LapSpy_discovery_neighbours.lap("discovery_neighbours:70")
						continue
					LapSpy_discovery_neighbours.lap("discovery_neighbours:71")
					for side: int in range(4):
						LapSpy_discovery_neighbours.lap("discovery_neighbours:72")
						for other: Variant in layout.rooms_at(frame, (cell as Vector3i) + Grid.OFFSETS[side]):
							LapSpy_discovery_neighbours.lap("discovery_neighbours:73")
							near[str(other)] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:74")
		var frame: StringName = layout.frame_of(id)
		LapSpy_discovery_neighbours.lap("discovery_neighbours:75")
		var holes: Array[Vector3i] = SpaceRead.holes(layout, frame)
		LapSpy_discovery_neighbours.lap("discovery_neighbours:76")
		for side: int in range(4):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:77")
			var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
			LapSpy_discovery_neighbours.lap("discovery_neighbours:78")
			if not holes.has(cell):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:79")
				continue
			LapSpy_discovery_neighbours.lap("discovery_neighbours:80")
			for flank: int in range(4):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:81")
				for other: Variant in layout.rooms_at(frame, cell + Grid.OFFSETS[flank]):
					LapSpy_discovery_neighbours.lap("discovery_neighbours:82")
					near[str(other)] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:83")
	near.erase("")
	LapSpy_discovery_neighbours.lap("discovery_neighbours:84")
	var result: Array[String] = []
	LapSpy_discovery_neighbours.lap("discovery_neighbours:85")
	result.assign(near.keys())
	LapSpy_discovery_neighbours.lap("discovery_neighbours:86")
	return result

static func beside(map: MapCatalogue, found: Array[String]) -> Array[String]:
	LapSpy_discovery_neighbours.lap("discovery_neighbours:89")
	var near: Dictionary[String, bool] = {}
	LapSpy_discovery_neighbours.lap("discovery_neighbours:90")
	var layout: MapLayout = map.layout
	LapSpy_discovery_neighbours.lap("discovery_neighbours:91")
	for id: String in found:
		LapSpy_discovery_neighbours.lap("discovery_neighbours:92")
		if not map.room_table.has(id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:93")
			continue
		LapSpy_discovery_neighbours.lap("discovery_neighbours:94")
		for side: int in range(4):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:95")
			for other: String in layout.beside(id, side):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:96")
				near[other] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:97")
		for direction: String in map.exits_of(id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:98")
			for other: String in map.room_table.leads(id, direction):
				LapSpy_discovery_neighbours.lap("discovery_neighbours:99")
				near[other] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:100")
		for other: String in BakedRooms.ids(map, id, "path_rooms"):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:101")
			near[other] = true
		LapSpy_discovery_neighbours.lap("discovery_neighbours:102")
		for other: String in SoilSkirt.read_by(layout, id):
			LapSpy_discovery_neighbours.lap("discovery_neighbours:103")
			near[other] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:104")
	for other: String in spaces_beside(map, found):
		LapSpy_discovery_neighbours.lap("discovery_neighbours:105")
		near[other] = true
	LapSpy_discovery_neighbours.lap("discovery_neighbours:106")
	var result: Array[String] = []
	LapSpy_discovery_neighbours.lap("discovery_neighbours:107")
	result.assign(near.keys())
	LapSpy_discovery_neighbours.lap("discovery_neighbours:108")
	return result
