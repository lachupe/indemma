class_name EdgeWays
extends RefCounted

const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
const GEM_MARKS: Array[String] = ["gem", "gem_old_piece"]
const VERTICAL: Array[String] = ["up", "down"]
const BENT: String = "bent"
const LOOP: String = "loop"

var _catalogue: WeakRef = null
var _overlay: WeakRef = null
var _layout: WeakRef = null
var door_looks: int = 0
var _records: Dictionary[String, EdgeWay] = {}
var _doors: Dictionary[String, Dictionary] = {}
var _loose_looks: Dictionary[String, String] = {}
var _into: Dictionary = {}
var clashes: PackedStringArray = []
var _looks: Dictionary[String, Dictionary] = {}
var _lock := Mutex.new()
var _closed: Array[EdgeWay] = []
var _closed_made: bool = false
var _made_from: Dictionary[String, String] = {}
var _closed_part: bool = false
var _sources: Dictionary = {}
var _way_keys: Dictionary[String, String] = {}
var land_questions: Dictionary = {}
var sides_rooms: Array[String] = []
const DOOR_MODELS: String = "res://data/door_models.json"
var _door_models: Dictionary = {}
var _door_reads: Dictionary = {}
var _door_reads_loaded: bool = false
var _buildings: MapBuildings = null

static func kind_from(facts: Dictionary) -> Dictionary:
	var hand: String = str(facts.get("hand", ""))
	if hand == "none":
		return {"kind": EdgeWay.OPEN, "by": "hand layer: border off"}
	if hand == "closed":
		return {"kind": EdgeWay.CLOSED, "by": "hand layer: border stood"}
	if bool(facts.get("vertical", false)):
		return {"kind": EdgeWay.VERTICAL, "by": "a way up or down"}
	if bool(facts.get("drawn", false)):
		return {"kind": EdgeWay.DRAWN, "by": "a Portal's way in"}
	if bool(facts.get("void", false)):
		return {"kind": EdgeWay.VOID, "by": "no destination"}
	if bool(facts.get("through", false)):
		return {"kind": EdgeWay.OPEN, "by": "through-way (R2)"}
	if bool(facts.get("opening", false)):
		return {"kind": EdgeWay.OPENING, "by": "door, named opening, doorway, ford or named enclosure"}
	if bool(facts.get("exit", false)):
		return {"kind": EdgeWay.OPEN, "by": "exit with nothing on the line"}
	return {"kind": EdgeWay.CLOSED, "by": "no exit"}

static func of(on_catalogue: MapCatalogue, on_overlay: MapOverlay, on_layout: MapLayout = null) -> EdgeWays:
	var laid: MapLayout = on_layout if on_layout != null else (on_catalogue.layout if on_catalogue != null else null)
	if laid == null or on_overlay == null:
		return null
	var held: EdgeWays = laid.edge_ways as EdgeWays
	return held if held != null and held.reads(on_overlay, on_catalogue) else null

static func owner_for(on_catalogue: MapCatalogue, on_overlay: MapOverlay, on_layout: MapLayout = null) -> EdgeWays:
	var held: EdgeWays = of(on_catalogue, on_overlay, on_layout)
	if held != null:
		return held
	var laid: MapLayout = on_layout if on_layout != null else (on_catalogue.layout if on_catalogue != null else null)
	if laid == null or on_overlay == null:
		return null
	var made := EdgeWays.new(on_catalogue, on_overlay, laid)
	laid.edge_ways = made
	return made

static func door_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> Dictionary:
	var owner: EdgeWays = owner_for(catalogue, overlay, layout)
	return owner.looked(id, SIDE_DIRS[side]) if owner != null and side >= 0 and side < 4 else {}

static func lid_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null) -> Dictionary:
	var owner: EdgeWays = owner_for(catalogue, overlay, layout)
	return owner.looked(id, direction) if owner != null and direction in VERTICAL else {}

static func portal_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null, space: String = "") -> Dictionary:
	var owner: EdgeWays = owner_for(catalogue, overlay, layout)
	var edge: EdgeWay = owner.record(id, direction) if owner != null else null
	return edge.portal.merged((edge.portal.get("by_space", {}) as Dictionary).get(space, {}), true) if edge != null else {}

static func family_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null) -> String:
	if catalogue == null or not catalogue.rooms.has(id):
		return ""
	var owner: EdgeWays = owner_for(catalogue, overlay, layout)
	if owner != null:
		var held: Dictionary = owner.door(id, direction) if direction in SIDE_DIRS else {}
		if held.is_empty() and not direction in SIDE_DIRS:
			var edge: EdgeWay = owner.record(id, direction)
			held = edge.door if edge != null else {}
		if not held.is_empty():
			return str(held.get("family", ""))
	return MapPresentation.door_family(MapPresentation.door_name(catalogue, id, direction))

static func family_between(catalogue: MapCatalogue, overlay: MapOverlay, from: String, to: String, layout: MapLayout = null) -> String:
	if catalogue == null:
		return ""
	for pair: Array in [[from, to], [to, from]]:
		if not catalogue.rooms.has(str(pair[0])):
			continue
		var exits: Dictionary = catalogue.exits_of(str(pair[0]))
		for direction: Variant in exits:
			if str(pair[1]) in ((exits[direction] as Dictionary).get("outgoing", []) as Array):
				var made: String = family_on(catalogue, overlay, str(pair[0]), str(direction), layout)
				if not made.is_empty():
					return made
	return ""

static func look_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> String:
	return str(SecretsHidden.known(catalogue, _found_look.bind(catalogue, overlay, id, side, layout)))

static func _found_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout) -> String:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	if owner == null:
		return MapPresentation.door_look(catalogue, overlay, id, side, layout)
	var held: Dictionary = owner.door(id, SIDE_DIRS[side])
	if not held.is_empty():
		return str(held["look"])
	return owner.loose_look(id, side)

func _init(on_catalogue: MapCatalogue = null, on_overlay: MapOverlay = null, laid: MapLayout = null) -> void:
	_catalogue = weakref(on_catalogue)
	_overlay = weakref(on_overlay)
	_layout = weakref(laid)

func catalogue_of() -> MapCatalogue:
	return _catalogue.get_ref() as MapCatalogue

func overlay_of() -> MapOverlay:
	return _overlay.get_ref() as MapOverlay

func layout_of() -> MapLayout:
	return _layout.get_ref() as MapLayout

func reads(on_overlay: MapOverlay, on_catalogue: MapCatalogue = null) -> bool:
	return _overlay.get_ref() == on_overlay and (on_catalogue == null or _catalogue.get_ref() == on_catalogue)

func record(id: String, direction: String) -> EdgeWay:
	var face: String = id + ":" + direction
	_lock.lock()
	var kept: EdgeWay = _records.get(face, null)
	_lock.unlock()
	if kept != null:
		return kept
	LandAsk.begin()
	var made: EdgeWay = _compute(id, direction)
	note_questions(made.key if made != null else "", LandAsk.end())
	if made == null:
		return null
	_lock.lock()
	var held: EdgeWay = _records.get(made.a + ":" + made.dir_a, null) if not made.b.is_empty() else null
	if held == null and not made.b.is_empty():
		held = _records.get(made.b + ":" + made.dir_b, null)
	_lock.unlock()
	if held != null and held.key != made.key and held.far_of(id).is_empty() and not made.far_of(id).is_empty():
		_lock.lock()
		clashes.append("%s: record() found its face across held by %s, which _pairs() gave to this exit (FIX.833)" % [face, held.key])
		_lock.unlock()
	lay_looks(made)
	_lock.lock()
	var first: EdgeWay = _records.get(made.a + ":" + made.dir_a, null)
	if first == null:
		first = made
		_records[made.a + ":" + made.dir_a] = made
		_way_keys[made.a + ":" + made.dir_a] = made.key
		if not made.b.is_empty():
			_records[made.b + ":" + made.dir_b] = made
			_way_keys[made.b + ":" + made.dir_b] = made.key
	if not _records.has(face):
		_records[face] = first
	if not _way_keys.has(face):
		_way_keys[face] = first.key
	_lock.unlock()
	return first

func of_room(id: String) -> Dictionary[String, EdgeWay]:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var found: Dictionary[String, EdgeWay] = {}
	if catalogue == null or not catalogue.rooms.has(id):
		return found
	var exits: Dictionary = catalogue.exits_of(id)
	for direction: String in SIDE_DIRS + VERTICAL:
		if exits.has(direction) and MapPresentation.visible_exit(exits[direction]):
			var made: EdgeWay = record(id, direction)
			if made != null:
				found[direction] = made
	return found

func all() -> Array[EdgeWay]:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var seen: Dictionary[String, bool] = {}
	var found: Array[EdgeWay] = []
	for room: Variant in catalogue.rooms:
		for direction: String in of_room(str(room)):
			var made: EdgeWay = record(str(room), direction)
			if not seen.has(made.key):
				seen[made.key] = true
				found.append(made)
	return found

func door(id: String, direction: String) -> Dictionary:
	if not direction in SIDE_DIRS:
		return {}
	var faces: PackedStringArray = _faces(id, direction)
	if faces.is_empty():
		var across_only: Dictionary = _door_across(id, direction, "")
		return across_only if not across_only.is_empty() else _door_unmapped(id, direction)
	var key: String = "%s:%s|%s:%s" % [faces[0], faces[1], faces[2], faces[3]]
	_lock.lock()
	var kept: Variant = _doors.get(key)
	if kept == null:
		kept = _door(faces)
		_doors[key] = kept
	_lock.unlock()
	if (kept as Dictionary).is_empty():
		var across: Dictionary = _door_across(id, direction, key)
		if not across.is_empty():
			return across
		return _door_unmapped(id, direction)
	return kept

func looked(id: String, direction: String) -> Dictionary:
	var face: String = id + ":" + direction
	if not direction in SIDE_DIRS:
		var edge: EdgeWay = record(id, direction)
		return edge.door if edge != null else {}
	var held: Dictionary = door(id, direction)
	if held.is_empty() or held.has("leaf"):
		return held
	_lock.lock()
	var kept: Variant = _looks.get(face)
	_lock.unlock()
	if kept != null:
		return kept
	var made: Dictionary = EdgeTable.door_of(self, id, direction)
	made.make_read_only()
	_lock.lock()
	_looks[face] = made
	_lock.unlock()
	return made

func door_counts() -> Vector2i:
	_lock.lock()
	var held: int = 0
	for made: Dictionary in _doors.values():
		held += 0 if made.is_empty() else 1
	var loose: int = _loose_looks.size()
	_lock.unlock()
	return Vector2i(held, loose)

func _door_unmapped(id: String, direction: String) -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var own: Dictionary = catalogue.exits_of(id).get(direction, {}) if catalogue != null else {}
	var leads: Array = (own.get("outgoing", []) as Array).filter(func(to: Variant) -> bool: return str(to) != id)
	if not MapPresentation.visible_exit(own) or not "DOOR" in own.get("flags", []) or not leads.is_empty():
		return {}
	var key: String = "%s:%s|" % [id, direction]
	_lock.lock()
	var kept: Variant = _doors.get(key)
	if kept == null:
		kept = _door(PackedStringArray([id, direction, "", ""]))
		_doors[key] = kept
	_lock.unlock()
	return kept

func _door_across(id: String, direction: String, key: String) -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var back: String = MapPresentation.opposite(direction)
	for neighbour: Variant in layout.beside(id, SIDE_DIRS.find(direction)):
		var other: Dictionary = catalogue.exits_of(str(neighbour)).get(back, {})
		if str(neighbour) == id or not MapPresentation.visible_exit(other) or not id in other.get("outgoing", []) \
				or not "DOOR" in other.get("flags", []):
			continue
		var faces: PackedStringArray = _faces(str(neighbour), back)
		if faces.is_empty() or "%s:%s|%s:%s" % [faces[0], faces[1], faces[2], faces[3]] == key:
			continue
		return door(str(neighbour), back)
	return {}

func _faces(id: String, direction: String) -> PackedStringArray:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if catalogue == null or not catalogue.rooms.has(id):
		return []
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty():
		var back_to: String = MapPresentation.opposite(direction)
		var claimer: String = _claimer(id, direction, back_to)
		if not claimer.is_empty() and _pairs(claimer, back_to, id):
			return _faces(claimer, back_to)
		return []
	var back: String = MapPresentation.opposite(direction)
	if far == id:
		return PackedStringArray([id, direction, id, back, LOOP])
	if not _pairs(id, direction, far):
		return PackedStringArray([id, direction, far, back, BENT])
	if far.naturalnocasecmp_to(id) < 0:
		return PackedStringArray([far, back, id, direction])
	return PackedStringArray([id, direction, far, back])

func _pairs(id: String, direction: String, far: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var back: String = MapPresentation.opposite(direction)
	var entry: Dictionary = catalogue.exits_of(far).get(back, {})
	if MapPresentation.visible_exit(entry) and not RoomWays.far_end(catalogue, far, back).is_empty():
		return RoomWays.far_end(catalogue, far, back) == id
	return _claimer(far, back, direction) in ["", id]

func _claimer(far: String, back: String, direction: String) -> String:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var side: int = SIDE_DIRS.find(back)
	if side >= 0 and layout != null:
		for neighbour: Variant in layout.beside(far, side):
			var other: String = str(neighbour)
			if other != far and catalogue.rooms.has(other) and _leads(other, direction, far):
				return other
	var leaders: PackedStringArray = _leaders(far, back, direction)
	return leaders[0] if not leaders.is_empty() else ""

func _leaders(far: String, back: String, direction: String) -> PackedStringArray:
	_lock.lock()
	var built: bool = not _into.is_empty()
	_lock.unlock()
	if not built:
		var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
		var index: Dictionary = {}
		for room: Variant in catalogue.rooms.keys():
			var exits: Dictionary = catalogue.exits_of(str(room))
			for d: Variant in exits.keys():
				var entry: Dictionary = exits[d]
				if not MapPresentation.visible_exit(entry):
					continue
				for target: Variant in entry.get("outgoing", []):
					var at: String = str(target) + ":" + MapPresentation.opposite(str(d)) + ":" + str(d)
					var list: Array = index.get(at, [])
					list.append(str(room))
					index[at] = list
		var sorted_index: Dictionary = {"": PackedStringArray()}
		for at: Variant in index.keys():
			var list: Array = index[at]
			list.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
			sorted_index[at] = PackedStringArray(list)
		_lock.lock()
		_into = sorted_index
		_lock.unlock()
	_lock.lock()
	var found: PackedStringArray = _into.get(far + ":" + back + ":" + direction, PackedStringArray())
	_lock.unlock()
	return found

func loose_look(id: String, side: int) -> String:
	var face: String = id + ":" + SIDE_DIRS[side]
	_lock.lock()
	var kept: Variant = _loose_looks.get(face)
	if kept == null:
		kept = MapPresentation.door_look(_catalogue.get_ref() as MapCatalogue, _overlay.get_ref() as MapOverlay, id, side,
			_layout.get_ref() as MapLayout)
		door_looks += 1
		_loose_looks[face] = kept
	_lock.unlock()
	return kept


func _compute(id: String, direction: String) -> EdgeWay:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if catalogue == null or not catalogue.rooms.has(id):
		return null
	var faces: PackedStringArray = _faces(id, direction)
	if faces.is_empty():
		return null
	var edge := EdgeWay.new()
	edge.a = faces[0]
	edge.dir_a = faces[1]
	edge.b = faces[2]
	edge.dir_b = faces[3]
	edge.key = "%s:%s|%s:%s" % [edge.a, edge.dir_a, edge.b, edge.dir_b]
	var own: String = faces[4] if faces.size() > 4 else ""
	edge.exit_a = _leads(edge.a, edge.dir_a, edge.b)
	edge.exit_b = _leads(edge.b, edge.dir_b, edge.a)
	edge.one_way = edge.exit_a != edge.exit_b
	var evidence: Dictionary = {}
	if edge.one_way:
		_one_way(edge, evidence)
	var side_a: int = SIDE_DIRS.find(edge.dir_a)
	var side_b: int = SIDE_DIRS.find(edge.dir_b)
	var terrain_a: String = catalogue.field(edge.a, "terrain", "")
	var terrain_b: String = catalogue.field(edge.b, "terrain", "")
	if side_a < 0:
		_vertical(edge, evidence); _portal(edge, evidence, own.is_empty())
	else:
		edge.closure_a = _closure(edge.a, side_a)
		edge.closure_b = _closure(edge.b, side_b)
		evidence["closure"] = "MapPresentation.boundary() of each face; EdgeRules.accent_at() where the land dresses it"
		var portal_a: bool = EdgeRules.portal_way(catalogue, edge.a, side_a)
		var water: bool = EdgeRules.crosses_water(PlaceFloor.terrain_of(catalogue, edge.a), PlaceFloor.terrain_of(catalogue, edge.b))
		if portal_a:
			edge.passage = "into-space"
			evidence["passage"] = "EdgeRules.portal_way() of face a"
		elif water:
			edge.passage = "water"
			evidence["passage"] = "EdgeRules.crosses_water() of the two terrains"
		elif MapPresentation.climb_side(catalogue, edge.a, side_a):
			edge.passage = "climb"
			evidence["passage"] = "CLIMB on either face (MapPresentation.climb_side())"
		else:
			edge.passage = "level"
		edge.door = door(edge.a, edge.dir_a)
		if not edge.door.is_empty():
			evidence["door"] = "EdgeWays.door(): MapPresentation.door_entry() of face %s; EdgeRules.door_called(); MapPresentation.door_look() of the name \"%s\", once (DoorLook.door_named())" % [
				edge.door["face"], edge.door["named"]]
		_doorway(edge, evidence)
		_portal(edge, evidence, own.is_empty())
		if unmodelled(edge):
			portal_a = false
			edge.passage = "water" if water else "climb" if MapPresentation.climb_side(catalogue, edge.a, side_a) else "level"
			evidence["passage"] = "the way in's model is off (look none): " + edge.passage
		var accent: String = str(edge.closure_a.get("accent", ""))
		if accent.is_empty():
			accent = str(edge.closure_b.get("accent", ""))
		var door_class: String = ""
		if not edge.door.is_empty():
			door_class = "hidden" if not str(edge.door.get("cover", "")).is_empty() else "door"
		var doorway: bool = not edge.doorway_prop.is_empty()
		edge.way_kind = EdgeRules.kind_of(accent, water, door_class, portal_a, doorway)
		evidence["way_kind"] = "EdgeRules.kind_of(accent \"%s\", water %s, door \"%s\", portal %s, doorway %s)" % [accent,
			water, door_class, portal_a, doorway]
		if edge.way_kind.is_empty():
			edge.way_kind = "open"
			evidence["way_kind"] += "; nothing of a barrier: open"
		if edge.way_kind == "open" and edge.door.is_empty() and edge.passage != "water":
			var arch: String = EdgeRules.arch_named(catalogue, edge, side_a, side_b, doorway and not portal_a)
			if not arch.is_empty():
				edge.way_kind = arch
				evidence["way_kind"] += "; the words or the props layer name an %s on this side: EdgeRules.arch_named()" % arch
	var hidden: bool = false
	var secret: bool = false
	for pair: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
		var entry: Dictionary = catalogue.exits_of(str(pair[0])).get(str(pair[1]), {})
		hidden = hidden or "HIDDEN" in entry.get("door_flags", [])
		secret = secret or MapPresentation.secret_door(entry)
	edge.discovery = {"secret": secret, "hidden": hidden, "secret_a": secret and face_secret(edge.a, edge.dir_a),
		"secret_b": secret and not edge.b.is_empty() and face_secret(edge.b, edge.dir_b)}
	edge.class_pair = "%s>%s/%s" % [group(terrain_a), group(terrain_b), edge.passage]
	_decide(edge, evidence, side_a < 0)
	_also(edge)
	if not own.is_empty():
		_own_face(edge, own == LOOP)
		evidence["record"] = "FIX.833: its own one-face record (%s): the far room's face across is not this exit's" % own
	edge.evidence = evidence
	return edge

func _also(edge: EdgeWay) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if not edge.exit_a:
		return
	for target: Variant in catalogue.exits_of(edge.a).get(edge.dir_a, {}).get("outgoing", []):
		var other: String = str(target)
		if other != edge.b and catalogue.rooms.has(other) and not other in edge.also:
			edge.also.append(other)

func _own_face(edge: EdgeWay, loop: bool) -> void:
	edge.far = edge.b
	edge.bent = not loop
	edge.loop = loop
	edge.b = ""
	edge.dir_b = ""
	edge.exit_b = false
	edge.closure_b = {}
	edge.discovery["secret_b"] = false
	edge.key = "%s:%s|" % [edge.a, edge.dir_a]

func _decide(edge: EdgeWay, evidence: Dictionary, vertical: bool) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var exit: bool = edge.exit_a or edge.exit_b
	var named: bool = bool(edge.closure_a.get("named", false)) or bool(edge.closure_b.get("named", false)) \
		or not str(edge.closure_a.get("named_opening", "")).is_empty() or not str(edge.closure_b.get("named_opening", "")).is_empty()
	var barred: bool = not edge.door.is_empty() or named or not edge.doorway_prop.is_empty() or edge.way_kind == "ford" \
		or edge.way_kind == "hidden"
	edge.through = not vertical and exit and _through(edge)
	var hand: String = ""
	var side_a: int = SIDE_DIRS.find(edge.dir_a)
	if not vertical and not exit and MapPresentation.hand_none(catalogue, overlay, edge.a, side_a, layout.beside(edge.a, side_a)):
		hand = "none"
	var said: Dictionary = EdgeWays.kind_from({"hand": hand, "vertical": vertical, "drawn": (edge.passage == "into-space" or not edge.portal.is_empty()) and not unmodelled(edge),
		"through": edge.through and not barred, "opening": not edge.way_kind.is_empty() and edge.way_kind != "open", "exit": exit})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	evidence["kind"] = "EdgeWays.kind_from(): " + edge.kind_by

func _through(edge: EdgeWay) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if edge.passage == "water":
		return true
	for pair: Array in [[edge.a, edge.dir_a, edge.exit_a], [edge.b, edge.dir_b, edge.exit_b]]:
		if not bool(pair[2]):
			continue
		var room: String = str(pair[0])
		var direction: String = str(pair[1])
		var entry: Dictionary = catalogue.exits_of(room).get(direction, {})
		if "ROAD" in entry.get("flags", []) or "RANDOM" in entry.get("flags", []) \
				or not MapPresentation.road(catalogue, overlay, room, direction, true).is_empty():
			return true
		var side: int = SIDE_DIRS.find(direction)
		if side >= 0 and MapPresentation.edge_of_space(catalogue, room, side, layout) \
				and MapPresentation.open_space_edge(catalogue, overlay, room, layout):
			return true
	return false

func sides() -> Array[EdgeWay]:
	if _closed_part:
		push_error("EdgeWays.sides(): sides_of() made part of the closed records; a whole table needs a fresh EdgeWays")
		return []
	var found: Array[EdgeWay] = all()
	if not _closed_made:
		_closed.clear()
		_make_closed()
		_closed_made = true
	var seen: Dictionary[String, bool] = {}
	for held: EdgeWay in found:
		seen[held.key] = true
	for closed: EdgeWay in _closed:
		if not seen.has(closed.key):
			found.append(closed)
	return found

func _make_closed(only: Dictionary = {}) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
	for room: Variant in ids:
		var id: String = str(room)
		var exits: Dictionary = catalogue.exits_of(id)
		for direction: String in SIDE_DIRS + VERTICAL:
			if not only.is_empty() and not only.has(id + ":" + direction):
				continue
			if _has_face(id, direction):
				continue
			var entry: Dictionary = exits.get(direction, {})
			if MapPresentation.visible_exit(entry):
				LandAsk.begin()
				var void_edge: EdgeWay = _single(id, direction, true)
				note_questions(void_edge.key, LandAsk.end())
				_keep(void_edge, id + ":" + direction)
				continue
			var side: int = SIDE_DIRS.find(direction)
			if side < 0:
				continue
			var partner: String = ""
			var touching: String = ""
			for neighbour: Variant in layout.beside(id, side):
				var other: String = str(neighbour)
				if other == id or not catalogue.rooms.has(other):
					continue
				if not _has_face(other, MapPresentation.opposite(direction)):
					partner = other
					break
				if touching.is_empty():
					touching = other
			LandAsk.begin()
			var edge: EdgeWay = _pair(id, direction, partner)
			note_questions(edge.key, LandAsk.end())
			if partner.is_empty():
				edge.beside = touching
			_keep(edge, id + ":" + direction)

func sides_of(ids: Array) -> Array[EdgeWay]:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if _closed_made or _closed_part:
		push_error("EdgeWays.sides_of(): call it once, on a fresh EdgeWays")
		return []
	var into: Dictionary = _tried_by()
	var rooms: Dictionary[String, bool] = {}
	for room: Variant in ids:
		if catalogue.rooms.has(str(room)):
			rooms[str(room)] = true
	var reach: Dictionary = {}
	while true:
		reach = closed_reach(rooms.keys(), into)
		var grew: bool = false
		for face: Variant in reach:
			var room: String = str(face).rsplit(":", true, 1)[0]
			if not rooms.has(room):
				rooms[room] = true
				grew = true
		if not grew:
			break
	_closed_part = true
	if not reach.is_empty():
		_make_closed(reach)
	var found: Array[EdgeWay] = []
	var seen: Dictionary[String, bool] = {}
	sides_rooms.clear()
	for room: String in rooms:
		sides_rooms.append(room)
		for direction: String in SIDE_DIRS + VERTICAL:
			var held: EdgeWay = record(room, direction)
			if held != null and not seen.has(held.key):
				seen[held.key] = true
				found.append(held)
	return found

func _tried_by() -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var into: Dictionary = {}
	for room: Variant in catalogue.rooms:
		var id: String = str(room)
		var exits: Dictionary = catalogue.exits_of(id)
		for side: int in range(SIDE_DIRS.size()):
			if MapPresentation.visible_exit(exits.get(SIDE_DIRS[side], {})):
				continue
			var back: String = MapPresentation.opposite(SIDE_DIRS[side])
			for neighbour: Variant in layout.beside(id, side):
				if str(neighbour) == id:
					continue
				var face: String = str(neighbour) + ":" + back
				if not into.has(face):
					into[face] = []
				(into[face] as Array).append(id + ":" + SIDE_DIRS[side])
	return into

func closed_reach(ids: Array, into: Dictionary) -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var reach: Dictionary = {}
	var todo: Array[String] = []
	for room: Variant in ids:
		for direction: String in SIDE_DIRS + VERTICAL:
			todo.append(str(room) + ":" + direction)
	while not todo.is_empty():
		var face: String = todo.pop_back()
		if reach.has(face):
			continue
		var parts: PackedStringArray = face.rsplit(":", true, 1)
		var id: String = parts[0]
		var direction: String = parts[1]
		if not catalogue.rooms.has(id) or _has_face(id, direction):
			continue
		reach[face] = true
		var side: int = SIDE_DIRS.find(direction)
		if side < 0:
			continue
		if not MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
			var back: String = MapPresentation.opposite(direction)
			for neighbour: Variant in layout.beside(id, side):
				if str(neighbour) != id and catalogue.rooms.has(str(neighbour)):
					todo.append(str(neighbour) + ":" + back)
		for chooser: Variant in into.get(face, []):
			todo.append(str(chooser))
	return reach

func rank_of(edge: EdgeWay, order: Dictionary) -> Array:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var dirs: Array[String] = SIDE_DIRS + VERTICAL
	var made: String = _made_from.get(edge.key, "")
	if not made.is_empty():
		var parts: PackedStringArray = made.rsplit(":", true, 1)
		return [1, parts[0], dirs.find(parts[1])]
	var rooms: Dictionary[String, bool] = {}
	for room: String in [edge.a, edge.b, edge.far] + Array(edge.also):
		if not room.is_empty():
			rooms[room] = true
			for source: String in _sources_of(room):
				rooms[source] = true
	var best: Array = []
	for room: String in rooms:
		if not catalogue.rooms.has(room):
			continue
		var exits: Dictionary = catalogue.exits_of(room)
		for direction: String in dirs:
			if not (exits.has(direction) and MapPresentation.visible_exit(exits[direction])):
				continue
			var face: String = room + ":" + direction
			if not _way_keys.has(face):
				record(room, direction)
			if str(_way_keys.get(face, "")) != edge.key:
				continue
			if best.is_empty() or int(order[room]) < int(order[str(best[1])]) or (room == str(best[1]) and dirs.find(direction) < int(best[2])):
				best = [0, room, dirs.find(direction)]
	return best

func _sources_of(id: String) -> Array:
	if _sources.is_empty():
		var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
		_sources[""] = []
		for room: Variant in catalogue.rooms:
			var exits: Dictionary = catalogue.exits_of(str(room))
			for direction: Variant in exits:
				if not MapPresentation.visible_exit(exits[direction]):
					continue
				for target: Variant in (exits[direction] as Dictionary).get("outgoing", []):
					if not _sources.has(str(target)):
						_sources[str(target)] = []
					if not str(room) in (_sources[str(target)] as Array):
						(_sources[str(target)] as Array).append(str(room))
	return _sources.get(id, [])

func note_questions(key: String, questions: Array) -> void:
	if key.is_empty() or questions.is_empty():
		return
	_lock.lock()
	var held: Array = land_questions.get(key, [])
	for question: Variant in questions:
		if not question in held:
			held.append(question)
	held.sort()
	land_questions[key] = held
	_lock.unlock()

func remake(edge: EdgeWay) -> EdgeWay:
	var made_from: String = _made_from.get(edge.key, "")
	if made_from.is_empty():
		var made: EdgeWay = _compute(edge.a, edge.dir_a)
		if made != null:
			lay_looks(made)
		return made
	var parts: PackedStringArray = made_from.rsplit(":", true, 1)
	if edge.b.is_empty() and edge.unmapped:
		return _single(parts[0], parts[1], true)
	var other: String = edge.b if edge.a == parts[0] else edge.a
	var again: EdgeWay = _pair(parts[0], parts[1], other)
	again.beside = edge.beside
	return again

func _has_face(id: String, direction: String) -> bool:
	var held: EdgeWay = record(id, direction)
	return held != null and ((held.a == id and held.dir_a == direction) or (held.b == id and held.dir_b == direction))

func _keep(edge: EdgeWay, made_from: String) -> void:
	_lock.lock()
	_closed.append(edge)
	_made_from[edge.key] = made_from
	_records[edge.a + ":" + edge.dir_a] = edge
	if not edge.b.is_empty():
		_records[edge.b + ":" + edge.dir_b] = edge
	_lock.unlock()

func _single(id: String, direction: String, led: bool) -> EdgeWay:
	var edge := EdgeWay.new()
	edge.a = id
	edge.dir_a = direction
	edge.key = "%s:%s|" % [id, direction]
	edge.exit_a = led
	edge.unmapped = led
	edge.passage = "vertical" if direction in VERTICAL else "none"
	var vertical: bool = direction in VERTICAL
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if not vertical:
		edge.closure_a = _closure(id, SIDE_DIRS.find(direction))
	edge.class_pair = "%s>/%s" % [group(catalogue.field(id, "terrain", "")), edge.passage]
	var said: Dictionary = EdgeWays.kind_from({"vertical": vertical, "void": true})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	edge.evidence = {"kind": "EdgeWays.kind_from(): " + edge.kind_by}
	return edge

func _pair(id: String, direction: String, other: String) -> EdgeWay:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var back: String = MapPresentation.opposite(direction)
	var edge := EdgeWay.new()
	if other.is_empty() or id.naturalnocasecmp_to(other) < 0:
		edge.a = id
		edge.dir_a = direction
		edge.b = other
		edge.dir_b = back if not other.is_empty() else ""
	else:
		edge.a = other
		edge.dir_a = back
		edge.b = id
		edge.dir_b = direction
	edge.key = "%s:%s|%s" % [edge.a, edge.dir_a, ("%s:%s" % [edge.b, edge.dir_b]) if not edge.b.is_empty() else ""]
	var side_a: int = SIDE_DIRS.find(edge.dir_a)
	edge.closure_a = _closure(edge.a, side_a)
	if not edge.b.is_empty():
		edge.closure_b = _closure(edge.b, SIDE_DIRS.find(edge.dir_b))
	edge.class_pair = "%s>%s/none" % [group(catalogue.field(edge.a, "terrain", "")), group(catalogue.field(edge.b, "terrain", "")) if not edge.b.is_empty() else ""]
	var hand: String = "none" if MapPresentation.hand_none(catalogue, overlay, edge.a, side_a, layout.beside(edge.a, side_a)) else ""
	var said: Dictionary = EdgeWays.kind_from({"hand": hand})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	edge.evidence = {"kind": "EdgeWays.kind_from(): " + edge.kind_by}
	return edge

func _leads(id: String, direction: String, to: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	return MapPresentation.visible_exit(entry) and to in entry.get("outgoing", [])

func segments(id: String, side: int) -> Dictionary:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if side < 0 or not catalogue.rooms.has(id):
		return {}
	var beside: Array = layout.beside(id, side)
	var sets: Array = []
	for run: Dictionary in RoomFacts.side_runs_of(layout, id, side, beside):
		if not run["rooms"] in sets:
			sets.append(run["rooms"])
	var door_class: String = door_class_of(id, side)
	var key: String = edge_key(id, side)
	var facts_of: Dictionary = {}
	var out: Dictionary = {WHOLE_SIDE: {"side": _side_facts(facts_of, id, side, beside, key, door_class)}}
	for rooms: Array in sets:
		var way: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, rooms, true, layout)
		var still: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, rooms, false, layout)
		var entry: Dictionary = {"way": way, "side": _side_facts(facts_of, id, side, rooms, key, door_class)}
		if still != way:
			entry["still"] = still
		out[",".join(rooms)] = entry
	if _secret_on(catalogue, id, side, beside):
		SecretsHidden.asking(catalogue, _unfound.bind(out, id, side, sets, beside))
	return out

func _unfound(out: Dictionary, id: String, side: int, sets: Array, beside: Array) -> void:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	for rooms: Array in sets:
		var entry: Dictionary = out[",".join(rooms)]
		var hidden: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, rooms, true, layout)
		var hidden_still: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, rooms, false, layout)
		if hidden != entry["way"]:
			entry["hidden"] = hidden
		if hidden_still != entry.get("still", entry["way"]):
			entry["hidden_still"] = hidden_still
	out[WHOLE_SIDE]["hidden"] = MapPresentation.boundary(catalogue, overlay, id, side, beside, true, layout)

func _side_facts(made: Dictionary, id: String, side: int, rooms: Array, key: String, door_class: String) -> Dictionary:
	var names := PackedStringArray()
	for room: Variant in rooms:
		names.append(str(room))
	var set_key: String = ",".join(names)
	if not made.has(set_key):
		made[set_key] = BorderFacts.of(_catalogue.get_ref() as MapCatalogue, _overlay.get_ref() as MapOverlay, id, side, rooms, key, door_class)
	return (made[set_key] as Dictionary).duplicate(true)

const WHOLE_SIDE: String = "*"

func door_class_of(id: String, side: int) -> String:
	var door: Dictionary = EdgeTable.door_of(self, id, SIDE_DIRS[side])
	return "" if door.is_empty() else "hidden" if not str(door.get("cover", "")).is_empty() else "door"

static func _secret_on(catalogue: MapCatalogue, id: String, side: int, beside: Array) -> bool:
	if MapPresentation.secret_door(catalogue.rooms[id]["exits"].get(SIDE_DIRS[side], {})):
		return true
	var back: String = SIDE_DIRS[(side + 2) % 4]
	for other: Variant in beside:
		if catalogue.rooms.has(str(other)) and MapPresentation.secret_door(catalogue.rooms[str(other)]["exits"].get(back, {})):
			return true
	return false



func _closure(id: String, side: int) -> Dictionary:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var said: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, null, true, layout)
	var kind: String = str(said.get("kind", "none"))
	var closure: Dictionary = {"kind": kind, "opening": bool(said.get("opening", false)), "door": bool(said.get("door", false)),
		"mouth": bool(said.get("mouth", false)), "named": bool(said.get("named", false)), "bank": str(said.get("bank", "")),
		"sea": bool(said.get("sea", false))}
	var named: String = MapPresentation.named_opening(catalogue, id, side)
	if not named.is_empty():
		closure["named_opening"] = named
	if said.has("open_by"):
		closure["open_by"] = str(said["open_by"])
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)
	var outdoor: bool = not MapPresentation.is_indoor(catalogue, overlay, id) or not PlaceFloor.natural_terrain(catalogue, id).is_empty()
	var place: String = EdgeRules.border_place_of(terrain)
	if outdoor and not place.is_empty() and kind in ["rock", "hedge"]:
		var beside: Array = layout.beside(id, side)
		var accent: String = EdgeRules.accent_at(catalogue, overlay, id, side, kind, place, false, edge_key(id, side), beside)
		if accent == "hedge" and (terrain == "BRUSH" \
				or str(MapPresentation.side_style(catalogue, overlay, id, side, beside, kind).get("kind", "")) in EdgeRules.GROWTH_STYLES):
			accent = "growth"
		closure["accent"] = accent
	return closure

func _one_way(edge: EdgeWay, evidence: Dictionary) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	edge.high_face = "a" if edge.exit_a else "b"
	var from: String = edge.a if edge.exit_a else edge.b
	var said: Dictionary = OneWayKind.of(catalogue, from, edge.dir_a if edge.exit_a else edge.dir_b, edge.b if edge.exit_a else edge.a)
	edge.one_way_kind = str(said.get("kind", ""))
	edge.cue = str(said.get("cue", ""))
	evidence["one_way"] = {"by": "OneWayKind.of(%s)" % from, "reason": str(said.get("reason", "")),
		"words_from": said.get("words_from", {}), "words_to": said.get("words_to", {}), "reverse": str(said.get("reverse", "")),
		"way_back": int(said.get("way_back", -1)), "flags": (catalogue.exits_of(from).get(edge.dir_a if edge.exit_a else edge.dir_b, {}) as Dictionary).get("flags", [])}

func _entry_between(id: String, side: int, other: String) -> Dictionary:
	var entry: Dictionary = MapPresentation.door_entry(_catalogue.get_ref() as MapCatalogue, id, side, _overlay.get_ref() as MapOverlay)
	var leads: Array = entry.get("outgoing", [])
	return entry if other in leads or id in leads or (other.is_empty() and not entry.is_empty() and leads.all(func(to: Variant) -> bool: return str(to) == id)) else {}

func _door(faces: PackedStringArray) -> Dictionary:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var face: String = faces[0]
	var side: int = SIDE_DIRS.find(faces[1])
	var entry: Dictionary = _entry_between(faces[0], side, faces[2])
	if entry.is_empty() and not faces[2].is_empty():
		face = faces[2]
		side = SIDE_DIRS.find(faces[3])
		entry = _entry_between(faces[2], side, faces[0])
	if entry.is_empty():
		return {}
	var called: String = EdgeRules.door_called(catalogue, overlay, face, side, entry)
	var names: Array = [MapPresentation.door_name(catalogue, faces[0], faces[1]), MapPresentation.door_name(catalogue, faces[2], faces[3])]
	var stated: String = MapPresentation.stated_leaf(catalogue, overlay, face, side, entry)
	var named: String = DoorLook.door_named(called, names, not stated.is_empty())
	var look: String = MapPresentation.door_look(catalogue, overlay, face, side, layout, named)
	door_looks += 1
	var flags: Array = entry.get("flags_both", entry.get("door_flags", []))
	var family: String = MapPresentation.door_family(named)
	var hidden: bool = "HIDDEN" in flags
	for pair: Array in [[faces[0], faces[1]], [faces[2], faces[3]]]:
		var own: Dictionary = catalogue.exits_of(str(pair[0])).get(str(pair[1]), {}) if not str(pair[0]).is_empty() else {}
		hidden = hidden or (MapPresentation.visible_exit(own) and "HIDDEN" in own.get("door_flags", []))
	var made: Dictionary = {"flags": flags, "names": names, "called": called, "named": named, "family": family, "look": look,
		"secret": MapPresentation.secret_door(entry), "cover": EdgeRules.cover_of(look, named) if hidden else "",
		"face": "a" if face == faces[0] else "b",
		"size": float(MapPresentation.stated_side(catalogue, overlay, "door_sizes", face, side,
			faces[2] if face == faces[0] else faces[0], 1.0))}
	if look == "growth" or family == "growth":
		made["growth"] = MapPresentation.growth_look(catalogue, overlay, faces[0], SIDE_DIRS.find(faces[1]), named)
	if not stated.is_empty():
		made["leaf_said"] = stated
	made.make_read_only()
	return made

func _doorway(edge: EdgeWay, evidence: Dictionary) -> void:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	for pair: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
		var room: String = str(pair[0])
		var opening: Dictionary = overlay.opening_on(catalogue, room, str(pair[1]))
		if opening.is_empty():
			continue
		var name: String = str(opening["prop"])
		edge.doorway_prop = {"kind": PropNames.kind_of(name), "look": PropNames.appearance_of(name),
			"room": room, "dropped": bool(opening["dropped"]),
			"loose_arch": not EdgeWay.closed(edge.closure_a) and not EdgeWay.closed(edge.closure_b) and edge.passage != "into-space",
			"with_door": not edge.door.is_empty()}
		evidence["doorway_prop"] = "MapOverlay.opening_on() of %s (%s)" % [room, str(opening.get("origin", ""))]
		return

func _portal(edge: EdgeWay, evidence: Dictionary, paired: bool) -> void:
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var entries: Array = []
	var faces: Array = [["a", edge.a, edge.dir_a], ["b", edge.b, edge.dir_b]] if paired else [["a", edge.a, edge.dir_a]]
	for pair: Array in faces:
		for found: Dictionary in layout.portals_from(str(pair[1])):
			if str(found.get("dir", "")) == str(pair[2]):
				entries.append({"face": str(pair[0]), "space": str(found.get("space", found.get("id", ""))), "look": str(found.get("look", "")),
					"icon": str(found.get("icon", "")), "model": str(found.get("model", "")), "by": str(found.get("by", ""))}.merged({"hand_front": (found["hand_front"] as Dictionary).duplicate()} if found.has("hand_front") else {}))
	if not entries.is_empty():
		edge.portal = (entries[0] as Dictionary).merged({"spaces": entries.slice(1).filter(func(e: Dictionary) -> bool: return e["space"] != entries[0]["space"])})
		evidence["portal"] = "MapLayout.portals_from() of the edge's faces"

static func unmodelled(edge: EdgeWay) -> bool:
	return not edge.portal.is_empty() and str(edge.portal.get("look", "")) == "none" and edge.passage != "vertical"

func _vertical(edge: EdgeWay, evidence: Dictionary) -> void:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	edge.passage = "vertical"
	var from: String = edge.a if edge.exit_a else edge.b
	var direction: String = edge.dir_a if edge.exit_a else edge.dir_b
	var said: Dictionary = RoomWays.way_of(catalogue, overlay, from, direction)
	edge.way = {"kind": str(said.get("kind", "")), "material": str(said.get("material", "")), "origin": str(said.get("origin", "")),
		"mine": DoorLook.mine_of(RoomWords.joined(catalogue, edge.b if edge.dir_a == "up" else edge.a))}
	evidence["way"] = "RoomWays.way_of(%s, %s); mine: the higher room's words (DoorLook.mine_of())" % [from, direction]
	var entry: Dictionary = catalogue.exits_of(from).get(direction, {})
	if "DOOR" in entry.get("flags", []):
		var name: String = MapPresentation.door_name(catalogue, from, direction)
		edge.door = {"flags": entry.get("door_flags", []), "names": [MapPresentation.door_name(catalogue, edge.a, edge.dir_a),
			MapPresentation.door_name(catalogue, edge.b, edge.dir_b)], "called": name,
			"family": "", "look": "", "secret": MapPresentation.secret_door(entry), "cover": ""}
		edge.door["family"] = DoorLook.vertical_family(name, edge.door["names"])
		edge.door.merge(DoorLook.of({"door": edge.door, "vertical": direction}))
		edge.door.erase("named")
		evidence["door"] = "the exit's DOOR flag; MapPresentation.door_name(); DoorLook.of() for its lid"
	edge.way_kind = "door" if not edge.door.is_empty() else str(edge.way["kind"])


func look_facts(id: String, direction: String) -> Dictionary:
	var held: Dictionary = own_door(id, direction)
	var side: int = SIDE_DIRS.find(direction)
	if held.is_empty() or side < 0:
		return {}
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var edge: EdgeWay = record(id, direction)
	var kind: String = str((edge.closure_of(id) if edge != null else {}).get("kind", "none"))
	var look: String = MaterialRule.wall_look(overlay.resolve(catalogue, id).get("materials"))
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if look.is_empty() and catalogue.rooms.has(far):
		look = MaterialRule.wall_look(overlay.resolve(catalogue, far).get("materials"))
	var beside: Array = layout.beside(id, side)
	var named: String = str(held.get("named", ""))
	return {"door": held, "entry": MapPresentation.door_entry(catalogue, id, side, overlay), "side_kind": kind,
		"kit": KitFace.of(catalogue, overlay, id, side), "wall_look": look,
		"palisade": Settlements.palisade_gate(catalogue, overlay, id, side, layout),
		"hedge_gate": kind == "hedge" and bool(MapPresentation.side_style(catalogue, overlay, id, side, beside, kind).get("gate", false)),
		"plug": MapPresentation.boulder_door(catalogue, overlay, id, side, beside), "log_big": EdgeRules.log_big(catalogue, id, beside),
		"faces": MapPresentation.door_faces(catalogue, id, side, named), "model": _door_model(named),
		"reading": _door_reading(catalogue, id, direction, far), "words": _door_words(catalogue, id, direction, ""),
		"seen_gate": MapPresentation.seen_gate(overlay.resolve(catalogue, id), side), "city_gate": edge != null and str(edge.portal.get("piece", edge.portal.get("icon", ""))) in DoorLook.CITY_PIECES,
		"stated_open": bool(held.get("secret", false)) \
			and str((overlay.resolve(catalogue, id).get("boundaries", {}) as Dictionary).get(direction, "")) == "none"}

func _door_reading(catalogue: MapCatalogue, id: String, direction: String, far: String) -> Dictionary:
	for row: Dictionary in _door_words(catalogue, id, direction, far):
		if DoorLook.KIND_FAMILIES.has(str(row.get("kind", ""))):
			return row
	return {}

func _door_words(catalogue: MapCatalogue, id: String, direction: String, far: String) -> Array[Dictionary]:
	if not _door_reads_loaded:
		_door_reads = DoorReads.load_table()
		_door_reads_loaded = true
	var rows: Array[Dictionary] = [DoorReads.of(_door_reads, catalogue, id, direction)]
	rows.append(DoorReads.of(_door_reads, catalogue, far, MapPresentation.opposite(direction)) if not far.is_empty() else {})
	return rows

func face_secret(id: String, direction: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var hand: int = MapPresentation.hand_face_secret(catalogue, _overlay.get_ref() as MapOverlay, id, MapPresentation.SIDES.find(direction))
	if hand != 0:
		return hand > 0
	var own: Dictionary = catalogue.exits_of(id).get(direction, {})
	if MapPresentation.visible_exit(own):
		return MapPresentation.secret_door(own)
	return bool(door(id, direction).get("secret", false))

func own_door(id: String, direction: String) -> Dictionary:
	var held: Dictionary = door(id, direction)
	if held.is_empty() or not direction in SIDE_DIRS:
		return held
	var secret: bool = face_secret(id, direction)
	if secret == bool(held.get("secret", false)):
		return held
	var own: Dictionary = held.duplicate()
	own["secret"] = secret
	if not secret:
		own["cover"] = ""
		own["flags"] = (held.get("flags", []) as Array).filter(func(flag: Variant) -> bool: return str(flag) != "HIDDEN")
	return own

func look_of_face(id: String, direction: String) -> Dictionary:
	var facts: Dictionary = look_facts(id, direction)
	return DoorLook.of(facts) if not facts.is_empty() else {}

func house_stands(rooms: Array) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	if catalogue == null or overlay == null:
		return false
	if _buildings == null:
		_buildings = MapBuildings.new()
		_buildings.configure(catalogue, overlay)
	var stood: Array = rooms.filter(func(id: Variant) -> bool: return _buildings.stands(str(id)))
	if stood.is_empty():
		return false
	if Settlements.is_smial(catalogue, overlay, rooms):
		return true
	return stood.any(func(id: Variant) -> bool: return not DoorLook.standing_model(catalogue, overlay, str(id), _buildings).is_empty())

func lay_looks(edge: EdgeWay) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var side_a: int = SIDE_DIRS.find(edge.dir_a)
	if side_a < 0:
		if not edge.portal.is_empty():
			edge.portal = edge.portal.merged(_vertical_look(edge), true)
		return
	if not edge.portal.is_empty():
		var portal: Dictionary = edge.portal.duplicate()
		portal.merge(DoorLook.portal_of(_portal_facts(edge, edge.portal)), true)
		portal["by_space"] = {}
		for entry: Dictionary in portal.get("spaces", []):
			portal["by_space"][str(entry["space"])] = DoorLook.portal_of(_portal_facts(edge, entry))
		edge.portal = portal
	for pair: Array in [[edge.a, side_a, edge.exit_a, edge.closure_a], [edge.b, SIDE_DIRS.find(edge.dir_b), edge.exit_b, edge.closure_b]]:
		var room: String = str(pair[0])
		var side: int = int(pair[1])
		if room.is_empty() or side < 0 or not bool(pair[2]):
			continue
		var home: StringName = layout.space_of(room)
		if edge.home.is_empty() and not str(home).is_empty() and home != MapLayout.WORLD and SpaceSchema.door_only(layout.space(home)):
			edge.home = {"face": edge.face_of(room), "doorway": LegendHomeWay.is_doorway(catalogue, room, side, home, layout),
				"by": "LegendHomeWay.is_doorway(): the home's words make its way an open doorway"}
			if SpaceSchema.legend_house(layout.space(home)) and house_stands([room]):
				edge.home["house"] = "model"
				edge.home["house_by"] = "SpaceSchema.legend_house() and EdgeWays.house_stands(): the legend home's house is a hobbit's hill or a model"
		if edge.arch.is_empty() and edge.door.is_empty() and edge.portal.is_empty() and edge.passage != "water" \
				and not EdgeRules.portal_way(catalogue, room, side):
			var reading: Dictionary = RoomFacts.way_reading(catalogue, overlay, room, side)
			var arch: Dictionary = DoorLook.arch_of(reading, PlacePeople.kit_culture(catalogue, room),
				str(KitFace.of(catalogue, overlay, room, side).get("kit", "")), str((pair[3] as Dictionary).get("accent", "")) in ["hedge", "trees", "growth"])
			if not arch.is_empty() and house_stands([edge.a, edge.b].filter(func(id: Variant) -> bool: return not str(id).is_empty())):
				arch = {}
			if not arch.is_empty():
				arch["face"] = edge.face_of(room)
				arch["by"] = "RoomFacts.way_reading() of %s: \"%s\"" % [room, str(reading.get("word", ""))]
				edge.arch = arch
	if edge.arch.is_empty():
		edge.arch = _elven_open(edge)

func _vertical_look(edge: EdgeWay) -> Dictionary:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var room: String = edge.a if str(edge.portal.get("face", "a")) == "a" else edge.b
	var space: String = str(edge.portal.get("space", ""))
	var hand_props: Array = []
	var stated: Variant = overlay.rooms().get(room) if overlay != null else null
	if stated is Dictionary:
		for value: Variant in (stated as Dictionary).get("hand", []):
			hand_props.append(str((value as Dictionary).get("prop", "")) if value is Dictionary else str(value))
	var pieces: Array = []
	for found: Dictionary in layout.portals_from(room):
		if str(found.get("space", found.get("id", ""))) == space and str(found.get("dir", "")) in SIDE_DIRS and str(found.get("look", "")) == "model":
			pieces.append("%s %s" % [room, str(found["dir"])])
	return {"piece": DoorLook.vertical_piece({"look": str(edge.portal.get("look", "")), "by": str(edge.portal.get("by", "")),
			"way_icon": str(edge.portal.get("icon", "")), "icon": str(layout.space(StringName(space)).get("icon", ""))}),
		"in_piece": DoorLook.in_piece_of({"hand_props": hand_props, "pieces": pieces})}

func _elven_open(edge: EdgeWay) -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if edge.kind != EdgeWay.OPEN and edge.kind != EdgeWay.OPENING:
		return {}
	if edge.b.is_empty() or not edge.door.is_empty() or not edge.portal.is_empty() or edge.passage != "level":
		return {}
	var faces: Array = [[edge.a, edge.dir_a, edge.closure_a], [edge.b, edge.dir_b, edge.closure_b]]
	var kits: Array[Dictionary] = []
	for face: Array in faces:
		kits.append(KitFace.of(catalogue, overlay, str(face[0]), SIDE_DIRS.find(str(face[1]))))
	var kit: String = WallKits.side_kit(str(kits[0].get("kit", "")), bool(kits[0].get("roofed", false)),
		str(kits[1].get("kit", "")), bool(kits[1].get("roofed", false)))
	var city: bool = false
	var exit_here: bool = edge.exit_a or edge.exit_b
	var rooms: Array = []
	for face: Array in faces:
		city = city or str(catalogue.field(str(face[0]), "terrain", "")) == "CITY"
		rooms.append({"wet": SideWater.wet(catalogue, [str(face[0])]), "text": str(catalogue.field(str(face[0]), "description", "")),
			"side": str(face[1])})
	for index: int in range(2):
		var face: Array = faces[index]
		var side: int = SIDE_DIRS.find(str(face[1]))
		var closure: Dictionary = face[2]
		var found: Dictionary = DoorLook.elven_open({"kit": kit, "family": str(kits[index].get("family", "")),
			"door": bool(closure.get("door", false)), "mouth": bool(closure.get("mouth", false)), "climbs": false,
			"wide": EdgeRules.open_wide(catalogue, overlay, layout, str(face[0]), side, closure), "city": city, "exit_here": exit_here, "rooms": rooms})
		if not found.is_empty():
			found["face"] = edge.face_of(str(face[0]))
			return found
	return {}

func _portal_facts(edge: EdgeWay, into_space: Dictionary) -> Dictionary:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var room: String = edge.a if str(into_space.get("face", "a")) == "a" else edge.b
	var direction: String = edge.dir_a if room == edge.a else edge.dir_b
	var space: StringName = StringName(str(into_space.get("space", "")))
	var record: Dictionary = layout.space(space)
	var front: Dictionary = layout.front_way(space)
	var inside: String = str(front.get("to", ""))
	var wants: bool = str(record.get("display", "")) == "miniature" and not str(record.get("icon_by", "")) in ["hand", "rule"] \
		and str(record.get("kind", "")) != "path" and not record.has("model") and str(front.get("room", "")) == room \
		and str(front.get("dir", "")) == direction
	var parts: PackedStringArray = []
	for id: String in [room, inside]:
		var data: Dictionary = catalogue.rooms.get(id, {})
		parts.append(str(data.get("name", "")))
		parts.append(MapCatalogue.first_field(data, "description"))
	var door: bool = false
	var named: String = str(edge.door.get("named", ""))
	for face: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
		var entry: Dictionary = catalogue.exits_of(str(face[0])).get(str(face[1]), {}) if not str(face[0]).is_empty() else {}
		if "DOOR" in entry.get("flags", []):
			door = true
			if named.is_empty():
				named = MapPresentation.door_name(catalogue, str(face[0]), str(face[1]))
	var outside: String = str(front.get("room", ""))
	var side_out: int = SIDE_DIRS.find(str(front.get("dir", "")))
	var front_way: bool = str(front.get("room", "")) == room and str(front.get("dir", "")) == direction
	var into: String = inside if front_way else (edge.b if room == edge.a else edge.a)
	var members: Array = record.get("members", [])
	var evil: int = members.filter(func(id: Variant) -> bool: return catalogue.rooms.has(str(id)) and catalogue.field(str(id), "align", "") == "EVIL").size()
	var region: String = Settlements.region_around(catalogue, _overlay.get_ref() as MapOverlay, members) if not members.is_empty() else ""
	var model: Dictionary = {"icon": str(record.get("icon", "")), "kind": str(record.get("kind", "")), "dark": bool(record.get("dark", false)),
		"name": str(record.get("name", "")), "evil": not members.is_empty() and evil * 3 >= members.size(), "front_way": front_way,
		"region": region if not region.is_empty() else Settlements.region_around(catalogue, _overlay.get_ref() as MapOverlay, [room]),
		"inside_name": str((catalogue.rooms.get(into, {}) as Dictionary).get("name", "")),
		"own_names": " . ".join(members.map(func(id: Variant) -> String: return str((catalogue.rooms.get(str(id), {}) as Dictionary).get("name", "")))),
		"outside_name": str((catalogue.rooms.get(room, {}) as Dictionary).get("name", "")),
		"mine_words": RoomWords.joined(catalogue, into) if catalogue.rooms.has(into) else "",
		"dark_keep": front_way and DoorLook.dark_keep(record), "cave_door": front_way and DoorLook.cave_door(catalogue, record, outside, inside), "hand_icon": str(record.get("icon_by", "")) == "hand",
		"city": catalogue.city_street(outside if front_way else room),
		"hobbit_house": Settlements.hobbit_house(catalogue, _overlay.get_ref() as MapOverlay, str(record.get("icon", "")), members)}
	var way_out: String = outside if front_way else room
	model.merge(DoorLook.mouth_facts(catalogue, layout, record, room, direction, way_out, inside if front_way else into, _closure))
	model["hand"] = DoorLook.hand_mouth(str(space), room, direction)
	model["seed"] = SpaceSchema.seed_of(layout, str(space))
	model["storeys"] = int(record.get("storeys", 0))
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	model.merge({"look": str(into_space.get("look", "")), "by": str(into_space.get("by", "")), "way_icon": str(into_space.get("icon", "")),
		"dug": layout.rooms.has(into) and CaveRule.applies_to(layout.terrain_of(into)),
		"underground": catalogue.rooms.has(into) and SkyRule.on(catalogue, overlay, layout).sky(into) == SkyRule.UNDERGROUND,
		"outside_open": catalogue.rooms.has(room) and SkyRule.on(catalogue, overlay, layout).sky(room) == SkyRule.OPEN})
	return model.merged({"words": " . ".join(parts).to_lower(), "open": layout.rooms.has(inside) and not layout.built_or_dug(inside), "front": wants,
		"door": door, "named": named, "family": MapPresentation.door_family(named),
		"cave": str(record.get("kind", "")) in DoorLook.MOUTH_KINDS and str(record.get("icon", "")) == "cave",
		"under": catalogue.rooms.has(way_out) and str(catalogue.field(way_out, "terrain", "")) in ["INDOORS", "CAVERN", "TUNNEL"],
		"mouth_words": DoorLook.mouth_words(catalogue, outside, inside) if front_way else DoorLook.mouth_words(catalogue, room, into),
		"hand_look": str(MapPresentation.stated_side(catalogue, _overlay.get_ref() as MapOverlay, "door_looks", outside, side_out, inside, "")) \
			if side_out >= 0 and catalogue.rooms.has(outside) else ""})

func _door_model(name: String) -> String:
	if name.is_empty():
		return ""
	if _door_models.is_empty():
		var parsed: Variant = JsonFile.read(DOOR_MODELS) if FileAccess.file_exists(DOOR_MODELS) else null
		_door_models = (parsed as Dictionary).get("doors", {"": {}}) if parsed is Dictionary else {"": {}}
	var entry: Variant = _door_models.get(name.to_lower(), {})
	return str((entry as Dictionary).get("model", "")) if entry is Dictionary else ""

func edge_key(id: String, side: int) -> String:
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var cell: Vector3i = layout.cell_of(id)
	match side:
		0:
			return "v:%d:%d:%d" % [cell.x, cell.y, cell.z]
		2:
			return "v:%d:%d:%d" % [cell.x + 1, cell.y, cell.z]
		1:
			return "h:%d:%d:%d" % [cell.x, cell.y + 1, cell.z]
	return "h:%d:%d:%d" % [cell.x, cell.y, cell.z]

static func group(terrain: String) -> String:
	if terrain in Vocab.terrain("water"):
		return "water"
	if terrain == "UNDERWATER":
		return "underwater"
	if terrain in ["TUNNEL", "CAVERN"]:
		return "under"
	if terrain == "INDOORS":
		return "indoors"
	if terrain == "CITY":
		return "city"
	if terrain in ["FIELD", "BRUSH", "FOREST", "HILLS", "MOUNTAINS", "ROAD"]:
		return "land"
	return "other"

static func hidden_cover(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	if not "HIDDEN" in entry.get("flags_both", entry.get("door_flags", [])):
		return ""
	var owner: EdgeWays = owner_for(catalogue, overlay)
	var door: Dictionary = owner.door(id, SIDE_DIRS[side]) if owner != null else {}
	return EdgeRules.cover_of(str(door.get("look", "")), str(door.get("named", "")))
