class_name EdgeWays
extends RefCounted
## The owner of the edges' records (EdgeWay, FEAT.142 packages 1 and 2): one record per undirected edge of a layout,
## computed once, the first time either room asks, and the same object handed to both rooms. A new layout (a load, a
## relayout) is a new owner (MapLayout.edge_ways).
##
## It asks today's deciders (MapPresentation.boundary(), door_look(), EdgeRules.door_called(), EdgeRules.kind_of() and
## portal_way(), EdgeRules.accent_at(), the words' doorways, MapLayout.portals_from(), RoomWays.way_of()) and keeps their
## answers with where each came from.
##
## The door (package 2, FEAT.141 "door look once", FEAT.114, FEAT.144 T1): the one part the builders read. door() hands
## out an edge's door alone, without the rest of the record (no boundary() of either face), so the side builders
## (RoomSides, RoomDoors.build_doorway(), made_of(), EdgeRules.hidden_cover(), GrowthDoorway, MapPresentation's
## local_boundary()) and the room dossier all read one answer: MapPresentation.door_look() asked once per edge (T5),
## never per face. Which name the look is read from where the faces name the door differently: DoorLook.door_named().
##
## When: lazily, the first time either room asks, on the thread that asks. The rooms are built on the main thread
## (MapWindow.make_room(), before RoomPlans hands a plan to a worker), so that is where the doors are made in play;
## a relayout's thread asks for its own new layout's (of()'s `on_layout`). Not a LayoutPipeline stage: every edge of
## the map up front would cost the load about half a minute (the census's 42,922 records), the rooms' doors a window
## at a time a few door looks each.
##
## Any thread: the records and the doors are kept behind one lock; a door is made under it (exactly once per edge, T5),
## a record outside it and the first kept wins. Both are dropped when what they were made under moves
## (RoomDataCache.stamp_of(): the layout's counts of changes, the overlay or its forget count, Discovery's mode and
## revision, since a secret not found is not in exits_of()).

## The baked table (bake/steps/bake_edges.gd).
const PATH: String = "res://data/world/edges.json.gz"
## A map of fewer rooms is a made-up one (a test's): the file is not read for it.
const BAKED_MIN_ROOMS: int = 1000
const SIDE_DIRS: Array[String] = ["west", "north", "east", "south"]
## The marks bake/gem_fronts.py lays on the portal of a way into a gem-fronted space (GemStand.way_piece()), carried like its looks.
const GEM_MARKS: Array[String] = ["gem", "gem_old_piece"]
const VERTICAL: Array[String] = ["up", "down"]
const BENT: String = "bent"         # _faces(): an exit whose far room's face across is not its own (FIX.833)
const LOOP: String = "loop"         # _faces(): an exit back into its own room (FIX.833)

## The catalogue, the layout and the overlay, held weakly: the layout holds this owner (MapLayout.edge_ways), and the
## overlay its catalogue.
var _catalogue: WeakRef = null
var _overlay: WeakRef = null
var _layout: WeakRef = null
## How many times this owner asked MapPresentation.door_look(): once per edge with a door (T5).
var door_looks: int = 0
var _records: Dictionary[String, EdgeWay] = {}
## The doors by edge key (door()), {} for an edge with none; and by face ("id:direction") the look of a door no edge
## holds (look_on()'s fallback: a way to a room off the map, a legend home's way with no DOOR, a seen gate).
var _doors: Dictionary[String, Dictionary] = {}
var _loose_looks: Dictionary[String, String] = {}
## FIX.833 (Fable's review, hole 1): "far:face" -> the rooms whose exit leads into room far through that face, sorted (_leaders()); built once
## a stamp, so _pairs() decides who holds a face from the map alone, never from the order the faces are asked in.
var _into: Dictionary = {}
## FIX.833: a face record() found held by another exit's record although _pairs() gave it to this exit: a problem line (the edge bake's
## T10, bake_edges.gd), never a silent second path.
var clashes: PackedStringArray = []
## The in-process look table of a map with no baked file (looked(), FEAT.217): EdgeTable.door_of() of each face, made once.
var _looks: Dictionary[String, Dictionary] = {}
var _stamp: PackedInt64Array = []
var _lock := Mutex.new()
## The sides with no way across them (sides()), kept once; the baked table (use_baked()) and the stamp it was taken under.
var _closed: Array[EdgeWay] = []
var _closed_made: bool = false
## The face each closed record was made from (_make_closed(): "room:direction"), for rank_of().
var _made_from: Dictionary[String, String] = {}
## sides_of() made the closed records of some faces only: sides() would miss the rest (it refuses).
var _closed_part: bool = false
## {room: the rooms whose ways lead into it} (_sources_of(), for rank_of()).
var _sources: Dictionary = {}
## {face: the key of the way's record record() first gave it}: what all() reads, kept when _make_closed() later lays a closed record on
## the face (rank_of()).
var _way_keys: Dictionary[String, String] = {}
## {record key: the land's questions (LandAsk) asked while the record was made}: the edge step's producer asks with no land, so these are
## what the record would read of a land (bake/steps/bake_edges.gd land_if()). Filled only while LandAsk.is_asking().
var land_questions: Dictionary = {}
## The rooms sides_of() decided every face of (its `ids` and the rooms their closed pairing reaches).
var sides_rooms: Array[String] = []
var _baked: Dictionary[String, EdgeWay] = {}
var _baked_stamp: PackedInt64Array = []
var _baked_doors: Dictionary = {}
## Every face the client has hung, by the leaf it hung as (WayLid.counts()), with "unbaked" for each plain placeholder.
var hung: Dictionary = {}
## The door models' table (look_facts(), FEAT.217), read on the first ask.
const DOOR_MODELS: String = "res://data/door_models.json"
var _door_models: Dictionary = {}
## The room readings' door-like exit rows (DoorReads.load_table()), read once.
var _door_reads: Dictionary = {}
var _door_reads_loaded: bool = false
## The bake's side pieces (the runtime's SidePieces.of() reads and keeps them here); null before.
var bake_pieces: Object = null
## The lids the run time stands (house_stands()), made on the first ask.
var _buildings: MapBuildings = null

## The owner of `on_layout` (the catalogue's own when null), made on the first ask. The overlay is the one the records
## are read through.
static func of(on_catalogue: MapCatalogue, on_overlay: MapOverlay, on_layout: MapLayout = null) -> EdgeWays:
	var laid: MapLayout = on_layout if on_layout != null else (on_catalogue.layout if on_catalogue != null else null)
	if laid == null or on_overlay == null:
		return null
	var held: EdgeWays = laid.edge_ways as EdgeWays
	if held != null and held.reads(on_overlay, on_catalogue):
		return held
	var made := EdgeWays.new(on_catalogue, on_overlay, laid)
	laid.edge_ways = made
	if on_catalogue != null and on_catalogue.rooms.size() >= BAKED_MIN_ROOMS:
		made.use_baked()
	return made

## The door of the edge room `id` leaves by side `side` (EdgeWay.door), {} where none: what every builder of either face
## reads (package 2). `layout` is the one the room is laid out on, the catalogue's when null.
static func door_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> Dictionary:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	return owner.looked(id, SIDE_DIRS[side]) if owner != null and side >= 0 and side < 4 else {}

## Whether the secret door on room `id`'s side `side` is described openly (the edge record's `described`, DoorLook.described_openly(), ADR 0145):
## drawn as found before it is found, its way still closed (DiscoveryPolicy decides that alone). The client's one reader of the rule.
## Read from the baked table only (never worked out here: MapPresentation.local_boundary() asks it while an edge is being made; the bake
## itself runs with Discovery off, where every way is found).
static func described_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	return owner != null and side >= 0 and side < 4 and owner.baked_described(id, SIDE_DIRS[side])

## Whether the way out of room `id` by `direction` is a gate of the land's course (the portal's piece DoorLook.PIECE_COURSE, FIX.569): the
## side is the room's own hedge or fence with the gate in it, the place's hut standing behind it, never a model holding the side's door.
## Read from the baked table only, as described_on() (the piece is laid once both looks are, EdgeTable.course()).
static func in_course(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null) -> bool:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	return owner != null and owner.baked_course(id, direction)

## The baked table's `described` of the door on room `id`'s face `direction` (described_on()); false with no table.
func baked_described(id: String, direction: String) -> bool:
	return bool(_baked_door(id, direction).get("described", false))

## Whether the baked table's edge of room `id`'s face `direction` has the course piece (in_course()); false with no table.
func baked_course(id: String, direction: String) -> bool:
	var edge: EdgeWay = _baked.get(id + ":" + direction, null)
	return edge != null and str(edge.portal.get("piece", "")) == DoorLook.PIECE_COURSE

## The lid of the way up or down of room `id` (the edge's door with its baked lid leaf: hatch, trapdoor, carpet, growth, boulder, coffin,
## altar), {} where none (FEAT.217).
static func lid_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null) -> Dictionary:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	return owner.looked(id, direction) if owner != null and direction in VERTICAL else {}

## The bake's look of the way into a place that room `id` leaves by `direction` (the edge's `portal`; for `space` its by_space look), {} for none (FEAT.217).
static func portal_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null, space: String = "") -> Dictionary:
	var owner: EdgeWays = of(catalogue, overlay, layout)
	var edge: EdgeWay = owner.record(id, direction) if owner != null else null
	return edge.portal.merged((edge.portal.get("by_space", {}) as Dictionary).get(space, {}), true) if edge != null else {}  # `space`: its own look where two share the edge

## The family (MapPresentation.door_family()) of the door room `id` leaves by `direction` (a side or up/down), as its edge holds
## it: the one answer for the builders that hang a leaf by what the door is made of (a way's doorway, a way's lid, a cave
## mouth's shut leaf). Where no edge holds the door (a way to a room off the map), the family of the face's own name.
static func family_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, layout: MapLayout = null) -> String:
	if catalogue == null or not catalogue.rooms.has(id):
		return ""
	var owner: EdgeWays = of(catalogue, overlay, layout)
	if owner != null:
		var held: Dictionary = owner.door(id, direction) if direction in SIDE_DIRS else {}
		if held.is_empty() and not direction in SIDE_DIRS:
			var edge: EdgeWay = owner.record(id, direction)
			held = edge.door if edge != null else {}
		if not held.is_empty():
			return str(held.get("family", ""))
	return MapPresentation.door_family(MapPresentation.door_name(catalogue, id, direction))

## family_on() of the way between rooms `from` and `to`, whichever of them holds a door on it: the first family either face gives.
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

## The look of the door on room `id`'s side `side` (MapPresentation.door_look(), as the edge's door holds it): for
## MapPresentation.local_boundary(), which closes a side with a door by what its door is made of. Where no edge holds
## the door (a way to a room off the map, a legend home's way with no DOOR, a seen gate Discovery hides), the face's
## own look, asked once a face.
static func look_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> String:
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

## The map and the overlay the records are read through (null once freed).
func catalogue_of() -> MapCatalogue:
	return _catalogue.get_ref() as MapCatalogue

func overlay_of() -> MapOverlay:
	return _overlay.get_ref() as MapOverlay

## The layout the records are laid on (null once freed): on the loader's thread not yet the catalogue's (PERF.54).
func layout_of() -> MapLayout:
	return _layout.get_ref() as MapLayout

## Whether the records are read through `on_overlay` (and are `on_catalogue`'s, where given).
func reads(on_overlay: MapOverlay, on_catalogue: MapCatalogue = null) -> bool:
	return _overlay.get_ref() == on_overlay and (on_catalogue == null or _catalogue.get_ref() == on_catalogue)

## The record of the edge room `id` leaves by `direction` (a compass side or up/down), or null where no way leads to a
## room of the map. Both rooms of an edge get the same object.
func record(id: String, direction: String) -> EdgeWay:
	_check_stamp()
	var face: String = id + ":" + direction
	_lock.lock()
	var kept: EdgeWay = _records.get(face, null)
	_lock.unlock()
	if kept != null:
		return kept
	if not _baked.is_empty() and _baked_stamp == _stamp and _baked.has(face):
		return _baked[face]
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
		# FIX.833: _pairs() decides who holds a face from the map; a face held by another exit's record here means it decided twice.
		_lock.lock()
		clashes.append("%s: record() found its face across held by %s, which _pairs() gave to this exit (FIX.833)" % [face, held.key])
		_lock.unlock()
	_carry_looks(made)
	_lock.lock()
	# Another thread may have made it meanwhile: the first kept wins, so both rooms share one.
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

## The looks of a record made live (FEAT.217): those the baked table holds for the edge, kept across a stamp change (a find or an edit moves
## the stamp, never what the bake decided); on a map with no baked table (a made-up one, a test) the bake's own code lays them once.
func _carry_looks(made: EdgeWay) -> void:
	var old: EdgeWay = made.baked_in(_baked) if not _baked.is_empty() else null
	if old == null:
		if _baked.is_empty():
			lay_looks(made)
		return
	if made.arch.is_empty():
		made.arch = old.arch
	if made.home.is_empty():
		made.home = old.home
	if not made.portal.is_empty():
		var portal: Dictionary = made.portal.duplicate()
		for field: String in DoorLook.PORTAL_KEYS + ["by_space", "in_piece"] + GEM_MARKS as Array[String]:
			if old.portal.has(field):
				portal[field] = old.portal[field]
		made.portal = portal

## The records of room `id`'s ways out, by direction.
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

## Every edge of the map, once each (the census).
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

func _check_stamp() -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if catalogue == null or layout == null:
		return
	var stamp: PackedInt64Array = RoomDataCache.stamp_of(layout, catalogue, _overlay.get_ref() as MapOverlay)
	if stamp == _stamp:
		return
	_lock.lock()
	if stamp != _stamp:
		_records.clear()
		_into.clear()
		_doors.clear()
		_loose_looks.clear()
		_looks.clear()
		_closed.clear()
		_closed_made = false
		_made_from.clear()
		_closed_part = false
		_sources.clear()
		_way_keys.clear()
		_stamp = stamp
	_lock.unlock()

## The edge's door, made once (T5) and the same dictionary for both faces: {} where the edge has none or no room is
## across. Its fields: flags (the face's MapPresentation.door_entry() flags_both), names [a's, b's] (door_name()),
## called (EdgeRules.door_called(): the leaf's name both rooms hang), named (the name the look is read from,
## DoorLook.door_named()), family (door_family() of it), look (MapPresentation.door_look() of it, once), secret
## (MapPresentation.secret_door() of the entry it was read from; each face's own is own_door()'s, FIX.434), cover (EdgeRules.cover_of() of the look and the name, where
## either face's door is hidden), growth (MapPresentation.growth_look(), for a door of growth), face (the room whose entry it was read
## from: a, or b where a has no door of its own there), size (MapPresentation.stated_side() of `door_sizes`: a hand's scale of the door's face, 1 unsaid), leaf_said (a hand's
## stated leaf word, `door_leaves`: plank, boulder, irongate ...). The baked look (DoorLook: leaf, material ...) is laid over it per face by
## look_of_face() in the edge bake (EdgeTable.build()).
func door(id: String, direction: String) -> Dictionary:
	if not direction in SIDE_DIRS:
		return {}
	_check_stamp()
	# The baked record is read whatever the stamp: a find, an overlay reload or a relayout shows or hides a door, never changes its look.
	if not _baked.is_empty() and (_baked_stamp == _stamp or _baked_doors.has(id + ":" + direction)):
		return _baked_door(id, direction)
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
		return _door_unmapped(id, direction)      # the far face of a one-way edge whose own exit is a DOOR to no room (17342 south)
	return kept

## The door of the face with its look (FEAT.217; the bake decides the look, the game only its state): the baked record where the baked
## table is read (kept across stamp changes; a face the table lacks gives its door as it is, with no `leaf`, which the client hangs as the
## "unbaked" plank), and on a map with no baked file the in-process table, EdgeTable.door_of() of the face, made once (the bake's own code
## path: allowed for small maps and tests, no word guess of the runtime's own). A way up or down: its lid (`leaf` hatch ... altar).
func looked(id: String, direction: String) -> Dictionary:
	var face: String = id + ":" + direction
	if not direction in SIDE_DIRS:
		if _baked_doors.has(face):
			return _baked_doors[face]
		var edge: EdgeWay = record(id, direction)
		return edge.door if edge != null else {}
	var held: Dictionary = door(id, direction)
	if held.is_empty() or held.has("leaf") or not _baked.is_empty():
		return held
	_check_stamp()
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

## How many doors this owner holds, and how many faces' looks no edge holds (look_on()): with door_looks, T5 says each was
## asked once (door_looks == x + y).
func door_counts() -> Vector2i:
	_lock.lock()
	var held: int = 0
	for made: Dictionary in _doors.values():
		held += 0 if made.is_empty() else 1
	var loose: int = _loose_looks.size()
	_lock.unlock()
	return Vector2i(held, loose)

## The door of a room across side `direction` of room `id` whose way back leads here, where the edge `key` of `id`'s own way
## holds none: this room's way by the side leads elsewhere, or is no door, and the side builds that room's door all the
## same (MapPresentation.door_entry(), boundary()), so it is that edge's door. {} where there is none.
## FIX.512 (the user's log on 64fe0cedb: "DoorLeafDispatch: the door on side 3 has no baked leaf"): the door of a face whose own exit is a
## DOOR leading to no room of the map (MUME's UNMAPPED: 17342 south "river", 20712 east "crevice", 112397 north "shrubbery"), or back into
## its own room (113327 north), read from that
## face alone. The room builds its doorway like any door's, so the bake gives it a record and a leaf; {} where the exit is no such door.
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

## The faces of the edge room `id` leaves by `direction`: [a, dir_a, b, dir_b], a the room that sorts first; for the far
## face of a one-way edge, the edge of the room across whose way leads here. Empty where no way leads to a room.
func _faces(id: String, direction: String) -> PackedStringArray:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if catalogue == null or not catalogue.rooms.has(id):
		return []
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty():
		# The far face of a one-way edge: the room whose way leads in through this face and holds it (_claimer(), the map's choice).
		var back_to: String = MapPresentation.opposite(direction)
		var claimer: String = _claimer(id, direction, back_to)
		if not claimer.is_empty() and _pairs(claimer, back_to, id):
			return _faces(claimer, back_to)
		return []
	var back: String = MapPresentation.opposite(direction)
	if far == id:
		return PackedStringArray([id, direction, id, back, LOOP])      # FIX.833: a way back into its own room (a maze): its own record
	if not _pairs(id, direction, far):
		return PackedStringArray([id, direction, far, back, BENT])     # FIX.833: the far room's face is not this exit's: its own record
	# Face a sorts first, so whichever room asks first the edge is the same (T2).
	if far.naturalnocasecmp_to(id) < 0:
		return PackedStringArray([far, back, id, direction])
	return PackedStringArray([id, direction, far, back])

## FIX.833 (fact `exit.record`): whether room `id`'s exit by `direction` to `far` is one edge with far's face across (its opposite face):
## that face leads back here (the exits mirror each other), or has no exit of its own (or one to no room of the map, unmapped) and no other
## room's way holds it (the first room drawn beside it whose way leads in is `id`, or none is drawn there: a way up or down, a long way). Otherwise the exit is its own one-face
## record: the face across leads elsewhere (a maze's bent way, 603 S -> 602 whose N leads to 605) or another room's way holds it.
func _pairs(id: String, direction: String, far: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var back: String = MapPresentation.opposite(direction)
	var entry: Dictionary = catalogue.exits_of(far).get(back, {})
	if MapPresentation.visible_exit(entry) and not RoomWays.far_end(catalogue, far, back).is_empty():
		return RoomWays.far_end(catalogue, far, back) == id      # its mirror: the face across leads back here first (an exit to two rooms pairs with its first)
	return _claimer(far, back, direction) in ["", id]

## FIX.833 (Fable's review, hole 1): the room whose exit `direction` holds room `far`'s face `back` when far has no way back through it,
## chosen from the map alone: a room drawn beside far on that side whose way leads in, first; else the lowest id of the rooms whose way
## leads in through it (several rooms' ways up into one room, a way into a free face from afar); "" for none. _pairs() and _faces() ask
## it alike, so the face's record is the same whichever face is asked first.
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

## The rooms whose exit `direction` leads into room `far` (through its face `back`), sorted: the face's claimers (_pairs()). The index of
## every face is built in one pass over the map's exits, once a stamp.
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
			list.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)      # the lowest id as a number reads it
			sorted_index[at] = PackedStringArray(list)
		_lock.lock()
		_into = sorted_index
		_lock.unlock()
	_lock.lock()
	var found: PackedStringArray = _into.get(far + ":" + back + ":" + direction, PackedStringArray())
	_lock.unlock()
	return found

## The look of a door on a face no edge holds (look_on()), asked once a face.
func loose_look(id: String, side: int) -> String:
	_check_stamp()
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

# --- The record ------------------------------------------------------------------------------------------------------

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
	var own: String = faces[4] if faces.size() > 4 else ""      # BENT or LOOP: decided as the pair it crosses into, kept as face a's own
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
		_vertical(edge, evidence); _portal(edge, evidence)      # a way up or down into a place carries its portal too (piece, in_piece; kind stays vertical)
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
		_portal(edge, evidence)
		if unmodelled(edge):
			# FIX.434 (the user, 2026-11-10): a way in whose entrance model a hand turned off is the room's own door or opening in its own side,
			# laid like any way, never a Portal's way in with nothing drawn at it.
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
			# FEAT.144 T10: an open way whose words name an arch on this side is an arch (a gateway where they say gateway).
			var arch: String = EdgeRules.arch_named(catalogue, edge, side_a, side_b, doorway and not portal_a)   # the props layer's archway too (FIX.530)
			if not arch.is_empty():
				edge.way_kind = arch
				evidence["way_kind"] += "; the words or the props layer name an %s on this side: EdgeRules.arch_named()" % arch
	var hidden: bool = false
	var secret: bool = false
	for pair: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
		var entry: Dictionary = catalogue.exits_of(str(pair[0])).get(str(pair[1]), {})
		hidden = hidden or "HIDDEN" in entry.get("door_flags", [])
		secret = secret or MapPresentation.secret_door(entry)
	# FIX.434: the edge's `secret` is either face's (a side laid once for both rooms is a secret's whole wall where either hides it);
	# `secret_a`/`secret_b` are each face's own (face_secret()): a face laid alone (bake/side_portals.py one_face()) shows its own.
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

## FIX.833: the further rooms of the map face a's exit leads to beyond its record's (an exit with several destinations: none dropped).
func _also(edge: EdgeWay) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if not edge.exit_a:
		return
	for target: Variant in catalogue.exits_of(edge.a).get(edge.dir_a, {}).get("outgoing", []):
		var other: String = str(target)
		if other != edge.b and catalogue.rooms.has(other) and not other in edge.also:
			edge.also.append(other)

## FIX.833: a record decided as the pair its exit crosses into (its passage, door, portal, kind), kept as face a's alone: `far` the room it
## leads to, `bent` (the face across is another's) or `loop` (its own room), the face across left to its own record.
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

## Sets the edge's kind (EdgeWay.kind_from(), the one rule), `through` and what said it.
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
	var said: Dictionary = EdgeWay.kind_from({"hand": hand, "vertical": vertical, "drawn": (edge.passage == "into-space" or not edge.portal.is_empty()) and not unmodelled(edge),
		"through": edge.through and not barred, "opening": not edge.way_kind.is_empty() and edge.way_kind != "open", "exit": exit})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	evidence["kind"] = "EdgeWay.kind_from(): " + edge.kind_by

## FEAT.155 / rule R2: a way through open ground, never closed: a ROAD, a RANDOM way, water, or a way out of an instance's
## open natural ground at its space's edge (MapPresentation.open_space_edge()), on either face that has an exit.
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

## Every side of every room, once each: the edges with a way (all()) and the sides without one, which are CLOSED (a pair with
## the room across whose own face has no record either; a single face otherwise), or VOID where a way leads to no room of the
## map. A face is in exactly one record (T10). The order is the rooms' ids, then west, north, east, south, up, down.
func sides() -> Array[EdgeWay]:
	_check_stamp()
	if not _baked.is_empty() and _baked_stamp == _stamp:
		var held: Array[EdgeWay] = []
		var seen_keys: Dictionary[String, bool] = {}
		for baked_edge: EdgeWay in _baked.values():
			if not seen_keys.has(baked_edge.key):
				seen_keys[baked_edge.key] = true
				held.append(baked_edge)
		return held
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

## The closed records (sides()): every room in id order, each face no way's record holds paired with the first room drawn across whose
## face is still free. `only` {"room:direction": true} (sides_of()): those faces alone, in the same order; the pairing of a face depends only
## on the faces it can reach across the sides drawn beside (closed_reach()), so a set closed under that reach is paired as the whole map pairs it.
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
			# The room across: the first drawn beside whose own face is free; where every one's is held (narrow rooms against one wide
			# side, or a side with a way elsewhere) the side stays one face but knows who touches it (EdgeWay.beside): never "nothing
			# across" where a room is drawn against it (route A, 2026-11-29).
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

## The records of every face of rooms `ids` and of the rooms their closed pairing reaches, each once, exactly as sides() decides them on
## the whole map (FEAT.517, the edge step's `--only`, bake/steps/bake_edges.gd): a way's record is record()'s, which reads the whole map for
## one face alone (_faces(), _pairs(), _claimer()); the closed records are _make_closed()'s over the faces closed_reach() finds. The rooms
## grow until every face of every room is decided here (a chain of narrow rooms against a wide side pairs as one): `sides_rooms` lists them
## afterwards, the rooms whose every record and door the caller holds. Their order: rank_of(). Once called, sides() refuses.
func sides_of(ids: Array) -> Array[EdgeWay]:
	_check_stamp()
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

## {face: the faces that try it as their partner} (_make_closed(): a face with no way out tries the faces of the rooms drawn beside it).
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

## The faces whose closed pairing can bear on a face of rooms `ids` (sides_of()): from each such face no way's record holds, across the
## side to the faces of the rooms drawn beside it (layout.beside(), the candidates _make_closed() tries) and back to the faces that try it
## (`into`, _tried_by()), until no new face. A face a way's record holds is never paired, so the reach stops there. {"room:direction": true}.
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

## The record's place in sides()' order, [phase, room, direction index] (FEAT.517: the edge step's `--only` keeps the table's order without
## the whole map; bake/transform_edges.py sorts by it and checks the whole table's order against it every whole run). Phase 1, a closed
## record (a void way's too, which record() could not make): the face _make_closed() made it from (rooms in id order). Phase 0, a way's
## record: the first face all() meets it from (the way's record record() gave the face before any closed one, _way_keys), the catalogue's
## order of rooms, then SIDE_DIRS + VERTICAL. record() may hand a face the
## record of another room's way (a way with no room across, held by the way that leads in: _faces()), so the faces looked at are every
## way out of the record's rooms, the rooms its way leads to (b, far, also) and the rooms whose ways lead into those. [] for neither.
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

## The rooms whose visible ways lead into room `id` (any direction), from one index over the map's exits made at the first call.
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

## The land's questions asked while record `key` was made, kept with the record's (land_questions).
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

## Record `edge` made again the way it was made (a way's: _compute() of its face a, its looks laid as record() lays them; a closed one:
## _single() or _pair() from the face _make_closed() made it from, with its `beside`), for the edge step's land_if() under a land
## hypothesis (LandAsk.asking()). Nothing is kept: the records held stay. null where it cannot be made again.
func remake(edge: EdgeWay) -> EdgeWay:
	var made_from: String = _made_from.get(edge.key, "")
	if made_from.is_empty():
		var made: EdgeWay = _compute(edge.a, edge.dir_a)
		if made != null:
			_carry_looks(made)
		return made
	var parts: PackedStringArray = made_from.rsplit(":", true, 1)
	if edge.b.is_empty() and edge.unmapped:
		return _single(parts[0], parts[1], true)
	var other: String = edge.b if edge.a == parts[0] else edge.a
	var again: EdgeWay = _pair(parts[0], parts[1], other)
	again.beside = edge.beside
	return again

## Whether the face is one of its record's own (record() may hand a face the record of the room across whose way leads here).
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

## A face with a way that leads to no room of the map: VOID (a vertical one too).
func _single(id: String, direction: String, led: bool) -> EdgeWay:
	var edge := EdgeWay.new()
	edge.a = id
	edge.dir_a = direction
	edge.key = "%s:%s|" % [id, direction]
	edge.exit_a = led
	edge.unmapped = led         # FIX.833: the one void with an exit: it leads to no room of the map
	edge.passage = "vertical" if direction in VERTICAL else "none"
	var vertical: bool = direction in VERTICAL
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if not vertical:
		edge.closure_a = _closure(id, SIDE_DIRS.find(direction))
	edge.class_pair = "%s>/%s" % [group(catalogue.field(id, "terrain", "")), edge.passage]
	var said: Dictionary = EdgeWay.kind_from({"vertical": vertical, "void": true})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	edge.evidence = {"kind": "EdgeWay.kind_from(): " + edge.kind_by}
	return edge

## A side with no way across it: face `id`/`direction` and the room across it (`other`, "" for nobody).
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
	var said: Dictionary = EdgeWay.kind_from({"hand": hand})
	edge.kind = str(said["kind"])
	edge.kind_by = str(said["by"])
	edge.evidence = {"kind": "EdgeWay.kind_from(): " + edge.kind_by}
	return edge

## Reads the baked table (bake/steps/bake_edges.gd's file: data/world/edges.json.gz) for this layout: the records and doors it
## holds answer in place of _compute(), until what they were baked under moves (the stamp: an edit, a relayout, Discovery).
## Used only where the file was baked for a map of as many rooms; false otherwise (a made-up map, no file).
func use_baked(path: String = "") -> bool:
	if path.is_empty():
		path = BakeFolder.named("edges.json.gz")
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	if catalogue == null or not FileAccess.file_exists(path):
		return false
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if path.ends_with(".gz"):
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not parsed is Dictionary or int((parsed as Dictionary).get("rooms", -1)) != catalogue.rooms.size():
		return false
	var table: Dictionary[String, EdgeWay] = {}
	for raw: Variant in (parsed as Dictionary).get("edges", []):
		var edge: EdgeWay = EdgeWay.from_dict(raw as Dictionary)
		table[edge.a + ":" + edge.dir_a] = edge
		if not edge.b.is_empty():
			table[edge.b + ":" + edge.dir_b] = edge
	_check_stamp()
	_lock.lock()
	_baked = table
	_baked_doors = (parsed as Dictionary).get("doors", {})
	_baked_stamp = _stamp
	_lock.unlock()
	return true

## The baked table's record of the face `id:direction`, null where none (kind and key as the bake wrote them).
func baked_record(id: String, direction: String) -> EdgeWay:
	return _baked.get(id + ":" + direction, null)

## Whether the baked table is read.
func baked_loaded() -> bool:
	return not _baked.is_empty()

## The door of the face as the baked table holds it ("doors": the door() answer of every face that has one).
func _baked_door(id: String, direction: String) -> Dictionary:
	return _baked_doors.get(id + ":" + direction, {})

func _leads(id: String, direction: String, to: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	return MapPresentation.visible_exit(entry) and to in entry.get("outgoing", [])

## What closes room `id`'s side `side`, as the side's owner says it today.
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
		closure["open_by"] = str(said["open_by"])   # FIX.530: why a side with no way out that nothing closes is open (EdgeTable.problems())
	# A natural side of an outdoor room is dressed (openings_census.gd's test): its accent.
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

## The one-way's kind, asked of its one owner (OneWayKind.of(), FEAT.158) for the face the way leaves from.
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

## Room `id`'s door entry on `side` (MapPresentation.door_entry(): its own, or the way back of a room across) where it is the
## door between `id` and `other`: its way leads there, or it is `other`'s way leading here. {} otherwise (a door of the side
## that leads somewhere else is that edge's).
func _entry_between(id: String, side: int, other: String) -> Dictionary:
	var entry: Dictionary = MapPresentation.door_entry(_catalogue.get_ref() as MapCatalogue, id, side, _overlay.get_ref() as MapOverlay)
	var leads: Array = entry.get("outgoing", [])
	# (other "": a door to no room of the map, _door_unmapped())
	return entry if other in leads or id in leads or (other.is_empty() and not entry.is_empty() and leads.all(func(to: Variant) -> bool: return str(to) == id)) else {}

## The door of the edge `faces` (door()): read from face a's door entry, or b's where a has none there (the far face
## of a one-way door, a Portal's way in); its look asked once (T5), of the name door_named() picks.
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
	# The cover is the edge's where either face's door is hidden (EdgeRules.hidden_cover() still asks each face's own flags
	# whether it is hidden from there: secrets are package 6's).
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
	# A hand's stated leaf (`door_leaves`, MapPresentation.stated_leaf()): the bake lays a plank door's plain wall (bake/side_frames.py, FIX.133).
	# `leaf_said`, the hand's word; the baked look's `leaf` is DoorLook's (look_of_face(), FEAT.217).
	if not stated.is_empty():
		made["leaf_said"] = stated
	# Both rooms and every builder get this one dictionary: nobody may change it.
	made.make_read_only()
	return made

## The doorway (an archway, a portcullis) either room stands on the edge: MapOverlay.opening_on(), the one answer.
func _doorway(edge: EdgeWay, evidence: Dictionary) -> void:
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	for pair: Array in [[edge.a, edge.dir_a], [edge.b, edge.dir_b]]:
		var room: String = str(pair[0])
		var opening: Dictionary = overlay.opening_on(catalogue, room, str(pair[1]))
		if opening.is_empty():
			continue
		var name: String = str(opening["prop"])
		edge.doorway_prop = {"kind": RoomProps.kind_of(name), "look": RoomProps.appearance_of(name),
			"room": room, "dropped": bool(opening["dropped"]),
			"loose_arch": not EdgeWay.closed(edge.closure_a) and not EdgeWay.closed(edge.closure_b) and edge.passage != "into-space",
			"with_door": not edge.door.is_empty()}
		evidence["doorway_prop"] = "MapOverlay.opening_on() of %s (%s)" % [room, str(opening.get("origin", ""))]
		return

func _portal(edge: EdgeWay, evidence: Dictionary) -> void:
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var entries: Array = []
	for pair: Array in [["a", edge.a, edge.dir_a], ["b", edge.b, edge.dir_b]]:
		for found: Dictionary in layout.portals_from(str(pair[1])):
			if str(found.get("dir", "")) == str(pair[2]):  # with a hand's place and size of its drawn front (SpaceEntries.hand_front()) for the bake's building front
				entries.append({"face": str(pair[0]), "space": str(found.get("space", found.get("id", ""))), "look": str(found.get("look", "")),
					"icon": str(found.get("icon", "")), "model": str(found.get("model", "")), "by": str(found.get("by", ""))}.merged({"hand_front": (found["hand_front"] as Dictionary).duplicate()} if found.has("hand_front") else {}))
	if not entries.is_empty():
		# The first space is the edge's portal; another space entered across it (`spaces`) draws its own look (`by_space`, lay_looks()).
		edge.portal = (entries[0] as Dictionary).merged({"spaces": entries.slice(1).filter(func(e: Dictionary) -> bool: return e["space"] != entries[0]["space"])})
		evidence["portal"] = "MapLayout.portals_from() of the edge's faces"

## Whether the edge is a way into a place whose entrance model a hand turned off (its Portal's look "none": a hand's `look: none` or a plain
## hand entrance, SpaceEntries.drawn_look()): nothing is drawn there, so the way is the room's own door or opening (FIX.434). A way up or
## down keeps its kind.
static func unmodelled(edge: EdgeWay) -> bool:
	return not edge.portal.is_empty() and str(edge.portal.get("look", "")) == "none" and edge.passage != "vertical"

## A way up or down: no closure; the way's kind as RoomWays says it, its door by name.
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
		# The lid's look (FEAT.217): DoorLook's leaf of a way up or down (hatch, trapdoor, carpet, growth, boulder, coffin, altar).
		edge.door.merge(DoorLook.of({"door": edge.door, "vertical": direction}))
		edge.door.erase("named")
		evidence["door"] = "the exit's DOOR flag; MapPresentation.door_name(); DoorLook.of() for its lid"
	edge.way_kind = "door" if not edge.door.is_empty() else str(edge.way["kind"])

# --- The door's look, for the edge bake (FEAT.217) ------------------------------------------------------------------------

## The facts DoorLook.of() reads for the door on room `id`'s face `direction` (DoorLook's header), {} where the face has no door. Asked by
## the edge bake (EdgeTable.build(), patch()) once the edges' records are made: it reads the face's closure and kit facts, which the
## door itself (door()) may not ask (boundary() asks the door's look).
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

## The room reading's exit row of the door (DoorReads) that names a leaf's family (DoorLook.KIND_FAMILIES): this face's, else the room
## across's, so both faces of one door hang one leaf.
func _door_reading(catalogue: MapCatalogue, id: String, direction: String, far: String) -> Dictionary:
	for row: Dictionary in _door_words(catalogue, id, direction, far):
		if DoorLook.KIND_FAMILIES.has(str(row.get("kind", ""))):
			return row
	return {}

## The reading rows of the door (DoorReads): this face's, then (with `far`) the room across's way back, each {} where its reading names none.
## DoorLook.described_openly() reads this face's alone (ADR 0145: its own room's words).
func _door_words(catalogue: MapCatalogue, id: String, direction: String, far: String) -> Array[Dictionary]:
	if not _door_reads_loaded:
		_door_reads = DoorReads.load_table()
		_door_reads_loaded = true
	var rows: Array[Dictionary] = [DoorReads.of(_door_reads, catalogue, id, direction)]
	rows.append(DoorReads.of(_door_reads, catalogue, far, MapPresentation.opposite(direction)) if not far.is_empty() else {})
	return rows

## Whether the way on room `id`'s face `direction` is a secret from that face (FIX.434, D4): its own exit's DOOR + HIDDEN
## (MapPresentation.secret_door()). A face with no exit of its own there (a one-way door, a Portal's far face) shows no way at all: it
## keeps the edge's door's secrecy. 11601 Warehouse's north (DOOR: the iron gates in plain view) is no secret, though the river's 11594
## south, the same door, is DOOR + HIDDEN.
## A hand's `one_sided_doors` (MapPresentation.hand_face_secret()) wins over the map's flags: The Grand Hall of Red 3773's oak door, which
## the map flags HIDDEN from both rooms, is a secret from the Courtyard 3769 only (MAPEDIT.600, FIX.775).
func face_secret(id: String, direction: String) -> bool:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var hand: int = MapPresentation.hand_face_secret(catalogue, _overlay.get_ref() as MapOverlay, id, MapPresentation.SIDES.find(direction))
	if hand != 0:
		return hand > 0
	var own: Dictionary = catalogue.exits_of(id).get(direction, {})
	if MapPresentation.visible_exit(own):
		return MapPresentation.secret_door(own)
	return bool(door(id, direction).get("secret", false))

## The edge's door (door()) as room `id`'s face `direction` holds it: its `secret` that face's own (face_secret()), and a face not hidden
## from its side has no cover and no HIDDEN flag (DoorLook's secret, hidden, cover and found_leaf read this face, FIX.434). {} for none.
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

## The baked look of the door on room `id`'s face `direction` (DoorLook.of() of look_facts()), {} for none.
func look_of_face(id: String, direction: String) -> Dictionary:
	var facts: Dictionary = look_facts(id, direction)
	return DoorLook.of(facts) if not facts.is_empty() else {}

## Whether a house of its own stands over one of `rooms` (fact house.model_stands): a lid stands there (MapBuildings.stands(), the one
## stand test) and it is a hobbit's hill (Settlements.is_smial(), MapRoof's turf) or a building model (DoorLook.standing_model()). Such a
## house is its own front with its own door, so the street room's face before it lays no wall and no doorway (a legend home's `home.house`
## "model", bake/side_small.py legend_house_face(); MAPEDIT.907, decided by Fable 2026-11-26; the user, 2026-11-17, at the Courtyard of the
## Waterside Inn 17235: "south still has city wall blocking model entrance") and no read arch stands in its way (FIX.746). A house the run
## time never stands (no lid: a ruin, a room under the open sky) is no house here either (FIX.934 slice 1d: the test of its own is gone).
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
	if Settlements.is_smial(catalogue, overlay, rooms):  # the hill the way's rooms dig into, read off all of them (its words, its size)
		return true
	return stood.any(func(id: Variant) -> bool: return not DoorLook.standing_model(catalogue, overlay, str(id), _buildings).is_empty())

## The bake's looks on the edge itself (FEAT.217): an open way's arch the words name (`arch`), a way into a place's front, leaf and ramp
## (on `portal`), a legend home's way (`home`: whether its words make it an open doorway). The doors' own looks are look_of_face()'s.
func lay_looks(edge: EdgeWay) -> void:
	var catalogue: MapCatalogue = _catalogue.get_ref() as MapCatalogue
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	var layout: MapLayout = _layout.get_ref() as MapLayout
	var side_a: int = SIDE_DIRS.find(edge.dir_a)
	if side_a < 0:
		# A way up or down into a place: no look of its own here, but its way-in piece is always written, and the outside piece
		# it is the door of (_vertical_look()).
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
		if edge.home.is_empty() and not str(home).is_empty() and home != MapLayout.WORLD and LayoutPlacement.door_only(layout.space(home)):
			edge.home = {"face": edge.face_of(room), "doorway": LegendHomeWay.is_doorway(catalogue, room, side, home, layout),
				"by": "LegendHomeWay.is_doorway(): the home's words make its way an open doorway"}
			# Its house a hobbit's hill or a model standing before the way (house_stands()): that house is the street's face there.
			if LayoutPlacement.legend_house(layout.space(home)) and house_stands([room]):
				edge.home["house"] = "model"
				edge.home["house_by"] = "LayoutPlacement.legend_house() and EdgeWays.house_stands(): the legend home's house is a hobbit's hill or a model"
		if edge.arch.is_empty() and edge.door.is_empty() and edge.portal.is_empty() and edge.passage != "water" \
				and not EdgeRules.portal_way(catalogue, room, side):
			var reading: Dictionary = RoomFacts.way_reading(catalogue, overlay, room, side)
			var arch: Dictionary = DoorLook.arch_of(reading, PlacePeople.kit_culture(catalogue, room),
				str(KitFace.of(catalogue, overlay, room, side).get("kit", "")), str((pair[3] as Dictionary).get("accent", "")) in ["hedge", "trees", "growth"])
			# A hobbit's hill or a house model is its own front with its own door (house_stands(), MAPEDIT.907): no arch
			# stands in its way either (FIX.746: 2427's read archway stood 0.25 into the turf of the smial 2431, whose lid never lifts).
			if not arch.is_empty() and house_stands([edge.a, edge.b].filter(func(id: Variant) -> bool: return not str(id).is_empty())):
				arch = {}
			if not arch.is_empty():
				arch["face"] = edge.face_of(room)
				arch["by"] = "RoomFacts.way_reading() of %s: \"%s\"" % [room, str(reading.get("word", ""))]
				edge.arch = arch
	if edge.arch.is_empty():
		edge.arch = _elven_open(edge)

## The looks of a way up or down into a place (FEAT.224 packages 2 and 3): its `piece` (DoorLook.vertical_piece(): its look, a hand's
## icon, else the place's own) and its `in_piece` (DoorLook.in_piece_of(): one place, one piece): the props a hand stands in the room
## outside, and the same place's other ways in from that room drawn as a piece (its Portals of look "model").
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

## The elven open archway of an open way (DoorLook.elven_open(), moved from RoomArches.elven_wanted()), {} for none. Each face is asked in
## turn (a then b) with the side's kit (KitFace.annotate()'s side_kit); the first that wants it gives the edge's arch, its `face`.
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
	var kit: String = WallKitRule.side_kit(str(kits[0].get("kit", "")), bool(kits[0].get("roofed", false)),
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

## DoorLook.portal_of()'s facts for the way into a place on `edge` (PlaceFronts.look_at(), DressedMouth.leaf_of(), the bake's ramp).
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
	# The entrance model's facts (DoorLook.entrance_model_of()) and the mine's (mine_of()): the way's own two rooms, the place's rooms' region.
	var front_way: bool = str(front.get("room", "")) == room and str(front.get("dir", "")) == direction
	var into: String = inside if front_way else (edge.b if room == edge.a else edge.a)
	var members: Array = record.get("members", [])
	var evil: int = members.filter(func(id: Variant) -> bool: return catalogue.rooms.has(str(id)) and catalogue.field(str(id), "align", "") == "EVIL").size()
	var region: String = Settlements.region_around(catalogue, _overlay.get_ref() as MapOverlay, members) if not members.is_empty() else ""
	var model: Dictionary = {"icon": str(record.get("icon", "")), "kind": str(record.get("kind", "")), "dark": bool(record.get("dark", false)),
		"name": str(record.get("name", "")), "evil": not members.is_empty() and evil * 3 >= members.size(), "front_way": front_way,
		"region": region if not region.is_empty() else Settlements.region_around(catalogue, _overlay.get_ref() as MapOverlay, [room]),
		"inside_name": str((catalogue.rooms.get(into, {}) as Dictionary).get("name", "")),
		# the place's own rooms' names: what a house's look is read by (DoorLook.entrance_model() `own`, FIX.797 step 2)
		"own_names": " . ".join(members.map(func(id: Variant) -> String: return str((catalogue.rooms.get(str(id), {}) as Dictionary).get("name", "")))),
		"outside_name": str((catalogue.rooms.get(room, {}) as Dictionary).get("name", "")),
		"mine_words": RoomWords.joined(catalogue, into) if catalogue.rooms.has(into) else "",
		"dark_keep": front_way and DoorLook.dark_keep(record), "cave_door": front_way and DoorLook.cave_door(catalogue, record, outside, inside), "hand_icon": str(record.get("icon_by", "")) == "hand",
		"city": catalogue.city_street(outside if front_way else room),
		# a hobbit's house keeps its own shape, no Meshy entrance (Settlements.hobbit_house(): the one answer, FIX.872)
		"hobbit_house": Settlements.hobbit_house(catalogue, _overlay.get_ref() as MapOverlay, str(record.get("icon", "")), members)}
	# Another way in: its own two rooms, the way's outside and the room it comes to (piece_of()'s side cut, FEAT.224 package 2).
	var way_out: String = outside if front_way else room
	model.merge(DoorLook.mouth_facts(catalogue, layout, record, room, direction, way_out, inside if front_way else into, _closure))
	model["hand"] = DoorLook.hand_mouth(str(space), room, direction)      # the hand's site picks the mouth (instances_hand.json: 4957's hump)
	model["seed"] = SpaceSchema.seed_of(layout, str(space))      # what its look's piece is picked by (DoorLook.pick_piece(), FIX.797 step 3d)
	model["storeys"] = int(record.get("storeys", 0))      # the storeys its piece may stand (DoorLook.fitting(), FIX.797 step 3)
	# The way-in piece's facts (DoorLook.piece_of()): the Portal's look, who drew it and its icon, and the room entered: dug, under rock.
	var overlay: MapOverlay = _overlay.get_ref() as MapOverlay
	model.merge({"look": str(into_space.get("look", "")), "by": str(into_space.get("by", "")), "way_icon": str(into_space.get("icon", "")),
		"dug": layout.rooms.has(into) and CaveRule.applies_to(layout.terrain_of(into)),
		"underground": catalogue.rooms.has(into) and RoomSky.sky_of(catalogue, overlay, into, layout) == RoomSky.UNDERGROUND,
		"outside_open": catalogue.rooms.has(room) and RoomSky.sky_of(catalogue, overlay, room, layout) == RoomSky.OPEN})
	return model.merged({"words": " . ".join(parts).to_lower(), "open": layout.rooms.has(inside) and not layout.built_or_dug(inside), "front": wants,
		"door": door, "named": named, "family": MapPresentation.door_family(named),
		# a cave or a mine drawn as a cave's mouth, however its rooms are laid out (the layout's family "cave" asked too left 42 fronts unset)
		"cave": str(record.get("kind", "")) in DoorLook.MOUTH_KINDS and str(record.get("icon", "")) == "cave",
		"under": catalogue.rooms.has(way_out) and str(catalogue.field(way_out, "terrain", "")) in ["INDOORS", "CAVERN", "TUNNEL"],
		"mouth_words": DoorLook.mouth_words(catalogue, outside, inside) if front_way else DoorLook.mouth_words(catalogue, room, into),
		"hand_look": str(MapPresentation.stated_side(catalogue, _overlay.get_ref() as MapOverlay, "door_looks", outside, side_out, inside, "")) \
			if side_out >= 0 and catalogue.rooms.has(outside) else ""})

## The model the door models' table (data/door_models.json, RoomDoors.door_model()) gives a door called `name`, "" for none; the table
## read once per owner.
func _door_model(name: String) -> String:
	if name.is_empty():
		return ""
	if _door_models.is_empty():
		var parsed: Variant = JsonFile.read(DOOR_MODELS) if FileAccess.file_exists(DOOR_MODELS) else null
		_door_models = (parsed as Dictionary).get("doors", {"": {}}) if parsed is Dictionary else {"": {}}
	var entry: Variant = _door_models.get(name.to_lower(), {})
	return str((entry as Dictionary).get("model", "")) if entry is Dictionary else ""

## MapRoomView.edge_key() from the layout: the edge of the room's cell on `side`.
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

## A terrain's class (tools/exits_census.py's group()).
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
