class_name DiscoveryNeighbours
extends RefCounted
## The rooms that speak of a room found in Discovery mode, besides the room itself: the pure map reads MapWindow.show_frame(),
## RestingPool.check_resting() and DiscoveryController share (ARCH.14: moved out of MapWindow, which they never used).
## No state: the catalogue and the layout answer. (DiscoveryPolicy is of the profile layer and cannot name the rooms' types
## these read, so they are here.)

## The rooms that speak of the rooms `visited` now they are discovered, besides those rooms themselves: a neighbour
## whose copy of the wall they share is the one shown (the lower id's, update_owners()), or on whose side a way in
## from them opens, and a room whose way into one of them turns out to be one way. Of any frame: the caller keeps
## those it draws (DiscoveryController.discovery_neighbours(): the rooms built again at once in the frame drawn).
static func touched(map: MapCatalogue, visited: Array[String]) -> Array[String]:
	var found: Dictionary[String, bool] = {}
	var layout: MapLayout = map.layout
	for id: String in visited:
		if not map.rooms.has(id):
			continue
		for side: int in range(4):
			var way: String = BakedRooms.SIDES[side]
			for other: String in layout.beside(id, side):
				if int(other) < int(id) or (other in map.known_targets(id, way)
						and not id in map.known_targets(other, BakedRooms.opposite(way))):
					found[other] = true
		for direction: String in map.exits_of(id):
			for other: String in ExitRule.of_room(map.rooms, id, direction):
				var back: String = BakedRooms.opposite(direction)
				if id in map.known_targets(other, back) and ExitSigns.shown_one_way(map, other, back, id):
					found[other] = true
		# A trodden path's far end and its pivot show once both rooms are known (MapPresentation.path_arms()).
		for other: String in BakedRooms.ids(map, id, "path_rooms"):
			if other != id:
				found[other] = true
	for other: String in spaces_beside(map, visited):
		found[other] = true
	var result: Array[String] = []
	result.assign(found.keys())
	return result

static func behind_hidden_ways(map: MapCatalogue, visited: Array[String], found: Array[String]) -> Array[String]:
	var near: Dictionary[String, bool] = {}
	for id: String in visited + found:
		for pair: Array in WayRecords.sides_of(map, id):
			var row: Dictionary = TypedRead.dict(WayRecords.sides(map), str(pair[0]))
			var faces: Dictionary = TypedRead.dict(row, "faces")
			if not DiscoveryPolicy.row_conceals(row) or not (id in found or DiscoveryPolicy.face_shows(TypedRead.dict(faces, str(pair[1])))):
				continue
			for face: Dictionary in faces.values():
				near[TypedRead.text(face, "room")] = true
	var result: Array[String] = []
	result.assign(near.keys())
	return result

## The rooms whose sides or floor follow whether a space the rooms `found` belong to or lead into is drawn, with
## Discovery mode on (FIX.38, FIX.39): the rooms beside the space's footprint, which wall that side while the space
## stands undrawn (MapRoomView.neighbouring_building()), the rooms beside a hole of the frame one of `found` flanks,
## whose closed mass stands only between rooms drawn (DiscoveryPolicy.hole_drawn()), and the room a miniature stands
## inside, whose floor is cut only under its rooms drawn (RoomFloor.inner_floors()).
static func spaces_beside(map: MapCatalogue, found: Array[String]) -> Array[String]:
	var near: Dictionary[String, bool] = {}
	var layout: MapLayout = map.layout
	for id: String in found:
		if not map.rooms.has(id):
			continue
		var spaces: Array[StringName] = HouseReach.places_told_by(map, id)
		var own: StringName = layout.space_of(id)
		if own != MapLayout.WORLD and not spaces.has(own):
			spaces.append(own)
		for space: StringName in spaces:
			var record: Dictionary = layout.space(space)
			if record.is_empty():
				continue
			var inside_of: String = str(layout.front_way(space).get("room", ""))
			if bool(record.get("inside", false)) and map.rooms.has(inside_of):
				near[inside_of] = true
			var frames: Array[StringName] = [StringName(str(record.get("parent", MapLayout.WORLD))), layout.drawn_frame(space)]
			for frame: StringName in frames:
				var claims: Dictionary = SpaceRead.footprints(layout, frame)
				for cell: Variant in claims:
					if StringName(str(claims[cell])) != space:
						continue
					for side: int in range(4):
						for other: Variant in layout.rooms_at(frame, (cell as Vector3i) + Grid.OFFSETS[side]):
							near[str(other)] = true
		var frame: StringName = layout.frame_of(id)
		var holes: Array[Vector3i] = SpaceRead.holes(layout, frame)
		for side: int in range(4):
			var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
			if not holes.has(cell):
				continue
			for flank: int in range(4):
				for other: Variant in layout.rooms_at(frame, cell + Grid.OFFSETS[flank]):
					near[str(other)] = true
	near.erase("")
	var result: Array[String] = []
	result.assign(near.keys())
	return result

## Every room beside the rooms `found` or that a way out of them leads to: the rooms a frame shown again from the
## cache builds again for what Discovery mode found while it was hidden (show_frame()), over its frames. More than
## touched() names: a room's sides, fronts and props follow whether the room across is known whichever of
## the two shows the wall between them -- the street at the Prancing Pony's door gains the inn's barrel once the inn
## is entered, a room of a village's house the doorway to the room beside it; and the ground a room's soil skirt hangs
## to at a corner is the floor of the room on its diagonal once that is drawn (SoilSkirt.read_by()) -- and a window
## made afresh draws them so (tests/instance_cache_smoke.gd).
static func beside(map: MapCatalogue, found: Array[String]) -> Array[String]:
	var near: Dictionary[String, bool] = {}
	var layout: MapLayout = map.layout
	for id: String in found:
		if not map.rooms.has(id):
			continue
		for side: int in range(4):
			for other: String in layout.beside(id, side):
				near[other] = true
		for direction: String in map.exits_of(id):
			for other: String in ExitRule.of_room(map.rooms, id, direction):
				near[other] = true
		for other: String in BakedRooms.ids(map, id, "path_rooms"):
			near[other] = true
		# The rooms whose soil skirt and whose pieces' feet read its floor: on its diagonals too, and in its cell (R.3 P3).
		for other: String in SoilSkirt.read_by(layout, id):
			near[other] = true
	for other: String in spaces_beside(map, found):
		near[other] = true
	var result: Array[String] = []
	result.assign(near.keys())
	return result
