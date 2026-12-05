class_name KitFace
extends RefCounted

const MapElevation = preload("res://bake/ground/map_elevation.gd")

const PARAPET_LOW: float = 1.6
const CREST_LOW: float = 1.2

static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, narrowed: bool = false) -> Dictionary:
	if id.is_empty() or side < 0 or side >= Grid.SIDES.size() or not catalogue.rooms.has(id):
		return {}
	var layout: MapLayout = catalogue.layout
	if RoomFacts.stands_aloft(catalogue, overlay, id) or (layout != null and layout.rooms.has(id) and layout.fall_cell(id)):
		return {}
	if layout != null and layout.rooms.has(id) and FoundFamily.natural(layout.family_of(layout.space_of(id))):
		return {}
	var beside: Array = layout.beside(id, side)
	for other: Variant in beside:
		if MapElevation.eased_between(layout, id, str(other)) and way_between(catalogue, id, str(other), side):
			return {}
	var said: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
	var kind: String = str(said.get("kind", "none"))
	if kind == "none" and not narrowed:
		return {}
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var town_wall: bool = kind == "stone" and bool(said.get("town_side", false))
	var roofed_here: bool = roofed_side(catalogue, overlay, id, beside)
	var built: bool = roofed_here or town_wall
	var cause: String = "cave"
	var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side, beside)
	if family.is_empty() or not CaveRule.available(family):
		family = str(patch.get("masonry", CaveRule.default_family(terrain)))
		if not (kind == "stone" or kind == "rock" and MapPresentation.is_indoor(catalogue, overlay, id)) or not CaveRule.available(family):
			return {}
		cause = "building" if built else "stone"
	var wears: Dictionary = room_kit(catalogue, overlay, id, patch, family)
	var roofed: bool = bool(wears["roofed"])
	if cause == "cave" and layout.frame_of(id) == MapLayout.WORLD:
		return {}
	var kit: String = str(wears["kit"])
	var look: String = str(wears["look"])
	var stated: String = str(wears["walls"])
	var materials: Variant = patch.get("materials")
	var tint: Color = MaterialRule.wall_tint(materials, PlacePeople.read_culture(catalogue, id))
	var face: Dictionary = {"cause": cause, "family": family, "hewn": bool(patch.get("hewn", false)),
		"plain": kit.is_empty() and look.is_empty() and tint == Color.WHITE, "built": built, "kit": kit, "roofed": roofed, "look": look,
		"tint": rgb(tint), "palette": str(patch.get("palette", "")), "saturation": float(patch.get("saturation", -1.0))}
	if town_wall and not roofed_here and cause == "building":
		face["town"] = true
	if not stated.is_empty():
		face["walls"] = stated
	if not str(wears["culture"]).is_empty():
		face["culture"] = str(wears["culture"])
	if kind == "stone":
		if MapPresentation.earth_wall_top(catalogue, overlay, id, layout):
			face["low"] = CREST_LOW
		elif MapPresentation.wall_top(catalogue, overlay, id, layout) or (town_wall and not roofed_here and open_place_side(catalogue, overlay, id, beside)):
			face["low"] = PARAPET_LOW
	return face

static func open_place_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, beside: Array) -> bool:
	if Settlements.open_place(catalogue, overlay, id):
		return true
	for other: Variant in beside:
		if Settlements.open_place(catalogue, overlay, str(other)):
			return true
	return false

static func way_between(catalogue: MapCatalogue, id: String, other: String, side: int) -> bool:
	return catalogue.exits_of(id).has(Grid.SIDES[side]) or catalogue.exits_of(other).has(Grid.SIDES[(side + 2) % 4])

static func roofed_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, beside: Array) -> bool:
	if Settlements.walled_building(catalogue, overlay, id):
		return true
	for other: Variant in beside:
		if catalogue.rooms.has(str(other)) and Settlements.walled_building(catalogue, overlay, str(other)):
			return true
	return false

static func room_kit(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary, family: String) -> Dictionary:
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var roofed: bool = WallKitRule.roofed(terrain, patch) or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN
	var kit: String = str(patch.get("wall_kit", ""))
	if roofed:
		kit = WallKitRule.under_roof(kit)
	var materials: Variant = patch.get("materials")
	var look: String = MaterialRule.wall_look(materials)
	var stated: String = ""
	if family == "worked" and kit.is_empty() and look.is_empty():
		var layout: MapLayout = catalogue.layout
		if layout != null and layout.rooms.has(id):
			stated = str((layout.space(layout.space_of(id)).get("entry", {}) as Dictionary).get("walls", ""))
		var indoor: Array[String] = WallKitRule.built_of(PlacePeople.kit_culture(catalogue, id), roofed, stated)
		kit = indoor[0]
		look = indoor[1]
	return {"kit": kit, "look": look, "roofed": roofed, "walls": stated, "culture": PlacePeople.kit_culture(catalogue, id)}

static func annotate(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> void:
	if not str(record.get("kind", "")) in WALLED_KINDS:
		return
	var narrowing: bool = narrows(catalogue, record)
	if outdoors(catalogue, overlay, str(record.get("a", ""))):
		record["outdoors_a"] = true
	var ids: Array = [str(record.get("a", "")), str(record.get("b", ""))]
	if catalogue.rooms.has(ids[0]) and catalogue.rooms.has(ids[1]) and MapElevation.eased_between(catalogue.layout, ids[0], ids[1]) \
			and str(record.get("kind", "")) != EdgeWay.CLOSED and str(record.get("kind", "")) != EdgeWay.VOID:
		record["eased"] = true
	for face: String in ["a", "b"]:
		var facts: Dictionary = of(catalogue, overlay, str(record.get(face, "")), Grid.SIDES.find(str(record.get("dir_" + face, ""))), narrowing)
		if not facts.is_empty():
			record["kit_" + face] = facts
	var a: Dictionary = record.get("kit_a", {})
	var b: Dictionary = record.get("kit_b", {})
	if a.is_empty() and b.is_empty():
		return
	if not a.is_empty() and not b.is_empty():
		var a_kit: String = across_kit(a, b)
		var b_kit: String = across_kit(b, a)
		if not a_kit.is_empty():
			a["kit"] = a_kit
			a["plain"] = false
			a["kit_by"] = "across"
		if not b_kit.is_empty():
			b["kit"] = b_kit
			b["plain"] = false
			b["kit_by"] = "across"
	if not a.is_empty():
		a["face_kit"] = WallKitRule.face_kit(str(a["kit"]), bool(b.get("roofed", false)))
		a["pack"] = face_pack(a)
	if not b.is_empty():
		b["face_kit"] = WallKitRule.face_kit(str(b["kit"]), bool(a.get("roofed", false)))
		b["pack"] = face_pack(b)
	if str(record.get("b", "")).is_empty() and not a.is_empty() and (not str(a["kit"]).is_empty() or bool(a["roofed"])):
		record["outside_kit"] = WallKitRule.outside_kit(str(a["kit"]))
		record["outside_bare"] = WallKitRule.bare_outside(str(a["kit"]))
	record["side_kit"] = WallKitRule.side_kit(str(a.get("kit", "")), bool(a.get("roofed", false)), str(b.get("kit", "")), bool(b.get("roofed", false)))
	if str(record.get("kind", "")) != EdgeWay.CLOSED and str(record.get("kind", "")) != EdgeWay.VOID:
		record["doorway"] = doorway(record.merged({"narrows": narrowing}, true))
	elif void_way(record):
		record["doorway"] = doorway(record.merged({"kind": EdgeWay.OPENING, "narrows": narrowing}, true))
	record["climb_doorway"] = climb_doorway(record)

static func void_way(record: Dictionary) -> bool:
	return str(record.get("kind", "")) == EdgeWay.VOID and str(record.get("b", "")).is_empty() and bool(record.get("exit_a", false))

static func climb_doorway(record: Dictionary) -> Dictionary:
	if record.get("kit_a", {}).is_empty() and record.get("kit_b", {}).is_empty():
		return {}
	return doorway(record.merged({"kind": EdgeWay.OPENING, "narrows": true, "door": {}, "doorway_prop": {}}, true))

static func mouth_piece(family: String) -> String:
	return "gate_rock" if ResourceLoader.exists(CaveRule.ROOT % [str(CaveRule.FAMILIES.get(family, CaveRule.FAMILIES[CaveRule.DEFAULT_FAMILY])), WAY_FILES["gate_rock"]]) else "gate"

static func across_kit(face: Dictionary, other: Dictionary) -> String:
	var theirs: String = str(other.get("kit", ""))
	if not str(face.get("kit", "")).is_empty() or not str(face.get("look", "")).is_empty() or theirs.is_empty():
		return ""
	if WallKitRule.base(theirs) != str(face.get("family", "")):
		return ""
	return WallKitRule.under_roof(theirs) if bool(face.get("roofed", false)) else theirs

static func outdoors(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return not id.is_empty() and catalogue.rooms.has(id) and str(catalogue.field(id, "terrain", "")) == "INDOORS" \
		and not Settlements.walled_building(catalogue, overlay, id)

static func narrows(catalogue: MapCatalogue, record: Dictionary) -> bool:
	if not str(record.get("kind", "")) in [EdgeWay.OPEN, EdgeWay.OPENING] or not catalogue.rooms.has(str(record.get("a", ""))) \
			or not catalogue.rooms.has(str(record.get("b", ""))):
		return false
	var terrains: Array = [str(catalogue.field(str(record["a"]), "terrain", "")), str(catalogue.field(str(record["b"]), "terrain", ""))]
	terrains.sort()
	return terrains == ["CAVERN", "TUNNEL"]

const WALLED_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.OPEN, EdgeWay.DRAWN]

const WAY_FILES: Dictionary = {"gate": "gate", "gate_open": "gate-open", "gate_rock": "gate-rock"}

static func doorway(record: Dictionary) -> Dictionary:
	var faces: Array = [record.get("kit_a", {}), record.get("kit_b", {})]
	var family: String = ""
	for cause: String in ["cave", "building", "stone"]:
		for face: Variant in faces:
			if family.is_empty() and not (face as Dictionary).is_empty() and str((face as Dictionary).get("cause", "")) == cause:
				family = str((face as Dictionary)["family"])
	var door: Dictionary = record.get("door", {}) if record.get("door", {}) is Dictionary else {}
	var mouth: bool = bool(record.get("narrows", false))
	for closure: String in ["closure_a", "closure_b"]:
		mouth = mouth or bool((record.get(closure, {}) as Dictionary).get("mouth", false))
	var made: String = str(door.get("family", ""))
	if made.is_empty() and str(door.get("look", "")) in ["cloth", "barred"]:
		made = str(door["look"])
	var wall: bool = made in ["wall", "furniture", "cloth"] or made == "rock" and MapPresentation.door_wall(str(door.get("named", ""))) \
		or MapPresentation.seamless_door({"door_flags": door.get("flags", [])})
	var arch: Dictionary = way_piece(record, family, "gate")
	var open_arch: Dictionary = way_piece(record, family, "gate_open")
	var piece: String = ""
	if door.is_empty() and doorway_prop_stands(record):
		pass
	elif mouth:
		piece = mouth_piece(family)
	elif not door.is_empty() and not wall:
		piece = "gate"
	elif bool(open_arch["own"]):
		if str((record.get("arch", {}) as Dictionary).get("kind", "")) == "elven_open":
			piece = "gate_open"
	elif door.is_empty() and not str(arch["file"]).is_empty():
		var kind: String = str(record.get("kind", ""))
		var stone: bool = false
		for closure: String in ["closure_a", "closure_b"]:
			stone = stone or str((record.get(closure, {}) as Dictionary).get("kind", "")) == "stone"
		if bool(arch["own"]) and kind in [EdgeWay.OPENING, EdgeWay.DRAWN, EdgeWay.OPEN] or kind == EdgeWay.OPEN and stone:
			piece = "gate"
	if piece.is_empty():
		var whose: String = str(arch["kit"]) if not str(arch["kit"]).is_empty() else str(record.get("side_kit", ""))
		return {"piece": "", "file": "", "family": family, "kit": whose, "arch": str(arch["file"])}
	var stands: Dictionary = way_piece(record, family, piece)
	if str(stands["file"]).is_empty():
		return {"piece": "", "file": "", "family": family, "kit": "", "arch": ""}
	var named: String = "client" if piece == "gate" and not mouth and bool(open_arch["own"]) and not WallKitRule.hangs_leaf(str(open_arch["kit"])) else piece
	var file: String = str(stands["file"])
	if bool(stands["own"]):
		var varied: String = WallKitRule.variant(str(stands["kit"]), str(stands["piece"]), str(record.get("key", "")))
		if not varied.is_empty() and varied != WallKitRule.PLAIN:
			file = (WallKitRule.ROOT % varied).trim_prefix("res://assets/").trim_suffix(".glb")
	return {"piece": named, "file": file, "family": family, "kit": str(stands["kit"]), "arch": str(arch["file"]),
		"of": str(stands["piece"]), "opening": WayOpening.of(file), "drawn": WayOpening.drawn_file(file)}

static func doorway_problems(records: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for record: Variant in records:
		var doorway: Variant = (record as Dictionary).get("doorway") if record is Dictionary else null
		if not doorway is Dictionary or str((doorway as Dictionary).get("file", "")).is_empty():
			continue
		var opening: Variant = (doorway as Dictionary).get("opening")
		if not opening is Dictionary or (opening as Dictionary).is_empty():
			found.append("%s: doorway piece %s has no measured opening (data/doorway_openings.json: run tools/doorway_openings.py; FIX.922)"
				% [str((record as Dictionary).get("key", "")), str((doorway as Dictionary)["file"])])
	return found

static func doorway_prop_stands(record: Dictionary) -> bool:
	var prop: Dictionary = record.get("doorway_prop", {}) if record.get("doorway_prop") is Dictionary else {}
	return not prop.is_empty() and not bool(prop.get("dropped", false))

static func way_piece(record: Dictionary, family: String, piece: String) -> Dictionary:
	var faces: Array = [record.get("kit_a", {}), record.get("kit_b", {})]
	var kits: Array[String] = [str(record.get("side_kit", ""))]
	for face: Variant in faces:
		kits.append(str((face as Dictionary).get("kit", "")))
	for wanted: String in ([piece, "gate"] if piece == "gate_rock" else [piece]):
		for kit: String in kits:
			if not kit.is_empty() and WallKitRule.base(kit) == family and WallKitRule.has_piece(kit, wanted):
				return {"file": WallKitRule.path_of(kit, wanted).trim_prefix("res://assets/").trim_suffix(".glb"), "kit": kit, "own": true, "piece": wanted}
	if piece == "gate_open":
		return {"file": "", "kit": "", "own": false, "piece": piece}
	if piece == "gate":
		for face: Dictionary in by_cause(faces):
			if not str(face.get("look", "")).is_empty():
				return {"file": "look/%s/gate" % str(face["look"]), "kit": "", "own": false, "piece": piece}
	var packs: Array[String] = [CaveRule.FAMILIES["natural"] if family == "natural" else ""]
	for face: Variant in faces:
		packs.append(face_pack(face as Dictionary))
	var pack: String = CaveRule.FAMILIES["natural"] if CaveRule.FAMILIES["natural"] in packs \
		else CaveRule.FAMILIES["worked"] if CaveRule.FAMILIES["worked"] in packs else ""
	if pack.is_empty() or not ResourceLoader.exists(CaveRule.ROOT % [pack, WAY_FILES[piece]]):
		return {"file": "", "kit": "", "own": false, "piece": piece}
	return {"file": "%s/%s" % [pack, WAY_FILES[piece]], "kit": "", "own": false, "piece": piece}

static func by_cause(faces: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cause: String in ["cave", "building", ""]:
		for face: Variant in faces:
			var facts: Dictionary = face
			if not facts.is_empty() and not out.has(facts) and (cause.is_empty() or str(facts.get("cause", "")) == cause):
				out.append(facts)
	return out

static func face_pack(face: Dictionary) -> String:
	if face.is_empty():
		return ""
	if str(face.get("family", "")) == "natural" or WallKitRule.base(str(face.get("kit", ""))) == "natural":
		return str(CaveRule.FAMILIES["natural"])
	if str(face.get("walls", "")) == "dungeon":
		return str(CaveRule.FAMILIES["worked"])
	return ""

static func table() -> Dictionary:
	var out: Dictionary = {}
	for kit: String in WallKitRule.KITS:
		var row: Dictionary = WallKitRule.KITS[kit]
		var files: Dictionary = {}
		var variants: Dictionary = {}
		for piece: String in ["wall", "wall_half", "wall_detail", "corner", "gate", "gate_open"]:
			if WallKitRule.has_piece(kit, piece):
				files[piece] = str((row["files"] as Dictionary)[piece])
			if not WallKitRule.variants_of(kit, piece).is_empty():
				variants[piece] = WallKitRule.variants_of(kit, piece)
		var whole: Array[String] = []
		for piece: String in files:
			if WallKitRule.whole_file(str(files[piece])):
				whole.append(piece)
		out[kit] = {"base": WallKitRule.base(kit), "files": files, "variants": variants, "whole": whole,
			"share": float(row.get("detail_share", WallKitRule.VARIED_SHARE)) / WallKitRule.VARIED_SHARE,
			"own": rgb(WallKitRule.tint_of(kit)) if WallKitRule.own_colour(kit) else null}
	return out

static func rgb(colour: Color) -> Array:
	return [snappedf(colour.r, 0.001), snappedf(colour.g, 0.001), snappedf(colour.b, 0.001)]
