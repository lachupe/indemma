class_name SpaceIds
extends RefCounted


const POSITION_STOREYS: float = 64.0

const REJECTED: String = "rejected"

const PREFIX: String = "space:"

static func names_space(value: Variant) -> bool:
	return value is String and (value as String).begins_with(PREFIX)

static func is_rejected(entry: Variant) -> bool:
	return entry is Dictionary and str((entry as Dictionary).get("state", "")) == REJECTED

static func names_members(entry: Variant) -> bool:
	return entry is Dictionary and ((entry as Dictionary).has("rooms") or (entry as Dictionary).has("add") or (entry as Dictionary).has("remove"))

static func hand_owned(entry: Variant, id: String, stored: Variant) -> bool:
	return entry is Dictionary and (entry as Dictionary).has("rooms") and not is_rejected(entry) \
		and not (stored is Dictionary and (stored as Dictionary).has(id))


static func slug(name: String) -> String:
	var lower: String = name.to_lower()
	var out: String = ""
	var gap: bool = false
	for index: int in range(lower.length()):
		var code: int = lower.unicode_at(index)
		var plain: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if plain:
			if gap and not out.is_empty():
				out += "-"
			out += char(code)
			gap = false
		else:
			gap = true
	return out if not out.is_empty() else "place"

static func mint(name: String, taken: Dictionary) -> String:
	var base: String = PREFIX + slug(name)
	if not taken.has(base):
		return base
	var number: int = 2
	while taken.has("%s-%d" % [base, number]):
		number += 1
	return "%s-%d" % [base, number]

static func made_up_name(family: String, zone: String, number: int) -> String:
	return "a %s in %s #%d" % [family if not family.is_empty() else "place", zone if not zone.is_empty() else "the wild", number]


static func way_key(room: String, direction: String) -> String:
	return "%s %s" % [room, direction]

static func way_of(key: String) -> PackedStringArray:
	var cut: int = key.rfind(" ")
	if cut <= 0:
		return PackedStringArray(["", ""])
	return PackedStringArray([key.left(cut), key.substr(cut + 1)])

static func way_into(targets: Array, members: Dictionary, ordered: Array, base: Variant, cell_of: Callable) -> String:
	var first: String = ""
	for target: Variant in targets:
		if not members.has(str(target)):
			continue
		if first.is_empty():
			first = str(target)
		if base is Vector3i and cell_of.call(str(target)) == base:
			return str(target)
	var at_base: String = member_at(ordered, base, cell_of)
	return at_base if not at_base.is_empty() else first

static func member_at(ordered: Array, base: Variant, cell_of: Callable) -> String:
	if not base is Vector3i:
		return ""
	for room: Variant in ordered:
		if cell_of.call(str(room)) == base:
			return str(room)
	return ""

static func base_of(frame: Variant) -> Variant:
	if frame is Dictionary and valid_frame(frame):
		var base: Array = (frame as Dictionary)["base"]
		return Vector3i(int(base[0]), int(base[1]), int(base[2]))
	return null


static func room_inside(entry: Dictionary, targets: Callable, cell_of: Callable) -> String:
	var members: Array = entry.get("members", [])
	var first: String = str(members[0]) if not members.is_empty() else ""
	if entry.get("into") is String and not str(entry["into"]).is_empty():
		return str(entry["into"])
	var base: Variant = base_of(entry.get("frame"))
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	if front.is_empty():
		var at_base: String = member_at(members, base, cell_of)
		return at_base if not at_base.is_empty() else first
	var held: Dictionary = {}
	for room: Variant in members:
		held[str(room)] = true
	var way: PackedStringArray = way_of(front)
	var found: String = way_into(targets.call(way[0], way[1]), held, members, base, cell_of)
	return found if not found.is_empty() else first

static func seeded_frame(seed: String, members: Array, open: bool, cell_of: Callable) -> Dictionary:
	var at: Variant = cell_of.call(seed)
	if not at is Vector3i:
		return {}
	var base: Vector3i = at
	var frame: Dictionary = {"base": [base.x, base.y, base.z]}
	if open:
		var toward: Array = [1, 0, 0]
		for room: Variant in members:
			var there: Variant = cell_of.call(str(room))
			if str(room) == seed or not there is Vector3i:
				continue
			var offset: Vector3i = (there as Vector3i) - base
			if absi(offset.y) > absi(offset.x):
				toward = [0, 1 if offset.y > 0 else -1, 0]
			elif offset.x != 0:
				toward = [1 if offset.x > 0 else -1, 0, 0]
			break
		frame["toward"] = toward
	return frame

static func put_front(entry: Dictionary, room: String, side: String, inside: String, targets: Callable, cell_of: Callable) -> void:
	if not room.is_empty():
		entry["front"] = way_key(room, side)
	var frame: Dictionary = seeded_frame(inside, entry.get("members", []), bool(entry.get("open", false)), cell_of)
	if not frame.is_empty():
		entry["frame"] = frame
	if not inside.is_empty() and room_inside(entry, targets, cell_of) != inside:
		entry["into"] = inside


static func stored_key(key: String) -> bool:
	return key.contains(":") and not key.begins_with(RoomKey.SERVER_PREFIX)

static func bound_key(key: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	if catalogue == null or not stored_key(key):
		return key
	var id: String = catalogue.room_of_key(key, source)
	return id if not id.is_empty() else key

static func map_space_id(id: String, translate: Callable) -> String:
	var cut: int = id.find(":")
	if cut <= 0:
		return id
	var rest: String = id.substr(cut + 1)
	var suffix: String = ""
	var mark: int = rest.rfind("#")
	if mark >= 0 and rest.substr(mark + 1).is_valid_int():
		suffix = rest.substr(mark)
		rest = rest.left(mark)
	var parts: PackedStringArray = rest.split(">")
	for index: int in range(parts.size()):
		parts[index] = str(translate.call(parts[index]))
	return id.left(cut + 1) + ">".join(parts) + suffix

static func bound_space_id(id: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	return map_space_id(id, func(part: String) -> String: return bound_key(part, catalogue, source))

static func valid_frame(value: Variant) -> bool:
	if not value is Dictionary or not (value as Dictionary).has("base"):
		return false
	for key: Variant in value:
		if not str(key) in ["base", "toward"]:
			return false
	var whole: Callable = func(axis: Variant) -> bool: return ((axis is float or axis is int) and is_finite(float(axis))) and float(axis) == floorf(float(axis))
	var base: Variant = value["base"]
	if not base is Array or (base as Array).size() != 3 or not (base as Array).all(whole) or absf(float(base[2])) > POSITION_STOREYS:
		return false
	if not (value as Dictionary).has("toward"):
		return true
	var toward: Variant = value["toward"]
	return toward is Array and (toward as Array).size() == 3 and (toward as Array).all(whole) \
		and absi(int(toward[0])) + absi(int(toward[1])) == 1 and int(toward[2]) == 0

const KEEP_SHARE: float = 0.5
