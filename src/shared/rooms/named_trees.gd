class_name NamedTrees
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const MIDDLE: String = TreeWords.MIDDLE
const ROWS: String = TreeWords.ROWS
const FRONT: String = TreeWords.FRONT
const FALLEN: String = "tree_lying"
const PLACES: Array[String] = [MIDDLE, ROWS, FRONT, FALLEN]
const BESIDE_WALLS: String = "quadrant"
const STATE: String = "tree_state"
const STAND_CLEAR: float = 0.9
const DOOR_DEEP: float = 4.0
const TURNS: int = 8
const STEP: float = 0.4
const MIDDLE_MOST: float = 5.2
const HEDGE_INSET: float = 0.9
const GROW_MOST: float = 2.0
const FLOOR_EDGE: float = 0.2
const FRONT_ALONG: Array[float] = [-4.8, 4.8, 0.0, -2.6, 2.6]

static func size_row(size: String) -> Dictionary:
	return TreeWords.table()["sizes"][size]

static func on_open_ground(catalogue: MapCatalogue, id: String) -> bool:
	return BakedRooms.look_sky(catalogue, id) == BakedRooms.OPEN and not BakedRooms.indoor(catalogue, id) and not up_a_tree(catalogue, id) \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) != "tree"

static func up_a_tree(catalogue: MapCatalogue, id: String) -> bool:
	return BakedRooms.flag(catalogue, id, "aloft") or TypedRead.flag(BakedRooms.record(catalogue, id, "look"), "up_a_tree")

static func leads(item: Dictionary, read: Callable) -> bool:
	return TreeWords.is_one(item) and not item.has("at") and str((read.call(item) as Dictionary)["place"]) == MIDDLE

static func middle_first(items: Array[Dictionary], read: Callable) -> Array[Dictionary]:
	var first: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for item: Dictionary in items:
		(first if leads(item, read) else rest).append(item)
	first.append_array(rest)
	return first

static func names_none(item: Dictionary, read: Callable) -> bool:
	return TreeWords.is_one(item) and not item.has("at") and str((read.call(item) as Dictionary)["state"]) == TreeWords.NONE

static func told(items: Array[Dictionary], read: Callable, wooded: Callable) -> Array[Dictionary]:
	if not items.any(TreeWords.is_one):
		return items
	var between: int = items.find_custom(func(item: Dictionary) -> bool: return bool((read.call(item) as Dictionary).get("between", false)))
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		if not TreeWords.is_one(item) or item.has("at"):
			result.append(item)
			continue
		var words: Dictionary = read.call(item)
		var tree: Dictionary = item.duplicate()
		result.append(tree)
		if between >= 0:
			tree["between"] = str(items[between]["prop"])
			if int(tree.get("n", 0)) < 2:
				tree["n"] = 2
		var amount: String = str(tree.get("amount", "one"))
		if int(tree.get("n", 0)) > 0:
			continue
		if amount == "one" and (not bool(words["plural"]) or bool(wooded.call())):
			continue
		if words["place"] == ROWS:
			tree["stand"] = int(size_row(str(words["size"]))["row"])
		elif amount == "one":
			tree["amount"] = "few"
	return result

static func voice(item: Dictionary, copy: int, total: int) -> Dictionary:
	var result: Dictionary = {}
	if total < 2 or not TreeWords.is_one(item):
		return result
	if item.has("between") and copy >= total - 2:
		result["flank"] = copy - (total - 2)
	var quotes: Array[String] = TreeWords.merged_quotes(item)
	var last: int = total
	for index: int in range(quotes.size() - 1, -1, -1):
		if last < 2:
			break
		var first: int = last - TreeWords.number_in(quotes[index], last - 1)
		if copy >= first and copy < last:
			result.merge(TreeWords.voiced(quotes[index]))
			break
		last = first
	return result

static func models_of(species: String) -> Array:
	if species in ["", TreeWords.MIXED]:
		return []
	return NatureKit.trial_models((TreeWords.table()["fruit"] as Dictionary)["models"] if species == TreeWords.FRUIT else [species])

static func pieces_wanted() -> Array[Dictionary]:
	var lying: Dictionary = TreeWords.table()["lying"]
	var named: Array = (TreeWords.table()["fruit"] as Dictionary)["models"] + (TreeWords.table()["stumps"] as Dictionary)["models"] + lying["birch"]
	for by_size: Dictionary in [lying["models"], TreeWords.table()["dead"]]:
		for models: Array in by_size.values():
			named.append_array(models)
	for row: Array in NatureKit.tree_trial().get("species", []):
		named.append(row[1])
	return [{"any": NatureKit.trial_models(named)}]

static func grown_by(layout: MapLayout, id: String) -> float:
	var back: Vector3 = RectIndex.shape_back_of(layout, id).get_scale()
	return clampf(maxf(back.x, back.z), 1.0, GROW_MOST)

static func spec_of(base: Dictionary, words: Dictionary, sides: Array[Dictionary], grown: float, open_ground: bool) -> Dictionary:
	if (base.get("pieces", []) as Array).is_empty():
		return base
	var size: String = str(words["size"])
	if size in TreeWords.TALL and not (open_ground and bool(words["here"])):
		size = TreeWords.NORMAL
	var state: String = str(words["state"])
	var result: Dictionary = base.duplicate(true)
	result["size"] = size
	result[STATE] = state
	if state == TreeWords.LYING:
		return lying_spec(result, words, size, grown)
	var row: Dictionary = size_row(size)
	var piece: Dictionary = result["pieces"][0]
	piece["height"] = float(row["height"])
	piece["widest"] = float(row["widest"])
	var models: Array = models_of(str(words["species"]))
	if state == TreeWords.DEAD:
		models = NatureKit.trial_models((TreeWords.table()["dead"] as Dictionary)[size])
	elif state == TreeWords.STUMP:
		var stump: Dictionary = (TreeWords.table()["stumps"] as Dictionary)["sizes"][size]
		piece["height"] = float(stump["height"])
		piece["widest"] = float(stump["widest"])
		models = NatureKit.trial_models((TreeWords.table()["stumps"] as Dictionary)["models"])
	if not models.is_empty():
		piece["piece"] = str(models[0])
		piece["any"] = models
	result["trunk"] = float(row["trunk"]) * grown
	var place: String = str(words["place"])
	if place.is_empty() and size in TreeWords.TALL and sides.any(func(side: Dictionary) -> bool: return str(side["kind"]) == "stone"):
		place = BESIDE_WALLS
	return standing_at(result, place) if not place.is_empty() else result

static func lying_spec(spec: Dictionary, words: Dictionary, size: String, grown: float) -> Dictionary:
	var lying: Dictionary = TreeWords.table()["lying"]
	var row: Dictionary = (lying["sizes"] as Dictionary)[size]
	var models: Array = NatureKit.trial_models(lying["birch"] if words["species"] == TreeWords.BIRCH else (lying["models"] as Dictionary)[size])
	if models.is_empty():
		models = ["log"]
	var piece: Dictionary = {"piece": str(models[0]), "any": models, "width": float(row["length"]), "yaw": PI / 2.0}
	spec["pieces"] = [piece]
	spec["place"] = FALLEN
	spec["near"] = words["place"] == MIDDLE
	spec["footprint"] = float(row["half"]) * grown
	spec["length"] = float(row["length"]) * grown
	return spec

static func shorter(spec: Dictionary, share: float) -> Dictionary:
	var result: Dictionary = spec.duplicate(true)
	result["length"] = float(spec["length"]) * share
	result["footprint"] = float(spec["footprint"]) * share
	var piece: Dictionary = result["pieces"][0]
	piece["width"] = float(piece["width"]) * share
	return result

static func standing_at(spec: Dictionary, place: String) -> Dictionary:
	var result: Dictionary = spec.duplicate()
	result["place"] = place
	result["footprint"] = float(spec["trunk"])
	return result

static func slots(place: String, spec: Dictionary, area: ActiveArea, sides: Array[Dictionary], rng: RandomNumberGenerator, checked: bool = true) -> Array[Dictionary]:
	var radius: float = float(spec["footprint"])
	if place == FALLEN:
		return lying_slots(spec, area, sides, rng)
	var row: Dictionary = size_row(str(spec["size"]))
	var points: Array[Vector3] = []
	match place:
		MIDDLE:
			points = middle_points(rng)
		ROWS:
			points = row_points(area, row, rng)
		FRONT:
			points = front_points(sides, row, radius, rng)
	var result: Array[Dictionary] = []
	for point: Vector3 in points:
		if not checked or stands_clear(area, sides, point, radius):
			result.append(slot_at(point))
	return result

static func lying_slots(spec: Dictionary, area: ActiveArea, sides: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var half: float = Grid.SIZE * 0.5 - FLOOR_EDGE
	var radius: float = float(spec["footprint"])
	var slack: float = maxf(half - float(spec["length"]) * 0.5, 0.0)
	var outs: Array[float] = [ActiveArea.WAY_HALF * area.play_scale + radius + FLOOR_EDGE, half - radius]
	if not bool(spec["near"]):
		outs.reverse()
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	var first: int = rng.randi_range(0, 1)
	var result: Array[Dictionary] = []
	for out: float in outs:
		for turn: int in range(2):
			var along: Vector3 = Vector3.BACK if (first + turn) % 2 == 0 else Vector3.RIGHT
			var across := Vector3(along.z, 0.0, along.x)
			for side: float in [flip, -flip]:
				for shift: float in [0.0, slack * flip, -slack * flip]:
					var slot: Dictionary = {"position": across * out * side + along * shift, "yaw": atan2(along.x, along.z) + (PI if flip < 0.0 else 0.0),
						"side": -1, "lane_ok": true}
					if PropPlan.footprints(spec, slot).all(func(circle: Vector3) -> bool: return stands_clear(area, sides, Vector3(circle.x, 0.0, circle.y), circle.z)):
						result.append(slot)
	return result

static func slot_at(point: Vector3) -> Dictionary:
	return {"position": point, "yaw": atan2(-point.x, -point.z), "side": -1, "lane_ok": true}

static func stands_clear(area: ActiveArea, sides: Array[Dictionary], point: Vector3, radius: float) -> bool:
	if Vector2(point.x - area.stand.x, point.z - area.stand.z).length() < radius + STAND_CLEAR or area.on_way(point, radius):
		return false
	for side: int in range(sides.size()):
		var normal: Vector3 = ActiveArea.SIDE_NORMALS[side]
		if bool(sides[side]["opening"]) and point.dot(normal) > DOOR_DEEP \
				and absf(point.dot(Vector3(-normal.z, 0.0, normal.x))) < ActiveArea.WAY_HALF + radius:
			return false
	return true

static func middle_points(rng: RandomNumberGenerator) -> Array[Vector3]:
	var first: int = rng.randi_range(0, TURNS - 1)
	var points: Array[Vector3] = [Vector3.ZERO]
	for ring: int in range(1, floori(MIDDLE_MOST / STEP) + 1):
		for turn: int in range(TURNS):
			points.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * (first + turn) / TURNS) * STEP * ring)
	return points

static func road_along(area: ActiveArea) -> Vector3:
	var doors: Array[int] = []
	for way: PackedVector3Array in area.ways:
		doors.append(side_at(way[1]))
	for side: int in doors:
		if (side + 2) % 4 in doors:
			return ActiveArea.SIDE_NORMALS[side].abs()
	return ActiveArea.SIDE_NORMALS[doors[0]].abs() if not doors.is_empty() else Vector3.RIGHT

static func side_at(point: Vector3) -> int:
	var best: int = 0
	for side: int in range(ActiveArea.SIDE_NORMALS.size()):
		if point.dot(ActiveArea.SIDE_NORMALS[side]) > point.dot(ActiveArea.SIDE_NORMALS[best]):
			best = side
	return best

static func row_points(area: ActiveArea, row: Dictionary, rng: RandomNumberGenerator) -> Array[Vector3]:
	var along: Vector3 = road_along(area)
	var across := Vector3(along.z, 0.0, along.x)
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	var turn: float = 1.0 if rng.randf() < 0.5 else -1.0
	var points: Array[Vector3] = []
	for step: Variant in row["along"]:
		for side: float in [flip, -flip]:
			points.append(along * float(step) * turn + across * float(row["across"]) * side)
	return points

static func front_points(sides: Array[Dictionary], row: Dictionary, radius: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var first: int = rng.randi_range(0, 3)
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	var walled: Array[int] = []
	var hedged: Array[int] = []
	var open: Array[int] = []
	for turn: int in range(4):
		var side: int = (first + turn) % 4
		var kind: String = str(sides[side]["kind"])
		(walled if kind == "stone" else open if kind == "none" else hedged).append(side)
	var points: Array[Vector3] = []
	for group: Array in [[walled, maxf(float(row["inset"]), radius)], [hedged, radius + HEDGE_INSET], [open, radius + HEDGE_INSET]]:
		var inset: float = group[1]
		for offset: float in FRONT_ALONG:
			for side: int in group[0]:
				var normal: Vector3 = ActiveArea.SIDE_NORMALS[side]
				points.append(normal * (Grid.SIZE * 0.5 - inset) + Vector3(-normal.z, 0.0, normal.x) * offset * flip)
	return points
