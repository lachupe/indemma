class_name NamedTrees
extends RefCounted
const LapSpy_named_trees = preload("res://tools/lap_spy.gd")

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
	LapSpy_named_trees.lap("named_trees:23")
	return TreeWords.table()["sizes"][size]

static func on_open_ground(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_named_trees.lap("named_trees:26")
	return BakedRooms.look_sky(catalogue, id) == BakedRooms.OPEN and not BakedRooms.indoor(catalogue, id) and not BakedRooms.flag(catalogue, id, "aloft") \
		and str(catalogue.layout.elevation_record(id).get("kind", "")) != "tree"

static func leads(item: Dictionary, read: Callable) -> bool:
	LapSpy_named_trees.lap("named_trees:30")
	return TreeWords.is_one(item) and not item.has("at") and str((read.call(item) as Dictionary)["place"]) == MIDDLE

static func middle_first(items: Array[Dictionary], read: Callable) -> Array[Dictionary]:
	LapSpy_named_trees.lap("named_trees:33")
	var first: Array[Dictionary] = []
	LapSpy_named_trees.lap("named_trees:34")
	var rest: Array[Dictionary] = []
	LapSpy_named_trees.lap("named_trees:35")
	for item: Dictionary in items:
		LapSpy_named_trees.lap("named_trees:36")
		(first if leads(item, read) else rest).append(item)
	LapSpy_named_trees.lap("named_trees:37")
	first.append_array(rest)
	LapSpy_named_trees.lap("named_trees:38")
	return first

static func names_none(item: Dictionary, read: Callable) -> bool:
	LapSpy_named_trees.lap("named_trees:41")
	return TreeWords.is_one(item) and not item.has("at") and str((read.call(item) as Dictionary)["state"]) == TreeWords.NONE

static func told(items: Array[Dictionary], read: Callable, wooded: Callable) -> Array[Dictionary]:
	LapSpy_named_trees.lap("named_trees:44")
	if not items.any(TreeWords.is_one):
		LapSpy_named_trees.lap("named_trees:45")
		return items
	LapSpy_named_trees.lap("named_trees:46")
	var between: int = items.find_custom(func(item: Dictionary) -> bool: return bool((read.call(item) as Dictionary).get("between", false)))
	LapSpy_named_trees.lap("named_trees:47")
	var result: Array[Dictionary] = []
	LapSpy_named_trees.lap("named_trees:48")
	for item: Dictionary in items:
		LapSpy_named_trees.lap("named_trees:49")
		if not TreeWords.is_one(item) or item.has("at"):
			LapSpy_named_trees.lap("named_trees:50")
			result.append(item)
			LapSpy_named_trees.lap("named_trees:51")
			continue
		LapSpy_named_trees.lap("named_trees:52")
		var words: Dictionary = read.call(item)
		LapSpy_named_trees.lap("named_trees:53")
		var tree: Dictionary = item.duplicate()
		LapSpy_named_trees.lap("named_trees:54")
		result.append(tree)
		LapSpy_named_trees.lap("named_trees:55")
		if between >= 0:
			LapSpy_named_trees.lap("named_trees:56")
			tree["between"] = str(items[between]["prop"])
			LapSpy_named_trees.lap("named_trees:57")
			if int(tree.get("n", 0)) < 2:
				LapSpy_named_trees.lap("named_trees:58")
				tree["n"] = 2
		LapSpy_named_trees.lap("named_trees:59")
		var amount: String = str(tree.get("amount", "one"))
		LapSpy_named_trees.lap("named_trees:60")
		if int(tree.get("n", 0)) > 0:
			LapSpy_named_trees.lap("named_trees:61")
			continue
		LapSpy_named_trees.lap("named_trees:62")
		if amount == "one" and (not bool(words["plural"]) or bool(wooded.call())):
			LapSpy_named_trees.lap("named_trees:63")
			continue
		LapSpy_named_trees.lap("named_trees:64")
		if words["place"] == ROWS:
			LapSpy_named_trees.lap("named_trees:65")
			tree["stand"] = int(size_row(str(words["size"]))["row"])
		elif amount == "one":
			LapSpy_named_trees.lap("named_trees:67")
			tree["amount"] = "few"
	LapSpy_named_trees.lap("named_trees:68")
	return result

static func voice(item: Dictionary, copy: int, total: int) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:71")
	var result: Dictionary = {}
	LapSpy_named_trees.lap("named_trees:72")
	if total < 2 or not TreeWords.is_one(item):
		LapSpy_named_trees.lap("named_trees:73")
		return result
	LapSpy_named_trees.lap("named_trees:74")
	if item.has("between") and copy >= total - 2:
		LapSpy_named_trees.lap("named_trees:75")
		result["flank"] = copy - (total - 2)
	LapSpy_named_trees.lap("named_trees:76")
	var quotes: Array[String] = TreeWords.merged_quotes(item)
	LapSpy_named_trees.lap("named_trees:77")
	var last: int = total
	LapSpy_named_trees.lap("named_trees:78")
	for index: int in range(quotes.size() - 1, -1, -1):
		LapSpy_named_trees.lap("named_trees:79")
		if last < 2:
			LapSpy_named_trees.lap("named_trees:80")
			break
		LapSpy_named_trees.lap("named_trees:81")
		var first: int = last - TreeWords.number_in(quotes[index], last - 1)
		LapSpy_named_trees.lap("named_trees:82")
		if copy >= first and copy < last:
			LapSpy_named_trees.lap("named_trees:83")
			result.merge(TreeWords.voiced(quotes[index]))
			LapSpy_named_trees.lap("named_trees:84")
			break
		LapSpy_named_trees.lap("named_trees:85")
		last = first
	LapSpy_named_trees.lap("named_trees:86")
	return result

static func models_of(species: String) -> Array:
	LapSpy_named_trees.lap("named_trees:89")
	if species in ["", TreeWords.MIXED]:
		LapSpy_named_trees.lap("named_trees:90")
		return []
	LapSpy_named_trees.lap("named_trees:91")
	return NatureKit.trial_models((TreeWords.table()["fruit"] as Dictionary)["models"] if species == TreeWords.FRUIT else [species])

static func pieces_wanted() -> Array[Dictionary]:
	LapSpy_named_trees.lap("named_trees:94")
	var lying: Dictionary = TreeWords.table()["lying"]
	LapSpy_named_trees.lap("named_trees:95")
	var named: Array = (TreeWords.table()["fruit"] as Dictionary)["models"] + (TreeWords.table()["stumps"] as Dictionary)["models"] + lying["birch"]
	LapSpy_named_trees.lap("named_trees:96")
	for by_size: Dictionary in [lying["models"], TreeWords.table()["dead"]]:
		LapSpy_named_trees.lap("named_trees:97")
		for models: Array in by_size.values():
			LapSpy_named_trees.lap("named_trees:98")
			named.append_array(models)
	LapSpy_named_trees.lap("named_trees:99")
	for row: Array in NatureKit.tree_trial().get("species", []):
		LapSpy_named_trees.lap("named_trees:100")
		named.append(row[1])
	LapSpy_named_trees.lap("named_trees:101")
	return [{"any": NatureKit.trial_models(named)}]

static func grown_by(layout: MapLayout, id: String) -> float:
	LapSpy_named_trees.lap("named_trees:104")
	var back: Vector3 = RectIndex.shape_back_of(layout, id).get_scale()
	LapSpy_named_trees.lap("named_trees:105")
	return clampf(maxf(back.x, back.z), 1.0, GROW_MOST)

static func spec_of(base: Dictionary, words: Dictionary, sides: Array[Dictionary], grown: float, open_ground: bool) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:108")
	if (base.get("pieces", []) as Array).is_empty():
		LapSpy_named_trees.lap("named_trees:109")
		return base
	LapSpy_named_trees.lap("named_trees:110")
	var size: String = str(words["size"])
	LapSpy_named_trees.lap("named_trees:111")
	if size in TreeWords.TALL and not (open_ground and bool(words["here"])):
		LapSpy_named_trees.lap("named_trees:112")
		size = TreeWords.NORMAL
	LapSpy_named_trees.lap("named_trees:113")
	var state: String = str(words["state"])
	LapSpy_named_trees.lap("named_trees:114")
	var result: Dictionary = base.duplicate(true)
	LapSpy_named_trees.lap("named_trees:115")
	result["size"] = size
	LapSpy_named_trees.lap("named_trees:116")
	result[STATE] = state
	LapSpy_named_trees.lap("named_trees:117")
	if state == TreeWords.LYING:
		LapSpy_named_trees.lap("named_trees:118")
		return lying_spec(result, words, size, grown)
	LapSpy_named_trees.lap("named_trees:119")
	var row: Dictionary = size_row(size)
	LapSpy_named_trees.lap("named_trees:120")
	var piece: Dictionary = result["pieces"][0]
	LapSpy_named_trees.lap("named_trees:121")
	piece["height"] = float(row["height"])
	LapSpy_named_trees.lap("named_trees:122")
	piece["widest"] = float(row["widest"])
	LapSpy_named_trees.lap("named_trees:123")
	var models: Array = models_of(str(words["species"]))
	LapSpy_named_trees.lap("named_trees:124")
	if state == TreeWords.DEAD:
		LapSpy_named_trees.lap("named_trees:125")
		models = NatureKit.trial_models((TreeWords.table()["dead"] as Dictionary)[size])
	elif state == TreeWords.STUMP:
		LapSpy_named_trees.lap("named_trees:127")
		var stump: Dictionary = (TreeWords.table()["stumps"] as Dictionary)["sizes"][size]
		LapSpy_named_trees.lap("named_trees:128")
		piece["height"] = float(stump["height"])
		LapSpy_named_trees.lap("named_trees:129")
		piece["widest"] = float(stump["widest"])
		LapSpy_named_trees.lap("named_trees:130")
		models = NatureKit.trial_models((TreeWords.table()["stumps"] as Dictionary)["models"])
	LapSpy_named_trees.lap("named_trees:131")
	if not models.is_empty():
		LapSpy_named_trees.lap("named_trees:132")
		piece["piece"] = str(models[0])
		LapSpy_named_trees.lap("named_trees:133")
		piece["any"] = models
	LapSpy_named_trees.lap("named_trees:134")
	result["trunk"] = float(row["trunk"]) * grown
	LapSpy_named_trees.lap("named_trees:135")
	var place: String = str(words["place"])
	LapSpy_named_trees.lap("named_trees:136")
	if place.is_empty() and size in TreeWords.TALL and sides.any(func(side: Dictionary) -> bool: return str(side["kind"]) == "stone"):
		LapSpy_named_trees.lap("named_trees:137")
		place = BESIDE_WALLS
	LapSpy_named_trees.lap("named_trees:138")
	return standing_at(result, place) if not place.is_empty() else result

static func lying_spec(spec: Dictionary, words: Dictionary, size: String, grown: float) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:141")
	var lying: Dictionary = TreeWords.table()["lying"]
	LapSpy_named_trees.lap("named_trees:142")
	var row: Dictionary = (lying["sizes"] as Dictionary)[size]
	LapSpy_named_trees.lap("named_trees:143")
	var models: Array = NatureKit.trial_models(lying["birch"] if words["species"] == TreeWords.BIRCH else (lying["models"] as Dictionary)[size])
	LapSpy_named_trees.lap("named_trees:144")
	if models.is_empty():
		LapSpy_named_trees.lap("named_trees:145")
		models = ["log"]
	LapSpy_named_trees.lap("named_trees:146")
	var piece: Dictionary = {"piece": str(models[0]), "any": models, "width": float(row["length"]), "yaw": PI / 2.0}
	LapSpy_named_trees.lap("named_trees:147")
	spec["pieces"] = [piece]
	LapSpy_named_trees.lap("named_trees:148")
	spec["place"] = FALLEN
	LapSpy_named_trees.lap("named_trees:149")
	spec["near"] = words["place"] == MIDDLE
	LapSpy_named_trees.lap("named_trees:150")
	spec["footprint"] = float(row["half"]) * grown
	LapSpy_named_trees.lap("named_trees:151")
	spec["length"] = float(row["length"]) * grown
	LapSpy_named_trees.lap("named_trees:152")
	return spec

static func shorter(spec: Dictionary, share: float) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:155")
	var result: Dictionary = spec.duplicate(true)
	LapSpy_named_trees.lap("named_trees:156")
	result["length"] = float(spec["length"]) * share
	LapSpy_named_trees.lap("named_trees:157")
	result["footprint"] = float(spec["footprint"]) * share
	LapSpy_named_trees.lap("named_trees:158")
	var piece: Dictionary = result["pieces"][0]
	LapSpy_named_trees.lap("named_trees:159")
	piece["width"] = float(piece["width"]) * share
	LapSpy_named_trees.lap("named_trees:160")
	return result

static func standing_at(spec: Dictionary, place: String) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:163")
	var result: Dictionary = spec.duplicate()
	LapSpy_named_trees.lap("named_trees:164")
	result["place"] = place
	LapSpy_named_trees.lap("named_trees:165")
	result["footprint"] = float(spec["trunk"])
	LapSpy_named_trees.lap("named_trees:166")
	return result

static func slots(place: String, spec: Dictionary, area: ActiveArea, sides: Array[Dictionary], rng: RandomNumberGenerator, checked: bool = true) -> Array[Dictionary]:
	LapSpy_named_trees.lap("named_trees:169")
	var radius: float = float(spec["footprint"])
	LapSpy_named_trees.lap("named_trees:170")
	if place == FALLEN:
		LapSpy_named_trees.lap("named_trees:171")
		return lying_slots(spec, area, sides, rng)
	LapSpy_named_trees.lap("named_trees:172")
	var row: Dictionary = size_row(str(spec["size"]))
	LapSpy_named_trees.lap("named_trees:173")
	var points: Array[Vector3] = []
	LapSpy_named_trees.lap("named_trees:174")
	match place:
		MIDDLE:
			LapSpy_named_trees.lap("named_trees:176")
			points = middle_points(rng)
		ROWS:
			LapSpy_named_trees.lap("named_trees:178")
			points = row_points(area, row, rng)
		FRONT:
			LapSpy_named_trees.lap("named_trees:180")
			points = front_points(sides, row, radius, rng)
	LapSpy_named_trees.lap("named_trees:181")
	var result: Array[Dictionary] = []
	LapSpy_named_trees.lap("named_trees:182")
	for point: Vector3 in points:
		LapSpy_named_trees.lap("named_trees:183")
		if not checked or stands_clear(area, sides, point, radius):
			LapSpy_named_trees.lap("named_trees:184")
			result.append(slot_at(point))
	LapSpy_named_trees.lap("named_trees:185")
	return result

static func lying_slots(spec: Dictionary, area: ActiveArea, sides: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	LapSpy_named_trees.lap("named_trees:188")
	var half: float = Grid.SIZE * 0.5 - FLOOR_EDGE
	LapSpy_named_trees.lap("named_trees:189")
	var radius: float = float(spec["footprint"])
	LapSpy_named_trees.lap("named_trees:190")
	var slack: float = maxf(half - float(spec["length"]) * 0.5, 0.0)
	LapSpy_named_trees.lap("named_trees:191")
	var outs: Array[float] = [ActiveArea.WAY_HALF * area.play_scale + radius + FLOOR_EDGE, half - radius]
	LapSpy_named_trees.lap("named_trees:192")
	if not bool(spec["near"]):
		LapSpy_named_trees.lap("named_trees:193")
		outs.reverse()
	LapSpy_named_trees.lap("named_trees:194")
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	LapSpy_named_trees.lap("named_trees:195")
	var first: int = rng.randi_range(0, 1)
	LapSpy_named_trees.lap("named_trees:196")
	var result: Array[Dictionary] = []
	LapSpy_named_trees.lap("named_trees:197")
	for out: float in outs:
		LapSpy_named_trees.lap("named_trees:198")
		for turn: int in range(2):
			LapSpy_named_trees.lap("named_trees:199")
			var along: Vector3 = Vector3.BACK if (first + turn) % 2 == 0 else Vector3.RIGHT
			LapSpy_named_trees.lap("named_trees:200")
			var across := Vector3(along.z, 0.0, along.x)
			LapSpy_named_trees.lap("named_trees:201")
			for side: float in [flip, -flip]:
				LapSpy_named_trees.lap("named_trees:202")
				for shift: float in [0.0, slack * flip, -slack * flip]:
					LapSpy_named_trees.lap("named_trees:203")
					var slot: Dictionary = {"position": across * out * side + along * shift, "yaw": atan2(along.x, along.z) + (PI if flip < 0.0 else 0.0),
						"side": -1, "lane_ok": true}
					LapSpy_named_trees.lap("named_trees:205")
					if PropPlan.footprints(spec, slot).all(func(circle: Vector3) -> bool: return stands_clear(area, sides, Vector3(circle.x, 0.0, circle.y), circle.z)):
						LapSpy_named_trees.lap("named_trees:206")
						result.append(slot)
	LapSpy_named_trees.lap("named_trees:207")
	return result

static func slot_at(point: Vector3) -> Dictionary:
	LapSpy_named_trees.lap("named_trees:210")
	return {"position": point, "yaw": atan2(-point.x, -point.z), "side": -1, "lane_ok": true}

static func stands_clear(area: ActiveArea, sides: Array[Dictionary], point: Vector3, radius: float) -> bool:
	LapSpy_named_trees.lap("named_trees:213")
	if Vector2(point.x - area.stand.x, point.z - area.stand.z).length() < radius + STAND_CLEAR or area.on_way(point, radius):
		LapSpy_named_trees.lap("named_trees:214")
		return false
	LapSpy_named_trees.lap("named_trees:215")
	for side: int in range(sides.size()):
		LapSpy_named_trees.lap("named_trees:216")
		var normal: Vector3 = ActiveArea.SIDE_NORMALS[side]
		LapSpy_named_trees.lap("named_trees:217")
		if bool(sides[side]["opening"]) and point.dot(normal) > DOOR_DEEP \
				and absf(point.dot(Vector3(-normal.z, 0.0, normal.x))) < ActiveArea.WAY_HALF + radius:
			LapSpy_named_trees.lap("named_trees:219")
			return false
	LapSpy_named_trees.lap("named_trees:220")
	return true

static func middle_points(rng: RandomNumberGenerator) -> Array[Vector3]:
	LapSpy_named_trees.lap("named_trees:223")
	var first: int = rng.randi_range(0, TURNS - 1)
	LapSpy_named_trees.lap("named_trees:224")
	var points: Array[Vector3] = [Vector3.ZERO]
	LapSpy_named_trees.lap("named_trees:225")
	for ring: int in range(1, floori(MIDDLE_MOST / STEP) + 1):
		LapSpy_named_trees.lap("named_trees:226")
		for turn: int in range(TURNS):
			LapSpy_named_trees.lap("named_trees:227")
			points.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * (first + turn) / TURNS) * STEP * ring)
	LapSpy_named_trees.lap("named_trees:228")
	return points

static func road_along(area: ActiveArea) -> Vector3:
	LapSpy_named_trees.lap("named_trees:231")
	var doors: Array[int] = []
	LapSpy_named_trees.lap("named_trees:232")
	for way: PackedVector3Array in area.ways:
		LapSpy_named_trees.lap("named_trees:233")
		doors.append(side_at(way[1]))
	LapSpy_named_trees.lap("named_trees:234")
	for side: int in doors:
		LapSpy_named_trees.lap("named_trees:235")
		if (side + 2) % 4 in doors:
			LapSpy_named_trees.lap("named_trees:236")
			return ActiveArea.SIDE_NORMALS[side].abs()
	LapSpy_named_trees.lap("named_trees:237")
	return ActiveArea.SIDE_NORMALS[doors[0]].abs() if not doors.is_empty() else Vector3.RIGHT

static func side_at(point: Vector3) -> int:
	LapSpy_named_trees.lap("named_trees:240")
	var best: int = 0
	LapSpy_named_trees.lap("named_trees:241")
	for side: int in range(ActiveArea.SIDE_NORMALS.size()):
		LapSpy_named_trees.lap("named_trees:242")
		if point.dot(ActiveArea.SIDE_NORMALS[side]) > point.dot(ActiveArea.SIDE_NORMALS[best]):
			LapSpy_named_trees.lap("named_trees:243")
			best = side
	LapSpy_named_trees.lap("named_trees:244")
	return best

static func row_points(area: ActiveArea, row: Dictionary, rng: RandomNumberGenerator) -> Array[Vector3]:
	LapSpy_named_trees.lap("named_trees:247")
	var along: Vector3 = road_along(area)
	LapSpy_named_trees.lap("named_trees:248")
	var across := Vector3(along.z, 0.0, along.x)
	LapSpy_named_trees.lap("named_trees:249")
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	LapSpy_named_trees.lap("named_trees:250")
	var turn: float = 1.0 if rng.randf() < 0.5 else -1.0
	LapSpy_named_trees.lap("named_trees:251")
	var points: Array[Vector3] = []
	LapSpy_named_trees.lap("named_trees:252")
	for step: Variant in row["along"]:
		LapSpy_named_trees.lap("named_trees:253")
		for side: float in [flip, -flip]:
			LapSpy_named_trees.lap("named_trees:254")
			points.append(along * float(step) * turn + across * float(row["across"]) * side)
	LapSpy_named_trees.lap("named_trees:255")
	return points

static func front_points(sides: Array[Dictionary], row: Dictionary, radius: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	LapSpy_named_trees.lap("named_trees:258")
	var first: int = rng.randi_range(0, 3)
	LapSpy_named_trees.lap("named_trees:259")
	var flip: float = 1.0 if rng.randf() < 0.5 else -1.0
	LapSpy_named_trees.lap("named_trees:260")
	var walled: Array[int] = []
	LapSpy_named_trees.lap("named_trees:261")
	var hedged: Array[int] = []
	LapSpy_named_trees.lap("named_trees:262")
	var open: Array[int] = []
	LapSpy_named_trees.lap("named_trees:263")
	for turn: int in range(4):
		LapSpy_named_trees.lap("named_trees:264")
		var side: int = (first + turn) % 4
		LapSpy_named_trees.lap("named_trees:265")
		var kind: String = str(sides[side]["kind"])
		LapSpy_named_trees.lap("named_trees:266")
		(walled if kind == "stone" else open if kind == "none" else hedged).append(side)
	LapSpy_named_trees.lap("named_trees:267")
	var points: Array[Vector3] = []
	LapSpy_named_trees.lap("named_trees:268")
	for group: Array in [[walled, maxf(float(row["inset"]), radius)], [hedged, radius + HEDGE_INSET], [open, radius + HEDGE_INSET]]:
		LapSpy_named_trees.lap("named_trees:269")
		var inset: float = group[1]
		LapSpy_named_trees.lap("named_trees:270")
		for offset: float in FRONT_ALONG:
			LapSpy_named_trees.lap("named_trees:271")
			for side: int in group[0]:
				LapSpy_named_trees.lap("named_trees:272")
				var normal: Vector3 = ActiveArea.SIDE_NORMALS[side]
				LapSpy_named_trees.lap("named_trees:273")
				points.append(normal * (Grid.SIZE * 0.5 - inset) + Vector3(-normal.z, 0.0, normal.x) * offset * flip)
	LapSpy_named_trees.lap("named_trees:274")
	return points
