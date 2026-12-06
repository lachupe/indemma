class_name GemSchema
extends RefCounted
## The hand's special places' layer (FEAT.287, data/overlays/gems_hand.json): its vocabularies and the rule each row is held to. Moved
## out of OverlaySchema, which is at its size (tests/size_allowlist.json).

## The hand's special places (FEAT.287 sockets and gems): one row per place, a gem seated in a socket (`gems`); the bake reads it
## (bake/hand_layers.py gems(), the same rule as gem_fault() below) and lays each bed (bake/socket_bed.py). Not an overlay layer:
## MapOverlay does not lay it; the game reads what the bake wrote (surface.json `sockets`).
const GEMS_LAYER: String = "res://data/overlays/gems_hand.json"
const SOCKET_KINDS: Array[String] = ["land", "floor", "surface", "span"]
const GEM_KINDS: Array[String] = ["room_model", "object_model", "surround", "instance_front", "miniature", "mural"]
## A room's place on its gem: on the bed, atop a marked spot, under the model, away (the socket is in named cells beside it), inside
## (an instance whose front the gem is).
const GEM_PLACES: Array[String] = ["on", "atop", "under", "away", "inside"]
const GEM_BASES: Array[String] = ["pad", "sunk", "set_in"]
## A row's height class (tools/gem_spec.py HEIGHT_MIN); natural rock (rock, hill) on the land stands `set_in`, never on a pad (2026-11-24).
const GEM_HEIGHT_CLASSES: Array[String] = ["building", "tower", "city", "camp", "prop", "rock", "hill"]
const GEM_NATURAL: Array[String] = ["rock", "hill"]
const GEM_REPLACES: Array[String] = ["sides", "props", "ceiling"]
const GEM_SHARE := Vector2(0.5, 1.0)
## The exit table of a row (FEAT.348, bake/hand_layers.py EXIT_* hold the same words): `key` is "<room> <direction>", the form found.json portals use.
const EXIT_SIDES: Array[String] = ["N", "E", "S", "W", "top", "bottom"]
const EXIT_WAYS: Array[String] = ["gate", "door", "opening", "stair", "ramp", "hole", "climb"]
const EXIT_SIZES: Array[String] = ["small", "large", "cart", "great"]
const EXIT_LEAVES: Array[String] = ["none", "single", "double", "planks", "stone", "portcullis"]
const EXIT_DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
## The kit layout (bake/gem_layout.py, sockets S3; bake/hand_layers.py holds the same words): the kit presets, and a part's hints.
const KIT_NAMES: Array[String] = ["orc-camp", "dunlending-village"]
const PART_CORNERS: Array[String] = ["ne", "nw", "se", "sw"]
## The most a part's `rise` lifts it over the bed (GemStand.terrace(): a house on its terrace, FIX.308): a storey's step at most.
const RISE_MOST: float = 2.4
const PART_NEAR: Array[String] = ["north", "east", "south", "west", "middle"]
const PART_ROLES: Array[String] = ["centre"]

## Why a row of GEMS_LAYER is refused ("" when it is sound): the same rule as bake/hand_layers.py gem_fault() (tests/test_gems.py and
## tests/gems_schema_smoke.gd hold both to the same rows).
static func gem_fault(value: Variant) -> String:
	if not value is Dictionary:
		return "not an object"
	var row: Dictionary = value
	if not row.get("socket") in SOCKET_KINDS:
		return "socket is not one of %s" % [", ".join(SOCKET_KINDS)]
	if not row.get("gem") in GEM_KINDS:
		return "gem is not one of %s" % [", ".join(GEM_KINDS)]
	if row.has("at") and not (row["at"] is Array and (row["at"] as Array).size() == 2 and OverlaySchema.finite_number(row["at"][0])
			and OverlaySchema.finite_number(row["at"][1])):
		return "at is not [east, north] units from the room's middle"
	if row.has("piece") and (not row["piece"] is String or str(row["piece"]).is_empty()):
		return "piece is not a name"
	if row.has("size") and not (row["size"] is String and row["size"] == "auto"):
		var size: Variant = row["size"]
		if not size is Array or (size as Array).size() != 2:
			return "size is neither auto nor [width, depth] in units"
		for v: Variant in size:
			if not OverlaySchema.finite_number(v) or float(v) <= 0.0:
				return "size is neither auto nor [width, depth] in units"
	if not row.has("piece") and not row.has("size"):
		return "neither a piece nor a size"
	if str(row["gem"]) in ["room_model", "object_model", "surround"] and not row.has("piece"):
		return "a %s needs its piece" % [row["gem"]]
	if not row.has("piece") and (row.get("parts", []) as Array).is_empty() and not row.has("kit"):
		return "a composed gem names its parts or a kit"
	if str(row["gem"]) in ["instance_front", "miniature"] and (not row.get("space") is String or not ":" in str(row["space"])):
		return "a %s names its space" % [row["gem"]]
	var plugs: Variant = row.get("plug", [])
	if not plugs is Array:
		return "plug is not a list of {door} or {bearing, at, width} (piece, height, tint optional)"
	for plug: Variant in plugs:
		if not plug_ok(plug):
			return "plug is not a list of {door} or {bearing, at, width} (piece, height, tint optional)"
	if not row.get("is_way", "up") in ["up", "down"]:
		return "is_way is neither up nor down"
	var also: Variant = row.get("also", [])
	if not also is Array or (not (also as Array).is_empty() and not row.get("space") is String):
		return "also is not a list of spaces beside the row's space"
	for v: Variant in also:
		if not v is String or not ":" in str(v):
			return "also is not a list of spaces beside the row's space"
	var rooms: Variant = row.get("rooms")
	if not rooms is Dictionary or (rooms as Dictionary).is_empty():
		return "no rooms"
	for key: Variant in rooms:
		if not key is String or not ":" in str(key):
			return "room %s is not an overlay key" % [key]
		if not rooms[key] in GEM_PLACES:
			return "room %s: place is not one of %s" % [key, ", ".join(GEM_PLACES)]
	if not _gem_cells_ok(row.get("cells")):
		return "cells is neither [w, h] cells nor a list of [x, y] cells"
	var turn: Variant = row.get("turn", 0.0)
	if not (turn is String and turn == "auto") and not OverlaySchema.finite_number(turn):
		return "turn is neither auto nor a number of degrees"
	var scale: Variant = row.get("scale", 1.0)
	if not (scale is String and scale == "auto") and (not OverlaySchema.finite_number(scale) or float(scale) <= 0.0):
		return "scale is neither auto nor a number over 0"
	if row.has("level") and not row["level"] in ["highest", "lowest", "way"] and not OverlaySchema.finite_number(row["level"]):
		return "level is neither a number, highest, lowest nor way"
	if row.has("told") and (not OverlaySchema.finite_number(row["told"]) or float(row["told"]) <= 0.0):
		return "told is not a size in units"
	if row.has("kit") and not row["kit"] in KIT_NAMES:
		return "kit is not one of %s" % [", ".join(KIT_NAMES)]
	var hints_why: String = hints_fault(row)
	if not hints_why.is_empty():
		return hints_why
	var share: Variant = row.get("share", "auto")
	if not (share is String and share == "auto") and (not OverlaySchema.finite_number(share) or float(share) < GEM_SHARE.x or float(share) > GEM_SHARE.y):
		return "share is neither auto nor %.1f-%.1f" % [GEM_SHARE.x, GEM_SHARE.y]
	if not row.get("base", "pad") in GEM_BASES:
		return "base is not one of %s" % [", ".join(GEM_BASES)]
	if row.has("height_class") and not row["height_class"] in GEM_HEIGHT_CLASSES:
		return "height_class is not one of %s" % [", ".join(GEM_HEIGHT_CLASSES)]
	if row.get("socket") == "land" and row.get("height_class", "") in GEM_NATURAL and row.get("base", "pad") != "set_in":
		return "a natural rock model (height_class %s) on the land is set_in: on a %s it stands as a block on the slope" % [row["height_class"], row.get("base", "pad")]
	var replaces: Variant = row.get("replaces", [])
	if not replaces is Array:
		return "replaces is not a list of %s" % [", ".join(GEM_REPLACES)]
	for v: Variant in replaces:
		if not v in GEM_REPLACES:
			return "replaces is not a list of %s" % [", ".join(GEM_REPLACES)]
	if row.has("enclosure") and (not row["enclosure"] is Dictionary or not (row["enclosure"] as Dictionary).get("kind") is String
			or str(row["enclosure"]["kind"]).is_empty()):
		return "enclosure is not {kind, ...}"
	if row.has("enclosure") and str(row["enclosure"]["kind"]) == "hedge" and not hedge_open_ok((row["enclosure"] as Dictionary).get("open", [])):
		return "hedge open is not a list of [side, from, to]"
	var parts: Variant = row.get("parts", [])
	if not parts is Array:
		return "parts is not a list"
	for n: int in (parts as Array).size():
		var part: Variant = parts[n]
		if not _gem_part_ok(part):
			return "part %d is not {piece[, at [east, north], turn, scale, count, corner, near, role, rise]}" % n
	if row.has("exits"):
		var exits_why: String = exits_fault(row["exits"])
		if not exits_why.is_empty():
			return exits_why
	for field: String in ["reason", "author", "made"]:
		if str(row.get(field, "")).strip_edges().is_empty():
			return "no reason, author or made"
	return ""


## Whether `key` is an exit table key "<room> <direction>" (the room the server id): [room, direction], or [] when it is not one.
static func exit_key(key: Variant) -> Array:
	if not key is String:
		return []
	var parts: PackedStringArray = (key as String).split(" ")
	if parts.size() != 2 or parts[0].is_empty() or ":" in parts[0] or not parts[1] in EXIT_DIRECTIONS:
		return []
	return [parts[0], parts[1]]


## Why a row's exit table is refused ("" when sound): a list of {key, side, way, size, leaf[, main, at, sill]}, each key the map's own
## "<room> <direction>" once. The same rule as bake/hand_layers.py exits_fault().
static func exits_fault(exits: Variant) -> String:
	if not exits is Array:
		return "exits is not a list"
	var seen: Dictionary = {}
	var n: int = 0
	for entry: Variant in exits:
		if not entry is Dictionary:
			return "exit %d is not {key, side, way, size, leaf}" % n
		var e: Dictionary = entry
		if exit_key(e.get("key")).is_empty():
			return "exit %d: key is not \"<room> <direction>\"" % n
		var vocab: Dictionary = {"side": EXIT_SIDES, "way": EXIT_WAYS, "size": EXIT_SIZES, "leaf": EXIT_LEAVES}
		for field: String in ["side", "way", "size", "leaf"]:
			var words: Array[String] = vocab[field]
			if not e.get(field) in words:
				return "exit %d: %s is not one of %s" % [n, field, ", ".join(words)]
		if e.has("main") and not e["main"] is bool:
			return "exit %d: main is not true or false" % n
		for field: String in ["at", "sill"]:
			if e.has(field) and not OverlaySchema.finite_number(e[field]):
				return "exit %d: %s is not a number" % [n, field]
		if seen.has(e["key"]):
			return "exit %d: key is a duplicate" % n
		seen[e["key"]] = true
		n += 1
	return ""


## Whether room `id` stands on or atop a drawn gem (the bake's surface.json `sockets`, WorldSurface.socket_of()) that `replaces` its props
## (FEAT.287: the crown is Weathertop's ruin, 4951's words' stones and walls with it): MapProps.build() stands its word props down.
static func replaces_props(layout: MapLayout, id: String) -> bool:
	if layout == null or layout.ground == null or layout.ground.surface == null:
		return false
	var row: Dictionary = layout.ground.surface.socket_of(id)
	return not row.is_empty() and str((row.get("rooms", {}) as Dictionary).get(id, "")) in ["on", "atop"] and "props" in row.get("replaces", [])

## Whether `open` is a hedge ring's list of spans left out, [side, from, to] (units along the side, east for a north or south one, north
## for an east or west one); the same rule as bake/hand_layers.py hedge_open_ok().
static func hedge_open_ok(open: Variant) -> bool:
	if not open is Array:
		return false
	for span: Variant in open:
		if not span is Array or (span as Array).size() != 3 or not span[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(span[1]) \
				or not OverlaySchema.finite_number(span[2]):
			return false
	return true


static func _whole(v: Variant) -> bool:
	return OverlaySchema.finite_number(v) and float(v) == floorf(float(v))


static func _gem_cells_ok(cells: Variant) -> bool:
	if not cells is Array or (cells as Array).is_empty():
		return false
	var list: Array = cells
	if list.size() == 2 and _whole(list[0]) and _whole(list[1]):
		return float(list[0]) >= 1.0 and float(list[1]) >= 1.0
	for c: Variant in list:
		if not c is Array or (c as Array).size() != 2 or not _whole(c[0]) or not _whole(c[1]):
			return false
	return true


static func _gem_part_ok(part: Variant) -> bool:
	if not part is Dictionary:
		return false
	var p: Dictionary = part
	if not p.get("piece") is String or str(p["piece"]).is_empty():
		return false
	if p.has("at"):
		var at: Variant = p["at"]
		if not at is Array or (at as Array).size() != 2 or not OverlaySchema.finite_number(at[0]) or not OverlaySchema.finite_number(at[1]):
			return false
	if not OverlaySchema.finite_number(p.get("turn", 0.0)) or not OverlaySchema.finite_number(p.get("scale", 1.0)) or float(p.get("scale", 1.0)) <= 0.0:
		return false
	if not OverlaySchema.finite_number(p.get("rise", 0.0)) or float(p.get("rise", 0.0)) < 0.0 or float(p.get("rise", 0.0)) > RISE_MOST:
		return false
	if p.has("rise") and not p.has("at"):
		return false
	var count: Variant = p.get("count", 1)
	if not _whole(count) or float(count) < 1.0:
		return false
	return p.get("corner", "ne") in PART_CORNERS and p.get("near", "middle") in PART_NEAR and p.get("role", "centre") in PART_ROLES


## Why a row's layout hints are refused ("" when sound): `offset` [east, north], `keep_clear` [[x0, y0, x1, y1]], `lane_width`, `drop`
## [piece], `add` [part]. The same rule as bake/hand_layers.py hints_fault().
## The wall kits of a row's `curtain` (bake/curtain_walls.py WALL_KITS: the same names).
const CURTAIN_KITS: Array[String] = ["grey-castle", "numenorean-ashlar"]
const CURTAIN_SIDES: Array[String] = ["north", "east", "south", "west"]
const CURTAIN_CORNERS: Array[String] = ["ne", "nw", "se", "sw"]


## Why a row's `curtain` is refused ("" when sound): the same rule as bake/curtain_walls.py fault().
static func curtain_fault(spec: Variant) -> String:
	if not spec is Dictionary:
		return "curtain is not an object"
	var c: Dictionary = spec
	if not c.get("kit") in CURTAIN_KITS:
		return "curtain kit is not one of %s" % [", ".join(PackedStringArray(_sorted(CURTAIN_KITS)))]
	for key: String in ["height", "tower_height", "gate_scale"]:
		if c.has(key) and (not OverlaySchema.finite_number(c[key]) or float(c[key]) <= 0.0):
			return "curtain %s is not a number over 0" % key
	for corner: Variant in c.get("towers", []):
		if not corner in CURTAIN_CORNERS:
			return "curtain towers are not among %s" % [", ".join(PackedStringArray(_sorted(CURTAIN_CORNERS)))]
	for stretch: Variant in c.get("open", []):
		if not stretch is Array or (stretch as Array).size() != 3 or not stretch[0] in CURTAIN_SIDES \
				or not OverlaySchema.finite_number(stretch[1]) or not OverlaySchema.finite_number(stretch[2]) or float(stretch[1]) >= float(stretch[2]):
			return "curtain open is not a list of [side, from, to]"
	if c.has("broken") and (not OverlaySchema.finite_number(c["broken"]) or float(c["broken"]) < 0.0 or float(c["broken"]) > 1.0):
		return "curtain broken is not a share from 0 to 1"
	for stair: Variant in c.get("stairs", []):
		if not stair is Array or (stair as Array).size() != 2 or not stair[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(stair[1]):
			return "curtain stairs is not a list of [side, at]"
	if c.has("gate") and not c["gate"] is bool:
		return "curtain gate is not true or false"
	var bare: Variant = c.get("bare", [])
	if not bare is Array:
		return "curtain bare is not a list of corners (ne, nw, se, sw) without a tower"
	for corner: Variant in bare:
		if not corner in CURTAIN_CORNERS or corner in (c.get("towers", []) as Array):
			return "curtain bare is not a list of corners (ne, nw, se, sw) without a tower"
	return ""


## Why a row's `ditch` is refused ("" when sound): {side: a side of the gem's own frame, or a list of them, width, depth: units over 0,
## optional gaps: [[side, from, to]] where a road crosses the dike}; the same rule as bake/socket_fit.py ditch_fault() (the bake digs it
## under the bed's level before the gem's front, ADR 0155).
static func ditch_fault(ditch: Variant) -> String:
	if not ditch is Dictionary:
		return "ditch is not {side, width, depth}"
	var side: Variant = (ditch as Dictionary).get("side")
	var sides: Array = side if side is Array else [side]
	if sides.is_empty() or sides.any(func(s: Variant) -> bool: return not s in CURTAIN_SIDES):
		return "ditch is not {side, width, depth}"
	for key: String in ["width", "depth"]:
		var v: Variant = (ditch as Dictionary).get(key)
		if not OverlaySchema.finite_number(v) or float(v) <= 0.0:
			return "ditch %s is not a number of units over 0" % key
	var gaps: Variant = (ditch as Dictionary).get("gaps", [])
	if not gaps is Array:
		return "ditch gaps is not a list of [side, from, to]"
	for gap: Variant in gaps:
		if not gap is Array or (gap as Array).size() != 3 or not gap[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(gap[1]) \
				or not OverlaySchema.finite_number(gap[2]):
			return "ditch gaps is not a list of [side, from, to]"
	return ""


static func _sorted(names: Array[String]) -> Array[String]:
	var out := names.duplicate()
	out.sort()
	return out


## Why a row's optional `bed_cells` is refused ("" when it has none or it is sound): the same rule as bake/bed_outline.py fault().
static func _bed_cells_fault(row: Dictionary) -> String:
	if not row.has("bed_cells"):
		return ""
	var given: Variant = row["bed_cells"]
	if not given is Array or (given as Array).is_empty():
		return "bed_cells is not a list of [x, y] cells"
	var held := {}
	for c: Variant in given:
		if not c is Array or (c as Array).size() != 2 or not OverlaySchema.finite_number(c[0]) or not OverlaySchema.finite_number(c[1]) \
				or float(c[0]) != floorf(float(c[0])) or float(c[1]) != floorf(float(c[1])):
			return "bed_cells is not a list of [x, y] cells"
		held[Vector2i(int(c[0]), int(c[1]))] = true
	var cells: Variant = row.get("cells")
	if not cells is Array or (cells as Array).is_empty() or not cells[0] is Array:
		return "bed_cells needs `cells` as a list of [x, y] cells"
	for c: Variant in cells:
		if not held.has(Vector2i(int(c[0]), int(c[1]))):
			return "bed_cells leaves out a cell of `cells`"
	return ""


static func hints_fault(row: Dictionary) -> String:
	var off: Variant = row.get("offset", [0, 0])
	if not off is Array or (off as Array).size() != 2 or not OverlaySchema.finite_number(off[0]) or not OverlaySchema.finite_number(off[1]):
		return "offset is not [east, north] in units"
	var outline := _bed_cells_fault(row)
	if outline != "":
		return outline
	if row.has("curtain"):
		var walls := curtain_fault(row["curtain"])
		if walls != "":
			return walls
	if row.has("ditch"):
		var dike := ditch_fault(row["ditch"])
		if dike != "":
			return dike
	var zones: Variant = row.get("keep_clear", [])
	if not zones is Array:
		return "keep_clear is not a list of [x0, y0, x1, y1]"
	for z: Variant in zones:
		if not z is Array or (z as Array).size() != 4:
			return "keep_clear is not a list of [x0, y0, x1, y1]"
		for v: Variant in z:
			if not OverlaySchema.finite_number(v):
				return "keep_clear is not a list of [x0, y0, x1, y1]"
	if row.has("lane_width") and (not OverlaySchema.finite_number(row["lane_width"]) or float(row["lane_width"]) <= 0.0):
		return "lane_width is not a width in units"
	var drop: Variant = row.get("drop", [])
	if not drop is Array:
		return "drop is not a list of pieces"
	for v: Variant in drop:
		if not v is String or str(v).is_empty():
			return "drop is not a list of pieces"
	var add: Variant = row.get("add", [])
	if not add is Array:
		return "add is not a list of parts"
	for p: Variant in add:
		if not _gem_part_ok(p):
			return "add is not a list of parts"
	return ""

## Whether a row's `plug` entry is sound (the same rule as bake/hand_layers.py gem_fault()): {door: a measured opening's name} or {bearing,
## at, width}, with an optional piece name and positive width and height.
static func plug_ok(plug: Variant) -> bool:
	if not plug is Dictionary:
		return false
	var p: Dictionary = plug
	var named: bool = p.get("door") is String and not str(p["door"]).is_empty()
	if not named and (not OverlaySchema.finite_number(p.get("bearing")) or not OverlaySchema.finite_number(p.get("width"))):
		return false
	for key: String in ["width", "height"]:
		if p.has(key) and (not OverlaySchema.finite_number(p[key]) or float(p[key]) <= 0.0):
			return false
	return not p.has("piece") or (p["piece"] is String and not str(p["piece"]).is_empty())
