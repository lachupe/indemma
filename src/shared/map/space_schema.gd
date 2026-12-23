class_name SpaceSchema
extends RefCounted


const SCHEMA: int = OverlaySchema.SCHEMA
const IDS: String = "res://data/overlays/space_ids.json"
const INSTANCE: String = "instance"
const ACCEPTED: String = "accepted"
const DISPLAYS: Dictionary[String, String] = {
	"portal": INSTANCE, "miniature": "miniature", "hidden": "hidden", "group": "group", "legendhome": INSTANCE,
}
const LOOK_NONE: String = "none"
const LOOK_DOOR: String = "door"
const LOOK_MODEL: String = "model"
const UNITS: float = Grid.SIZE
const MAIN_WAY: String = "front"
const OFFSET: String = "offset"


static func hand_picks_rooms(entry: Variant) -> bool:
	return entry is Dictionary and ((entry as Dictionary).has("rule") or (entry as Dictionary).has("rooms"))

static func catalogue_targets(catalogue: MapCatalogue) -> Callable:
	return func(room: String, direction: String) -> Array:
		return ExitRule.of_room(catalogue.rooms, room, direction) if catalogue != null and catalogue.rooms.has(room) else []

static func catalogue_cells(catalogue: MapCatalogue) -> Callable:
	return func(room: String) -> Variant:
		if catalogue == null or not catalogue.rooms.has(room):
			return null
		var p: Array = catalogue.rooms[room]["map_position_enu"]
		return Vector3i(int(p[0]), int(p[1]), int(p[2]))

static func reframe(entry: Dictionary, frame: Dictionary, targets: Callable, cell_of: Callable) -> Dictionary:
	var inside: String = SpaceIds.room_inside(entry, targets, cell_of)
	entry["frame"] = frame
	entry.erase("into")
	if not inside.is_empty() and SpaceIds.room_inside(entry, targets, cell_of) != inside:
		entry["into"] = inside
	return entry

static func front_said(entry: Dictionary) -> Dictionary:
	if not entry.get("portals") is Dictionary:
		return {}
	var portals: Dictionary = entry["portals"]
	var said: Variant = portals.get(str(entry["front"])) if entry.get("front") is String and not str(entry["front"]).is_empty() else null
	var main: Variant = portals.get(MAIN_WAY)
	if not main is Dictionary:
		return said if said is Dictionary else {}
	if not said is Dictionary:
		return main
	var both: Dictionary = (said as Dictionary).duplicate()
	both.merge(main, true)
	return both

static func said_display(entry: Dictionary) -> String:
	if str(front_said(entry).get("look", "")) == LOOK_DOOR:
		return LEGEND_HOME
	if not entry.has("display"):
		return ""
	return said_word(str(entry["display"]))

static func said_word(file_word: String) -> String:
	for layout_word: String in DISPLAYS:
		if DISPLAYS[layout_word] == file_word:
			return layout_word
	return file_word

static func says_display(entry: Dictionary) -> bool:
	return entry.has("display") or str(front_said(entry).get("look", "")) == LOOK_DOOR

static func written_display(display: String) -> String:
	return DISPLAYS.get(display, display)

static func said_fit(entry: Dictionary) -> Dictionary:
	var portal: Dictionary = front_said(entry)
	var fit: Dictionary = {}
	if portal.get("at") is Array:
		fit["cell_at"] = (portal["at"] as Array).duplicate()
	if portal.get(OFFSET) is Array:
		fit["at"] = (portal[OFFSET] as Array).duplicate()
	if portal.get("size") is Array:
		fit["size"] = [float(portal["size"][0]) * UNITS, float(portal["size"][1]) * UNITS]
	if portal.has("facing"):
		fit["facing"] = portal["facing"]
	if bool(portal.get("own", false)):
		fit["own"] = true
	if bool(portal.get("claim", false)):
		fit["claim"] = true
	return fit

static func said_nothing_outside(entry: Dictionary) -> bool:
	return str(front_said(entry).get("look", "")) == LOOK_NONE

static func said_stands(entry: Dictionary) -> bool:
	return str(front_said(entry).get("stands", "")) == "room"

static func said_ways(entry: Dictionary) -> Array:
	var ways: Array = []
	if not entry.get("portals") is Dictionary:
		return ways
	var portals: Dictionary = entry["portals"]
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	var keys: Array = portals.keys()
	keys.sort()
	for key: Variant in keys:
		if str(key) == front or str(key) == MAIN_WAY or not portals[key] is Dictionary:
			continue
		var portal: Dictionary = portals[key]
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		var said: Dictionary = {"room": way[0], "side": way[1]}
		var drawn: bool = portal.has("icon") or portal.has("model")
		var look: String = str(portal.get("look", LOOK_MODEL if drawn else LOOK_NONE))
		var placed: bool = portal.has("at") or portal.has("facing")
		if look == LOOK_MODEL and not drawn:
			said["display"] = "portal"
		elif look == LOOK_NONE and (drawn or (placed and portal.has("look"))):
			said["display"] = "plain"
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["sized", "size"], ["sized_front", "front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"], ["stands", "stands"]]:
			if portal.has(pair[0]):
				said[pair[1]] = portal[pair[0]]
		ways.append(said)
	return ways

static func move_front(entry: Dictionary, key: String, into: String) -> void:
	var was: String = str(entry["front"]) if entry.get("front") is String else MAIN_WAY
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	var front_portal: Variant = portals.get(was)
	portals.erase(was)
	portals.erase(key)
	if front_portal is Dictionary and not (front_portal as Dictionary).is_empty() and not key.is_empty():
		portals[key] = front_portal
	if key.is_empty():
		entry.erase("front")
	else:
		entry["front"] = key
	if into.is_empty():
		entry.erase("into")
	else:
		entry["into"] = into
	if portals.is_empty():
		entry.erase("portals")
	else:
		entry["portals"] = portals

static func portal_said(entry: Dictionary, key: String) -> Dictionary:
	var portals: Variant = entry.get("portals")
	var said: Variant = (portals as Dictionary).get(key) if portals is Dictionary else null
	return (said as Dictionary).duplicate(true) if said is Dictionary else {}

static func put_portal(entry: Dictionary, key: String, portal: Dictionary) -> void:
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	if portal.is_empty():
		portals.erase(key)
	else:
		portals[key] = portal
	if portals.is_empty():
		entry.erase("portals")
	else:
		entry["portals"] = portals


static func file_from_v4(candidate: Dictionary) -> String:
	candidate["schema"] = OverlaySchema.SCHEMA
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary:
		for id: Variant in spaces:
			if not spaces[id] is Dictionary:
				return "Overlay entry spaces/%s must be an object" % id
	return ""

static func file_to_v4(candidate: Dictionary, catalogue: MapCatalogue = null) -> String:
	candidate["schema"] = OverlaySchema.SCHEMA
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary and catalogue != null and catalogue.layout != null:
		var layout: MapLayout = catalogue.layout
		for id: Variant in spaces:
			var entry: Variant = spaces[id]
			if not entry is Dictionary or not (entry as Dictionary).get("portals") is Dictionary:
				continue
			for key: Variant in entry["portals"]:
				var portal: Variant = entry["portals"][key]
				if not portal is Dictionary or not (portal as Dictionary).get(OFFSET) is Array:
					continue
				var room: String = MapLayout.resolve_key(layout, SpaceIds.way_of(str(key))[0]) if str(key) != MAIN_WAY \
					else str(layout.front_way(StringName(SpaceIds.bound_space_id(str(id), catalogue))).get("room", ""))
				if room.is_empty() or not layout.rooms.has(room):
					continue
				var offset: Array = portal[OFFSET]
				var centre: Vector2 = layout.centre_of(room) + Vector2(float(offset[0]), float(offset[1])) / UNITS
				portal["at"] = [snappedf(centre.x, 0.0001), snappedf(centre.y, 0.0001)]
				(portal as Dictionary).erase(OFFSET)
	return ""


static func place_frame(entry: Dictionary) -> String:
	var local: Variant = entry.get("local")
	if local is Dictionary and (local as Dictionary).has("at"):
		return str((local as Dictionary).get("space", ""))
	return ""

static func size_frame(entry: Dictionary) -> String:
	var size: Variant = entry.get("size")
	if not size is Dictionary or str((size as Dictionary).get("in", "")) != "local":
		return ""
	var local: Variant = entry.get("local")
	return str((local as Dictionary).get("space", "")) if local is Dictionary else ""

static func place_in(entry: Dictionary, frame: String) -> Dictionary:
	if frame.is_empty():
		return (entry["position"] as Dictionary).duplicate(true) if entry.get("position") is Dictionary else {}
	var local: Variant = entry.get("local")
	if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame or not (local as Dictionary).has("at"):
		return {}
	var line: Dictionary = (local as Dictionary).duplicate(true)
	line.erase("space")
	return line

static func place_of(entry: Dictionary) -> Array:
	var frame: String = place_frame(entry)
	var line: Dictionary = place_in(entry, frame)
	if frame.is_empty() and line.is_empty():
		return ["", {}]
	return [frame, line]

static func put_place(entry: Dictionary, frame: String, line: Dictionary) -> void:
	if frame.is_empty():
		if line.is_empty():
			entry.erase("position")
		else:
			entry["position"] = line.duplicate(true)
		return
	if line.is_empty():
		if place_frame(entry) == frame:
			drop_local_place(entry)
		return
	var local: Dictionary = {"space": frame}
	local.merge(line.duplicate(true), true)
	local.erase("frame")
	entry["local"] = local
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local" and size_frame(entry) != frame:
		entry.erase("size")

static func drop_world_lines(entry: Dictionary) -> void:
	entry.erase("position")
	if entry.get("size") is Dictionary and size_frame(entry).is_empty():
		entry.erase("size")

static func put_size(entry: Dictionary, frame: String, line: Dictionary) -> void:
	if line.is_empty():
		entry.erase("size")
		var local: Variant = entry.get("local")
		if local is Dictionary and not (local as Dictionary).has("at"):
			entry.erase("local")
		return
	var size: Dictionary = line.duplicate(true)
	size.erase("frame")
	size.erase("in")
	if not frame.is_empty():
		size["in"] = "local"
		var local: Variant = entry.get("local")
		if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame:
			entry["local"] = {"space": frame}
	elif entry.get("local") is Dictionary and not (entry["local"] as Dictionary).has("at"):
		entry.erase("local")
	entry["size"] = size

static func drop_local_place(entry: Dictionary) -> void:
	var local: Variant = entry.get("local")
	if not local is Dictionary:
		return
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local":
		entry["local"] = {"space": str((local as Dictionary).get("space", ""))}
	else:
		entry.erase("local")

static func repoint_room(entry: Dictionary, from: String, to: String) -> bool:
	var local: Variant = entry.get("local")
	if from.is_empty() or not local is Dictionary or str((local as Dictionary).get("space", "")) != from:
		return false
	if to.is_empty():
		var place: Dictionary = place_in(entry, from)
		var size: Variant = entry.get("size")
		var sized: bool = size is Dictionary and str((size as Dictionary).get("in", "")) == "local"
		entry.erase("local")
		if not place.is_empty():
			entry["position"] = place
		if sized:
			(entry["size"] as Dictionary).erase("in")
	else:
		local["space"] = to
	return true

static func lay_room_over(under: Dictionary, patch: Dictionary) -> Dictionary:
	var over: Dictionary = patch.duplicate(true)
	if over.get("local") is Dictionary and under.get("local") is Dictionary:
		if str((over["local"] as Dictionary).get("space", "")) == str((under["local"] as Dictionary).get("space", "")):
			if not (over["local"] as Dictionary).has("at"):
				over["local"] = (under["local"] as Dictionary).duplicate(true)
		elif not over.has("size") and under.get("size") is Dictionary and str((under["size"] as Dictionary).get("in", "")) == "local":
			under.erase("size")
	return over


static func spaces_from_v3(candidate: Dictionary) -> Array[String]:
	var warnings: Array[String] = []
	var spaces: Variant = candidate.get("spaces", {})
	if not spaces is Dictionary:
		return warnings
	for id: Variant in spaces:
		if not spaces[id] is Dictionary:
			continue
		var record: Dictionary = (spaces[id] as Dictionary).duplicate(true)
		if record.has("outsides"):
			var ways: Array = record.get("entrances", []) if record.get("entrances") is Array else []
			if record["outsides"] is Array:
				ways.append_array(record["outsides"])
			record["entrances"] = ways
			record.erase("outsides")
		var anchor: Dictionary = record["anchor"] if record.get("anchor") is Dictionary else {}
		var front: String = ""
		if not anchor.is_empty():
			if str(anchor.get("room", "")).is_empty() or str(anchor.get("side", "")).is_empty():
				warnings.append("Space %s: its anchor %s names no room or no side, left out" % [id, anchor])
			else:
				front = SpaceIds.way_key(str(anchor["room"]), str(anchor["side"]))
		for entrance: Variant in record.get("entrances", []):
			if entrance is Dictionary and (entrance as Dictionary).has("footprint"):
				warnings.append("Space %s: the footprint of its way in at %s %s is left out" % [id, entrance.get("room", ""), entrance.get("side", "")])
				(entrance as Dictionary).erase("footprint")
		var converted: Dictionary = space_to_v4(record, front if not front.is_empty() else MAIN_WAY)
		var out: Dictionary = converted["record"]
		if anchor.get("to") is String and not front.is_empty():
			out["into"] = anchor["to"]
		if not str(converted["problem"]).is_empty():
			warnings.append("Space %s: %s" % [id, converted["problem"]])
		spaces[id] = out
	return warnings

static func space_to_v4(record: Dictionary, front: String) -> Dictionary:
	var out: Dictionary = {}
	var portals: Dictionary = (record["portals"] as Dictionary).duplicate(true) if record.get("portals") is Dictionary else {}
	var front_portal: Dictionary = (portals.get(front, {}) as Dictionary).duplicate(true) if portals.get(front) is Dictionary else {}
	var problem: String = ""
	for field: Variant in record:
		match str(field):
			"anchor", "entrances", "footprint", "outside", "stands", "portals":
				pass
			"display":
				var display: String = str(record[field])
				if display == "portal":
					out["display"] = INSTANCE
				elif display == LEGEND_HOME:
					out["display"] = INSTANCE
					front_portal["look"] = LOOK_DOOR
				else:
					out["display"] = record[field]
			_:
				out[field] = record[field] if not record[field] is Dictionary and not record[field] is Array else record[field].duplicate(true)
	var footprint: Dictionary = record.get("footprint", {}) if record.get("footprint") is Dictionary else {}
	if footprint.has("at"):
		front_portal[OFFSET] = (footprint["at"] as Array).duplicate()
	if footprint.has("size"):
		front_portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
	if footprint.has("facing"):
		front_portal["facing"] = footprint["facing"]
	if bool(footprint.get("own", false)):
		front_portal["own"] = true
	if str(record.get("outside", "")) == "none":
		front_portal["look"] = LOOK_NONE
	if str(record.get("stands", "")) == "anchor":
		front_portal["stands"] = "room"
	for entrance: Variant in record.get("entrances", []):
		if not entrance is Dictionary:
			continue
		var said: Dictionary = entrance
		var display: String = OverlaySchema.entrance_display(said)
		var portal: Dictionary = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["size", "sized"], ["front", "sized_front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"]]:
			if said.has(pair[0]):
				portal[pair[1]] = said[pair[0]]
		portals[SpaceIds.way_key(str(said.get("room", "")), str(said.get("side", "")))] = portal
	if not front.is_empty() and front != MAIN_WAY:
		out["front"] = front
	if not front_portal.is_empty():
		portals[front] = front_portal
	if not portals.is_empty():
		out["portals"] = portals
	return {"record": out, "problem": problem}

static func rooms_from_v3(candidate: Dictionary) -> Array[String]:
	var warnings: Array[String] = []
	var rooms: Variant = candidate.get("rooms", {})
	if not rooms is Dictionary:
		return warnings
	for key: Variant in rooms:
		if not rooms[key] is Dictionary:
			continue
		var converted: Dictionary = room_from_v3(rooms[key])
		if not str(converted["problem"]).is_empty():
			warnings.append("Room %s: %s" % [key, converted["problem"]])
		rooms[key] = converted["entry"]
	return warnings

static func room_from_v3(entry: Dictionary) -> Dictionary:
	var out: Dictionary = entry.duplicate(true)
	var problem: String = ""
	var position: Variant = out.get("position")
	if position is Dictionary:
		var frame: String = str((position as Dictionary).get("frame", ""))
		(position as Dictionary).erase("frame")
		if not frame.is_empty():
			var local: Dictionary = {"space": frame}
			local.merge(position)
			out["local"] = local
			out.erase("position")
	var size: Variant = out.get("size")
	if size is Dictionary:
		var frame: String = str((size as Dictionary).get("frame", ""))
		(size as Dictionary).erase("frame")
		if not frame.is_empty():
			size["in"] = "local"
			if not out.get("local") is Dictionary:
				out["local"] = {"space": frame}
			elif str((out["local"] as Dictionary).get("space", "")) != frame:
				problem = "a size in %s and a place in %s" % [frame, (out["local"] as Dictionary).get("space", "")]
				(size as Dictionary).erase("in")
				out.erase("size")
	return {"entry": out, "problem": problem}


static func table() -> Dictionary:
	var parsed: Variant = JsonFile.cached(IDS)
	return parsed["ids"] if parsed is Dictionary and (parsed as Dictionary).get("ids") is Dictionary else {}

static func number_of(layout: MapLayout, id: String) -> int:
	if layout == null:
		return -1
	var said: Variant = (layout.space(StringName(id)).get("entry", {}) as Dictionary).get("number")
	return int(said) if said is int or said is float else -1

static func seed_of(layout: MapLayout, id: String) -> String:
	var number: int = number_of(layout, id)
	return str(number) if number >= 0 else id

static func precedes(layout: MapLayout, a: String, b: String) -> bool:
	var first: int = number_of(layout, a)
	var second: int = number_of(layout, b)
	if first >= 0 and second >= 0:
		return first < second
	return a < b

static func rekeyed(id: String) -> String:
	return str(table().get(id, id))

static func translate_ids(candidate: Dictionary, map: Dictionary) -> int:
	if map.is_empty():
		return 0
	var changed: int = 0
	var spaces: Variant = candidate.get("spaces", {})
	if spaces is Dictionary:
		var renamed: Dictionary = {}
		for id: Variant in spaces:
			var entry: Variant = spaces[id]
			if entry is Dictionary:
				var parent: Variant = (entry as Dictionary).get("parent")
				if parent is String and map.has(parent):
					entry["parent"] = map[parent]
					changed += 1
				if (entry as Dictionary).get("taken_by") is Array:
					var taken: Array = []
					for other: Variant in entry["taken_by"]:
						taken.append(map.get(other, other) if other is String else other)
						changed += 1 if other is String and map.has(other) else 0
					entry["taken_by"] = taken
			var now: String = str(map.get(str(id), str(id)))
			if now != str(id):
				changed += 1
			if renamed.has(now) and renamed[now] is Dictionary and entry is Dictionary:
				(renamed[now] as Dictionary).merge(entry, true)
			else:
				renamed[now] = entry
		candidate["spaces"] = renamed
	var rooms: Variant = candidate.get("rooms", {})
	if rooms is Dictionary:
		for key: Variant in rooms:
			var entry: Variant = rooms[key]
			if not entry is Dictionary:
				continue
			for field: String in ["position", "size"]:
				var line: Variant = (entry as Dictionary).get(field)
				if line is Dictionary and (line as Dictionary).get("frame") is String and map.has(line["frame"]):
					line["frame"] = map[line["frame"]]
					changed += 1
			var local: Variant = (entry as Dictionary).get("local")
			if local is Dictionary and (local as Dictionary).get("space") is String and map.has(local["space"]):
				local["space"] = map[local["space"]]
				changed += 1
	return changed

const LEGEND_HOME: String = "legendhome"

static func fit_units(record: Dictionary, missing: Vector2) -> Vector2:
	var fit: Variant = record.get("front_fit")
	return ((fit as Dictionary)["size"] as Vector2) * Grid.SIZE if fit is Dictionary and (fit as Dictionary).has("size") else missing

static func spot_fit(at: Vector2, size: Vector2, facing: float) -> Dictionary:
	return {"size": size / Grid.SIZE, "facing": facing, "toward": -at}

static func fit_facing(record: Dictionary) -> float:
	var fit: Variant = record.get("front_fit")
	return float((fit as Dictionary).get("facing", 0.0)) if fit is Dictionary else 0.0

static func legend_house(record: Dictionary) -> bool:
	return door_only(record) and bool(record.get("legend_house", false))

static func door_only(record: Dictionary) -> bool:
	return str(record.get("display", "")) == LEGEND_HOME or SpaceSchema.said_display(record.get("entry", {})) == LEGEND_HOME

static func front_room(record: Dictionary) -> String:
	return str((record.get("front", {}) as Dictionary).get("room", ""))

static func front_side(record: Dictionary) -> int:
	return MapLayout.HORIZONTAL.find(str((record.get("front", {}) as Dictionary).get("dir", "")))

static func front_stair(record: Dictionary) -> String:
	var direction: String = str((record.get("front", {}) as Dictionary).get("dir", ""))
	return direction if direction in MapLayout.VERTICAL else ""

static func front_into(record: Dictionary) -> String:
	return str((record.get("front", {}) as Dictionary).get("to", ""))

const WATER_GROUNDS: Array[String] = ["WATER", "RAPIDS"]

const LEGEND_DOOR: String = "legend_home"
