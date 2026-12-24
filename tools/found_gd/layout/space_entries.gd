class_name SpaceEntries
extends RefCounted


const SIDE_DOOR_GROUNDS: Array[String] = ["FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "SHALLOW", "CITY", "WATER", "RAPIDS"]
const MARKER: String = "waymark"

const ONE_BUILDING: int = 2

static func place_side_doors(layout: MapLayout) -> void:
	layout.doors.clear_doors()
	for space: StringName in layout.frames.spaces:
		var entered: Dictionary = layout.frames.spaces[space]
		if not str(entered["display"]) in ["portal", SpaceSchema.LEGEND_HOME]:
			continue
		for crossing: Array in SpaceRead.crossings_of(layout, space):
			var from_room: String = crossing[0]
			var into: String = crossing[2]
			if not str(crossing[1]) in ["up", "down"] or layout.frame_of(into) != space or layout.frame_of(from_room) == space:
				continue
			if from_room == SpaceSchema.front_room(entered) and into == SpaceSchema.front_into(entered):
				continue
			layout.doors.add_way_door(from_room, str(crossing[1]), space, into)
	for space: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[space]
		if not str(record["display"]) in ["portal", SpaceSchema.LEGEND_HOME] or SpaceSchema.front_room(record).is_empty():
			continue
		var parent: StringName = record["parent"]
		if SpaceSchema.door_only(record):
			for crossing: Array in SpaceRead.crossings_of(layout, space):
				var side_of: int = MapLayout.HORIZONTAL.find(str(crossing[1]))
				if side_of < 0 or layout.frame_of(str(crossing[0])) == space or layout.frame_of(str(crossing[2])) != space:
					continue
				layout.doors.add_door_only(str(crossing[0]), side_of, space)
			continue
		var said: Dictionary = {}
		var plain: Dictionary = {}
		var placed: Dictionary = {}
		for hand_outside: Variant in record.get("hand_ways", []):
			if hand_outside is Dictionary:
				var said_key: String = "%s|%s" % [MapLayout.resolve_key(layout, str((hand_outside as Dictionary).get("room", ""))), (hand_outside as Dictionary).get("side", "")]
				if (hand_outside as Dictionary).has("at") or (hand_outside as Dictionary).has("facing"):
					placed[said_key] = hand_outside
				match OverlaySchema.entrance_display(hand_outside):
					"plain":
						plain[said_key] = true
					"rule":
						pass
					_:
						said[said_key] = hand_outside
		for crossing: Array in SpaceRead.crossings_of(layout, space) + unmapped_ways(layout, record):
			var outside: String = crossing[0]
			var member: String = crossing[2]
			var side: int = MapLayout.HORIZONTAL.find(str(crossing[1]))
			var key: String = "%s|%s" % [outside, crossing[1]]
			var hand: Dictionary = said.get(key, {})
			if member.is_empty() and (hand.is_empty() or layout.frame_of(outside) == space):
				continue
			var from_water: bool = layout.terrain_of(outside) in SpaceSchema.WATER_GROUNDS
			if plain.has("%s|%s" % [outside, crossing[1]]) and not from_water:
				continue
			var from: StringName = layout.frame_of(outside)
			var drawn_beside: bool = not hand.is_empty() and from != MapLayout.WORLD and layout.miniature_space(from) \
				and layout.space(from).get("parent", &"") == parent
			var stands_in: StringName = parent if from == parent or from == MapLayout.WORLD or drawn_beside else from
			if side < 0 or (not member.is_empty() and layout.frame_of(member) != space):
				continue
			if from != parent and from != MapLayout.WORLD and SpaceSchema.front_room(layout.space(from)) == member \
					and SpaceSchema.front_into(layout.space(from)) == outside:
				continue
			if hand.is_empty() and not layout.terrain_of(outside) in SIDE_DOOR_GROUNDS:
				continue
			if outside == SpaceSchema.front_room(record) and side == SpaceSchema.front_side(record):
				continue
			if layout.side_models_of(outside).has(side) or not SpaceNesting.outer_portal(layout, outside, side).is_empty() \
					or not SpaceRead.inner_footprint(layout, outside, side).is_empty():
				continue
			var cell: Vector3i = layout.cell_of(outside) + Grid.OFFSETS[side]
			var one_building: bool = (record.get("members", []) as Array).size() <= ONE_BUILDING and str(record.get("icon", "")) in ["house", "hut"]
			var marker: bool = hand.is_empty() and (from_water or not Vocab.has_terrain("indoor", layout.terrain_of(member)) or one_building)
			var inside: bool = marker or not (layout.cell_free(stands_in, cell) and layout.in_miniature(stands_in, cell))
			if not inside:
				layout.doors.take_side_cell(stands_in, cell, space)
			var door: Dictionary = {"space": space, "member": member, "inside": inside, "cell": cell}
			if marker:
				door["icon"] = MARKER
				door["marker"] = true
			if not hand.is_empty():
				door["icon"] = str(hand.get("icon", record.get("icon", "town")))
				door["model"] = str(hand.get("model", ""))
				door["by"] = "hand"
				if hand.has("size"):
					door["size"] = float(hand["size"])
				if hand.has("front"):
					door["front"] = float(hand["front"])
				if hand.has("sink"):
					door["sink"] = float(hand["sink"])
			var stood: Dictionary = placed.get("%s|%s" % [outside, crossing[1]], {})
			if stood.get("at") is Array:
				door["hand_at"] = Vector2(float(stood["at"][0]), float(stood["at"][1]))
			if stood.has("facing"):
				door["hand_facing"] = float(stood["facing"])
			layout.doors.put_side_door(outside, side, door)
	list_portals(layout)

static func stated_ways(layout: MapLayout, record: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	for hand: Variant in record.get("hand_ways", []):
		if hand is Dictionary:
			found["%s|%s" % [MapLayout.resolve_key(layout, str((hand as Dictionary).get("room", ""))), (hand as Dictionary).get("side", "")]] = hand
	return found

static func unmapped_ways(layout: MapLayout, record: Dictionary) -> Array[Array]:
	var said: Array[PackedStringArray] = []
	var stated: Dictionary = stated_ways(layout, record)
	for key: String in stated:
		if OverlaySchema.entrance_display(stated[key]) == "portal":
			said.append(key.split("|"))
	var found: Array[Array] = []
	for at: PackedStringArray in said:
		if layout.rooms.has(at[0]) and ExitRule.exit_of((layout.rooms[at[0]]["exits"] as Dictionary).get(at[1], {})) \
				and ExitRule.of_room(layout.rooms, at[0], at[1]).is_empty():
			found.append([at[0], at[1], ""])
	return found

static func list_portals(layout: MapLayout, only: Array[StringName] = []) -> void:
	if only.is_empty():
		layout.doors.portals.clear()
	for space: StringName in layout.frames.spaces:
		if not only.is_empty() and not space in only:
			continue
		var record: Dictionary = layout.frames.spaces[space]
		var own: Dictionary[String, bool] = {}
		for room: String in record["claimed"]:
			own[room] = true
		var hand_of: Dictionary = stated_ways(layout, record)
		var found: Array[Dictionary] = []
		var seen: Dictionary = {}
		var front_way: Dictionary = layout.front_way(space)
		var main_room: String = str(front_way.get("room", ""))
		var front_dir: String = str(front_way.get("dir", ""))
		for crossing: Array in SpaceRead.crossings_of(layout, space) + unmapped_ways(layout, record):
			var outside: String = crossing[0]
			var direction: String = crossing[1]
			var member: String = crossing[2]
			if own.has(outside) or (not member.is_empty() and not own.has(member)):
				continue
			var key: String = "%s|%s" % [outside, direction]
			if seen.has(key):
				continue
			seen[key] = true
			var side: int = MapLayout.HORIZONTAL.find(direction)
			var middle: Vector2 = layout.centre_of(outside)
			if side >= 0:
				middle += Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * layout.dims_of(outside) * 0.5
			var portal: Dictionary = {"key": "%s %s" % [outside, direction], "space": space, "room": outside, "dir": direction,
				"to": member, "front": false, "look": "none", "at": middle, "size": Vector2.ZERO, "storey": layout.storey_of(outside),
				"facing": MapLayout.BEARINGS[(side + 2) % 4] if side >= 0 else 0.0, "cell": null, "inside": false, "icon": "",
				"model": "", "evidence": ""}
			var door: Dictionary = layout.side_models_of(outside).get(side, {}) if side >= 0 else {}
			if outside == main_room and direction == front_dir:
				var fit: Dictionary = record["front_fit"]
				portal.merge({"front": true, "look": front_look(record), "icon": str(record.get("icon", "")), "model": str(record.get("model", "")),
					"by": "front", "to": str(front_way["to"]) if not str(front_way["to"]).is_empty() else member,
					"at": fit["at"], "size": fit["size"], "facing": float(fit["facing"]), "toward": fit["toward"],
					"inside": bool(record.get("inside", false))}, true)
				if str(record.get("footprint_by", "")) == "hand":
					var stated: Dictionary = LayoutPlacement.stated_fit(layout, record.get("entry", {}), outside)
					var said_at: Variant = null
					var said_size: Variant = null
					if stated.has("at"):
						said_at = ((fit["at"] as Vector2) - layout.centre_of(outside)) * Grid.SIZE
					if stated.has("size") and not bool(stated.get("claim", false)):
						said_size = (fit["size"] as Vector2) * Grid.SIZE
					var said_front: Dictionary = hand_front(direction, layout.dims_of(outside), said_at, said_size)
					if not said_front.is_empty():
						portal["hand_front"] = said_front
			elif not door.is_empty() and StringName(door["space"]) == space:
				var cell: Vector3i = door["cell"]
				portal.merge({"look": "model", "icon": str(door.get("icon", "")),
					"model": str(door.get("model", "")), "by": str(door.get("by", "rule")), "inside": bool(door["inside"]),
					"cell": null if bool(door["inside"]) else cell, "at": layout.centre_of(outside) if bool(door["inside"]) else Vector2(cell.x, cell.y),
					"size": Vector2.ZERO if bool(door["inside"]) else Vector2.ONE}, true)
				for said: Array in [["size", "sized"], ["front", "sized_front"], ["sink", "sink"]]:
					if door.has(said[0]):
						portal[said[1]] = float(door[said[0]])
				if door.has("hand_at"):
					portal["hand_at"] = door["hand_at"]
					portal["at"] = door["hand_at"]
				if door.has("hand_facing"):
					portal["hand_facing"] = door["hand_facing"]
					portal["facing"] = door["hand_facing"]
				var door_at: Variant = null
				var door_size: Variant = null
				if door.has("hand_at"):
					door_at = ((door["hand_at"] as Vector2) - layout.centre_of(outside)) * Grid.SIZE
				else:
					door_at = RoomPositions.hand_exit_at(layout, outside, direction)
				if door.has("size"):
					door_size = Vector2.ONE * float(door["size"])
				var side_front: Dictionary = hand_front(direction, layout.dims_of(outside), door_at, door_size)
				if not side_front.is_empty():
					portal["hand_front"] = side_front
			elif direction in MapLayout.VERTICAL and not layout.way_door(outside, direction).is_empty():
				portal["by"] = "way"
			else:
				portal["by"] = "hand" if hand_of.has(key) else "plain"
				if side >= 0 and layout.door_only(outside, side) == space:
					portal["look"] = "door"
			if str(portal["look"]) == "none" and not bool(portal["front"]):
				portal["look"] = drawn_look(layout, record, portal, hand_of.get(key, {}))
			if hand_of.has(key):
				portal["evidence"] = str((hand_of[key] as Dictionary).get("evidence", ""))
				if not bool(portal["front"]) and str((hand_of[key] as Dictionary).get("stands", "")) == "room":
					portal["stands"] = "room"
			found.append(portal)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if bool(a["front"]) != bool(b["front"]):
				return bool(a["front"])
			return "%s|%s" % [a["room"], a["dir"]] < "%s|%s" % [b["room"], b["dir"]])
		layout.doors.portals[space] = found
	layout.doors.portals_from.clear()
	for space: StringName in layout.frames.spaces:
		for portal: Dictionary in layout.portals_of(space):
			layout.doors.add_portal_from(portal)

static func merged_front(layout: MapLayout, merged: Dictionary, hand_front: bool, main_room: String, direction: String) -> void:
	if hand_front or main_room.is_empty() or direction.is_empty() or not merged.get("portals") is Dictionary:
		return
	var keys: Array = (merged["portals"] as Dictionary).keys()
	keys.sort()
	for key: Variant in keys:
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		if way[1] == direction and not way[0].is_empty() and MapLayout.resolve_key(layout, way[0]) == main_room:
			merged["front"] = str(key)
			return

static func hand_front(direction: String, _dims: Vector2, at: Variant, size: Variant) -> Dictionary:
	var side: int = MapLayout.HORIZONTAL.find(direction)
	var out: Dictionary = {}
	if side < 0:
		return out
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var across_x: bool = is_zero_approx(normal.x)
	if at is Vector2:
		var middle: Vector2 = at
		out["along"] = snappedf(middle.x if across_x else middle.y, 0.01)
	if size is Vector2:
		var box: Vector2 = size
		var width: float = box.x if across_x else box.y
		var depth: float = box.y if across_x else box.x
		if width > 0.0 and depth > 0.0 and width < Grid.SIZE and depth < Grid.SIZE:
			out["width"] = snappedf(width, 0.01)
			out["depth"] = snappedf(depth, 0.01)
	return out

static func drawn_look(layout: MapLayout, record: Dictionary, portal: Dictionary, hand: Dictionary) -> String:
	var from_water: bool = layout.terrain_of(str(portal["room"])) in SpaceSchema.WATER_GROUNDS
	if str(record.get("display", "")) == "hidden" or (not hand.is_empty() and OverlaySchema.entrance_display(hand) == "plain" and not from_water):
		return "none"
	if str(portal["dir"]) in MapLayout.VERTICAL:
		return "stairwell"
	if str(record.get("display", "")) == "miniature" or not layout.terrain_of(str(portal["room"])) in SIDE_DOOR_GROUNDS:
		return "door"
	return "none"

static func front_look(record: Dictionary) -> String:
	var display: String = str(record.get("display", ""))
	if display == "miniature":
		return "window"
	if display == SpaceSchema.LEGEND_HOME:
		return "door"
	if display == "hidden" or str(record.get("outside", "")) == "none":
		return "none"
	return "stairwell" if not SpaceSchema.front_stair(record).is_empty() else "model"


static func give_way(layout: MapLayout, candidates: Array[Dictionary]) -> Array[Dictionary]:
	layout.repointed_positions.clear()
	var by_door: Dictionary[String, StringName] = {}
	var hand_of: Dictionary[String, StringName] = {}
	var sizes: Dictionary[StringName, int] = {}
	for record: Dictionary in candidates:
		if not (record["found"] as Dictionary).is_empty() and not SpaceSchema.hand_picks_rooms(record["hand"]):
			continue
		by_door["%s>%s" % [SpaceSchema.front_room(record), SpaceSchema.front_into(record)]] = record["id"]
		sizes[record["id"]] = (record["claimed"] as Array).size()
		for room: String in record["claimed"]:
			hand_of[room] = record["id"]
	var added_to: Dictionary[String, StringName] = {}
	for record: Dictionary in candidates:
		for key: Variant in ((record["hand"] as Dictionary).get("add", []) as Array):
			added_to[MapLayout.resolve_key(layout, str(key))] = record["id"]
	if sizes.is_empty() and added_to.is_empty():
		return candidates
	var kept: Array[Dictionary] = []
	for record: Dictionary in candidates:
		if (record["found"] as Dictionary).is_empty() or not (record["hand"] as Dictionary).is_empty():
			kept.append(record)
			continue
		var instead: StringName = by_door.get("%s>%s" % [SpaceSchema.front_room(record), SpaceSchema.front_into(record)], &"")
		if instead.is_empty():
			var shared: Dictionary[StringName, int] = {}
			for room: String in record["claimed"]:
				if hand_of.has(room):
					shared[hand_of[room]] = shared.get(hand_of[room], 0) + 1
			var size: int = (record["claimed"] as Array).size()
			for other: StringName in shared:
				if shared[other] >= RuleSettings.of(layout).give_way * size and shared[other] >= RuleSettings.of(layout).give_way * sizes[other]:
					instead = other
		var owner: StringName = added_to.get(str((record["claimed"] as Array)[0]), &"") if not (record["claimed"] as Array).is_empty() else &""
		if instead.is_empty() and not owner.is_empty() and (record["claimed"] as Array).all(func(room: String) -> bool: return added_to.get(room, &"") == owner):
			instead = owner
		if instead.is_empty():
			kept.append(record)
		else:
			layout.superseded[record["id"]] = instead
	repoint_superseded(layout)
	return kept

static func repoint_superseded(layout: MapLayout) -> void:
	if layout.superseded.is_empty() or layout.places.hand.is_empty():
		return
	var copied: bool = false
	var keys: Array = layout.places.hand.keys()
	keys.sort()
	for key: Variant in keys:
		var entry: Variant = layout.places.hand[key]
		if not entry is Dictionary:
			continue
		var local: Variant = (entry as Dictionary).get("local")
		var local_space := StringName(str((local as Dictionary).get("space", ""))) if local is Dictionary else &""
		if not layout.superseded.has(local_space):
			continue
		if not copied:
			layout.places.hand = layout.places.hand.duplicate()
			copied = true
		var moved: Dictionary = (entry as Dictionary).duplicate(true)
		SpaceSchema.repoint_room(moved, str(local_space), str(layout.superseded[local_space]))
		if SpaceSchema.place_in(entry, str(local_space)).has("at"):
			layout.repointed_positions.append({"room": str(key), "field": "local", "from": str(local_space), "to": str(layout.superseded[local_space])})
		if SpaceSchema.size_frame(entry) == str(local_space):
			layout.repointed_positions.append({"room": str(key), "field": "size", "from": str(local_space), "to": str(layout.superseded[local_space])})
		layout.places.hand[key] = moved

static func rules_entries(entries: Dictionary[StringName, Dictionary]) -> Dictionary[StringName, Dictionary]:
	var result: Dictionary[StringName, Dictionary] = {}
	for id: StringName in entries:
		result[id] = entries[id].duplicate()
	return result

static func resolve_entry(layout: MapLayout, id: StringName, entry: Dictionary, found: Dictionary = {}) -> Dictionary:
	entry = OverlaySchema.without_auto(entry)
	if SpaceIds.is_rejected(entry):
		layout.rejected.append(id)
		return {}
	var claimed: Dictionary[String, bool] = {}
	var rule: String = str(entry.get("rule", ""))
	var seed: String = ""
	var by_hand: bool = found.is_empty() or SpaceSchema.hand_picks_rooms(entry)
	var members: Array[String] = []
	if not rule.is_empty():
		if not rule in MapLayout.RULES:
			layout.warnings.append("Space %s: unknown rule %s" % [id, rule])
			return {}
		seed = MapLayout.resolve_key(layout, str(entry.get("seed", "")))
		if seed.is_empty():
			layout.warnings.append("Space %s: its seed %s is not in this map" % [id, entry.get("seed", "")])
			return {}
		for room: String in displaced_patch(layout, seed):
			claimed[room] = true
	if not by_hand:
		rule = str(found.get("rule", ""))
		for room: String in found.get("members", []):
			claimed[room] = true
	var changed: bool = by_hand
	for field: String in ["rooms", "add"]:
		for key: Variant in entry.get(field, []):
			var room: String = MapLayout.resolve_key(layout, str(key))
			if room.is_empty():
				layout.warnings.append("Space %s names room %s, which this map lacks" % [id, key])
				continue
			claimed[room] = true
			changed = true
	for key: Variant in entry.get("remove", []):
		claimed.erase(MapLayout.resolve_key(layout, str(key)))
		changed = true
	if claimed.is_empty():
		layout.warnings.append("Space %s has no rooms in this map" % id)
		return {}
	var cell_of: Callable = func(room: String) -> Variant: return layout.mmapper_cell(room) if layout.rooms.has(room) else null
	var hand_front: bool = entry.get("front") is String and not str(entry["front"]).is_empty()
	var found_front: String = str(found["front"]) if found.get("front") is String else ""
	var found_targets: Callable = func(room: String, direction: String) -> Array:
		return ExitRule.of_room(layout.rooms, room, direction) if layout.rooms.has(room) else []
	var found_inside: String = "" if found.is_empty() else SpaceIds.room_inside(found, found_targets, cell_of)
	var said_way: PackedStringArray = SpaceIds.way_of(str(entry["front"]) if hand_front else found_front)
	var inside_said: bool = (hand_front and entry.get("into") is String) or (not hand_front and not found_front.is_empty())
	var inside: String = (str(entry["into"]) if entry.get("into") is String else "") if hand_front else (found_inside if not found_front.is_empty() else "")
	var base: Variant = SpaceIds.base_of(entry.get("frame", found.get("frame") if not hand_front else null))
	var main_room: String = MapLayout.resolve_key(layout, said_way[0])
	var said_side: String = said_way[1]
	var side: int = MapLayout.HORIZONTAL.find(said_side)
	var way: String = said_side if said_side in MapLayout.VERTICAL else ""
	var entrance: String = MapLayout.resolve_key(layout, inside)
	var way_out_only: bool = false
	var entered: bool = not said_way[0].is_empty()
	if entered and main_room.is_empty():
		layout.warnings.append("Space %s: the room %s it was entered from is not in this map" % [id, said_way[0]])
	if not main_room.is_empty():
		if claimed.has(main_room):
			layout.warnings.append("Space %s: its front room %s is one of its own rooms" % [id, main_room])
			return {}
		if entrance.is_empty():
			var directions: Array[String] = []
			if side >= 0 or not way.is_empty():
				directions.append(said_side)
			else:
				directions.assign(MapLayout.HORIZONTAL + MapLayout.VERTICAL)
			for direction: String in directions:
				var targets: Array[String] = ExitRule.of_room(layout.rooms, main_room, direction)
				if base != null and entrance.is_empty() and not inside_said and (side >= 0 or not way.is_empty()):
					var ordered: Array = claimed.keys()
					ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
					entrance = SpaceIds.way_into(targets, claimed, ordered, base, cell_of)
				for target: String in targets:
					if entrance.is_empty() and claimed.has(target):
						entrance = target
						if side < 0 and way.is_empty():
							side = MapLayout.HORIZONTAL.find(direction)
							way = direction if direction in MapLayout.VERTICAL else ""
			if entrance.is_empty() and not inside_said and not said_side.is_empty() and ExitRule.of_room(layout.rooms, main_room, said_side).is_empty():
				var back: String = MapPresentation.opposite(said_side)
				var ordered: Array = claimed.keys()
				ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
				for room: String in ordered:
					if main_room in ExitRule.of_room(layout.rooms, room, back):
						entrance = room
						way_out_only = true
						break
		if side < 0 and way.is_empty():
			for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
				if entrance in ExitRule.of_room(layout.rooms, main_room, direction):
					side = MapLayout.HORIZONTAL.find(direction)
					way = direction if direction in MapLayout.VERTICAL else ""
					break
		if side < 0 and way.is_empty() and not entrance.is_empty():
			for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
				if main_room in ExitRule.of_room(layout.rooms, entrance, direction):
					var back: String = MapPresentation.opposite(direction)
					side = MapLayout.HORIZONTAL.find(back)
					way = back if back in MapLayout.VERTICAL else ""
					break
		if side < 0 and way.is_empty():
			layout.warnings.append("Space %s: no side of its front room leads in; taken as north" % id)
			side = 1
		if not hand_front and side >= 0 and not (layout.rooms[main_room]["exits"] as Dictionary).has(MapLayout.HORIZONTAL[side]):
			var way_in: Array = way_in_of(layout, claimed)
			if not way_in.is_empty():
				main_room = way_in[0]
				side = MapLayout.HORIZONTAL.find(way_in[1])
				way = way_in[1] if way_in[1] in MapLayout.VERTICAL else ""
				entrance = way_in[2]
	members.assign(claimed.keys())
	if changed:
		members.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	if entrance.is_empty() and main_room.is_empty():
		var shown_by: String = found_inside if found_front.is_empty() else ""
		entrance = shown_by if claimed.has(shown_by) else members[0]
	var way_in: Array = way_in_of(layout, claimed) if way_out_only else []
	var frame_seed: String = str(way_in[2]) if way_in.size() > 2 else entrance
	if not claimed.has(entrance):
		entrance = ""
	var merged: Dictionary = {}
	for field: String in ["name", "family", "icon", "evidence", "origin", "frame", "number"]:
		if found.has(field):
			merged[field] = found[field]
	if hand_front and not entry.has("frame"):
		merged.erase("frame")
	MapOverlay.merge_patch(merged, entry)
	var direction: String = "" if main_room.is_empty() else (way if not way.is_empty() else (MapLayout.HORIZONTAL[side] if side >= 0 else ""))
	merged_front(layout, merged, hand_front, main_room, direction)
	return {"id": id, "family": str(merged.get("family", "")), "entry": merged, "hand": entry, "found": found, "claimed": members,
		"front": {"room": main_room, "dir": direction, "to": entrance}, "entered": entered, "frame_seed": frame_seed,
		"rule": rule, "seed": seed, "origin": str(merged.get("origin", "hand")), "evidence": str(merged.get("evidence", ""))}

static func settle_front(layout: MapLayout, record: Dictionary, holder: Dictionary[String, StringName]) -> bool:
	var own: Array = record["members"]
	if own.is_empty():
		layout.warnings.append("Space %s: every room it names is a smaller space's" % record["id"])
		return false
	if not record.has("said_front"):
		record["said_front"] = (record["front"] as Dictionary).duplicate()
	var said: Dictionary = record["said_front"]
	record["front"] = said.duplicate()
	if holder.get(str(said["to"]), &"") == record["id"] and (not str(said["room"]).is_empty() or not bool(record.get("entered", false))):
		return true
	if not bool(record.get("entered", false)):
		record["front"]["to"] = own[0]
		return true
	var held: Dictionary[String, bool] = {}
	for room: String in own:
		held[room] = true
	var way: Array = way_in_of(layout, held)
	var was: String = "%s %s" % [said["room"], said["dir"]]
	if way.is_empty():
		layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now, and no other way does; drawn only from inside" % [record["id"], was])
		record["front"] = {"room": "", "dir": "", "to": own[0]}
		return true
	layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now; entered by %s %s" % [record["id"], was, way[0], way[1]])
	record["front"] = {"room": way[0], "dir": str(way[1]), "to": way[2]}
	return true

static func parent_of(layout: MapLayout, record: Dictionary, holder: Dictionary[String, StringName], by_id: Dictionary[StringName, Dictionary]) -> StringName:
	var hand: Dictionary = record["hand"]
	if hand.get("parent") is String:
		var stored := StringName(str(hand["parent"]))
		if stored.is_empty():
			return MapLayout.WORLD
		if by_id.has(stored) and stored != record["id"]:
			return stored
		layout.warnings.append("Space %s: its parent %s is laid out nowhere; nested by its way in" % [record["id"], stored])
	var main_room: String = SpaceSchema.front_room(record)
	return holder.get(main_room, MapLayout.WORLD) if not main_room.is_empty() else MapLayout.WORLD

static func way_in_of(layout: MapLayout, claimed: Dictionary[String, bool]) -> Array:
	layout.build_incoming()
	var outside: Dictionary[String, bool] = {}
	for room: String in claimed:
		for source: String in layout.frames.incoming.get(room, []):
			if not claimed.has(source):
				outside[source] = true
	var rooms: Array[String] = outside.keys()
	rooms.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for directions: Array in [MapLayout.HORIZONTAL, MapLayout.VERTICAL]:
		for room: String in rooms:
			for direction: String in directions:
				for target: String in ExitRule.of_room(layout.rooms, room, direction):
					if claimed.has(target):
						return [room, direction, target]
	return []

static func displaced_patch(layout: MapLayout, seed: String, cut: int = -1) -> Array[String]:
	if cut < 0:
		cut = RuleSettings.of(layout).space_cut
	var seen: Dictionary[String, bool] = {seed: true}
	var queue: Array[String] = [seed]
	var head: int = 0
	while true:
		while head < queue.size():
			var room: String = queue[head]
			head += 1
			var here: Vector3i = layout.mmapper_cell(room)
			for direction: String in layout.rooms[room]["exits"]:
				if not direction in MapLayout.HORIZONTAL and not direction in MapLayout.VERTICAL:
					continue
				for other: String in ExitRule.of_room(layout.rooms, room, direction):
					if seen.has(other):
						continue
					var there: Vector3i = layout.mmapper_cell(other)
					if absi(there.x - here.x) + absi(there.y - here.y) + absi(there.z - here.z) >= cut:
						continue
					seen[other] = true
					queue.append(other)
		var joining: Array[String] = sources_near(layout, seen, cut)
		if joining.is_empty():
			break
		for room: String in joining:
			seen[room] = true
			queue.append(room)
	return queue

static func sources_near(layout: MapLayout, found: Dictionary[String, bool], cut: int) -> Array[String]:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for room: String in found:
		var cell: Vector3i = layout.mmapper_cell(room)
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	if layout.frames.levels_rooms != layout.rooms.size():
		var seen_levels: Dictionary[int, bool] = {}
		for cell: Vector3i in layout.cells:
			seen_levels[cell.z] = true
		layout.frames.levels.assign(seen_levels.keys())
		layout.frames.levels_rooms = layout.rooms.size()
	var joining: Array[String] = []
	for z: int in layout.frames.levels:
		for y: int in range(low.y - cut + 1, high.y + cut):
			for x: int in range(low.x - cut + 1, high.x + cut):
				for source: String in layout.cells.get(Vector3i(x, y, z), []):
					if found.has(source) or source in joining:
						continue
					for direction: String in layout.rooms[source]["exits"]:
						if not direction in MapLayout.HORIZONTAL and not direction in MapLayout.VERTICAL:
							continue
						var leads: bool = false
						for target: String in ExitRule.of_room(layout.rooms, source, direction):
							var there: Vector3i = layout.mmapper_cell(target)
							if found.has(target) and absi(there.x - x) + absi(there.y - y) + absi(there.z - z) < cut:
								leads = true
						if leads:
							joining.append(source)
							break
	return joining
