class_name StoreyRule
extends RefCounted

const STATEMENTS: String = "res://data/overlays/heights_hand.json"
const DECISIONS: String = "res://data/world/bake.json"
const COMPASS: Array[String] = ["north", "east", "south", "west"]
const OPPOSITE: Dictionary = {"north": "south", "south": "north", "east": "west", "west": "east"}
const ROCK: Array[String] = ["TUNNEL", "CAVERN"]
const HOLDERS: Array[String] = ["stacked", "decided", "hand"]
const WAY_IN_REACH: int = 3
const TOUCH: float = 1e-6
const WORDS: String = "(?i)\\b(flets?|talans?|tree ?houses?|platforms?|towers?|battlements?|ramparts?|wall ?walk|tree ?tops?|forest canopy|" \
	+ "top of (?:an? |the )?(?:\\w+ ){0,2}tree)\\b|\\b(?:in|on|up) a tree\\b|\\bin the branches\\b"


class Given:
	var statements: Array = []
	var keep: Array = []
	var zero: Array = []


class Frame:
	var layout: MapLayout
	var world: Dictionary[String, bool] = {}
	var z: Dictionary[String, int] = {}
	var rect: Dictionary[String, Rect2] = {}
	var links: Dictionary[String, Array] = {}

	func name_of(id: String) -> String:
		return str((layout.rooms[id] as Dictionary).get("name", ""))

	func text_of(id: String) -> String:
		var said: Array = ((layout.rooms[id] as Dictionary).get("fields", {}) as Dictionary).get("description", [])
		return str(said[0]) if not said.is_empty() else ""

	func exits_of(id: String) -> Dictionary:
		return (layout.rooms[id] as Dictionary).get("exits", {})

	func targets(id: String, direction: String) -> Array[String]:
		var found: Array[String] = []
		for target: Variant in (exits_of(id).get(direction, {}) as Dictionary).get("outgoing", []):
			if layout.rooms.has(str(target)):
				found.append(str(target))
		return found

	func overlap(a: String, b: String) -> bool:
		var one: Rect2 = rect[a]
		var two: Rect2 = rect[b]
		return minf(one.end.x, two.end.x) - maxf(one.position.x, two.position.x) > TOUCH \
			and minf(one.end.y, two.end.y) - maxf(one.position.y, two.position.y) > TOUCH


static func given() -> Given:
	var read := Given.new()
	var hand: Variant = JSON.parse_string(FileAccess.get_file_as_string(STATEMENTS)) if FileAccess.file_exists(STATEMENTS) else null
	if hand is Dictionary and (hand as Dictionary).get("statements") is Array:
		read.statements = (hand as Dictionary)["statements"]
	var recipe: Variant = JSON.parse_string(FileAccess.get_file_as_string(DECISIONS)) if FileAccess.file_exists(DECISIONS) else null
	if recipe is Dictionary and (recipe as Dictionary).get("heights") is Dictionary:
		var heights: Dictionary = (recipe as Dictionary)["heights"]
		if heights.get("storey_keep") is Array:
			read.keep = heights["storey_keep"]
		if heights.get("storey_zero") is Array:
			read.zero = heights["storey_zero"]
	return read


static func settle(layout: MapLayout, from: Given = null) -> int:
	var decided: Dictionary = decide(layout, from if from != null else given())
	var moved: int = apply(layout, decided)
	layout.storey_rule = decided
	if moved > 0:
		layout.surface_version += 1
		if not layout.frames.spaces.is_empty():
			LayoutPlacement.stand_spaces(layout, Callable())
			LayoutSeat.realise(layout)
	return moved


static func decide(layout: MapLayout, from: Given) -> Dictionary:
	var frame: Frame = _frame(layout)
	var storeys: Dictionary = {}
	var dropped: Array[Dictionary] = []
	var statements: Array[Dictionary] = _valid(from.statements, frame)
	_reasons(frame, from, storeys, dropped)
	_hand(frame, statements, storeys, dropped)
	_groups(frame, from, statements, storeys)
	dropped = dropped.filter(func(entry: Dictionary) -> bool: return not storeys.has(entry["room"]))
	var squeezed: Array[Dictionary] = []
	var occupied: Array[Dictionary] = []
	_squeeze(frame, storeys, dropped, squeezed, occupied)
	var kept: Dictionary = {}
	for entry: Dictionary in occupied:
		kept[entry["room"]] = true
	dropped = dropped.filter(func(entry: Dictionary) -> bool: return not kept.has(entry["room"]))
	return {"storeys": storeys, "dropped": dropped, "squeezed": squeezed, "occupied": occupied}


static func apply(layout: MapLayout, decided: Dictionary) -> int:
	var moved: int = 0
	for entry: Dictionary in decided["dropped"]:
		moved += _stand(layout, str(entry["room"]), 0, "no reason for storey %d" % int(entry["was"]))
	for entry: Dictionary in decided["squeezed"]:
		moved += _halve(layout, str(entry["room"]), entry["rect"])
	var storeys: Dictionary = decided["storeys"]
	for id: String in storeys:
		moved += _stand(layout, id, int(storeys[id]["storey"]), str(storeys[id]["reason"]))
	return moved


static func _frame(layout: MapLayout) -> Frame:
	var frame := Frame.new()
	frame.layout = layout
	for key: Variant in layout.rooms:
		var id: String = str(key)
		if layout.frame_of(id) == MapLayout.WORLD and not layout.realised(id):
			frame.world[id] = true
			frame.z[id] = layout.cell_of(id).z
			frame.rect[id] = layout.rect_of(id)
	var seen: Dictionary = {}
	for id: String in _sorted(frame.world.keys()):
		for direction: String in MapLayout.VERTICAL:
			for other: String in frame.targets(id, direction):
				if frame.world.has(other) and other != id:
					_link(frame, seen, other if direction == "up" else id, id if direction == "up" else other)
	for id: String in _sorted(frame.world.keys()):
		for way: Array in _cut_off_ways(frame, id):
			if str(way[0]) in MapLayout.VERTICAL:
				_link(frame, seen, str(way[1]) if way[0] == "up" else id, id if way[0] == "up" else str(way[1]))
	return frame


static func _link(frame: Frame, seen: Dictionary, upper: String, lower: String) -> void:
	var key: String = upper + ">" + lower
	if seen.has(key):
		return
	seen[key] = true
	var link: Dictionary = {"upper": upper, "lower": lower}
	for end: String in [upper, lower]:
		if not frame.links.has(end):
			frame.links[end] = []
		frame.links[end].append(link)


static func _cut_off_ways(frame: Frame, id: String) -> Array[Array]:
	var ways: Array[Array] = []
	var exits: Dictionary = frame.exits_of(id)
	for direction: Variant in exits:
		for other: String in frame.targets(id, str(direction)):
			if frame.world.has(other) and other != id:
				return []
	var here: Vector3i = frame.layout.cell_of(id)
	for direction: Variant in exits:
		for other: String in frame.targets(id, str(direction)):
			var space: StringName = frame.layout.space_of(other)
			if space == MapLayout.WORLD or not frame.layout.frames.spaces.has(space):
				continue
			var front: String = SpaceSchema.front_room(frame.layout.frames.spaces[space])
			if front.is_empty() or front == id or not frame.world.has(front):
				continue
			var there: Vector3i = frame.layout.cell_of(front)
			if maxi(absi(there.x - here.x), absi(there.y - here.y)) <= WAY_IN_REACH:
				ways.append([str(direction), front])
	return ways


static func _sorted(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	out.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b) if int(a) != int(b) else a < b)
	return out


static func _middle(rect: Rect2) -> Vector2i:
	return Vector2i(floori(rect.position.x + rect.size.x / 2.0 + 0.5), floori(rect.position.y + rect.size.y / 2.0 + 0.5))


static func _rock(frame: Frame) -> Dictionary:
	var under: Dictionary = {}
	for key: Variant in frame.layout.rooms:
		var id: String = str(key)
		if not frame.layout.terrain_of(id) in ROCK:
			continue
		var at: Vector2i
		var storey: int
		if frame.world.has(id):
			at = _middle(frame.rect[id])
			storey = frame.z[id]
		else:
			var drawn: Array = (frame.layout.rooms[id] as Dictionary)["map_position_enu"]
			at = Vector2i(int(drawn[0]), int(drawn[1]))
			storey = int(drawn[2])
		if not under.has(at):
			under[at] = []
		under[at].append([storey, id])
	return under


static func _reasons(frame: Frame, from: Given, storeys: Dictionary, dropped: Array[Dictionary]) -> void:
	var kept: Dictionary = {}
	for entry: Variant in from.keep:
		kept[str(entry["room"])] = entry
	var forced: Dictionary = _forced(from)
	var rock: Dictionary = _rock(frame)
	var words: RegEx = RegEx.create_from_string(WORDS)
	for id: String in _sorted(frame.world.keys()):
		var z: int = frame.z[id]
		if z == 0:
			continue
		var below: Array[String] = []
		for held: Array in rock.get(_middle(frame.rect[id]), []):
			if int(held[0]) < z and str(held[1]) != id:
				below.append(str(held[1]))
		if not below.is_empty():
			below.sort()
			storeys[id] = {"storey": z, "reason": "rock:%s" % below[0], "origin": "bake rule", "was": z}
			continue
		if forced.has(id):
			dropped.append({"room": id, "was": z, "name": frame.name_of(id)})
			continue
		var reason: Array[String] = []
		var climbs_to: bool = false
		for link: Dictionary in frame.links.get(id, []):
			var other: String = link["lower"] if link["upper"] == id else link["upper"]
			climbs_to = climbs_to or link["upper"] == id
			if reason.is_empty() and frame.z[other] != z and frame.overlap(id, other):
				reason = ["stacked:%s" % other, "layout"]
		if reason.is_empty() and z > 0 and climbs_to:
			for said: Array in [["name", frame.name_of(id)], ["description", frame.text_of(id)]]:
				var found: RegExMatch = words.search(str(said[1]))
				if found != null:
					reason = ["words:%s:%s" % [found.get_string(0).to_lower(), said[0]], "bake rule"]
					break
		if reason.is_empty() and kept.has(id):
			reason = ["decided:%s" % str(kept[id]["reason"]), str(kept[id].get("origin", "decision"))]
		if reason.is_empty():
			dropped.append({"room": id, "was": z, "name": frame.name_of(id)})
		else:
			storeys[id] = {"storey": z, "reason": reason[0], "origin": reason[1], "was": z}


static func _forced(from: Given) -> Dictionary:
	var forced: Dictionary = {}
	for entry: Variant in from.zero:
		forced[str(entry["room"])] = true
	return forced


static func _whole(value: Variant) -> bool:
	return (value is int or (value is float and is_equal_approx(value, roundf(value)))) and not value is bool


static func _valid(raw: Array, frame: Frame) -> Array[Dictionary]:
	var valid: Array[Dictionary] = []
	for given_row: Variant in raw:
		if not given_row is Dictionary:
			continue
		var row: Dictionary = given_row
		var kind: String = str(row.get("kind", ""))
		var named: Array[String] = []
		for room: Variant in row.get("rooms", []) if row.get("rooms") is Array else []:
			named.append(str(room))
		var said: bool = true
		for field: String in ["reason", "author", "made"]:
			said = said and row.get(field) != null and not str(row[field]).strip_edges().is_empty()
		if not said or named.any(func(room: String) -> bool: return not frame.world.has(room)):
			continue
		if kind == "storey" and named.size() == 1 and _whole(row.get("storey")):
			valid.append({"id": str(row.get("id", "")), "kind": "storey", "rooms": named, "to": int(row["storey"])})
		elif kind == "above" and row.get("storey") is bool and bool(row["storey"]) and named.size() == 2 and named[0] != named[1] \
				and (row.get("by_at_least") == null or row["by_at_least"] is float or row["by_at_least"] is int):
			valid.append({"id": str(row.get("id", "")), "kind": "above", "rooms": named})
	return valid


static func _hand(frame: Frame, statements: Array[Dictionary], storeys: Dictionary, dropped: Array[Dictionary]) -> void:
	for statement: Dictionary in statements:
		if statement["kind"] == "above":
			var upper: String = statement["rooms"][0]
			var lower: String = statement["rooms"][1]
			var base: int = int(storeys[lower]["storey"]) if storeys.has(lower) else 0
			storeys[upper] = {"storey": base + 1, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[upper]}
	for statement: Dictionary in statements:
		if statement["kind"] != "storey":
			continue
		var room: String = statement["rooms"][0]
		var to: int = statement["to"]
		for at: int in range(dropped.size() - 1, -1, -1):
			if dropped[at]["room"] == room:
				dropped.remove_at(at)
		storeys.erase(room)
		if to != 0:
			storeys[room] = {"storey": to, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[room]}
		elif frame.z[room] != 0:
			dropped.append({"room": room, "was": frame.z[room], "name": frame.name_of(room)})


static func _groups(frame: Frame, from: Given, statements: Array[Dictionary], storeys: Dictionary) -> void:
	var out: Dictionary = _forced(from)
	for statement: Dictionary in statements:
		if statement["kind"] == "storey" and int(statement["to"]) == 0:
			out[statement["rooms"][0]] = true
	var off: Dictionary = {}
	for id: String in frame.world:
		if frame.z[id] != 0 and not out.has(id):
			off[id] = true
	var joined: Dictionary = {}
	for id: String in off:
		for direction: String in COMPASS:
			for other: String in frame.targets(id, direction):
				if off.has(other) and other != id and frame.z[other] == frame.z[id]:
					for pair: Array in [[id, other], [other, id]]:
						if not joined.has(pair[0]):
							joined[pair[0]] = {}
						joined[pair[0]][pair[1]] = true
	var seen: Dictionary = {}
	for start: String in _sorted(off.keys()):
		if seen.has(start):
			continue
		var group: Array[String] = []
		var todo: Array[String] = [start]
		seen[start] = true
		while not todo.is_empty():
			var at: String = todo.pop_back()
			group.append(at)
			for other: String in joined.get(at, {}):
				if not seen.has(other):
					seen[other] = true
					todo.append(other)
		var holders: Array[String] = []
		for id: String in group:
			if storeys.has(id) and int(storeys[id]["was"]) == frame.z[id] and str(storeys[id]["reason"]).get_slice(":", 0) in HOLDERS:
				holders.append(id)
		if holders.is_empty():
			continue
		holders.sort_custom(func(a: String, b: String) -> bool:
			var stacked_a: bool = str(storeys[a]["reason"]).begins_with("stacked:")
			var stacked_b: bool = str(storeys[b]["reason"]).begins_with("stacked:")
			return stacked_a if stacked_a != stacked_b else int(a) < int(b))
		for id: String in group:
			if not storeys.has(id):
				storeys[id] = {"storey": frame.z[id], "reason": "group:%s" % holders[0], "origin": "bake rule", "was": frame.z[id]}


static func _cells(rect: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(floori(rect.position.x + 0.5), floori(rect.position.x + rect.size.x - 1e-9 + 0.5) + 1):
		for y: int in range(floori(rect.position.y + 0.5), floori(rect.position.y + rect.size.y - 1e-9 + 0.5) + 1):
			cells.append(Vector2i(x, y))
	return cells


static func _one_cell(rect: Rect2) -> bool:
	return absf(rect.size.x - 1.0) < 1e-9 and absf(rect.size.y - 1.0) < 1e-9 \
		and absf(rect.position.x + 0.5 - roundf(rect.position.x + 0.5)) < 1e-9 and absf(rect.position.y + 0.5 - roundf(rect.position.y + 0.5)) < 1e-9


static func _compass(frame: Frame, id: String) -> Dictionary:
	var found: Dictionary = {"north": 0, "east": 0, "south": 0, "west": 0}
	var exits: Dictionary = frame.exits_of(id)
	for direction: String in COMPASS:
		if ExitRule.exit_of(exits.get(direction, {})):
			found[direction] = frame.targets(id, direction).size()
	return found


static func _squeeze(frame: Frame, storeys: Dictionary, dropped: Array[Dictionary], squeezed: Array[Dictionary], occupied: Array[Dictionary]) -> void:
	var going: Dictionary = {}
	for entry: Dictionary in dropped:
		going[entry["room"]] = true
	var held: Dictionary = {}
	for id: String in frame.world:
		if going.has(id) or frame.z[id] != 0:
			continue
		for cell: Vector2i in _cells(frame.rect[id]):
			if not held.has(cell):
				held[cell] = []
			held[cell].append(id)
	var order: Array[Dictionary] = dropped.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var one: String = a["room"]
		var two: String = b["room"]
		return one.length() < two.length() if one.length() != two.length() else one < two)
	for entry: Dictionary in order:
		var id: String = entry["room"]
		var mine: Rect2 = frame.rect[id]
		var cells: Array[Vector2i] = _cells(mine)
		var there: Array[String] = []
		for cell: Vector2i in cells:
			for other: String in held.get(cell, []):
				if not other in there and frame.overlap(id, other):
					there.append(other)
		there = _sorted(there)
		if there.is_empty():
			for cell: Vector2i in cells:
				if not held.has(cell):
					held[cell] = []
				held[cell].append(id)
			continue
		var occupant: String = there[0]
		var fit: String = ""
		if there.size() == 1 and _one_cell(mine) and _one_cell(frame.rect[occupant]) and mine.is_equal_approx(frame.rect[occupant]):
			var wants: Dictionary = _compass(frame, id)
			var theirs: Dictionary = _compass(frame, occupant)
			var sides: Array[String] = COMPASS.duplicate()
			sides.sort_custom(func(a: String, b: String) -> bool:
				return int(wants[a]) > int(wants[b]) if int(wants[a]) != int(wants[b]) else COMPASS.find(a) < COMPASS.find(b))
			for side: String in sides:
				if int(wants[OPPOSITE[side]]) == 0 and int(theirs[side]) == 0:
					fit = side
					break
		if fit.is_empty():
			storeys[id] = {"storey": int(entry["was"]), "reason": "occupied:%s" % occupant, "origin": "bake rule", "was": int(entry["was"])}
			occupied.append({"room": id, "storey": int(entry["was"]), "with": occupant, "name": frame.name_of(id)})
			continue
		var west: float = mine.position.x
		var south: float = mine.position.y
		var halves: Dictionary = {
			"north": [Rect2(west, south + 0.5, 1.0, 0.5), Rect2(west, south, 1.0, 0.5)], "south": [Rect2(west, south, 1.0, 0.5), Rect2(west, south + 0.5, 1.0, 0.5)],
			"east": [Rect2(west + 0.5, south, 0.5, 1.0), Rect2(west, south, 0.5, 1.0)], "west": [Rect2(west, south, 0.5, 1.0), Rect2(west + 0.5, south, 0.5, 1.0)]}
		frame.rect[id] = halves[fit][0]
		frame.rect[occupant] = halves[fit][1]
		squeezed.append({"room": id, "rect": _listed(halves[fit][0]), "with": occupant, "side": fit})
		squeezed.append({"room": occupant, "rect": _listed(halves[fit][1]), "with": id, "side": OPPOSITE[fit]})


static func _listed(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


static func _stand(layout: MapLayout, id: String, storey: int, evidence: String) -> int:
	var cell: Vector3i = layout.cell_of(id)
	if cell.z == storey:
		return 0
	RoomPositions.move_world_room(layout, id, Vector3i(cell.x, cell.y, storey),
		{"by": "rule", "rule": "storeys", "evidence": evidence, "from": cell, "anchor": ""}, layout.rects.centres.get(id, Vector2.INF))
	return 1


static func _halve(layout: MapLayout, id: String, rect: Array) -> int:
	var size := Vector2(float(rect[2]), float(rect[3]))
	var before: Array[Vector3i] = layout.cells_under(id)
	layout.rects.sizes[id] = size
	layout.rects.centres[id] = Vector2(float(rect[0]) + size.x * 0.5, float(rect[1]) + size.y * 0.5)
	var cells: Dictionary = layout.own_world_cells()
	var now: Array[Vector3i] = layout.cells_under(id)
	RectIndex.leave(cells, id, before.filter(func(cell: Vector3i) -> bool: return not cell in now))
	RectIndex.enter(cells, id, now)
	return 1
