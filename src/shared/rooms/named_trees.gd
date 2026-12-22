class_name NamedTrees
extends RefCounted

const PATH: String = "res://data/props/named_trees.json"
const KIND: String = "tree"
const MIDDLE: String = "tree_middle"
const ROWS: String = "tree_rows"
const FRONT: String = "tree_front"
const PLACES: Array[String] = [MIDDLE, ROWS, FRONT]
const BESIDE_WALLS: String = "quadrant"
const FRUIT: String = "fruit"
const NORMAL: String = "normal"
const TALL: Array[String] = ["large", "massive"]
const STAND_CLEAR: float = 0.9
const DOOR_DEEP: float = 4.0
const TURNS: int = 8
const STEP: float = 0.4
const MIDDLE_MOST: float = 5.2
const HEDGE_INSET: float = 0.9
const GROW_MOST: float = 2.0
const FRONT_ALONG: Array[float] = [-4.8, 4.8, 0.0, -2.6, 2.6]

static func table() -> Dictionary:
	return JsonFile.fixed(PATH)

static func is_one(item: Dictionary) -> bool:
	var name: String = str(item["prop"])
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(name) == KIND and PropNames.appearance_of(name).is_empty()

static func said(pattern: String, text: String) -> bool:
	return WordLists.compiled("\\b(?:%s)\\b" % pattern).search(text) != null

static func size_row(size: String) -> Dictionary:
	return table()["sizes"][size]

static func size_of(item: Dictionary) -> String:
	var size: String = str(item.get("size", ""))
	return size if (table()["sizes"] as Dictionary).has(size) else size_said(words_of(str(item.get("evidence", ""))))

static func size_said(text: String) -> String:
	for row: Array in table()["size_words"]:
		if said("(?:%s),?(?: [\\w-]+,?){0,2} (?:%s|%s)" % [row[1], table()["single"], table()["plural"]], text):
			return str(row[0])
	return NORMAL

static func words_of(evidence: String) -> String:
	var text: String = RoomWords.normalize(evidence).trim_prefix("reading: ")
	var tail: int = text.rfind("[rr-7")
	if tail >= 0:
		text = text.left(tail)
	var first: int = text.find(" ")
	return text.substr(first + 1) if first >= 0 else ""

static func quote_of(evidence: String) -> String:
	var parts: PackedStringArray = RoomWords.normalize(evidence).split("\"")
	return parts[1] if parts.size() > 2 else ""

static func sentence_of(item: Dictionary, description: String) -> String:
	var quote: String = quote_of(str(item.get("evidence", "")))
	var at: int = description.find(quote) if not quote.is_empty() else -1
	if at < 0:
		return ""
	var from: int = description.rfind(".", at) + 1
	var to: int = description.find(".", at + quote.length() - 1)
	return description.substr(from, (to if to >= 0 else description.length()) - from)

static func species_of(item: Dictionary, description: String) -> String:
	var rows: Array = [[str((table()["fruit"] as Dictionary)["words"]), FRUIT]]
	rows.append_array(NatureKit.tree_trial().get("species", []))
	for text: String in [words_of(str(item.get("evidence", ""))), sentence_of(item, description)]:
		var found: String = TreeSpecies.read_species("", text, rows)
		if not found.is_empty():
			return found
	return ""

static func place_said(text: String, places: Array[String]) -> String:
	for place: String in places:
		if said(str((table()["places"] as Dictionary)[place]), text):
			return place
	return ""

static func place_of(item: Dictionary) -> String:
	if not PropNames.side_of(str(item["prop"])).is_empty():
		return ""
	var where: String = RoomWords.normalize(str(item.get("where", "")))
	var place: String = place_said(where, PLACES)
	if not place.is_empty() or not where in (table()["vague"] as Array):
		return place
	var words: String = words_of(str(item.get("evidence", "")))
	if where != "around" and said(str(table()["told_middle"]), words):
		return MIDDLE
	return place_said(words, [ROWS, FRONT])

static func leads(item: Dictionary) -> bool:
	return is_one(item) and not item.has("at") and place_of(item) == MIDDLE

static func middle_first(items: Array[Dictionary]) -> Array[Dictionary]:
	var first: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for item: Dictionary in items:
		(first if leads(item) else rest).append(item)
	first.append_array(rest)
	return first

static func merged_quotes(item: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for other: Variant in item.get("also", []):
		if str(other).begins_with("prop "):
			found.append(quote_of(str(other)))
	return found

static func number_in(quote: String, most: int) -> int:
	for number: String in table()["numbers"]:
		if said(number, quote):
			return mini(int(table()["numbers"][number]), most)
	return most if said(str(table()["plural"]), quote) else 1

static func stands_between(item: Dictionary) -> bool:
	return str(item.get("origin", "")) != "seeded" and PropNames.kind_of(str(item["prop"])) != KIND \
		and said(str(table()["between"]), RoomWords.normalize("%s . %s" % [item.get("where", ""), item.get("evidence", "")]))

static func told(items: Array[Dictionary], wooded: Callable) -> Array[Dictionary]:
	if not items.any(is_one):
		return items
	var between: int = items.find_custom(stands_between)
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		if not is_one(item) or item.has("at"):
			result.append(item)
			continue
		var tree: Dictionary = item.duplicate()
		result.append(tree)
		if between >= 0:
			tree["between"] = str(items[between]["prop"])
			if int(tree.get("n", 0)) < 2:
				tree["n"] = 2
		var amount: String = str(tree.get("amount", "one"))
		if int(tree.get("n", 0)) > 0:
			continue
		if amount == "one" and (not said(str(table()["plural"]), words_of(str(tree.get("evidence", "")))) or bool(wooded.call())):
			continue
		if place_of(tree) == ROWS:
			tree["stand"] = int(size_row(size_of(tree))["row"])
		elif amount == "one":
			tree["amount"] = "few"
	return result

static func voice(item: Dictionary, copy: int, total: int) -> Dictionary:
	var result: Dictionary = {}
	if total < 2 or not is_one(item):
		return result
	if item.has("between") and copy >= total - 2:
		result["flank"] = copy - (total - 2)
	var quotes: Array[String] = merged_quotes(item)
	var last: int = total
	for index: int in range(quotes.size() - 1, -1, -1):
		if last < 2:
			break
		var first: int = last - number_in(quotes[index], last - 1)
		if copy >= first and copy < last:
			result.merge({"size": size_said(quotes[index]), "where": "", "evidence": "reading: tree \"%s\"" % quotes[index]})
			break
		last = first
	return result

static func models_of(species: String) -> Array:
	return NatureKit.trial_models((table()["fruit"] as Dictionary)["models"] if species == FRUIT else [species])

static func grown_by(layout: MapLayout, id: String) -> float:
	var back: Vector3 = RectIndex.shape_back_of(layout, id).get_scale()
	return clampf(maxf(back.x, back.z), 1.0, GROW_MOST)

static func spec_of(base: Dictionary, item: Dictionary, description: String, sides: Array[Dictionary], grown: float) -> Dictionary:
	if not is_one(item) or (base.get("pieces", []) as Array).is_empty():
		return base
	var size: String = size_of(item)
	var row: Dictionary = size_row(size)
	var result: Dictionary = base.duplicate(true)
	var piece: Dictionary = result["pieces"][0]
	piece["height"] = float(row["height"])
	piece["widest"] = float(row["widest"])
	var models: Array = models_of(species_of(item, description))
	if not models.is_empty():
		piece["piece"] = str(models[0])
		piece["any"] = models
	result["size"] = size
	result["trunk"] = float(row["trunk"]) * grown
	var place: String = place_of(item)
	if place.is_empty() and size in TALL and sides.any(func(side: Dictionary) -> bool: return str(side["kind"]) == "stone"):
		place = BESIDE_WALLS
	return standing_at(result, place) if not place.is_empty() else result

static func standing_at(spec: Dictionary, place: String) -> Dictionary:
	var result: Dictionary = spec.duplicate()
	result["place"] = place
	result["footprint"] = float(spec["trunk"])
	return result

static func slots(place: String, spec: Dictionary, area: ActiveArea, sides: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var radius: float = float(spec["footprint"])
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
		if stands_clear(area, sides, point, radius):
			result.append(slot_at(point))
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
