class_name PropArrangement
extends RefCounted

const NUMBERS: Dictionary[String, int] = {"two": 2, "a pair of": 2, "twin": 2, "three": 3, "four": 4, "five": 5, "six": 6,
	"seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12, "a dozen": 12}

const KINDS: Array[String] = ["flank", "corners", "rows", "walls", "ring", "centre"]

const SUBJECT: String = "(?:an?|the|some|several|many|few|two|three|four|five|six|you|there|its?|on|in|at|to|along|against|between|behind|above|around|near)"
const STAND: String = "(?:stands?|sits?|lines?|flanks?|frames?|rises?|runs?|surrounds?|encircles?|supports?|holds?|forms?|marks?|is|are)"
const SEAM: String = "[,;:!?()]| -+ |(?<!ed )\\bwith\\b(?!(?: (?!that\\b|which\\b)[\\w'-]+)+ " + STAND + "\\b)|\\b(?:while|whilst|where|but)\\b|\\band (?=" + SUBJECT + "\\b)"
const PLACE: String = "(?:in|at|on|along|against|around|round|by|beside|down|near|towards?|to|from|between|within|inside|across|through|throughout|atop|behind|before|above|under|beneath|below)"
const PLACE_ALONE: String = "^(?!.*\\b(?:is|are|was|were|stands?|stood|sits?|lies?|hangs?|runs?|leads?|rises?|grows?|you|there|which|that)\\b)(?:and |all |both |one |two )*" + PLACE + "\\b"
const SAME_SUBJECT: String = PLACE_ALONE + "|^(?:and )?(?:\\w+ly )?(?:\\w+ing|" + STAND + ")\\b"
const WHERE: String = "^(?:where|(?:in|on|at|around|along) which)\\b"
const CLAUSE_EDGE: String = " ,;:!?()-"

const WORD_EDGE: String = CLAUSE_EDGE + ".'\""
const EACH_WORDS: Array[String] = ["each", "every"]

static var _number_rx: Dictionary[String, RegEx] = _number_regexes()

static func kind_rules() -> Array[RegEx]:
	return [WordLists.rx("prop_arrangement.KIND_FLANK"), WordLists.rx("prop_arrangement.KIND_CORNERS"), WordLists.rx("prop_arrangement.KIND_ROWS"),
		WordLists.rx("prop_arrangement.KIND_WALLS"), WordLists.rx("prop_arrangement.KIND_RING"), WordLists.rx("prop_arrangement.KIND_CENTRE")]

static func _number_regexes() -> Dictionary[String, RegEx]:
	var out: Dictionary[String, RegEx] = {}
	for word: String in NUMBERS:
		out[word] = RegEx.create_from_string("\\b%s\\b(?: [\\w-]+){0,3} ?$" % word)
	return out

static func clauses(sentence: String, at: int) -> Array[String]:
	var starts: Array[int] = [0]
	for seam: RegExMatch in WordLists.compiled(SEAM).search_all(sentence):
		if seam.get_start() > 0:
			starts.append(seam.get_start())
	var parts := PackedStringArray()
	var own: int = 0
	for index: int in range(starts.size()):
		var end: int = starts[index + 1] if index + 1 < starts.size() else sentence.length()
		parts.append(sentence.substr(starts[index], end - starts[index]).lstrip(CLAUSE_EDGE).rstrip(CLAUSE_EDGE))
		if starts[index] <= at:
			own = index
	var first: int = 0 if WordLists.compiled(WHERE).search(parts[own]) != null else own
	while first > 0 and WordLists.compiled(PLACE_ALONE).search(parts[first - 1]) != null:
		first -= 1
	var last: int = own + 1
	while last < parts.size() and WordLists.compiled(SAME_SUBJECT).search(parts[last]) != null:
		last += 1
	return [parts[own], ", ".join(parts.slice(first, last))]

static func _names_walls(said: String) -> bool:
	if WordLists.rx("prop_arrangement.SIDE_WORDS").search(said) != null:
		return false
	var words: PackedStringArray = said.to_lower().replace("-", " ").split(" ", false)
	for index: int in range(words.size()):
		var word: String = words[index].lstrip(WORD_EDGE).rstrip(WORD_EDGE)
		if word == "walls" or (word == "wall" and index > 0 and words[index - 1].lstrip(WORD_EDGE).rstrip(WORD_EDGE) in EACH_WORDS):
			return true
	return false

static func place_of(said: String, stored: bool = false) -> Dictionary:
	var kinds: Array[RegEx] = kind_rules()
	for index: int in range(kinds.size()):
		if kinds[index].search(said) != null or (stored and KINDS[index] == "walls" and _names_walls(said)):
			var side: RegExMatch = WordLists.rx("prop_arrangement.SIDE_WORDS").search(said) if KINDS[index] == "flank" else null
			return {"kind": KINDS[index], "toward": side.get_string(1) if side != null else ""}
	return {"kind": "", "toward": ""}

static func read(text: String, words: String = "", plural_form: String = "") -> Dictionary:
	var result: Dictionary = {"named": false, "plural": false, "count": 0, "kind": "", "toward": ""}
	var name: RegEx = WordLists.rx("prop_arrangement.COLUMN_WORDS") if words.is_empty() else RegEx.create_from_string(words)
	var several: RegEx = WordLists.rx("prop_arrangement.COLUMN_PLURAL") if plural_form.is_empty() else RegEx.create_from_string(plural_form)
	var rank: int = KINDS.size()
	for found: RegExMatch in name.search_all(text):
		var lead: String = text.substr(maxi(found.get_start() - 40, 0), found.get_start() - maxi(found.get_start() - 40, 0))
		if WordLists.rx("prop_arrangement.LIKENESS").search(lead) != null or WordLists.rx("prop_arrangement.NOT_BUILT").search(text.substr(found.get_end(), 12)) != null:
			continue
		result["named"] = true
		if several.search(found.get_string(1)) != null:
			result["plural"] = true
		var before: String = text.substr(maxi(found.get_start() - 60, 0), found.get_start() - maxi(found.get_start() - 60, 0))
		for word: String in NUMBERS:
			if _number_rx[word].search(before) != null:
				result["count"] = maxi(int(result["count"]), NUMBERS[word])
		var from: int = maxi(text.rfind(".", found.get_start()) + 1, 0)
		var to: int = text.find(".", found.get_end())
		var sentence: String = text.substr(from, (to if to >= 0 else text.length()) - from)
		var said: Array[String] = clauses(sentence, found.get_start() - from)
		var place: Dictionary = place_of(said[0])
		if str(place["kind"]).is_empty():
			place = place_of(said[1])
		var ranked: int = KINDS.find(str(place["kind"]))
		if ranked >= 0 and ranked < rank:
			rank = ranked
			result["kind"] = place["kind"]
			result["toward"] = place["toward"]
	if int(result["count"]) > 1:
		result["plural"] = true
	return result

## How far off a wall a column against it stands, how far along a side they stand apart, where two rows run and a
## ring's radius, in room units of a room SIZE across.
const OFF_WALL: float = 1.3
const ALONG_WALL: Array[float] = [-5.2, 0.0, 5.2]
## Rows of three, 5.4 apart, 4.0 either side of the middle (MAPEDIT.20, the user, 2026-10-09: "some columns are standing
## too dense, like 34276 ... it should be wider"): four a row 3.7 apart crowded A Great Hall's two lines of large pillars.
const ROW_ACROSS: float = 4.0
const ROW_ALONG: Array[float] = [-5.4, 0.0, 5.4]
const CORNER: float = 6.3
const QUARTER: float = 4.4
const RING: float = 4.7
const RING_INNER: float = 2.6
## Two neighbours of a ring stand at least RING_APART apart, middle to middle, so that one walks between them and the
## ring's middle, where one lands in the room, stays clear (FIX.429, the user of 12916 The Rests of Argonbar: "the
## columns are massive and take too much space": eight in a ring of RING_INNER stood 2.0 apart, a closed fence round the
## middle); never further out than RING_MOST from the middle.
const RING_APART: float = 3.0
const RING_MOST: float = 5.5

## The radius of a ring of `around` things: `least` (RING or RING_INNER), out as far as RING_APART between neighbours asks.
static func ring_radius(least: float, around: int) -> float:
	if around < 2:
		return least
	return clampf(RING_APART / (2.0 * sin(PI / around)), least, maxf(least, RING_MOST))

## The widest a thing the words set out stands (a column of a ring, a row, a wall): a model stood at the kind's height
## spread as wide as its own shape asked, 1.2 to 1.9 m, and eight of them round the middle of 12916 The Rests of Argonbar
## left no room to walk (FIX.429: "the columns are massive and take too much space"). Narrowed across, never shorter.
const ARRANGED_WIDEST: float = 1.1

## Narrows a thing MapProps.arrange() stood to ARRANGED_WIDEST across, keeping its height.
static func slim(holder: Node3D) -> void:
	var extent: AABB = MapProps.extent_of(holder)
	var across: float = maxf(extent.size.x * holder.scale.x, extent.size.z * holder.scale.z)
	if across > ARRANGED_WIDEST:
		var narrow: float = ARRANGED_WIDEST / across
		holder.scale = Vector3(holder.scale.x * narrow, holder.scale.y, holder.scale.z * narrow)

## A small room (under SMALL of a cell on its shorter side, or drawn at under SMALL of full size) gets fewer: two a
## wall or a row, a ring of four, a pair where the words only say several.
const SMALL: float = 0.75
const SMALL_ALONG: Array[float] = [-4.6, 4.6]
## Where `each` of a set stand along one side, from its middle (MapProps.arrange_along()): evenly, and clear of the way
## through a side that has one (a wide way's width where it is wide).
static func along_side(each: int, open: bool, wide: bool) -> Array[float]:
	var clear: float = 4.8 if wide else 2.8
	var found: Array[float] = []
	match each:
		1:
			found.assign([5.0] if open else [0.0])
		2:
			found.assign([-4.8, 4.8])
		3:
			found.assign([-5.4, 5.4] if open else [-5.4, 0.0, 5.4])
		_:
			for index: int in range(each):
				var at: float = lerpf(-6.0, 6.0, index / float(each - 1))
				if not open or absf(at) >= clear:
					found.append(at)
	return found

## The most a room stands, whatever its words count.
const MOST: int = 12

const PIER_ASIDE: float = 3.2
const PIER_SWING: float = 1.6
const PIER_REACH: float = 6.5
const PIER_LANE: float = 2.0

static func pier_words(told: String, text: String) -> bool:
	return WordLists.rx("prop_arrangement.PIER_IN_WATER").search(told) != null and WordLists.rx("prop_arrangement.PIER_PLACE").search(text) != null

static func pier(count: int, open: Array[bool], text: String, stretch: Vector2 = Vector2.ONE) -> Array[Dictionary]:
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	var along: Vector3 = axis(open)
	var across := Vector3(along.z, 0.0, along.x)
	var swing: float = PIER_SWING if WordLists.rx("prop_arrangement.PIER_S").search(text) != null else 0.0
	var plus: bool = open[2] if along.z != 0.0 else open[3]
	var minus: bool = open[0] if along.z != 0.0 else open[1]
	var side: float = -1.0 if plus and not minus else 1.0
	var found: Array[Dictionary] = []
	for index: int in range(mini(count, MOST)):
		var share: float = (index + 0.5) / float(mini(count, MOST))
		var reach: float = lerpf(-PIER_REACH, PIER_REACH, share)
		if plus and minus:
			reach = lerpf(PIER_LANE, PIER_REACH, absf(2.0 * share - 1.0)) * (-1.0 if share < 0.5 else 1.0)
		var point: Vector3 = along * reach * along.dot(grow) + across * side * (PIER_ASIDE + swing * sin(TAU * share)) * across.dot(grow)
		found.append({"position": Vector3(point.x / grow.x, 0.0, point.z / grow.z), "yaw": 0.0, "side": -1})
	return found

static func axis(open: Array[bool]) -> Vector3:
	return Vector3(0, 0, 1) if (open[1] or open[3]) and not (open[0] and open[2] and not (open[1] and open[3])) else Vector3(1, 0, 0)

## Where the things of `plan` (read()) stand on a room's floor, in its own frame: {"position", "yaw"} each. `walled`
## and `open` say of each side (west, north, east, south; `normals` their outward directions) whether a wall stands
## along it and whether a way leads through it; `wide` whether that way is a wide one. A doorway's width is left free
## on a side with a way, and the lane from each way to the middle stays clear. None for a singular the words do not
## place.
## `stretch` is how many cells the room is drawn across, east and north (MapLayout.dims_of()): a room larger than a
## cell is drawn stretched over them, its contents at their own shape (LocalSpaceRoot.unstretch_by()), and its things
## stand as far apart and as far off its walls as in a room of a cell, more of them along its longer walls and rows
## (FIX.119: "the count does not grow with a room larger than a cell"; Cargo Road, 34358, 2 by 2, stood its columns
## 10.4 apart and 2.6 off the walls). The places are worked out at the room's size and given back in its frame. A
## room smaller than a cell is not stretched here: its contents are drawn smaller with it (`small`). At most MOST,
## taken evenly over the room where more would stand.
static func spots(plan: Dictionary, normals: Array[Vector3], walled: Array[bool], open: Array[bool], wide: Array[bool], small: bool = false,
		stretch: Vector2 = Vector2.ONE) -> Array[Dictionary]:
	var half: float = Grid.SIZE * 0.5
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	# In the room's own units, at its size, about its middle.
	var points: Array[Vector3] = []
	var kind: String = str(plan.get("kind", ""))
	var count: int = int(plan.get("count", 0))
	var plural: bool = bool(plan.get("plural", false))
	if not plural and kind != "centre" and kind != "corners":
		return []
	# Along which axis the room runs: the one its ways lie on (north and south before east and west).
	var along: Vector3 = axis(open)
	var across := Vector3(along.z, 0.0, along.x)
	var long: float = along.dot(grow)
	var broad: float = across.dot(grow)
	match kind:
		"walls":
			var any_wall: bool = walled.has(true)
			for side: int in range(4):
				if not walled[side] and any_wall:
					continue
				# A small room: along its two long sides only.
				if small and absf(normals[side].dot(along)) > 0.5:
					continue
				var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
				var reach: float = half * absf(normals[side].dot(grow))
				for offset: float in (SMALL_ALONG if small else stepped(ALONG_WALL, half * absf(tangent.dot(grow)))):
					if open[side] and absf(offset) < (4.6 if wide[side] else 2.6):
						continue
					points.append(normals[side] * (reach - OFF_WALL) + tangent * offset)
		"rows":
			var each: Array[float] = SMALL_ALONG if small else stepped(ROW_ALONG, half * long)
			if count >= 4 and count / 2 < ROW_ALONG.size():
				each = [-4.6 * long, 4.6 * long] as Array[float]
			for step: float in each:
				for sign: float in [-1.0, 1.0]:
					points.append(along * step + across * ROW_ACROSS * broad * sign)
		"flank":
			var side: int = BakedRooms.SIDES.find(str(plan.get("toward", "")))
			if side < 0:
				side = open.find(true)
			if side < 0:
				side = 1
			var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
			var reach: float = half * absf(normals[side].dot(grow))
			var apart: float = 4.9 if wide[side] else 2.9
			for sign: float in [-1.0, 1.0]:
				points.append(normals[side] * (reach - 1.5) + tangent * apart * sign)
			if count >= 4:
				for sign: float in [-1.0, 1.0]:
					points.append(normals[side] * (reach - 5.0) + tangent * apart * sign)
		"corners":
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					points.append(Vector3(x * (half * grow.x - (half - CORNER)), 0.0, z * (half * grow.z - (half - CORNER))))
		"ring", "centre":
			if kind == "centre" and (not plural or count == 1):
				points.append(Vector3.ZERO)
			else:
				var around: int = clampi(count if count > 2 else (4 if small else 6), 3, 6 if small else 10)
				var radius: float = ring_radius(RING if kind == "ring" else RING_INNER, around)
				for index: int in range(around):
					var angle: float = TAU * (index + 0.5) / around
					points.append(Vector3(cos(angle), 0.0, sin(angle)) * radius)
		_:
			# Several, not placed: the stated number, or four, holding the ceiling up at the quarter points; more than
			# four in two rows.
			if count == 2 or (small and count == 0):
				for sign: float in [-1.0, 1.0]:
					points.append(across * QUARTER * broad * sign)
			elif count > 4:
				for index: int in range(mini(count, 10) / 2):
					var step: float = lerpf(-5.6, 5.6, (index + 0.5) / float(mini(count, 10) / 2)) * long
					for sign: float in [-1.0, 1.0]:
						points.append(along * step + across * ROW_ACROSS * broad * sign)
			else:
				for x: float in [-QUARTER, QUARTER]:
					for z: float in [-QUARTER, QUARTER]:
						points.append(Vector3(x * grow.x, 0.0, z * grow.z))
				if count == 3:
					points.remove_at(3)
	var kept: Array[Vector3] = []
	for point: Vector3 in points:
		if kind == "centre" or not in_lane(point, normals, open):
			kept.append(point)
	var found: Array[Dictionary] = []
	for index: int in range(mini(kept.size(), MOST)):
		var point: Vector3 = kept[index if kept.size() <= MOST else floori(index * kept.size() / float(MOST))]
		found.append({"position": Vector3(point.x / grow.x, point.y, point.z / grow.z), "yaw": 0.0, "side": -1})
	return found

const APART: float = 2.0
const DENSEST: int = 10
const WALL_END: float = 5.2
const RING_OFF_WALL: float = 1.0
const RING_SPARE: int = 4
const ROWS_END: float = 5.6
const ROW_LINES: Array = [[4.0], [2.2, 4.4]]
const PHASES: Array[float] = [0.5, 0.0, 0.25, 0.75]

static func fuller(plan: Dictionary, normals: Array[Vector3], walled: Array[bool], open: Array[bool], wide: Array[bool],
		stretch: Vector2 = Vector2.ONE) -> Array[Array]:
	var half: float = Grid.SIZE * 0.5
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	var kind: String = str(plan.get("kind", ""))
	var count: int = int(plan.get("count", 0))
	var found: Array[Array] = []
	if count < 2:
		return found
	var along: Vector3 = axis(open)
	var across := Vector3(along.z, 0.0, along.x)
	if kind == "walls" and bool(plan.get("round", false)):
		_add_rings(found, count, [half - OFF_WALL, half - RING_OFF_WALL], normals, open, grow)
		for more: int in range(count + 1, count + RING_SPARE + 1):
			_add_rings(found, more, [half - RING_OFF_WALL], normals, open, grow, true, more)
	elif kind == "walls":
		for per: int in range(2, DENSEST + 1):
			var points: Array[Vector3] = []
			for side: int in range(4):
				if walled[side] or not walled.has(true):
					var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
					var out: float = half * absf(normals[side].dot(grow)) - OFF_WALL
					var end: float = half * absf(tangent.dot(grow)) - (half - WALL_END)
					for offset: float in _spread(per, end, (4.6 if wide[side] else 2.6) if open[side] else 0.0):
						points.append(normals[side] * out + tangent * offset)
			_add(found, points, normals, open, grow, true)
	elif kind == "ring" or kind == "centre":
		for least: float in [RING if kind == "ring" else RING_INNER, RING_MOST, half - OFF_WALL]:
			_add_rings(found, count, [least], normals, open, grow)
	elif (kind == "rows" or kind == "") and count > 4:
		for lines: Array in ROW_LINES:
			for per: int in range(ceili(count / (2.0 * lines.size())), DENSEST + 1):
				var points: Array[Vector3] = []
				for step: float in _spread(per, ROWS_END * along.dot(grow), 0.0):
					for line: float in lines:
						for sign: float in [-1.0, 1.0]:
							points.append(along * step + across * line * across.dot(grow) * sign)
				_add(found, points, normals, open, grow, true)
	elif kind == "rows" or kind == "":
		for reach: float in [QUARTER, CORNER]:
			var diagonal: Array[Vector3] = []
			var square: Array[Vector3] = []
			for x: float in [-1.0, 1.0]:
				diagonal.append(Vector3(x * reach * grow.x, 0.0, x * reach * grow.z))
				for z: float in [-1.0, 1.0]:
					square.append(Vector3(x * reach * grow.x, 0.0, z * reach * grow.z))
			if count == 2:
				_add(found, diagonal, normals, open, grow, true)
			_add(found, square, normals, open, grow, true)
	return found

static func _spread(per: int, end: float, lane: float) -> Array[float]:
	var result: Array[float] = []
	if lane <= 0.0:
		for index: int in range(per):
			result.append(lerpf(-end, end, index / float(per - 1)) if per > 1 else 0.0)
		return result
	var each: int = ceili(per / 2.0)
	for index: int in range(each):
		var at: float = lerpf(end, lane, index / float(each - 1)) if each > 1 else end
		result.append(-at)
		result.append(at)
	return result

static func _add_rings(found: Array[Array], count: int, radii: Array, normals: Array[Vector3], open: Array[bool], grow: Vector3,
		gaps: bool = false, least: int = 2) -> void:
	for around: int in range(count, least - 1, -1):
		for radius: float in radii:
			for phase: float in PHASES:
				var points: Array[Vector3] = []
				var reach: float = maxf(radius, ring_radius(radius, around))
				for index: int in range(around):
					var angle: float = TAU * (index + phase) / around
					points.append(Vector3(cos(angle) * grow.x, 0.0, sin(angle) * grow.z) * reach)
				_add(found, points, normals, open, grow, gaps)

static func _add(found: Array[Array], points: Array[Vector3], normals: Array[Vector3], open: Array[bool], grow: Vector3, lanes_thin: bool) -> void:
	var slots: Array[Dictionary] = []
	for point: Vector3 in points:
		if not in_lane(point, normals, open):
			slots.append({"position": Vector3(point.x / grow.x, 0.0, point.z / grow.z), "yaw": 0.0, "side": -1})
	if slots.size() == points.size() or (lanes_thin and not slots.is_empty()):
		found.append(slots)

static func in_lane(point: Vector3, normals: Array[Vector3], open: Array[bool]) -> bool:
	for side: int in range(4):
		var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
		if open[side] and point.dot(normals[side]) > 0.8 and absf(point.dot(tangent)) < 1.5:
			return true
	return false

static func fullest(layouts: Array[Array], count: int, stands: Callable) -> Array[Dictionary]:
	var best: Array[Dictionary] = []
	var score: int = 0
	for layout: Array in layouts:
		var standing: Array[Dictionary] = []
		standing.assign(stands.call(layout))
		var worth: int = mini(standing.size(), count) * 2 + int(standing.size() == layout.size())
		if worth > score:
			score = worth
			best = standing
		if standing.size() >= count and standing.size() == layout.size():
			break
	if best.size() <= count:
		return best
	var thinned: Array[Dictionary] = []
	for index: int in range(count):
		thinned.append(best[floori(index * best.size() / float(count))])
	return thinned

## Places along a line `reach` from its middle to its end: `unit`, as a room of a cell has them (evenly spaced about the
## middle), where the line is no longer than a cell's half; else more of them, as far apart, their ends as much further
## out as the line is longer.
static func stepped(unit: Array[float], reach: float) -> Array[float]:
	var cell: float = Grid.SIZE * 0.5
	if reach <= cell + 0.01 or unit.size() < 2:
		return unit
	var count: int = roundi((unit.size() - 1) * reach / cell) + 1
	var end: float = absf(unit[unit.size() - 1]) * reach / cell
	var result: Array[float] = []
	for index: int in range(count):
		result.append(lerpf(-end, end, index / float(count - 1)))
	return result
