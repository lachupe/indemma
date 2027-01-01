class_name GemSchema
extends RefCounted

const GEMS_LAYER: String = "res://data/overlays/gems_hand.json"
const SOCKET_KINDS: Array[String] = ["land", "floor", "surface", "span"]
const GEM_KINDS: Array[String] = ["room_model", "object_model", "surround", "instance_front", "miniature", "mural"]
const GEM_PLACES: Array[String] = ["on", "atop", "under", "away", "inside"]
const GEM_BASES: Array[String] = ["pad", "sunk", "set_in"]
const GEM_HEIGHT_CLASSES: Array[String] = ["building", "tower", "city", "camp", "prop", "rock", "hill"]
const GEM_NATURAL: Array[String] = ["rock", "hill"]
const GEM_REPLACES: Array[String] = ["sides", "props", "ceiling"]
const GEM_SHARE := Vector2(0.5, 1.0)
const EXIT_SIDES: Array[String] = ["N", "E", "S", "W", "top", "bottom"]
const EXIT_WAYS: Array[String] = ["gate", "door", "opening", "stair", "ramp", "hole", "climb"]
const EXIT_SIZES: Array[String] = ["small", "large", "cart", "great"]
const EXIT_LEAVES: Array[String] = ["none", "single", "double", "planks", "stone", "portcullis"]
const EXIT_DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const KIT_NAMES: Array[String] = ["orc-camp", "dunlending-village"]
const PART_CORNERS: Array[String] = ["ne", "nw", "se", "sw"]
const RISE_MOST: float = 2.4
const PART_NEAR: Array[String] = ["north", "east", "south", "west", "middle"]
const PART_ROLES: Array[String] = ["centre"]

static func gem_fault(value: Variant) -> String:
	if not value is Dictionary:
		return "not an object"
	var row: Dictionary = value
	if not row.get("socket") in SOCKET_KINDS:
		return "socket is not one of %s" % [", ".join(SOCKET_KINDS)]
	if not row.get("gem") in GEM_KINDS:
		return "gem is not one of %s" % [", ".join(GEM_KINDS)]
	if row.has("at") and not (row["at"] is Array and TypedRead.arr_of(row["at"]).size() == 2 and OverlaySchema.finite_number(row["at"][0])
			and OverlaySchema.finite_number(row["at"][1])):
		return "at is not [east, north] units from the room's middle"
	if row.has("piece") and (not row["piece"] is String or str(row["piece"]).is_empty()):
		return "piece is not a name"
	if row.has("over") and (row["socket"] != "floor" or not row["over"] is Array or TypedRead.arr_of(row["over"]).is_empty()
			or TypedRead.arr_of(row["over"]).any(func(v: Variant) -> bool: return not v is String or str(v).is_empty())):
		return "over is not a list of rooms a floor model may stand over"
	if row.has("past") and (not row.has("over") or not _cell_list_ok(row["past"])):
		return "past is not a list of the [east, north] cells without a room that a floor model with `over` reaches"
	if row.has("floor_of") and (row["socket"] != "floor" or not row["floor_of"] is Array or TypedRead.arr_of(row["floor_of"]).is_empty()
			or TypedRead.arr_of(row["floor_of"]).any(func(v: Variant) -> bool: return not v is String or not ":" in str(v))):
		return "floor_of is not a list of rooms whose whole floor a floor model is"
	if row.has("size") and not (row["size"] is String and row["size"] == "auto"):
		var size: Variant = row["size"]
		if not size is Array or TypedRead.arr_of(size).size() != 2:
			return "size is neither auto nor [width, depth] in units"
		for v: Variant in size:
			if not OverlaySchema.finite_number(v) or TypedRead.num_of(v) <= 0.0:
				return "size is neither auto nor [width, depth] in units"
	if not row.has("piece") and not row.has("size"):
		return "neither a piece nor a size"
	if str(row["gem"]) in ["room_model", "object_model", "surround"] and not row.has("piece"):
		return "a %s needs its piece" % [row["gem"]]
	if row.has("plan") and (not TypedRead.flag(row, "plan") or row.has("piece") or not TypedRead.arr_of(row.get("parts", [])).is_empty() or row.has("kit") or row.has("curtain")):
		return "plan is not true on a gem with no piece, parts, kit or curtain of its own"
	if not row.has("piece") and TypedRead.arr_of(row.get("parts", [])).is_empty() and not row.has("kit") and not row.has("plan"):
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
	if not also is Array or (not TypedRead.arr_of(also).is_empty() and not row.get("space") is String):
		return "also is not a list of spaces beside the row's space"
	for v: Variant in also:
		if not v is String or not ":" in str(v):
			return "also is not a list of spaces beside the row's space"
	var rooms: Variant = row.get("rooms")
	if not rooms is Dictionary or TypedRead.dict_of(rooms).is_empty():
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
	if not (scale is String and scale == "auto") and (not OverlaySchema.finite_number(scale) or TypedRead.num_of(scale) <= 0.0):
		return "scale is neither auto nor a number over 0"
	if row.has("level") and not row["level"] in ["highest", "lowest", "way"] and not OverlaySchema.finite_number(row["level"]):
		return "level is neither a number, highest, lowest nor way"
	if row.has("told") and (not OverlaySchema.finite_number(row["told"]) or TypedRead.num_of(row["told"]) <= 0.0):
		return "told is not a size in units"
	if row.has("kit") and not row["kit"] in KIT_NAMES:
		return "kit is not one of %s" % [", ".join(KIT_NAMES)]
	var hints_why: String = hints_fault(row)
	if not hints_why.is_empty():
		return hints_why
	var share: Variant = row.get("share", "auto")
	if not (share is String and share == "auto") and (not OverlaySchema.finite_number(share) or TypedRead.num_of(share) < GEM_SHARE.x or TypedRead.num_of(share) > GEM_SHARE.y):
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
	if row.has("enclosure") and (not row["enclosure"] is Dictionary or not TypedRead.dict_of(row["enclosure"]).get("kind") is String
			or str(row["enclosure"]["kind"]).is_empty()):
		return "enclosure is not {kind, ...}"
	if row.has("enclosure") and str(row["enclosure"]["kind"]) == "hedge" and not hedge_open_ok(TypedRead.dict_of(row["enclosure"]).get("open", [])):
		return "hedge open is not a list of [side, from, to]"
	var ring: Dictionary = TypedRead.dict(row, "enclosure")
	if ring.has("height") and (not OverlaySchema.finite_number(ring["height"]) or TypedRead.num(ring, "height") <= 0.0):
		return "enclosure height is not a number over 0"
	var parts: Variant = row.get("parts", [])
	if not parts is Array:
		return "parts is not a list"
	for n: int in TypedRead.arr_of(parts).size():
		var part: Variant = parts[n]
		if not _gem_part_ok(part):
			return "part %d is not {piece[, at [east, north], turn, scale, count, corner, near, role, rise]}" % n
	if row.has("settlement"):
		var settlement_why: String = settlement_fault(row)
		if not settlement_why.is_empty():
			return settlement_why
	if row.has("seen_only") and not _seen_only_ok(row):
		return "seen_only is not true or false on a row of away rooms with a number level and no exits or space"
	if row.has("exits"):
		var exits_why: String = exits_fault(row["exits"])
		if not exits_why.is_empty():
			return exits_why
	for field: String in ["reason", "author", "made"]:
		if str(row.get(field, "")).strip_edges().is_empty():
			return "no reason, author or made"
	return ""


static func _seen_only_ok(row: Dictionary) -> bool:
	if not row["seen_only"] is bool:
		return false
	if not TypedRead.flag(row, "seen_only"):
		return true
	for place: Variant in TypedRead.dict(row, "rooms").values():
		if place != "away":
			return false
	return not row.has("exits") and not row.has("space") and OverlaySchema.finite_number(row.get("level"))


static func settlement_fault(row: Dictionary) -> String:
	var enclosure: Dictionary = TypedRead.dict(row, "enclosure")
	if not row["settlement"] is bool or row.get("gem") != "instance_front" or not row.get("size") is Array or not OverlaySchema.finite_number(enclosure.get("inset")):
		return "settlement is not true or false on an instance_front with a size and an enclosure inset"
	if not TypedRead.flag(row, "settlement"):
		return ""
	var parts: Array = TypedRead.arr(row, "parts")
	for n: int in parts.size():
		if not TypedRead.dict_of(parts[n]).has("at"):
			return "part %d of the settlement has no at" % n
	return ""


static func exit_key(key: Variant) -> Array:
	if not key is String:
		return []
	var parts: PackedStringArray = str(key).split(" ")
	if parts.size() != 2 or parts[0].is_empty() or ":" in parts[0] or not parts[1] in EXIT_DIRECTIONS:
		return []
	return [parts[0], parts[1]]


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
		for field: String in ["main", "road"]:
			if e.has(field) and not e[field] is bool:
				return "exit %d: %s is not true or false" % [n, field]
		for field: String in ["at", "sill"]:
			if e.has(field) and not OverlaySchema.finite_number(e[field]):
				return "exit %d: %s is not a number" % [n, field]
		if seen.has(e["key"]):
			return "exit %d: key is a duplicate" % n
		seen[e["key"]] = true
		n += 1
	return ""


static func replaces_props(layout: MapLayout, id: String) -> bool:
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		return false
	var row: Dictionary = layout.ground.land.surface.socket_of(id)
	return not row.is_empty() and str(TypedRead.dict_of(row.get("rooms", {})).get(id, "")) in ["on", "atop"] and "props" in row.get("replaces", [])

static func hedge_open_ok(open: Variant) -> bool:
	if not open is Array:
		return false
	for span: Variant in open:
		if not span is Array or TypedRead.arr_of(span).size() != 3 or not span[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(span[1]) \
				or not OverlaySchema.finite_number(span[2]):
			return false
	return true


static func _whole(v: Variant) -> bool:
	return OverlaySchema.finite_number(v) and TypedRead.num_of(v) == floorf(TypedRead.num_of(v))


static func _gem_cells_ok(cells: Variant) -> bool:
	if not cells is Array or TypedRead.arr_of(cells).is_empty():
		return false
	var list: Array = cells
	if list.size() == 2 and _whole(list[0]) and _whole(list[1]):
		return TypedRead.num_of(list[0]) >= 1.0 and TypedRead.num_of(list[1]) >= 1.0
	return _cell_list_ok(list)


static func _cell_list_ok(value: Variant) -> bool:
	if not value is Array or TypedRead.arr_of(value).is_empty():
		return false
	for c: Variant in TypedRead.arr_of(value):
		if not c is Array or TypedRead.arr_of(c).size() != 2 or not _whole(c[0]) or not _whole(c[1]):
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
		if not at is Array or TypedRead.arr_of(at).size() != 2 or not OverlaySchema.finite_number(at[0]) or not OverlaySchema.finite_number(at[1]):
			return false
	if not OverlaySchema.finite_number(p.get("turn", 0.0)) or not OverlaySchema.finite_number(p.get("scale", 1.0)) or TypedRead.num_of(p.get("scale", 1.0)) <= 0.0:
		return false
	if not OverlaySchema.finite_number(p.get("rise", 0.0)) or TypedRead.num_of(p.get("rise", 0.0)) < 0.0 or TypedRead.num_of(p.get("rise", 0.0)) > RISE_MOST:
		return false
	if p.has("rise") and not p.has("at"):
		return false
	if p.has("over_water") and (not OverlaySchema.finite_number(p["over_water"]) or not p.has("at") or p.has("rise")):
		return false
	var count: Variant = p.get("count", 1)
	if not _whole(count) or TypedRead.num_of(count) < 1.0:
		return false
	return p.get("corner", "ne") in PART_CORNERS and p.get("near", "middle") in PART_NEAR and p.get("role", "centre") in PART_ROLES


const CURTAIN_KITS: Array[String] = ["grey-castle", "numenorean-ashlar"]
const CURTAIN_SIDES: Array[String] = ["north", "east", "south", "west"]
const CURTAIN_CORNERS: Array[String] = ["ne", "nw", "se", "sw"]


static func ring_fault(raw: Variant) -> String:
	var ring := TypedRead.dict_of(raw)
	var outline := TypedRead.arr(ring, "outline")
	if outline.size() < 4 or not outline.all(_point):
		return "curtain ring needs an outline of points"
	var turn := 0.0
	for i: int in outline.size():
		var a: Array = outline[i]
		var b: Array = outline[(i + 1) % outline.size()]
		if (TypedRead.num_of(a[0]) == TypedRead.num_of(b[0])) == (TypedRead.num_of(a[1]) == TypedRead.num_of(b[1])):
			return "curtain ring outline has a side off the axes"
		turn += TypedRead.num_of(a[0]) * TypedRead.num_of(b[1]) - TypedRead.num_of(b[0]) * TypedRead.num_of(a[1])
	if turn >= 0.0:
		return "curtain ring outline is not clockwise"
	for raw_tower: Variant in TypedRead.arr(ring, "towers"):
		var tower := TypedRead.arr_of(raw_tower)
		if tower.size() != 2 or not _whole(tower[0]) or TypedRead.int_val(tower[0]) < 0 or TypedRead.int_val(tower[0]) >= outline.size() or not tower[1] in CURTAIN_SIDES:
			return "curtain ring towers is not a list of [corner, side]"
	for raw_box: Variant in TypedRead.arr(ring, "closed"):
		var box := TypedRead.arr_of(raw_box)
		if box.size() != 4 or not box.all(func(v: Variant) -> bool: return OverlaySchema.finite_number(v)) \
				or TypedRead.num_of(box[0]) >= TypedRead.num_of(box[2]) or TypedRead.num_of(box[1]) >= TypedRead.num_of(box[3]):
			return "curtain ring closed is not a list of [west, south, east, north]"
	return ""


static func curtain_fault(spec: Variant) -> String:
	if not spec is Dictionary:
		return "curtain is not an object"
	var c: Dictionary = spec
	if not c.get("kit") in CURTAIN_KITS:
		return "curtain kit is not one of %s" % [", ".join(PackedStringArray(_sorted(CURTAIN_KITS)))]
	if c.has("ring"):
		var why := ring_fault(c["ring"])
		if not why.is_empty():
			return why
	for key: String in ["height", "tower_height", "gate_scale"]:
		if c.has(key) and (not OverlaySchema.finite_number(c[key]) or TypedRead.num_of(c[key]) <= 0.0):
			return "curtain %s is not a number over 0" % key
	for corner: Variant in c.get("towers", []):
		if not corner in CURTAIN_CORNERS:
			return "curtain towers are not among %s" % [", ".join(PackedStringArray(_sorted(CURTAIN_CORNERS)))]
	for stretch: Variant in c.get("open", []):
		if not stretch is Array or TypedRead.arr_of(stretch).size() != 3 or not stretch[0] in CURTAIN_SIDES \
				or not OverlaySchema.finite_number(stretch[1]) or not OverlaySchema.finite_number(stretch[2]) or TypedRead.num_of(stretch[1]) >= TypedRead.num_of(stretch[2]):
			return "curtain open is not a list of [side, from, to]"
	if c.has("broken") and (not OverlaySchema.finite_number(c["broken"]) or TypedRead.num_of(c["broken"]) < 0.0 or TypedRead.num_of(c["broken"]) > 1.0):
		return "curtain broken is not a share from 0 to 1"
	for stair: Variant in c.get("stairs", []):
		if not stair is Array or TypedRead.arr_of(stair).size() != 2 or not stair[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(stair[1]):
			return "curtain stairs is not a list of [side, at]"
	if c.has("gate") and not c["gate"] is bool:
		return "curtain gate is not true or false"
	var bare: Variant = c.get("bare", [])
	if not bare is Array:
		return "curtain bare is not a list of corners (ne, nw, se, sw) without a tower"
	for corner: Variant in bare:
		if not corner in CURTAIN_CORNERS or corner in TypedRead.arr_of(c.get("towers", [])):
			return "curtain bare is not a list of corners (ne, nw, se, sw) without a tower"
	return ""


static func ditch_fault(ditch: Variant) -> String:
	if not ditch is Dictionary:
		return "ditch is not {side, width, depth}"
	var stated: bool = TypedRead.dict_of(ditch).has("side")
	var side: Variant = TypedRead.dict_of(ditch).get("side")
	var sides: Array = side if side is Array else [side]
	if stated and (sides.is_empty() or sides.any(func(s: Variant) -> bool: return not s in CURTAIN_SIDES)):
		return "ditch is not {side, width, depth}"
	for key: String in ["width", "depth"]:
		var v: Variant = TypedRead.dict_of(ditch).get(key)
		if not OverlaySchema.finite_number(v) or TypedRead.num_of(v) <= 0.0:
			return "ditch %s is not a number of units over 0" % key
	var gaps: Variant = TypedRead.dict_of(ditch).get("gaps", [])
	if not gaps is Array:
		return "ditch gaps is not a list of [side, from, to]"
	for gap: Variant in gaps:
		if not gap is Array or TypedRead.arr_of(gap).size() != 3 or not gap[0] in CURTAIN_SIDES or not OverlaySchema.finite_number(gap[1]) \
				or not OverlaySchema.finite_number(gap[2]):
			return "ditch gaps is not a list of [side, from, to]"
	return ""


static func _sorted(names: Array[String]) -> Array[String]:
	var out := names.duplicate()
	out.sort()
	return out


static func _bed_cells_fault(row: Dictionary) -> String:
	if not row.has("bed_cells"):
		return ""
	var given: Variant = row["bed_cells"]
	if not given is Array or TypedRead.arr_of(given).is_empty():
		return "bed_cells is not a list of [x, y] cells"
	var held := {}
	for c: Variant in given:
		if not c is Array or TypedRead.arr_of(c).size() != 2 or not OverlaySchema.finite_number(c[0]) or not OverlaySchema.finite_number(c[1]) \
				or TypedRead.num_of(c[0]) != floorf(TypedRead.num_of(c[0])) or TypedRead.num_of(c[1]) != floorf(TypedRead.num_of(c[1])):
			return "bed_cells is not a list of [x, y] cells"
		held[Vector2i(TypedRead.int_val(c[0]), TypedRead.int_val(c[1]))] = true
	var cells: Variant = row.get("cells")
	if not cells is Array or TypedRead.arr_of(cells).is_empty() or not cells[0] is Array:
		return "bed_cells needs `cells` as a list of [x, y] cells"
	for c: Variant in cells:
		if not held.has(Vector2i(TypedRead.int_val(c[0]), TypedRead.int_val(c[1]))):
			return "bed_cells leaves out a cell of `cells`"
	return ""


static func _point(v: Variant) -> bool:
	return v is Array and TypedRead.arr_of(v).size() == 2 and OverlaySchema.finite_number(v[0]) and OverlaySchema.finite_number(v[1])


static func _waterway_fault(row: Dictionary) -> String:
	var spec := TypedRead.dict(row, "waterway")
	if not OverlaySchema.finite_number(spec.get("width")) or TypedRead.num(spec, "width") <= 0.0 or row.get("turn", 0) != 0:
		return "waterway needs a positive width and unturned bed"
	for key: String in ["inlet", "outlet"]:
		if not spec.get(key) is String or str(spec[key]).is_empty():
			return "waterway needs two ends"
	var path := TypedRead.arr(spec, "path")
	if path.size() < 4:
		return "invalid waterway path"
	for i: int in path.size():
		if not _point(path[i]) or (i > 0 and path[i] == path[i - 1]):
			return "invalid waterway path"
	var openings := TypedRead.arr(spec, "openings")
	if openings.size() < 2:
		return "waterway needs two openings"
	var last := 0
	for raw: Variant in openings:
		if not raw is Dictionary:
			return "waterway needs two openings"
		var opening: Dictionary = raw
		if not _whole(opening.get("vertex")):
			return "invalid waterway opening positions"
		var vertex := TypedRead.int_val(opening["vertex"])
		if vertex <= last or vertex >= path.size() - 1:
			return "invalid waterway opening positions"
		last = vertex
		if not opening.get("side") in CURTAIN_SIDES or not OverlaySchema.finite_number(opening.get("crown")) or TypedRead.num(opening, "crown") <= 0.0:
			return "waterway opening needs a side and a crown"
		if opening.has("portal") and (not opening["portal"] is String or str(opening["portal"]).is_empty()):
			return "waterway opening portal is not a room"
	return ""


static func hints_fault(row: Dictionary) -> String:
	if row.has("waterway"):
		var issue := _waterway_fault(row)
		if not issue.is_empty():
			return issue
	var off: Variant = row.get("offset", [0, 0])
	if not off is Array or TypedRead.arr_of(off).size() != 2 or not OverlaySchema.finite_number(off[0]) or not OverlaySchema.finite_number(off[1]):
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
		if not z is Array or TypedRead.arr_of(z).size() != 4:
			return "keep_clear is not a list of [x0, y0, x1, y1]"
		for v: Variant in z:
			if not OverlaySchema.finite_number(v):
				return "keep_clear is not a list of [x0, y0, x1, y1]"
	if row.has("lane_width") and (not OverlaySchema.finite_number(row["lane_width"]) or TypedRead.num_of(row["lane_width"]) <= 0.0):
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

static func plug_ok(plug: Variant) -> bool:
	if not plug is Dictionary:
		return false
	var p: Dictionary = plug
	var named: bool = p.get("door") is String and not str(p["door"]).is_empty()
	if not named and (not OverlaySchema.finite_number(p.get("bearing")) or not OverlaySchema.finite_number(p.get("width"))):
		return false
	for key: String in ["width", "height"]:
		if p.has(key) and (not OverlaySchema.finite_number(p[key]) or TypedRead.num_of(p[key]) <= 0.0):
			return false
	return not p.has("piece") or (p["piece"] is String and not str(p["piece"]).is_empty())
