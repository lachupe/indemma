class_name DiscoveryPolicy
extends WayKnowledge

static func of(catalogue: MapCatalogue) -> DiscoveryPolicy:
	if catalogue == null:
		return null
	if catalogue.discovery == null:
		catalogue.discovery_lock.lock()
		if catalogue.discovery == null:
			catalogue.discovery = DiscoveryPolicy.new(catalogue)
		catalogue.discovery_lock.unlock()
	return catalogue.discovery as DiscoveryPolicy


var enabled: bool = false
signal secrets_changed(id: String, direction: String)
signal changing

var found_doors_only: bool = false
var map_revision: int = 0
var sight_revision: int = 0
var visited: Dictionary[String, bool] = {}
var seen: Dictionary[String, bool] = {}
var secrets: Dictionary = {}
var used_exits: Dictionary = {}
var deathtraps_anyway: bool = true
var signs_early: bool = false
var troll: bool = false
var portal_signs: bool = false
var changes: Array[Array] = []
var configured_at: int = 0
var _exits: Dictionary = {}
var _exits_lock := Mutex.new()
var _map: WeakRef = null
var _standing: Dictionary[String, String] = {}
var _standing_lock := Mutex.new()
var _standing_plans: Dictionary = {}
var _standing_map: int = -1
var _standing_sight: int = -1
var _standing_seen: Dictionary[String, bool] = {}
var _beside: Dictionary = {}

func _init(catalogue: MapCatalogue = null) -> void:
	_map = weakref(catalogue) if catalogue != null else null

var revision: int:
	get:
		return map_revision + sight_revision

func copy_map_knowledge(map: MapCatalogue, copy: MapCatalogue) -> void:
	var policy := DiscoveryPolicy.of(copy)
	policy.enabled = enabled
	if enabled:
		policy.visited = visited.duplicate()
		policy.secrets = secrets.duplicate(true)
		copy.set_meta(BakedEdges.HELD, BakedEdges.of(map))
		copy.set_meta(&"way_records", WayRecords.of(map))

func configure(map: MapCatalogue, knowledge: Dictionary, on: bool) -> void:
	changing.emit()
	enabled = on
	visited.clear()
	seen.clear()
	secrets.clear()
	used_exits.clear()
	_exits.clear()
	var records: Dictionary = knowledge.get("rooms", {})
	for key: String in records:
		var record: Dictionary = records[key]
		var id: String = resolve_key(map, key, record)
		if id.is_empty():
			continue
		if str(record.get("src", "")) == "live":
			if not key.begins_with("local:") or str(record.get("fp", "")) == DiscoveryPolicy.fingerprint(map, id):
				visited[id] = true
	var exits_known: Dictionary = knowledge.get("exits", {})
	for key: String in exits_known:
		var exits: Dictionary = exits_known[key]
		var id: String = resolve_key(map, key, TypedRead.dict(records, key))
		if id.is_empty():
			continue
		var found: Dictionary = {}
		var walked: Dictionary = {}
		for direction: String in exits:
			var record: Dictionary = exits[direction]
			if key.begins_with("local:") and str(record.get("fp", "")) != DiscoveryPolicy.fingerprint(map, id):
				continue
			if record.has("found"):
				found[direction] = true
			if record.has("used"):
				walked[direction] = true
				if row_conceals(WayRecords.side_row(map, id, direction)):
					found[direction] = true
		for direction: String in found:
			for face: Array in faces(map, id, direction):
				var held: Dictionary = secrets.get(face[0], {})
				held[face[1]] = true
				secrets[face[0]] = held
		if not walked.is_empty():
			used_exits[id] = walked
	changes.clear()
	map_revision += 1
	configured_at = map_revision
	secrets_changed.emit("", "")

static func resolve_key(map: MapCatalogue, key: String, record: Dictionary) -> String:
	if RoomKey.kind_of(key) == RoomKey.Kind.SERVER:
		return RoomKey.resolve(map, key)
	var alias: String = str(record.get("mume", ""))
	if not alias.is_empty() and map.room_table.has_server(alias):
		return map.room_table.by_server(alias)
	var local: String = RoomKey.profile_id(key)
	return local if map.room_table.has(local) else ""

func visit(id: String) -> bool:
	if visited.has(id):
		return false
	if enabled:
		changing.emit()
	visited[id] = true
	if enabled:
		map_revision += 1
		changes.append([map_revision, "visit", id])
	return enabled

static func faces(map: MapCatalogue, id: String, direction: String) -> Array[Array]:
	var row: Dictionary = WayRecords.side_row(map, id, direction) if map != null else {}
	var out: Array[Array] = []
	var rows: Dictionary = TypedRead.dict(row, "faces")
	for f: String in rows:
		var face: Dictionary = TypedRead.dict_of(rows[f])
		var room: String = str(face.get("room", ""))
		var dir: String = WayRecords.exit_of(face)
		if not room.is_empty() and not dir.is_empty():
			out.append([room, dir])
	if not out.any(func(face: Array) -> bool: return face[0] == id and face[1] == direction):
		out.append([id, direction])
	return out

func learn(id: String, direction: String) -> bool:
	var held: Object = _map.get_ref() if _map != null else null
	var map: MapCatalogue = held as MapCatalogue
	var learnt: Array[Array] = []
	for face: Array in faces(map, id, direction):
		var found: Dictionary = secrets.get(face[0], {})
		if found.has(face[1]):
			continue
		if enabled and learnt.is_empty():
			changing.emit()
		found[face[1]] = true
		secrets[face[0]] = found
		learnt.append(face)
	if learnt.is_empty():
		return false
	_exits.clear()
	for face: Array in learnt:
		secrets_changed.emit(face[0], face[1])
		if enabled:
			map_revision += 1
			changes.append([map_revision, "learn", face[0]])
	return enabled

func use(id: String, direction: String) -> bool:
	var walked: Dictionary = used_exits.get(id, {})
	if walked.has(direction):
		return false
	walked[direction] = true
	used_exits[id] = walked
	var held: Object = _map.get_ref() if _map != null else null
	var map := held as MapCatalogue
	if map != null and row_conceals(WayRecords.side_row(map, id, direction)):
		learn(id, direction)
	return enabled and not signs_early

func deathtrap_warned(id: String) -> bool:
	return not enabled or (deathtraps_anyway and visited.has(id))

func signs_shown(id: String, direction: String) -> bool:
	return not enabled or signs_early or TypedRead.dict(used_exits, id).has(direction)

func changes_since(revision: int) -> Array[Array]:
	var first: int = changes.size()
	while first > 0 and TypedRead.int_val(changes[first - 1][0]) > revision:
		first -= 1
	return changes.slice(first)

static func revealed_since(map: MapCatalogue, last: HouseApproaches.Reveals) -> HouseApproaches.Reveals:
	var policy := map.discovery as DiscoveryPolicy
	var reveals := HouseApproaches.Reveals.new()
	reveals.source = policy
	reveals.revision = policy.map_revision if policy != null else 0
	reveals.whole = last == null or not is_same(last.source, policy) or (policy != null and policy.configured_at > last.revision)
	if policy != null and not reveals.whole:
		reveals.rooms = policy.rooms_changed_since(last.revision)
	return reveals

func rooms_changed_since(revision: int) -> Array[String]:
	var rooms: Array[String] = []
	for change: Array in changes_since(revision):
		rooms.append(str(change[2]))
	return rooms

func mapped(id: String) -> bool:
	return not enabled or visited.has(id)

func drawn(id: String) -> bool:
	return mapped(id) or seen.has(id)

func _found(id: String, direction: String) -> bool:
	return TypedRead.dict(secrets, id).has(direction)

func exit_said(map: MapCatalogue, id: String, direction: String) -> bool:
	if not enabled or not found_doors_only or not map.room_table.has(id):
		return true
	return not KnownWays.secret_of(map, id, direction) or way_found(map, id, direction)

func secret_known(map: MapCatalogue, id: String, direction: String) -> bool:
	return not enabled or way_found(map, id, direction)

func row_known(row: Dictionary) -> bool:
	return not enabled or row_found(row)

func discovering() -> bool:
	return enabled

static func face_conceals(face: Dictionary) -> bool:
	return WayRecords.conceals(face)

static func face_shows(face: Dictionary) -> bool:
	return TypedRead.flag(face, "exit") and not face_conceals(face)

static func row_conceals(row: Dictionary) -> bool:
	return TypedRead.dict(row, "faces").values().any(func(face: Variant) -> bool: return face_conceals(TypedRead.dict_of(face)))

func side_concealed(row: Dictionary) -> bool:
	return enabled and row_conceals(row) and not row_found(row) and not row_sighted(row)

func frame_concealed(row: Dictionary) -> bool:
	return row_conceals(row) and not row_known(row)

func row_shown(row: Dictionary, in_whole_wall: Callable) -> bool:
	if row_known(row):
		return true
	if not row_sighted(row):
		return false
	var in_wall: Variant = in_whole_wall.call()
	return in_wall is bool and in_wall

func face_hidden(row: Dictionary, in_whole_wall: Callable) -> bool:
	return row_conceals(row) and not row_shown(row, in_whole_wall)

func row_sighted(row: Dictionary) -> bool:
	if not row_conceals(row):
		return false
	for side: Variant in TypedRead.dict(row, "faces").values():
		var face: Dictionary = TypedRead.dict_of(side)
		if face_shows(face) and visited.has(TypedRead.text(face, "room")):
			return true
	return false

func houses_standing(map: MapCatalogue) -> Dictionary[String, String]:
	if not enabled or map == null:
		return {}
	var plans := BuildingIndex.in_use(map)
	_standing_lock.lock()
	if not is_same(plans, _standing_plans) or map_revision != _standing_map or sight_revision != _standing_sight:
		_follow_houses(map, plans)
	var found := _standing
	_standing_lock.unlock()
	return found

func _follow_houses(map: MapCatalogue, plans: Dictionary) -> void:
	var sights := TypedRead.dict(plans, "sights")
	var whole := not is_same(plans, _standing_plans) or _standing_map < configured_at
	var asked: Dictionary[String, bool] = {}
	if whole:
		_beside = TypedRead.dict(plans, "heard")
		for house: String in sights:
			asked[house] = true
	else:
		for room: String in _changed_rooms():
			for house: String in TypedRead.arr(_beside, room):
				asked[house] = true
	_standing_plans = plans
	_standing_map = map_revision
	_standing_sight = sight_revision
	_standing_seen = seen.duplicate()
	if not whole and asked.is_empty():
		return
	var next: Dictionary[String, String] = {}
	if not whole:
		next = _standing.duplicate()
	var houses := TypedRead.dict(plans, "houses")
	for house: String in asked:
		var stands := HouseReach.stands(map, plans, house)
		for room: String in TypedRead.arr(houses, house):
			if stands:
				next[room] = house
			else:
				next.erase(room)
	_standing = next

func _changed_rooms() -> Array[String]:
	var rooms := rooms_changed_since(_standing_map)
	if sight_revision != _standing_sight:
		for room: String in _standing_seen:
			if not seen.has(room):
				rooms.append(room)
		for room: String in seen:
			if not _standing_seen.has(room):
				rooms.append(room)
	return rooms

func house_parted(map: MapCatalogue, rooms: Array) -> bool:
	if not enabled or map == null:
		return false
	for room: String in rooms:
		for pair: Array in WayRecords.sides_of(map, room):
			var row := TypedRead.dict(WayRecords.sides(map), str(pair[0]))
			var ends := TypedRead.dict(row, "faces").values()
			if ends.all(func(face: Dictionary) -> bool: return rooms.has(TypedRead.text(face, "room"))) and side_concealed(row):
				return true
	return false

func house_shut(map: MapCatalogue, rooms: Array, kept: Callable) -> bool:
	if not enabled or map == null:
		return false
	var outer := 0
	for room: String in rooms:
		for pair: Array in WayRecords.sides_of(map, room):
			var row := TypedRead.dict(WayRecords.sides(map), str(pair[0]))
			var faces := TypedRead.dict(row, "faces")
			var ends := faces.values()
			if not Grid.SIDES.has(TypedRead.text(TypedRead.dict(faces, str(pair[1])), "dir")) \
					or ends.all(func(face: Dictionary) -> bool: return rooms.has(TypedRead.text(face, "room"))) \
					or not ends.any(func(face: Dictionary) -> bool: return TypedRead.flag(face, "exit")):
				continue
			if kept.call(row, room) != true:
				return false
			outer += 1
	return outer > 0

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if not enabled:
		return false
	if map == null or not map.room_table.has(id):
		return true
	return KnownWays.secret_of(map, id, direction) and not secret_known(map, id, direction)

func way_buried(map: MapCatalogue, id: String, direction: String) -> bool:
	return way_unknown(map, id, direction) and not row_sighted(WayRecords.side_row(map, id, direction))

func vertical_way_hidden(map: MapCatalogue, id: String, direction: String) -> bool:
	if not way_unknown(map, id, direction):
		return false
	var owner: BakedEdges = BakedEdges.of(map)
	return owner == null or not owner.described(id, direction)

static func secret_either(map: MapCatalogue, id: String, side: int, beside: Array) -> bool:
	var direction := Grid.SIDES[side]
	var row := WayRecords.side_row(map, id, direction)
	if row.is_empty() and KnownWays.secret_of(map, id, direction):
		return true
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		if TypedRead.flag(face, "secret"):
			return true
	var back := Grid.SIDES[(side + 2) % 4]
	for other: String in beside:
		if KnownWays.secret_of(map, other, back):
			return true
	for other: String in map.room_table.leads(id, direction):
		if not beside.has(other) and KnownWays.secret_of(map, other, back):
			return true
	return false

func row_found(row: Dictionary) -> bool:
	var faces: Dictionary = TypedRead.dict(row, "faces")
	for f: String in faces:
		var face: Dictionary = TypedRead.dict_of(faces[f])
		if _found(str(face.get("room", "")), WayRecords.exit_of(face)):
			return true
	return false

func way_found(map: MapCatalogue, id: String, direction: String) -> bool:
	var row: Dictionary = WayRecords.side_row(map, id, direction)
	return _found(id, direction) if row.is_empty() else row_found(row)

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	return not enabled or (visited.has(from) and visited.has(to) and not way_unknown(map, from, direction))

func exits(map: MapCatalogue, id: String) -> Dictionary:
	if not enabled:
		return map.room_table.exits(id)
	_exits_lock.lock()
	var kept: Variant = _exits.get(id)
	_exits_lock.unlock()
	if kept != null:
		return kept
	var filtered: Dictionary = {}
	for direction: String in map.room_table.exits(id):
		if not way_unknown(map, id, direction):
			filtered[direction] = map.room_table.exit_of(id, direction)
	_exits_lock.lock()
	_exits[id] = filtered
	_exits_lock.unlock()
	return filtered

func known_outgoing(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.outgoing(id, direction)

func known_targets(map: MapCatalogue, id: String, direction: String) -> Array[String]:
	if way_unknown(map, id, direction):
		return []
	return map.room_table.leads(id, direction)

func look(map: MapCatalogue, body: String, fps: bool, open_door: Callable) -> bool:
	var next: Dictionary[String, bool] = {}
	if enabled and fps and visited.has(body):
		for side: int in range(4):
			var direction: String = Grid.SIDES[side]
			var at: String = body
			for depth: int in range(3):
				var entry: Dictionary = exits(map, at).get(direction, {})
				if entry.is_empty():
					break
				if "DOOR" in entry.get("flags", []) and not TypedRead.flag_of(open_door.call(at, direction)):
					break
				var targets: Array[String] = map.room_table.leads(at, direction)
				if targets.size() != 1:
					break
				var target: String = targets[0]
				if not RectIndex.adjacent(map.layout, at, target, side) or map.layout.frame_of(at) != map.layout.frame_of(target):
					break
				if not visited.has(target):
					next[target] = true
				at = target
	if next == seen:
		return false
	if enabled:
		changing.emit()
	seen = next
	sight_revision += 1
	return true

func way_in_known(map: MapCatalogue, space: StringName) -> bool:
	var front: Dictionary = map.layout.front_way(space)
	var from: String = str(front.get("room", ""))
	if from.is_empty() or not map.room_table.has(from):
		return TypedRead.arr(map.layout.space(space), "members").any(func(id: String) -> bool: return visited.has(id))
	if not visited.has(from) and not HouseReach.place_seen(map, space):
		return false
	var direction: String = str(front["dir"])
	var outdoors: bool = BakedRooms.sky(map, from) == BakedRooms.OPEN
	var word: String = BakedEdges.unfound_word(map, from, direction)
	if outdoors and (word in [BakedEdges.UNFOUND_OPEN, BakedEdges.UNFOUND_CLOSED] or _described_openly(map, from, direction)):
		return true
	if SpaceRead.house_model(map.layout, space) and (outdoors and word != BakedEdges.UNFOUND_UNNAMED or not way_unknown(map, from, direction)):
		return true
	if direction.is_empty():
		return false
	var to: String = str(front["to"])
	if to in map.room_table.leads(from, direction):
		return not way_unknown(map, from, direction)
	return visited.has(to)

static func _described_openly(map: MapCatalogue, from: String, direction: String) -> bool:
	var owner: BakedEdges = BakedEdges.of(map)
	if owner == null or not owner.described(from, direction):
		return false
	for face: Dictionary in TypedRead.dict(WayRecords.side_row(map, from, direction), "faces").values():
		if TypedRead.text(face, "room") == from:
			return not face_conceals(face)
	return false

func space_drawn(map: MapCatalogue, space: StringName) -> bool:
	return not enabled or way_in_known(map, space)

func space_streamed(map: MapCatalogue, space: StringName) -> bool:
	if space_drawn(map, space):
		return true
	var record: Dictionary = map.layout.space(space)
	if str(record.get("display", "")) != "miniature" or not SpaceSchema.front_stair(record).is_empty():
		return false
	var members := TypedRead.arr(record, "members")
	for id: String in members:
		if drawn(id):
			return true
	var standing := houses_standing(map)
	return not standing.is_empty() and members.any(func(id: String) -> bool: return standing.has(id))

func building_drawn(map: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	if not enabled:
		return true
	var layout: MapLayout = map.layout
	if layout.covered(frame, cell):
		for space: StringName in MapLayout.spaces_over(layout, frame, cell):
			if space_drawn(map, space):
				return true
	if SpaceRead.holes(layout, frame).has(cell):
		return hole_drawn(map, frame, cell)
	return false

func hole_drawn(map: MapCatalogue, frame: StringName, cell: Vector3i) -> bool:
	if not enabled:
		return true
	var layout: MapLayout = map.layout
	var flanks: int = 0
	for side: int in range(4):
		var beyond: Vector3i = cell + Grid.OFFSETS[side]
		var claimed: Variant = SpaceRead.footprints(layout, frame).get(beyond)
		if claimed != null and space_drawn(map, StringName(str(claimed))):
			flanks += 1
			continue
		for room: String in layout.rooms_at(frame, beyond):
			if drawn(room):
				flanks += 1
				break
	return flanks >= 2

static func fingerprint(catalogue: MapCatalogue, id: String) -> String:
	if not catalogue.room_table.has(id):
		return ""
	var told: String = catalogue.told_fingerprint(id)
	return told if not told.is_empty() else catalogue.room_fingerprint(id)
