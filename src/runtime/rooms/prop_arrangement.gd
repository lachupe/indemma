class_name PropArrangement
extends RefCounted

# How many of a thing a room's words say stand in it, and where (TODO FIX.119; the user, 2026-10-08: "Very often
# descriptions mention "columns at the walls" and in the room there is like exactly one column randomly somewhere").
#
# read() takes the room's words (its description, and what a reading said of the thing: its `what` and `where`, kept in
# the item's evidence) and the words that name the thing, and answers by the sentences that name it:
#   plural   whether any names several ("pillars", "a colonnade");
#   count    a number stated before the word ("four stone pillars", "a pair of columns"), 0 where none is;
#   kind     the arrangement: "flank" (a pair at a way or a thing), "corners", "rows" (two lines down the room),
#            "walls" (against the walled sides), "ring", "centre", or "" where the words place nothing;
#   toward   the side a flanking pair stands at, where the sentence names one ("north"), else "".
# spots() turns that into places on a room's floor. A singular with no place keeps the kind's own single place
# (spots() answers none, and MapProps stands one as before).
#
# Measured on adra.xml, 2026-10-09: 475 rooms name columns, pillars, a colonnade, pilasters or piers, 379 in the
# plural; 187 place them (against the walls or sides 58, rows 42, a ring 18, the middle 32, flanking 10, corners 5; 61
# say what they hold up). Of the 379 plural rooms the client drew two columns at quarter points in 120, one at a
# quarter point in 119 and none in 140.

# The words for a column, singular and plural.
# (the list: data/vocab/room_words.json, "prop_arrangement.COLUMN_WORDS")
# (the list: data/vocab/room_words.json, "prop_arrangement.COLUMN_PLURAL"; the default of `plural_form` of read())

# What makes the word a likeness or another thing: "like", "as", "resembling" a few words before it; "of smoke", "of
# light", "of rock" after it.
# (the list: data/vocab/room_words.json, "prop_arrangement.LIKENESS")
# (the list: data/vocab/room_words.json, "prop_arrangement.NOT_BUILT")

## A number stated just before the thing: at most three words between ("eight large sandstone pillars").
const NUMBERS: Dictionary[String, int] = {"two": 2, "a pair of": 2, "twin": 2, "three": 3, "four": 4, "five": 5, "six": 6,
	"seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12, "a dozen": 12}

## The arrangements in the order they are asked: the first whose words the sentence holds is the one.
const KINDS: Array[String] = ["flank", "corners", "rows", "walls", "ring", "centre"]
# (the lists: data/vocab/room_words.json, "prop_arrangement.KIND_FLANK" ... "KIND_CENTRE", one for each of KINDS, in that order)

## The number words' patterns, compiled once at class load.
static var _number_rx: Dictionary[String, RegEx] = _number_regexes()

## The arrangements' patterns, in the order of KINDS.
static func kind_rules() -> Array[RegEx]:
	return [WordLists.rx("prop_arrangement.KIND_FLANK"), WordLists.rx("prop_arrangement.KIND_CORNERS"), WordLists.rx("prop_arrangement.KIND_ROWS"),
		WordLists.rx("prop_arrangement.KIND_WALLS"), WordLists.rx("prop_arrangement.KIND_RING"), WordLists.rx("prop_arrangement.KIND_CENTRE")]

static func _number_regexes() -> Dictionary[String, RegEx]:
	var out: Dictionary[String, RegEx] = {}
	for word: String in NUMBERS:
		out[word] = RegEx.create_from_string("\\b%s\\b(?: [\\w-]+){0,3} ?$" % word)
	return out

## What `text` (lower case, as RoomWords.normalize() leaves it) says of the things `words` names; see the header.
static func read(text: String, words: String = "", plural_form: String = "") -> Dictionary:
	var result: Dictionary = {"named": false, "plural": false, "count": 0, "kind": "", "toward": ""}
	var name: RegEx = WordLists.rx("prop_arrangement.COLUMN_WORDS") if words.is_empty() else RegEx.create_from_string(words)
	var several: RegEx = WordLists.rx("prop_arrangement.COLUMN_PLURAL") if plural_form.is_empty() else RegEx.create_from_string(plural_form)
	var rank: int = KINDS.size()
	var kinds: Array[RegEx] = kind_rules()
	for found: RegExMatch in name.search_all(text):
		# A likeness is not the thing: "poplars grow here like green pillars", "rise as columns of smoke".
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
		for index: int in range(mini(rank, KINDS.size())):
			if kinds[index].search(sentence) != null:
				rank = index
				result["kind"] = KINDS[index]
				var side: RegExMatch = WordLists.rx("prop_arrangement.SIDE_WORDS").search(sentence)
				result["toward"] = side.get_string(1) if side != null and KINDS[index] == "flank" else ""
				break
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
	var along := Vector3(0, 0, 1) if (open[1] or open[3]) and not (open[0] and open[2] and not (open[1] and open[3])) else Vector3(1, 0, 0)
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
			var side: int = MapPresentation.SIDES.find(str(plan.get("toward", "")))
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
		# The lane from a way to the middle stays clear, and nothing stands in a doorway.
		var blocked: bool = false
		for side: int in range(4):
			var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
			if open[side] and point.dot(normals[side]) > 0.8 and absf(point.dot(tangent)) < 1.5 and kind != "centre":
				blocked = true
		if not blocked:
			kept.append(point)
	var found: Array[Dictionary] = []
	for index: int in range(mini(kept.size(), MOST)):
		var point: Vector3 = kept[index if kept.size() <= MOST else floori(index * kept.size() / float(MOST))]
		found.append({"position": Vector3(point.x / grow.x, point.y, point.z / grow.z), "yaw": 0.0, "side": -1})
	return found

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
