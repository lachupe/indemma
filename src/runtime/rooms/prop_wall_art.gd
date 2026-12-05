class_name PropWallArt
extends RefCounted
## A room's wall art (TODO FEAT.17): the mural a hand gives a prominent room, the art its words or a reading put on a
## wall settled against the framed painting and the ceiling, the plain stretches of wall a fresco is laid on, and the art
## pieces laid along a wall's runs. Moved out of MapProps (R5 of docs/tasks/optimize/PLAN.md); MapProps.build() calls it.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

## The art a hand gives a prominent room (the `mural` kind's `facets.rooms`, TODO FEAT.17) as an item of the room's where
## its words gave none: a room whose props a reading lists does not read the rules' words (MapOverlay.collect_items()),
## and Osse's Temple's frescoes, Celepharn's carvings or the Graven Throne's arches are what the room is about.
static func mural_item(key: String, items: Array[Dictionary]) -> Dictionary:
	if not RoomProps.load_rules() or not RoomProps.kinds().has(MURAL):
		return {}
	var look: String = str((((RoomProps.kinds()[MURAL] as Dictionary).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).get(key, ""))
	if look.is_empty():
		return {}
	for item: Dictionary in items:
		if RoomProps.kind_of(str(item["prop"])) == MURAL:
			return {}
	return {"prop": MURAL + ":" + look, "id": "reading:mural#hand", "origin": "reading",
		"evidence": "FEAT.17, the prominent rooms' wall art by hand (data/props/rules.json, mural facets.rooms)", "authored": false}

const MURAL: String = "mural"

## The wall art's own place and look (TODO FEAT.17; the user, 2026-10-17, of Osse's Temple 1773: "it is a bit strange and
## strangely brought on the wall. covers the window"; of 13354: half behind a column while a small framed painting held
## the free wall; "Check all props in rooms where murals landed ... they need to take proper, prominent place"). A
## fresco is a picture painted on the plaster: FRESCO_SIZE wide and tall, its foot FRESCO_FOOT over the floor, laid on
## the wall's own face (FRESCO_OFF_WALL in front of it), lit by the room, drawn without the room's palette over it.
const FRESCO_SIZE := Vector2(3.6, 2.4)
const FRESCO_FOOT: float = 0.6
const FRESCO_OFF_WALL: float = 0.02
## The narrower fresco where no plain stretch takes the wide one (a segment of a kit's wall is CaveKit.SEGMENT, 4 m).
const FRESCO_NARROW: float = 2.6
## A flat picture panel of the picture library (assets/murals; the plaque is smaller and keeps its own size).
const FRESCO_PANEL_LEAST: float = 2.0
# The words that put the art on the ceiling or a dome and the words that put art on a wall, pillar or column: a room
# whose art the words put only overhead draws it on the ceiling (RoomCeiling.ceiling_art(), the `ceiling_mural` meta),
# not on a wall (13354 Inside a Circular Antechamber: "The high domed ceiling ... contains a beautiful painted mural").
# (the list: data/vocab/room_words.json, "prop_wall_art.CEILING_ART")
## The pieces of a kit's wall that are plain: a fresco may lie over them. A `wall_detail` may be a window (the elven
## house's), a `wall_half` or a gate is beside or in a way through.
const PLAIN_WALL: Array[String] = ["wall"]

## The room's things with the wall art settled (build()): where the room draws a mural, the small framed painting the
## same words or a reading gave (`wall_painting`) is not drawn beside it; where the words put the art only on the ceiling
## (ceiling_only()) and no hand put it on a wall, the mural is not drawn on a wall and the room keeps its picture for the
## ceiling (the `ceiling_mural` meta). A hand's own items stay.
static func settle_wall_art(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String,
		items: Array[Dictionary]) -> Array[Dictionary]:
	var reading: Dictionary = wall_art(key)
	if not reading.is_empty():
		# A ceiling or dome the words paint (its `ceiling`: a picture of assets/murals, or its path).
		var overhead: String = str(reading.get("ceiling", ""))
		if not overhead.is_empty():
			overhead = overhead if overhead.begins_with("res://") else "res://assets/murals/%s.jpg" % overhead
			if ResourceLoader.exists(overhead):
				room.set_meta("ceiling_mural", overhead)
		return read_wall_art(reading, items)
	var mural: Dictionary = {}
	for item: Dictionary in items:
		if RoomProps.kind_of(str(item["prop"])) == MURAL:
			mural = item
			break
	if mural.is_empty():
		return items
	var kept: Array[Dictionary] = []
	var by_hand: bool = (((RoomProps.kinds()[MURAL] as Dictionary).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).has(key)
	var overhead: bool = not by_hand and not bool(mural.get("authored", false)) and catalogue != null \
		and ceiling_only(catalogue.field(room.id, "description", ""))
	for item: Dictionary in items:
		var kind: String = RoomProps.kind_of(str(item["prop"]))
		var hands: bool = bool(item.get("authored", false)) or bool(item.get("by_hand", false))
		if kind == "wall_painting" and not hands:
			continue
		if kind == MURAL and overhead:
			continue
		kept.append(item)
	if overhead:
		var picture: String = mural_picture(room, catalogue, overlay, key, mural)
		if not picture.is_empty():
			room.set_meta("ceiling_mural", picture)
	return kept

## Whether the words put the room's art only overhead: a ceiling or dome painted (CEILING_ART), and the wall art's own
## rule (mural-desc) finding nothing once those words are taken out ("large carved columns" are the hall's, not its
## art; 795's "The northern wall pictures dwarves ... and the vaulted ceiling is painted black" is art on a wall).
static func ceiling_only(description: String) -> bool:
	var text: String = RoomWords.normalize(description)
	var overhead := WordLists.rx("prop_wall_art.CEILING_ART")
	if overhead.search(text) == null:
		return false
	var walls: RegEx = RoomProps.rule_pattern("mural-desc", "description")
	return walls == null or walls.search(overhead.sub(text, " ", true)) == null

## The picture a mural item of the room shows (its look's first flat picture, assets/murals/<name>.jpg), "" for a relief
## model or none.
static func mural_picture(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String, item: Dictionary) -> String:
	var spec: Dictionary = RoomProps.kinds()[MURAL]
	var look: String = RoomProps.appearance_of(str(item["prop"]))
	if look.is_empty():
		look = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
	var piece: Dictionary = (spec.get("appearances", {}) as Dictionary).get(look, (spec["pieces"] as Array)[0])
	var path: String = str(NatureKit.entry_of(str(piece.get("piece", ""))).get("path", ""))
	if not path.ends_with(".tscn"):
		return ""
	path = path.trim_suffix(".tscn") + ".jpg"
	return path if ResourceLoader.exists(path) else ""

## The stretches of a side's wall the room's own face shows: each piece of its kit there, its kind (RoomSides.piece_kind()),
## its kit, how far along the side it reaches either way, and its face's distance from the middle along the side's
## normal. Empty where the side has no kit wall (rock, a hedge, a band): there the mural takes a wall slot as before.
static func wall_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if room == null or side < 0 or side >= room.wall_groups.size() or room.wall_groups[side] == null:
		return result
	if bool(RoomBuild.side(room, side).get("drawn", false)):
		return baked_stretches(room, side)
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
	# Every piece under the side: a room laid over more than a cell holds its pieces a segment a holder
	# (RoomSides.build_segments(); 5280 A Burial Crypt in the game, whose carvings found no wall).
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece == null or piece.mesh == null or not shown_under(piece, room.wall_groups[side]):
			continue
		var box: AABB = RoomCeiling.box_in(piece, room)
		var face: float = INF
		var from: float = INF
		var to: float = -INF
		for corner: int in range(8):
			var point: Vector3 = box.get_endpoint(corner)
			face = minf(face, point.dot(normal))
			from = minf(from, point.dot(tangent))
			to = maxf(to, point.dot(tangent))
		# The face the room beside it shows of the same edge stands at the boundary itself.
		if face >= Grid.SIZE / 2 - 0.1:
			continue
		result.append({"kind": RoomSides.piece_kind(piece), "kit": str(piece.get_meta("wall_kit", kit)), "face": face,
			"from": from, "to": to, "top": box.end.y})
	return result

## The stretches of a side the bake draws (FEAT.67 S3.4 D1: the room's group holds no wall there, only a door's leaf), from the bake's record on the
## edge: none where it laid no wall (RoomBuild.walled_by_bake(): a course); else the kit's modules as bake/side_kits.py lays them, a SEGMENT
## each from corner to corner, or with a way through (an entrance row) the walls and half walls round a gap of WAY_GAP at its middle, the
## way's piece ("gate") or a bare gap in it; a plank door's plain wall round its own gap (the row's width).
static func baked_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var baked: Dictionary = RoomBuild.side(room, side)
	if not bool(baked.get("walled", false)):
		return result
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
	var face: float = Grid.SIZE / 2 - CaveKit.FACE_DEPTH
	var half: float = Grid.SIZE / 2
	var spans: Array[Array] = []
	var way: Vector2 = baked["entrance"]
	if is_nan(way.y):
		for i: int in range(int(Grid.SIZE / CaveKit.SEGMENT)):
			spans.append([-half + i * CaveKit.SEGMENT, -half + (i + 1) * CaveKit.SEGMENT, "wall"])
	else:
		var gap: float = BAKED_WAY_GAP / 2.0 if str(baked["kit_way"]) != "" else way.y / 2.0
		var piece: String = "gate" if not str(baked["kit_way"]) in ["", "-"] else "gap"
		spans.append([-half, -gap, "wall"])
		spans.append([-gap, gap, piece])
		spans.append([gap, half, "wall"])
	for span: Array in spans:
		result.append({"kind": span[2], "kit": kit, "face": face, "from": float(span[0]), "to": float(span[1]), "top": BAKED_TOP})
	return result

## bake/side_kits.py WAY_GAP: the gap the kit's half walls leave about a way's middle; and a kit wall's height over the floor (its modules').
const BAKED_WAY_GAP: float = 4.0
const BAKED_TOP: float = 4.15

## Whether a piece is drawn as far as its side's group (the room itself may still be hidden while it is built).
static func shown_under(piece: Node3D, group: Node) -> bool:
	var walk: Node = piece
	while walk != null and walk != group:
		if walk is Node3D and not (walk as Node3D).visible:
			return false
		walk = walk.get_parent()
	return true

## Whether a stretch of wall is a window or a way through (a fresco never lies over one): a gate, a door's leaf, the
## half wall beside a way through, a corner's post, and the detail of a kit whose detail is a window (WINDOWED_KITS).
static func opening_stretch(stretch: Dictionary) -> bool:
	var kind: String = str(stretch["kind"])
	if kind in PLAIN_WALL:
		return false
	if kind == "wall_detail":
		return str(stretch.get("kit", "")) in WINDOWED_KITS
	return true

## The kits whose `wall_detail` is a window (WallKitRule: the elven house's panel with its pointed window).
const WINDOWED_KITS: Array[String] = ["elven_house"]

## The fresco's place (build()): on a stretch of a walled side, never over a window, a doorway, a gate or a corner
## (opening_stretch()), seen from the middle of the room past what stands there (hidden_fresco()). Tried in turn:
## plain wall at FRESCO_SIZE then FRESCO_NARROW; then plain wall where things stand along it; then over a kit's detail
## (a niche, a buttress, a band). Among the places one try finds: the side the words name, the side facing the way in
## (across from a side with a way through), a closed side, the middle of a side, fewest things against the wall in front
## of it. The slot stands on the wall's face (`fresco` its width). Empty where no side has a kit wall to take it.
static func fresco_slot(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], toward: String) -> Dictionary:
	var named: int = MapPresentation.SIDES.find(toward) if not toward.is_empty() else -1
	var tries: Array[Array] = [[FRESCO_SIZE.x, false, true], [FRESCO_NARROW, false, true], [FRESCO_SIZE.x, false, false],
		[FRESCO_NARROW, false, false], [FRESCO_SIZE.x, true, true], [FRESCO_NARROW, true, false]]
	for attempt: Array in tries:
		var width: float = attempt[0]
		var over_detail: bool = attempt[1]
		var in_sight: bool = attempt[2]
		var best: Dictionary = {}
		var best_score: float = -INF
		for side: int in range(4):
			if side >= sides.size() or sides[side]["kind"] == "none" or PropSlots.way_through(room, side):
				continue
			var stretches: Array[Dictionary] = wall_stretches(room, side)
			if stretches.is_empty():
				continue
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var centres: Array[float] = [0.0]
			for stretch: Dictionary in stretches:
				if opening_stretch(stretch):
					continue
				var from: float = float(stretch["from"])
				var to: float = float(stretch["to"])
				centres.append_array([(from + to) / 2.0, from + width / 2.0, to - width / 2.0])
				for other: Dictionary in stretches:
					if not opening_stretch(other):
						centres.append(((from + to) / 2.0 + (float(other["from"]) + float(other["to"])) / 2.0) / 2.0)
			for centre: float in centres:
				var face: float = fresco_face(stretches, centre, width, over_detail)
				if is_nan(face) or (in_sight and hidden_fresco(taken, normal, tangent, face, centre, width)):
					continue
				var opposite: int = (side + 2) % 4
				var score: float = -absf(centre) * 0.2 - 2.0 * against_fresco(taken, normal, tangent, face, centre, width)
				if side == named:
					score += 10.0
				if opposite < sides.size() and bool(sides[opposite]["opening"]):
					score += 3.0
				if not bool(sides[side]["opening"]):
					score += 1.0
				if score > best_score:
					best_score = score
					best = {"position": normal * (face - FRESCO_OFF_WALL) + tangent * centre, "yaw": PropSlots.facing(-normal),
						"side": side, "lane_ok": false, "fresco": width}
		if not best.is_empty():
			return best
	return {}

## The face a fresco `width` wide at `centre` along the side lies on: NAN where any of it would lie over a window or a
## way through (opening_stretch()), over a kit's detail unless `over_detail`, or off the wall's end; else the face nearest
## the middle of the pieces under it.
static func fresco_face(stretches: Array[Dictionary], centre: float, width: float, over_detail: bool = false) -> float:
	var from: float = centre - width / 2.0
	var to: float = centre + width / 2.0
	var face: float = INF
	var covered: Array[Vector2] = []
	for stretch: Dictionary in stretches:
		var lo: float = maxf(from, float(stretch["from"]))
		var hi: float = minf(to, float(stretch["to"]))
		if hi - lo <= 0.05:
			continue
		if opening_stretch(stretch) or (not over_detail and not str(stretch["kind"]) in PLAIN_WALL):
			return NAN
		face = minf(face, float(stretch["face"]))
		covered.append(Vector2(lo, hi))
	# The pieces under it reach from end to end with no gap.
	covered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var reached: float = from
	for span: Vector2 in covered:
		if span.x > reached + 0.1:
			return NAN
		reached = maxf(reached, span.y)
	return face if reached >= to - 0.1 and face < INF else NAN

## Whether something standing in the room (`taken`: a column, a statue, a throne) stands between the middle of the room
## and the middle of a fresco on `face` at `centre`, away from the wall (what stands against the wall under it, a bench
## or a chest, is against_fresco()'s). The middle's own few metres are where one stands to look.
static func hidden_fresco(taken: Array[Vector3], normal: Vector3, tangent: Vector3, face: float, centre: float, width: float) -> bool:
	var target := Vector2((normal * face + tangent * centre).x, (normal * face + tangent * centre).z)
	var start: Vector2 = target.normalized() * FRESCO_LOOK_FROM
	for circle: Vector3 in taken:
		if circle.z < FRESCO_HIDES:
			continue
		var point := Vector2(circle.x, circle.y)
		var depth: float = Vector3(circle.x, 0.0, circle.y).dot(normal)
		if depth > face - FRESCO_AGAINST:
			continue
		if Geometry2D.get_closest_point_to_segment(point, start, target).distance_to(point) < circle.z:
			return true
	return false

## How many things stand against the wall in front of a fresco (within FRESCO_AGAINST of its face, along its width).
static func against_fresco(taken: Array[Vector3], normal: Vector3, tangent: Vector3, face: float, centre: float, width: float) -> int:
	var count: int = 0
	for circle: Vector3 in taken:
		var point := Vector3(circle.x, 0.0, circle.y)
		var depth: float = point.dot(normal)
		if depth <= face - FRESCO_AGAINST or depth > face + 1.0:
			continue
		if absf(point.dot(tangent) - centre) < width / 2.0 + circle.z:
			count += 1
	return count

## What hides a fresco: a thing at least FRESCO_HIDES round (a column, a statue; not a candle stand) more than
## FRESCO_AGAINST in front of the wall, between it and FRESCO_LOOK_FROM out from the room's middle.
const FRESCO_HIDES: float = 0.4
const FRESCO_AGAINST: float = 1.2
const FRESCO_LOOK_FROM: float = 1.5

## Lays the picture of a mural's flat panel on the wall as a fresco (fresco_slot()): FRESCO_SIZE (or the slot's narrower
## width) wide, the middle band of the square picture, its foot at FRESCO_FOOT and its top under the ceiling, on the
## holder's own plane, lit by the room and not dyed by its palette (the panel was a dark 2.6 m square tile: the palette's
## tint and saturation took it down with the walls). A relief model and the small plaque keep their own shapes.
static func lay_fresco(holder: Node3D, width: float) -> void:
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := child as MeshInstance3D
		var quad := panel.mesh as QuadMesh
		if quad == null or quad.size.x < FRESCO_PANEL_LEAST:
			continue
		var source := quad.material as StandardMaterial3D
		if source == null:
			source = panel.mesh.surface_get_material(0) as StandardMaterial3D
		if source == null or source.albedo_texture == null:
			continue
		var height: float = minf(FRESCO_SIZE.y, width * FRESCO_SIZE.y / FRESCO_SIZE.x * 1.25)
		var top: float = PropSlots.hang_top(FRESCO_FOOT + height)
		var foot: float = maxf(0.3, top - height)
		var fresco := ShapeLibrary.make_quad(Vector2(width, top - foot), Vector3(0.0, (foot + top) / 2.0, 0.0))
		# The picture's own material (its scene's, which the palette had covered), cropped: one a fresco.
		var material := source.duplicate() as StandardMaterial3D
		material.albedo_color = Color.WHITE
		material.roughness = 1.0
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# The middle band of the square picture, as wide as the fresco and as tall as its share of it.
		var share: float = clampf((top - foot) / width, 0.1, 1.0)
		material.uv1_scale = Vector3(1.0, share, 1.0)
		material.uv1_offset = Vector3(0.0, (1.0 - share) / 2.0, 0.0)
		fresco.material = material
		panel.mesh = fresco
		panel.position = Vector3.ZERO
		panel.scale = Vector3.ONE
		for surface: int in range(panel.get_surface_override_material_count()):
			panel.set_surface_override_material(surface, null)
		panel.set_meta("fresco", true)
	holder.set_meta("extent", MapProps.extent_of(holder))
	CaveWallArt.onto_rock(holder)

## Wall art as the room's words have it (TODO FEAT.17's review, the user, 2026-10-17, of 13353 An Ornate Archway, whose
## "Large murals cover the north and south walls" stood as one 3.6 m tile on the door wall: "Again, go over all rooms,
## where murals / pictures etc are assigned and check according to the room description: placement, size, type,
## culture etc ... Murals and pictures have higher value then default props"). A room's entry in data/props/murals.json
## `walls` (by key) is the reading of its words: its `pieces` each a medium, the sides the words name (`all`, `any`),
## how much of the wall the art takes (`cover`), how high (`height`), its picture (assets/murals/<picture>.jpg) and the
## words; `props_off` the room's items the art takes the place of, `props_to` {item: side} those moved off its wall;
## `none` where the words put no art on its walls. No fixed size: every size is the wall's own.
## The art cut or painted on a wall itself, which a cave shell lays on its rock (CaveWallArt); a framed painting and a plaque hang as objects.
const ON_ROCK: Array[String] = ["relief", "runes", "fresco", "scrawls", "carved_band", "mosaic", "painting", "wall_painting", "frieze"]
const WALL_ART_KINDS: Array[String] = [MURAL, "wall_painting", "wall_relief"]
## How far in from a run's ends the art stops, and over the floor and under the wall's top where it reaches either.
const ART_MARGIN: float = 0.25
## A stretch of plain wall shorter than this takes no art of a whole wall (the bit beside a door's frame).
const ART_LEAST_RUN: float = 1.5
## How far under the wall's top and over the floor art reaching either stops, as a share of the wall.
const ART_EDGE: float = 0.06
## A frieze's share of the picture (its middle band) and of the wall's height.
const ART_BAND_SHARE: float = 0.4
const ART_BAND_OF_WALL: float = 0.22
## How deep in front of art the ground is kept for it (what the words stand in the room stands elsewhere), and how far
## out from its wall a seeded accent is taken away from it.
const ART_KEEP: float = 0.35
const ART_CLEARS: float = 2.0
## How far from the ends of a run of art the ground in front of it stays free (art_keep in place_wall_art()).
const ART_CORNER: float = 3.0

## The room's reading of its wall art (data/props/murals.json `walls`), {} where it has none.
static func wall_art(key: String) -> Dictionary:
	var entry: Variant = ((RoomCeiling.MURALS.data as Dictionary).get("walls", {}) as Dictionary).get(key)
	return entry if entry is Dictionary else {}

## The room's items with its reading of wall art laid over them (settle_wall_art()): the words' and readings' own art
## items go, the art of the reading comes in its stead (an item a piece and side, `art` the piece: place_wall_art()), a
## framed painting as the `wall_painting` kind at its side, a carved band with no picture as the built `wall_relief`;
## the items `props_off` names go and those `props_to` names stand at the side it gives. A hand's items stay.
static func read_wall_art(entry: Dictionary, items: Array[Dictionary]) -> Array[Dictionary]:
	var off: Array = entry.get("props_off", [])
	var moved: Dictionary = entry.get("props_to", {})
	var kept: Array[Dictionary] = []
	for item: Dictionary in items:
		var hands: bool = bool(item.get("authored", false)) or bool(item.get("by_hand", false))
		var kind: String = RoomProps.kind_of(str(item["prop"]))
		if not hands and (kind in WALL_ART_KINDS or str(item["id"]) in off):
			continue
		if not hands and moved.has(str(item["id"])):
			item = item.duplicate()
			item["prop"] = str(item["prop"]).get_slice("@", 0) + "@" + str(moved[str(item["id"])])
		kept.append(item)
	if bool(entry.get("none", false)):
		return kept
	var index: int = 0
	for piece: Variant in entry.get("pieces", []):
		var art: Dictionary = piece
		var evidence: String = "FEAT.17 reading of the words (data/props/murals.json walls): \"%s\"" % str(art.get("quote", ""))
		var named: Array = art.get("sides", ["any"])
		var medium: String = str(art.get("medium", "fresco"))
		var picture: String = str(art.get("picture", ""))
		if medium == "framed_painting" or (picture.is_empty() and medium in ["carved_band", "runes"] and str(art.get("culture", "")) in ["dwarven", "dwarven_defaced"]):
			var built: String = "wall_painting" if medium == "framed_painting" else "wall_relief" + (":runes" if medium == "runes" else "")
			for side: Variant in named:
				var at: String = "" if str(side) in ["any", "all"] else "@" + str(side)
				kept.append({"prop": built + at, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false})
				index += 1
			continue
		kept.append({"prop": MURAL, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false, "art": art})
		index += 1
	return kept

## The runs of a side's wall art may lie on: each stretch of wall from end to end with no window or way through in it
## ({from, to, face, top}), a kit's niche or buttress lying under it as plain wall does.
static func art_runs(room: MapRoomView, side: int) -> Array[Dictionary]:
	var stretches: Array[Dictionary] = wall_stretches(room, side)
	stretches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
	var runs: Array[Dictionary] = []
	var current: Dictionary = {}
	for stretch: Dictionary in stretches:
		if opening_stretch(stretch):
			if not current.is_empty():
				runs.append(current)
			current = {}
			continue
		if not current.is_empty() and float(stretch["from"]) <= float(current["to"]) + 0.1:
			current["to"] = maxf(float(current["to"]), float(stretch["to"]))
			current["face"] = minf(float(current["face"]), float(stretch["face"]))
			current["top"] = maxf(float(current["top"]), float(stretch.get("top", 0.0)))
			continue
		if not current.is_empty():
			runs.append(current)
		current = {"from": float(stretch["from"]), "to": float(stretch["to"]), "face": float(stretch["face"]), "top": float(stretch.get("top", 0.0))}
	if not current.is_empty():
		runs.append(current)
	# A run cut by a stretch an opening's pieces overlap (a door's frame reaching past its half wall) ends there.
	var openings: Array[Vector2] = []
	for stretch: Dictionary in stretches:
		if opening_stretch(stretch):
			openings.append(Vector2(float(stretch["from"]), float(stretch["to"])))
	for run: Dictionary in runs:
		for gap: Vector2 in openings:
			if gap.y > float(run["from"]) and gap.x < float(run["to"]):
				if (gap.x + gap.y) / 2.0 < (float(run["from"]) + float(run["to"])) / 2.0:
					run["from"] = maxf(float(run["from"]), gap.y)
				else:
					run["to"] = minf(float(run["to"]), gap.x)
	return runs

## Lays the windows of a side's wall shut where the words cover that wall with art (the user, 2026-10-17: "if
## description says full wall and there are windows in the way - remove or move them"): each window piece of the side
## takes the mesh of a plain wall piece of the same kit beside it. Nothing where the side has no plain piece to copy.
static func close_windows(room: MapRoomView, side: int) -> void:
	if side >= room.wall_groups.size() or room.wall_groups[side] == null:
		return
	var plain: MeshInstance3D = null
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece != null and piece.mesh != null and piece.visible and RoomSides.piece_kind(piece) == "wall":
			plain = piece
			break
	if plain == null:
		return
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece == null or piece.mesh == null or RoomSides.piece_kind(piece) != "wall_detail":
			continue
		var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
		if not str(piece.get_meta("wall_kit", kit)) in WINDOWED_KITS:
			continue
		piece.mesh = plain.mesh
		piece.material_override = plain.material_override
		WallPieceFacts.set_kind(piece, "wall")
		piece.set_meta("window_closed", "FEAT.17: the words cover this wall with art")

## The places of a piece of wall art (read_wall_art()) on a side: each run its cover takes, {centre, width, foot, top,
## face, band, across}. Every size is the wall's own, in the room's own units: `whole_wall` and `band` every run of it,
## `between_columns` the same at eye level, `large` the longest run's three quarters, `panel` a third of the wall,
## `small` a metre as drawn; `height` floor_to_ceiling from the floor to under the wall's top, `upper` a frieze under
## its top, `eye_level` from a sixth of the wall up to two thirds of it. Heights are shares of the wall, not metres: a
## room the map draws small stands its walls lower (5280 A Burial Crypt in the game: 1.8 m walls at 0.44 of a cell,
## where 0.7 to 2.5 m art stood over their top). `across` is how wide it is drawn (the room's own scale along the side).
static func art_places(room: MapRoomView, side: int, art: Dictionary, ceiling: float = 0.0) -> Array[Dictionary]:
	var runs: Array[Dictionary] = art_runs(room, side)
	var result: Array[Dictionary] = []
	if runs.is_empty():
		return result
	var normal: Vector3 = room.normals[side]
	var drawn: float = absf(normal.z) * room.scale.x + absf(normal.x) * room.scale.z
	drawn = drawn if drawn > 0.01 else 1.0
	var cover: String = str(art.get("cover", "panel"))
	var height: String = str(art.get("height", "eye_level"))
	if cover == "band":
		height = "upper"
	var wall_from: float = INF
	var wall_to: float = -INF
	var longest: Dictionary = runs[0]
	for run: Dictionary in runs:
		wall_from = minf(wall_from, float(run["from"]))
		wall_to = maxf(wall_to, float(run["to"]))
		if float(run["to"]) - float(run["from"]) > float(longest["to"]) - float(longest["from"]):
			longest = run
	var chosen: Array[Dictionary] = []
	if cover in ["whole_wall", "band", "between_columns"]:
		for run: Dictionary in runs:
			if float(run["to"]) - float(run["from"]) >= ART_LEAST_RUN:
				chosen.append({"run": run, "width": float(run["to"]) - float(run["from"]) - 2.0 * ART_MARGIN})
	else:
		var room_for: float = float(longest["to"]) - float(longest["from"]) - 2.0 * ART_MARGIN
		var wanted: float = maxf(2.0, (wall_to - wall_from) / 3.0)
		if cover == "large":
			wanted = room_for * 0.75
		elif cover == "small":
			wanted = 1.0 / drawn
		if room_for >= minf(wanted, 1.0):
			chosen.append({"run": longest, "width": minf(wanted, room_for)})
	for entry: Dictionary in chosen:
		var run: Dictionary = entry["run"]
		var width: float = entry["width"]
		# The wall's own top; where its pieces say nothing, the ceiling where it meets the wall.
		var wall: float = float(run["top"]) if float(run["top"]) > 0.3 else ceiling
		if wall <= 0.3:
			continue
		var margin: float = wall * ART_EDGE
		var foot: float = margin
		var top: float = wall - margin
		if height == "upper":
			foot = top - wall * ART_BAND_OF_WALL
		elif height == "eye_level" or cover == "between_columns":
			foot = wall / 6.0
			top = wall * 2.0 / 3.0
			if cover == "small":
				foot = wall * 0.31
				top = foot + wall * 0.22
		result.append({"centre": (float(run["from"]) + float(run["to"])) / 2.0, "width": width, "foot": foot, "top": top,
			"face": float(run["face"]), "band": height == "upper", "across": width * drawn})
	return result

## The sides a piece of art goes on: the ones its words name, every walled side for `all`, and for `any` the one the
## old choice takes (fresco_slot(): facing the way in, closed, clear) -- a side that is all a way through takes none.
static func art_sides(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], art: Dictionary) -> Array[int]:
	var result: Array[int] = []
	var named: Array = art.get("sides", ["any"])
	for side: int in range(4):
		if side >= sides.size() or sides[side]["kind"] == "none" or PropSlots.way_through(room, side) or art_runs(room, side).is_empty():
			continue
		if "all" in named or MapPresentation.SIDES[side] in named:
			result.append(side)
	# Where no side the words name has a wall to carry it (a side the map draws open), the art takes the best wall there
	# is rather than none.
	if result.is_empty():
		var slot: Dictionary = fresco_slot(room, sides, taken, "")
		if not slot.is_empty():
			result.append(int(slot["side"]))
	return result

## Stands the room's wall art of its reading (read_wall_art()) before anything else the rules place: its pieces at
## their sides and runs (art_places()), the windows of a wall it covers shut, the ground in front of it kept
## (`taken`), and what it covers returned ({normal, tangent, face, from, to}) so that the seeded accents there go
## (art_clears()).
static func place_wall_art(group: Node3D, room: MapRoomView, sides: Array[Dictionary], items: Array[Dictionary],
		taken: Array[Vector3], records: Array[Dictionary], unplaced: Array[String] = [], catalogue: MapCatalogue = null,
		overlay: MapOverlay = null) -> Array[Dictionary]:
	var covered: Array[Dictionary] = []
	var spec: Dictionary = RoomProps.kinds().get(MURAL, {})
	for index: int in range(items.size()):
		var item: Dictionary = items[index]
		if not item.has("art"):
			continue
		var art: Dictionary = item["art"]
		var piece: String = art_piece(spec, art, room)
		var placed: bool = false
		for side: int in ([] if piece.is_empty() else art_sides(room, sides, taken, art)):
			if str(art.get("cover", "")) in ["whole_wall", "band", "between_columns"]:
				close_windows(room, side)
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			for at: Dictionary in art_places(room, side, art, art_wall_height(room, catalogue, overlay, normal)):
				if art_over_art(covered, normal, at):
					continue
				var slot: Dictionary = {"position": normal * (float(at["face"]) - FRESCO_OFF_WALL) + tangent * float(at["centre"]),
					"yaw": PropSlots.facing(-normal), "side": side}
				var holder: Node3D = MapProps.place(group, {"place": "wall", "pieces": [{"piece": piece, "height": 3.05}]}, "", slot, room)
				var flat: bool = lay_art(holder, at)
				placed = true
				holder.name = MURAL
				for meta: Array in [["name", MURAL], ["kind", MURAL], ["appearance", ""], ["index", index], ["item", item["id"]],
						["origin", item["origin"]], ["evidence", str(item.get("evidence", ""))], ["authored", false], ["pinned", false],
						["footprint", 0.0], ["carries", []], ["scenery", false], ["movable", false], ["art", art]]:
					holder.set_meta(meta[0], meta[1])
				if str(art.get("medium", "")) in ON_ROCK:   # in a cave shell: on the rock itself (a hung painting or a plaque stays an object)
					CaveWallArt.onto_rock(holder) if flat else CaveWallArt.carve(holder, str(art.get("picture", "")))
				records.append({"name": MURAL, "kind": MURAL, "position": slot["position"], "yaw": slot["yaw"], "place": "wall",
					"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
				var from: float = float(at["centre"]) - float(at["width"]) / 2.0
				var to: float = float(at["centre"]) + float(at["width"]) / 2.0
				if flat and not bool(at["band"]):
					# The corners stay free for what stands against the wall beside (13353's bench by the east doors).
					var step: float = from + ART_CORNER
					while step <= to - ART_CORNER + 0.01:
						var point: Vector3 = normal * (float(at["face"]) - ART_KEEP) + tangent * step
						taken.append(Vector3(point.x, point.z, ART_KEEP))
						step += ART_KEEP * 1.5
				covered.append({"normal": normal, "tangent": tangent, "face": float(at["face"]), "from": from, "to": to})
		# Art with no wall to carry it is left out, and said so, as every other wall thing is (86 The Marble Staircase, an
		# open road whose "walls are covered with Dwarven runes and with carvings": tests/props_smoke.gd).
		if not placed:
			unplaced.append("%s:%s" % [MURAL, str(art.get("picture", art.get("medium", "")))])
			(room.get_meta(PropFates.META, {}) as Dictionary)[str(item["id"])] = "wall art with no wall to carry it"
	return covered

## Whether a place `at` of art (art_places()) would lie over art already laid on the same wall (`covered`, place_wall_art()):
## two pieces of a reading on `all` sides (12916 The Rests of Argonbar: its reliefs, its paintings and its runes) took the
## same slot, three pictures in one plane that flickered in turn (FIX.429). The first piece keeps the wall; a later one
## that overlaps it by more than ART_OVERLAP is left out there.
static func art_over_art(covered: Array[Dictionary], normal: Vector3, at: Dictionary) -> bool:
	var from: float = float(at["centre"]) - float(at["width"]) / 2.0
	var to: float = float(at["centre"]) + float(at["width"]) / 2.0
	for laid: Dictionary in covered:
		if (laid["normal"] as Vector3).dot(normal) < 0.99 or absf(float(laid["face"]) - float(at["face"])) > ART_SAME_WALL:
			continue
		if minf(to, float(laid["to"])) - maxf(from, float(laid["from"])) > ART_OVERLAP:
			return true
	return false

## How near two faces lie to be one wall, and how much two pieces of art may share of it (their frames' edges).
const ART_SAME_WALL: float = 0.5
const ART_OVERLAP: float = 0.1

## How high the ceiling meets a side's wall (RoomCeiling.height_over() just inside it), 0 where it is not known.
static func art_wall_height(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, normal: Vector3) -> float:
	if catalogue == null or room == null or room.sky == BakedRooms.OPEN:
		return 0.0
	return RoomCeiling.height_over(room, catalogue, overlay, normal * (Grid.SIZE / 2.0 - 1.0))

## The model a piece of art stands as: its picture's panel (`mural_<picture>`), a relief model by its own name, else the
## look the kind's facets give the culture the reading names.
static func art_piece(spec: Dictionary, art: Dictionary, room: MapRoomView) -> String:
	var picture: String = str(art.get("picture", ""))
	for name: String in ["mural_" + picture, picture, picture.replace("-", "_") + "_relief", picture.replace("-", "_")]:
		if not picture.is_empty() and NatureKit.has(name):
			return name
	var looks: Dictionary = spec.get("appearances", {})
	var look: Dictionary = looks.get(str(art.get("culture", "")), looks.get(room.things_culture, {}))
	if look.is_empty():
		return str(((spec.get("pieces", [{}]) as Array)[0] as Dictionary).get("piece", ""))
	var any: Array = look.get("any", [])
	return str(PropLooks.any_piece(any, room.id, room.banned_styles, str(art.get("culture", room.things_culture)))) if not any.is_empty() else str(look.get("piece", ""))

## Lays a picture panel over its place (art_places()): `width` wide from `foot` to `top` over the floor, the picture
## repeated along it at its own shape (a frieze its middle band), never stretched to a sliver; false for a relief model,
## which keeps its own shape. The picture's own colours, lit by the room, as lay_fresco().
static func lay_art(holder: Node3D, at: Dictionary) -> bool:
	var laid: bool = false
	var width: float = float(at["width"])
	var tall: float = maxf(0.3, float(at["top"]) - float(at["foot"]))
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := child as MeshInstance3D
		var quad := panel.mesh as QuadMesh
		if quad == null:
			continue
		var source := quad.material as StandardMaterial3D
		if source == null:
			source = panel.mesh.surface_get_material(0) as StandardMaterial3D
		if source == null or source.albedo_texture == null:
			continue
		var share: float = ART_BAND_SHARE if bool(at["band"]) else 1.0
		# One picture as tall as the art (its middle band for a frieze), as wide as it then is; as many along as fit.
		var across: float = float(at.get("across", width)) / (tall / share)
		var material := source.duplicate() as StandardMaterial3D
		material.albedo_color = Color.WHITE
		material.roughness = 1.0
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		material.texture_repeat = true
		if across >= 1.0:
			material.uv1_scale = Vector3(maxf(1.0, roundf(across)), share, 1.0)
			material.uv1_offset = Vector3(0.0, (1.0 - share) / 2.0, 0.0)
		else:
			material.uv1_scale = Vector3(across, share, 1.0)
			material.uv1_offset = Vector3((1.0 - across) / 2.0, (1.0 - share) / 2.0, 0.0)
		var art := ShapeLibrary.make_quad(Vector2(width, tall), Vector3(0.0, (float(at["foot"]) + float(at["top"])) / 2.0, 0.0))
		art.material = material
		panel.mesh = art
		panel.position = Vector3.ZERO
		panel.scale = Vector3.ONE
		for surface: int in range(panel.get_surface_override_material_count()):
			panel.set_surface_override_material(surface, null)
		panel.set_meta("fresco", true)
		laid = true
	holder.set_meta("extent", MapProps.extent_of(holder))
	return laid

## Whether a seeded accent at `point` stands against art (place_wall_art()'s `covered`): within ART_CLEARS of its wall,
## along it. Art the words name outranks scenery drawn at random.
static func art_clears(covered: Array[Dictionary], point: Vector3) -> bool:
	for span: Dictionary in covered:
		var depth: float = point.dot(span["normal"])
		var along: float = point.dot(span["tangent"])
		if depth > float(span["face"]) - ART_CLEARS and along > float(span["from"]) - 0.5 and along < float(span["to"]) + 0.5:
			return true
	return false
