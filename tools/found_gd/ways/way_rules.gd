class_name WayRules
extends RefCounted


static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	var own: Dictionary = placed_own(catalogue, overlay, id, asked, cache, on)
	if own.is_empty():
		return own
	var layout: MapLayout = on if on != null else catalogue.layout
	var key: String = "pair|%d|%d|%d|%s|%s" % [catalogue.get_instance_id(), overlay.get_instance_id() if overlay != null else 0,
		layout.get_instance_id() if layout != null else 0, id, ",".join(PackedStringArray(own.keys()))]
	if cache.has(key):
		return cache[key]
	var result: Dictionary = own.duplicate()
	for direction: String in own:
		var role: String = one_drawer(catalogue, overlay, layout, id, direction, own[direction], cache)
		if role == "arrow":
			var arrow: Dictionary = (own[direction] as Dictionary).duplicate()
			arrow["facing_way"] = "arrow"
			arrow["drawn_here"] = false
			result[direction] = arrow
	SpiralStair.lay_ways(catalogue, id, result)
	cache[key] = result
	return result

static func one_drawer(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, anchor: Dictionary,
		cache: Dictionary) -> String:
	if anchor.has("ground_way") or WayShape.arrow_only(anchor) or layout == null:
		return "own"
	if layout.paths_drawn:
		var record: PathRecord = layout.path_of(id, direction)
		if record != null and record.steep and record.dir in ["up", "down"] and not record.climb.is_empty():
			return "arrow"
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var back: String = MapPresentation.opposite(direction)
	if far.is_empty() or not catalogue.room_table.has(far) or not id in catalogue.room_table.leads(far, back) or not layout.room_table.has(far) \
			or not layout.room_table.has(id) or layout.frame_of(far) != layout.frame_of(id) or layout.storey_of(far) != layout.storey_of(id):
		return "own"
	var theirs: Dictionary = placed_own(catalogue, overlay, far, [back], cache, layout).get(back, {})
	if theirs.is_empty() or theirs.has("ground_way") or WayShape.arrow_only(theirs):
		return "own"
	var mine: Array = drawer_rank(catalogue, overlay, layout, id, direction, anchor)
	var other: Array = drawer_rank(catalogue, overlay, layout, far, back, theirs)
	for i: int in range(mine.size()):
		if mine[i] != other[i]:
			return "draws" if mine[i] < other[i] else "arrow"
	return "draws"

static func drawer_rank(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, anchor: Dictionary) -> Array:
	var handed: bool = str(anchor.get("placed_by", "")) == "hand"
	if not handed and overlay != null:
		handed = not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()
	return [0 if handed else 1, layout.storey_of(id), snappedf(layout.ground.stand_height(id), 0.01), id]

static func placed_own(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	var result: Dictionary = {}
	var exits: Dictionary = catalogue.exits_of(id) if catalogue.room_table.has(id) else {}
	var directions: Array[String] = []
	for direction: String in ["down", "up"]:
		if MapPresentation.visible_exit(exits.get(direction, {})) or direction in asked:
			directions.append(direction)
	if directions.is_empty():
		return result
	var layout: MapLayout = on if on != null else catalogue.layout
	var key: String = "%d|%d|%d|%s|%s" % [catalogue.get_instance_id(), overlay.get_instance_id() if overlay != null else 0,
		layout.get_instance_id() if layout != null else 0, id, ",".join(directions)]
	if cache.has(key):
		return cache[key]
	var depths: Array[float] = RoomWays.wall_depths(catalogue, overlay, id, layout)
	var doorways: Array[bool] = []
	for side: String in Grid.SIDES:
		doorways.append(MapPresentation.visible_exit(exits.get(side, {})))
	var hand: Dictionary = overlay.room_places(catalogue, id) if overlay != null else {}
	var depths_of: Dictionary = {}
	var fars: Dictionary = {}
	for direction: String in directions:
		var way: Dictionary = RoomWays.way_of(catalogue, overlay, id, direction)
		var far: String = RoomWays.far_end(catalogue, id, direction)
		fars[direction] = far
		way = aloft_climb(catalogue, overlay, layout, id, direction, far, way)
		var kind: String = str(way["kind"])
		var anchor: Dictionary = WayShape.exit_place(direction)
		var modelled: bool = way_modelled(catalogue, overlay, id, direction)
		var over: bool = deck_of(catalogue, overlay, layout, id, far, direction).is_empty() and stacked(layout, id, far, direction)
		var ground: Dictionary = ground_plan(catalogue, overlay, layout, id, direction, far, way)
		if not ground.is_empty():
			var deck: String = str(ground["deck"])
			var bank: int = int(ground["bank"])
			var planned: Dictionary = ground["planned"]
			var passing: bool = bool(ground["passing"])
			var one_storey: bool = layout.storey_of(id) == layout.storey_of(far)
			var landing: float = float(ground["landing"])
			var handed_plain: bool = str(way.get("origin", "")) == "hand" and not str(way["kind"]) in CLIMBS
			if bool(ground["walled"]) and not one_storey:
				var climbing: Dictionary = climb_at_side(catalogue, overlay, layout, id, direction, far, way, doorways)
				if not climbing.is_empty():
					result[direction] = climbing
					depths_of[direction] = depths
					continue
			if not planned.is_empty() and not passing and not handed_plain and closed_step(catalogue, layout, planned):
				var side_climb: Dictionary = climb_at_side(catalogue, overlay, layout, id, direction, far, way, doorways)
				if not side_climb.is_empty():
					result[direction] = side_climb
					depths_of[direction] = depths
					continue
			if not planned.is_empty():
				anchor = GroundWays.anchor_for(layout, id, planned)
				if passing:
					anchor["branch"] = "side passage"
					if TypedRead.text(planned, "chosen_by") == "water":
						anchor["way"] = "water"
				if passing and one_storey:
					if TypedRead.text(planned, "builder") == id:
						anchor["passage"] = GroundWays.passage_ends(layout, id, planned)
				elif passing:
					var upper: bool = layout.ground.stand_height(id) > layout.ground.stand_height(far)
					anchor["passage"] = GroundWays.passage_ends(layout, id, planned, landing if upper else 0.0)
					if upper and TypedRead.text(planned, "piece") != "arrow":
						if (1.0 - landing) * TypedRead.num(planned, "run") >= LANDING_LEAST:
							anchor["landing"] = not TypedRead.flag(anchor, "drawn_here")
							anchor["drawn_here"] = true
							anchor["landing_from"] = snappedf(landing, 0.001)
							anchor["facing_way"] = "ground"
						else:
							anchor["drawn_here"] = false
							anchor["facing_way"] = "arrow"
							anchor.erase("passage")
				if not deck.is_empty():
					anchor["beside_deck"] = bank >= 0
					anchor["beneath"] = bank < 0
					if bank >= 0:
						anchor["border"] = bank
						if planned.has("deck_flight") and kind == "stairs":
							anchor["way"] = "stairs"
					if planned.has("deck_ladder"):
						anchor["branch"] = "deck ladder"
				if not anchor.has("support"):
					anchor["support"] = ground_support(layout, id, planned)
				anchor["way_origin"] = way["origin"]
				anchor["way_evidence"] = way["evidence"]
				anchor["way_material"] = way["material"]
				anchor["way_door"] = way["door"]
				anchor["way_said"] = way["said"]
				anchor["placed_by"] = "ground"
				anchor["way_kind"] = kind
				result[direction] = anchor
				depths_of[direction] = depths
				continue
		var room_depths: Array[float] = depths
		if direction == "up" and over:
			room_depths = depths.duplicate()
			var above: Array[float] = under(layout, id, far, RoomWays.wall_depths(catalogue, overlay, far, layout))
			for side: int in range(4):
				room_depths[side] = maxf(room_depths[side], above[side])
		depths_of[direction] = room_depths
		var placed: Dictionary = {}
		var by: String = ""
		var fit_pending: bool = false
		if not hand.has("exit:" + direction) and not modelled:
			placed = shell_placed(catalogue, overlay, layout, id, direction, far, kind, over, doorways, cache)
			if not placed.is_empty():
				by = "shell"
		if placed.is_empty() and direction == "down" and over:
			var partner: Dictionary = way_up_of(catalogue, overlay, layout, id, far, cache)
			if not partner.is_empty() and not partner.has("ground_way"):
				placed = column_under(layout, id, far, RoomWays.linked(partner, kind))
				by = "linked"
		if placed.is_empty():
			var side: int = Grid.SIDES.find(str(way.get("side", "")))
			if side >= 0 and (str(way.get("side_room", "")) == id or over):
				by = "described"
			else:
				side = toward_side(layout, id, far)
				by = "toward" if side >= 0 else "default"
			if side >= 0:
				placed = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], room_depths)
			else:
				placed = RoomWays.place_in_slot(kind, direction, "nw" if direction == "down" else "ne", room_depths, doorways)
		var held: bool = layout.ground.land_holds(id) or (direction == "up" and over and layout.ground.land_holds(far))
		if by in ["described", "toward", "default"] and held and not (modelled or hand_stairwell(catalogue, layout, id, direction)):
			var stand: Dictionary = inside_stand(layout, catalogue, id if layout.ground.land_holds(id) else far, direction, placed,
				Grid.SIDES.find(str(way.get("side", ""))) if by == "described" else toward_side(layout, id, far) if by == "toward" else -1)
			placed = stand if feature_way(catalogue, id if layout.ground.land_holds(id) else far) \
				else shorter_walk([stand, placed], walk_ends(doorways, result))
			fit_pending = direction == "down" and not hand.has("exit:" + direction)
		anchor.merge(placed, true)
		if by != "shell" and not over and not modelled and GroundWays.applies(layout, id, far) and not hand.has("exit:" + direction):
			anchor["way"] = kind
			if run_toward(anchor, direction, layout, id, far) < 0.0:
				anchor["facing"] = fposmod(float(anchor.get("facing", WayShape.exit_place(direction)["facing"])) + 180.0, 360.0)
		if fit_pending:
			anchor["way"] = kind
			anchor["way_door"] = way["door"]
			anchor["way_origin"] = way["origin"]
			anchor = fit_on_plate(catalogue, overlay, layout, id, anchor)
			kind = str(anchor["way"])
		anchor["way"] = kind
		anchor["way_origin"] = way["origin"]
		anchor["way_evidence"] = way["evidence"]
		anchor["way_material"] = way["material"]
		anchor["way_door"] = way["door"]
		anchor["way_said"] = way["said"]
		anchor["placed_by"] = by
		if hand.has("exit:" + direction):
			anchor = RoomSpots.by_hand("exit:" + direction, anchor, hand["exit:" + direction])
			anchor["placed_by"] = "hand"
		result[direction] = anchor
	var shell_pair: bool = result.has("up") and result.has("down") and (shelled(result["up"]) or shelled(result["down"]))
	if result.has("up") and result.has("down") and (not shell_pair or WayShape.stairwell_rect("up", result["up"]).grow(RoomWays.WAY_CLEARANCE)
			.intersects(WayShape.stairwell_rect("down", result["down"]))):
		var keep := Vector2.INF
		if layout != null and layout.ground.land_holds(id):
			keep = Vector2.ONE * (Grid.SIZE * 0.5 - STAND_EDGE)
		arrange(result, depths_of, doorways, keep, rising(layout, id, fars))
	if layout != null:
		clear_of_rooms(layout, id, result, depths_of, doorways, fars)
	if layout != null:
		lean(catalogue, overlay, layout, id, result, depths_of, doorways, cache)
	cache[key] = result
	return result

static func way_modelled(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	return overlay != null and catalogue.room_table.has(id) \
		and not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()

static func ground_plan(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		way: Dictionary) -> Dictionary:
	var hand: Dictionary = overlay.room_places(catalogue, id) if overlay != null else {}
	var laid: String = laid_model(catalogue, overlay, id, far, direction)
	var deck: String = deck_of(catalogue, overlay, layout, id, far, direction)
	var point: Vector2 = bare_point(hand, direction)
	if (hand.has("exit:" + direction) and not hand_toward(hand, direction, layout, id, far) and (deck.is_empty() or not point.is_finite())) \
			or (way_modelled(catalogue, overlay, id, direction) and laid.is_empty()) \
			or (deck.is_empty() and stacked(layout, id, far, direction)) or not GroundWays.applies(layout, id, far, not laid.is_empty(), deck):
		return {}
	var bank: int = -1
	var how: String = ""
	var aside: float = 0.0
	if not deck.is_empty():
		var river: String = far if deck == id else id
		how = RoomWays.deck_mode(catalogue, overlay, river, deck)
		if how != "through" and not spans(layout, deck, river):
			bank = run_out(catalogue, overlay, deck, point)
		elif how != "through":
			bank = LayoutLand.bank_side(layout, river)
			if point.is_finite():
				var chosen: Vector2i = deck_choice(bank, point)
				bank = chosen.x
				aside = float(chosen.y)
	var planned: Dictionary = GroundWays.plan(layout, id, far, RoomWays.hand_kind(catalogue, overlay, id, direction), laid, bank,
		pair_words(catalogue, overlay, id, direction, far), pair_text(catalogue, id, far), fall_aside(catalogue, overlay, layout, id, far), how, aside, deck)
	var passing: bool = not planned.is_empty() and side_passage(catalogue, layout, planned)
	var walled: bool = false
	var landing: float = NAN
	var handed_plain: bool = str(way.get("origin", "")) == "hand" and not str(way["kind"]) in CLIMBS
	var behind_door: bool = not planned.is_empty() and not passing and not handed_plain and closed_step(catalogue, layout, planned)
	if passing or behind_door:
		var back: String = MapPresentation.opposite(direction)
		var pair_kind: String = str(way["kind"])
		if id != TypedRead.text(planned, "lo") and RoomWays.far_end(catalogue, far, back) == id:
			pair_kind = str(aloft_climb(catalogue, overlay, layout, far, back, id, RoomWays.way_of(catalogue, overlay, far, back))["kind"])
		if passing or (pair_kind == "slope" and SideWays.mapped_door(layout, id, far)):
			var through: Dictionary = GroundWays.passage(layout, planned, pair_kind, pair_text(catalogue, id, far))
			landing = passage_landing(layout, through)
			var clear: bool = not is_nan(landing)
			if clear:
				planned = through
			else:
				walled = passing
			passing = clear
	return {"deck": deck, "bank": bank, "planned": planned, "passing": passing, "walled": walled, "landing": landing}

static func passage_of(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String) -> Dictionary:
	if not layout.room_table.has(id) or not catalogue.room_table.has(id) or not shell_owns(catalogue, id) \
			or not MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
		return {}
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var way: Dictionary = aloft_climb(catalogue, overlay, layout, id, direction, far, RoomWays.way_of(catalogue, overlay, id, direction))
	var ground: Dictionary = ground_plan(catalogue, overlay, layout, id, direction, far, way)
	return ground["planned"] if bool(ground.get("passing", false)) else {}

const PASSAGE_NARROW: float = 2.6
const ARROW_HALF: float = 0.35
const PASSAGE_SAMPLES: int = 64

static func lift_reach(radius: float) -> float:
	return radius + WayShape.mouth_past() + ARROW_HALF

static func climbs_through(way: Dictionary, box: Rect2, ground: float, radius: float) -> bool:
	var near: Rect2 = box.grow(lift_reach(radius))
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	for i: int in range(PASSAGE_SAMPLES + 1):
		var p: Vector3 = a.lerp(b, float(i) / PASSAGE_SAMPLES)
		if absf(p.y - ground) > GroundWays.FLAT and near.has_point(Vector2(p.x, -p.z)):
			return true
	return false

static func in_passage(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String,
		anchor: Dictionary) -> String:
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var crossing: Array[PackedStringArray] = [PackedStringArray([id, MapPresentation.opposite(direction)])]
	if direction == "up" and (stacked(layout, id, far, direction) or shell_stacked(layout, id, far, direction)):
		crossing.append(PackedStringArray([far, direction]))
	for pair: PackedStringArray in crossing:
		var way: Dictionary = passage_of(catalogue, overlay, layout, pair[0], pair[1])
		if way.is_empty():
			continue
		var cells: Rect2 = piece_rect(layout, id, direction, anchor)
		if climbs_through(way, Rect2(cells.position * Grid.SIZE, cells.size * Grid.SIZE), layout.ground.stand_height(pair[0]), PASSAGE_NARROW):
			return pair[0]
	return ""

static func into_hand_space(layout: MapLayout, id: String, far: String) -> bool:
	if layout == null or not layout.room_table.has(id) or not layout.room_table.has(far) or layout.frame_of(far) == layout.frame_of(id):
		return false
	return hand_space(layout, id) or hand_space(layout, far)

static func hand_space(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	return frame != MapLayout.WORLD and str(layout.space(frame).get("origin", "")) == "hand"

static func shelled(anchor: Dictionary) -> bool:
	return bool(anchor.get("shell_rule", false))

const SHELL_REACH: float = 2.5
const RISE_SLACK: float = 0.001

static func shell_placed(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		kind: String, over: bool, doorways: Array[bool], cache: Dictionary) -> Dictionary:
	if not shell_owns(catalogue, id) or layout == null:
		return {}
	if into_hand_space(layout, id, far):
		return {}
	over = over or shell_stacked(layout, id, far, direction)
	if direction == "down" and over:
		if not shell_owns(catalogue, far):
			return {}
		var partner: Dictionary = way_up_of(catalogue, overlay, layout, id, far, cache)
		if not partner.is_empty() and shelled(partner):
			var joined: Dictionary = column_under(layout, id, far, RoomWays.linked(partner, kind))
			joined["shell_linked"] = true
			joined["shell_rule"] = true
			return joined
	var depths: Array[float] = shell_depths(doorways)
	if direction == "up" and over:
		var above: Array[float] = under(layout, id, far, shell_depths(shell_doorways(catalogue, far)))
		for side: int in range(4):
			depths[side] = maxf(depths[side], above[side])
	var toward := Vector2i.ZERO
	var beside: bool = not far.is_empty() and layout.room_table.has(far) and layout.frame_of(far) == layout.frame_of(id)
	if beside:
		var a: Vector2 = layout.rect_of(id).get_center()
		var b: Vector2 = layout.rect_of(far).get_center()
		toward = Vector2i(int(floorf(b.x + 0.5)) - int(floorf(a.x + 0.5)), int(floorf(b.y + 0.5)) - int(floorf(a.y + 0.5)))
	var side: int = -1
	if beside and absi(toward.x) != absi(toward.y) and maxi(absi(toward.x), absi(toward.y)) <= 3:
		side = (2 if toward.x > 0 else 0) if absi(toward.x) > absi(toward.y) else (1 if toward.y > 0 else 3)
	var placed: Dictionary = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], depths) \
		if side >= 0 else RoomWays.place_in_slot(kind, direction, "nw" if direction == "down" else "ne", depths, doorways)
	var line := Vector2(toward)
	var near: bool = beside and toward == Vector2i.ZERO and RoomWays.RUNS.has(kind)
	if near:
		line = layout.rect_of(far).get_center() - layout.rect_of(id).get_center()
	if beside and line != Vector2.ZERO and maxf(absf(line.x), absf(line.y)) <= SHELL_REACH:
		var turn: float = deg_to_rad(float(WayShape.exit_place(direction)["facing"]) - float(placed["facing"]))
		if sin(turn) * line.x - cos(turn) * line.y < (-RISE_SLACK if near else 0.0):
			placed["facing"] = fposmod(float(placed["facing"]) + 180.0, 360.0)
	placed["shell_rule"] = true
	return placed

static var shell_rooms: Dictionary = {}
static var shell_given: bool = false

static func shell_owns(catalogue: MapCatalogue, id: String) -> bool:
	if shell_given:
		return shell_rooms.has(id)
	var file: TileStore = TileStore.of(catalogue)
	return file != null and file.owns(id)

static func side_passage(catalogue: MapCatalogue, layout: MapLayout, planned: Dictionary) -> bool:
	var id: String = str(planned["lo"])
	var far: String = str(planned["hi"])
	if layout.frame_of(id) != layout.frame_of(far) or not shell_owns(catalogue, id) or not shell_owns(catalogue, far):
		return false
	if layout.storey_of(id) == layout.storey_of(far):
		return SideWays.floor_step(layout, planned)
	return not shell_stacked(layout, id, far, "up" if layout.storey_of(far) > layout.storey_of(id) else "down")

static func closed_step(catalogue: MapCatalogue, layout: MapLayout, planned: Dictionary) -> bool:
	var id: String = str(planned["lo"])
	var far: String = str(planned["hi"])
	if layout.frame_of(id) != layout.frame_of(far) or not shell_owns(catalogue, id) or not shell_owns(catalogue, far):
		return false
	if layout.storey_of(id) != layout.storey_of(far) or planned.has("beside"):
		return false
	if absf(layout.ground.stand_height(far) - layout.ground.stand_height(id)) <= GroundWays.FLAT:
		return false
	return not SideWays.floor_step(layout, planned)

const LANDING_LEAST: float = 1.0

static func passage_landing(layout: MapLayout, way: Dictionary) -> float:
	if way.is_empty():
		return NAN
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var low: String = str(way["lo"]) if a.y <= b.y else str(way["hi"])
	var high: String = str(way["hi"]) if low == str(way["lo"]) else str(way["lo"])
	var foot: Vector3 = a if a.y <= b.y else b
	var head: Vector3 = b if a.y <= b.y else a
	if GroundWays.passage_open(layout, low, high, foot, head) < 1.0:
		return NAN
	return 1.0 - GroundWays.passage_open(layout, high, low, head, foot)

static func shell_stacked(layout: MapLayout, id: String, far: String, direction: String) -> bool:
	if far.is_empty() or not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(id) \
			or layout.storey_of(far) - layout.storey_of(id) != (1 if direction == "up" else -1):
		return false
	var near: Rect2 = layout.rect_of(id)
	var other: Rect2 = layout.rect_of(far)
	var a := Vector2(floorf(near.get_center().x + 0.5), floorf(near.get_center().y + 0.5))
	var b := Vector2(floorf(other.get_center().x + 0.5), floorf(other.get_center().y + 0.5))
	if a == b:
		return true
	if centred(near) and not centred(other):
		return other.position.x <= a.x and a.x <= other.end.x and other.position.y <= a.y and a.y <= other.end.y
	if centred(other) and not centred(near):
		return near.position.x <= b.x and b.x <= near.end.x and near.position.y <= b.y and b.y <= near.end.y
	return false

static func centred(rect: Rect2) -> bool:
	var x: float = fposmod(rect.get_center().x, 1.0)
	var y: float = fposmod(rect.get_center().y, 1.0)
	return minf(x, 1.0 - x) < 1e-4 and minf(y, 1.0 - y) < 1e-4

static func shell_depths(doorways: Array[bool]) -> Array[float]:
	var depths: Array[float] = []
	for side: int in range(4):
		depths.append(WayShape.wall_open() if side < doorways.size() and doorways[side] else WayShape.wall_natural())
	return depths

static func shell_doorways(catalogue: MapCatalogue, id: String) -> Array[bool]:
	var exits: Dictionary = catalogue.exits_of(id) if catalogue.room_table.has(id) else {}
	var doorways: Array[bool] = []
	for side: String in Grid.SIDES:
		doorways.append(MapPresentation.visible_exit(exits.get(side, {})))
	return doorways

const HOLE_ASIDE: float = 2.4

static func fall_aside(_catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, far: String) -> float:
	if overlay == null or layout == null or not layout.room_table.has(far):
		return 0.0
	var rooms: Dictionary = overlay.rooms()
	for pair: Array in [[id, far], [far, id]]:
		var entry: Variant = rooms.get(str(pair[0]), {})
		var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
		if not fall is Dictionary or str((fall as Dictionary).get("side", "")) != Grid.SIDES[GroundWays.side_toward(layout, str(pair[0]), str(pair[1]))]:
			continue
		var along: float = float((fall as Dictionary).get("along", 0.0))
		var share: float = HOLE_ASIDE / GroundWays.FALL_ASIDE if (fall as Dictionary).has("hole") else 1.0
		return -share if along > 0.0 else share
	return 0.0

static func hand_toward(hand: Dictionary, direction: String, layout: MapLayout, id: String, far: String) -> bool:
	var place: Variant = hand.get("exit:" + direction)
	if not place is Dictionary or layout == null or far.is_empty() or not layout.room_table.has(far):
		return false
	for key: Variant in (place as Dictionary):
		if not str(key) in ["at", "by_hand"]:
			return false
	var at: Array = (place as Dictionary).get("at", [])
	if at.size() < 2:
		return false
	var side: int = GroundWays.side_toward(layout, id, far)
	var offset: Vector3i = Grid.OFFSETS[side]
	return float(at[0]) * offset.x + float(at[1]) * offset.y > 0.0

static func rising(layout: MapLayout, id: String, fars: Dictionary) -> Callable:
	return func(direction: String, placed: Dictionary) -> float:
		var far: String = str(fars.get(direction, ""))
		if layout == null or far.is_empty() or not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(id):
			return 0.0
		return run_toward(placed, direction, layout, id, far)

static func run_toward(anchor: Dictionary, direction: String, layout: MapLayout, id: String, far: String) -> float:
	var size: Vector2 = WayShape.size_of(anchor)
	var foot: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor))
	var head: Vector3 = WayShape.in_room(direction, anchor, Vector3(0.0, 0.0, size.y * 0.5))
	var toward: Vector2 = layout.rect_of(far).get_center() - layout.rect_of(id).get_center()
	return Vector2(head.x - foot.x, -(head.z - foot.z)).dot(toward)

const STAND_LEAN: float = 4.0
const STAND_NEAR: float = 2.0
const STAND_EDGE: float = 2.5

static func inside_stand(layout: MapLayout, catalogue: MapCatalogue, id: String, direction: String, placed: Dictionary, side: int) -> Dictionary:
	if placed.is_empty() or not placed.has("at") or not layout.ground.land_holds(id):
		return placed
	var result: Dictionary = placed.duplicate()
	var at: Array = placed["at"]
	var spot := Vector2(float(at[0]), float(at[1]))
	if feature_way(catalogue, id):
		spot = Vector2.ZERO
	elif side >= 0 and side < 4:
		spot = RoomWays.NORMALS[side] * STAND_LEAN
	elif spot.length() > STAND_NEAR:
		spot = spot.normalized() * STAND_NEAR
	var keep: float = Grid.SIZE * 0.5 - STAND_EDGE
	spot = Vector2(clampf(spot.x, -keep, keep), clampf(spot.y, -keep, keep))
	result["at"] = [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)]
	if not feature_way(catalogue, id) and not RoomWays.clear_of_people(WayShape.stairwell_rect(direction, result)):
		return placed
	return result

static func feature_way(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.room_table.has(id) and WordLists.rx("room_layout.FEATURE_WORDS").search(catalogue.room_table.name_of(id).to_lower()) != null

static func hand_stairwell(catalogue: MapCatalogue, layout: MapLayout, id: String, direction: String) -> bool:
	if layout == null or not catalogue.room_table.has(id):
		return false
	for target: Variant in catalogue.known_outgoing(id, direction):
		var space: StringName = layout.space_of(str(target))
		var front: Dictionary = layout.front_way(space)
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == id \
				and str(front.get("dir", "")) == direction:
			return true
	return false

static func walk_ends(doorways: Array[bool], placed: Dictionary) -> Array[Vector2]:
	var ends: Array[Vector2] = []
	for side: int in range(mini(doorways.size(), 4)):
		if doorways[side]:
			ends.append(RoomWays.NORMALS[side] * Grid.SIZE * 0.5)
	for other: Variant in placed.values():
		var at: Array = (other as Dictionary).get("at", [])
		if at.size() >= 2:
			ends.append(Vector2(float(at[0]), float(at[1])))
	return ends

static func shorter_walk(slots: Array[Dictionary], ends: Array[Vector2]) -> Dictionary:
	var best: Dictionary = slots[0]
	var best_walk: float = INF
	for slot: Dictionary in slots:
		var at: Array = slot.get("at", [])
		if at.size() < 2:
			continue
		var spot := Vector2(float(at[0]), float(at[1]))
		var walk: float = 0.0
		for end: Vector2 in ends:
			walk += spot.distance_to(end)
		if walk < best_walk - 0.01:
			best = slot
			best_walk = walk
	return best

static func pair_words(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, far: String) -> String:
	var ends: Array = [[id, direction], [far, MapPresentation.opposite(direction)]]
	if far < id:
		ends.reverse()
	var said: PackedStringArray = []
	for end: Array in ends:
		var room: String = str(end[0])
		if not catalogue.room_table.has(room):
			continue
		var way: Dictionary = RoomWays.derived_way(catalogue, room, str(end[1]), overlay)
		if str(way.get("origin", "")) == "words":
			said.append(str(way.get("sentence", "")))
	return " ".join(said)

static func pair_text(catalogue: MapCatalogue, id: String, far: String) -> String:
	var said: PackedStringArray = []
	for room: String in ([id, far] if id < far else [far, id]):
		if catalogue.room_table.has(room):
			said.append(catalogue.room_table.name_of(room))
			said.append(catalogue.field(room, "description", ""))
	return " ".join(said)

static func spans(layout: MapLayout, deck: String, under: String) -> bool:
	return not deck.is_empty() and LandRead.under_bridge(layout, under) == deck

static func bridged(layout: MapLayout, id: String, far: String) -> String:
	if layout == null or far.is_empty():
		return ""
	if LandRead.under_bridge(layout, far) == id:
		return id
	if LandRead.under_bridge(layout, id) == far:
		return far
	return ""

static func deck_of(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, far: String, direction: String) -> String:
	var bridge: String = bridged(layout, id, far)
	return bridge if not bridge.is_empty() else RoomWays.deck_over_water(catalogue, overlay, id, direction)

static func run_out(catalogue: MapCatalogue, overlay: MapOverlay, deck: String, point: Vector2 = Vector2.INF) -> int:
	var water: Array[int] = []
	var sides: Array = MapPresentation.waterfront(catalogue, overlay, deck).get("water_sides", [])
	for side: int in range(4):
		if Grid.SIDES[side] in sides:
			water.append(side)
	if water.is_empty():
		return -1
	if point.is_finite():
		var best: int = water[0]
		for side: int in water:
			if point.dot(Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)) > point.dot(Vector2(Grid.OFFSETS[best].x, Grid.OFFSETS[best].y)):
				best = side
		return best
	for side: int in range(4):
		if not side in water and (side + 2) % 4 in water:
			return (side + 2) % 4
	return water[0]

static func bare_point(hand: Dictionary, direction: String) -> Vector2:
	var place: Variant = hand.get("exit:" + direction)
	if not place is Dictionary:
		return Vector2.INF
	for key: Variant in (place as Dictionary):
		if not str(key) in ["at", "by_hand"]:
			return Vector2.INF
	var at: Array = (place as Dictionary).get("at", [])
	return Vector2(float(at[0]), float(at[1])) if at.size() >= 2 else Vector2.INF

static func deck_choice(bank: int, point: Vector2) -> Vector2i:
	var along := Vector2(Grid.OFFSETS[bank].x, Grid.OFFSETS[bank].y)
	var side: int = bank if point.dot(along) >= 0.0 else (bank + 2) % 4
	along = Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	return Vector2i(side, 1 if point.dot(Vector2(along.y, -along.x)) >= 0.0 else -1)


const CLIMBS: Array[String] = ["climb", "ladder", "rope", "rope_ladder"]
const SUPPORTS: Array[String] = ["model", "face", "tree", "deck", "hand", "hang"]
const HANGING: Array[String] = ["rope", "rope_ladder"]
const SUPPORT_REACH: float = 0.5
const FACE_KINDS: Array[String] = ["rock", "stone"]

static func ground_support(layout: MapLayout, id: String, way: Dictionary) -> Dictionary:
	if way.is_empty():
		return {}
	var middle: Vector2 = layout.rect_of(id).get_center() * Grid.SIZE
	var piece: String = str(way.get("piece", ""))
	if way.has("deck_ladder") or piece == "rope":
		var head: Vector3 = way["a"] if (way["a"] as Vector3).y >= (way["b"] as Vector3).y else way["b"]
		var out: Vector3 = (way["deck_ladder"] as Dictionary)["out"] if way.has("deck_ladder") else Vector3.ZERO
		var found: Dictionary = {"kind": "deck", "at": [snappedf(head.x - middle.x, 0.01), snappedf(-head.z - middle.y, 0.01)],
			"normal": [snappedf(out.x, 0.01), snappedf(-out.z, 0.01)]}
		if way.has("deck_ladder"):
			var ladder: Dictionary = way["deck_ladder"]
			var foot: Vector3 = ladder.get("base", ladder["foot"])
			found["pier"] = bool(ladder["pier"])
			found["line"] = [[snappedf(head.x, 0.01), snappedf(-head.z, 0.01), snappedf(head.y, 0.01)],
				[snappedf(foot.x, 0.01), snappedf(-foot.z, 0.01), snappedf(foot.y, 0.01)]]
			var deck_middle: Vector2 = layout.rect_of(str(ladder["deck"])).get_center() * Grid.SIZE
			found["deck"] = [snappedf(deck_middle.x, 0.01), snappedf(deck_middle.y, 0.01)]
		return found
	if piece == "ladder":
		var stages: Array = way.get("stages", [])
		var a: Vector3 = way["a"]
		var b: Vector3 = way["b"]
		var foot: Vector3 = a if a.y <= b.y else b
		var top: Vector3 = b if foot == a else a
		if not stages.is_empty():
			foot = (stages[0] as Array)[0]
			top = (stages[0] as Array)[1]
		var away := Vector2(foot.x - top.x, -(foot.z - top.z))
		away = away.normalized() if away.length() > 0.01 else Vector2.ZERO
		return {"kind": "face", "at": [snappedf(foot.x - middle.x, 0.01), snappedf(-foot.z - middle.y, 0.01)],
			"normal": [snappedf(away.x, 0.01), snappedf(away.y, 0.01)], "of": "land"}
	return {}

static func aloft_climb(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		way: Dictionary) -> Dictionary:
	if layout == null or str(way.get("origin", "")) == "hand" or str(way["kind"]) in CLIMBS or str(way["kind"]) in ["water", "winding"]:
		return way
	var aloft: String = id if direction == "down" else far
	if aloft.is_empty() or not catalogue.room_table.has(aloft) or not RoomFacts.stands_aloft(catalogue, overlay, aloft, layout):
		return way
	var climbed: Dictionary = way.duplicate()
	climbed["kind"] = "ladder"
	climbed["material"] = RoomWays.material_for("ladder", "", RoomWays.terrains_of(catalogue, id, direction))
	climbed["evidence"] = "%s; climbed, the room up a tree (WayRules.aloft_climb(), ADR 0228)" % str(way.get("evidence", ""))
	return climbed

static func climb_at_side(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		way: Dictionary, doorways: Array[bool]) -> Dictionary:
	var kind: String = str(way["kind"])
	if not kind in CLIMBS:
		kind = "climb" if SideWays.mapped_climb(layout, id, far) else "ladder"
	var lower: bool = layout.ground.stand_height(id) <= layout.ground.stand_height(far) \
		or not id in catalogue.room_table.leads(far, MapPresentation.opposite(direction))
	var placed: Dictionary = shell_placed(catalogue, overlay, layout, id, direction, far, kind, false, doorways, {})
	if placed.is_empty():
		return {}
	var anchor: Dictionary = WayShape.exit_place(direction)
	anchor.merge(placed, true)
	anchor["way"] = kind
	anchor["way_origin"] = way["origin"]
	anchor["way_evidence"] = way["evidence"]
	anchor["way_material"] = way["material"]
	anchor["way_door"] = way["door"]
	anchor["way_said"] = way["said"]
	anchor["placed_by"] = "shell"
	anchor["branch"] = "climb at side"
	if not lower:
		anchor["facing_way"] = "arrow"
		anchor["drawn_here"] = false
	return anchor

static func lean(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, result: Dictionary, depths_of: Dictionary,
		doorways: Array[bool], cache: Dictionary) -> void:
	var order: Array[String] = []
	for direction: String in result.keys():
		if str((result[direction] as Dictionary).get("placed_by", "")) != "well":
			order.append(direction)
	for direction: String in result.keys():
		if not direction in order:
			order.append(direction)
	for direction: String in order:
		var anchor: Dictionary = result[direction]
		if anchor.has("ground_way") or WayShape.arrow_only(anchor) or anchor.has("support") or not str(anchor.get("way", "")) in CLIMBS:
			continue
		var far: String = RoomWays.far_end(catalogue, id, direction)
		var column: Dictionary = {}
		if direction == "down" and (str(anchor.get("placed_by", "")) == "linked" or bool(anchor.get("shell_linked", false))):
			column = way_up_of(catalogue, overlay, layout, id, far, cache)
		elif str(anchor.get("placed_by", "")) == "well" and str(anchor.get("joined", "")) == "post":
			column = result.get("down" if direction == "up" else "up", {})
		if not column.is_empty() and column.has("support"):
			var shared: Dictionary = (column["support"] as Dictionary).duplicate()
			shared["column"] = true
			anchor["support"] = support_under(layout, id, far, shared, column, anchor) if direction == "down" and far != id else shared
			if str(anchor.get("placed_by", "")) == "well":
				for candidate: Dictionary in RoomWays.well_places(str(anchor["way"]), direction, WayShape.size_of(anchor), column):
					if str(candidate["joined"]) == "post":
						anchor.merge(candidate, true)
						break
			continue
		if not column.is_empty() and direction == "down" and not str(column.get("way", "")) in CLIMBS and not str(anchor["way"]) in HANGING:
			anchor["climbed"] = str(anchor["way"])
			anchor["way"] = str(column.get("way", anchor["way"]))
			continue
		if str(anchor["way"]) in HANGING:
			anchor["support"] = {"kind": "hang", "of": "the opening it hangs from"}
			result[direction] = anchor
			continue
		var depths: Array[float] = depths_of.get(direction, RoomWays.wall_depths(catalogue, overlay, id, layout))
		if shelled(anchor):
			depths = shell_depths(doorways)
		var faces: Array[bool] = face_sides(catalogue, overlay, layout, id, doorways)
		var other: Dictionary = result.get("down" if direction == "up" else "up", {})
		var standing: Dictionary = anchor
		var support: Dictionary = {}
		var modelled: bool = overlay != null and not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()
		if modelled or hand_stairwell(catalogue, layout, id, direction):
			support = {"kind": "model", "of": "the way's model"}
		elif str(anchor.get("placed_by", "")) == "hand":
			support = behind(anchor, direction, depths, faces)
			if support.is_empty():
				support = {"kind": "hand"}
		else:
			var front: int = front_side(layout, id, far)
			if front >= 0:
				if not against(anchor, direction, front, 0.0):
					var moved: Dictionary = moved_against(anchor, direction, front, doorways, depths_with(depths, front, RoomWays.SIDE_GAP), other)
					if not moved.is_empty() and in_passage(catalogue, overlay, layout, id, direction, moved).is_empty():
						anchor = moved
				if against(anchor, direction, front, RoomWays.SIDE_GAP):
					support = side_support(anchor, direction, front, "model", RoomWays.SIDE_GAP)
					support["of"] = "the far room's frame front"
			if support.is_empty():
				support = behind(anchor, direction, depths, faces)
			if support.is_empty():
				for side: int in face_order(layout, id, far, faces, doorways):
					var moved: Dictionary = moved_against(anchor, direction, side, doorways, depths, other)
					if not moved.is_empty() and bool(moved.get("fit_plate", false)):
						moved = fit_on_plate(catalogue, overlay, layout, id, moved)
						if not against(moved, direction, side, depths[side]):
							moved = {}
					if moved.is_empty() or not in_passage(catalogue, overlay, layout, id, direction, moved).is_empty():
						continue
					anchor = moved
					support = side_support(anchor, direction, side, "face", depths[side])
					anchor["leaned"] = true
					break
			if support.is_empty() and (RoomFacts.stands_aloft(catalogue, overlay, id, layout)
					or (not far.is_empty() and catalogue.room_table.has(far) and RoomFacts.stands_aloft(catalogue, overlay, far, layout))):
				support = {"kind": "tree", "of": "the tree the room stands up in"}
		if support.is_empty():
			anchor = stand_free(standing)
		else:
			anchor["support"] = support
			var refit: Dictionary = fit_on_plate(catalogue, overlay, layout, id, anchor) \
				if direction == "down" and bool(anchor.get("fit_plate", false)) and str(anchor.get("plate_fit", "")) != NOWHERE else anchor
			if (refit["at"] as Array) != (anchor["at"] as Array) or str(refit.get("way", "")) != str(anchor.get("way", "")):
				anchor["plate_fit"] = SUPPORTED
		result[direction] = anchor

static func front_side(layout: MapLayout, id: String, far: String) -> int:
	if layout == null or far.is_empty() or not layout.room_table.has(far) or not layout.room_table.has(id) or layout.frame_of(far) == layout.frame_of(id):
		return -1
	var own: Array[StringName] = [MapLayout.WORLD, layout.frame_of(id)]
	var space: StringName = layout.space_of(id)
	while not space in own:
		own.append(space)
		space = layout.parent_of(space)
	var holding: Array[StringName] = []
	var frame: StringName = layout.frame_of(far)
	while not frame in own and not frame in holding:
		holding.append(frame)
		frame = layout.parent_of(frame)
	var claims: Dictionary = layout.claimed.cells.get(layout.frame_of(id), {})
	var here: Vector3i = layout.cell_of(id)
	for side: int in range(4):
		var claim: Variant = claims.get(here + Grid.OFFSETS[side])
		if claim != null and StringName(str(claim)) in holding:
			return side
	return -1

static func face_sides(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, doorways: Array[bool]) -> Array[bool]:
	var faces: Array[bool] = []
	var rock: bool = shell_owns(catalogue, id)
	for side: int in range(4):
		if side < doorways.size() and doorways[side]:
			faces.append(false)
			continue
		var kind: String = str(MapPresentation.boundary(catalogue, overlay, id, side, null, true, layout)["kind"])
		faces.append(kind in FACE_KINDS or (rock and kind != "none"))
	return faces

static func face_order(layout: MapLayout, id: String, far: String, faces: Array[bool], doorways: Array[bool]) -> Array[int]:
	var order: Array[int] = []
	var toward: int = toward_side(layout, id, far)
	if toward >= 0 and faces[toward]:
		order.append(toward)
	for side: int in [1, 0, 2]:
		if faces[side] and not side in order and not doorways[side]:
			order.append(side)
	return order

static func against(anchor: Dictionary, direction: String, side: int, depth: float) -> bool:
	if absf(wrapf(float(anchor.get("facing", 0.0)) - RoomWays.facing_to(direction, side), -180.0, 180.0)) > 1.0:
		return false
	var back: Vector3 = WayShape.in_room(direction, anchor, Vector3(0.0, 0.0, WayShape.size_of(anchor).y / 2.0))
	var gap: float = Grid.SIZE / 2.0 - Vector2(back.x, -back.z).dot(RoomWays.NORMALS[side])
	return gap >= depth - 0.1 and gap <= depth + SUPPORT_REACH

static func behind(anchor: Dictionary, direction: String, depths: Array[float], faces: Array[bool]) -> Dictionary:
	for side: int in range(4):
		if side == SOUTH and str(anchor.get("placed_by", "")) == "default":
			continue
		if faces[side] and against(anchor, direction, side, depths[side]):
			return side_support(anchor, direction, side, "face", depths[side])
	return {}

static func side_support(anchor: Dictionary, direction: String, side: int, kind: String, depth: float) -> Dictionary:
	var back: Vector3 = WayShape.in_room(direction, anchor, Vector3(0.0, 0.0, WayShape.size_of(anchor).y / 2.0))
	var normal: Vector2 = RoomWays.NORMALS[side]
	var spot := Vector2(back.x, -back.z)
	spot += normal * (Grid.SIZE / 2.0 - depth - spot.dot(normal))
	return {"kind": kind, "side": Grid.SIDES[side], "at": [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)],
		"normal": [snappedf(-normal.x, 0.01), snappedf(-normal.y, 0.01)]}

static func depths_with(depths: Array[float], side: int, depth: float) -> Array[float]:
	var out: Array[float] = depths.duplicate()
	out[side] = depth
	return out

static func moved_against(anchor: Dictionary, direction: String, side: int, doorways: Array[bool], depths: Array[float],
		other: Dictionary) -> Dictionary:
	var kind: String = str(anchor["way"])
	var placed: Dictionary = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], depths)
	if placed.is_empty():
		return {}
	var moved: Dictionary = anchor.duplicate()
	moved.merge(placed, true)
	moved.erase("well")
	moved.erase("stepped")
	var rect: Rect2 = WayShape.stairwell_rect(direction, moved)
	if not RoomWays.fits(rect, depths):
		return {}
	if not other.is_empty() and not WayShape.arrow_only(other) and not other.has("ground_way") \
			and rect.grow(RoomWays.WAY_CLEARANCE).intersects(WayShape.stairwell_rect("down" if direction == "up" else "up", other)):
		return {}
	return moved

static func stand_free(anchor: Dictionary) -> Dictionary:
	var free: Dictionary = anchor.duplicate()
	free["branch"] = "free"
	free["support"] = {"kind": "none"}
	return free

static func laid_model(catalogue: MapCatalogue, overlay: MapOverlay, id: String, far: String, direction: String) -> String:
	if overlay == null or far.is_empty() or not catalogue.room_table.has(id):
		return ""
	var piece: String = str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, ""))
	if piece.is_empty() and catalogue.room_table.has(far):
		piece = str((overlay.resolve(catalogue, far).get("way_models", {}) as Dictionary).get(MapPresentation.opposite(direction), ""))
	return piece if piece.contains("stair") or piece.contains("steps") else ""

static func deck_drop(layout: MapLayout, id: String, far: String, direction: String) -> float:
	var ground: GroundHeight = layout.ground
	if not (ground.is_fixed(id) or ground.is_fixed(far)) or ground.is_aloft(id) or ground.is_aloft(far):
		return NAN
	var mine: float = ground.baked_floor(id)
	var theirs: float = ground.baked_floor(far)
	if is_nan(mine) or is_nan(theirs):
		return NAN
	var drop: float = (mine - theirs) if direction == "down" else (theirs - mine)
	return drop if drop > 0.0 else NAN

static func climbing(direction: String, candidate: Dictionary, rise: Callable, other: Dictionary, depths: Array[float]) -> Dictionary:
	if not rise.is_valid() or not shelled(candidate) or not RoomWays.RUNS.has(str(candidate["way"])) \
			or float(rise.call(direction, candidate)) > -RISE_SLACK:
		return candidate
	var turned: Dictionary = candidate.duplicate()
	turned["facing"] = fposmod(float(candidate["facing"]) + 180.0, 360.0)
	var room: Rect2 = RoomWays.inner(depths).grow(0.05)
	for end: String in ["up", "down"]:
		var mouth: Vector3 = WayShape.in_room(end, turned, WayShape.mouth(turned))
		if not room.has_point(Vector2(mouth.x, mouth.z)):
			return candidate
	if in_approach(direction, turned, WayShape.stairwell_rect("down" if direction == "up" else "up", other)):
		return candidate
	return turned

static func arrange(ways: Dictionary, depths_of: Dictionary, doorways: Array[bool], keep: Vector2 = Vector2.INF,
		rise: Callable = Callable()) -> void:
	var up: Dictionary = ways["up"]
	var down: Dictionary = ways["down"]
	if WayShape.arrow_only(up) or WayShape.arrow_only(down) or up.has("ground_way") or down.has("ground_way"):
		return
	var joining: String = well_joiner(up, down)
	if not joining.is_empty():
		var moving: Dictionary = ways[joining]
		var staying: String = "down" if joining == "up" else "up"
		var anchor: Dictionary = ways[staying]
		for candidate: Dictionary in RoomWays.well_places(str(moving["way"]), joining, WayShape.size_of(moving), anchor):
			var placed: Dictionary = moving.duplicate()
			placed.merge(candidate, true)
			if str(candidate["joined"]) != "post" and not well_clear(joining, placed, staying, anchor, depths_of[joining], doorways):
				continue
			var spot: Vector3 = WayShape.point(placed)
			var room: Rect2 = RoomWays.inner(depths_of[joining])
			if spot.x < room.position.x or spot.x > room.end.x or spot.z < room.position.y or spot.z > room.end.y:
				continue
			moving.merge(placed, true)
			moving["placed_by"] = "well"
			moving["well"] = true
			anchor["well"] = true
			return
	if not WayShape.stairwell_rect("up", up).grow(RoomWays.WAY_CLEARANCE).intersects(WayShape.stairwell_rect("down", down)):
		return
	var rank_up: int = RoomWays.PLACED_BY.find(str(up["placed_by"]))
	var rank_down: int = RoomWays.PLACED_BY.find(str(down["placed_by"]))
	var direction: String = "up" if rank_up >= rank_down else "down"
	var moving: Dictionary = ways[direction]
	var other: Dictionary = ways["down" if direction == "up" else "up"]
	if moving["placed_by"] in ["hand", "linked"]:
		return
	var other_rect: Rect2 = WayShape.stairwell_rect("down" if direction == "up" else "up", other).grow(RoomWays.WAY_CLEARANCE)
	var depths: Array[float] = depths_of[direction]
	for slot: String in RoomWays.STEPS:
		if slot == RoomWays.STEPS_SOUTH:
			for corner: String in RoomWays.STEPS_SLID:
				var slid: Dictionary = slid_south(direction, moving, corner, other_rect, depths, doorways)
				if slid.is_empty() or in_approach("down" if direction == "up" else "up", other, WayShape.stairwell_rect(direction, slid)):
					continue
				moving.merge(climbing(direction, slid, rise, other, depths), true)
				moving["stepped"] = corner + " slid"
				return
		var candidate: Dictionary = moving.duplicate()
		candidate.merge(RoomWays.place_in_slot(str(moving["way"]), direction, slot, depths, doorways), true)
		if keep.is_finite():
			var at: Array = candidate["at"]
			candidate["at"] = [clampf(float(at[0]), -keep.x, keep.x), clampf(float(at[1]), -keep.y, keep.y)]
		var rect: Rect2 = WayShape.stairwell_rect(direction, candidate)
		if rect.intersects(other_rect) or not RoomWays.fits(rect, depths):
			continue
		moving.merge(climbing(direction, candidate, rise, other, depths), true)
		moving["stepped"] = slot
		return

const PIECE_CROSS: float = 0.3
const ENCLOSE_SLACK: float = 0.01

static func piece_rect(layout: MapLayout, id: String, direction: String, anchor: Dictionary) -> Rect2:
	var box: Rect2 = WayShape.stairwell_rect(direction, anchor)
	var at: Array = anchor.get("at", [0.0, 0.0])
	var east: float = float(at[0])
	var north: float = float(at[1])
	var dims: Vector2 = layout.dims_of(id)
	var scale: float = layout.scale_of(id)
	var spot: Vector2 = layout.centre_of(id) * Grid.SIZE + Vector2(dims.x * east, dims.y * north)
	var low := Vector2(box.position.x - east, -box.end.y - north) * scale
	return Rect2((spot + low) / Grid.SIZE, box.size * scale / Grid.SIZE)

static func crossed_rooms(layout: MapLayout, id: String, direction: String, anchor: Dictionary, far: String = "") -> Array[String]:
	var found: Array[String] = []
	var piece: Rect2 = piece_rect(layout, id, direction, anchor)
	var own: Rect2 = layout.rect_of(id)
	var least: float = PIECE_CROSS / Grid.SIZE
	var column: String = far if stacked(layout, id, far, direction) else ""
	for other: String in RectIndex.near_point(layout, piece.get_center(), maxf(piece.size.x, piece.size.y) + 1.0, layout.frame_of(id),
			layout.storey_of(id)):
		if other == id or other == column or layout.rect_of(other).grow(ENCLOSE_SLACK).encloses(own):
			continue
		var shared: Rect2 = piece.intersection(layout.rect_of(other))
		if shared.size.x > least and shared.size.y > least:
			found.append(other)
	return found

static func clear_of_rooms(layout: MapLayout, id: String, ways: Dictionary, depths_of: Dictionary, doorways: Array[bool],
		fars: Dictionary = {}) -> void:
	for direction: String in ways:
		var far: String = str(fars.get(direction, ""))
		var anchor: Dictionary = ways[direction]
		if not anchor.has("at") or str(anchor.get("placed_by", "")) in ["hand", "linked", "shell"] or shelled(anchor) \
				or bool(anchor.get("fit_plate", false)) or WayShape.arrow_only(anchor) or anchor.has("ground_way") or bool(anchor.get("well", false)):
			continue
		var crossed: Array[String] = crossed_rooms(layout, id, direction, anchor, far)
		if crossed.is_empty():
			continue
		var other_direction: String = "down" if direction == "up" else "up"
		var other_rect := Rect2()
		if ways.has(other_direction) and (ways[other_direction] as Dictionary).has("at"):
			other_rect = WayShape.stairwell_rect(other_direction, ways[other_direction]).grow(RoomWays.WAY_CLEARANCE)
		var depths: Array[float] = [0.0, 0.0, 0.0, 0.0]
		if depths_of.has(direction):
			depths.assign(depths_of[direction])
		var moved: bool = false
		for slot: String in RoomWays.STEPS:
			var candidate: Dictionary = anchor.duplicate()
			candidate.merge(RoomWays.place_in_slot(str(anchor.get("way", "")), direction, slot, depths, doorways), true)
			var rect: Rect2 = WayShape.stairwell_rect(direction, candidate)
			if (other_rect.has_area() and rect.intersects(other_rect)) or not RoomWays.fits(rect, depths) \
					or not crossed_rooms(layout, id, direction, candidate, far).is_empty():
				continue
			anchor.merge(candidate, true)
			anchor["stepped"] = slot
			anchor["clear_of"] = crossed
			moved = true
			break
		if not moved:
			anchor["into_rooms"] = crossed

static func slid_south(direction: String, moving: Dictionary, corner: String, other_rect: Rect2, depths: Array[float],
		doorways: Array[bool]) -> Dictionary:
	if doorways[int((RoomWays.SLOTS[corner] as Array)[0])]:
		return {}
	var result: Dictionary = moving.duplicate()
	result.merge(RoomWays.place_in_slot(str(moving["way"]), direction, corner, depths, doorways), true)
	var rect: Rect2 = WayShape.stairwell_rect(direction, result)
	if not rect.intersects(other_rect):
		return {}
	var shift: float = ceilf((other_rect.end.y - rect.position.y) * 100.0) / 100.0 + 0.01
	result["at"] = [float(result["at"][0]), snappedf(float(result["at"][1]) - shift, 0.01)]
	rect = WayShape.stairwell_rect(direction, result)
	if rect.intersects(other_rect) or rect.get_center().y > 0.0 or not RoomWays.fits(rect, depths):
		return {}
	return result

static func well_joiner(up: Dictionary, down: Dictionary) -> String:
	if bool(down.get("beneath", false)) or bool(up.get("beneath", false)):
		return ""
	var up_free: bool = not str(up["placed_by"]) in ["hand", "ground"]
	var down_free: bool = not str(down["placed_by"]) in ["hand", "ground", "linked"]
	if up_free and (not down_free or RoomWays.PLACED_BY.find(str(up["placed_by"])) >= RoomWays.PLACED_BY.find(str(down["placed_by"]))):
		return "up"
	if down_free:
		return "down"
	return ""

static func well_clear(direction: String, placed: Dictionary, other_direction: String, other: Dictionary, depths: Array[float],
		doorways: Array[bool]) -> bool:
	var rect: Rect2 = WayShape.stairwell_rect(direction, placed)
	var other_rect: Rect2 = WayShape.stairwell_rect(other_direction, other)
	if rect.grow(RoomWays.WELL_GAP / 2.0).intersects(other_rect) or not RoomWays.fits(rect, depths):
		return false
	for seam: Rect2 in RoomWays.seams(depths):
		if rect.intersects(seam):
			return false
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		if not doorways[side]:
			continue
		var normal: Vector2 = RoomWays.NORMALS[side]
		var deep: float = (depths[side] + WELL_LANE) / 2.0
		var across: float = deep if normal.x != 0.0 else RoomWays.SIDE_CLEAR
		var along: float = deep if normal.y != 0.0 else RoomWays.SIDE_CLEAR
		var lane := Rect2(Vector2(normal.x, -normal.y) * (half - deep), Vector2.ZERO).grow_individual(across, along, across, along)
		if rect.intersects(lane):
			return false
	return not in_approach(direction, placed, other_rect) and not in_approach(other_direction, other, rect)

const WELL_LANE: float = 3.0
const WELL_APPROACH: float = 3.5

static func in_approach(direction: String, anchor: Dictionary, rect: Rect2) -> bool:
	var mouth: Vector3 = WayShape.in_room(direction, anchor, WayShape.mouth(anchor))
	var from := Vector2(mouth.x, mouth.z)
	var inward: Vector2 = -from
	var reach: float = minf(WELL_APPROACH, inward.length())
	var towards: Vector2 = inward.normalized() if inward.length() > 0.01 else Vector2.ZERO
	for i: int in range(0, 21):
		if rect.has_point(from + towards * reach * i / 20.0):
			return true
	var person := Vector2(RoomWays.PERSON, RoomWays.PERSON)
	return Rect2(from + towards * reach - person, person * 2.0).grow(0.02).intersects(rect)

static func shares_frame(layout: MapLayout, id: String, far: String) -> bool:
	return layout != null and layout.room_table.has(far) and layout.frame_of(far) == layout.frame_of(id)

static func between(layout: MapLayout, id: String, far: String) -> Transform3D:
	var frame: StringName = layout.frame_of(id)
	var origin: Vector3i = layout.cell_of(id)
	return RectIndex.room_transform(layout, id, frame, origin).affine_inverse() * RectIndex.room_transform(layout, far, frame, origin)

static func carried_at(carry: Transform3D, at: Array) -> Array:
	var here: Vector3 = carry * Vector3(float(at[0]), 0.0, -float(at[1]))
	return [snappedf(here.x, 0.01), snappedf(-here.z, 0.01)]

static func column_under(layout: MapLayout, id: String, far: String, joined: Dictionary) -> Dictionary:
	if not shares_frame(layout, id, far):
		return joined
	joined["at"] = carried_at(between(layout, id, far), joined["at"])
	joined["column"] = far
	return joined

static func support_under(layout: MapLayout, id: String, far: String, support: Dictionary, theirs: Dictionary, mine: Dictionary) -> Dictionary:
	if not shares_frame(layout, id, far) or not support.has("at") or not theirs.has("at") or not mine.has("at"):
		return support
	var turn: Basis = between(layout, id, far).basis.orthonormalized()
	var off: Vector3 = turn * Vector3(float(support["at"][0]) - float(theirs["at"][0]), 0.0, -(float(support["at"][1]) - float(theirs["at"][1])))
	var carried: Dictionary = support.duplicate()
	carried["at"] = [snappedf(float(mine["at"][0]) + off.x, 0.01), snappedf(float(mine["at"][1]) - off.z, 0.01)]
	if support.get("normal") is Array and (support["normal"] as Array).size() >= 2:
		var normal: Vector3 = (turn * Vector3(float(support["normal"][0]), 0.0, -float(support["normal"][1]))).normalized()
		carried["normal"] = [snappedf(normal.x, 0.001), snappedf(-normal.z, 0.001)]
	return carried

static func way_up_of(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, far: String, cache: Dictionary) -> Dictionary:
	if not catalogue.room_table.has(far) or not MapPresentation.visible_exit(catalogue.exits_of(far).get("up", {})) \
			or not id in catalogue.room_table.leads(far, "up"):
		return {}
	return placed_own(catalogue, overlay, far, [], cache, layout).get("up", {})

static func under(layout: MapLayout, id: String, far: String, above: Array[float]) -> Array[float]:
	if not shares_frame(layout, id, far) or not layout.room_table.has(id):
		return above
	var carry: Transform3D = between(layout, id, far)
	var half: float = Grid.SIZE / 2.0
	var a: Vector3 = carry * Vector3(-half + above[0], 0.0, half - above[3])
	var b: Vector3 = carry * Vector3(half - above[2], 0.0, above[1] - half)
	return [minf(a.x, b.x) + half, half - maxf(-a.z, -b.z), half - maxf(a.x, b.x), minf(-a.z, -b.z) + half]

static func stacked(layout: MapLayout, id: String, far: String, direction: String) -> bool:
	if layout == null or far.is_empty() or far == id or layout.frame_of(far) != layout.frame_of(id) or not bridged(layout, id, far).is_empty():
		return false
	var rise: int = 1 if direction == "up" else -1
	var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
	if offset.x == 0 and offset.y == 0 and offset.z == rise:
		return true
	return offset.z == 0 and RectIndex.rects_overlap(layout.rect_of(id), layout.rect_of(far)) \
		and float(rise) * layout.ground.floor_gap(far, id) >= Grid.LEVEL_HEIGHT * 0.5

static func toward_side(layout: MapLayout, id: String, far: String) -> int:
	if layout == null or far.is_empty() or far == id or layout.frame_of(far) != layout.frame_of(id):
		return -1
	var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
	var across: int = absi(offset.x)
	var along: int = absi(offset.y)
	if across == along or maxi(across, along) > 3:
		return -1
	if across > along:
		return 2 if offset.x > 0 else 0
	return 1 if offset.y > 0 else 3


const HOLE_STEP: float = 0.1

static func fit_on_plate(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, placed: Dictionary) -> Dictionary:
	var ground: GroundHeight = layout.ground
	if ground == null or not ground.owns_any() or ground.land.surface == null or not placed.has("at"):
		return placed
	var entry: Variant = ground.land.surface.plates.get(id)
	if not entry is Dictionary or ((entry as Dictionary).get("rim", []) as Array).size() != PlateRim.BEARINGS:
		return placed
	var plate: Dictionary = PlateRim.plate_from(entry, layout.centre_of(id))
	var fitted: Dictionary = _fit_on(plate, placed)
	if str(fitted["plate_fit"]) != NOWHERE:
		return fitted
	if worded_slope(placed):
		var sloped: Dictionary = fit_slope(plate, placed, fitted)
		if str(sloped["plate_fit"]) != NOWHERE:
			return sloped
	return fit_on(plate, placed, small_kind(RoomWays.finish_of_room(catalogue, overlay, id) if catalogue != null and catalogue.room_table.has(id) \
		else WayShape.FINISHED, bool(placed.get("way_door", false))), fitted)

const SMALL_KIND: String = "trapdoor"
const SMALL_NATURAL: String = "hole"

static func small_hole() -> Vector2:
	var cut: Dictionary = WayShape.hole_row(SMALL_KIND)
	return Vector2(float(cut["width"]) + WayShape.hole_rim(), float(cut["depth"]) + WayShape.hole_rim())

static func small_kind(finish: String, door: bool = false) -> Dictionary:
	if finish == WayShape.FINISH_NATURAL and not door:
		return {"way": SMALL_NATURAL, "size": small_hole()}
	return {"way": SMALL_KIND, "size": WayShape.size(SMALL_KIND)}

static func worded_slope(placed: Dictionary) -> bool:
	return str(placed.get("way", "")) == "slope" and str(placed.get("way_origin", "")) == "words" and not bool(placed.get("way_door", false))

static func small_slope(run: float) -> Dictionary:
	return {"way": "slope", "size": Vector2(float(WayShape.hole_row(SMALL_KIND)["width"]), run + float(WayShape.hole_row("slope")["front"]))}

static func slope_runs() -> Array[float]:
	var shortest: float = float(WayShape.hole_row(SMALL_KIND)["depth"])
	var longest: float = WayShape.size("slope").y - float(WayShape.hole_row("slope")["front"])
	var runs: Array[float] = []
	for k: int in range(int((longest - shortest) / HOLE_STEP + 0.001), -1, -1):
		runs.append(snappedf(shortest + HOLE_STEP * k, 0.01))
	return runs

static func fit_slope(plate: Dictionary, placed: Dictionary, own: Dictionary) -> Dictionary:
	var longest: Dictionary = {}
	for run: float in slope_runs():
		var fitted: Dictionary = fit_on(plate, placed, small_slope(run), own)
		if str(fitted["plate_fit"]) == NOWHERE:
			continue
		var at: Array = fitted["at"]
		if clear_at(fitted, Vector2(float(at[0]), float(at[1]))):
			return fitted
		if longest.is_empty():
			longest = fitted
	return own if longest.is_empty() else longest

static func small_plate_reach() -> float:
	var most: float = 0.0
	for small: Dictionary in [small_kind(WayShape.FINISH_NATURAL), small_kind(WayShape.FINISHED)]:
		var size: Vector2 = small["size"]
		var outline: Rect2 = opening_outline({"way": str(small["way"]), "size": [size.x, size.y], "at": [0.0, 0.0]}, Vector2.ZERO)
		for corner: Vector2 in [outline.position, outline.end, Vector2(outline.position.x, outline.end.y), Vector2(outline.end.x, outline.position.y)]:
			most = maxf(most, corner.length())
	return most + PlateRim.HOLE_MARGIN

const NOWHERE: String = "nowhere"
const SOUTH: int = 3
const SUPPORTED: String = "support"

static func fit_on(plate: Dictionary, placed: Dictionary, small_way: Dictionary = {}, own: Dictionary = {}) -> Dictionary:
	var fitted: Dictionary = own if not own.is_empty() else _fit_on(plate, placed)
	if small_way.is_empty():
		small_way = small_kind(WayShape.FINISHED)
	if str(fitted.get("plate_fit", "")) != NOWHERE or bool(placed.has("small_kind")):
		return fitted
	var small: Dictionary = placed.duplicate()
	small["way"] = str(small_way["way"])
	var size: Vector2 = small_way["size"]
	small["size"] = [size.x, size.y]
	var shrunk: Dictionary = _fit_on(plate, small)
	if str(shrunk.get("plate_fit", "")) == NOWHERE:
		return fitted
	shrunk["small_kind"] = str(placed.get("way", ""))
	return shrunk

static func _fit_on(plate: Dictionary, placed: Dictionary) -> Dictionary:
	var at: Array = placed["at"]
	var spot := Vector2(float(at[0]), float(at[1]))
	var outline: Rect2 = opening_outline(placed, spot)
	var how: String = "kept"
	if not PlateRim.opening_on(plate, outline):
		var room: float = opening_search_radius(plate, outline, spot)
		how = NOWHERE
		if room >= 0.0:
			var side: float = (1.0 if spot.y > 0.0 else -1.0) if spot.y != 0.0 else 1.0
			var found: Variant = null
			for people: Dictionary in [placed, {}]:
				for half: float in [side, 0.0]:
					if found == null:
						found = nearest_opening(plate, outline, spot, room, half, people)
			if found != null:
				spot = found
				how = "moved"
	var result: Dictionary = placed.duplicate()
	result["at"] = [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)] + at.slice(2)
	result["fit_plate"] = true
	result["plate_fit"] = how
	return result

static func opening_search_radius(plate: Dictionary, outline: Rect2, spot: Vector2) -> float:
	var reach: float = 0.0
	for corner: Vector2 in [outline.position, outline.end, Vector2(outline.position.x, outline.end.y), Vector2(outline.end.x, outline.position.y)]:
		reach = maxf(reach, corner.distance_to(spot))
	var most: float = 0.0
	for r: float in (plate["r"] as PackedFloat32Array):
		most = maxf(most, r)
	return most - reach - PlateRim.HOLE_MARGIN

static func opening_outline(placed: Dictionary, spot: Vector2) -> Rect2:
	var moved: Dictionary = placed.duplicate()
	moved["at"] = [spot.x, spot.y]
	var cut: Rect2 = RoomSpots.hole_rect(moved).grow(WayShape.opening_margin())
	return Rect2(Vector2(cut.position.x, -cut.end.y), cut.size)

static func nearest_opening(plate: Dictionary, outline: Rect2, spot: Vector2, room: float, half: float, people: Dictionary) -> Variant:
	var c: Vector2 = plate["c"]
	var inward: float = (c - spot).angle()
	var reach: float = c.distance_to(spot) + room
	var ring: float = HOLE_STEP
	while ring <= reach:
		var count: int = maxi(8, ceili(TAU * ring / HOLE_STEP))
		for k: int in range(count):
			var turn: float = TAU * ceilf(k * 0.5) / count * (1.0 if k % 2 == 1 else -1.0)
			var p: Vector2 = (spot + Vector2.from_angle(inward + turn) * ring).snappedf(0.01)
			if half != 0.0 and p.y * half < 0.0:
				continue
			if p.distance_to(c) <= room + 0.0001 and PlateRim.opening_on(plate, Rect2(outline.position + p - spot, outline.size)) \
					and (people.is_empty() or clear_at(people, p)):
				return p
		ring += HOLE_STEP
	return null

static func clear_at(placed: Dictionary, p: Vector2) -> bool:
	var moved: Dictionary = placed.duplicate()
	moved["at"] = [p.x, p.y]
	return RoomWays.clear_of_people(WayShape.stairwell_rect("down", moved))

static var _rules: bool = false

static func use_rules(on: bool = true) -> void:
	_rules = on

static func rules_on() -> bool:
	return _rules

static func records_apply(catalogue: Object) -> bool:
	return not _rules and catalogue != null and catalogue.has_meta(WayRecords.LAID_MAP) and WayRecords.ours(catalogue)
