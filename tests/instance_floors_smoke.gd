# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

# Every room inside a local frame has a concrete floor terrain, except only an explicitly named no-floor kind with the words that justify
# it. In particular, a natural INDOORS place is classified from its name and exits in an instance exactly as in the world; the frame is a
# coordinate system, not evidence of paving (FIX.480). The census is over any map supplied, never a stored room list or count.
#
#   ./run.sh --headless --script tests/instance_floors_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")

## How far a body's sheet may stand from the floor of a room of water it draws (tools/lib/ground_seen.gd's WATER_OFF).
const WATER_OFF: float = 1.6

var failed: bool = false

func run() -> void:
	var result: LayoutPipeline.LayoutResult = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var tables: Dictionary = PlaceFloor.table(catalogue)
	var candidates: Dictionary = (tables["plain"] as Dictionary).duplicate()
	for id: Variant in (tables["open"] as Dictionary):
		if catalogue.open_skies.has(str(id)):
			candidates[id] = (tables["open"] as Dictionary)[id]
	var instance_rooms: int = 0
	var natural_floors: int = 0
	var built_spaces: int = 0
	var floorless: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) == MapLayout.WORLD:
			continue
		instance_rooms += 1
		var floor: String = PlaceFloor.terrain_of(catalogue, id, "")
		# All current MMapper terrains name solid ground or water. An open-air/no-floor terrain may be added only with a quoted reason
		# here and in the production rule; silently accepting an empty terrain would bring the missing-floor class back.
		if floor.is_empty():
			floorless.append("%s %s" % [id, catalogue.rooms[id].get("name", "")])
		if candidates.has(id):
			# FIX.653 (rule A', decided by Fable, 2026-11-26): a room of a building's space (a house, a tower, a keep) with a room
			# built by its name is built too; the space's family and its sibling's name are the evidence, not the frame.
			if PlaceFloor.built_space(catalogue, id):
				built_spaces += 1
				continue
			natural_floors += 1
			if PlaceFloor.natural_terrain(catalogue, id) != str(candidates[id]):
				floorless.append("%s %s (natural floor %s hidden by its frame)" % [id, catalogue.rooms[id].get("name", ""), candidates[id]])
	print("instance_floors_smoke: %d instance rooms, %d natural floors, %d built by their building's space, %d floorless %s" % [
		instance_rooms, natural_floors, built_spaces, floorless.size(), floorless.slice(0, 12)])
	check(instance_rooms > 0, "the map has instance rooms to check")
	check(floorless.is_empty(), "Every instance room has its floor terrain; no natural floor is hidden by its frame: %s" % [floorless.slice(0, 12)])
	check_land_under_floors(layout)
	check_water_rooms(catalogue, layout)
	end_test(1 if failed else 0)

## FIX.504: in a frame with a baked land (FrameLand), the land drawn with a storey shown never stands over the floor of a room of that storey:
## with each storey of each frame shown, the window's holes for its rooms (FrameLand.floors_of()) keep every point of the land in a
## room's rectangle under its floor. The census prints how many rooms the land would cover without them (the cut at the storey shown laid
## the land of a higher storey over an underground room under it: 116948 Beneath the Ruins). Over the bake loaded, never a stored list.
func check_land_under_floors(layout: MapLayout) -> void:
	var land: FrameLandFile = FrameLandFile.of(layout.catalogue())
	if not land.loaded:
		print("instance_floors_smoke: no frame_land.bin (%s), the land census skipped" % land.reason)
		return
	var per: int = int(land.header.get("per", 8))
	var frames: int = 0
	var rooms: int = 0
	var covered_without: int = 0
	var covered: Array[String] = []
	for name: Variant in (land.header.get("frames", {}) as Dictionary):
		var frame := StringName(str(name))
		var e: Dictionary = land.entry(frame)
		frames += 1
		var storeys: Array = e.get("storeys", [0, 0])
		for shown: int in range(int(storeys[0]), int(storeys[1]) + 1):
			var holes: Array[Dictionary] = []
			for id: String in SpaceRead.members_at(layout, frame, shown):
				if layout.frame_of(id) != frame:
					continue
				holes.append({"rect": SurroundMesh.window_rect(layout.rect_of(id), Vector3i.ZERO),
					"floor": RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y, "id": id})
			if holes.is_empty():
				continue
			var floors: Array = FrameLand.floors_of(holes)
			var bare: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown)
			var kept: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown, floors)
			var count: int = int(e["count"])
			var kinds: PackedByteArray = land.body.slice(int(e["offset"]) + 2 * count, int(e["offset"]) + 3 * count)
			for k: int in range(holes.size()):
				rooms += 1
				var top: float = float((floors[k] as Dictionary)["floor"])
				if highest_in(bare, kinds, e, per, holes[k]["rect"]) > top + 0.01:
					covered_without += 1
				var drawn: float = highest_in(kept, kinds, e, per, holes[k]["rect"])
				if drawn > top + 0.001:
					covered.append("%s %s (land %.2f over its floor)" % [frame, holes[k]["id"], drawn - top])
	print("instance_floors_smoke: frame land over %d frames, %d rooms; %d would be covered by the land without their floors, %d covered %s" % [
		frames, rooms, covered_without, covered.size(), covered.slice(0, 12)])
	check(covered.is_empty(), "No frame land stands over a drawn room's floor: %s" % [covered.slice(0, 12)])

## The highest drawn point (not rock) whose middle lies in window rectangle `rect`, -INF where none does.
func highest_in(heights: PackedFloat32Array, kinds: PackedByteArray, e: Dictionary, per: int, rect: Rect2) -> float:
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var step: float = Grid.SIZE / float(per)
	var west: float = FrameLand.window_x(e, per, Vector3i.ZERO, 0)
	var north: float = FrameLand.window_z(e, per, Vector3i.ZERO, 0)
	var most: float = -INF
	for j: int in range(maxi(ceili((rect.position.y - north) / step - 0.5), 0), mini(floori((rect.end.y - north) / step - 0.5), deep - 1) + 1):
		for i: int in range(maxi(ceili((rect.position.x - west) / step - 0.5), 0), mini(floori((rect.end.x - west) / step - 0.5), wide - 1) + 1):
			var k: int = j * wide + i
			if kinds[k] == FrameLandFile.ROCK or kinds[k] == FrameLandFile.SHELL:
				continue
			most = maxf(most, heights[k])
	return most

## FIX.519: in a frame with a baked land, a room of water is drawn with water and a floor: either its own (MapTerrain's floor and water) or,
## where FrameLandFile.sheet_room() hides those, its own body's sheet at its floor (the body counts it among its rooms; the sheet is the
## water's surface, FrameLand.BODY_LOOK, checked in tests/frame_land_made_up_smoke.gd). The census prints how many rooms the old rule
## (any body at the room's middle) left with neither: the land has one body a column, the lowest room's, and a flooded room under a
## pool or a river over a lower one lost its floor and water to it (13377 Flooded Channel, 21972 Fountain Stream). Over the bake loaded.
func check_water_rooms(catalogue: MapCatalogue, layout: MapLayout) -> void:
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if not land.loaded:
		return
	var water_rooms: int = 0
	var sheet_rooms: int = 0
	var lost_without: int = 0
	var wrong: Array[String] = []
	for id: String in catalogue.rooms:
		var frame: StringName = layout.frame_of(id)
		if frame == MapLayout.WORLD or not land.has_frame(frame) or catalogue.layout.ground.ground_type(id) < GroundKinds.TYPES["WATER"]:
			continue
		water_rooms += 1
		var rect: Rect2 = layout.rect_of(id)
		var body: Dictionary = land.body_at(frame, rect.position + rect.size * 0.5)
		var own: bool = (body.get("rooms", []) as Array).has(id)
		if not body.is_empty() and not own:
			lost_without += 1
		if not FrameLandFile.sheet_room(layout, id):
			continue
		sheet_rooms += 1
		var floor: float = RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y
		if not own or absf(float(body.get("level", 0.0)) - floor) > WATER_OFF:
			wrong.append("%s %s (body %s level %.2f, floor %.2f)" % [id, catalogue.rooms[id].get("name", ""), body.get("id", "-"),
				float(body.get("level", NAN)), floor])
	print("instance_floors_smoke: %d rooms of water in frames with a land, %d drawn by their body's sheet; %d would have neither floor nor water by the old rule, %d wrong %s" % [
		water_rooms, sheet_rooms, lost_without, wrong.size(), wrong.slice(0, 12)])
	check(wrong.is_empty(), "A room of water whose own floor the land hides stands in its own body, its sheet at its floor: %s" % [wrong.slice(0, 12)])
