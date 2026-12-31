class_name SpaceIds
extends RefCounted
const LapSpy_space_ids = preload("res://tools/lap_spy.gd")


const POSITION_STOREYS: float = 64.0

const REJECTED: String = "rejected"

const PREFIX: String = "space:"

static func names_space(value: Variant) -> bool:
	LapSpy_space_ids.lap("space_ids:12")
	return value is String and (value as String).begins_with(PREFIX)

static func is_rejected(entry: Variant) -> bool:
	LapSpy_space_ids.lap("space_ids:15")
	return entry is Dictionary and str((entry as Dictionary).get("state", "")) == REJECTED

static func holds_apart(entry: Variant) -> bool:
	LapSpy_space_ids.lap("space_ids:18")
	return is_rejected(entry) or entry is Dictionary and ((entry as Dictionary).has("rooms") or (entry as Dictionary).has("remove"))

static func hand_owned(entry: Variant, id: String, stored: Variant) -> bool:
	LapSpy_space_ids.lap("space_ids:21")
	return entry is Dictionary and (entry as Dictionary).has("rooms") and not is_rejected(entry) \
		and not (stored is Dictionary and (stored as Dictionary).has(id))


static func slug(name: String) -> String:
	LapSpy_space_ids.lap("space_ids:26")
	var lower: String = name.to_lower()
	LapSpy_space_ids.lap("space_ids:27")
	var out: String = ""
	LapSpy_space_ids.lap("space_ids:28")
	var gap: bool = false
	LapSpy_space_ids.lap("space_ids:29")
	for index: int in range(lower.length()):
		LapSpy_space_ids.lap("space_ids:30")
		var code: int = lower.unicode_at(index)
		LapSpy_space_ids.lap("space_ids:31")
		var plain: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		LapSpy_space_ids.lap("space_ids:32")
		if plain:
			LapSpy_space_ids.lap("space_ids:33")
			if gap and not out.is_empty():
				LapSpy_space_ids.lap("space_ids:34")
				out += "-"
			LapSpy_space_ids.lap("space_ids:35")
			out += char(code)
			LapSpy_space_ids.lap("space_ids:36")
			gap = false
		else:
			LapSpy_space_ids.lap("space_ids:38")
			gap = true
	LapSpy_space_ids.lap("space_ids:39")
	return out if not out.is_empty() else "place"

static func mint(name: String, taken: Dictionary) -> String:
	LapSpy_space_ids.lap("space_ids:42")
	var base: String = PREFIX + slug(name)
	LapSpy_space_ids.lap("space_ids:43")
	if not taken.has(base):
		LapSpy_space_ids.lap("space_ids:44")
		return base
	LapSpy_space_ids.lap("space_ids:45")
	var number: int = 2
	LapSpy_space_ids.lap("space_ids:46")
	while taken.has("%s-%d" % [base, number]):
		LapSpy_space_ids.lap("space_ids:47")
		number += 1
	LapSpy_space_ids.lap("space_ids:48")
	return "%s-%d" % [base, number]

static func made_up_name(family: String, zone: String, number: int) -> String:
	LapSpy_space_ids.lap("space_ids:51")
	return "a %s in %s #%d" % [family if not family.is_empty() else "place", zone if not zone.is_empty() else "the wild", number]


static func way_key(room: String, direction: String) -> String:
	LapSpy_space_ids.lap("space_ids:55")
	return "%s %s" % [room, direction]

static func way_of(key: String) -> PackedStringArray:
	LapSpy_space_ids.lap("space_ids:58")
	var cut: int = key.rfind(" ")
	LapSpy_space_ids.lap("space_ids:59")
	if cut <= 0:
		LapSpy_space_ids.lap("space_ids:60")
		return PackedStringArray(["", ""])
	LapSpy_space_ids.lap("space_ids:61")
	return PackedStringArray([key.left(cut), key.substr(cut + 1)])

static func way_into(targets: Array, members: Dictionary, ordered: Array, base: Variant, cell_of: Callable) -> String:
	LapSpy_space_ids.lap("space_ids:64")
	var first: String = ""
	LapSpy_space_ids.lap("space_ids:65")
	for target: Variant in targets:
		LapSpy_space_ids.lap("space_ids:66")
		if not members.has(str(target)):
			LapSpy_space_ids.lap("space_ids:67")
			continue
		LapSpy_space_ids.lap("space_ids:68")
		if first.is_empty():
			LapSpy_space_ids.lap("space_ids:69")
			first = str(target)
		LapSpy_space_ids.lap("space_ids:70")
		if base is Vector3i and cell_of.call(str(target)) == base:
			LapSpy_space_ids.lap("space_ids:71")
			return str(target)
	LapSpy_space_ids.lap("space_ids:72")
	var at_base: String = member_at(ordered, base, cell_of)
	LapSpy_space_ids.lap("space_ids:73")
	return at_base if not at_base.is_empty() else first

static func member_at(ordered: Array, base: Variant, cell_of: Callable) -> String:
	LapSpy_space_ids.lap("space_ids:76")
	if not base is Vector3i:
		LapSpy_space_ids.lap("space_ids:77")
		return ""
	LapSpy_space_ids.lap("space_ids:78")
	for room: Variant in ordered:
		LapSpy_space_ids.lap("space_ids:79")
		if cell_of.call(str(room)) == base:
			LapSpy_space_ids.lap("space_ids:80")
			return str(room)
	LapSpy_space_ids.lap("space_ids:81")
	return ""

static func base_of(frame: Variant) -> Variant:
	LapSpy_space_ids.lap("space_ids:84")
	if frame is Dictionary and valid_frame(frame):
		LapSpy_space_ids.lap("space_ids:85")
		var base: Array = (frame as Dictionary)["base"]
		LapSpy_space_ids.lap("space_ids:86")
		return Vector3i(int(base[0]), int(base[1]), int(base[2]))
	LapSpy_space_ids.lap("space_ids:87")
	return null


static func room_inside(entry: Dictionary, targets: Callable, cell_of: Callable) -> String:
	LapSpy_space_ids.lap("space_ids:91")
	var members: Array = entry.get("members", [])
	LapSpy_space_ids.lap("space_ids:92")
	var first: String = str(members[0]) if not members.is_empty() else ""
	LapSpy_space_ids.lap("space_ids:93")
	if entry.get("into") is String and not str(entry["into"]).is_empty():
		LapSpy_space_ids.lap("space_ids:94")
		return str(entry["into"])
	LapSpy_space_ids.lap("space_ids:95")
	var base: Variant = base_of(entry.get("frame"))
	LapSpy_space_ids.lap("space_ids:96")
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	LapSpy_space_ids.lap("space_ids:97")
	if front.is_empty():
		LapSpy_space_ids.lap("space_ids:98")
		var at_base: String = member_at(members, base, cell_of)
		LapSpy_space_ids.lap("space_ids:99")
		return at_base if not at_base.is_empty() else first
	LapSpy_space_ids.lap("space_ids:100")
	var held: Dictionary = {}
	LapSpy_space_ids.lap("space_ids:101")
	for room: Variant in members:
		LapSpy_space_ids.lap("space_ids:102")
		held[str(room)] = true
	LapSpy_space_ids.lap("space_ids:103")
	var way: PackedStringArray = way_of(front)
	LapSpy_space_ids.lap("space_ids:104")
	var found: String = way_into(targets.call(way[0], way[1]), held, members, base, cell_of)
	LapSpy_space_ids.lap("space_ids:105")
	return found if not found.is_empty() else first

static func seeded_frame(seed: String, members: Array, open: bool, cell_of: Callable) -> Dictionary:
	LapSpy_space_ids.lap("space_ids:108")
	var at: Variant = cell_of.call(seed)
	LapSpy_space_ids.lap("space_ids:109")
	if not at is Vector3i:
		LapSpy_space_ids.lap("space_ids:110")
		return {}
	LapSpy_space_ids.lap("space_ids:111")
	var base: Vector3i = at
	LapSpy_space_ids.lap("space_ids:112")
	var frame: Dictionary = {"base": [base.x, base.y, base.z]}
	LapSpy_space_ids.lap("space_ids:113")
	if open:
		LapSpy_space_ids.lap("space_ids:114")
		var toward: Array = [1, 0, 0]
		LapSpy_space_ids.lap("space_ids:115")
		for room: Variant in members:
			LapSpy_space_ids.lap("space_ids:116")
			var there: Variant = cell_of.call(str(room))
			LapSpy_space_ids.lap("space_ids:117")
			if str(room) == seed or not there is Vector3i:
				LapSpy_space_ids.lap("space_ids:118")
				continue
			LapSpy_space_ids.lap("space_ids:119")
			var offset: Vector3i = (there as Vector3i) - base
			LapSpy_space_ids.lap("space_ids:120")
			if absi(offset.y) > absi(offset.x):
				LapSpy_space_ids.lap("space_ids:121")
				toward = [0, 1 if offset.y > 0 else -1, 0]
			elif offset.x != 0:
				LapSpy_space_ids.lap("space_ids:123")
				toward = [1 if offset.x > 0 else -1, 0, 0]
			LapSpy_space_ids.lap("space_ids:124")
			break
		LapSpy_space_ids.lap("space_ids:125")
		frame["toward"] = toward
	LapSpy_space_ids.lap("space_ids:126")
	return frame

static func put_front(entry: Dictionary, room: String, side: String, inside: String, targets: Callable, cell_of: Callable) -> void:
	LapSpy_space_ids.lap("space_ids:129")
	if not room.is_empty():
		LapSpy_space_ids.lap("space_ids:130")
		entry["front"] = way_key(room, side)
	LapSpy_space_ids.lap("space_ids:131")
	var frame: Dictionary = seeded_frame(inside, entry.get("members", []), bool(entry.get("open", false)), cell_of)
	LapSpy_space_ids.lap("space_ids:132")
	if not frame.is_empty():
		LapSpy_space_ids.lap("space_ids:133")
		entry["frame"] = frame
	LapSpy_space_ids.lap("space_ids:134")
	if not inside.is_empty() and room_inside(entry, targets, cell_of) != inside:
		LapSpy_space_ids.lap("space_ids:135")
		entry["into"] = inside


static func stored_key(key: String) -> bool:
	LapSpy_space_ids.lap("space_ids:139")
	return key.contains(":") and not key.begins_with(RoomKey.SERVER_PREFIX)

static func bound_key(key: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	LapSpy_space_ids.lap("space_ids:142")
	if catalogue == null or not stored_key(key):
		LapSpy_space_ids.lap("space_ids:143")
		return key
	LapSpy_space_ids.lap("space_ids:144")
	var id: String = catalogue.room_of_key(key, source)
	LapSpy_space_ids.lap("space_ids:145")
	return id if not id.is_empty() else key

static func map_space_id(id: String, translate: Callable) -> String:
	LapSpy_space_ids.lap("space_ids:148")
	var cut: int = id.find(":")
	LapSpy_space_ids.lap("space_ids:149")
	if cut <= 0:
		LapSpy_space_ids.lap("space_ids:150")
		return id
	LapSpy_space_ids.lap("space_ids:151")
	var rest: String = id.substr(cut + 1)
	LapSpy_space_ids.lap("space_ids:152")
	var suffix: String = ""
	LapSpy_space_ids.lap("space_ids:153")
	var mark: int = rest.rfind("#")
	LapSpy_space_ids.lap("space_ids:154")
	if mark >= 0 and rest.substr(mark + 1).is_valid_int():
		LapSpy_space_ids.lap("space_ids:155")
		suffix = rest.substr(mark)
		LapSpy_space_ids.lap("space_ids:156")
		rest = rest.left(mark)
	LapSpy_space_ids.lap("space_ids:157")
	var parts: PackedStringArray = rest.split(">")
	LapSpy_space_ids.lap("space_ids:158")
	for index: int in range(parts.size()):
		LapSpy_space_ids.lap("space_ids:159")
		parts[index] = str(translate.call(parts[index]))
	LapSpy_space_ids.lap("space_ids:160")
	return id.left(cut + 1) + ">".join(parts) + suffix

static func bound_space_id(id: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	LapSpy_space_ids.lap("space_ids:163")
	return map_space_id(id, func(part: String) -> String: return bound_key(part, catalogue, source))

static func valid_frame(value: Variant) -> bool:
	LapSpy_space_ids.lap("space_ids:166")
	if not value is Dictionary or not (value as Dictionary).has("base"):
		LapSpy_space_ids.lap("space_ids:167")
		return false
	LapSpy_space_ids.lap("space_ids:168")
	for key: Variant in value:
		LapSpy_space_ids.lap("space_ids:169")
		if not str(key) in ["base", "toward"]:
			LapSpy_space_ids.lap("space_ids:170")
			return false
	LapSpy_space_ids.lap("space_ids:171")
	var whole: Callable = func(axis: Variant) -> bool: return ((axis is float or axis is int) and is_finite(float(axis))) and float(axis) == floorf(float(axis))
	LapSpy_space_ids.lap("space_ids:172")
	var base: Variant = value["base"]
	LapSpy_space_ids.lap("space_ids:173")
	if not base is Array or (base as Array).size() != 3 or not (base as Array).all(whole) or absf(float(base[2])) > POSITION_STOREYS:
		LapSpy_space_ids.lap("space_ids:174")
		return false
	LapSpy_space_ids.lap("space_ids:175")
	if not (value as Dictionary).has("toward"):
		LapSpy_space_ids.lap("space_ids:176")
		return true
	LapSpy_space_ids.lap("space_ids:177")
	var toward: Variant = value["toward"]
	LapSpy_space_ids.lap("space_ids:178")
	return toward is Array and (toward as Array).size() == 3 and (toward as Array).all(whole) \
		and absi(int(toward[0])) + absi(int(toward[1])) == 1 and int(toward[2]) == 0

const KEEP_SHARE: float = 0.5
