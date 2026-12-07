class_name WayRecords
extends RefCounted

# Where every way up and down stands, as the bake decided it once (FIX.795 steps 1 and 2): data/world/ways.json.gz, written by
# bake/steps/bake_ways.gd with the rules (WayRules), its spots then fitted on the land's plates and seated in the cave shell by the
# bake's Python stages (bake/way_records.py). The game reads it and runs no placement rule: RoomLayout.placed_ways() is ends().
#
# The file is made of named sections, each written by bake/steps/bake_ways.gd alone (the ONE writer of ways.json.gz): "ends", the ways up and
# down (FIX.795); FIX.794's side ways come as a section of their own ("sides"), through the same writer. A reader takes its section and
# leaves the rest.
#
# The "ends" section: {"schema": 1, "ends": {room: {"up" | "down": end}}}; an end's plain fields (at [east, north(, up)], facing, size, way,
# placed_by, footprint, opening, branch flags) are what the bake's stages read and adjust, its `place` (JSON.from_native()) the
# rest of the place as the rules made it (a way over the ground's plan, a deck's ladder's reach, the way's words and material); the
# plain `at`, `facing` and `size` win over the anchor's.
#
# A bake step lays the map out in the rules' mode (use_rules(): bake_ways.gd, and BakeLoad where the bake folder has no records
# yet), where the rules themselves stand the ways.

const NAME: String = "ways.json.gz"
const SCHEMA: int = 1

## The plain fields of an end, laid over its anchor (the bake's stages may have moved them).
const PLAIN: Array[String] = ["at", "facing", "size", "way", "placed_by"]

static var _rules: bool = false

## The catalogue meta LayoutPipeline.load() sets: the map laid out as the game lays it, whose ways are the bake's records. A catalogue of
## made-up rooms (a test's, an editor preview's) is no map the bake saw: the rules stand its ways (applies()).
const LAID_MAP: StringName = &"way_records_map"
## Every meta of a map laid out (mark_laid() sets them): the one list LayoutPipeline.load() and the loader's reference copy in
## tests/layout_pipeline_smoke.gd share, so the copy cannot part from the loader again (FIX.lpl, 2026-12-04: it did, after way-records-795).
const LAID_METAS: Array[StringName] = [LAID_MAP]
## The catalogue meta ours() keeps its answer in.
const OURS: StringName = &"way_records_ours"

## The map laid out as the game lays it: its ways up and down are the bake's records (applies()). LayoutPipeline.load() calls this
## once the map is read, and so must anything that lays a map out by hand the way the loader does (a test's reference loader).
static func mark_laid(catalogue: Object) -> void:
	for meta: StringName in LAID_METAS:
		catalogue.set_meta(meta, true)

## Whether `catalogue`'s ways are read from the records: the map, laid out, outside the bake's rules mode, and the map the records
## were baked from (ours()). A made-up map laid out by the pipeline (a test's synthetic tower) is no map the bake saw: the rules stand
## its ways, as for any catalogue of made-up rooms.
static func applies(catalogue: Object) -> bool:
	return not _rules and catalogue != null and catalogue.has_meta(LAID_MAP) and ours(catalogue)

## Whether the records are `catalogue`'s map's: most of the record rooms the catalogue holds carry the name the records carry. Worked
## out once per catalogue. A room renamed since the bake does not turn the map's records off; a made-up map under the same ids does.
static func ours(catalogue: Object) -> bool:
	if catalogue.has_meta(OURS):
		return bool(catalogue.get_meta(OURS))
	var file: WayRecords = of(catalogue)
	var held: int = 0
	var same: int = 0
	var rooms: Dictionary = (catalogue as MapCatalogue).rooms
	for id: Variant in file.rooms:
		if not rooms.has(id):
			continue
		held += 1
		var own: Dictionary = file.rooms[id]
		if not own.is_empty() and str((own.values()[0] as Dictionary).get("room_name", "")) == str((rooms[id] as Dictionary).get("name", "")):
			same += 1
	var result: bool = held > 0 and same * 2 > held
	catalogue.set_meta(OURS, result)
	return result

## The bake's own mode: the rules stand the ways (WayRules), no records are read. Only a bake step calls this.
static func use_rules(on: bool = true) -> void:
	_rules = on

static func rules_on() -> bool:
	return _rules

## Room `id`'s ways' places, "up" / "down" -> anchor, of every way its exits show and any of `asked` the bake recorded.
static func ends(catalogue: MapCatalogue, id: String, asked: Array[String] = []) -> Dictionary:
	var file: WayRecords = of(catalogue)
	var own: Dictionary = file.rooms.get(id, {})
	if own.is_empty():
		return {}
	if not catalogue.rooms.has(id):
		return {}
	# The records are the map's: a catalogue of other rooms under the same ids (a test's made-up rooms) has none of them.
	var named: String = str(((own.values()[0]) as Dictionary).get("room_name", ""))
	if named != str(catalogue.rooms[id].get("name", "")):
		return {}
	var exits: Dictionary = catalogue.exits_of(id)
	var result: Dictionary = {}
	for direction: String in ["down", "up"]:
		if not own.has(direction):
			continue
		if MapPresentation.visible_exit(exits.get(direction, {})) or direction in asked:
			result[direction] = file.anchor_of(id, direction)
	return result

## The records of `catalogue`'s map, read once and kept on it.
static func of(catalogue: Object) -> WayRecords:
	if catalogue == null:
		return WayRecords.new()
	if not catalogue.has_meta(&"way_records"):
		catalogue.set_meta(&"way_records", read())
	return catalogue.get_meta(&"way_records") as WayRecords

## The ways through a side of `catalogue`'s map (FIX.794, the "sides" section): edge key -> row (WaySides), SHARED, read only. The game's
## one drawer of a way's leaf, cover and frame reads them here.
static func sides(catalogue: Object) -> Dictionary:
	return of(catalogue).side_rows

## The side ways room `id` is a face of: [[edge key, face ("a" | "b")], ...], from an index built once over the rows.
static func sides_of(catalogue: Object, id: String) -> Array:
	return of(catalogue).faces_of(id)

## Drops the records kept on `catalogue` (a bake step that wrote them anew).
static func forget(catalogue: Object) -> void:
	if catalogue != null and catalogue.has_meta(&"way_records"):
		catalogue.remove_meta(&"way_records")

## The bake folder's file (or the file at `named`), an empty one where there is none.
static func read(named: String = "") -> WayRecords:
	var file := WayRecords.new()
	if named.is_empty():
		named = BakeFolder.named(NAME)
	file.path = named
	if not WorldPack.exists(named):
		return file
	var doc: Variant = WorldPack.read(named)    # its binary twin, ways.var (FEAT.519)
	if not doc is Dictionary or int((doc as Dictionary).get("schema", 0)) != SCHEMA:
		push_warning("WayRecords: %s is not a way records file of schema %d" % [named, SCHEMA])
		return file
	file.rooms = (doc as Dictionary).get("ends", {})
	var sides: Variant = (doc as Dictionary).get("sides", {})
	file.side_rows = (sides as Dictionary).get("rows", {}) if sides is Dictionary else {}
	file.found = true
	return file

## Whether a record file exists in the bake folder.
static func present() -> bool:
	return WorldPack.exists(BakeFolder.named(NAME))

var path: String = ""
var found: bool = false
## room -> {"up" | "down" -> the end's record}
var rooms: Dictionary = {}
## edge key -> the way through a side's row ("sides" section, FIX.794: WaySides, bake/steps/bake_ways.gd)
var side_rows: Dictionary = {}
var _anchors: Dictionary = {}
## room id -> [[edge key, face], ...] over side_rows, built at the first faces_of().
var _faces: Dictionary = {}
var _faces_built: bool = false
var _lock := Mutex.new()

## The anchor of one end (shared: duplicate it to change it), {} for none.
## The side ways room `id` is a face of (sides_of()).
func faces_of(id: String) -> Array:
	_lock.lock()
	if not _faces_built:
		for key: String in side_rows:
			var faces: Variant = (side_rows[key] as Dictionary).get("faces", {})
			if not faces is Dictionary:
				continue
			for f: String in faces:
				var room: String = str((faces[f] as Dictionary).get("room", ""))
				if not _faces.has(room):
					_faces[room] = []
				(_faces[room] as Array).append([key, f])
		_faces_built = true
	var out: Array = _faces.get(id, [])
	_lock.unlock()
	return out

func anchor_of(id: String, direction: String) -> Dictionary:
	var key: String = id + ":" + direction
	_lock.lock()
	var kept: Variant = _anchors.get(key)
	_lock.unlock()
	if kept is Dictionary:
		return kept
	var record: Variant = (rooms.get(id, {}) as Dictionary).get(direction)
	if not record is Dictionary:
		return {}
	var anchor: Dictionary = decode(record, direction)
	_lock.lock()
	_anchors[key] = anchor
	_lock.unlock()
	return anchor

## An end's record as the place the rules made, its plain fields laid over.
static func decode(record: Dictionary, direction: String) -> Dictionary:
	var native: Variant = JSON.to_native(record.get("place", {}))
	var place: Dictionary = (native as Dictionary).duplicate() if native is Dictionary else {}
	for field: String in PLAIN:
		if record.has(field):
			place[field] = record[field]
	var at: Array = place.get("at", [])
	var floats: Array = []
	for value: Variant in at:
		floats.append(float(value))
	place["at"] = floats
	if place.has("size"):
		place["size"] = [float(place["size"][0]), float(place["size"][1])]
	place["facing"] = float(place.get("facing", 0.0))
	if bool(record.get("shell_cut", false)):
		place["shell_cut"] = true
	var off: Variant = record.get("arrow_off")
	if off is Array and (off as Array).size() == 2 and place.has("way"):
		var local: Vector3 = Basis(Vector3.UP, RoomLayout.exit_turn(direction, place)).inverse() * Vector3(float(off[0]), 0.0, -float(off[1]))
		place[RoomWays.MOUTH_AT] = [local.x, local.z]
	return place

## An end's record from the place the rules made (bake_ways.gd).
static func encode(direction: String, place: Dictionary) -> Dictionary:
	var at: Array = place.get("at", [0.0, 0.0])
	var row: Dictionary = {"place": JSON.from_native(place)}
	var plain_at: Array = [snappedf(float(at[0]), 0.01), snappedf(float(at[1]), 0.01)]
	if at.size() > 2:
		plain_at.append(snappedf(float(at[2]), 0.01))
	row["at"] = plain_at
	row["facing"] = snappedf(fposmod(float(place.get("facing", RoomLayout.EXITS[direction]["facing"])), 360.0), 0.01)
	var size: Vector2 = RoomWays.size_of(place)
	row["size"] = [snappedf(size.x, 0.01), snappedf(size.y, 0.01)]
	row["way"] = str(place.get("way", ""))
	row["placed_by"] = str(place.get("placed_by", ""))
	for flag: String in ["fit_plate", "shell_linked", "shell_rule", "spiral"]:
		if bool(place.get(flag, false)):
			row[flag] = true
	if place.has("plate_fit"):
		row["plate_fit"] = str(place["plate_fit"])
	# FIX.795 step 5: a way down whose plate held only the small opening (WayRules.fit_on_plate()) took WayRules.SMALL_KIND: the kind it was.
	if place.has("small_kind"):
		row["small_kind"] = str(place["small_kind"])
	# The rule that placed it (RoomWays.PLACED_BY), or the branch its pair took (FIX.795 step 3: "side passage", a ramp through the rock
	# between two storeys of a cave shell: its foot and head, `passage`, are what the shell opens; `landing`, the upper end drawing it too).
	row["branch"] = str(place.get("branch", place.get("placed_by", "")))
	if place.has("passage"):
		row["passage"] = place["passage"]
	if bool(place.get("landing", false)):
		row["landing"] = true
	# FIX.795 step 4: what a climbed way stands against (WayRules.lean(), WayRules.ground_support()): {"kind": model | face | tree | deck |
	# hand | none, "at" [east, north], "normal" [east, north], ...}; kind "none" with branch "no support" for a way that stands free, whose
	# `climbed` is the kind it would have been. The game reads it only.
	if place.has("support") and not (place["support"] as Dictionary).is_empty():
		row["support"] = place["support"]
	if place.has("climbed"):
		row["climbed"] = str(place["climbed"])
	row["ground"] = place.has("ground_way")
	row["arrow"] = RoomWays.arrow_only(place)
	row["hand"] = bool(place.get("by_hand", false))
	# The way's shape, from the game's own geometry, as offsets from its spot (east, north): the bake's stages move a way, never turn it, so
	# its footprint (RoomLayout.stairwell_rect()), a way down's opening (RoomLayout.hole_rect()) and its arrow's plan point (its mouth,
	# WayBuilder) follow `at` by adding them (bake/way_records.py finish()). No Python copy of the shapes.
	if place.has("way") and not row["ground"] and not row["arrow"]:
		var here := Vector2(float(at[0]), float(at[1]))
		var footprint: Rect2 = RoomLayout.stairwell_rect(direction, place)
		row["footprint_off"] = offsets(footprint, here)
		# The opening it cuts: a way down's hole in the floor, a way up's in the ceiling, RoomWays.OPENING_MARGIN past it (the one margin).
		row["opening_off"] = offsets((RoomLayout.hole_rect(place) if direction == "down" else footprint).grow(RoomWays.OPENING_MARGIN), here)
		var mouth: Vector3 = RoomWays.in_room(direction, place, RoomWays.mouth(place))
		row["arrow_off"] = [snappedf(mouth.x - here.x, 0.01), snappedf(-mouth.z - here.y, 0.01)]
	return row

static func stand_box(record: Dictionary, direction: String, dims: Vector2, scale: float) -> Rect2:
	var off: Array = record.get("opening_off" if direction == "down" else "footprint_off", [])
	if off.size() < 4:
		return Rect2()
	var at: Array = record["at"]
	var spot := Vector2(float(at[0]) * dims.x, float(at[1]) * dims.y)
	return Rect2(spot + Vector2(float(off[0]), float(off[1])) * scale, Vector2(float(off[2]) - float(off[0]), float(off[3]) - float(off[1])) * scale)

## A rectangle of the room's frame (x east, y south) as [west, south, east, north] offsets from `here` (east, north).
static func offsets(rect: Rect2, here: Vector2) -> Array:
	return [snappedf(rect.position.x - here.x, 0.01), snappedf(-rect.end.y - here.y, 0.01), snappedf(rect.end.x - here.x, 0.01),
		snappedf(-rect.position.y - here.y, 0.01)]
