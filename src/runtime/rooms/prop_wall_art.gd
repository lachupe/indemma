class_name PropWallArt
extends RefCounted
const LapSpy_prop_wall_art = preload("res://tools/lap_spy.gd")

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

static func mural_item(key: String, items: Array[Dictionary]) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:8")
	if not PropNames.has_kind(MURAL):
		LapSpy_prop_wall_art.lap("prop_wall_art:9")
		return {}
	LapSpy_prop_wall_art.lap("prop_wall_art:10")
	var look: String = str(((PropNames.kind_row(MURAL).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).get(key, ""))
	LapSpy_prop_wall_art.lap("prop_wall_art:11")
	if look.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:12")
		return {}
	LapSpy_prop_wall_art.lap("prop_wall_art:13")
	for item: Dictionary in items:
		LapSpy_prop_wall_art.lap("prop_wall_art:14")
		if PropNames.kind_of(str(item["prop"])) == MURAL:
			LapSpy_prop_wall_art.lap("prop_wall_art:15")
			return {}
	LapSpy_prop_wall_art.lap("prop_wall_art:16")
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
	LapSpy_prop_wall_art.lap("prop_wall_art:30")
	var reading: Dictionary = wall_art(key)
	LapSpy_prop_wall_art.lap("prop_wall_art:31")
	if not reading.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:32")
		var overhead: String = str(reading.get("ceiling", ""))
		LapSpy_prop_wall_art.lap("prop_wall_art:33")
		if not overhead.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:34")
			overhead = overhead if overhead.begins_with("res://") else "res://assets/murals/%s.jpg" % overhead
			LapSpy_prop_wall_art.lap("prop_wall_art:35")
			if ResourceLoader.exists(overhead):
				LapSpy_prop_wall_art.lap("prop_wall_art:36")
				room.set_meta("ceiling_mural", overhead)
		LapSpy_prop_wall_art.lap("prop_wall_art:37")
		return read_wall_art(reading, items)
	LapSpy_prop_wall_art.lap("prop_wall_art:38")
	var mural: Dictionary = {}
	LapSpy_prop_wall_art.lap("prop_wall_art:39")
	for item: Dictionary in items:
		LapSpy_prop_wall_art.lap("prop_wall_art:40")
		if PropNames.kind_of(str(item["prop"])) == MURAL:
			LapSpy_prop_wall_art.lap("prop_wall_art:41")
			mural = item
			LapSpy_prop_wall_art.lap("prop_wall_art:42")
			break
	LapSpy_prop_wall_art.lap("prop_wall_art:43")
	if mural.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:44")
		return items
	LapSpy_prop_wall_art.lap("prop_wall_art:45")
	var kept: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:46")
	var by_hand: bool = ((PropNames.kind_row(MURAL).get("facets", {}) as Dictionary).get("rooms", {}) as Dictionary).has(key)
	LapSpy_prop_wall_art.lap("prop_wall_art:47")
	var overhead: bool = not by_hand and not bool(mural.get("authored", false)) and catalogue != null \
		and BakedRooms.flag(catalogue, room.id, "ceiling_art")
	LapSpy_prop_wall_art.lap("prop_wall_art:49")
	for item: Dictionary in items:
		LapSpy_prop_wall_art.lap("prop_wall_art:50")
		var kind: String = PropNames.kind_of(str(item["prop"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:51")
		var hands: bool = bool(item.get("authored", false)) or bool(item.get("by_hand", false))
		LapSpy_prop_wall_art.lap("prop_wall_art:52")
		if kind == "wall_painting" and not hands:
			LapSpy_prop_wall_art.lap("prop_wall_art:53")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:54")
		if kind == MURAL and overhead:
			LapSpy_prop_wall_art.lap("prop_wall_art:55")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:56")
		kept.append(item)
	LapSpy_prop_wall_art.lap("prop_wall_art:57")
	if overhead:
		LapSpy_prop_wall_art.lap("prop_wall_art:58")
		var picture: String = mural_picture(room, catalogue, overlay, key, mural)
		LapSpy_prop_wall_art.lap("prop_wall_art:59")
		if not picture.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:60")
			room.set_meta("ceiling_mural", picture)
	LapSpy_prop_wall_art.lap("prop_wall_art:61")
	return kept

static func mural_picture(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, key: String, item: Dictionary) -> String:
	LapSpy_prop_wall_art.lap("prop_wall_art:64")
	var spec: Dictionary = PropNames.kind_row(MURAL)
	LapSpy_prop_wall_art.lap("prop_wall_art:65")
	var look: String = PropNames.appearance_of(str(item["prop"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:66")
	if look.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:67")
		look = PropLooks.facet_appearance(spec, room, catalogue, overlay, key)
	LapSpy_prop_wall_art.lap("prop_wall_art:68")
	var piece: Dictionary = (spec.get("appearances", {}) as Dictionary).get(look, (spec["pieces"] as Array)[0])
	LapSpy_prop_wall_art.lap("prop_wall_art:69")
	var path: String = str(NatureKit.entry_of(str(piece.get("piece", ""))).get("path", ""))
	LapSpy_prop_wall_art.lap("prop_wall_art:70")
	if not path.ends_with(".tscn"):
		LapSpy_prop_wall_art.lap("prop_wall_art:71")
		return ""
	LapSpy_prop_wall_art.lap("prop_wall_art:72")
	path = path.trim_suffix(".tscn") + ".jpg"
	LapSpy_prop_wall_art.lap("prop_wall_art:73")
	return path if ResourceLoader.exists(path) else ""

static func wall_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:76")
	var result: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:77")
	if room == null or side < 0 or side >= room.wall_groups.size() or room.wall_groups[side] == null:
		LapSpy_prop_wall_art.lap("prop_wall_art:78")
		return result
	LapSpy_prop_wall_art.lap("prop_wall_art:79")
	if bool(RoomBuild.side(room, side).get("drawn", false)):
		LapSpy_prop_wall_art.lap("prop_wall_art:80")
		return baked_stretches(room, side)
	LapSpy_prop_wall_art.lap("prop_wall_art:81")
	var normal: Vector3 = room.normals[side]
	LapSpy_prop_wall_art.lap("prop_wall_art:82")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_wall_art.lap("prop_wall_art:83")
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
	LapSpy_prop_wall_art.lap("prop_wall_art:84")
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:85")
		var piece := child as MeshInstance3D
		LapSpy_prop_wall_art.lap("prop_wall_art:86")
		if piece == null or piece.mesh == null or not shown_under(piece, room.wall_groups[side]):
			LapSpy_prop_wall_art.lap("prop_wall_art:87")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:88")
		var box: AABB = RoomCeiling.box_in(piece, room)
		LapSpy_prop_wall_art.lap("prop_wall_art:89")
		var face: float = INF
		LapSpy_prop_wall_art.lap("prop_wall_art:90")
		var from: float = INF
		LapSpy_prop_wall_art.lap("prop_wall_art:91")
		var to: float = -INF
		LapSpy_prop_wall_art.lap("prop_wall_art:92")
		for corner: int in range(8):
			LapSpy_prop_wall_art.lap("prop_wall_art:93")
			var point: Vector3 = box.get_endpoint(corner)
			LapSpy_prop_wall_art.lap("prop_wall_art:94")
			face = minf(face, point.dot(normal))
			LapSpy_prop_wall_art.lap("prop_wall_art:95")
			from = minf(from, point.dot(tangent))
			LapSpy_prop_wall_art.lap("prop_wall_art:96")
			to = maxf(to, point.dot(tangent))
		LapSpy_prop_wall_art.lap("prop_wall_art:97")
		if face >= Grid.SIZE / 2 - 0.1:
			LapSpy_prop_wall_art.lap("prop_wall_art:98")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:99")
		result.append({"kind": RoomSides.piece_kind(piece), "kit": str(piece.get_meta("wall_kit", kit)), "face": face,
			"from": from, "to": to, "top": box.end.y})
	LapSpy_prop_wall_art.lap("prop_wall_art:101")
	return result

static func baked_stretches(room: MapRoomView, side: int) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:104")
	var spans: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:105")
	var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
	LapSpy_prop_wall_art.lap("prop_wall_art:106")
	var facts: Dictionary = RoomBuild.side(room, side)
	LapSpy_prop_wall_art.lap("prop_wall_art:107")
	var top: float = RoomBuild.wall_top(room, side)
	LapSpy_prop_wall_art.lap("prop_wall_art:108")
	for span: Dictionary in TypedRead.arr(facts, "stretches"):
		LapSpy_prop_wall_art.lap("prop_wall_art:109")
		var stretch: Dictionary = span.duplicate()
		LapSpy_prop_wall_art.lap("prop_wall_art:110")
		stretch["kit"] = kit
		LapSpy_prop_wall_art.lap("prop_wall_art:111")
		if top > ART_LEAST_WALL:
			LapSpy_prop_wall_art.lap("prop_wall_art:112")
			stretch["top"] = top
		LapSpy_prop_wall_art.lap("prop_wall_art:113")
		spans.append(stretch)
	LapSpy_prop_wall_art.lap("prop_wall_art:114")
	return overlaid(spans, wall_parts(room, side))

static func wall_parts(room: MapRoomView, side: int) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:117")
	var none: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:118")
	if room == null or side < 0 or side >= room.built_facts.wall_parts.size():
		LapSpy_prop_wall_art.lap("prop_wall_art:119")
		return none
	LapSpy_prop_wall_art.lap("prop_wall_art:120")
	var out: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:121")
	out.assign(room.built_facts.wall_parts[side])
	LapSpy_prop_wall_art.lap("prop_wall_art:122")
	return out

static func wall_parts_for(room: MapRoomView, catalogue: MapCatalogue, side: int) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:125")
	var none: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:126")
	if catalogue == null or not catalogue.room_table.has(room.id):
		LapSpy_prop_wall_art.lap("prop_wall_art:127")
		return none
	LapSpy_prop_wall_art.lap("prop_wall_art:128")
	if not plan_draws(catalogue, room.id, RoomBuild.side(room, side)):
		LapSpy_prop_wall_art.lap("prop_wall_art:129")
		return piece_parts(catalogue, room.id, side)
	LapSpy_prop_wall_art.lap("prop_wall_art:130")
	if pieces_of(catalogue) == null:
		LapSpy_prop_wall_art.lap("prop_wall_art:131")
		return none
	LapSpy_prop_wall_art.lap("prop_wall_art:132")
	var rect: Rect2 = catalogue.layout.rect_of(room.id)
	LapSpy_prop_wall_art.lap("prop_wall_art:133")
	var cells: Vector2 = Vector2(rect.size.y, rect.size.x) if side % 2 == 0 else rect.size
	LapSpy_prop_wall_art.lap("prop_wall_art:134")
	var finish := TypedRead.dict(BuildingIndex.resolved(catalogue, "finishes"), room.id)
	LapSpy_prop_wall_art.lap("prop_wall_art:135")
	return house_parts(finish.merged({"windows": {side: HouseWays.windows_ever(finish, room.id, side)}}, true), side,
		outer_side(catalogue, room.id, side), cells)

static func pieces_of(catalogue: MapCatalogue) -> SidePieces:
	LapSpy_prop_wall_art.lap("prop_wall_art:139")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_prop_wall_art.lap("prop_wall_art:140")
	return SidePieces.of(ways) if ways != null and ways.loaded() else null

static func plan_draws(catalogue: MapCatalogue, id: String, wall: Dictionary) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:143")
	return BuildingIndex.resolved(catalogue, "sockets").has(id) and not bool(wall.get("outside_model", false))

static func piece_parts(catalogue: MapCatalogue, id: String, side: int) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:146")
	var none: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:147")
	var pieces: SidePieces = pieces_of(catalogue)
	LapSpy_prop_wall_art.lap("prop_wall_art:148")
	return pieces.wall_parts(BakedEdges.of(catalogue), catalogue.layout, id, side) if pieces != null else none

static func kit_glazed(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:151")
	return piece_parts(catalogue, id, side).any(func(part: Dictionary) -> bool: return str(part["kind"]) == "window")

static func outer_side(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:154")
	var pieces: SidePieces = pieces_of(catalogue)
	LapSpy_prop_wall_art.lap("prop_wall_art:155")
	if pieces == null:
		LapSpy_prop_wall_art.lap("prop_wall_art:156")
		return false
	LapSpy_prop_wall_art.lap("prop_wall_art:157")
	var finishes: Dictionary = BuildingIndex.resolved(catalogue, "finishes")
	LapSpy_prop_wall_art.lap("prop_wall_art:158")
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, side):
		LapSpy_prop_wall_art.lap("prop_wall_art:159")
		if not Array(SidePieces.rooms_of(key)).any(func(other: String) -> bool: return other != id and finishes.has(other)):
			LapSpy_prop_wall_art.lap("prop_wall_art:160")
			return true
	LapSpy_prop_wall_art.lap("prop_wall_art:161")
	return false

static func house_parts(finish: Dictionary, side: int, outer: bool, cells: Vector2) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:164")
	var half: float = Grid.SIZE / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:165")
	var face: float = half - HouseKitCrown.PROUD / cells.y
	LapSpy_prop_wall_art.lap("prop_wall_art:166")
	var framed: bool = outer and not TypedRead.arr(finish, "framing").is_empty()
	LapSpy_prop_wall_art.lap("prop_wall_art:167")
	var parts: Array[Dictionary] = [{"from": -half, "to": half, "face": face, "kind": "beam" if framed else "wall"}]
	LapSpy_prop_wall_art.lap("prop_wall_art:168")
	for glass: Rect2 in (TypedRead.dict(finish, "windows").get(side, []) if outer else []):
		LapSpy_prop_wall_art.lap("prop_wall_art:169")
		var hole: Rect2 = glass.grow(WINDOW_TRIM)
		LapSpy_prop_wall_art.lap("prop_wall_art:170")
		parts.append({"from": -hole.end.x / cells.x, "to": -hole.position.x / cells.x, "face": face, "kind": "window"})
	LapSpy_prop_wall_art.lap("prop_wall_art:171")
	return parts

static func overlaid(spans: Array[Dictionary], parts: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:174")
	var result: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:175")
	for span: Dictionary in spans:
		LapSpy_prop_wall_art.lap("prop_wall_art:176")
		if not str(span["kind"]) in PLAIN_WALL:
			LapSpy_prop_wall_art.lap("prop_wall_art:177")
			result.append(span)
			LapSpy_prop_wall_art.lap("prop_wall_art:178")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:179")
		var low: float = float(span["from"])
		LapSpy_prop_wall_art.lap("prop_wall_art:180")
		var high: float = float(span["to"])
		LapSpy_prop_wall_art.lap("prop_wall_art:181")
		var cuts: Array[float] = [low, high]
		LapSpy_prop_wall_art.lap("prop_wall_art:182")
		for part: Dictionary in parts:
			LapSpy_prop_wall_art.lap("prop_wall_art:183")
			for at: float in [float(part["from"]), float(part["to"])]:
				LapSpy_prop_wall_art.lap("prop_wall_art:184")
				if at > low and at < high:
					LapSpy_prop_wall_art.lap("prop_wall_art:185")
					cuts.append(at)
		LapSpy_prop_wall_art.lap("prop_wall_art:186")
		cuts.sort()
		LapSpy_prop_wall_art.lap("prop_wall_art:187")
		var last: Dictionary = {}
		LapSpy_prop_wall_art.lap("prop_wall_art:188")
		for index: int in range(cuts.size() - 1):
			LapSpy_prop_wall_art.lap("prop_wall_art:189")
			var middle: float = (cuts[index] + cuts[index + 1]) / 2.0
			LapSpy_prop_wall_art.lap("prop_wall_art:190")
			var piece: Dictionary = span.duplicate()
			LapSpy_prop_wall_art.lap("prop_wall_art:191")
			var over: Array[Dictionary] = parts.filter(func(part: Dictionary) -> bool: return float(part["from"]) < middle and float(part["to"]) > middle)
			LapSpy_prop_wall_art.lap("prop_wall_art:192")
			if not over.is_empty():
				LapSpy_prop_wall_art.lap("prop_wall_art:193")
				piece["rough"] = over.any(func(part: Dictionary) -> bool: return bool(part.get("rough", false)))
				LapSpy_prop_wall_art.lap("prop_wall_art:194")
				piece["face"] = over.map(func(part: Dictionary) -> float: return float(part["face"])).min()
				LapSpy_prop_wall_art.lap("prop_wall_art:195")
				for kind: String in PART_KINDS:
					LapSpy_prop_wall_art.lap("prop_wall_art:196")
					if over.any(func(part: Dictionary) -> bool: return str(part["kind"]) == kind):
						LapSpy_prop_wall_art.lap("prop_wall_art:197")
						piece["kind"] = kind
			LapSpy_prop_wall_art.lap("prop_wall_art:198")
			piece["from"] = cuts[index]
			LapSpy_prop_wall_art.lap("prop_wall_art:199")
			piece["to"] = cuts[index + 1]
			LapSpy_prop_wall_art.lap("prop_wall_art:200")
			if cuts[index + 1] - cuts[index] < 0.001:
				LapSpy_prop_wall_art.lap("prop_wall_art:201")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:202")
			if not last.is_empty() and last["kind"] == piece["kind"] and is_equal_approx(float(last["face"]), float(piece["face"])):
				LapSpy_prop_wall_art.lap("prop_wall_art:203")
				last["to"] = piece["to"]
				LapSpy_prop_wall_art.lap("prop_wall_art:204")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:205")
			last = piece
			LapSpy_prop_wall_art.lap("prop_wall_art:206")
			result.append(piece)
	LapSpy_prop_wall_art.lap("prop_wall_art:207")
	return result

const PART_KINDS: Array[String] = ["wall", "pier", "beam", "window"]
const WINDOW_TRIM: float = 0.27
const ART_LEAST_WALL: float = 0.3

static func shown_under(piece: Node3D, group: Node) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:214")
	var walk: Node = piece
	LapSpy_prop_wall_art.lap("prop_wall_art:215")
	while walk != null and walk != group:
		LapSpy_prop_wall_art.lap("prop_wall_art:216")
		if walk is Node3D and not (walk as Node3D).visible:
			LapSpy_prop_wall_art.lap("prop_wall_art:217")
			return false
		LapSpy_prop_wall_art.lap("prop_wall_art:218")
		walk = walk.get_parent()
	LapSpy_prop_wall_art.lap("prop_wall_art:219")
	return true

static func opening_stretch(stretch: Dictionary) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:222")
	var kind: String = str(stretch["kind"])
	LapSpy_prop_wall_art.lap("prop_wall_art:223")
	if kind in PLAIN_WALL or kind == "pier":
		LapSpy_prop_wall_art.lap("prop_wall_art:224")
		return false
	LapSpy_prop_wall_art.lap("prop_wall_art:225")
	if kind == "wall_detail":
		LapSpy_prop_wall_art.lap("prop_wall_art:226")
		return WallKits.windowed(str(stretch.get("kit", "")))
	LapSpy_prop_wall_art.lap("prop_wall_art:227")
	return true

static func fresco_slot(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], toward: String) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:230")
	var named: int = BakedRooms.SIDES.find(toward) if not toward.is_empty() else -1
	LapSpy_prop_wall_art.lap("prop_wall_art:231")
	var tries: Array[Array] = [[FRESCO_SIZE.x, false, true], [FRESCO_NARROW, false, true], [FRESCO_SIZE.x, false, false],
		[FRESCO_NARROW, false, false], [FRESCO_SIZE.x, true, true], [FRESCO_NARROW, true, false]]
	LapSpy_prop_wall_art.lap("prop_wall_art:233")
	for attempt: Array in tries:
		LapSpy_prop_wall_art.lap("prop_wall_art:234")
		var width: float = attempt[0]
		LapSpy_prop_wall_art.lap("prop_wall_art:235")
		var over_detail: bool = attempt[1]
		LapSpy_prop_wall_art.lap("prop_wall_art:236")
		var in_sight: bool = attempt[2]
		LapSpy_prop_wall_art.lap("prop_wall_art:237")
		var best: Dictionary = {}
		LapSpy_prop_wall_art.lap("prop_wall_art:238")
		var best_score: float = -INF
		LapSpy_prop_wall_art.lap("prop_wall_art:239")
		for side: int in range(4):
			LapSpy_prop_wall_art.lap("prop_wall_art:240")
			if side >= sides.size() or sides[side]["kind"] == "none" or PropSlots.way_through(room, side):
				LapSpy_prop_wall_art.lap("prop_wall_art:241")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:242")
			var stretches: Array[Dictionary] = wall_stretches(room, side)
			LapSpy_prop_wall_art.lap("prop_wall_art:243")
			if stretches.is_empty():
				LapSpy_prop_wall_art.lap("prop_wall_art:244")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:245")
			var normal: Vector3 = room.normals[side]
			LapSpy_prop_wall_art.lap("prop_wall_art:246")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_prop_wall_art.lap("prop_wall_art:247")
			var centres: Array[float] = [0.0]
			LapSpy_prop_wall_art.lap("prop_wall_art:248")
			for stretch: Dictionary in stretches:
				LapSpy_prop_wall_art.lap("prop_wall_art:249")
				if opening_stretch(stretch):
					LapSpy_prop_wall_art.lap("prop_wall_art:250")
					continue
				LapSpy_prop_wall_art.lap("prop_wall_art:251")
				var from: float = float(stretch["from"])
				LapSpy_prop_wall_art.lap("prop_wall_art:252")
				var to: float = float(stretch["to"])
				LapSpy_prop_wall_art.lap("prop_wall_art:253")
				centres.append_array([(from + to) / 2.0, from + width / 2.0, to - width / 2.0])
				LapSpy_prop_wall_art.lap("prop_wall_art:254")
				for other: Dictionary in stretches:
					LapSpy_prop_wall_art.lap("prop_wall_art:255")
					if not opening_stretch(other):
						LapSpy_prop_wall_art.lap("prop_wall_art:256")
						centres.append(((from + to) / 2.0 + (float(other["from"]) + float(other["to"])) / 2.0) / 2.0)
			LapSpy_prop_wall_art.lap("prop_wall_art:257")
			for centre: float in centres:
				LapSpy_prop_wall_art.lap("prop_wall_art:258")
				var face: float = fresco_face(stretches, centre, width, over_detail)
				LapSpy_prop_wall_art.lap("prop_wall_art:259")
				if is_nan(face) or (in_sight and hidden_fresco(taken, normal, tangent, face, centre, width)):
					LapSpy_prop_wall_art.lap("prop_wall_art:260")
					continue
				LapSpy_prop_wall_art.lap("prop_wall_art:261")
				var opposite: int = (side + 2) % 4
				LapSpy_prop_wall_art.lap("prop_wall_art:262")
				var score: float = -absf(centre) * 0.2 - 2.0 * against_fresco(taken, normal, tangent, face, centre, width)
				LapSpy_prop_wall_art.lap("prop_wall_art:263")
				if side == named:
					LapSpy_prop_wall_art.lap("prop_wall_art:264")
					score += 10.0
				LapSpy_prop_wall_art.lap("prop_wall_art:265")
				if opposite < sides.size() and bool(sides[opposite]["opening"]):
					LapSpy_prop_wall_art.lap("prop_wall_art:266")
					score += 3.0
				LapSpy_prop_wall_art.lap("prop_wall_art:267")
				if not bool(sides[side]["opening"]):
					LapSpy_prop_wall_art.lap("prop_wall_art:268")
					score += 1.0
				LapSpy_prop_wall_art.lap("prop_wall_art:269")
				if score > best_score:
					LapSpy_prop_wall_art.lap("prop_wall_art:270")
					best_score = score
					LapSpy_prop_wall_art.lap("prop_wall_art:271")
					best = {"position": normal * (face - FRESCO_OFF_WALL) + tangent * centre, "yaw": PropSlots.facing(-normal),
						"side": side, "lane_ok": false, "fresco": width}
		LapSpy_prop_wall_art.lap("prop_wall_art:273")
		if not best.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:274")
			return best
	LapSpy_prop_wall_art.lap("prop_wall_art:275")
	return {}

static func fresco_face(stretches: Array[Dictionary], centre: float, width: float, over_detail: bool = false) -> float:
	LapSpy_prop_wall_art.lap("prop_wall_art:278")
	var from: float = centre - width / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:279")
	var to: float = centre + width / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:280")
	var face: float = INF
	LapSpy_prop_wall_art.lap("prop_wall_art:281")
	var covered: Array[Vector2] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:282")
	for stretch: Dictionary in stretches:
		LapSpy_prop_wall_art.lap("prop_wall_art:283")
		var lo: float = maxf(from, float(stretch["from"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:284")
		var hi: float = minf(to, float(stretch["to"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:285")
		if hi - lo <= 0.05:
			LapSpy_prop_wall_art.lap("prop_wall_art:286")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:287")
		if opening_stretch(stretch) or (not over_detail and not str(stretch["kind"]) in PLAIN_WALL):
			LapSpy_prop_wall_art.lap("prop_wall_art:288")
			return NAN
		LapSpy_prop_wall_art.lap("prop_wall_art:289")
		face = minf(face, float(stretch["face"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:290")
		covered.append(Vector2(lo, hi))
	LapSpy_prop_wall_art.lap("prop_wall_art:291")
	covered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	LapSpy_prop_wall_art.lap("prop_wall_art:292")
	var reached: float = from
	LapSpy_prop_wall_art.lap("prop_wall_art:293")
	for span: Vector2 in covered:
		LapSpy_prop_wall_art.lap("prop_wall_art:294")
		if span.x > reached + 0.1:
			LapSpy_prop_wall_art.lap("prop_wall_art:295")
			return NAN
		LapSpy_prop_wall_art.lap("prop_wall_art:296")
		reached = maxf(reached, span.y)
	LapSpy_prop_wall_art.lap("prop_wall_art:297")
	return face if reached >= to - 0.1 and face < INF else NAN

static func hidden_fresco(taken: Array[Vector3], normal: Vector3, tangent: Vector3, face: float, centre: float, width: float) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:300")
	var target := Vector2((normal * face + tangent * centre).x, (normal * face + tangent * centre).z)
	LapSpy_prop_wall_art.lap("prop_wall_art:301")
	var start: Vector2 = target.normalized() * FRESCO_LOOK_FROM
	LapSpy_prop_wall_art.lap("prop_wall_art:302")
	for circle: Vector3 in taken:
		LapSpy_prop_wall_art.lap("prop_wall_art:303")
		if circle.z < FRESCO_HIDES:
			LapSpy_prop_wall_art.lap("prop_wall_art:304")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:305")
		var point := Vector2(circle.x, circle.y)
		LapSpy_prop_wall_art.lap("prop_wall_art:306")
		var depth: float = Vector3(circle.x, 0.0, circle.y).dot(normal)
		LapSpy_prop_wall_art.lap("prop_wall_art:307")
		if depth > face - FRESCO_AGAINST:
			LapSpy_prop_wall_art.lap("prop_wall_art:308")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:309")
		if Geometry2D.get_closest_point_to_segment(point, start, target).distance_to(point) < circle.z:
			LapSpy_prop_wall_art.lap("prop_wall_art:310")
			return true
	LapSpy_prop_wall_art.lap("prop_wall_art:311")
	return false

static func against_fresco(taken: Array[Vector3], normal: Vector3, tangent: Vector3, face: float, centre: float, width: float) -> int:
	LapSpy_prop_wall_art.lap("prop_wall_art:314")
	var count: int = 0
	LapSpy_prop_wall_art.lap("prop_wall_art:315")
	for circle: Vector3 in taken:
		LapSpy_prop_wall_art.lap("prop_wall_art:316")
		var point := Vector3(circle.x, 0.0, circle.y)
		LapSpy_prop_wall_art.lap("prop_wall_art:317")
		var depth: float = point.dot(normal)
		LapSpy_prop_wall_art.lap("prop_wall_art:318")
		if depth <= face - FRESCO_AGAINST or depth > face + 1.0:
			LapSpy_prop_wall_art.lap("prop_wall_art:319")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:320")
		if absf(point.dot(tangent) - centre) < width / 2.0 + circle.z:
			LapSpy_prop_wall_art.lap("prop_wall_art:321")
			count += 1
	LapSpy_prop_wall_art.lap("prop_wall_art:322")
	return count

const FRESCO_HIDES: float = 0.4
const FRESCO_AGAINST: float = 1.2
const FRESCO_LOOK_FROM: float = 1.5

static func lay_fresco(holder: Node3D, width: float) -> void:
	LapSpy_prop_wall_art.lap("prop_wall_art:329")
	var flat: bool = false
	LapSpy_prop_wall_art.lap("prop_wall_art:330")
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:331")
		var quad := (child as MeshInstance3D).mesh as QuadMesh
		LapSpy_prop_wall_art.lap("prop_wall_art:332")
		flat = flat or (quad != null and quad.size.x >= FRESCO_PANEL_LEAST)
	LapSpy_prop_wall_art.lap("prop_wall_art:333")
	if flat:
		LapSpy_prop_wall_art.lap("prop_wall_art:334")
		var height: float = minf(FRESCO_SIZE.y, width * FRESCO_SIZE.y / FRESCO_SIZE.x * 1.25)
		LapSpy_prop_wall_art.lap("prop_wall_art:335")
		var top: float = PropSlots.hang_top(FRESCO_FOOT + height)
		LapSpy_prop_wall_art.lap("prop_wall_art:336")
		lay_art(holder, {"centre": 0.0, "width": width, "foot": maxf(0.3, top - height), "top": top, "face": 0.0, "band": false, "drawn": 1.0})
	LapSpy_prop_wall_art.lap("prop_wall_art:337")
	CaveWallArt.onto_rock(holder)

const ON_ROCK: Array[String] = ["relief", "runes", "fresco", "scrawls", "carved_band", "mosaic", "painting", "wall_painting", "frieze"]
const WALL_ART_KINDS: Array[String] = [MURAL, "wall_painting", "wall_relief"]
const LAYOUT: JSON = preload("res://data/props/mural_layout.json")
const ART_KEEP: float = 0.35
const ART_CLEARS: float = 2.0

static func wall_art(key: String) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:346")
	var entry: Variant = ((RoomCeiling.MURALS.data as Dictionary).get("walls", {}) as Dictionary).get(key)
	LapSpy_prop_wall_art.lap("prop_wall_art:347")
	return entry if entry is Dictionary else {}

static func read_wall_art(entry: Dictionary, items: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:350")
	var off: Array = entry.get("props_off", [])
	LapSpy_prop_wall_art.lap("prop_wall_art:351")
	var moved: Dictionary = entry.get("props_to", {})
	LapSpy_prop_wall_art.lap("prop_wall_art:352")
	var kept: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:353")
	var baked_faded: bool = false
	LapSpy_prop_wall_art.lap("prop_wall_art:354")
	var baked_few: bool = false
	LapSpy_prop_wall_art.lap("prop_wall_art:355")
	for item: Dictionary in items:
		LapSpy_prop_wall_art.lap("prop_wall_art:356")
		var hands: bool = bool(item.get("authored", false)) or bool(item.get("by_hand", false))
		LapSpy_prop_wall_art.lap("prop_wall_art:357")
		var kind: String = PropNames.kind_of(str(item["prop"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:358")
		if not hands and (kind in WALL_ART_KINDS or str(item["id"]) in off):
			LapSpy_prop_wall_art.lap("prop_wall_art:359")
			if kind in WALL_ART_KINDS:
				LapSpy_prop_wall_art.lap("prop_wall_art:360")
				baked_faded = baked_faded or bool(item.get("faded", false))
				LapSpy_prop_wall_art.lap("prop_wall_art:361")
				baked_few = baked_few or bool(item.get("few", false))
			LapSpy_prop_wall_art.lap("prop_wall_art:362")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:363")
		if not hands and moved.has(str(item["id"])):
			LapSpy_prop_wall_art.lap("prop_wall_art:364")
			item = item.duplicate()
			LapSpy_prop_wall_art.lap("prop_wall_art:365")
			item["prop"] = str(item["prop"]).get_slice("@", 0) + "@" + str(moved[str(item["id"])])
		LapSpy_prop_wall_art.lap("prop_wall_art:366")
		kept.append(item)
	LapSpy_prop_wall_art.lap("prop_wall_art:367")
	if bool(entry.get("none", false)):
		LapSpy_prop_wall_art.lap("prop_wall_art:368")
		return kept
	LapSpy_prop_wall_art.lap("prop_wall_art:369")
	var index: int = 0
	LapSpy_prop_wall_art.lap("prop_wall_art:370")
	for piece: Variant in entry.get("pieces", []):
		LapSpy_prop_wall_art.lap("prop_wall_art:371")
		var art: Dictionary = (piece as Dictionary).duplicate()
		LapSpy_prop_wall_art.lap("prop_wall_art:372")
		if baked_faded:
			LapSpy_prop_wall_art.lap("prop_wall_art:373")
			art["faded"] = true
		LapSpy_prop_wall_art.lap("prop_wall_art:374")
		if baked_few:
			LapSpy_prop_wall_art.lap("prop_wall_art:375")
			art["few"] = true
		LapSpy_prop_wall_art.lap("prop_wall_art:376")
		var evidence: String = "FEAT.17 reading of the words (data/props/murals.json walls): \"%s\"" % str(art.get("quote", ""))
		LapSpy_prop_wall_art.lap("prop_wall_art:377")
		var named: Array = art.get("sides", ["any"])
		LapSpy_prop_wall_art.lap("prop_wall_art:378")
		var medium: String = str(art.get("medium", "fresco"))
		LapSpy_prop_wall_art.lap("prop_wall_art:379")
		var picture: String = str(art.get("picture", ""))
		LapSpy_prop_wall_art.lap("prop_wall_art:380")
		if medium == "framed_painting" or (picture.is_empty() and medium == "runes" and str(art.get("culture", "")) in ["dwarven", "dwarven_defaced"]):
			LapSpy_prop_wall_art.lap("prop_wall_art:381")
			var built: String = "wall_painting" if medium == "framed_painting" else "wall_relief:runes"
			LapSpy_prop_wall_art.lap("prop_wall_art:382")
			for side: Variant in named:
				LapSpy_prop_wall_art.lap("prop_wall_art:383")
				var at: String = "" if str(side) in ["any", "all"] else "@" + str(side)
				LapSpy_prop_wall_art.lap("prop_wall_art:384")
				kept.append({"prop": built + at, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false})
				LapSpy_prop_wall_art.lap("prop_wall_art:385")
				index += 1
			LapSpy_prop_wall_art.lap("prop_wall_art:386")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:387")
		if picture.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:388")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:389")
		kept.append({"prop": MURAL, "id": "reading:wall_art#%d" % index, "origin": "reading", "evidence": evidence, "authored": false, "art": art})
		LapSpy_prop_wall_art.lap("prop_wall_art:390")
		index += 1
	LapSpy_prop_wall_art.lap("prop_wall_art:391")
	return kept

static func walls_of(room: MapRoomView) -> Array[Array]:
	LapSpy_prop_wall_art.lap("prop_wall_art:394")
	var walls: Array[Array] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:395")
	for side: int in range(4):
		LapSpy_prop_wall_art.lap("prop_wall_art:396")
		walls.append(wall_stretches(room, side))
	LapSpy_prop_wall_art.lap("prop_wall_art:397")
	return walls

static func art_runs(room: MapRoomView, side: int, walls: Array[Array], covered: Array[Dictionary] = []) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:400")
	if walls[side].is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:401")
		return []
	LapSpy_prop_wall_art.lap("prop_wall_art:402")
	var normal: Vector3 = room.normals[side]
	LapSpy_prop_wall_art.lap("prop_wall_art:403")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_wall_art.lap("prop_wall_art:404")
	var ends := Vector2(-INF, INF)
	LapSpy_prop_wall_art.lap("prop_wall_art:405")
	for other: int in [(side + 1) % 4, (side + 3) % 4]:
		LapSpy_prop_wall_art.lap("prop_wall_art:406")
		var toward: float = room.normals[other].dot(tangent) if other < room.normals.size() else 0.0
		LapSpy_prop_wall_art.lap("prop_wall_art:407")
		for stretch: Dictionary in walls[other]:
			LapSpy_prop_wall_art.lap("prop_wall_art:408")
			if toward > 0.9:
				LapSpy_prop_wall_art.lap("prop_wall_art:409")
				ends.y = minf(ends.y, float(stretch["face"]))
			elif toward < -0.9:
				LapSpy_prop_wall_art.lap("prop_wall_art:411")
				ends.x = maxf(ends.x, -float(stretch["face"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:412")
	var laid: Array[Vector2] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:413")
	for art: Dictionary in covered:
		LapSpy_prop_wall_art.lap("prop_wall_art:414")
		if (art["normal"] as Vector3).dot(normal) > 0.99:
			LapSpy_prop_wall_art.lap("prop_wall_art:415")
			laid.append(Vector2(float(art["from"]), float(art["to"])))
	LapSpy_prop_wall_art.lap("prop_wall_art:416")
	return free_runs(walls[side], ends, laid)

static func free_runs(stretches: Array[Dictionary], ends: Vector2, laid: Array[Vector2] = []) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:419")
	var ordered: Array[Dictionary] = stretches.duplicate()
	LapSpy_prop_wall_art.lap("prop_wall_art:420")
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["from"]) < float(b["from"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:421")
	var gaps: Array[Vector2] = laid.duplicate()
	LapSpy_prop_wall_art.lap("prop_wall_art:422")
	var runs: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:423")
	for stretch: Dictionary in ordered:
		LapSpy_prop_wall_art.lap("prop_wall_art:424")
		if opening_stretch(stretch):
			LapSpy_prop_wall_art.lap("prop_wall_art:425")
			gaps.append(Vector2(float(stretch["from"]), float(stretch["to"])))
			LapSpy_prop_wall_art.lap("prop_wall_art:426")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:427")
		var plain: bool = str(stretch["kind"]) in PLAIN_WALL
		LapSpy_prop_wall_art.lap("prop_wall_art:428")
		var last: Dictionary = runs.back() if not runs.is_empty() else {}
		LapSpy_prop_wall_art.lap("prop_wall_art:429")
		var touches: bool = not last.is_empty() and float(stretch["from"]) <= float(last["to"]) + 0.1
		LapSpy_prop_wall_art.lap("prop_wall_art:430")
		var step: float = float(stretch["face"]) - float(last["face"]) if touches else 0.0
		LapSpy_prop_wall_art.lap("prop_wall_art:431")
		if touches and absf(step) <= ART_STEP:
			LapSpy_prop_wall_art.lap("prop_wall_art:432")
			last["to"] = maxf(float(last["to"]), float(stretch["to"]))
			LapSpy_prop_wall_art.lap("prop_wall_art:433")
			last["face"] = minf(float(last["face"]), float(stretch["face"]))
			LapSpy_prop_wall_art.lap("prop_wall_art:434")
			last["top"] = maxf(float(last["top"]), float(stretch.get("top", 0.0)))
			LapSpy_prop_wall_art.lap("prop_wall_art:435")
			last["plain"] = bool(last["plain"]) or plain
			LapSpy_prop_wall_art.lap("prop_wall_art:436")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:437")
		if touches and step > ART_STEP and not bool(last["plain"]):
			LapSpy_prop_wall_art.lap("prop_wall_art:438")
			last["pier"] = true
		LapSpy_prop_wall_art.lap("prop_wall_art:439")
		runs.append({"from": float(stretch["from"]), "to": float(stretch["to"]), "face": float(stretch["face"]),
			"top": float(stretch.get("top", 0.0)), "rough": bool(stretch.get("rough", false)), "plain": plain, "pier": touches and step < -ART_STEP and not plain})
	LapSpy_prop_wall_art.lap("prop_wall_art:441")
	var free: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:442")
	for run: Dictionary in runs:
		LapSpy_prop_wall_art.lap("prop_wall_art:443")
		var pieces: Array[Vector2] = [Vector2(maxf(float(run["from"]), ends.x), minf(float(run["to"]), ends.y))]
		LapSpy_prop_wall_art.lap("prop_wall_art:444")
		for gap: Vector2 in gaps:
			LapSpy_prop_wall_art.lap("prop_wall_art:445")
			var left: Array[Vector2] = []
			LapSpy_prop_wall_art.lap("prop_wall_art:446")
			for piece: Vector2 in pieces:
				LapSpy_prop_wall_art.lap("prop_wall_art:447")
				if gap.y <= piece.x or gap.x >= piece.y:
					LapSpy_prop_wall_art.lap("prop_wall_art:448")
					left.append(piece)
					LapSpy_prop_wall_art.lap("prop_wall_art:449")
					continue
				LapSpy_prop_wall_art.lap("prop_wall_art:450")
				left.append(Vector2(piece.x, gap.x))
				LapSpy_prop_wall_art.lap("prop_wall_art:451")
				left.append(Vector2(gap.y, piece.y))
			LapSpy_prop_wall_art.lap("prop_wall_art:452")
			pieces = left
		LapSpy_prop_wall_art.lap("prop_wall_art:453")
		for piece: Vector2 in pieces:
			LapSpy_prop_wall_art.lap("prop_wall_art:454")
			if piece.y - piece.x > ART_STEP:
				LapSpy_prop_wall_art.lap("prop_wall_art:455")
				free.append({"from": piece.x, "to": piece.y, "face": run["face"], "top": run["top"], "rough": run["rough"], "pier": run["pier"]})
	LapSpy_prop_wall_art.lap("prop_wall_art:456")
	var clear: Array[Dictionary] = free.filter(func(run: Dictionary) -> bool: return not bool(run["pier"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:457")
	return clear if not clear.is_empty() else free

const ART_STEP: float = 0.1

static func filled_with_art(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:462")
	var ways: BakedEdges = BakedEdges.of(catalogue) if catalogue != null else null
	LapSpy_prop_wall_art.lap("prop_wall_art:463")
	var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
	LapSpy_prop_wall_art.lap("prop_wall_art:464")
	return edge != null and TypedRead.flag(TypedRead.dict(edge.kit_facts, "kit_a" if edge.a == id else "kit_b"), "art")

static func close_windows(room: MapRoomView, side: int) -> void:
	LapSpy_prop_wall_art.lap("prop_wall_art:467")
	if side >= room.wall_groups.size() or room.wall_groups[side] == null:
		LapSpy_prop_wall_art.lap("prop_wall_art:468")
		return
	LapSpy_prop_wall_art.lap("prop_wall_art:469")
	var plain: MeshInstance3D = null
	LapSpy_prop_wall_art.lap("prop_wall_art:470")
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:471")
		var piece := child as MeshInstance3D
		LapSpy_prop_wall_art.lap("prop_wall_art:472")
		if piece != null and piece.mesh != null and piece.visible and RoomSides.piece_kind(piece) == "wall":
			LapSpy_prop_wall_art.lap("prop_wall_art:473")
			plain = piece
			LapSpy_prop_wall_art.lap("prop_wall_art:474")
			break
	LapSpy_prop_wall_art.lap("prop_wall_art:475")
	if plain == null:
		LapSpy_prop_wall_art.lap("prop_wall_art:476")
		return
	LapSpy_prop_wall_art.lap("prop_wall_art:477")
	for child: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:478")
		var piece := child as MeshInstance3D
		LapSpy_prop_wall_art.lap("prop_wall_art:479")
		if piece == null or piece.mesh == null or RoomSides.piece_kind(piece) != "wall_detail":
			LapSpy_prop_wall_art.lap("prop_wall_art:480")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:481")
		var kit: String = room.side_kits[side] if side < room.side_kits.size() else room.wall_kit
		LapSpy_prop_wall_art.lap("prop_wall_art:482")
		if not WallKits.windowed(str(piece.get_meta("wall_kit", kit))):
			LapSpy_prop_wall_art.lap("prop_wall_art:483")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:484")
		piece.mesh = plain.mesh
		LapSpy_prop_wall_art.lap("prop_wall_art:485")
		PieceSurfaces.wear_as(piece, plain)
		LapSpy_prop_wall_art.lap("prop_wall_art:486")
		if piece.has_meta("opaque_material"):
			LapSpy_prop_wall_art.lap("prop_wall_art:487")
			piece.set_meta("opaque_material", PieceSurfaces.own_override(piece))
		LapSpy_prop_wall_art.lap("prop_wall_art:488")
		WallPieceFacts.set_kind(piece, "wall")
		LapSpy_prop_wall_art.lap("prop_wall_art:489")
		piece.set_meta("window_closed", "FEAT.17: the words cover this wall with art")

static func art_band(height: String, wall: float, shapes: Vector2, numbers: Dictionary) -> Vector2:
	LapSpy_prop_wall_art.lap("prop_wall_art:492")
	var low: float = wall * float(numbers["foot_share"])
	LapSpy_prop_wall_art.lap("prop_wall_art:493")
	var high: float = wall * float(numbers["centre_head_share"])
	LapSpy_prop_wall_art.lap("prop_wall_art:494")
	var head: float = wall * float(numbers["head_share"])
	LapSpy_prop_wall_art.lap("prop_wall_art:495")
	var least: float = float(numbers["least_picture"]) / minf(shapes.x, 1.0)
	LapSpy_prop_wall_art.lap("prop_wall_art:496")
	match height:
		"floor_to_ceiling":
			LapSpy_prop_wall_art.lap("prop_wall_art:498")
			return Vector2(low, high)
		"upper":
			LapSpy_prop_wall_art.lap("prop_wall_art:500")
			return Vector2(maxf(low, minf(head, high - least)), high)
	LapSpy_prop_wall_art.lap("prop_wall_art:501")
	return Vector2(low, minf(high, maxf(head, low + least)))

static func art_shapes(choices: Array[Dictionary]) -> Vector2:
	LapSpy_prop_wall_art.lap("prop_wall_art:504")
	var aspects: Array = choices.map(func(choice: Dictionary) -> float: return float(choice["aspect"])).filter(func(aspect: float) -> bool: return aspect > 0.0)
	LapSpy_prop_wall_art.lap("prop_wall_art:505")
	return Vector2(aspects.min(), aspects.max()) if not aspects.is_empty() else Vector2.ONE

static func art_bays(runs: Array[Dictionary], cover: String, pictures: int, shapes: Vector2, drawn: float, numbers: Dictionary) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:508")
	var bays: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:509")
	if runs.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:510")
		return bays
	LapSpy_prop_wall_art.lap("prop_wall_art:511")
	var margin: float = float(numbers["margin"]) / drawn
	LapSpy_prop_wall_art.lap("prop_wall_art:512")
	var picture: float = float(numbers["least_picture"]) / drawn
	LapSpy_prop_wall_art.lap("prop_wall_art:513")
	var longest: Dictionary = runs[0]
	LapSpy_prop_wall_art.lap("prop_wall_art:514")
	var wall := Vector2(INF, -INF)
	LapSpy_prop_wall_art.lap("prop_wall_art:515")
	for run: Dictionary in runs:
		LapSpy_prop_wall_art.lap("prop_wall_art:516")
		wall = Vector2(minf(wall.x, float(run["from"])), maxf(wall.y, float(run["to"])))
		LapSpy_prop_wall_art.lap("prop_wall_art:517")
		if float(run["to"]) - float(run["from"]) > float(longest["to"]) - float(longest["from"]):
			LapSpy_prop_wall_art.lap("prop_wall_art:518")
			longest = run
	LapSpy_prop_wall_art.lap("prop_wall_art:519")
	if cover in WALL_COVERS:
		LapSpy_prop_wall_art.lap("prop_wall_art:520")
		for run: Dictionary in runs:
			LapSpy_prop_wall_art.lap("prop_wall_art:521")
			var length: float = float(run["to"]) - float(run["from"])
			LapSpy_prop_wall_art.lap("prop_wall_art:522")
			if length < picture + 2.0 * margin:
				LapSpy_prop_wall_art.lap("prop_wall_art:523")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:524")
			var count: int = clampi(ceili(length * drawn / float(numbers["most_bay"]) - 0.001), 1, maxi(1, pictures))
			LapSpy_prop_wall_art.lap("prop_wall_art:525")
			for index: int in range(count):
				LapSpy_prop_wall_art.lap("prop_wall_art:526")
				bays.append({"run": run, "from": float(run["from"]) + length * index / count, "to": float(run["from"]) + length * (index + 1) / count})
		LapSpy_prop_wall_art.lap("prop_wall_art:527")
		return bays
	LapSpy_prop_wall_art.lap("prop_wall_art:528")
	var room_for: float = float(longest["to"]) - float(longest["from"])
	LapSpy_prop_wall_art.lap("prop_wall_art:529")
	if room_for < picture + 2.0 * margin:
		LapSpy_prop_wall_art.lap("prop_wall_art:530")
		return bays
	LapSpy_prop_wall_art.lap("prop_wall_art:531")
	var wide: float = room_for
	LapSpy_prop_wall_art.lap("prop_wall_art:532")
	if cover != "large":
		LapSpy_prop_wall_art.lap("prop_wall_art:533")
		wide = minf(room_for, maxf(maxf(2.0, shapes.y) * picture + 2.0 * margin, (wall.y - wall.x) * float(numbers["small_share" if cover == "small" else "panel_share"])))
	LapSpy_prop_wall_art.lap("prop_wall_art:534")
	var middle: float = (float(longest["from"]) + float(longest["to"])) / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:535")
	bays.append({"run": longest, "from": middle - wide / 2.0, "to": middle + wide / 2.0})
	LapSpy_prop_wall_art.lap("prop_wall_art:536")
	return bays

static func art_places(room: MapRoomView, side: int, art: Dictionary, ceiling: float, choices: Array[Dictionary],
		walls: Array[Array], covered: Array[Dictionary]) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:540")
	var result: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:541")
	var numbers: Dictionary = (LAYOUT.data as Dictionary)["numbers"]
	LapSpy_prop_wall_art.lap("prop_wall_art:542")
	var normal: Vector3 = room.normals[side]
	LapSpy_prop_wall_art.lap("prop_wall_art:543")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_prop_wall_art.lap("prop_wall_art:544")
	var drawn: float = absf(normal.z) * room.scale.x + absf(normal.x) * room.scale.z
	LapSpy_prop_wall_art.lap("prop_wall_art:545")
	drawn = drawn if drawn > 0.01 else 1.0
	LapSpy_prop_wall_art.lap("prop_wall_art:546")
	var margin: float = float(numbers["margin"]) / drawn
	LapSpy_prop_wall_art.lap("prop_wall_art:547")
	var height: String = str(art.get("height", "eye_level"))
	LapSpy_prop_wall_art.lap("prop_wall_art:548")
	var to_metres := Vector2(room.scale.x, room.scale.z)
	LapSpy_prop_wall_art.lap("prop_wall_art:549")
	var shapes: Vector2 = art_shapes(choices)
	LapSpy_prop_wall_art.lap("prop_wall_art:550")
	var once: bool = choices.all(func(choice: Dictionary) -> bool: return bool(choice["once"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:551")
	var pictures: int = choices.size() if once else ART_PASSES
	LapSpy_prop_wall_art.lap("prop_wall_art:552")
	for bay: Dictionary in art_bays(art_runs(room, side, walls, covered), str(art.get("cover", "panel")), pictures, shapes, drawn, numbers):
		LapSpy_prop_wall_art.lap("prop_wall_art:553")
		var run: Dictionary = bay["run"]
		LapSpy_prop_wall_art.lap("prop_wall_art:554")
		var tops: Array = [float(run["top"]), ceiling].filter(func(top: float) -> bool: return top > ART_LEAST_WALL)
		LapSpy_prop_wall_art.lap("prop_wall_art:555")
		if tops.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:556")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:557")
		var wall: float = tops.min()
		LapSpy_prop_wall_art.lap("prop_wall_art:558")
		var band: Vector2 = art_band(height, wall, shapes, numbers)
		LapSpy_prop_wall_art.lap("prop_wall_art:559")
		var face: float = float(run["face"])
		LapSpy_prop_wall_art.lap("prop_wall_art:560")
		var ends: Array[Vector2] = []
		LapSpy_prop_wall_art.lap("prop_wall_art:561")
		for along: float in [float(bay["from"]) + margin, float(bay["to"]) - margin]:
			LapSpy_prop_wall_art.lap("prop_wall_art:562")
			var point: Vector3 = normal * face + tangent * along
			LapSpy_prop_wall_art.lap("prop_wall_art:563")
			ends.append(Vector2(point.x, point.z) * to_metres)
		LapSpy_prop_wall_art.lap("prop_wall_art:564")
		result.append({"side": side, "centre": (float(bay["from"]) + float(bay["to"])) / 2.0, "width": float(bay["to"]) - float(bay["from"]) - 2.0 * margin,
			"foot": band.x, "top": band.y, "face": face, "band": height == "upper", "eye": height == "eye_level",
			"wall": wall, "drawn": drawn, "ends": ends, "rough": run["rough"]})
	LapSpy_prop_wall_art.lap("prop_wall_art:567")
	return result

const WALL_COVERS: Array[String] = ["whole_wall", "band", "between_columns"]

static func art_sides(room: MapRoomView, sides: Array[Dictionary], taken: Array[Vector3], art: Dictionary,
		walls: Array[Array]) -> Array[int]:
	LapSpy_prop_wall_art.lap("prop_wall_art:573")
	var result: Array[int] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:574")
	var named: Array = art.get("sides", ["any"])
	LapSpy_prop_wall_art.lap("prop_wall_art:575")
	for side: int in range(4):
		LapSpy_prop_wall_art.lap("prop_wall_art:576")
		if side >= sides.size() or sides[side]["kind"] == "none" or PropSlots.way_through(room, side) or art_runs(room, side, walls).is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:577")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:578")
		if "all" in named or BakedRooms.SIDES[side] in named:
			LapSpy_prop_wall_art.lap("prop_wall_art:579")
			result.append(side)
	LapSpy_prop_wall_art.lap("prop_wall_art:580")
	if result.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:581")
		var slot: Dictionary = fresco_slot(room, sides, taken, "")
		LapSpy_prop_wall_art.lap("prop_wall_art:582")
		if not slot.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:583")
			result.append(int(slot["side"]))
	LapSpy_prop_wall_art.lap("prop_wall_art:584")
	return result

static func record_hand_mural(hung: Array[Dictionary], room: MapRoomView, holder: Node3D, item: Dictionary) -> void:
	LapSpy_prop_wall_art.lap("prop_wall_art:587")
	var to_metres := Vector2(room.scale.x, room.scale.z)
	LapSpy_prop_wall_art.lap("prop_wall_art:588")
	var box: AABB = holder.transform * MapProps.extent_of(holder)
	LapSpy_prop_wall_art.lap("prop_wall_art:589")
	var ends: Array[Vector2] = [Vector2(box.position.x, box.position.z) * to_metres, Vector2(box.end.x, box.end.z) * to_metres]
	LapSpy_prop_wall_art.lap("prop_wall_art:590")
	var side := PropSlots.nearest_side(room, holder.position)
	LapSpy_prop_wall_art.lap("prop_wall_art:591")
	for piece: String in TypedRead.arr(item, "pieces"):
		LapSpy_prop_wall_art.lap("prop_wall_art:592")
		hung.append({"ends": ends, "side": side, "picture": piece.trim_prefix("mural_"), "once": true})

static func place_wall_art(group: Node3D, room: MapRoomView, sides: Array[Dictionary], items: Array[Dictionary],
		taken: Array[Vector3], records: Array[Dictionary], hung: Array[Dictionary] = [], unplaced: Array[String] = [],
		catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:597")
	var covered: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:598")
	if not items.any(func(item: Dictionary) -> bool: return item.has("art")):
		LapSpy_prop_wall_art.lap("prop_wall_art:599")
		return covered
	LapSpy_prop_wall_art.lap("prop_wall_art:600")
	var walls: Array[Array] = walls_of(room)
	LapSpy_prop_wall_art.lap("prop_wall_art:601")
	var key := OverlayKeys.stable_key(catalogue, room.id) if catalogue != null else ""
	LapSpy_prop_wall_art.lap("prop_wall_art:602")
	var spec: Dictionary = PropNames.kind_row(MURAL)
	LapSpy_prop_wall_art.lap("prop_wall_art:603")
	var numbers: Dictionary = (LAYOUT.data as Dictionary)["numbers"]
	LapSpy_prop_wall_art.lap("prop_wall_art:604")
	var standing: Array[Vector3] = taken.duplicate()
	LapSpy_prop_wall_art.lap("prop_wall_art:605")
	standing.append_array(pinned_things(room, items))
	LapSpy_prop_wall_art.lap("prop_wall_art:606")
	for index: int in range(items.size()):
		LapSpy_prop_wall_art.lap("prop_wall_art:607")
		var item: Dictionary = items[index]
		LapSpy_prop_wall_art.lap("prop_wall_art:608")
		if not item.has("art"):
			LapSpy_prop_wall_art.lap("prop_wall_art:609")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:610")
		var art: Dictionary = item["art"]
		LapSpy_prop_wall_art.lap("prop_wall_art:611")
		var choices: Array[Dictionary] = art_choices(spec, art, room, catalogue, overlay, key)
		LapSpy_prop_wall_art.lap("prop_wall_art:612")
		var places: Array[Dictionary] = []
		LapSpy_prop_wall_art.lap("prop_wall_art:613")
		for side: int in ([] if choices.is_empty() else art_sides(room, sides, taken, art, walls)):
			LapSpy_prop_wall_art.lap("prop_wall_art:614")
			if filled_with_art(catalogue, room.id, side):
				LapSpy_prop_wall_art.lap("prop_wall_art:615")
				close_windows(room, side)
				LapSpy_prop_wall_art.lap("prop_wall_art:616")
				walls[side] = wall_stretches(room, side)
			LapSpy_prop_wall_art.lap("prop_wall_art:617")
			var normal: Vector3 = room.normals[side]
			LapSpy_prop_wall_art.lap("prop_wall_art:618")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_prop_wall_art.lap("prop_wall_art:619")
			var opposite: int = (side + 2) % 4
			LapSpy_prop_wall_art.lap("prop_wall_art:620")
			for at: Dictionary in art_places(room, side, art, art_wall_height(room, catalogue, overlay, normal), choices, walls, covered):
				LapSpy_prop_wall_art.lap("prop_wall_art:621")
				at["strength"] = float(numbers["faded_strength"]) if bool(art.get("faded", false)) else 1.0
				LapSpy_prop_wall_art.lap("prop_wall_art:622")
				at["facing"] = opposite < sides.size() and bool(sides[opposite]["opening"])
				LapSpy_prop_wall_art.lap("prop_wall_art:623")
				at["hidden"] = hidden_fresco(standing, normal, tangent, float(at["face"]), float(at["centre"]), float(at["width"]))
				LapSpy_prop_wall_art.lap("prop_wall_art:624")
				places.append(at)
		LapSpy_prop_wall_art.lap("prop_wall_art:625")
		places = art_order(places, numbers)
		LapSpy_prop_wall_art.lap("prop_wall_art:626")
		var given: Dictionary = choose_art(places, choices, hung, numbers)
		LapSpy_prop_wall_art.lap("prop_wall_art:627")
		if bool(art.get("few", false)):
			LapSpy_prop_wall_art.lap("prop_wall_art:628")
			given = first_places(given, int(numbers["few_pictures"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:629")
		for place: int in range(places.size()):
			LapSpy_prop_wall_art.lap("prop_wall_art:630")
			if not given.has(place):
				LapSpy_prop_wall_art.lap("prop_wall_art:631")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:632")
			var at: Dictionary = places[place]
			LapSpy_prop_wall_art.lap("prop_wall_art:633")
			var choice: Dictionary = choices[int(given[place])]
			LapSpy_prop_wall_art.lap("prop_wall_art:634")
			var side: int = int(at["side"])
			LapSpy_prop_wall_art.lap("prop_wall_art:635")
			var normal: Vector3 = room.normals[side]
			LapSpy_prop_wall_art.lap("prop_wall_art:636")
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			LapSpy_prop_wall_art.lap("prop_wall_art:637")
			var laid: Dictionary = framed(at, float(choice["aspect"]))
			LapSpy_prop_wall_art.lap("prop_wall_art:638")
			var slot: Dictionary = {"position": normal * (float(at["face"]) - FRESCO_OFF_WALL) + tangent * float(at["centre"]),
				"yaw": PropSlots.facing(-normal), "side": side, "wall_art": {"at": at, "rock": str(art.get("medium", "")) in ON_ROCK}}
			LapSpy_prop_wall_art.lap("prop_wall_art:640")
			var holder: Node3D = MapProps.place(group, {"place": "wall", "pieces": [{"piece": str(choice["piece"]), "height": 3.05}]}, "", slot, room)
			LapSpy_prop_wall_art.lap("prop_wall_art:641")
			hang(holder, slot["wall_art"])
			LapSpy_prop_wall_art.lap("prop_wall_art:642")
			holder.name = MURAL
			LapSpy_prop_wall_art.lap("prop_wall_art:643")
			for meta: Array in [["name", MURAL], ["kind", MURAL], ["appearance", ""], ["index", index], ["item", item["id"]],
					["origin", item["origin"]], ["evidence", str(item.get("evidence", ""))], ["authored", false], ["pinned", false],
					["footprint", 0.0], ["carries", []], ["scenery", false], ["movable", false], ["art", art], ["picture", str(choice["picture"])]]:
				LapSpy_prop_wall_art.lap("prop_wall_art:646")
				holder.set_meta(meta[0], meta[1])
			LapSpy_prop_wall_art.lap("prop_wall_art:647")
			records.append({"name": MURAL, "kind": MURAL, "position": slot["position"], "yaw": slot["yaw"], "place": "wall",
				"index": index, "item": item["id"], "origin": item["origin"], "pinned": false})
			LapSpy_prop_wall_art.lap("prop_wall_art:649")
			var from: float = float(laid["centre"]) - float(laid["width"]) / 2.0
			LapSpy_prop_wall_art.lap("prop_wall_art:650")
			var to: float = float(laid["centre"]) + float(laid["width"]) / 2.0
			LapSpy_prop_wall_art.lap("prop_wall_art:651")
			if not bool(laid["band"]):
				LapSpy_prop_wall_art.lap("prop_wall_art:652")
				var step: float = from + ART_KEEP
				LapSpy_prop_wall_art.lap("prop_wall_art:653")
				while step <= to - ART_KEEP + 0.01:
					LapSpy_prop_wall_art.lap("prop_wall_art:654")
					var point: Vector3 = normal * (float(laid["face"]) - ART_KEEP) + tangent * step
					LapSpy_prop_wall_art.lap("prop_wall_art:655")
					taken.append(Vector3(point.x, point.z, ART_KEEP))
					LapSpy_prop_wall_art.lap("prop_wall_art:656")
					step += ART_KEEP * 1.5
			LapSpy_prop_wall_art.lap("prop_wall_art:657")
			covered.append({"normal": normal, "tangent": tangent, "face": float(laid["face"]), "from": from, "to": to})
			LapSpy_prop_wall_art.lap("prop_wall_art:658")
			hung.append({"ends": at["ends"], "side": side, "picture": str(choice["picture"]), "once": bool(choice["once"])})
		LapSpy_prop_wall_art.lap("prop_wall_art:659")
		if given.is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:660")
			unplaced.append("%s:%s" % [MURAL, str(art.get("picture", art.get("medium", "")))])
			LapSpy_prop_wall_art.lap("prop_wall_art:661")
			(room.get_meta(PropFates.META, {}) as Dictionary)[str(item["id"])] = \
				"wall art with no wall to carry it" if places.is_empty() else "wall art left plain: no place holds a readable picture apart from its neighbours"
	LapSpy_prop_wall_art.lap("prop_wall_art:663")
	return covered

static func first_places(given: Dictionary, most: int) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:666")
	var kept: Dictionary = {}
	LapSpy_prop_wall_art.lap("prop_wall_art:667")
	var places: Array = given.keys()
	LapSpy_prop_wall_art.lap("prop_wall_art:668")
	places.sort()
	LapSpy_prop_wall_art.lap("prop_wall_art:669")
	for place: int in places.slice(0, most):
		LapSpy_prop_wall_art.lap("prop_wall_art:670")
		kept[place] = given[place]
	LapSpy_prop_wall_art.lap("prop_wall_art:671")
	return kept

static func pinned_things(room: MapRoomView, items: Array[Dictionary]) -> Array[Vector3]:
	LapSpy_prop_wall_art.lap("prop_wall_art:674")
	var things: Array[Vector3] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:675")
	for item: Dictionary in items:
		LapSpy_prop_wall_art.lap("prop_wall_art:676")
		var kind: Dictionary = PropNames.kind_row(PropNames.kind_of(str(item["prop"])))
		LapSpy_prop_wall_art.lap("prop_wall_art:677")
		if item["origin"] == "seeded" or not item.has("at") or str(kind.get("place", "")) in ["wall", "span"]:
			LapSpy_prop_wall_art.lap("prop_wall_art:678")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:679")
		var at: Vector3 = PropPlan.pinned(room.prop_plan, item)["position"]
		LapSpy_prop_wall_art.lap("prop_wall_art:680")
		things.append(Vector3(at.x, at.z, float(kind.get("footprint", 0.5)) * float(item.get("scale", 1.0))))
	LapSpy_prop_wall_art.lap("prop_wall_art:681")
	return things

static func framed(at: Dictionary, aspect: float) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:684")
	var fitted: Dictionary = at.duplicate()
	LapSpy_prop_wall_art.lap("prop_wall_art:685")
	if aspect <= 0.0:
		LapSpy_prop_wall_art.lap("prop_wall_art:686")
		return fitted
	LapSpy_prop_wall_art.lap("prop_wall_art:687")
	var drawn: float = float(at["drawn"])
	LapSpy_prop_wall_art.lap("prop_wall_art:688")
	var middle: float = (float(at["foot"]) + float(at["top"])) / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:689")
	var width: float = minf(float(at["width"]), (float(at["top"]) - float(at["foot"])) * aspect / drawn)
	LapSpy_prop_wall_art.lap("prop_wall_art:690")
	var high: float = width * drawn / aspect
	LapSpy_prop_wall_art.lap("prop_wall_art:691")
	fitted["width"] = width
	LapSpy_prop_wall_art.lap("prop_wall_art:692")
	fitted["foot"] = middle - high / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:693")
	fitted["top"] = middle + high / 2.0
	LapSpy_prop_wall_art.lap("prop_wall_art:694")
	return fitted

static func hang(holder: Node3D, wall_art: Dictionary) -> void:
	LapSpy_prop_wall_art.lap("prop_wall_art:697")
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:698")
		var panel := child as MeshInstance3D
		LapSpy_prop_wall_art.lap("prop_wall_art:699")
		if not KitLoad.paths_of(panel.mesh).is_empty():
			LapSpy_prop_wall_art.lap("prop_wall_art:700")
			panel.visible = false
			LapSpy_prop_wall_art.lap("prop_wall_art:701")
			return
	LapSpy_prop_wall_art.lap("prop_wall_art:702")
	if lay_art(holder, wall_art["at"]) and bool(wall_art["rock"]):
		LapSpy_prop_wall_art.lap("prop_wall_art:703")
		CaveWallArt.onto_rock(holder, bool((wall_art["at"] as Dictionary).get("rough", false)))

static func art_order(places: Array[Dictionary], numbers: Dictionary) -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:706")
	var ranked: Array[Array] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:707")
	var centre: int = -1
	LapSpy_prop_wall_art.lap("prop_wall_art:708")
	for place: int in range(places.size()):
		LapSpy_prop_wall_art.lap("prop_wall_art:709")
		var at: Dictionary = places[place]
		LapSpy_prop_wall_art.lap("prop_wall_art:710")
		var off: float = absf(float(at["centre"]) * float(at["drawn"]))
		LapSpy_prop_wall_art.lap("prop_wall_art:711")
		var side_centre: bool = true
		LapSpy_prop_wall_art.lap("prop_wall_art:712")
		for other: Dictionary in places:
			LapSpy_prop_wall_art.lap("prop_wall_art:713")
			if int(other["side"]) == int(at["side"]) and absf(float(other["centre"]) * float(other["drawn"])) < off - 0.001:
				LapSpy_prop_wall_art.lap("prop_wall_art:714")
				side_centre = false
		LapSpy_prop_wall_art.lap("prop_wall_art:715")
		ranked.append([(2 if bool(at.get("hidden", false)) else 0) + (0 if side_centre else 1), place])
		LapSpy_prop_wall_art.lap("prop_wall_art:716")
		if centre < 0:
			LapSpy_prop_wall_art.lap("prop_wall_art:717")
			centre = place
			LapSpy_prop_wall_art.lap("prop_wall_art:718")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:719")
		var best: Dictionary = places[centre]
		LapSpy_prop_wall_art.lap("prop_wall_art:720")
		if bool(at.get("hidden", false)) != bool(best.get("hidden", false)):
			LapSpy_prop_wall_art.lap("prop_wall_art:721")
			centre = centre if bool(at.get("hidden", false)) else place
		elif bool(at["facing"]) != bool(best["facing"]):
			LapSpy_prop_wall_art.lap("prop_wall_art:723")
			centre = place if bool(at["facing"]) else centre
		elif off < absf(float(best["centre"]) * float(best["drawn"])) - 0.001:
			LapSpy_prop_wall_art.lap("prop_wall_art:725")
			centre = place
	LapSpy_prop_wall_art.lap("prop_wall_art:726")
	if centre >= 0:
		LapSpy_prop_wall_art.lap("prop_wall_art:727")
		ranked[centre][0] = -1
		LapSpy_prop_wall_art.lap("prop_wall_art:728")
		var at: Dictionary = places[centre]
		LapSpy_prop_wall_art.lap("prop_wall_art:729")
		if bool(at["eye"]):
			LapSpy_prop_wall_art.lap("prop_wall_art:730")
			at["top"] = float(at["wall"]) * float(numbers["centre_head_share"])
	LapSpy_prop_wall_art.lap("prop_wall_art:731")
	ranked.sort_custom(art_before)
	LapSpy_prop_wall_art.lap("prop_wall_art:732")
	var result: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:733")
	for row: Array in ranked:
		LapSpy_prop_wall_art.lap("prop_wall_art:734")
		result.append(places[int(row[1])])
	LapSpy_prop_wall_art.lap("prop_wall_art:735")
	return result

static func choose_art(places: Array[Dictionary], choices: Array[Dictionary], hung: Array[Dictionary], numbers: Dictionary) -> Dictionary:
	LapSpy_prop_wall_art.lap("prop_wall_art:738")
	var least: float = float(numbers["least_picture"])
	LapSpy_prop_wall_art.lap("prop_wall_art:739")
	var reach: float = float(numbers["neighbour_reach"])
	LapSpy_prop_wall_art.lap("prop_wall_art:740")
	var fits: Array[Array] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:741")
	for at: Dictionary in places:
		LapSpy_prop_wall_art.lap("prop_wall_art:742")
		var room_w: float = float(at["width"]) * float(at["drawn"])
		LapSpy_prop_wall_art.lap("prop_wall_art:743")
		var room_h: float = float(at["top"]) - float(at["foot"])
		LapSpy_prop_wall_art.lap("prop_wall_art:744")
		var row: Array = []
		LapSpy_prop_wall_art.lap("prop_wall_art:745")
		for choice: int in range(choices.size()):
			LapSpy_prop_wall_art.lap("prop_wall_art:746")
			var aspect: float = float(choices[choice]["aspect"])
			LapSpy_prop_wall_art.lap("prop_wall_art:747")
			var w: float = room_w
			LapSpy_prop_wall_art.lap("prop_wall_art:748")
			var h: float = room_h
			LapSpy_prop_wall_art.lap("prop_wall_art:749")
			var misfit: float = 0.0
			LapSpy_prop_wall_art.lap("prop_wall_art:750")
			if aspect > 0.0 and room_w > 0.0 and room_h > 0.0:
				LapSpy_prop_wall_art.lap("prop_wall_art:751")
				w = minf(room_w, room_h * aspect)
				LapSpy_prop_wall_art.lap("prop_wall_art:752")
				h = w / aspect
				LapSpy_prop_wall_art.lap("prop_wall_art:753")
				misfit = snappedf(absf(log(aspect * room_h / room_w)), 0.000001)
			LapSpy_prop_wall_art.lap("prop_wall_art:754")
			if minf(w, h) >= least - ART_TOLERANCE:
				LapSpy_prop_wall_art.lap("prop_wall_art:755")
				row.append([misfit, choice])
		LapSpy_prop_wall_art.lap("prop_wall_art:756")
		fits.append(row)
	LapSpy_prop_wall_art.lap("prop_wall_art:757")
	var near: Array[Array] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:758")
	for place: int in range(places.size()):
		LapSpy_prop_wall_art.lap("prop_wall_art:759")
		var beside: Array[int] = []
		LapSpy_prop_wall_art.lap("prop_wall_art:760")
		for other: int in range(places.size()):
			LapSpy_prop_wall_art.lap("prop_wall_art:761")
			if other != place and art_apart(places[place]["ends"], places[other]["ends"]) <= reach + ART_TOLERANCE:
				LapSpy_prop_wall_art.lap("prop_wall_art:762")
				beside.append(other)
		LapSpy_prop_wall_art.lap("prop_wall_art:763")
		near.append(beside)
	LapSpy_prop_wall_art.lap("prop_wall_art:764")
	var given: Dictionary = {}
	LapSpy_prop_wall_art.lap("prop_wall_art:765")
	var changed: bool = true
	LapSpy_prop_wall_art.lap("prop_wall_art:766")
	var passes: int = 0
	LapSpy_prop_wall_art.lap("prop_wall_art:767")
	while changed and passes < ART_PASSES:
		LapSpy_prop_wall_art.lap("prop_wall_art:768")
		changed = false
		LapSpy_prop_wall_art.lap("prop_wall_art:769")
		passes += 1
		LapSpy_prop_wall_art.lap("prop_wall_art:770")
		for place: int in range(places.size()):
			LapSpy_prop_wall_art.lap("prop_wall_art:771")
			if fits[place].is_empty():
				LapSpy_prop_wall_art.lap("prop_wall_art:772")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:773")
			var at: Dictionary = places[place]
			LapSpy_prop_wall_art.lap("prop_wall_art:774")
			var blocked: Dictionary = {}
			LapSpy_prop_wall_art.lap("prop_wall_art:775")
			var uses: Dictionary = {}
			LapSpy_prop_wall_art.lap("prop_wall_art:776")
			for laid: Dictionary in hung:
				LapSpy_prop_wall_art.lap("prop_wall_art:777")
				uses[laid["picture"]] = int(uses.get(laid["picture"], 0)) + 1
				LapSpy_prop_wall_art.lap("prop_wall_art:778")
				if art_apart(at["ends"], laid["ends"]) <= reach + ART_TOLERANCE or (bool(laid["once"]) and int(laid["side"]) == int(at["side"])):
					LapSpy_prop_wall_art.lap("prop_wall_art:779")
					blocked[laid["picture"]] = true
			LapSpy_prop_wall_art.lap("prop_wall_art:780")
			for other: int in given:
				LapSpy_prop_wall_art.lap("prop_wall_art:781")
				if other == place:
					LapSpy_prop_wall_art.lap("prop_wall_art:782")
					continue
				LapSpy_prop_wall_art.lap("prop_wall_art:783")
				var picked: Dictionary = choices[int(given[other])]
				LapSpy_prop_wall_art.lap("prop_wall_art:784")
				uses[picked["picture"]] = int(uses.get(picked["picture"], 0)) + 1
				LapSpy_prop_wall_art.lap("prop_wall_art:785")
				if other in near[place] or (bool(picked["once"]) and int(places[other]["side"]) == int(at["side"])):
					LapSpy_prop_wall_art.lap("prop_wall_art:786")
					blocked[picked["picture"]] = true
			LapSpy_prop_wall_art.lap("prop_wall_art:787")
			var best: Array = []
			LapSpy_prop_wall_art.lap("prop_wall_art:788")
			for fit: Array in fits[place]:
				LapSpy_prop_wall_art.lap("prop_wall_art:789")
				var choice: Dictionary = choices[int(fit[1])]
				LapSpy_prop_wall_art.lap("prop_wall_art:790")
				if blocked.has(choice["picture"]):
					LapSpy_prop_wall_art.lap("prop_wall_art:791")
					continue
				LapSpy_prop_wall_art.lap("prop_wall_art:792")
				var rank: Array = [float(fit[0]), int(uses.get(choice["picture"], 0)), int(fit[1])]
				LapSpy_prop_wall_art.lap("prop_wall_art:793")
				if best.is_empty() or art_before(rank, best):
					LapSpy_prop_wall_art.lap("prop_wall_art:794")
					best = rank
			LapSpy_prop_wall_art.lap("prop_wall_art:795")
			if best.is_empty():
				LapSpy_prop_wall_art.lap("prop_wall_art:796")
				continue
			LapSpy_prop_wall_art.lap("prop_wall_art:797")
			if int(given.get(place, -1)) != int(best[2]):
				LapSpy_prop_wall_art.lap("prop_wall_art:798")
				given[place] = int(best[2])
				LapSpy_prop_wall_art.lap("prop_wall_art:799")
				changed = true
	LapSpy_prop_wall_art.lap("prop_wall_art:800")
	return given

static func art_apart(a: Array, b: Array) -> float:
	LapSpy_prop_wall_art.lap("prop_wall_art:803")
	var a0: Vector2 = a[0]
	LapSpy_prop_wall_art.lap("prop_wall_art:804")
	var a1: Vector2 = a[1]
	LapSpy_prop_wall_art.lap("prop_wall_art:805")
	var b0: Vector2 = b[0]
	LapSpy_prop_wall_art.lap("prop_wall_art:806")
	var b1: Vector2 = b[1]
	LapSpy_prop_wall_art.lap("prop_wall_art:807")
	var dx: float = maxf(maxf(minf(b0.x, b1.x) - maxf(a0.x, a1.x), minf(a0.x, a1.x) - maxf(b0.x, b1.x)), 0.0)
	LapSpy_prop_wall_art.lap("prop_wall_art:808")
	var dz: float = maxf(maxf(minf(b0.y, b1.y) - maxf(a0.y, a1.y), minf(a0.y, a1.y) - maxf(b0.y, b1.y)), 0.0)
	LapSpy_prop_wall_art.lap("prop_wall_art:809")
	return Vector2(dx, dz).length()

static func art_before(a: Array, b: Array) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:812")
	for at: int in range(mini(a.size(), b.size())):
		LapSpy_prop_wall_art.lap("prop_wall_art:813")
		if a[at] != b[at]:
			LapSpy_prop_wall_art.lap("prop_wall_art:814")
			return a[at] < b[at]
	LapSpy_prop_wall_art.lap("prop_wall_art:815")
	return a.size() < b.size()

const ART_TOLERANCE: float = 0.000001
const ART_PASSES: int = 64

static func art_wall_height(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, normal: Vector3) -> float:
	LapSpy_prop_wall_art.lap("prop_wall_art:821")
	if catalogue == null or room == null or room.sky == BakedRooms.OPEN:
		LapSpy_prop_wall_art.lap("prop_wall_art:822")
		return 0.0
	LapSpy_prop_wall_art.lap("prop_wall_art:823")
	return RoomCeiling.height_over(room, catalogue, overlay, normal * (Grid.SIZE / 2.0 - 1.0))

static func art_choices(spec: Dictionary, art: Dictionary, room: MapRoomView, catalogue: MapCatalogue = null,
		overlay: MapOverlay = null, key: String = "") -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:827")
	var result: Array[Dictionary] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:828")
	for picture: Variant in [art.get("picture", "")] + Array(art.get("also", [])):
		LapSpy_prop_wall_art.lap("prop_wall_art:829")
		var named: String = str(picture).trim_prefix("mural_")
		LapSpy_prop_wall_art.lap("prop_wall_art:830")
		for name: String in ["mural_" + named, named, named.replace("-", "_") + "_relief", named.replace("-", "_")]:
			LapSpy_prop_wall_art.lap("prop_wall_art:831")
			if not named.is_empty() and NatureKit.has(name):
				LapSpy_prop_wall_art.lap("prop_wall_art:832")
				result.append({"piece": name, "picture": named, "aspect": picture_aspect(name), "once": true})
				LapSpy_prop_wall_art.lap("prop_wall_art:833")
				break
	LapSpy_prop_wall_art.lap("prop_wall_art:834")
	if not result.is_empty() or spec.is_empty():
		LapSpy_prop_wall_art.lap("prop_wall_art:835")
		return result
	LapSpy_prop_wall_art.lap("prop_wall_art:836")
	var look: Dictionary = (spec.get("appearances", {}) as Dictionary).get(PropLooks.facet_appearance(spec, room, catalogue, overlay, key), {})
	LapSpy_prop_wall_art.lap("prop_wall_art:837")
	var once: bool = not look.has("any") or (look["any"] as Array).is_empty()
	LapSpy_prop_wall_art.lap("prop_wall_art:838")
	var fillers: Array[String] = []
	LapSpy_prop_wall_art.lap("prop_wall_art:839")
	for model: Variant in ([look.get("piece", "")] if once else PropLooks.matching_models(look["any"], room.things_culture)):
		LapSpy_prop_wall_art.lap("prop_wall_art:840")
		if NatureKit.has(str(model)) and not str(model) in fillers:
			LapSpy_prop_wall_art.lap("prop_wall_art:841")
			fillers.append(str(model))
	LapSpy_prop_wall_art.lap("prop_wall_art:842")
	var allowed: Array[String] = Array(fillers.filter(func(model: String) -> bool: return not PropLooks.style_of(model) in room.banned_styles), TYPE_STRING, "", null)
	LapSpy_prop_wall_art.lap("prop_wall_art:843")
	fillers = allowed if not allowed.is_empty() else fillers
	LapSpy_prop_wall_art.lap("prop_wall_art:844")
	var start: int = absi(str(room.id).hash()) % maxi(1, fillers.size())
	LapSpy_prop_wall_art.lap("prop_wall_art:845")
	for turn: int in range(fillers.size()):
		LapSpy_prop_wall_art.lap("prop_wall_art:846")
		var model: String = fillers[(start + turn) % fillers.size()]
		LapSpy_prop_wall_art.lap("prop_wall_art:847")
		result.append({"piece": model, "picture": model.trim_prefix("mural_"), "aspect": picture_aspect(model), "once": once})
	LapSpy_prop_wall_art.lap("prop_wall_art:848")
	return result

static func picture_aspect(piece: String) -> float:
	LapSpy_prop_wall_art.lap("prop_wall_art:851")
	var path: String = str(NatureKit.entry_of(piece).get("path", ""))
	LapSpy_prop_wall_art.lap("prop_wall_art:852")
	var size: Vector3 = KitLoad.stand_in_box(path).size if path.ends_with(".tscn") else Vector3.ZERO
	LapSpy_prop_wall_art.lap("prop_wall_art:853")
	return size.x / size.y if size.y > 0.0 else 0.0

static func art_material(source: StandardMaterial3D, strength: float = 1.0) -> StandardMaterial3D:
	LapSpy_prop_wall_art.lap("prop_wall_art:856")
	var material := source.duplicate() as StandardMaterial3D
	LapSpy_prop_wall_art.lap("prop_wall_art:857")
	material.albedo_color = Color.WHITE
	LapSpy_prop_wall_art.lap("prop_wall_art:858")
	material.roughness = 1.0
	LapSpy_prop_wall_art.lap("prop_wall_art:859")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	LapSpy_prop_wall_art.lap("prop_wall_art:860")
	material.texture_repeat = false
	LapSpy_prop_wall_art.lap("prop_wall_art:861")
	material.uv1_scale = Vector3.ONE
	LapSpy_prop_wall_art.lap("prop_wall_art:862")
	material.uv1_offset = Vector3.ZERO
	LapSpy_prop_wall_art.lap("prop_wall_art:863")
	return MaterialLibrary.see_through(material, strength) as StandardMaterial3D if strength < 1.0 else material

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_prop_wall_art.lap("prop_wall_art:866")
	var art := MeshInstance3D.new()
	LapSpy_prop_wall_art.lap("prop_wall_art:867")
	art.mesh = ShapeLibrary.make_quad(Vector2.ONE)
	LapSpy_prop_wall_art.lap("prop_wall_art:868")
	art.material_override = art_material(MaterialLibrary.standard(Color.WHITE))
	LapSpy_prop_wall_art.lap("prop_wall_art:869")
	var faded := MeshInstance3D.new()
	LapSpy_prop_wall_art.lap("prop_wall_art:870")
	faded.mesh = art.mesh
	LapSpy_prop_wall_art.lap("prop_wall_art:871")
	faded.material_override = art_material(MaterialLibrary.standard(Color.WHITE), 0.5)
	LapSpy_prop_wall_art.lap("prop_wall_art:872")
	return [{"piece": art}, {"piece": faded}]

static func lay_art(holder: Node3D, at: Dictionary) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:875")
	var laid: bool = false
	LapSpy_prop_wall_art.lap("prop_wall_art:876")
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_wall_art.lap("prop_wall_art:877")
		var panel := child as MeshInstance3D
		LapSpy_prop_wall_art.lap("prop_wall_art:878")
		var quad := panel.mesh as QuadMesh
		LapSpy_prop_wall_art.lap("prop_wall_art:879")
		if quad == null:
			LapSpy_prop_wall_art.lap("prop_wall_art:880")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:881")
		var source := quad.material as StandardMaterial3D
		LapSpy_prop_wall_art.lap("prop_wall_art:882")
		if source == null:
			LapSpy_prop_wall_art.lap("prop_wall_art:883")
			source = quad.surface_get_material(0) as StandardMaterial3D
		LapSpy_prop_wall_art.lap("prop_wall_art:884")
		if source == null or source.albedo_texture == null:
			LapSpy_prop_wall_art.lap("prop_wall_art:885")
			continue
		LapSpy_prop_wall_art.lap("prop_wall_art:886")
		var image: Vector2 = source.albedo_texture.get_size()
		LapSpy_prop_wall_art.lap("prop_wall_art:887")
		var fitted: Dictionary = framed(at, image.x / maxf(image.y, 1.0))
		LapSpy_prop_wall_art.lap("prop_wall_art:888")
		var foot: float = float(fitted["foot"])
		LapSpy_prop_wall_art.lap("prop_wall_art:889")
		var top: float = float(fitted["top"])
		LapSpy_prop_wall_art.lap("prop_wall_art:890")
		var art := ShapeLibrary.make_quad(Vector2(float(fitted["width"]), top - foot), Vector3(0.0, (foot + top) / 2.0, 0.0))
		LapSpy_prop_wall_art.lap("prop_wall_art:891")
		art.material = art_material(source, float(at.get("strength", 1.0)))
		LapSpy_prop_wall_art.lap("prop_wall_art:892")
		panel.mesh = art
		LapSpy_prop_wall_art.lap("prop_wall_art:893")
		panel.position = Vector3.ZERO
		LapSpy_prop_wall_art.lap("prop_wall_art:894")
		panel.scale = Vector3.ONE
		LapSpy_prop_wall_art.lap("prop_wall_art:895")
		for surface: int in range(panel.get_surface_override_material_count()):
			LapSpy_prop_wall_art.lap("prop_wall_art:896")
			panel.set_surface_override_material(surface, null)
		LapSpy_prop_wall_art.lap("prop_wall_art:897")
		panel.set_meta("fresco", true)
		LapSpy_prop_wall_art.lap("prop_wall_art:898")
		laid = true
	LapSpy_prop_wall_art.lap("prop_wall_art:899")
	holder.set_meta("extent", MapProps.extent_of(holder))
	LapSpy_prop_wall_art.lap("prop_wall_art:900")
	return laid

static func art_clears(covered: Array[Dictionary], point: Vector3) -> bool:
	LapSpy_prop_wall_art.lap("prop_wall_art:903")
	for span: Dictionary in covered:
		LapSpy_prop_wall_art.lap("prop_wall_art:904")
		var depth: float = point.dot(span["normal"])
		LapSpy_prop_wall_art.lap("prop_wall_art:905")
		var along: float = point.dot(span["tangent"])
		LapSpy_prop_wall_art.lap("prop_wall_art:906")
		if depth > float(span["face"]) - ART_CLEARS and along > float(span["from"]) - 0.5 and along < float(span["to"]) + 0.5:
			LapSpy_prop_wall_art.lap("prop_wall_art:907")
			return true
	LapSpy_prop_wall_art.lap("prop_wall_art:908")
	return false
