class_name FrameGeometry
extends RefCounted
## The rooms of every local frame as the game lays them out (FEAT.67 P2.2 S3.4 step B): what bake/side_pieces/side_frames.py composes and lays a frame's
## sides from, each frame in its own coordinates. The edge bake (bake/steps/bake_edges.gd) writes of() as `frames` in data/world/edges.json.gz,
## so a new frame shape needs a bake, not a found.json refresh (the user, 2026-11-08, S3.4 Q3). The client never reads it.
##
## A local frame is an instance, a hidden place, a legend's home or a space entered up or down (MapLayout.frame_of() not WORLD); a miniature's
## rooms are rooms of the frame they are realised into. Inside a frame the window draws the frame's rooms as its own (RectIndex.room_transform()
## with active == frame): a room's rectangle in cells (a cell c spans [c - 0.5, c + 0.5)), its storey Grid.LEVEL_HEIGHT apart, its floor off
## the storey's level (GroundHeight.room_floor(): the frame has no land, so the spaces' solve raising or sinking it).

## The wall a side of a room has, as RoomSides.build_side() would build it (wall_of()): the land's course where none of these holds.
const COURSE: String = "course"

## Every local frame: {frame id: {"kind": the frame's display (portal, hidden, legendhome, ...), "vessel": true for a ship's frame (SpaceRead.is_ship(),
## bake/side_pieces/frame_land.py lays it no land), "rooms": {room id: [west, south, width,
## height, storey, floor, scale, walls, sky, terrain, water, opens]}, "models": models_of()}}. west/south/width/height the room's rectangle in cells of the frame (MapLayout.rect_of()), floor in
## units off the storey's level, walls one letter per side in Grid.SIDES order ("-" course, "k" a kit's, "a" up a tree, "r" a palisade ring:
## wall_of()), the sides bake/side_pieces/side_frames.py lays only where the letter is "-". FEAT.231 A, what bake/side_pieces/frame_land.py lays a frame's land and
## water from: sky SkyRule.on().sky() (open, roofed, underground: an underground room stays in the surround's rock), terrain the map's, water
## "" for a room that is not water (Vocab "water": WATER, RAPIDS, SHALLOW), else its kind by its words alone (water_words(): river, lake,
## sea; the edge bake marks it WaterRooms.POOL, WaterRooms.mark_pools(), where the room's own floor draws it as a lone pool or creek's run:
## no body of the frame's land, MAPEDIT.799), and opens "<dir>:<room>" the world's room of water it opens on (world_water()), "" none: the side pass gives the body
## the world water's kind there (water.json, the sea mask), and the words decide only where there is none.
static func of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var out: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var frame: StringName = layout.frame_of(id)
		if frame == MapLayout.WORLD:
			continue
		var key: String = str(frame)
		if not out.has(key):
			out[key] = {"kind": str(layout.space(frame).get("display", "portal")), "rooms": {}}
			if SpaceRead.is_ship(layout, frame):
				out[key]["vessel"] = true
		var rect: Rect2 = layout.rect_of(id)
		var walls: String = ""
		for side: int in range(Grid.SIDES.size()):
			walls += LETTER.get(wall_of(catalogue, overlay, id, side), "k")
		(out[key]["rooms"] as Dictionary)[id] = [snappedf(rect.position.x, 0.001), snappedf(rect.position.y, 0.001), snappedf(rect.size.x, 0.001),
			snappedf(rect.size.y, 0.001), layout.storey_of(id), snappedf(layout.ground.room_floor(id), 0.001), snappedf(layout.scale_of(id), 0.001), walls,
			SkyRule.on(catalogue, overlay).sky(id), str(catalogue.field(id, "terrain", "")), water_kind(catalogue, id), world_water(catalogue, id)]
	for key: String in out:
		out[key]["models"] = models_of(layout, (out[key]["rooms"] as Dictionary).keys())
		var ring_rows: Array = rings_of(catalogue, overlay, StringName(key), out[key]["rooms"])
		if not ring_rows.is_empty():
			out[key]["rings"] = ring_rows
	return out

## The palisade rings of frame `frame` (a palisaded settlement entered as an instance, Settlements.ring_inside(): FEAT.200/201), one a storey
## of its rooms `rooms` (of()'s rows): [{"storey", "rect": [west, south, width, height] in the frame's cells, "gate": the ring's side the front
## way comes in on ("" none), "at": [x, y] of the room it comes into, "key": Settlements.ring_key(), "floor": the lowest floor of the storey's
## rooms (off the storey's level), "gate_model": {path, width, height, depth} (SettleRead.ring_gate_model())}]: bake/side_pieces/side_frames.py
## city_ring.lay() lays the palisade run, its corners and the gate, the ring PalisadeRing.inside() stood (gone), so SideDraw is its one drawer.
static func rings_of(catalogue: MapCatalogue, overlay: MapOverlay, frame: StringName, rooms: Dictionary) -> Array:
	var storeys: Dictionary = {}
	for id: Variant in rooms:
		storeys[int((rooms[id] as Array)[4])] = minf(float(storeys.get(int((rooms[id] as Array)[4]), INF)), float((rooms[id] as Array)[5]))
	var found: Array = []
	var levels: Array = storeys.keys()
	levels.sort()
	for storey: int in levels:
		var ring: Dictionary = Settlements.ring_inside(catalogue, overlay, catalogue.layout, frame, storey)
		if ring.is_empty():
			continue
		var rect: Rect2 = ring["rect"]
		var at: Vector2 = ring["at"]
		var model: Dictionary = SettleRead.ring_gate_model(Settlements.settlement_culture(catalogue, overlay, frame), Settlements.ring_gate(catalogue, frame))
		found.append({"storey": storey, "rect": [snappedf(rect.position.x, 0.001), snappedf(rect.position.y, 0.001), snappedf(rect.size.x, 0.001),
			snappedf(rect.size.y, 0.001)], "gate": ring["gate"], "at": [snappedf(at.x, 0.001), snappedf(at.y, 0.001)],
			"key": Settlements.ring_key(frame, str(ring["room"]), storey), "floor": snappedf(float(storeys[storey]), 0.001),
			"gate_model": {"path": str(model["path"]).trim_prefix("res://assets/").trim_suffix(".glb"), "width": model["width"],
				"height": model["height"], "depth": model["depth"]}})
	return found

## The faces ("room:dir", sorted) of rooms `ids` a way-in model stands on (FIX.381: a Portal of look "model", MapLayout.portals_from(), what
## LocalSpaces draws: a cave mouth, a hut, a tower), so that bake/side_pieces/side_frames.py lays no mouth, frame or doorway of its own under one: the
## model is the frame and holds its leaf (side_bodies.model_of(); found.json's portals name only the world's).
static func models_of(layout: MapLayout, ids: Array) -> Array[String]:
	var found: Array[String] = []
	for id: Variant in ids:
		for portal: Dictionary in layout.portals_from(str(id)):
			if str(portal.get("look", "")) == "model" and Grid.SIDES.has(str(portal.get("dir", ""))):
				found.append("%s:%s" % [str(id), str(portal["dir"])])
	found.sort()
	return found

## The rooms of the world's frame the game draws off their MMapper cell (a hand's or a rule's position, a rectangle of its own, a miniature's
## room realised into the world): {room id: [west, south, width, height, storey, scale]} in cells as of() writes a frame's room (FIX.411; scale
## MapLayout.scale_of(), what the room's contents are drawn at: FEAT.210, the bake lays a smaller room's sides at it). With of(),
## the one answer to where a room is drawn: bake/coarse_bodies.load_world() lays a world room's sides there, and a room no frame of of() holds
## stands on the world's land (bake/inputs/spaces.py land_floors()).
static func world_moved(catalogue: MapCatalogue) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var out: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var rect: Rect2 = layout.rect_of(id)
		var storey: int = layout.storey_of(id)
		var p: Array = layout.rooms[id]["map_position_enu"]
		var scale: float = layout.scale_of(id)
		if storey == int(p[2]) and rect.is_equal_approx(Rect2(float(p[0]) - 0.5, float(p[1]) - 0.5, 1.0, 1.0)) and scale >= 1.0 - MapLayout.RECT_EPSILON:
			continue
		out[id] = [snappedf(rect.position.x, 0.001), snappedf(rect.position.y, 0.001), snappedf(rect.size.x, 0.001), snappedf(rect.size.y, 0.001), storey,
			snappedf(minf(scale, 1.0), 0.001)]
	return out

const LETTER: Dictionary = {COURSE: "-", "aloft": "a", "ring": "r"}

## The ways a frame's room of water may open on the world's water by (world_water()).
const WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

## The index of a row's `water` in of()'s rows.
const ROW_WATER: int = 10

## A frame room's water kind by its words alone (of()'s `water`): "" for a room that is not water (Vocab "water"), else water_words().
static func water_kind(catalogue: MapCatalogue, id: String) -> String:
	var terrain: String = str(catalogue.field(id, "terrain", ""))
	if not terrain in Vocab.terrain("water"):
		return ""
	if terrain == "RAPIDS":
		return "river"
	return water_words(str((catalogue.rooms[id] as Dictionary).get("name", "")), str(catalogue.field(id, "description", "")))

## The kind of a room of water by its name and words, for a frame room that opens on no world water (FEAT.231: the world's water decides
## where there is one). Inland words come before the sea's, so a harbour on a river is the river's (Empty Harbour, 99151, was read as sea):
## a pond's word in the name is a lake, an inland water's name a river; then the words: a pond's a lake, an inland water's a river, the sea's
## or waves the sea; still water with no words a lake.
static func water_words(name: String, words: String) -> String:
	var pond: RegEx = WordLists.rx("ground_edges.POND_WORDS")
	if pond.search(name.to_lower()) != null:
		return "lake"
	if WordLists.rx("sea_level.INLAND_NAMES").search(name) != null:
		return "river"
	var text: String = name + " " + words
	if WordLists.rx("sea_level.INLAND_WORDS").search(text) != null:
		return "lake" if pond.search(text.to_lower()) != null else "river"
	if WordLists.rx("sea_level.SEA_WORDS").search(text) != null or WordLists.rx("sea_level.WAVE_WORDS").search(text) != null:
		return "sea"
	return "lake"

## The world's room of water a frame room of water opens on (of()'s `opens`): "<way>:<room>" of the first way of WAYS with an exit to a room of
## the world's frame (MapLayout.WORLD) whose terrain is water (Vocab "water_and_under"), the lowest room id of that way; "" for none, or for a
## room that is not water.
static func world_water(catalogue: MapCatalogue, id: String) -> String:
	if water_kind(catalogue, id).is_empty():
		return ""
	var wet: Array[String] = Vocab.terrain("water_and_under")
	for way: String in WAYS:
		var found: Array[String] = []
		for other: String in ExitRule.of_room(catalogue.rooms, id, way):
			if catalogue.layout.frame_of(other) == MapLayout.WORLD and str(catalogue.field(other, "terrain", "")) in wet:
				found.append(other)
		if not found.is_empty():
			found.sort_custom(func(a: String, b: String) -> bool: return a.to_int() < b.to_int())
			return "%s:%s" % [way, found[0]]
	return ""

## The wall room `id`'s side `side` has, from the map alone: "aloft" (the room is up a tree: its canopy), "ring" (a palisaded settlement's ring),
## "kit_cave", "kit_building", "kit_stone" (a kit walls it: cause_of()), else COURSE (the land's course: a hedge, a wood's edge, rocks).
static func wall_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	if RoomFacts.canopy_of(catalogue, overlay, id) != RoomFacts.CANOPY_NONE:
		return "aloft"   # the one canopy rule (FIX.411): bake/side_pieces/side_frames.py lays its leaves at the platform (S3.4 D2b)
	if Settlements.palisade_ring(catalogue, overlay, id, side) or Settlements.palisade_inner(catalogue, overlay, id, side):
		return "ring"
	var cause: String = cause_of(catalogue, overlay, id, side)
	return COURSE if cause.is_empty() else "kit_" + cause

## The cause of the kit wall on room `id`'s side `side`, "" where none stands (kind "none", or no kit available):
##   cave      MapPresentation.cave_masonry() names a family (rock a cave kit builds, a town's natural ground)
##   building  dressed stone (kind "stone", or "rock" in an indoor room with no face) of a room that is indoors (MapPresentation.is_indoor)
##   stone     the same of a room that is not indoors (a field's stone side, a ruin, a garden wall)
static func cause_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var kind: String = str(MapPresentation.boundary(catalogue, overlay, id, side).get("kind", "none"))
	if kind == "none":
		return ""
	var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side)
	if not family.is_empty():
		return "cave" if WallKits.available(family) else ""
	var indoors: bool = MapPresentation.is_indoor(catalogue, overlay, id)
	if kind == "stone" or kind == "rock" and indoors:
		var masonry: String = str(overlay.resolve(catalogue, id).get("masonry", CaveRule.default_family(str(catalogue.field(id, "terrain", "")))))
		if WallKits.available(masonry):
			return "building" if indoors else "stone"
	return ""

## Marks, in FrameGeometry.of()'s `frames`, the `water` of every room of water whose own floor draws it as a lone pool or a creek's run
## (floor_pool()) POOL: bake/side_pieces/frame_land.py makes no body of such a row (the edge bake, bake/steps/bake_edges.gd, calls it on its frames).
static func mark_pools(catalogue: MapCatalogue, overlay: MapOverlay, frames: Dictionary) -> void:
	for key: String in frames:
		var rows: Dictionary = frames[key]["rooms"]
		for id: String in rows:
			var row: Array = rows[id]
			if str(row[ROW_WATER]).is_empty():
				continue
			if WaterRooms.floor_pool(catalogue, overlay, id, GroundEdges.cell_grounds(catalogue, overlay, id)) != Vector4.ZERO:
				row[ROW_WATER] = WaterRooms.POOL
