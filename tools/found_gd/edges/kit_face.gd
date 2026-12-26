class_name KitFace
extends RefCounted

const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

const PARAPET_LOW: float = 1.6
const CREST_LOW: float = 1.2
const WIDENED: PackedStringArray = ["gate", "gate_open"]

static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, narrowed: bool = false, walled_arch: bool = false) -> Dictionary:
	if id.is_empty() or side < 0 or side >= Grid.SIDES.size() or not catalogue.room_table.has(id):
		return {}
	var layout: MapLayout = catalogue.layout
	if RoomFacts.stands_aloft(catalogue, overlay, id) or (layout != null and layout.room_table.has(id) and layout.fall_cell(id)):
		return {}
	if layout != null and layout.room_table.has(id) and FoundFamily.natural(layout.family_of(layout.space_of(id))):
		return {}
	var beside: Array = layout.beside(id, side)
	for other: Variant in beside:
		if ElevationRead.eased_between(layout, id, str(other)) and way_between(catalogue, id, str(other), side):
			return {}
	var said: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
	var kind: String = str(said.get("kind", "none"))
	if kind == "none" and not narrowed and not walled_arch:
		return {}
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var town_wall: bool = kind == "stone" and bool(said.get("town_side", false))
	var roofed_here: bool = roofed_side(catalogue, overlay, id, beside)
	var built: bool = roofed_here or town_wall
	var cause: String = "cave"
	var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side, beside)
	if family.is_empty() or not WallKits.available(family):
		family = CaveRule.masonry_of(catalogue, overlay, id, patch)
		if not (kind == "stone" or kind == "rock" and MapPresentation.is_indoor(catalogue, overlay, id) or walled_arch and (built or MapPresentation.is_indoor(catalogue, overlay, id))) or not WallKits.available(family):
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
	var tint: Color = MaterialRule.wall_tint(materials, CaveRule.read_culture(catalogue, overlay, id))
	var face: Dictionary = {"cause": cause, "family": family, "hewn": bool(patch.get("hewn", false)),
		"plain": kit.is_empty() and look.is_empty() and tint == Color.WHITE, "built": built, "kit": kit, "roofed": roofed, "look": look,
		"tint": rgb(tint), "palette": str(patch.get("palette", "")), "saturation": float(patch.get("saturation", -1.0))}
	if town_wall and not roofed_here and cause == "building":
		face["town"] = true
	if bool(wears["fallback"]):
		face["fallback"] = true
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
		if catalogue.room_table.has(str(other)) and Settlements.walled_building(catalogue, overlay, str(other)):
			return true
	return false

static func room_kit(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary, family: String) -> Dictionary:
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var roofed: bool = WallKitRule.roofed(terrain, patch) or SkyRule.on(catalogue, overlay).look_sky(id) != SkyRule.OPEN
	var kit: String = str(patch.get("wall_kit", ""))
	if roofed:
		kit = WallKits.under_roof(kit)
	var materials: Variant = patch.get("materials")
	var look: String = MaterialRule.wall_look(materials)
	var stated: String = ""
	var fallback: bool = family == "worked" and kit.is_empty() and look.is_empty()
	if fallback:
		var layout: MapLayout = catalogue.layout
		if layout != null and layout.room_table.has(id):
			stated = str((layout.space(layout.space_of(id)).get("entry", {}) as Dictionary).get("walls", ""))
		var under: bool = SkyRule.on(catalogue, overlay).look_sky(id) == SkyRule.UNDERGROUND
		var how: Variant = (materials as Dictionary).get("how", {}) if materials is Dictionary else {}
		var said_walls: bool = how is Dictionary and str((how as Dictionary).get("walls", "")) in MaterialRule.OWN_WORDS \
				and not str((materials as Dictionary).get("walls", "")).is_empty()
		var stone: bool = said_walls or (not under and stone_place(catalogue, overlay, id))
		var indoor: Array[String] = WallKitRule.built_of(CaveRule.kit_culture(catalogue, overlay, id), roofed, stated, under, stone)
		kit = indoor[0]
		look = indoor[1]
	return {"kit": kit, "look": look, "roofed": roofed, "walls": stated, "culture": CaveRule.kit_culture(catalogue, overlay, id), "fallback": fallback}

static func stone_place(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout == null or not layout.room_table.has(id):
		return false
	var members: Array = layout.space(layout.space_of(id)).get("members", [])
	var stone: int = 0
	for member: Variant in members:
		var materials: Variant = overlay.resolve(catalogue, str(member)).get("materials")
		if materials is Dictionary and str((materials as Dictionary).get("roof", "")) == "stone":
			stone += 1
	return 2 * stone > members.size()

static func annotate(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> void:
	if not str(record.get("kind", "")) in WALLED_KINDS:
		return
	var narrowing: bool = narrows(catalogue, record)
	if outdoors(catalogue, overlay, str(record.get("a", ""))):
		record["outdoors_a"] = true
	var ids: Array = [str(record.get("a", "")), str(record.get("b", ""))]
	if catalogue.room_table.has(ids[0]) and catalogue.room_table.has(ids[1]) and ElevationRead.eased_between(catalogue.layout, ids[0], ids[1]) \
			and str(record.get("kind", "")) != EdgeWay.CLOSED and str(record.get("kind", "")) != EdgeWay.VOID:
		record["eased"] = true
	var walled_arch: bool = arch_way(record)
	for face: String in ["a", "b"]:
		var facts: Dictionary = of(catalogue, overlay, str(record.get(face, "")), Grid.SIDES.find(str(record.get("dir_" + face, ""))), narrowing, walled_arch)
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
		a["face_kit"] = WallKits.face_kit(str(a["kit"]), bool(b.get("roofed", false)))
		a["pack"] = face_pack(a)
	if not b.is_empty():
		b["face_kit"] = WallKits.face_kit(str(b["kit"]), bool(a.get("roofed", false)))
		b["pack"] = face_pack(b)
	if str(record.get("b", "")).is_empty() and not a.is_empty() and (not str(a["kit"]).is_empty() or bool(a["roofed"])):
		record["outside_kit"] = WallKits.outside_kit(str(a["kit"]))
		record["outside_bare"] = WallKits.bare_outside(str(a["kit"]))
	record["side_kit"] = WallKits.side_kit(str(a.get("kit", "")), bool(a.get("roofed", false)), str(b.get("kit", "")), bool(b.get("roofed", false)))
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
	return "gate_rock" if ResourceLoader.exists(WallKits.CAVE_ROOT % [str(WallKits.packs().get(family, WallKits.packs()[WallKits.DEFAULT_FAMILY])), WallKits.way_files()["gate_rock"]]) else "gate"

static func across_kit(face: Dictionary, other: Dictionary) -> String:
	var theirs: String = str(other.get("kit", ""))
	if not str(face.get("kit", "")).is_empty() or not str(face.get("look", "")).is_empty() or theirs.is_empty():
		return ""
	if WallKits.base(theirs) != str(face.get("family", "")):
		return ""
	return WallKits.under_roof(theirs) if bool(face.get("roofed", false)) else theirs

static func outdoors(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return not id.is_empty() and catalogue.room_table.has(id) and str(catalogue.field(id, "terrain", "")) == "INDOORS" \
		and not Settlements.walled_building(catalogue, overlay, id)

static func narrows(catalogue: MapCatalogue, record: Dictionary) -> bool:
	if not str(record.get("kind", "")) in [EdgeWay.OPEN, EdgeWay.OPENING] or not catalogue.room_table.has(str(record.get("a", ""))) \
			or not catalogue.room_table.has(str(record.get("b", ""))):
		return false
	var terrains: Array = [str(catalogue.field(str(record["a"]), "terrain", "")), str(catalogue.field(str(record["b"]), "terrain", ""))]
	terrains.sort()
	return terrains == ["CAVERN", "TUNNEL"]

const WALLED_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.OPEN, EdgeWay.DRAWN]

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
	if door.is_empty() and client_arch(record):
		pass
	elif mouth:
		piece = mouth_piece(family)
	elif not door.is_empty() and not wall:
		piece = "gate"
	elif bool(open_arch["own"]):
		if str((record.get("arch", {}) as Dictionary).get("kind", "")) == "elven_open" or doorway_prop_stands(record):
			piece = "gate_open"
	elif door.is_empty() and not str(arch["file"]).is_empty():
		var kind: String = str(record.get("kind", ""))
		var stone: bool = false
		for closure: String in ["closure_a", "closure_b"]:
			stone = stone or str((record.get(closure, {}) as Dictionary).get("kind", "")) == "stone"
		if bool(arch["own"]) and kind in [EdgeWay.OPENING, EdgeWay.DRAWN, EdgeWay.OPEN] or kind == EdgeWay.OPEN and stone \
				or doorway_prop_stands(record) and kind in [EdgeWay.OPENING, EdgeWay.DRAWN, EdgeWay.OPEN]:
			piece = "gate"
	if piece.is_empty():
		var whose: String = str(arch["kit"]) if not str(arch["kit"]).is_empty() else str(record.get("side_kit", ""))
		return {"piece": "", "file": "", "family": family, "kit": whose, "arch": str(arch["file"])}
	var stands: Dictionary = way_piece(record, family, piece)
	if str(stands["file"]).is_empty():
		return {"piece": "", "file": "", "family": family, "kit": "", "arch": ""}
	var named: String = "client" if piece == "gate" and not mouth and bool(open_arch["own"]) and not WallKits.hangs_leaf(str(open_arch["kit"])) else piece
	var file: String = str(stands["file"])
	if bool(stands["own"]):
		var varied: String = WallKits.variant(str(stands["kit"]), str(stands["piece"]), str(record.get("key", "")))
		if not varied.is_empty() and varied != WallKits.PLAIN:
			file = WallKits.kit_path(varied).trim_prefix("res://assets/").trim_suffix(".glb")
	return {"piece": named, "file": file, "family": family, "kit": str(stands["kit"]), "arch": str(arch["file"]),
		"of": str(stands["piece"]), "opening": DoorwayOpenings.of(file), "drawn": DoorwayOpenings.drawn_file(file)}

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

const CLIENT_ARCHES: PackedStringArray = ["ruin", "timber", "growth"]

static func doorway_prop_stands(record: Dictionary) -> bool:
	var prop: Dictionary = record.get("doorway_prop", {}) if record.get("doorway_prop") is Dictionary else {}
	return not prop.is_empty() and not bool(prop.get("dropped", false))

static func client_arch(record: Dictionary) -> bool:
	var arch: Dictionary = record.get("arch", {}) if record.get("arch") is Dictionary else {}
	if str(arch.get("kind", "")) in CLIENT_ARCHES or bool(arch.get("bars", false)):
		return true
	var prop: Dictionary = record.get("doorway_prop", {}) if record.get("doorway_prop") is Dictionary else {}
	return str(prop.get("kind", "")) == "portcullis" and not bool(prop.get("dropped", false))

static func arch_way(record: Dictionary) -> bool:
	var arch: Dictionary = record.get("arch", {}) if record.get("arch") is Dictionary else {}
	return str(record.get("kind", "")) in [EdgeWay.OPENING, EdgeWay.OPEN, EdgeWay.DRAWN] \
		and str(record.get("passage", "")) != "water" and (doorway_prop_stands(record) or not arch.is_empty())

static func look_says(faces: Array) -> bool:
	var looked: bool = false
	var fell: bool = false
	for face: Variant in faces:
		var worn: Dictionary = face
		var fallback: bool = bool(worn.get("fallback", false))
		looked = looked or (not str(worn.get("look", "")).is_empty() and not fallback)
		fell = fell or (not str(worn.get("kit", "")).is_empty() and fallback)
	return looked and fell

static func clear_gate(record: Dictionary, faces: Array, kit: String, piece: String) -> String:
	if not piece in WIDENED or not WallKits.has_piece(kit, "gate_hewn"):
		return piece
	var door: Dictionary = record.get("door", {}) if record.get("door", {}) is Dictionary else {}
	var open_way: bool = str(record.get("kind", "")) in [EdgeWay.OPENING, EdgeWay.OPEN, EdgeWay.DRAWN] and door.is_empty()
	var hewn: bool = faces.any(func(face: Variant) -> bool: return bool((face as Dictionary).get("hewn", false)))
	return "gate_hewn" if hewn or open_way and bool(WallKits.table()["wide_open_ways"]) else piece

static func wanted_pieces(record: Dictionary, piece: String) -> Array[String]:
	if piece == "gate_rock":
		return [piece, "gate"]
	var arch: Variant = record.get("arch", {})
	var form: String = str((arch as Dictionary).get("form", "")) if piece == "gate_open" and arch is Dictionary else ""
	return ["gate_" + form, piece] if not form.is_empty() else [piece]

static func way_piece(record: Dictionary, family: String, piece: String) -> Dictionary:
	var faces: Array = [record.get("kit_a", {}), record.get("kit_b", {})]
	var kits: Array[String] = [str(record.get("side_kit", ""))]
	for face: Variant in faces:
		kits.append(str((face as Dictionary).get("kit", "")))
	if piece == "gate" and look_says(faces):
		kits.clear()
		for face: Variant in faces:
			if not bool((face as Dictionary).get("fallback", false)):
				kits.append(str((face as Dictionary).get("kit", "")))
	for wanted: String in wanted_pieces(record, piece):
		for kit: String in kits:
			if not kit.is_empty() and WallKits.base(kit) == family and WallKits.has_piece(kit, wanted):
				var stands: String = clear_gate(record, faces, kit, wanted)
				return {"file": WallKits.path_of(kit, stands).trim_prefix("res://assets/").trim_suffix(".glb"), "kit": kit, "own": true, "piece": stands}
	if piece == "gate_open":
		return {"file": "", "kit": "", "own": false, "piece": piece}
	if piece == "gate":
		for face: Dictionary in by_cause(faces):
			if not str(face.get("look", "")).is_empty():
				return {"file": "look/%s/%s" % [str(face["look"]), piece], "kit": "", "own": false, "piece": piece}
	var packs: Array[String] = [WallKits.packs()["natural"] if family == "natural" else ""]
	for face: Variant in faces:
		packs.append(face_pack(face as Dictionary))
	var pack: String = WallKits.packs()["natural"] if WallKits.packs()["natural"] in packs \
		else WallKits.packs()["worked"] if WallKits.packs()["worked"] in packs else ""
	if pack.is_empty() or not ResourceLoader.exists(WallKits.CAVE_ROOT % [pack, WallKits.way_files()[piece]]):
		return {"file": "", "kit": "", "own": false, "piece": piece}
	return {"file": "%s/%s" % [pack, WallKits.way_files()[piece]], "kit": "", "own": false, "piece": piece}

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
	if str(face.get("family", "")) == "natural" or WallKits.base(str(face.get("kit", ""))) == "natural":
		return str(WallKits.packs()["natural"])
	if str(face.get("walls", "")) == "dungeon":
		return str(WallKits.packs()["worked"])
	return ""

static func table() -> Dictionary:
	var out: Dictionary = {}
	for kit: String in WallKits.kits():
		var row: Dictionary = WallKits.row(kit)
		var files: Dictionary = {}
		var variants: Dictionary = {}
		for piece: String in ["wall", "wall_half", "wall_detail", "corner", "gate", "gate_hewn", "gate_open", "gate_small", "gate_carved"]:
			if WallKits.has_piece(kit, piece):
				files[piece] = str((row["files"] as Dictionary)[piece])
			if not WallKits.variants_of(kit, piece).is_empty():
				variants[piece] = WallKits.variants_of(kit, piece)
		var whole: Array[String] = []
		for piece: String in files:
			if WallKitRule.whole_file(str(files[piece])):
				whole.append(piece)
		out[kit] = {"base": WallKits.base(kit), "files": files, "variants": variants, "whole": whole,
			"share": float(row.get("detail_share", WallKits.varied_share())) / WallKits.varied_share(),
			"own": rgb(WallKits.tint_of(kit)) if WallKits.own_colour(kit) else null}
	return out

static func rgb(colour: Color) -> Array:
	return [snappedf(colour.r, 0.001), snappedf(colour.g, 0.001), snappedf(colour.b, 0.001)]
