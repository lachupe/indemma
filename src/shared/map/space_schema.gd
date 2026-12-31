class_name SpaceSchema
extends RefCounted
const LapSpy_space_schema = preload("res://tools/lap_spy.gd")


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
const LOOK_UNSEEN: String = "unseen"
const DOOR_ONLY_LOOKS: Array[String] = [LOOK_DOOR, LOOK_UNSEEN]
const UNITS: float = Grid.SIZE
const MAIN_WAY: String = "front"
const OFFSET: String = "offset"


static func hand_picks_rooms(entry: Variant) -> bool:
	LapSpy_space_schema.lap("space_schema:23")
	return entry is Dictionary and ((entry as Dictionary).has("rule") or (entry as Dictionary).has("rooms"))

static func catalogue_targets(catalogue: MapCatalogue) -> Callable:
	LapSpy_space_schema.lap("space_schema:26")
	return func(room: String, direction: String) -> Array:
		LapSpy_space_schema.lap("space_schema:27")
		return catalogue.room_table.leads(room, direction) if catalogue != null and catalogue.room_table.has(room) else []

static func catalogue_cells(catalogue: MapCatalogue) -> Callable:
	LapSpy_space_schema.lap("space_schema:30")
	return func(room: String) -> Variant:
		LapSpy_space_schema.lap("space_schema:31")
		if catalogue == null or not catalogue.room_table.has(room):
			LapSpy_space_schema.lap("space_schema:32")
			return null
		LapSpy_space_schema.lap("space_schema:33")
		return catalogue.room_table.coordinate(room)

static func reframe(entry: Dictionary, frame: Dictionary, targets: Callable, cell_of: Callable) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:36")
	var inside: String = SpaceIds.room_inside(entry, targets, cell_of)
	LapSpy_space_schema.lap("space_schema:37")
	entry["frame"] = frame
	LapSpy_space_schema.lap("space_schema:38")
	entry.erase("into")
	LapSpy_space_schema.lap("space_schema:39")
	if not inside.is_empty() and SpaceIds.room_inside(entry, targets, cell_of) != inside:
		LapSpy_space_schema.lap("space_schema:40")
		entry["into"] = inside
	LapSpy_space_schema.lap("space_schema:41")
	return entry

static func front_said(entry: Dictionary) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:44")
	if not entry.get("portals") is Dictionary:
		LapSpy_space_schema.lap("space_schema:45")
		return {}
	LapSpy_space_schema.lap("space_schema:46")
	var portals: Dictionary = entry["portals"]
	LapSpy_space_schema.lap("space_schema:47")
	var said: Variant = portals.get(str(entry["front"])) if entry.get("front") is String and not str(entry["front"]).is_empty() else null
	LapSpy_space_schema.lap("space_schema:48")
	var main: Variant = portals.get(MAIN_WAY)
	LapSpy_space_schema.lap("space_schema:49")
	if not main is Dictionary:
		LapSpy_space_schema.lap("space_schema:50")
		return said if said is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:51")
	if not said is Dictionary:
		LapSpy_space_schema.lap("space_schema:52")
		return main
	LapSpy_space_schema.lap("space_schema:53")
	var both: Dictionary = (said as Dictionary).duplicate()
	LapSpy_space_schema.lap("space_schema:54")
	both.merge(main, true)
	LapSpy_space_schema.lap("space_schema:55")
	return both

static func said_display(entry: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:58")
	if str(front_said(entry).get("look", "")) in DOOR_ONLY_LOOKS:
		LapSpy_space_schema.lap("space_schema:59")
		return LEGEND_HOME
	LapSpy_space_schema.lap("space_schema:60")
	if not entry.has("display"):
		LapSpy_space_schema.lap("space_schema:61")
		return ""
	LapSpy_space_schema.lap("space_schema:62")
	return said_word(str(entry["display"]))

static func said_word(file_word: String) -> String:
	LapSpy_space_schema.lap("space_schema:65")
	for layout_word: String in DISPLAYS:
		LapSpy_space_schema.lap("space_schema:66")
		if DISPLAYS[layout_word] == file_word:
			LapSpy_space_schema.lap("space_schema:67")
			return layout_word
	LapSpy_space_schema.lap("space_schema:68")
	return file_word

static func says_display(entry: Dictionary) -> bool:
	LapSpy_space_schema.lap("space_schema:71")
	return entry.has("display") or str(front_said(entry).get("look", "")) in DOOR_ONLY_LOOKS

static func written_display(display: String) -> String:
	LapSpy_space_schema.lap("space_schema:74")
	return DISPLAYS.get(display, display)

static func said_fit(entry: Dictionary) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:77")
	var portal: Dictionary = front_said(entry)
	LapSpy_space_schema.lap("space_schema:78")
	var fit: Dictionary = {}
	LapSpy_space_schema.lap("space_schema:79")
	if portal.get("at") is Array:
		LapSpy_space_schema.lap("space_schema:80")
		fit["cell_at"] = (portal["at"] as Array).duplicate()
	LapSpy_space_schema.lap("space_schema:81")
	if portal.get(OFFSET) is Array:
		LapSpy_space_schema.lap("space_schema:82")
		fit["at"] = (portal[OFFSET] as Array).duplicate()
	LapSpy_space_schema.lap("space_schema:83")
	if portal.get("size") is Array:
		LapSpy_space_schema.lap("space_schema:84")
		fit["size"] = [float(portal["size"][0]) * UNITS, float(portal["size"][1]) * UNITS]
	LapSpy_space_schema.lap("space_schema:85")
	if portal.has("facing"):
		LapSpy_space_schema.lap("space_schema:86")
		fit["facing"] = portal["facing"]
	LapSpy_space_schema.lap("space_schema:87")
	if bool(portal.get("own", false)):
		LapSpy_space_schema.lap("space_schema:88")
		fit["own"] = true
	LapSpy_space_schema.lap("space_schema:89")
	if bool(portal.get("claim", false)):
		LapSpy_space_schema.lap("space_schema:90")
		fit["claim"] = true
	LapSpy_space_schema.lap("space_schema:91")
	if portal.has("over_line"):
		LapSpy_space_schema.lap("space_schema:92")
		fit["over_line"] = float(portal["over_line"])
	LapSpy_space_schema.lap("space_schema:93")
	return fit

static func said_nothing_outside(entry: Dictionary) -> bool:
	LapSpy_space_schema.lap("space_schema:96")
	return str(front_said(entry).get("look", "")) == LOOK_NONE

static func said_stands(entry: Dictionary) -> bool:
	LapSpy_space_schema.lap("space_schema:99")
	return str(front_said(entry).get("stands", "")) == "room"

static func said_ways(entry: Dictionary) -> Array:
	LapSpy_space_schema.lap("space_schema:102")
	var ways: Array = []
	LapSpy_space_schema.lap("space_schema:103")
	if not entry.get("portals") is Dictionary:
		LapSpy_space_schema.lap("space_schema:104")
		return ways
	LapSpy_space_schema.lap("space_schema:105")
	var portals: Dictionary = entry["portals"]
	LapSpy_space_schema.lap("space_schema:106")
	var front: String = str(entry["front"]) if entry.get("front") is String else ""
	LapSpy_space_schema.lap("space_schema:107")
	var keys: Array = portals.keys()
	LapSpy_space_schema.lap("space_schema:108")
	keys.sort()
	LapSpy_space_schema.lap("space_schema:109")
	for key: Variant in keys:
		LapSpy_space_schema.lap("space_schema:110")
		if str(key) == front or str(key) == MAIN_WAY or not portals[key] is Dictionary:
			LapSpy_space_schema.lap("space_schema:111")
			continue
		LapSpy_space_schema.lap("space_schema:112")
		var portal: Dictionary = portals[key]
		LapSpy_space_schema.lap("space_schema:113")
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		LapSpy_space_schema.lap("space_schema:114")
		var said: Dictionary = {"room": way[0], "side": way[1]}
		LapSpy_space_schema.lap("space_schema:115")
		var drawn: bool = portal.has("icon") or portal.has("model")
		LapSpy_space_schema.lap("space_schema:116")
		var look: String = str(portal.get("look", LOOK_MODEL if drawn else LOOK_NONE))
		LapSpy_space_schema.lap("space_schema:117")
		var placed: bool = portal.has("at") or portal.has("facing")
		LapSpy_space_schema.lap("space_schema:118")
		if look == LOOK_MODEL and not drawn:
			LapSpy_space_schema.lap("space_schema:119")
			said["display"] = "portal"
		elif look == LOOK_NONE and (drawn or (placed and portal.has("look"))):
			LapSpy_space_schema.lap("space_schema:121")
			said["display"] = "plain"
		LapSpy_space_schema.lap("space_schema:122")
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["sized", "size"], ["sized_front", "front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"], ["stands", "stands"]]:
			LapSpy_space_schema.lap("space_schema:124")
			if portal.has(pair[0]):
				LapSpy_space_schema.lap("space_schema:125")
				said[pair[1]] = portal[pair[0]]
		LapSpy_space_schema.lap("space_schema:126")
		ways.append(said)
	LapSpy_space_schema.lap("space_schema:127")
	return ways

static func move_front(entry: Dictionary, key: String, into: String) -> void:
	LapSpy_space_schema.lap("space_schema:130")
	var was: String = str(entry["front"]) if entry.get("front") is String else MAIN_WAY
	LapSpy_space_schema.lap("space_schema:131")
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:132")
	var front_portal: Variant = portals.get(was)
	LapSpy_space_schema.lap("space_schema:133")
	portals.erase(was)
	LapSpy_space_schema.lap("space_schema:134")
	portals.erase(key)
	LapSpy_space_schema.lap("space_schema:135")
	if front_portal is Dictionary and not (front_portal as Dictionary).is_empty() and not key.is_empty():
		LapSpy_space_schema.lap("space_schema:136")
		portals[key] = front_portal
	LapSpy_space_schema.lap("space_schema:137")
	if key.is_empty():
		LapSpy_space_schema.lap("space_schema:138")
		entry.erase("front")
	else:
		LapSpy_space_schema.lap("space_schema:140")
		entry["front"] = key
	LapSpy_space_schema.lap("space_schema:141")
	if into.is_empty():
		LapSpy_space_schema.lap("space_schema:142")
		entry.erase("into")
	else:
		LapSpy_space_schema.lap("space_schema:144")
		entry["into"] = into
	LapSpy_space_schema.lap("space_schema:145")
	if portals.is_empty():
		LapSpy_space_schema.lap("space_schema:146")
		entry.erase("portals")
	else:
		LapSpy_space_schema.lap("space_schema:148")
		entry["portals"] = portals

static func portal_said(entry: Dictionary, key: String) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:151")
	var portals: Variant = entry.get("portals")
	LapSpy_space_schema.lap("space_schema:152")
	var said: Variant = (portals as Dictionary).get(key) if portals is Dictionary else null
	LapSpy_space_schema.lap("space_schema:153")
	return (said as Dictionary).duplicate(true) if said is Dictionary else {}

static func put_portal(entry: Dictionary, key: String, portal: Dictionary) -> void:
	LapSpy_space_schema.lap("space_schema:156")
	var portals: Dictionary = (entry["portals"] as Dictionary).duplicate(true) if entry.get("portals") is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:157")
	if portal.is_empty():
		LapSpy_space_schema.lap("space_schema:158")
		portals.erase(key)
	else:
		LapSpy_space_schema.lap("space_schema:160")
		portals[key] = portal
	LapSpy_space_schema.lap("space_schema:161")
	if portals.is_empty():
		LapSpy_space_schema.lap("space_schema:162")
		entry.erase("portals")
	else:
		LapSpy_space_schema.lap("space_schema:164")
		entry["portals"] = portals


static func file_from_v4(candidate: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:168")
	candidate["schema"] = OverlaySchema.SCHEMA
	LapSpy_space_schema.lap("space_schema:169")
	var spaces: Variant = candidate.get("spaces", {})
	LapSpy_space_schema.lap("space_schema:170")
	if spaces is Dictionary:
		LapSpy_space_schema.lap("space_schema:171")
		for id: Variant in spaces:
			LapSpy_space_schema.lap("space_schema:172")
			if not spaces[id] is Dictionary:
				LapSpy_space_schema.lap("space_schema:173")
				return "Overlay entry spaces/%s must be an object" % id
	LapSpy_space_schema.lap("space_schema:174")
	return ""

static func file_to_v4(candidate: Dictionary, catalogue: MapCatalogue = null) -> String:
	LapSpy_space_schema.lap("space_schema:177")
	candidate["schema"] = OverlaySchema.SCHEMA
	LapSpy_space_schema.lap("space_schema:178")
	var spaces: Variant = candidate.get("spaces", {})
	LapSpy_space_schema.lap("space_schema:179")
	if spaces is Dictionary and catalogue != null and catalogue.layout != null:
		LapSpy_space_schema.lap("space_schema:180")
		var layout: MapLayout = catalogue.layout
		LapSpy_space_schema.lap("space_schema:181")
		for id: Variant in spaces:
			LapSpy_space_schema.lap("space_schema:182")
			var entry: Variant = spaces[id]
			LapSpy_space_schema.lap("space_schema:183")
			if not entry is Dictionary or not (entry as Dictionary).get("portals") is Dictionary:
				LapSpy_space_schema.lap("space_schema:184")
				continue
			LapSpy_space_schema.lap("space_schema:185")
			for key: Variant in entry["portals"]:
				LapSpy_space_schema.lap("space_schema:186")
				var portal: Variant = entry["portals"][key]
				LapSpy_space_schema.lap("space_schema:187")
				if not portal is Dictionary or not (portal as Dictionary).get(OFFSET) is Array:
					LapSpy_space_schema.lap("space_schema:188")
					continue
				LapSpy_space_schema.lap("space_schema:189")
				var room: String = MapLayout.resolve_key(layout, SpaceIds.way_of(str(key))[0]) if str(key) != MAIN_WAY \
					else str(layout.front_way(StringName(SpaceIds.bound_space_id(str(id), catalogue))).get("room", ""))
				LapSpy_space_schema.lap("space_schema:191")
				if room.is_empty() or not layout.room_table.has(room):
					LapSpy_space_schema.lap("space_schema:192")
					continue
				LapSpy_space_schema.lap("space_schema:193")
				var offset: Array = portal[OFFSET]
				LapSpy_space_schema.lap("space_schema:194")
				var centre: Vector2 = layout.centre_of(room) + Vector2(float(offset[0]), float(offset[1])) / UNITS
				LapSpy_space_schema.lap("space_schema:195")
				portal["at"] = [snappedf(centre.x, 0.0001), snappedf(centre.y, 0.0001)]
				LapSpy_space_schema.lap("space_schema:196")
				(portal as Dictionary).erase(OFFSET)
	LapSpy_space_schema.lap("space_schema:197")
	return ""


static func place_frame(entry: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:201")
	var local: Variant = entry.get("local")
	LapSpy_space_schema.lap("space_schema:202")
	if local is Dictionary and (local as Dictionary).has("at"):
		LapSpy_space_schema.lap("space_schema:203")
		return str((local as Dictionary).get("space", ""))
	LapSpy_space_schema.lap("space_schema:204")
	return ""

static func size_frame(entry: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:207")
	var size: Variant = entry.get("size")
	LapSpy_space_schema.lap("space_schema:208")
	if not size is Dictionary or str((size as Dictionary).get("in", "")) != "local":
		LapSpy_space_schema.lap("space_schema:209")
		return ""
	LapSpy_space_schema.lap("space_schema:210")
	var local: Variant = entry.get("local")
	LapSpy_space_schema.lap("space_schema:211")
	return str((local as Dictionary).get("space", "")) if local is Dictionary else ""

static func place_in(entry: Dictionary, frame: String) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:214")
	if frame.is_empty():
		LapSpy_space_schema.lap("space_schema:215")
		return (entry["position"] as Dictionary).duplicate(true) if entry.get("position") is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:216")
	var local: Variant = entry.get("local")
	LapSpy_space_schema.lap("space_schema:217")
	if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame or not (local as Dictionary).has("at"):
		LapSpy_space_schema.lap("space_schema:218")
		return {}
	LapSpy_space_schema.lap("space_schema:219")
	var line: Dictionary = (local as Dictionary).duplicate(true)
	LapSpy_space_schema.lap("space_schema:220")
	line.erase("space")
	LapSpy_space_schema.lap("space_schema:221")
	return line

static func place_of(entry: Dictionary) -> Array:
	LapSpy_space_schema.lap("space_schema:224")
	var frame: String = place_frame(entry)
	LapSpy_space_schema.lap("space_schema:225")
	var line: Dictionary = place_in(entry, frame)
	LapSpy_space_schema.lap("space_schema:226")
	if frame.is_empty() and line.is_empty():
		LapSpy_space_schema.lap("space_schema:227")
		return ["", {}]
	LapSpy_space_schema.lap("space_schema:228")
	return [frame, line]

static func put_place(entry: Dictionary, frame: String, line: Dictionary) -> void:
	LapSpy_space_schema.lap("space_schema:231")
	if frame.is_empty():
		LapSpy_space_schema.lap("space_schema:232")
		if line.is_empty():
			LapSpy_space_schema.lap("space_schema:233")
			entry.erase("position")
		else:
			LapSpy_space_schema.lap("space_schema:235")
			entry["position"] = line.duplicate(true)
		LapSpy_space_schema.lap("space_schema:236")
		return
	LapSpy_space_schema.lap("space_schema:237")
	if line.is_empty():
		LapSpy_space_schema.lap("space_schema:238")
		if place_frame(entry) == frame:
			LapSpy_space_schema.lap("space_schema:239")
			drop_local_place(entry)
		LapSpy_space_schema.lap("space_schema:240")
		return
	LapSpy_space_schema.lap("space_schema:241")
	var local: Dictionary = {"space": frame}
	LapSpy_space_schema.lap("space_schema:242")
	local.merge(line.duplicate(true), true)
	LapSpy_space_schema.lap("space_schema:243")
	local.erase("frame")
	LapSpy_space_schema.lap("space_schema:244")
	entry["local"] = local
	LapSpy_space_schema.lap("space_schema:245")
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local" and size_frame(entry) != frame:
		LapSpy_space_schema.lap("space_schema:246")
		entry.erase("size")

static func put_size(entry: Dictionary, frame: String, line: Dictionary) -> void:
	LapSpy_space_schema.lap("space_schema:249")
	if line.is_empty():
		LapSpy_space_schema.lap("space_schema:250")
		entry.erase("size")
		LapSpy_space_schema.lap("space_schema:251")
		var local: Variant = entry.get("local")
		LapSpy_space_schema.lap("space_schema:252")
		if local is Dictionary and not (local as Dictionary).has("at"):
			LapSpy_space_schema.lap("space_schema:253")
			entry.erase("local")
		LapSpy_space_schema.lap("space_schema:254")
		return
	LapSpy_space_schema.lap("space_schema:255")
	var size: Dictionary = line.duplicate(true)
	LapSpy_space_schema.lap("space_schema:256")
	size.erase("frame")
	LapSpy_space_schema.lap("space_schema:257")
	size.erase("in")
	LapSpy_space_schema.lap("space_schema:258")
	if not frame.is_empty():
		LapSpy_space_schema.lap("space_schema:259")
		size["in"] = "local"
		LapSpy_space_schema.lap("space_schema:260")
		var local: Variant = entry.get("local")
		LapSpy_space_schema.lap("space_schema:261")
		if not local is Dictionary or str((local as Dictionary).get("space", "")) != frame:
			LapSpy_space_schema.lap("space_schema:262")
			entry["local"] = {"space": frame}
	elif entry.get("local") is Dictionary and not (entry["local"] as Dictionary).has("at"):
		LapSpy_space_schema.lap("space_schema:264")
		entry.erase("local")
	LapSpy_space_schema.lap("space_schema:265")
	entry["size"] = size

static func drop_local_place(entry: Dictionary) -> void:
	LapSpy_space_schema.lap("space_schema:268")
	var local: Variant = entry.get("local")
	LapSpy_space_schema.lap("space_schema:269")
	if not local is Dictionary:
		LapSpy_space_schema.lap("space_schema:270")
		return
	LapSpy_space_schema.lap("space_schema:271")
	if entry.get("size") is Dictionary and str((entry["size"] as Dictionary).get("in", "")) == "local":
		LapSpy_space_schema.lap("space_schema:272")
		entry["local"] = {"space": str((local as Dictionary).get("space", ""))}
	else:
		LapSpy_space_schema.lap("space_schema:274")
		entry.erase("local")

static func repoint_room(entry: Dictionary, from: String, to: String) -> bool:
	LapSpy_space_schema.lap("space_schema:277")
	var local: Variant = entry.get("local")
	LapSpy_space_schema.lap("space_schema:278")
	if from.is_empty() or not local is Dictionary or str((local as Dictionary).get("space", "")) != from:
		LapSpy_space_schema.lap("space_schema:279")
		return false
	LapSpy_space_schema.lap("space_schema:280")
	if to.is_empty():
		LapSpy_space_schema.lap("space_schema:281")
		var place: Dictionary = place_in(entry, from)
		LapSpy_space_schema.lap("space_schema:282")
		var size: Variant = entry.get("size")
		LapSpy_space_schema.lap("space_schema:283")
		var sized: bool = size is Dictionary and str((size as Dictionary).get("in", "")) == "local"
		LapSpy_space_schema.lap("space_schema:284")
		entry.erase("local")
		LapSpy_space_schema.lap("space_schema:285")
		if not place.is_empty():
			LapSpy_space_schema.lap("space_schema:286")
			entry["position"] = place
		LapSpy_space_schema.lap("space_schema:287")
		if sized:
			LapSpy_space_schema.lap("space_schema:288")
			(entry["size"] as Dictionary).erase("in")
	else:
		LapSpy_space_schema.lap("space_schema:290")
		local["space"] = to
	LapSpy_space_schema.lap("space_schema:291")
	return true

static func lay_room_over(under: Dictionary, patch: Dictionary) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:294")
	var over: Dictionary = patch.duplicate(true)
	LapSpy_space_schema.lap("space_schema:295")
	if over.get("local") is Dictionary and under.get("local") is Dictionary:
		LapSpy_space_schema.lap("space_schema:296")
		if str((over["local"] as Dictionary).get("space", "")) == str((under["local"] as Dictionary).get("space", "")):
			LapSpy_space_schema.lap("space_schema:297")
			if not (over["local"] as Dictionary).has("at"):
				LapSpy_space_schema.lap("space_schema:298")
				over["local"] = (under["local"] as Dictionary).duplicate(true)
		elif not over.has("size") and under.get("size") is Dictionary and str((under["size"] as Dictionary).get("in", "")) == "local":
			LapSpy_space_schema.lap("space_schema:300")
			under.erase("size")
	LapSpy_space_schema.lap("space_schema:301")
	return over


static func spaces_from_v3(candidate: Dictionary) -> Array[String]:
	LapSpy_space_schema.lap("space_schema:305")
	var warnings: Array[String] = []
	LapSpy_space_schema.lap("space_schema:306")
	var spaces: Variant = candidate.get("spaces", {})
	LapSpy_space_schema.lap("space_schema:307")
	if not spaces is Dictionary:
		LapSpy_space_schema.lap("space_schema:308")
		return warnings
	LapSpy_space_schema.lap("space_schema:309")
	for id: Variant in spaces:
		LapSpy_space_schema.lap("space_schema:310")
		if not spaces[id] is Dictionary:
			LapSpy_space_schema.lap("space_schema:311")
			continue
		LapSpy_space_schema.lap("space_schema:312")
		var record: Dictionary = (spaces[id] as Dictionary).duplicate(true)
		LapSpy_space_schema.lap("space_schema:313")
		if record.has("outsides"):
			LapSpy_space_schema.lap("space_schema:314")
			var ways: Array = record.get("entrances", []) if record.get("entrances") is Array else []
			LapSpy_space_schema.lap("space_schema:315")
			if record["outsides"] is Array:
				LapSpy_space_schema.lap("space_schema:316")
				ways.append_array(record["outsides"])
			LapSpy_space_schema.lap("space_schema:317")
			record["entrances"] = ways
			LapSpy_space_schema.lap("space_schema:318")
			record.erase("outsides")
		LapSpy_space_schema.lap("space_schema:319")
		var anchor: Dictionary = record["anchor"] if record.get("anchor") is Dictionary else {}
		LapSpy_space_schema.lap("space_schema:320")
		var front: String = ""
		LapSpy_space_schema.lap("space_schema:321")
		if not anchor.is_empty():
			LapSpy_space_schema.lap("space_schema:322")
			if str(anchor.get("room", "")).is_empty() or str(anchor.get("side", "")).is_empty():
				LapSpy_space_schema.lap("space_schema:323")
				warnings.append("Space %s: its anchor %s names no room or no side, left out" % [id, anchor])
			else:
				LapSpy_space_schema.lap("space_schema:325")
				front = SpaceIds.way_key(str(anchor["room"]), str(anchor["side"]))
		LapSpy_space_schema.lap("space_schema:326")
		for entrance: Variant in record.get("entrances", []):
			LapSpy_space_schema.lap("space_schema:327")
			if entrance is Dictionary and (entrance as Dictionary).has("footprint"):
				LapSpy_space_schema.lap("space_schema:328")
				warnings.append("Space %s: the footprint of its way in at %s %s is left out" % [id, entrance.get("room", ""), entrance.get("side", "")])
				LapSpy_space_schema.lap("space_schema:329")
				(entrance as Dictionary).erase("footprint")
		LapSpy_space_schema.lap("space_schema:330")
		var converted: Dictionary = space_to_v4(record, front if not front.is_empty() else MAIN_WAY)
		LapSpy_space_schema.lap("space_schema:331")
		var out: Dictionary = converted["record"]
		LapSpy_space_schema.lap("space_schema:332")
		if anchor.get("to") is String and not front.is_empty():
			LapSpy_space_schema.lap("space_schema:333")
			out["into"] = anchor["to"]
		LapSpy_space_schema.lap("space_schema:334")
		if not str(converted["problem"]).is_empty():
			LapSpy_space_schema.lap("space_schema:335")
			warnings.append("Space %s: %s" % [id, converted["problem"]])
		LapSpy_space_schema.lap("space_schema:336")
		spaces[id] = out
	LapSpy_space_schema.lap("space_schema:337")
	return warnings

static func space_to_v4(record: Dictionary, front: String) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:340")
	var out: Dictionary = {}
	LapSpy_space_schema.lap("space_schema:341")
	var portals: Dictionary = (record["portals"] as Dictionary).duplicate(true) if record.get("portals") is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:342")
	var front_portal: Dictionary = (portals.get(front, {}) as Dictionary).duplicate(true) if portals.get(front) is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:343")
	var problem: String = ""
	LapSpy_space_schema.lap("space_schema:344")
	for field: Variant in record:
		LapSpy_space_schema.lap("space_schema:345")
		match str(field):
			"anchor", "entrances", "footprint", "outside", "stands", "portals":
				LapSpy_space_schema.lap("space_schema:347")
				pass
			"display":
				LapSpy_space_schema.lap("space_schema:349")
				var display: String = str(record[field])
				LapSpy_space_schema.lap("space_schema:350")
				if display == "portal":
					LapSpy_space_schema.lap("space_schema:351")
					out["display"] = INSTANCE
				elif display == LEGEND_HOME:
					LapSpy_space_schema.lap("space_schema:353")
					out["display"] = INSTANCE
					LapSpy_space_schema.lap("space_schema:354")
					front_portal["look"] = LOOK_DOOR
				else:
					LapSpy_space_schema.lap("space_schema:356")
					out["display"] = record[field]
			_:
				LapSpy_space_schema.lap("space_schema:358")
				out[field] = record[field] if not record[field] is Dictionary and not record[field] is Array else record[field].duplicate(true)
	LapSpy_space_schema.lap("space_schema:359")
	var footprint: Dictionary = record.get("footprint", {}) if record.get("footprint") is Dictionary else {}
	LapSpy_space_schema.lap("space_schema:360")
	if footprint.has("at"):
		LapSpy_space_schema.lap("space_schema:361")
		front_portal[OFFSET] = (footprint["at"] as Array).duplicate()
	LapSpy_space_schema.lap("space_schema:362")
	if footprint.has("size"):
		LapSpy_space_schema.lap("space_schema:363")
		front_portal["size"] = [float(footprint["size"][0]) / UNITS, float(footprint["size"][1]) / UNITS]
	LapSpy_space_schema.lap("space_schema:364")
	if footprint.has("facing"):
		LapSpy_space_schema.lap("space_schema:365")
		front_portal["facing"] = footprint["facing"]
	LapSpy_space_schema.lap("space_schema:366")
	if bool(footprint.get("own", false)):
		LapSpy_space_schema.lap("space_schema:367")
		front_portal["own"] = true
	LapSpy_space_schema.lap("space_schema:368")
	if str(record.get("outside", "")) == "none":
		LapSpy_space_schema.lap("space_schema:369")
		front_portal["look"] = LOOK_NONE
	LapSpy_space_schema.lap("space_schema:370")
	if str(record.get("stands", "")) == "anchor":
		LapSpy_space_schema.lap("space_schema:371")
		front_portal["stands"] = "room"
	LapSpy_space_schema.lap("space_schema:372")
	for entrance: Variant in record.get("entrances", []):
		LapSpy_space_schema.lap("space_schema:373")
		if not entrance is Dictionary:
			LapSpy_space_schema.lap("space_schema:374")
			continue
		LapSpy_space_schema.lap("space_schema:375")
		var said: Dictionary = entrance
		LapSpy_space_schema.lap("space_schema:376")
		var display: String = OverlaySchema.entrance_display(said)
		LapSpy_space_schema.lap("space_schema:377")
		var portal: Dictionary = {} if display == "rule" else {"look": LOOK_MODEL if display == "portal" else LOOK_NONE}
		LapSpy_space_schema.lap("space_schema:378")
		for pair: Array in [["icon", "icon"], ["model", "model"], ["evidence", "evidence"], ["size", "sized"], ["front", "sized_front"],
				["sink", "sink"], ["at", "at"], ["facing", "facing"]]:
			LapSpy_space_schema.lap("space_schema:380")
			if said.has(pair[0]):
				LapSpy_space_schema.lap("space_schema:381")
				portal[pair[1]] = said[pair[0]]
		LapSpy_space_schema.lap("space_schema:382")
		portals[SpaceIds.way_key(str(said.get("room", "")), str(said.get("side", "")))] = portal
	LapSpy_space_schema.lap("space_schema:383")
	if not front.is_empty() and front != MAIN_WAY:
		LapSpy_space_schema.lap("space_schema:384")
		out["front"] = front
	LapSpy_space_schema.lap("space_schema:385")
	if not front_portal.is_empty():
		LapSpy_space_schema.lap("space_schema:386")
		portals[front] = front_portal
	LapSpy_space_schema.lap("space_schema:387")
	if not portals.is_empty():
		LapSpy_space_schema.lap("space_schema:388")
		out["portals"] = portals
	LapSpy_space_schema.lap("space_schema:389")
	return {"record": out, "problem": problem}

static func rooms_from_v3(candidate: Dictionary) -> Array[String]:
	LapSpy_space_schema.lap("space_schema:392")
	var warnings: Array[String] = []
	LapSpy_space_schema.lap("space_schema:393")
	var rooms: Variant = candidate.get("rooms", {})
	LapSpy_space_schema.lap("space_schema:394")
	if not rooms is Dictionary:
		LapSpy_space_schema.lap("space_schema:395")
		return warnings
	LapSpy_space_schema.lap("space_schema:396")
	for key: Variant in rooms:
		LapSpy_space_schema.lap("space_schema:397")
		if not rooms[key] is Dictionary:
			LapSpy_space_schema.lap("space_schema:398")
			continue
		LapSpy_space_schema.lap("space_schema:399")
		var converted: Dictionary = room_from_v3(rooms[key])
		LapSpy_space_schema.lap("space_schema:400")
		if not str(converted["problem"]).is_empty():
			LapSpy_space_schema.lap("space_schema:401")
			warnings.append("Room %s: %s" % [key, converted["problem"]])
		LapSpy_space_schema.lap("space_schema:402")
		rooms[key] = converted["entry"]
	LapSpy_space_schema.lap("space_schema:403")
	return warnings

static func room_from_v3(entry: Dictionary) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:406")
	var out: Dictionary = entry.duplicate(true)
	LapSpy_space_schema.lap("space_schema:407")
	var problem: String = ""
	LapSpy_space_schema.lap("space_schema:408")
	var position: Variant = out.get("position")
	LapSpy_space_schema.lap("space_schema:409")
	if position is Dictionary:
		LapSpy_space_schema.lap("space_schema:410")
		var frame: String = str((position as Dictionary).get("frame", ""))
		LapSpy_space_schema.lap("space_schema:411")
		(position as Dictionary).erase("frame")
		LapSpy_space_schema.lap("space_schema:412")
		if not frame.is_empty():
			LapSpy_space_schema.lap("space_schema:413")
			var local: Dictionary = {"space": frame}
			LapSpy_space_schema.lap("space_schema:414")
			local.merge(position)
			LapSpy_space_schema.lap("space_schema:415")
			out["local"] = local
			LapSpy_space_schema.lap("space_schema:416")
			out.erase("position")
	LapSpy_space_schema.lap("space_schema:417")
	var size: Variant = out.get("size")
	LapSpy_space_schema.lap("space_schema:418")
	if size is Dictionary:
		LapSpy_space_schema.lap("space_schema:419")
		var frame: String = str((size as Dictionary).get("frame", ""))
		LapSpy_space_schema.lap("space_schema:420")
		(size as Dictionary).erase("frame")
		LapSpy_space_schema.lap("space_schema:421")
		if not frame.is_empty():
			LapSpy_space_schema.lap("space_schema:422")
			size["in"] = "local"
			LapSpy_space_schema.lap("space_schema:423")
			if not out.get("local") is Dictionary:
				LapSpy_space_schema.lap("space_schema:424")
				out["local"] = {"space": frame}
			elif str((out["local"] as Dictionary).get("space", "")) != frame:
				LapSpy_space_schema.lap("space_schema:426")
				problem = "a size in %s and a place in %s" % [frame, (out["local"] as Dictionary).get("space", "")]
				LapSpy_space_schema.lap("space_schema:427")
				(size as Dictionary).erase("in")
				LapSpy_space_schema.lap("space_schema:428")
				out.erase("size")
	LapSpy_space_schema.lap("space_schema:429")
	return {"entry": out, "problem": problem}


static func table() -> Dictionary:
	LapSpy_space_schema.lap("space_schema:433")
	var parsed: Variant = JsonFile.cached(IDS)
	LapSpy_space_schema.lap("space_schema:434")
	return parsed["ids"] if parsed is Dictionary and (parsed as Dictionary).get("ids") is Dictionary else {}

static func number_of(layout: MapLayout, id: String) -> int:
	LapSpy_space_schema.lap("space_schema:437")
	if layout == null:
		LapSpy_space_schema.lap("space_schema:438")
		return -1
	LapSpy_space_schema.lap("space_schema:439")
	var said: Variant = (layout.space(StringName(id)).get("entry", {}) as Dictionary).get("number")
	LapSpy_space_schema.lap("space_schema:440")
	return int(said) if said is int or said is float else -1

static func seed_of(layout: MapLayout, id: String) -> String:
	LapSpy_space_schema.lap("space_schema:443")
	var number: int = number_of(layout, id)
	LapSpy_space_schema.lap("space_schema:444")
	return str(number) if number >= 0 else id

static func precedes(layout: MapLayout, a: String, b: String) -> bool:
	LapSpy_space_schema.lap("space_schema:447")
	var first: int = number_of(layout, a)
	LapSpy_space_schema.lap("space_schema:448")
	var second: int = number_of(layout, b)
	LapSpy_space_schema.lap("space_schema:449")
	if first >= 0 and second >= 0:
		LapSpy_space_schema.lap("space_schema:450")
		return first < second
	LapSpy_space_schema.lap("space_schema:451")
	return a < b

static func rekeyed(id: String) -> String:
	LapSpy_space_schema.lap("space_schema:454")
	return str(table().get(id, id))

static func translate_ids(candidate: Dictionary, map: Dictionary) -> int:
	LapSpy_space_schema.lap("space_schema:457")
	if map.is_empty():
		LapSpy_space_schema.lap("space_schema:458")
		return 0
	LapSpy_space_schema.lap("space_schema:459")
	var changed: int = 0
	LapSpy_space_schema.lap("space_schema:460")
	var spaces: Variant = candidate.get("spaces", {})
	LapSpy_space_schema.lap("space_schema:461")
	if spaces is Dictionary:
		LapSpy_space_schema.lap("space_schema:462")
		var renamed: Dictionary = {}
		LapSpy_space_schema.lap("space_schema:463")
		for id: Variant in spaces:
			LapSpy_space_schema.lap("space_schema:464")
			var entry: Variant = spaces[id]
			LapSpy_space_schema.lap("space_schema:465")
			if entry is Dictionary:
				LapSpy_space_schema.lap("space_schema:466")
				var parent: Variant = (entry as Dictionary).get("parent")
				LapSpy_space_schema.lap("space_schema:467")
				if parent is String and map.has(parent):
					LapSpy_space_schema.lap("space_schema:468")
					entry["parent"] = map[parent]
					LapSpy_space_schema.lap("space_schema:469")
					changed += 1
				LapSpy_space_schema.lap("space_schema:470")
				if (entry as Dictionary).get("taken_by") is Array:
					LapSpy_space_schema.lap("space_schema:471")
					var taken: Array = []
					LapSpy_space_schema.lap("space_schema:472")
					for other: Variant in entry["taken_by"]:
						LapSpy_space_schema.lap("space_schema:473")
						taken.append(map.get(other, other) if other is String else other)
						LapSpy_space_schema.lap("space_schema:474")
						changed += 1 if other is String and map.has(other) else 0
					LapSpy_space_schema.lap("space_schema:475")
					entry["taken_by"] = taken
			LapSpy_space_schema.lap("space_schema:476")
			var now: String = str(map.get(str(id), str(id)))
			LapSpy_space_schema.lap("space_schema:477")
			if now != str(id):
				LapSpy_space_schema.lap("space_schema:478")
				changed += 1
			LapSpy_space_schema.lap("space_schema:479")
			if renamed.has(now) and renamed[now] is Dictionary and entry is Dictionary:
				LapSpy_space_schema.lap("space_schema:480")
				(renamed[now] as Dictionary).merge(entry, true)
			else:
				LapSpy_space_schema.lap("space_schema:482")
				renamed[now] = entry
		LapSpy_space_schema.lap("space_schema:483")
		candidate["spaces"] = renamed
	LapSpy_space_schema.lap("space_schema:484")
	var rooms: Variant = candidate.get("rooms", {})
	LapSpy_space_schema.lap("space_schema:485")
	if rooms is Dictionary:
		LapSpy_space_schema.lap("space_schema:486")
		for key: Variant in rooms:
			LapSpy_space_schema.lap("space_schema:487")
			var entry: Variant = rooms[key]
			LapSpy_space_schema.lap("space_schema:488")
			if not entry is Dictionary:
				LapSpy_space_schema.lap("space_schema:489")
				continue
			LapSpy_space_schema.lap("space_schema:490")
			for field: String in ["position", "size"]:
				LapSpy_space_schema.lap("space_schema:491")
				var line: Variant = (entry as Dictionary).get(field)
				LapSpy_space_schema.lap("space_schema:492")
				if line is Dictionary and (line as Dictionary).get("frame") is String and map.has(line["frame"]):
					LapSpy_space_schema.lap("space_schema:493")
					line["frame"] = map[line["frame"]]
					LapSpy_space_schema.lap("space_schema:494")
					changed += 1
			LapSpy_space_schema.lap("space_schema:495")
			var local: Variant = (entry as Dictionary).get("local")
			LapSpy_space_schema.lap("space_schema:496")
			if local is Dictionary and (local as Dictionary).get("space") is String and map.has(local["space"]):
				LapSpy_space_schema.lap("space_schema:497")
				local["space"] = map[local["space"]]
				LapSpy_space_schema.lap("space_schema:498")
				changed += 1
	LapSpy_space_schema.lap("space_schema:499")
	return changed

const LEGEND_HOME: String = "legendhome"

static func fit_units(record: Dictionary, missing: Vector2) -> Vector2:
	LapSpy_space_schema.lap("space_schema:504")
	var fit: Variant = record.get("front_fit")
	LapSpy_space_schema.lap("space_schema:505")
	return ((fit as Dictionary)["size"] as Vector2) * Grid.SIZE if fit is Dictionary and (fit as Dictionary).has("size") else missing

static func spot_fit(at: Vector2, size: Vector2, facing: float) -> Dictionary:
	LapSpy_space_schema.lap("space_schema:508")
	return {"size": size / Grid.SIZE, "facing": facing, "toward": -at}

static func fit_facing(record: Dictionary) -> float:
	LapSpy_space_schema.lap("space_schema:511")
	var fit: Variant = record.get("front_fit")
	LapSpy_space_schema.lap("space_schema:512")
	return float((fit as Dictionary).get("facing", 0.0)) if fit is Dictionary else 0.0

static func legend_house(record: Dictionary) -> bool:
	LapSpy_space_schema.lap("space_schema:515")
	return door_only(record) and bool(record.get("legend_house", false))

static func door_only(record: Dictionary) -> bool:
	LapSpy_space_schema.lap("space_schema:518")
	return str(record.get("display", "")) == LEGEND_HOME or SpaceSchema.said_display(record.get("entry", {})) == LEGEND_HOME

static func front_room(record: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:521")
	return str((record.get("front", {}) as Dictionary).get("room", ""))

static func front_side(record: Dictionary) -> int:
	LapSpy_space_schema.lap("space_schema:524")
	return MapLayout.HORIZONTAL.find(str((record.get("front", {}) as Dictionary).get("dir", "")))

static func front_stair(record: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:527")
	var direction: String = str((record.get("front", {}) as Dictionary).get("dir", ""))
	LapSpy_space_schema.lap("space_schema:528")
	return direction if direction in MapLayout.VERTICAL else ""

static func front_into(record: Dictionary) -> String:
	LapSpy_space_schema.lap("space_schema:531")
	return str((record.get("front", {}) as Dictionary).get("to", ""))

const LEGEND_DOOR: String = "legend_home"
