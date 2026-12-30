class_name PropWallArt
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")

static func mural_item(key: String, items: Array[Dictionary]) -> Dictionary:
	if not PropNames.has_kind(MURAL):
		return {}
	var look: String = str(((PropNames.kind_row(MURAL).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).get(key, ""))
	if look.is_empty():
		return {}
	for item: Dictionary in items:
		if PropNames.kind_of(str(item["prop"])) == MURAL:
			return {}
	return {"prop": MURAL + ":" + look, "id": "reading:mural#hand", "origin": "reading",
		"evidence": "FEAT.17, the prominent rooms' wall art by hand (data/props/rules.json, mural facets.rooms)", "authored": false}

const MURAL: String = "mural"

const FRESCO_SIZE := Vector2(3.6, 2.4)
const FRESCO_FOOT: float = 0.6
const FRESCO_OFF_WALL: float = 0.02
const FRESCO_NARROW: float = 2.6
const FRESCO_PANEL_LEAST: float = 1.5
const PLAIN_WALL: Array[String] = ["wall"]

static func settle_wall_art(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String,
		items: Array[Dictionary]) -> Array[Dictionary]:
	var reading: Dictionary = wall_art(key)
	if not reading.is_empty():
		var overhead: String = str(reading.get("ceiling", ""))
		if not overhead.is_empty():
			overhead = overhead if overhead.begins_with("res://") else "res://assets/murals/%s.jpg" % overhead
			if ResourceLoader.exists(overhead):
				room.set_meta("ceiling_mural", overhead)
		return read_wall_art(reading, items)
	var mural: Dictionary = {}
	for item: Dictionary in items:
		if PropNames.kind_of(str(item["prop"])) == MURAL:
			mural = item
			break
	if mural.is_empty():
		return items
	var kept: Array[Dictionary] = []
	var by_hand: bool = ((PropNames.kind_row(MURAL).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).has(key)
	var overhead: bool = not by_hand and not bool(mural.get("authored", false)) and catalogue != null \
		and BakedRooms.flag(catalogue, room.id, "ceiling_art")
	for item: Dictionary in items:
		var kind: String = PropNames.kind_of(str(item["prop"]))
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

static func mural_picture(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String, item: Dictionary) -> String:
	var spec: Dictionary = PropNames.kind_row(MURAL)
	var look: String = PropNames.appearance_of(str(item["prop"]))
	if look.is_empty():
		look = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
	var piece: Dictionary = (spec.get("appearances", {}) as Dictionary).get(look, (spec["pieces"] as Array)[0])
	var path: String = str(NatureKit.entry_of(str(piece.get("piece", ""))).get("path", ""))
	if not path.ends_with(".tscn"):
		return ""
	path = path.trim_suffix(".tscn") + ".jpg"
	return path if ResourceLoader.exists(path) else ""

static func wall_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if room == null or side < 0 or side >= room.wall_groups.size() or room.wall_groups[side] == null:
		return result
	if bool(RoomBuild.side(room, side).get("drawn", false)):
		return baked_stretches(room, side)
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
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
		if face >= Grid.SIZE / 2 - 0.1:
			continue
		result.append({"kind": RoomSides.piece_kind(piece), "kit": str(piece.get_meta("wall_kit", kit)), "face": face,
			"from": from, "to": to, "top": box.end.y})
	return result

static func baked_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	var spans: Array[Dictionary] = []
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
	var facts: Dictionary = RoomBuild.side(room, side)
	var top: float = RoomBuild.wall_top(room, side)
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		var stretch: Dictionary = span.duplicate()
		stretch["kit"] = kit
		if top > ART_LEAST_WALL:
			stretch["top"] = top
		spans.append(stretch)
	return overlaid(spans, wall_parts(room, side))

static func wall_parts(room: MapRoomView, side: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if room == null or side < 0 or side >= room.built_facts.wall_parts.size():
		return none
	var out: Array[Dictionary] = []
	out.assign(room.built_facts.wall_parts[side])
	return out

static func wall_parts_for(room: MapRoomView, catalogue: MapCatalogue, side: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if catalogue == null or not catalogue.room_table.has(room.id):
		return none
	if not plan_draws(catalogue, room.id, RoomBuild.side(room, side)):
		return piece_parts(catalogue, room.id, side)
	if pieces_of(catalogue) == null:
		return none
	var rect: Rect2 = catalogue.layout.rect_of(room.id)
	var cells: Vector2 = Vector2(rect.size.y, rect.size.x) if side % 2 == 0 else rect.size
	var finish := TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), room.id)
	return house_parts(finish.merged({"windows": {side: HouseWays.windows_ever(finish, room.id, side)}}, true), side,
		outer_side(catalogue, room.id, side), cells)

static func pieces_of(catalogue: MapCatalogue) -> SidePieces:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	return SidePieces.of(ways) if ways != null and ways.loaded() else null

static func plan_draws(catalogue: MapCatalogue, id: String, wall: Dictionary) -> bool:
	return BuildingIndex.resolved(catalogue, "sockets").has(id) and not bool(wall.get("outside_model", false))

static func piece_parts(catalogue: MapCatalogue, id: String, side: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	var pieces: SidePieces = pieces_of(catalogue)
	return pieces.wall_parts(BakedEdges.of(catalogue), catalogue.layout, id, side) if pieces != null else none

static func kit_glazed(catalogue: MapCatalogue, id: String, side: int) -> bool:
	return piece_parts(catalogue, id, side).any(func(part: Dictionary) -> bool: return str(part["kind"]) == "window")

static func outer_side(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var pieces: SidePieces = pieces_of(catalogue)
	if pieces == null:
		return false
	var finishes: Dictionary = BuildingIndex.resolved(catalogue, "finishes")
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, side):
		if not Array(SidePieces.rooms_of(key)).any(func(other: String) -> bool: return other != id and finishes.has(other)):
			return true
	return false

static func house_parts(finish: Dictionary, side: int, outer: bool, cells: Vector2) -> Array[Dictionary]:
	var half: float = Grid.SIZE / 2.0
	var face: float = half - HouseKitCrown.PROUD / cells.y
	var framed: bool = outer and not TypedRead.arr(finish, "framing").is_empty()
	var parts: Array[Dictionary] = [{"from": -half, "to": half, "face": face, "kind": "beam" if framed else "wall"}]
	for glass: Rect2 in (TypedRead.dict(finish, "windows").get(side, []) if outer else []):
		var hole: Rect2 = glass.grow(WINDOW_TRIM)
		parts.append({"from": -hole.end.x / cells.x, "to": -hole.position.x / cells.x, "face": face, "kind": "window"})
	return parts

static func overlaid(spans: Array[Dictionary], parts: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for span: Dictionary in spans:
		if not str(span["kind"]) in PLAIN_WALL:
			result.append(span)
			continue
		var low: float = float(span["from"])
		var high: float = float(span["to"])
		var cuts: Array[float] = [low, high]
		for part: Dictionary in parts:
			for at: float in [float(part["from"]), float(part["to"])]:
				if at > low and at < high:
					cuts.append(at)
		cuts.sort()
		var last: Dictionary = {}
		for index: int in range(cuts.size() - 1):
			var middle: float = (cuts[index] + cuts[index + 1]) / 2.0
			var piece: Dictionary = span.duplicate()
			var over: Array[Dictionary] = parts.filter(func(part: Dictionary) -> bool: return float(part["from"]) < middle and float(part["to"]) > middle)
			if not over.is_empty():
				piece["rough"] = over.any(func(part: Dictionary) -> bool: return bool(part.get("rough", false)))
				piece["face"] = over.map(func(part: Dictionary) -> float: return float(part["face"])).min()
				for kind: String in PART_KINDS:
					if over.any(func(part: Dictionary) -> bool: return str(part["kind"]) == kind):
						piece["kind"] = kind
			piece["from"] = cuts[index]
			piece["to"] = cuts[index + 1]
			if cuts[index + 1] - cuts[index] < 0.001:
				continue
			if not last.is_empty() and last["kind"] == piece["kind"] and is_equal_approx(float(last["face"]), float(piece["face"])):
				last["to"] = piece["to"]
				continue
			last = piece
			result.append(piece)
	return result

const PART_KINDS: Array[String] = ["wall", "pier", "beam", "window"]
const WINDOW_TRIM: float = 0.27
const ART_LEAST_WALL: float = 0.3

static func shown_under(piece: Node3D, group: Node) -> bool:
	var walk: Node = piece
	while walk != null and walk != group:
		if walk is Node3D and not (walk as Node3D).visible:
			return false
		walk = walk.get_parent()
	return true

static func opening_stretch(stretch: Dictionary) -> bool:
	var kind: String = str(stretch["kind"])
	if kind in PLAIN_WALL or kind == "pier":
		return false
	if kind == "wall_detail":
		return WallKits.windowed(str(stretch.get("kit", "")))
	return true

static func fresco_slot(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], toward: String) -> Dictionary:
	var named: int = BakedRooms.SIDES.find(toward) if not toward.is_empty() else -1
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
	covered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var reached: float = from
	for span: Vector2 in covered:
		if span.x > reached + 0.1:
			return NAN
		reached = maxf(reached, span.y)
	return face if reached >= to - 0.1 and face < INF else NAN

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

const FRESCO_HIDES: float = 0.4
const FRESCO_AGAINST: float = 1.2
const FRESCO_LOOK_FROM: float = 1.5

static func lay_fresco(holder: Node3D, width: float) -> void:
	var flat: bool = false
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var quad := (child as MeshInstance3D).mesh as QuadMesh
		flat = flat or (quad != null and quad.size.x >= FRESCO_PANEL_LEAST)
	if flat:
		var height: float = minf(FRESCO_SIZE.y, width * FRESCO_SIZE.y / FRESCO_SIZE.x * 1.25)
		var top: float = PropSlots.hang_top(FRESCO_FOOT + height)
		lay_art(holder, {"centre": 0.0, "width": width, "foot": maxf(0.3, top - height), "top": top, "face": 0.0, "band": false, "drawn": 1.0})
	CaveWallArt.onto_rock(holder)

const ON_ROCK: Array[String] = ["relief", "runes", "fresco", "scrawls", "carved_band", "mosaic", "painting", "wall_painting", "frieze"]
const WALL_ART_KINDS: Array[String] = [MURAL, "wall_painting", "wall_relief"]
const LAYOUT: JSON = preload("res://data/props/mural_layout.json")
const ART_KEEP: float = 0.35
const ART_CLEARS: float = 2.0

static func wall_art(key: String) -> Dictionary:
	var entry: Variant = ((RoomCeiling.MURALS.data as Dictionary).get("walls", {}) as Dictionary).get(key)
	return entry if entry is Dictionary else {}

static func read_wall_art(entry: Dictionary, items: Array[Dictionary]) -> Array[Dictionary]:
	var off: Array = entry.get("props_off", [])
	var moved: Dictionary = entry.get("props_to", {})
	var kept: Array[Dictionary] = []
	var baked_faded: bool = false
	var baked_few: bool = false
	for item: Dictionary in items:
		var hands: bool = bool(item.get("authored", false)) or bool(item.get("by_hand", false))
		var kind: String = PropNames.kind_of(str(item["prop"]))
		if not hands and (kind in WALL_ART_KINDS or str(item["id"]) in off):
			if kind in WALL_ART_KINDS:
				baked_faded = baked_faded or bool(item.get("faded", false))
				baked_few = baked_few or bool(item.get("few", false))
			continue
		if not hands and moved.has(str(item["id"])):
			item = item.duplicate()
			item["prop"] = str(item["prop"]).get_slice("@", 0) + "@" + str(moved[str(item["id"])])
		kept.append(item)
	if bool(entry.get("none", false)):
		return kept
	var index: int = 0
	for piece: Variant in entry.get("pieces", []):
		var art: Dictionary = (piece as Dictionary).duplicate()
		if baked_faded:
			art["faded"] = true
		if baked_few:
			art["few"] = true
		var evidence: String = "FEAT.17 reading of the words (data/props/murals.json walls): \"%s\"" % str(art.get("quote", ""))
		var named: Array = art.get("sides", ["any"])
		var medium: String = str(art.get("medium", "fresco"))
		var picture: String = str(art.get("picture", ""))
		if medium == "framed_painting" or (picture.is_empty() and medium == "runes" and str(art.get("culture", "")) in ["dwarven", "dwarven_defaced"]):
			var built: String = "wall_painting" if medium == "framed_painting" else "wall_relief:runes"
			for side: Variant in named:
				var at: String = "" if str(side) in ["any", "all"] else "@" + str(side)
				kept.append({"prop": built + at, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false})
				index += 1
			continue
		if picture.is_empty():
			continue
		kept.append({"prop": MURAL, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false, "art": art})
		index += 1
	return kept

static func walls_of(room: MapRoomView) -> Array[Array]:
	var walls: Array[Array] = []
	for side: int in range(4):
		walls.append(wall_stretches(room, side))
	return walls

static func art_runs(room: MapRoomView, side: int, walls: Array[Array], covered: Array[Dictionary] = []) -> Array[Dictionary]:
	if walls[side].is_empty():
		return []
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var ends := Vector2(-INF, INF)
	for other: int in [(side + 1) % 4, (side + 3) % 4]:
		var toward: float = room.normals[other].dot(tangent) if other < room.normals.size() else 0.0
		for stretch: Dictionary in walls[other]:
			if toward > 0.9:
				ends.y = minf(ends.y, float(stretch["face"]))
			elif toward < -0.9:
				ends.x = maxf(ends.x, -float(stretch["face"]))
	var laid: Array[Vector2] = []
	for art: Dictionary in covered:
		if (art["normal"] as Vector3).dot(normal) > 0.99:
			laid.append(Vector2(float(art["from"]), float(art["to"])))
	return free_runs(walls[side], ends, laid)

static func free_runs(stretches: Array[Dictionary], ends: Vector2, laid: Array[Vector2] = []) -> Array[Dictionary]:
	var ordered: Array[Dictionary] = stretches.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
	var gaps: Array[Vector2] = laid.duplicate()
	var runs: Array[Dictionary] = []
	for stretch: Dictionary in ordered:
		if opening_stretch(stretch):
			gaps.append(Vector2(float(stretch["from"]), float(stretch["to"])))
			continue
		var plain: bool = str(stretch["kind"]) in PLAIN_WALL
		var last: Dictionary = runs.back() if not runs.is_empty() else {}
		var touches: bool = not last.is_empty() and float(stretch["from"]) <= float(last["to"]) + 0.1
		var step: float = float(stretch["face"]) - float(last["face"]) if touches else 0.0
		if touches and absf(step) <= ART_STEP:
			last["to"] = maxf(float(last["to"]), float(stretch["to"]))
			last["face"] = minf(float(last["face"]), float(stretch["face"]))
			last["top"] = maxf(float(last["top"]), float(stretch.get("top", 0.0)))
			last["plain"] = bool(last["plain"]) or plain
			continue
		if touches and step > ART_STEP and not bool(last["plain"]):
			last["pier"] = true
		runs.append({"from": float(stretch["from"]), "to": float(stretch["to"]), "face": float(stretch["face"]),
			"top": float(stretch.get("top", 0.0)), "rough": bool(stretch.get("rough", false)), "plain": plain, "pier": touches and step < -ART_STEP and not plain})
	var free: Array[Dictionary] = []
	for run: Dictionary in runs:
		var pieces: Array[Vector2] = [Vector2(maxf(float(run["from"]), ends.x), minf(float(run["to"]), ends.y))]
		for gap: Vector2 in gaps:
			var left: Array[Vector2] = []
			for piece: Vector2 in pieces:
				if gap.y <= piece.x or gap.x >= piece.y:
					left.append(piece)
					continue
				left.append(Vector2(piece.x, gap.x))
				left.append(Vector2(gap.y, piece.y))
			pieces = left
		for piece: Vector2 in pieces:
			if piece.y - piece.x > ART_STEP:
				free.append({"from": piece.x, "to": piece.y, "face": run["face"], "top": run["top"], "rough": run["rough"], "pier": run["pier"]})
	var clear: Array[Dictionary] = free.filter(func(run: Dictionary) -> bool: return not bool(run["pier"]))
	return clear if not clear.is_empty() else free

const ART_STEP: float = 0.1

static func filled_with_art(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue) if catalogue != null else null
	var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
	return edge != null and TypedRead.flag(TypedRead.dict(edge.kit_facts, "kit_a" if edge.a == id else "kit_b"), "art")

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
		if not WallKits.windowed(str(piece.get_meta("wall_kit", kit))):
			continue
		piece.mesh = plain.mesh
		PieceSurfaces.wear_as(piece, plain)
		if piece.has_meta("opaque_material"):
			piece.set_meta("opaque_material", PieceSurfaces.own_override(piece))
		WallPieceFacts.set_kind(piece, "wall")
		piece.set_meta("window_closed", "FEAT.17: the words cover this wall with art")

static func art_band(height: String, wall: float, shapes: Vector2, numbers: Dictionary) -> Vector2:
	var low: float = wall * float(numbers["foot_share"])
	var high: float = wall * float(numbers["centre_head_share"])
	var head: float = wall * float(numbers["head_share"])
	var least: float = float(numbers["least_picture"]) / minf(shapes.x, 1.0)
	match height:
		"floor_to_ceiling":
			return Vector2(low, high)
		"upper":
			return Vector2(maxf(low, minf(head, high - least)), high)
	return Vector2(low, minf(high, maxf(head, low + least)))

static func art_shapes(choices: Array[Dictionary]) -> Vector2:
	var aspects: Array = choices.map(func(choice: Dictionary) -> float: return float(choice["aspect"])).filter(func(aspect: float) -> bool: return aspect > 0.0)
	return Vector2(aspects.min(), aspects.max()) if not aspects.is_empty() else Vector2.ONE

static func art_bays(runs: Array[Dictionary], cover: String, pictures: int, shapes: Vector2, drawn: float, numbers: Dictionary) -> Array[Dictionary]:
	var bays: Array[Dictionary] = []
	if runs.is_empty():
		return bays
	var margin: float = float(numbers["margin"]) / drawn
	var picture: float = float(numbers["least_picture"]) / drawn
	var longest: Dictionary = runs[0]
	var wall := Vector2(INF, -INF)
	for run: Dictionary in runs:
		wall = Vector2(minf(wall.x, float(run["from"])), maxf(wall.y, float(run["to"])))
		if float(run["to"]) - float(run["from"]) > float(longest["to"]) - float(longest["from"]):
			longest = run
	if cover in WALL_COVERS:
		for run: Dictionary in runs:
			var length: float = float(run["to"]) - float(run["from"])
			if length < picture + 2.0 * margin:
				continue
			var count: int = clampi(ceili(length * drawn / float(numbers["most_bay"]) - 0.001), 1, maxi(1, pictures))
			for index: int in range(count):
				bays.append({"run": run, "from": float(run["from"]) + length * index / count, "to": float(run["from"]) + length * (index + 1) / count})
		return bays
	var room_for: float = float(longest["to"]) - float(longest["from"])
	if room_for < picture + 2.0 * margin:
		return bays
	var wide: float = room_for
	if cover != "large":
		wide = minf(room_for, maxf(maxf(2.0, shapes.y) * picture + 2.0 * margin, (wall.y - wall.x) * float(numbers["small_share" if cover == "small" else "panel_share"])))
	var middle: float = (float(longest["from"]) + float(longest["to"])) / 2.0
	bays.append({"run": longest, "from": middle - wide / 2.0, "to": middle + wide / 2.0})
	return bays

static func art_places(room: MapRoomView, side: int, art: Dictionary, ceiling: float, choices: Array[Dictionary],
		walls: Array[Array], covered: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var numbers: Dictionary = (LAYOUT.data as Dictionary)["numbers"]
	var normal: Vector3 = room.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var drawn: float = absf(normal.z) * room.scale.x + absf(normal.x) * room.scale.z
	drawn = drawn if drawn > 0.01 else 1.0
	var margin: float = float(numbers["margin"]) / drawn
	var height: String = str(art.get("height", "eye_level"))
	var to_metres := Vector2(room.scale.x, room.scale.z)
	var shapes: Vector2 = art_shapes(choices)
	var once: bool = choices.all(func(choice: Dictionary) -> bool: return bool(choice["once"]))
	var pictures: int = choices.size() if once else ART_PASSES
	for bay: Dictionary in art_bays(art_runs(room, side, walls, covered), str(art.get("cover", "panel")), pictures, shapes, drawn, numbers):
		var run: Dictionary = bay["run"]
		var tops: Array = [float(run["top"]), ceiling].filter(func(top: float) -> bool: return top > ART_LEAST_WALL)
		if tops.is_empty():
			continue
		var wall: float = tops.min()
		var band: Vector2 = art_band(height, wall, shapes, numbers)
		var face: float = float(run["face"])
		var ends: Array[Vector2] = []
		for along: float in [float(bay["from"]) + margin, float(bay["to"]) - margin]:
			var point: Vector3 = normal * face + tangent * along
			ends.append(Vector2(point.x, point.z) * to_metres)
		result.append({"side": side, "centre": (float(bay["from"]) + float(bay["to"])) / 2.0, "width": float(bay["to"]) - float(bay["from"]) - 2.0 * margin,
			"foot": band.x, "top": band.y, "face": face, "band": height == "upper", "eye": height == "eye_level",
			"wall": wall, "drawn": drawn, "ends": ends, "rough": run["rough"]})
	return result

const WALL_COVERS: Array[String] = ["whole_wall", "band", "between_columns"]

static func art_sides(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], art: Dictionary,
		walls: Array[Array]) -> Array[int]:
	var result: Array[int] = []
	var named: Array = art.get("sides", ["any"])
	for side: int in range(4):
		if side >= sides.size() or sides[side]["kind"] == "none" or PropSlots.way_through(room, side) or art_runs(room, side, walls).is_empty():
			continue
		if "all" in named or BakedRooms.SIDES[side] in named:
			result.append(side)
	if result.is_empty():
		var slot: Dictionary = fresco_slot(room, sides, taken, "")
		if not slot.is_empty():
			result.append(int(slot["side"]))
	return result

static func record_hand_mural(hung: Array[Dictionary], room: MapRoomView, holder: Node3D, item: Dictionary) -> void:
	var to_metres := Vector2(room.scale.x, room.scale.z)
	var box: AABB = holder.transform * MapProps.extent_of(holder)
	var ends: Array[Vector2] = [Vector2(box.position.x, box.position.z) * to_metres, Vector2(box.end.x, box.end.z) * to_metres]
	var side := PropSlots.nearest_side(room, holder.position)
	for piece: String in TypedRead.arr(item, "pieces"):
		hung.append({"ends": ends, "side": side, "picture": piece.trim_prefix("mural_"), "once": true})

static func place_wall_art(group: Node3D, room: MapRoomView, sides: Array[Dictionary], items: Array[Dictionary],
		taken: Array[Vector3], records: Array[Dictionary], hung: Array[Dictionary] = [], unplaced: Array[String] = [],
		catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Array[Dictionary]:
	var covered: Array[Dictionary] = []
	if not items.any(func(item: Dictionary) -> bool: return item.has("art")):
		return covered
	var walls: Array[Array] = walls_of(room)
	var key := OverlayKeys.stable_key(catalogue, room.id) if catalogue != null else ""
	var spec: Dictionary = PropNames.kind_row(MURAL)
	var numbers: Dictionary = (LAYOUT.data as Dictionary)["numbers"]
	var standing: Array[Vector3] = taken.duplicate()
	standing.append_array(pinned_things(room, items))
	for index: int in range(items.size()):
		var item: Dictionary = items[index]
		if not item.has("art"):
			continue
		var art: Dictionary = item["art"]
		var choices: Array[Dictionary] = art_choices(spec, art, room, catalogue, overlay, key)
		var places: Array[Dictionary] = []
		for side: int in ([] if choices.is_empty() else art_sides(room, sides, taken, art, walls)):
			if filled_with_art(catalogue, room.id, side):
				close_windows(room, side)
				walls[side] = wall_stretches(room, side)
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var opposite: int = (side + 2) % 4
			for at: Dictionary in art_places(room, side, art, art_wall_height(room, catalogue, overlay, normal), choices, walls, covered):
				at["strength"] = float(numbers["faded_strength"]) if bool(art.get("faded", false)) else 1.0
				at["facing"] = opposite < sides.size() and bool(sides[opposite]["opening"])
				at["hidden"] = hidden_fresco(standing, normal, tangent, float(at["face"]), float(at["centre"]), float(at["width"]))
				places.append(at)
		places = art_order(places, numbers)
		var given: Dictionary = choose_art(places, choices, hung, numbers)
		if bool(art.get("few", false)):
			given = first_places(given, int(numbers["few_pictures"]))
		for place: int in range(places.size()):
			if not given.has(place):
				continue
			var at: Dictionary = places[place]
			var choice: Dictionary = choices[int(given[place])]
			var side: int = int(at["side"])
			var normal: Vector3 = room.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var laid: Dictionary = framed(at, float(choice["aspect"]))
			var slot: Dictionary = {"position": normal * (float(at["face"]) - FRESCO_OFF_WALL) + tangent * float(at["centre"]),
				"yaw": PropSlots.facing(-normal), "side": side, "wall_art": {"at": at, "rock": str(art.get("medium", "")) in ON_ROCK}}
			var holder: Node3D = MapProps.place(group, {"place": "wall", "pieces": [{"piece": str(choice["piece"]), "height": 3.05}]}, "", slot, room)
			hang(holder, slot["wall_art"])
			holder.name = MURAL
			if catalogue != null and bool(laid["band"]) and GradedHall.stepped(catalogue, room.id):
				var level := Placement.spot(Callable())
				level.level = 0.0
				Placement.place(holder, level, Placement.Footing.WALL)
				GradedHall.follow(holder, GradedHall.edge_of(catalogue, room.id))
			for meta: Array in [["name", MURAL], ["kind", MURAL], ["appearance", ""], ["index", index], ["item", item["id"]],
					["origin", item["origin"]], ["evidence", str(item.get("evidence", ""))], ["authored", false], ["pinned", false],
					["footprint", 0.0], ["carries", []], ["scenery", false], ["movable", false], ["art", art], ["picture", str(choice["picture"])]]:
				holder.set_meta(meta[0], meta[1])
			records.append({"name": MURAL, "kind": MURAL, "position": slot["position"], "yaw": slot["yaw"], "place": "wall",
				"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
			var from: float = float(laid["centre"]) - float(laid["width"]) / 2.0
			var to: float = float(laid["centre"]) + float(laid["width"]) / 2.0
			if not bool(laid["band"]):
				var step: float = from + ART_KEEP
				while step <= to - ART_KEEP + 0.01:
					var point: Vector3 = normal * (float(laid["face"]) - ART_KEEP) + tangent * step
					taken.append(Vector3(point.x, point.z, ART_KEEP))
					step += ART_KEEP * 1.5
			covered.append({"normal": normal, "tangent": tangent, "face": float(laid["face"]), "from": from, "to": to})
			hung.append({"ends": at["ends"], "side": side, "picture": str(choice["picture"]), "once": bool(choice["once"])})
		if given.is_empty():
			unplaced.append("%s:%s" % [MURAL, str(art.get("picture", art.get("medium", "")))])
			(room.get_meta(PropFates.META, {}) as Dictionary)[str(item["id"])] = \
				"wall art with no wall to carry it" if places.is_empty() else "wall art left plain: no place holds a readable picture apart from its neighbours"
	return covered

static func first_places(given: Dictionary, most: int) -> Dictionary:
	var kept: Dictionary = {}
	var places: Array = given.keys()
	places.sort()
	for place: int in places.slice(0, most):
		kept[place] = given[place]
	return kept

static func pinned_things(room: MapRoomView, items: Array[Dictionary]) -> Array[Vector3]:
	var things: Array[Vector3] = []
	for item: Dictionary in items:
		var kind: Dictionary = PropNames.kind_row(PropNames.kind_of(str(item["prop"])))
		if item["origin"] == "seeded" or not item.has("at") or str(kind.get("place", "")) in ["wall", "span"]:
			continue
		var at: Vector3 = PropPlan.pinned(room.prop_plan, item)["position"]
		things.append(Vector3(at.x, at.z, float(kind.get("footprint", 0.5)) * float(item.get("scale", 1.0))))
	return things

static func framed(at: Dictionary, aspect: float) -> Dictionary:
	var fitted: Dictionary = at.duplicate()
	if aspect <= 0.0:
		return fitted
	var drawn: float = float(at["drawn"])
	var middle: float = (float(at["foot"]) + float(at["top"])) / 2.0
	var width: float = minf(float(at["width"]), (float(at["top"]) - float(at["foot"])) * aspect / drawn)
	var high: float = width * drawn / aspect
	fitted["width"] = width
	fitted["foot"] = middle - high / 2.0
	fitted["top"] = middle + high / 2.0
	return fitted

static func hang(holder: Node3D, wall_art: Dictionary) -> void:
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := child as MeshInstance3D
		if not KitLoad.paths_of(panel.mesh).is_empty():
			panel.visible = false
			return
	if lay_art(holder, wall_art["at"]) and bool(wall_art["rock"]):
		CaveWallArt.onto_rock(holder, bool((wall_art["at"] as Dictionary).get("rough", false)))

static func art_order(places: Array[Dictionary], numbers: Dictionary) -> Array[Dictionary]:
	var ranked: Array[Array] = []
	var centre: int = -1
	for place: int in range(places.size()):
		var at: Dictionary = places[place]
		var off: float = absf(float(at["centre"]) * float(at["drawn"]))
		var side_centre: bool = true
		for other: Dictionary in places:
			if int(other["side"]) == int(at["side"]) and absf(float(other["centre"]) * float(other["drawn"])) < off - 0.001:
				side_centre = false
		ranked.append([(2 if bool(at.get("hidden", false)) else 0) + (0 if side_centre else 1), place])
		if centre < 0:
			centre = place
			continue
		var best: Dictionary = places[centre]
		if bool(at.get("hidden", false)) != bool(best.get("hidden", false)):
			centre = centre if bool(at.get("hidden", false)) else place
		elif bool(at["facing"]) != bool(best["facing"]):
			centre = place if bool(at["facing"]) else centre
		elif off < absf(float(best["centre"]) * float(best["drawn"])) - 0.001:
			centre = place
	if centre >= 0:
		ranked[centre][0] = -1
		var at: Dictionary = places[centre]
		if bool(at["eye"]):
			at["top"] = float(at["wall"]) * float(numbers["centre_head_share"])
	ranked.sort_custom(art_before)
	var result: Array[Dictionary] = []
	for row: Array in ranked:
		result.append(places[int(row[1])])
	return result

static func choose_art(places: Array[Dictionary], choices: Array[Dictionary], hung: Array[Dictionary], numbers: Dictionary) -> Dictionary:
	var least: float = float(numbers["least_picture"])
	var reach: float = float(numbers["neighbour_reach"])
	var fits: Array[Array] = []
	for at: Dictionary in places:
		var room_w: float = float(at["width"]) * float(at["drawn"])
		var room_h: float = float(at["top"]) - float(at["foot"])
		var row: Array = []
		for choice: int in range(choices.size()):
			var aspect: float = float(choices[choice]["aspect"])
			var w: float = room_w
			var h: float = room_h
			var misfit: float = 0.0
			if aspect > 0.0 and room_w > 0.0 and room_h > 0.0:
				w = minf(room_w, room_h * aspect)
				h = w / aspect
				misfit = snappedf(absf(log(aspect * room_h / room_w)), 0.000001)
			if minf(w, h) >= least - ART_TOLERANCE:
				row.append([misfit, choice])
		fits.append(row)
	var near: Array[Array] = []
	for place: int in range(places.size()):
		var beside: Array[int] = []
		for other: int in range(places.size()):
			if other != place and art_apart(places[place]["ends"], places[other]["ends"]) <= reach + ART_TOLERANCE:
				beside.append(other)
		near.append(beside)
	var given: Dictionary = {}
	var changed: bool = true
	var passes: int = 0
	while changed and passes < ART_PASSES:
		changed = false
		passes += 1
		for place: int in range(places.size()):
			if fits[place].is_empty():
				continue
			var at: Dictionary = places[place]
			var blocked: Dictionary = {}
			var uses: Dictionary = {}
			for laid: Dictionary in hung:
				uses[laid["picture"]] = int(uses.get(laid["picture"], 0)) + 1
				if art_apart(at["ends"], laid["ends"]) <= reach + ART_TOLERANCE or (bool(laid["once"]) and int(laid["side"]) == int(at["side"])):
					blocked[laid["picture"]] = true
			for other: int in given:
				if other == place:
					continue
				var picked: Dictionary = choices[int(given[other])]
				uses[picked["picture"]] = int(uses.get(picked["picture"], 0)) + 1
				if other in near[place] or (bool(picked["once"]) and int(places[other]["side"]) == int(at["side"])):
					blocked[picked["picture"]] = true
			var best: Array = []
			for fit: Array in fits[place]:
				var choice: Dictionary = choices[int(fit[1])]
				if blocked.has(choice["picture"]):
					continue
				var rank: Array = [float(fit[0]), int(uses.get(choice["picture"], 0)), int(fit[1])]
				if best.is_empty() or art_before(rank, best):
					best = rank
			if best.is_empty():
				continue
			if int(given.get(place, -1)) != int(best[2]):
				given[place] = int(best[2])
				changed = true
	return given

static func art_apart(a: Array, b: Array) -> float:
	var a0: Vector2 = a[0]
	var a1: Vector2 = a[1]
	var b0: Vector2 = b[0]
	var b1: Vector2 = b[1]
	var dx: float = maxf(maxf(minf(b0.x, b1.x) - maxf(a0.x, a1.x), minf(a0.x, a1.x) - maxf(b0.x, b1.x)), 0.0)
	var dz: float = maxf(maxf(minf(b0.y, b1.y) - maxf(a0.y, a1.y), minf(a0.y, a1.y) - maxf(b0.y, b1.y)), 0.0)
	return Vector2(dx, dz).length()

static func art_before(a: Array, b: Array) -> bool:
	for at: int in range(mini(a.size(), b.size())):
		if a[at] != b[at]:
			return a[at] < b[at]
	return a.size() < b.size()

const ART_TOLERANCE: float = 0.000001
const ART_PASSES: int = 64

static func art_wall_height(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, normal: Vector3) -> float:
	if catalogue == null or room == null or room.sky == BakedRooms.OPEN:
		return 0.0
	var point := normal * (Grid.SIZE / 2.0 - 1.0)
	var floor_rise := GradedHall.floor_at(GradedHall.edge_of(catalogue, room.id), point) if GradedHall.stepped(catalogue, room.id) else 0.0
	return RoomCeiling.height_over(room, catalogue, overlay, point) - floor_rise

static func art_choices(spec: Dictionary, art: Dictionary, room: MapRoomView, catalogue: MapCatalogue = null,
		overlay: MapOverlay = null, key: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for picture: Variant in [art.get("picture", "")] + Array(art.get("also", [])):
		var named: String = str(picture).trim_prefix("mural_")
		for name: String in ["mural_" + named, named, named.replace("-", "_") + "_relief", named.replace("-", "_")]:
			if not named.is_empty() and NatureKit.has(name):
				result.append({"piece": name, "picture": named, "aspect": picture_aspect(name), "once": true})
				break
	if not result.is_empty() or spec.is_empty():
		return result
	var look: Dictionary = (spec.get("appearances", {}) as Dictionary).get(PropLooks.facet_appearance(spec, room, catalogue, overlay, key), {})
	var once: bool = not look.has("any") or (look["any"] as Array).is_empty()
	var fillers: Array[String] = []
	for model: Variant in ([look.get("piece", "")] if once else PropLooks.matching_models(look["any"], room.things_culture)):
		if NatureKit.has(str(model)) and not str(model) in fillers:
			fillers.append(str(model))
	var allowed: Array[String] = Array(fillers.filter(func(model: String) -> bool: return not PropLooks.style_of(model) in room.banned_styles), TYPE_STRING, "", null)
	fillers = allowed if not allowed.is_empty() else fillers
	var start: int = absi(str(room.id).hash()) % maxi(1, fillers.size())
	for turn: int in range(fillers.size()):
		var model: String = fillers[(start + turn) % fillers.size()]
		result.append({"piece": model, "picture": model.trim_prefix("mural_"), "aspect": picture_aspect(model), "once": once})
	return result

static func picture_aspect(piece: String) -> float:
	var path: String = str(NatureKit.entry_of(piece).get("path", ""))
	var size: Vector3 = KitLoad.stand_in_box(path).size if path.ends_with(".tscn") else Vector3.ZERO
	return size.x / size.y if size.y > 0.0 else 0.0

static func art_material(source: StandardMaterial3D, strength: float = 1.0) -> StandardMaterial3D:
	var material := source.duplicate() as StandardMaterial3D
	material.albedo_color = Color.WHITE
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.texture_repeat = false
	material.uv1_scale = Vector3.ONE
	material.uv1_offset = Vector3.ZERO
	return MaterialLibrary.see_through(material, strength) as StandardMaterial3D if strength < 1.0 else material

static func warm_drawn() -> Array[Dictionary]:
	var art := MeshInstance3D.new()
	art.mesh = ShapeLibrary.make_quad(Vector2.ONE)
	art.material_override = art_material(MaterialLibrary.standard(Color.WHITE))
	var faded := MeshInstance3D.new()
	faded.mesh = art.mesh
	faded.material_override = art_material(MaterialLibrary.standard(Color.WHITE), 0.5)
	return [{"piece": art}, {"piece": faded}]

static func lay_art(holder: Node3D, at: Dictionary) -> bool:
	var laid: bool = false
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := child as MeshInstance3D
		var quad := panel.mesh as QuadMesh
		if quad == null:
			continue
		var source := quad.material as StandardMaterial3D
		if source == null:
			source = quad.surface_get_material(0) as StandardMaterial3D
		if source == null or source.albedo_texture == null:
			continue
		var image: Vector2 = source.albedo_texture.get_size()
		var fitted: Dictionary = framed(at, image.x / maxf(image.y, 1.0))
		var foot: float = float(fitted["foot"])
		var top: float = float(fitted["top"])
		var art := ShapeLibrary.make_quad(Vector2(float(fitted["width"]), top - foot), Vector3(0.0, (foot + top) / 2.0, 0.0))
		art.material = art_material(source, float(at.get("strength", 1.0)))
		panel.mesh = art
		panel.position = Vector3.ZERO
		panel.scale = Vector3.ONE
		for surface: int in range(panel.get_surface_override_material_count()):
			panel.set_surface_override_material(surface, null)
		panel.set_meta("fresco", true)
		laid = true
	holder.set_meta("extent", MapProps.extent_of(holder))
	return laid

static func art_clears(covered: Array[Dictionary], point: Vector3) -> bool:
	for span: Dictionary in covered:
		var depth: float = point.dot(span["normal"])
		var along: float = point.dot(span["tangent"])
		if depth > float(span["face"]) - ART_CLEARS and along > float(span["from"]) - 0.5 and along < float(span["to"]) + 0.5:
			return true
	return false
