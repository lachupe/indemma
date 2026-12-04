class_name EdgeTable
extends RefCounted
## The baked edge table (borders design §1 and §7, slice P1.1): every side of every room as one EdgeWay with its `kind`, made
## once by EdgeWays in the bake (bake/steps/bake_edges.gd) and written to data/world/edges.json.gz; the client's EdgeWays reads it
## (EdgeWays.use_baked()). Also the rule checker both the bake and the tests run (T10), and the report of closed sides that read
## open (T0 as a report only).
##
## The file: {"schema", "rooms", "counts" (edges by kind), "edges": [EdgeWay.to_dict() without `evidence`], "doors":
## {"room:direction": door} for every face EdgeWays.door() answers, "unplaced": the exits with no side (unplaced(), FIX.833)}.

const SCHEMA: int = 1

## The table of `owner`'s layout: every side once (EdgeWays.sides()), and the door of every face.
static func build(owner: EdgeWays, catalogue: MapCatalogue) -> Dictionary:
	var edges: Array = []
	var counts: Dictionary = {}
	for edge: EdgeWay in owner.sides():
		edges.append(record_of(owner, edge))
		counts[edge.kind] = int(counts.get(edge.kind, 0)) + 1
	var doors: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
	for id: Variant in ids:
		for direction: String in FACE_DIRS:
			var door: Dictionary = door_of(owner, str(id), direction)
			if not door.is_empty():
				doors["%s:%s" % [id, direction]] = door
	return {"schema": SCHEMA, "rooms": catalogue.rooms.size(), "counts": counts, "edges": edges, "doors": doors,
		"unplaced": unplaced(catalogue)}

## FIX.833: the exits of the map with no side to stand on (MMapper's `unknown` direction, any direction outside SIDE_DIRS and VERTICAL):
## listed, never drawn, one {"room", "dir", "to": [the rooms of the map it leads to]} each, sorted by room and direction. The table's
## `unplaced` (`counts` stays the tally of the edges by kind) and a line of the bake's report.
static func unplaced(catalogue: MapCatalogue) -> Array:
	var out: Array = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
	for id: Variant in ids:
		var exits: Dictionary = catalogue.exits_of(str(id))
		var dirs: Array = exits.keys()
		dirs.sort()
		for direction: Variant in dirs:
			if str(direction) in EdgeWays.SIDE_DIRS or str(direction) in EdgeWays.VERTICAL:
				continue
			var entry: Dictionary = exits[direction]
			if not MapPresentation.visible_exit(entry):
				continue
			var to: Array = []
			for target: Variant in entry.get("outgoing", []):
				to.append(str(target))
			out.append({"room": str(id), "dir": str(direction), "to": to})
	return out

## The patch for a hand door edit (FEAT.207 step 3, tools/door_rebake.sh): the doors and edge records of the faces that touch `rooms`,
## made by the same owner code as build() -- no second rule. `base` is the stamp of the kept edges.json.gz it is laid over (base_of()).
## {"schema", "base", "rooms", "faces" (every face the patch speaks for, sorted: a face of it with no door in "doors" has none),
## "doors": {face: door}, "edges": {edge key: record as build() writes it}}.
static func patch(owner: EdgeWays, catalogue: MapCatalogue, rooms: Array, base: String) -> Dictionary:
	var faces: Dictionary = touched_faces(owner, catalogue, rooms)
	var doors: Dictionary = {}
	var edges: Dictionary = {}
	for face: Variant in faces:
		var parts: PackedStringArray = str(face).rsplit(":", true, 1)
		var door: Dictionary = door_of(owner, parts[0], parts[1])
		if not door.is_empty():
			doors[face] = door
	for edge: EdgeWay in owner.sides():
		if faces.has(edge.a + ":" + edge.dir_a) or (not edge.b.is_empty() and faces.has(edge.b + ":" + edge.dir_b)):
			edges[edge.key] = record_of(owner, edge)
	var known: Array = []
	for id: Variant in rooms:
		if catalogue.rooms.has(str(id)):
			known.append(str(id))
	var sorted_faces: Array = faces.keys()
	sorted_faces.sort()
	return {"schema": SCHEMA, "base": base, "rooms": known, "faces": sorted_faces, "doors": doors, "edges": edges}

## An edge as the file holds it (compact()) with the bake's looks (FEAT.217): the edge's own (EdgeWays.lay_looks(): arch, home, the
## portal's DoorLook.PORTAL_KEYS) and, on a side's door, the look of the face the door is read from (its `face`, look_of_face()), so the
## side bake (bake/side_compose.py) and the census read the door's look off the edge.
static func record_of(owner: EdgeWays, edge: EdgeWay) -> Dictionary:
	owner.lay_looks(edge)
	var kept: Dictionary = compact(edge.to_dict())
	if not edge.door.is_empty() and edge.passage != "vertical":
		var room: String = edge.a if str(edge.door.get("face", "a")) == "a" else edge.b
		var door: Dictionary = edge.door.duplicate()
		door.merge(owner.look_of_face(room, edge.dir_a if room == edge.a else edge.dir_b), true)
		kept["door"] = door
		course(owner, kept, str(door.get("leaf", "")))
	return kept

## A place drawn as a gate only by the field gate it is entered through is no gate model (FIX.569; the user, 2026-11-20, at Birch Gate
## 10332: "not as city triumph arc. This place is some village"): the portal's piece, and each space's own across the edge (`by_space`),
## becomes DoorLook.PIECE_COURSE where DoorLook.course_gate() says so, with both looks laid; `kept` changed in place.
static func course(owner: EdgeWays, kept: Dictionary, leaf: String) -> void:
	var portal: Variant = kept.get("portal")
	if not portal is Dictionary or (portal as Dictionary).is_empty():
		return
	var layout: MapLayout = owner.catalogue_of().layout if owner.catalogue_of() != null else null
	var kind_of: Callable = func(space: String) -> String: return str(layout.space(StringName(space)).get("kind", "")) if layout != null else ""
	var main: Dictionary = portal
	if DoorLook.course_gate(main, kind_of.call(str(main.get("space", ""))), leaf):
		main["piece"] = DoorLook.PIECE_COURSE
	var by_space: Variant = main.get("by_space")
	if by_space is Dictionary:
		for space: String in (by_space as Dictionary).keys():
			var own: Dictionary = (by_space as Dictionary)[space]
			if DoorLook.course_gate(main.merged(own, true), kind_of.call(space), leaf):
				own["piece"] = DoorLook.PIECE_COURSE

## The faces a door is written for: the four sides and the ways up and down (FEAT.217: a way's lid has its look too).
const FACE_DIRS: Array[String] = ["west", "north", "east", "south", "up", "down"]

## The door of room `id`'s face `direction` as the file holds it: the edge's door (EdgeWays.door(); a way up or down, its edge's door with
## its lid, EdgeWays._vertical()) with this face's baked look laid over it (DoorLook, EdgeWays.look_of_face(), FEAT.217: leaf, material,
## growth, log, faces, walled, cover, found_leaf, found_material, secret, hidden, named, by), {} for none.
static func door_of(owner: EdgeWays, id: String, direction: String) -> Dictionary:
	if not direction in EdgeWays.SIDE_DIRS:
		var edge: EdgeWay = owner.record(id, direction)
		return edge.door if edge != null else {}
	var held: Dictionary = owner.door(id, direction)
	if held.is_empty():
		return {}
	var door: Dictionary = held.duplicate()
	door.merge(owner.look_of_face(id, direction), true)
	return door

## The faces a door edit of `rooms` can change: each room's four sides, the far face of the edge on each (the room across), and the
## face of a room beside on a wide side. {face: true}.
static func touched_faces(owner: EdgeWays, catalogue: MapCatalogue, rooms: Array) -> Dictionary:
	var faces: Dictionary = {}
	for id: Variant in rooms:
		var room: String = str(id)
		if not catalogue.rooms.has(room):
			continue
		for side: int in range(EdgeWays.SIDE_DIRS.size()):
			var direction: String = EdgeWays.SIDE_DIRS[side]
			faces["%s:%s" % [room, direction]] = true
			var edge: EdgeWay = owner.record(room, direction)
			if edge != null:
				faces[edge.a + ":" + edge.dir_a] = true
				if not edge.b.is_empty():
					faces[edge.b + ":" + edge.dir_b] = true
			for beside: Variant in catalogue.layout.beside(room, side):
				faces["%s:%s" % [beside, MapPresentation.opposite(direction)]] = true
	return faces

## {room: model path} of every room drawn as a building model (DoorLook.building_model()): the side bake lays no wall or course of its
## own on such a room (bake/side_small.py model_rooms(); the user, 2026-11-11: "Why are the huts always surrounded by walls?").
static func building_models(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var out: Dictionary = {}
	var layout: MapLayout = catalogue.layout
	for room: String in catalogue.rooms:
		# A room no lid stands over (MapBuildings.lidless(): a group's room drawn under a cell) has no house drawn over it either, so it
		# keeps its walls: the Dunlending storage hut squeezed to half a cell stood with neither (MAPEDIT.900, the user, 2026-11-16: "no
		# walls south, west, north and east").
		if layout != null and layout.group_of(room) != MapLayout.WORLD and layout.scale_of(room) < 1.0 - MapLayout.RECT_EPSILON:
			continue
		var path: String = DoorLook.building_model(catalogue, overlay, room)
		if not path.is_empty():
			out[room] = path
	return out

## The rooms of `models` (building_models()) whose model is their own interior (Settlements.house_inside(), ADR 0093: Durin's Tower 38004):
## every side of theirs is the model's, inside too, so the side bake lays no kit wall to be seen from inside (bake/side_small.py model_rooms()).
static func inside_models(catalogue: MapCatalogue, overlay: MapOverlay, models: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for room: Variant in models:
		if Settlements.house_inside(catalogue, overlay, [room]):
			out.append(str(room))
	return out

## The stamp of an edges file: the sha256 of its bytes, "" where there is none. A patch made over one file is laid over that file alone
## (a new release bake supersedes it).
static func base_of(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

## `data` without the fields EdgeWay.from_dict() fills by default (empty, false, "none") and the evidence: the file stays small.
static func compact(data: Dictionary) -> Dictionary:
	var kept: Dictionary = {}
	for field: String in data:
		var value: Variant = data[field]
		if field == "evidence" or (field == "passage" and value == "none"):
			continue
		if (value is String and (value as String).is_empty()) or (value is Dictionary and (value as Dictionary).is_empty()) \
				or (value is bool and not value):
			continue
		kept[field] = value
	return kept

## The table as a real gzip stream (FileAccess.open_compressed() writes Godot's own container, which Python and
## decompress_dynamic() cannot read); the bake step writes the bytes.
static func encode(table: Dictionary) -> PackedByteArray:
	return JSON.stringify(table, "", true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)

## T10, the rules any correct map satisfies. [] when all hold, else one line each:
##   - every edge has exactly one kind, of EdgeWay.KINDS, and one key; with `rooms` (the catalogue's ids), every side of every
##     room is a face of some edge (a face may border several: a wide room, a way down many rooms share);
##   - a through-way (R2) is never CLOSED, and an edge with a way across it is never CLOSED;
##   - a side with no way across it is CLOSED unless a hand layer switched its border off (then OPEN);
##   - a way up or down is VERTICAL (or VOID where it leads to no room); every way into a space (a Portal) is DRAWN;
##   - FIX.530 (decided by Fable, 2026-11-15): a side with no way out of a town's room under the sky is never left open by nobody: a
##     face closes it, or a face says why it is open (`open_by`: a waterfront, a bridge's deck, a hand's none, the sea, a bank, a ring);
##   - FIX.530: a level way with a doorway prop of its own (an archway, a portcullis) is never OPEN floor: it is an OPENING, with a wall.
static func problems(edges: Array[EdgeWay], rooms: Array = [], catalogue: MapCatalogue = null) -> PackedStringArray:
	var found := PackedStringArray()
	var keys: Dictionary = {}
	var faces: Dictionary = {}
	for edge: EdgeWay in edges:
		if not edge.kind in EdgeWay.KINDS:
			found.append("%s: kind \"%s\" is none of the kinds" % [edge.key, edge.kind])
		if keys.has(edge.key):
			found.append("%s: two edges with one key" % edge.key)
		keys[edge.key] = true
		for face: String in [edge.a + ":" + edge.dir_a, edge.b + ":" + edge.dir_b if not edge.b.is_empty() else ""]:
			if face.is_empty():
				continue
			faces[face] = edge.key
		var exit: bool = edge.exit_a or edge.exit_b
		if edge.through and edge.kind == EdgeWay.CLOSED:
			found.append("%s: a through-way is closed" % edge.key)
		if exit and edge.kind == EdgeWay.CLOSED:
			found.append("%s: a way crosses the side and it is closed" % edge.key)
		if not exit and edge.kind in [EdgeWay.OPENING, EdgeWay.DRAWN, EdgeWay.VERTICAL] and edge.portal.is_empty():
			found.append("%s: no way crosses the side and it is %s" % [edge.key, edge.kind])
		if not exit and edge.kind == EdgeWay.OPEN and not edge.kind_by.begins_with("hand"):
			found.append("%s: no way crosses the side and it is open with no hand layer" % edge.key)
		if edge.passage == "vertical" and not edge.kind in [EdgeWay.VERTICAL, EdgeWay.VOID]:
			found.append("%s: a way up or down is %s" % [edge.key, edge.kind])
		if (edge.passage == "into-space" or (not edge.portal.is_empty() and edge.passage != "vertical")) and edge.kind != EdgeWay.DRAWN \
				and not edge.kind_by.begins_with("hand") and not EdgeWays.unmodelled(edge):     # a way in whose model is off: the room's own (FIX.434)
			found.append("%s: a way into a space is %s, not drawn" % [edge.key, edge.kind])
		if edge.kind == EdgeWay.OPEN and not edge.doorway_prop.is_empty() and not bool(edge.doorway_prop.get("dropped", false)) \
				and edge.door.is_empty() and edge.passage == "level" and edge.portal.is_empty():
			found.append("%s: an archway stands on a way that is open floor: no wall for it (FIX.530)" % edge.key)
		if town_side_open(edge):
			found.append("%s: a town's side with no way out is closed by nothing and nothing says why (FIX.530)" % edge.key)
	for room: Variant in rooms:
		for direction: String in EdgeWays.SIDE_DIRS:
			if not faces.has("%s:%s" % [room, direction]):
				found.append("%s:%s: a side with no edge" % [room, direction])
	if catalogue != null:
		found.append_array(exit_problems(edges, catalogue))
	return found

## FIX.833 (Fable, 2026-12-03, fact `exit.record`): the exits of the map against the records, three rules any map satisfies:
##   (1) every exit of the catalogue with EXIT set and a room of the map to lead to is flagged on exactly one record that names that room;
##   (2) no record is CLOSED on a face that has a flagged exit in any record;
##   (3) a VOID record with an exit leads nowhere on the map (unmapped).
static func exit_problems(edges: Array[EdgeWay], catalogue: MapCatalogue) -> PackedStringArray:
	var found := PackedStringArray()
	var flagged: Dictionary = {}       # "room:dir" -> [record keys that flag it with its far room]
	var closed: Dictionary = {}        # "room:dir" -> the closed record's key
	for edge: EdgeWay in edges:
		for pair: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
			var id: String = str(pair[0])
			if id.is_empty():
				continue
			var face: String = id + ":" + str(pair[1])
			if edge.kind == EdgeWay.CLOSED:
				closed[face] = edge.key
			var far: String = edge.far_of(id)
			if not far.is_empty():
				var named: Array = flagged.get(face, [])
				named.append([edge.key, far])
				flagged[face] = named
		if edge.kind == EdgeWay.VOID and (edge.exit_a or edge.exit_b) and not edge.unmapped:
			found.append("%s: a void with an exit that leads to a room of the map (FIX.833)" % edge.key)
	for room: Variant in catalogue.rooms.keys():
		var id: String = str(room)
		var exits: Dictionary = catalogue.exits_of(id)
		for direction: String in EdgeWays.SIDE_DIRS + EdgeWays.VERTICAL:
			var entry: Dictionary = exits.get(direction, {})
			if not MapPresentation.visible_exit(entry):
				continue
			var leads: Array = []        # the rooms of the map it leads to (an exit with several: any one of them, the rest the record's `also`)
			for target: Variant in entry.get("outgoing", []):
				if catalogue.rooms.has(str(target)):
					leads.append(str(target))
			var face: String = id + ":" + direction
			if leads.is_empty():
				continue
			var far: String = leads[0]
			var named: Array = flagged.get(face, [])
			var right: Array = named.filter(func(n: Array) -> bool: return str(n[1]) in leads)
			if right.size() != 1:
				found.append("%s: an exit to %s is flagged on %d records naming it (%s) (FIX.833)" % [face, far, right.size(),
					", ".join(named.map(func(n: Array) -> String: return "%s -> %s" % [n[0], n[1]]))])
			if closed.has(face):
				found.append("%s: an exit to %s sits on the closed record %s (FIX.833)" % [face, far, closed[face]])
	return found

## FIX.530: whether closed edge `edge` is a town's side under the sky (a face of the class "city" whose closure is the bands' or the
## land's, not a roofed room's kit) that no face closes and no face states open (`open_by`). problems() holds the count at 0.
static func town_side_open(edge: EdgeWay) -> bool:
	if edge.kind != EdgeWay.CLOSED or not (edge.class_pair.begins_with("city>") or edge.class_pair.contains(">city/")):
		return false
	for closure: Dictionary in [edge.closure_a, edge.closure_b] if not edge.b.is_empty() else [edge.closure_a]:
		if str(closure.get("kind", "none")) != "none" or not str(closure.get("open_by", "")).is_empty():
			return false
	return true

## T0 as a report: the closed edges that read open today -- every face's boundary says "none" (nothing stands on the line).
## Returns {"closed", "open_looking", "by_pair": {class_pair: n}, "samples": [keys]}.
static func closed_looks_open(edges: Array[EdgeWay], samples: int = 12) -> Dictionary:
	var closed: int = 0
	var looking: int = 0
	var by_pair: Dictionary = {}
	var shown: Array = []
	for edge: EdgeWay in edges:
		if edge.kind != EdgeWay.CLOSED:
			continue
		closed += 1
		var bare: bool = str(edge.closure_a.get("kind", "none")) == "none" \
			and (edge.b.is_empty() or str(edge.closure_b.get("kind", "none")) == "none")
		if bare:
			looking += 1
			by_pair[edge.class_pair] = int(by_pair.get(edge.class_pair, 0)) + 1
			if shown.size() < samples:
				shown.append(edge.key)
	return {"closed": closed, "open_looking": looking, "by_pair": by_pair, "samples": shown}

## The report's text: edges by kind, by_how, through-ways, closed sides that read open.
static func report(edges: Array[EdgeWay], unplaced_exits: Array = []) -> String:
	var by_kind: Dictionary = {}
	var by_how: Dictionary = {}
	var through: int = 0
	var through_door: int = 0
	for edge: EdgeWay in edges:
		by_kind[edge.kind] = int(by_kind.get(edge.kind, 0)) + 1
		var how: String = "%s / %s" % [edge.kind, edge.kind_by]
		by_how[how] = int(by_how.get(how, 0)) + 1
		if edge.through:
			through += 1
			if not edge.door.is_empty():
				through_door += 1
	var lines := PackedStringArray(["edges: %d" % edges.size(), "by kind: %s" % JSON.stringify(by_kind, "", true),
		"by rule: %s" % JSON.stringify(by_how, "", true), "through-ways: %d (with a door: %d, kept as openings)" % [through, through_door]])
	var looks: Dictionary = closed_looks_open(edges)
	lines.append("T0 (report only): %d closed edges, %d read open today (no boundary on either face)" % [looks["closed"], looks["open_looking"]])
	lines.append("  by class pair: %s" % JSON.stringify(looks["by_pair"], "", true))
	lines.append("  samples: %s" % ", ".join(PackedStringArray(looks["samples"])))
	var listed := PackedStringArray()
	for row: Dictionary in unplaced_exits:
		listed.append("%s %s -> %s" % [row["room"], row["dir"], ",".join(PackedStringArray(row["to"]))])
	lines.append("counts.unplaced: %d exits with no side (direction unknown), listed, not drawn: %s" % [unplaced_exits.size(), "; ".join(listed)])
	return "\n".join(lines)
