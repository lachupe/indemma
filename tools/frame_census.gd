# ticket: FEAT.67
class_name FrameCensus
extends RefCounted

# The sides of rooms off the world's land (FEAT.67 P2.2, S3.4 step A: counting only, nothing drawn; a design input for step B, not a per-slice
# measure). For every room whose SidePieces.place_of() is "local" (a frame of its own: an instance, a hidden place, a legend's home, a
# miniature nested in one) or "small" (the world's frame, smaller than its cell) and every compass side, this counts, from the map alone:
#
#   closed / exits  "place|kind|drawer|class|terrain" -> sides. kind: portal, hidden, miniature (a miniature's room realised into an instance),
#                   or small. drawer: SidePieces.drawer_of(). class: aloft (RoomFacts.stands_aloft), ring (a palisaded settlement's ring), kit_cave,
#                   kit_building, kit_stone (FrameGeometry.cause_of()), else course.
#   stretches       closed sides with more than one room across them, by place|kind|class
#   faces           closed sides whose neighbour's floor is another height (GroundHeight.room_floor() differs by more than FACE), by place|kind and
#                   the step in metres (bands), "up" the room is the higher one
#   doors           sides (closed or exit) with MapPresentation.boundary() `door`, and exit sides in a kit wall (`ways_kit`), by place|kind|class
#   models          sides with a nested space's way-in model (MapLayout.side_door()), by frame, and the nested spaces by display per frame
#   storeys         per frame: rooms, lowest and highest storey, closed sides; and a histogram of frames by storey count
#   picks           capture rooms (the nature frames' water sides against land; rings; closed sides of miniature spaces): the sea shore, the ring palisade village and the miniature village the numbers suggest
#
# Called by tools/side_drawer_census.gd, which writes it as `frames`.

const FACE: float = 0.05
const EXAMPLES: int = 4
const SHORE_LAND: PackedStringArray = ["FOREST", "FIELD", "ROAD", "HILLS", "BRUSH", "MOUNTAINS"]
const WATER_KINDS: PackedStringArray = ["WATER", "SHALLOW", "UNDERWATER", "RAPIDS"]

static func frames(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var closed: Dictionary = {}
	var exits_count: Dictionary = {}
	var stretches: Dictionary = {}
	var faces: Dictionary = {}
	var doors: Dictionary = {}
	var ways_kit: Dictionary = {}
	var models: Dictionary = {"sides": {}, "by_frame": {}, "nested": {}}
	var per_frame: Dictionary = {}
	var shore: Dictionary = {}
	var rings: Dictionary = {}
	var villages: Dictionary = {}
	var rooms: Dictionary = {"local": 0, "small": 0}
	for id: String in catalogue.rooms:
		var place: String = SidePieces.place_of(catalogue, id)
		if place == "land":
			continue
		rooms[place] = int(rooms[place]) + 1
		var frame: String = str(layout.frame_of(id))
		var kind: String = _kind(layout, id, place)
		var storey: int = layout.storey_of(id)
		var row: Dictionary = per_frame.get(frame, {"rooms": 0, "low": storey, "high": storey, "closed": 0, "kind": kind})
		row["rooms"] = int(row["rooms"]) + 1
		row["low"] = mini(int(row["low"]), storey)
		row["high"] = maxi(int(row["high"]), storey)
		per_frame[frame] = row
		var terrain: String = str(catalogue.field(id, "terrain", ""))
		var exits: Dictionary = catalogue.exits_of(id)
		var floor_here: float = catalogue.layout.ground.room_floor(id)
		for side: int in range(Grid.SIDES.size()):
			var label: String = "%s:%s" % [id, Grid.SIDES[side]]
			var has_exit: bool = exits.has(Grid.SIDES[side])
			var drawer: String = SidePieces.drawer_of(catalogue, overlay, id, side)
			var cause: String = FrameGeometry.cause_of(catalogue, overlay, id, side)
			var klass: String = FrameGeometry.wall_of(catalogue, overlay, id, side)
			var key: String = "%s|%s|%s|%s|%s" % [place, kind, drawer, klass, terrain]
			var way: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
			var short: String = "%s|%s|%s" % [place, kind, klass]
			if not layout.side_door(id, side).is_empty():
				_bump(models["sides"], "%s|%s" % [place, kind])
				_bump(models["by_frame"], frame)
			if bool(way.get("door", false)):
				_bump(doors, short + ("|exit" if has_exit else "|closed"))
			if has_exit:
				_bump(exits_count, key)
				if not cause.is_empty():
					_bump(ways_kit, "%s|%s|%s" % [place, kind, drawer])
				continue
			_bump(closed, key)
			row["closed"] = int(row["closed"]) + 1
			if klass == "ring":
				_example(rings, frame, label)
			var across: Array = layout.beside(id, side)
			if across.size() > 1:
				_bump(stretches, short)
			if terrain in WATER_KINDS and place == "local":
				for other: Variant in across:
					if str(catalogue.field(str(other), "terrain", "")) in SHORE_LAND:
						_example(shore, frame, label)
						break
			if place == "small" and layout.miniature_space(layout.space_of(id)):
				_bump(villages, str(layout.space_of(id)))
			for other: Variant in across:
				var step: float = floor_here - layout.ground.room_floor(str(other))
				if absf(step) > FACE:
					_bump(faces, "%s|%s|%s|%s" % [place, kind, "up" if step > 0.0 else "down", _band(absf(step))])
					break
	var histogram: Dictionary = {}
	for frame: String in per_frame:
		var row: Dictionary = per_frame[frame]
		_bump(histogram, str(int(row["high"]) - int(row["low"]) + 1))
	for space: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[space]
		var parent: String = str(record.get("parent", MapLayout.WORLD))
		_bump(models["nested"], "%s|%s" % [parent, str(record.get("display", ""))])
	var fixed: Dictionary = {}
	for room: String in ["111483", "1589"]:
		if catalogue.rooms.has(room):
			var frame_id: String = str(layout.frame_of(room))
			fixed[room] = {"frame": frame_id, "place": SidePieces.place_of(catalogue, room), "storeys": per_frame.get(frame_id, {})}
	return {"rooms": rooms, "fixed_captures": fixed, "closed": closed, "exits": exits_count, "stretches": stretches, "faces": faces, "doors": doors,
		"ways_kit": ways_kit, "models": models, "storeys": {"frames": per_frame, "frames_by_storey_count": histogram},
		"picks": {"shore": _top(shore), "ring": _top(rings), "miniature_village": _top_count(villages, catalogue, layout)}}

## portal, hidden (the frame's display), miniature (a miniature's room realised into a frame), or small.
static func _kind(layout: MapLayout, id: String, place: String) -> String:
	if place == "small":
		return "small"
	if layout.space_of(id) != layout.frame_of(id) and layout.miniature_space(layout.space_of(id)):
		return "miniature"
	return str(layout.space(layout.frame_of(id)).get("display", "portal"))

static func _band(step: float) -> String:
	if step < 0.5:
		return "under 0.5"
	if step < 1.5:
		return "0.5 to 1.5"
	return "1.5 up" if step < Grid.LEVEL_HEIGHT - 0.1 else "a storey up"

static func _bump(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1

static func _example(table: Dictionary, frame: String, label: String) -> void:
	var row: Dictionary = table.get(frame, {"count": 0, "examples": []})
	row["count"] = int(row["count"]) + 1
	if (row["examples"] as Array).size() < EXAMPLES:
		(row["examples"] as Array).append(label)
	table[frame] = row

## The five frames with the most sides of a table of _example().
static func _top(table: Dictionary) -> Array:
	var names: Array = table.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return int((table[a] as Dictionary)["count"]) > int((table[b] as Dictionary)["count"]))
	var out: Array = []
	for name: Variant in names.slice(0, 5):
		out.append({"frame": name, "count": table[name]["count"], "examples": table[name]["examples"]})
	return out

## The five miniature spaces (small rooms' spaces) with the most closed sides, each with its member count and a first room.
static func _top_count(table: Dictionary, catalogue: MapCatalogue, layout: MapLayout) -> Array:
	var names: Array = table.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(table[a]) > int(table[b]))
	var out: Array = []
	for name: Variant in names.slice(0, 5):
		var members: Array = layout.space(StringName(name)).get("members", [])
		out.append({"space": name, "closed_sides": table[name], "members": members.size(), "first": str(members[0]) if not members.is_empty() else ""})
	return out

static func lines(block: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var rooms: Dictionary = block["rooms"]
	out.append("frames: rooms local %d, small %d" % [rooms["local"], rooms["small"]])
	var by_class: Dictionary = {}
	for key: String in block["closed"]:
		var parts: PackedStringArray = key.split("|")
		for name: String in ["%s %s %s" % [parts[0], parts[1], parts[3]], "%s %s" % [parts[0], parts[3]]]:
			by_class[name] = int(by_class.get(name, 0)) + int((block["closed"] as Dictionary)[key])
	var keys: Array = by_class.keys()
	keys.sort()
	for key: String in keys:
		out.append("  closed %-32s %d" % [key, by_class[key]])
	out.append("  stretches %s" % [block["stretches"]])
	out.append("  doors %s" % [block["doors"]])
	out.append("  ways_kit %s" % [block["ways_kit"]])
	out.append("  models sides %s" % [(block["models"] as Dictionary)["sides"]])
	out.append("  frames by storey count %s" % [(block["storeys"] as Dictionary)["frames_by_storey_count"]])
	out.append("  picks %s" % [block["picks"]])
	return out
