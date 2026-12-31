class_name PropArrangement
extends RefCounted
const LapSpy_prop_arrangement = preload("res://tools/lap_spy.gd")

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
	LapSpy_prop_arrangement.lap("prop_arrangement:24")
	return [WordLists.rx("prop_arrangement.KIND_FLANK"), WordLists.rx("prop_arrangement.KIND_CORNERS"), WordLists.rx("prop_arrangement.KIND_ROWS"),
		WordLists.rx("prop_arrangement.KIND_WALLS"), WordLists.rx("prop_arrangement.KIND_RING"), WordLists.rx("prop_arrangement.KIND_CENTRE")]

static func _number_regexes() -> Dictionary[String, RegEx]:
	LapSpy_prop_arrangement.lap("prop_arrangement:28")
	var out: Dictionary[String, RegEx] = {}
	LapSpy_prop_arrangement.lap("prop_arrangement:29")
	for word: String in NUMBERS:
		LapSpy_prop_arrangement.lap("prop_arrangement:30")
		out[word] = RegEx.create_from_string("\\b%s\\b(?: [\\w-]+){0,3} ?$" % word)
	LapSpy_prop_arrangement.lap("prop_arrangement:31")
	return out

static func clauses(sentence: String, at: int) -> Array[String]:
	LapSpy_prop_arrangement.lap("prop_arrangement:34")
	var starts: Array[int] = [0]
	LapSpy_prop_arrangement.lap("prop_arrangement:35")
	for seam: RegExMatch in WordLists.compiled(SEAM).search_all(sentence):
		LapSpy_prop_arrangement.lap("prop_arrangement:36")
		if seam.get_start() > 0:
			LapSpy_prop_arrangement.lap("prop_arrangement:37")
			starts.append(seam.get_start())
	LapSpy_prop_arrangement.lap("prop_arrangement:38")
	var parts := PackedStringArray()
	LapSpy_prop_arrangement.lap("prop_arrangement:39")
	var own: int = 0
	LapSpy_prop_arrangement.lap("prop_arrangement:40")
	for index: int in range(starts.size()):
		LapSpy_prop_arrangement.lap("prop_arrangement:41")
		var end: int = starts[index + 1] if index + 1 < starts.size() else sentence.length()
		LapSpy_prop_arrangement.lap("prop_arrangement:42")
		parts.append(sentence.substr(starts[index], end - starts[index]).lstrip(CLAUSE_EDGE).rstrip(CLAUSE_EDGE))
		LapSpy_prop_arrangement.lap("prop_arrangement:43")
		if starts[index] <= at:
			LapSpy_prop_arrangement.lap("prop_arrangement:44")
			own = index
	LapSpy_prop_arrangement.lap("prop_arrangement:45")
	var first: int = 0 if WordLists.compiled(WHERE).search(parts[own]) != null else own
	LapSpy_prop_arrangement.lap("prop_arrangement:46")
	while first > 0 and WordLists.compiled(PLACE_ALONE).search(parts[first - 1]) != null:
		LapSpy_prop_arrangement.lap("prop_arrangement:47")
		first -= 1
	LapSpy_prop_arrangement.lap("prop_arrangement:48")
	var last: int = own + 1
	LapSpy_prop_arrangement.lap("prop_arrangement:49")
	while last < parts.size() and WordLists.compiled(SAME_SUBJECT).search(parts[last]) != null:
		LapSpy_prop_arrangement.lap("prop_arrangement:50")
		last += 1
	LapSpy_prop_arrangement.lap("prop_arrangement:51")
	return [parts[own], ", ".join(parts.slice(first, last))]

static func _names_walls(said: String) -> bool:
	LapSpy_prop_arrangement.lap("prop_arrangement:54")
	if WordLists.rx("prop_arrangement.SIDE_WORDS").search(said) != null:
		LapSpy_prop_arrangement.lap("prop_arrangement:55")
		return false
	LapSpy_prop_arrangement.lap("prop_arrangement:56")
	var words: PackedStringArray = said.to_lower().replace("-", " ").split(" ", false)
	LapSpy_prop_arrangement.lap("prop_arrangement:57")
	for index: int in range(words.size()):
		LapSpy_prop_arrangement.lap("prop_arrangement:58")
		var word: String = words[index].lstrip(WORD_EDGE).rstrip(WORD_EDGE)
		LapSpy_prop_arrangement.lap("prop_arrangement:59")
		if word == "walls" or (word == "wall" and index > 0 and words[index - 1].lstrip(WORD_EDGE).rstrip(WORD_EDGE) in EACH_WORDS):
			LapSpy_prop_arrangement.lap("prop_arrangement:60")
			return true
	LapSpy_prop_arrangement.lap("prop_arrangement:61")
	return false

static func place_of(said: String, stored: bool = false) -> Dictionary:
	LapSpy_prop_arrangement.lap("prop_arrangement:64")
	var kinds: Array[RegEx] = kind_rules()
	LapSpy_prop_arrangement.lap("prop_arrangement:65")
	for index: int in range(kinds.size()):
		LapSpy_prop_arrangement.lap("prop_arrangement:66")
		if kinds[index].search(said) != null or (stored and KINDS[index] == "walls" and _names_walls(said)):
			LapSpy_prop_arrangement.lap("prop_arrangement:67")
			var side: RegExMatch = WordLists.rx("prop_arrangement.SIDE_WORDS").search(said) if KINDS[index] == "flank" else null
			LapSpy_prop_arrangement.lap("prop_arrangement:68")
			return {"kind": KINDS[index], "toward": side.get_string(1) if side != null else ""}
	LapSpy_prop_arrangement.lap("prop_arrangement:69")
	return {"kind": "", "toward": ""}

static func read(text: String, words: String = "", plural_form: String = "") -> Dictionary:
	LapSpy_prop_arrangement.lap("prop_arrangement:72")
	var result: Dictionary = {"named": false, "plural": false, "count": 0, "kind": "", "toward": ""}
	LapSpy_prop_arrangement.lap("prop_arrangement:73")
	var name: RegEx = WordLists.rx("prop_arrangement.COLUMN_WORDS") if words.is_empty() else RegEx.create_from_string(words)
	LapSpy_prop_arrangement.lap("prop_arrangement:74")
	var several: RegEx = WordLists.rx("prop_arrangement.COLUMN_PLURAL") if plural_form.is_empty() else RegEx.create_from_string(plural_form)
	LapSpy_prop_arrangement.lap("prop_arrangement:75")
	var rank: int = KINDS.size()
	LapSpy_prop_arrangement.lap("prop_arrangement:76")
	for found: RegExMatch in name.search_all(text):
		LapSpy_prop_arrangement.lap("prop_arrangement:77")
		var lead: String = text.substr(maxi(found.get_start() - 40, 0), found.get_start() - maxi(found.get_start() - 40, 0))
		LapSpy_prop_arrangement.lap("prop_arrangement:78")
		if WordLists.rx("prop_arrangement.LIKENESS").search(lead) != null or WordLists.rx("prop_arrangement.NOT_BUILT").search(text.substr(found.get_end(), 12)) != null:
			LapSpy_prop_arrangement.lap("prop_arrangement:79")
			continue
		LapSpy_prop_arrangement.lap("prop_arrangement:80")
		result["named"] = true
		LapSpy_prop_arrangement.lap("prop_arrangement:81")
		if several.search(found.get_string(1)) != null:
			LapSpy_prop_arrangement.lap("prop_arrangement:82")
			result["plural"] = true
		LapSpy_prop_arrangement.lap("prop_arrangement:83")
		var before: String = text.substr(maxi(found.get_start() - 60, 0), found.get_start() - maxi(found.get_start() - 60, 0))
		LapSpy_prop_arrangement.lap("prop_arrangement:84")
		for word: String in NUMBERS:
			LapSpy_prop_arrangement.lap("prop_arrangement:85")
			if _number_rx[word].search(before) != null:
				LapSpy_prop_arrangement.lap("prop_arrangement:86")
				result["count"] = maxi(int(result["count"]), NUMBERS[word])
		LapSpy_prop_arrangement.lap("prop_arrangement:87")
		var from: int = maxi(text.rfind(".", found.get_start()) + 1, 0)
		LapSpy_prop_arrangement.lap("prop_arrangement:88")
		var to: int = text.find(".", found.get_end())
		LapSpy_prop_arrangement.lap("prop_arrangement:89")
		var sentence: String = text.substr(from, (to if to >= 0 else text.length()) - from)
		LapSpy_prop_arrangement.lap("prop_arrangement:90")
		var said: Array[String] = clauses(sentence, found.get_start() - from)
		LapSpy_prop_arrangement.lap("prop_arrangement:91")
		var place: Dictionary = place_of(said[0])
		LapSpy_prop_arrangement.lap("prop_arrangement:92")
		if str(place["kind"]).is_empty():
			LapSpy_prop_arrangement.lap("prop_arrangement:93")
			place = place_of(said[1])
		LapSpy_prop_arrangement.lap("prop_arrangement:94")
		var ranked: int = KINDS.find(str(place["kind"]))
		LapSpy_prop_arrangement.lap("prop_arrangement:95")
		if ranked >= 0 and ranked < rank:
			LapSpy_prop_arrangement.lap("prop_arrangement:96")
			rank = ranked
			LapSpy_prop_arrangement.lap("prop_arrangement:97")
			result["kind"] = place["kind"]
			LapSpy_prop_arrangement.lap("prop_arrangement:98")
			result["toward"] = place["toward"]
	LapSpy_prop_arrangement.lap("prop_arrangement:99")
	if int(result["count"]) > 1:
		LapSpy_prop_arrangement.lap("prop_arrangement:100")
		result["plural"] = true
	LapSpy_prop_arrangement.lap("prop_arrangement:101")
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
	LapSpy_prop_arrangement.lap("prop_arrangement:124")
	if around < 2:
		LapSpy_prop_arrangement.lap("prop_arrangement:125")
		return least
	LapSpy_prop_arrangement.lap("prop_arrangement:126")
	return clampf(RING_APART / (2.0 * sin(PI / around)), least, maxf(least, RING_MOST))

## The widest a thing the words set out stands (a column of a ring, a row, a wall): a model stood at the kind's height
## spread as wide as its own shape asked, 1.2 to 1.9 m, and eight of them round the middle of 12916 The Rests of Argonbar
## left no room to walk (FIX.429: "the columns are massive and take too much space"). Narrowed across, never shorter.
const ARRANGED_WIDEST: float = 1.1

## Narrows a thing MapProps.arrange() stood to ARRANGED_WIDEST across, keeping its height.
static func slim(holder: Node3D) -> void:
	LapSpy_prop_arrangement.lap("prop_arrangement:135")
	var extent: AABB = MapProps.extent_of(holder)
	LapSpy_prop_arrangement.lap("prop_arrangement:136")
	var across: float = maxf(extent.size.x * holder.scale.x, extent.size.z * holder.scale.z)
	LapSpy_prop_arrangement.lap("prop_arrangement:137")
	if across > ARRANGED_WIDEST:
		LapSpy_prop_arrangement.lap("prop_arrangement:138")
		var narrow: float = ARRANGED_WIDEST / across
		LapSpy_prop_arrangement.lap("prop_arrangement:139")
		holder.scale = Vector3(holder.scale.x * narrow, holder.scale.y, holder.scale.z * narrow)

## A small room (under SMALL of a cell on its shorter side, or drawn at under SMALL of full size) gets fewer: two a
## wall or a row, a ring of four, a pair where the words only say several.
const SMALL: float = 0.75
const SMALL_ALONG: Array[float] = [-4.6, 4.6]
## Where `each` of a set stand along one side, from its middle (MapProps.arrange_along()): evenly, and clear of the way
## through a side that has one (a wide way's width where it is wide).
static func along_side(each: int, open: bool, wide: bool) -> Array[float]:
	LapSpy_prop_arrangement.lap("prop_arrangement:148")
	var clear: float = 4.8 if wide else 2.8
	LapSpy_prop_arrangement.lap("prop_arrangement:149")
	var found: Array[float] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:150")
	match each:
		1:
			LapSpy_prop_arrangement.lap("prop_arrangement:152")
			found.assign([5.0] if open else [0.0])
		2:
			LapSpy_prop_arrangement.lap("prop_arrangement:154")
			found.assign([-4.8, 4.8])
		3:
			LapSpy_prop_arrangement.lap("prop_arrangement:156")
			found.assign([-5.4, 5.4] if open else [-5.4, 0.0, 5.4])
		_:
			LapSpy_prop_arrangement.lap("prop_arrangement:158")
			for index: int in range(each):
				LapSpy_prop_arrangement.lap("prop_arrangement:159")
				var at: float = lerpf(-6.0, 6.0, index / float(each - 1))
				LapSpy_prop_arrangement.lap("prop_arrangement:160")
				if not open or absf(at) >= clear:
					LapSpy_prop_arrangement.lap("prop_arrangement:161")
					found.append(at)
	LapSpy_prop_arrangement.lap("prop_arrangement:162")
	return found

## The most a room stands, whatever its words count.
const MOST: int = 12

const PIER_ASIDE: float = 3.2
const PIER_SWING: float = 1.6
const PIER_REACH: float = 6.5
const PIER_LANE: float = 2.0

static func pier_words(told: String, text: String) -> bool:
	LapSpy_prop_arrangement.lap("prop_arrangement:173")
	return WordLists.rx("prop_arrangement.PIER_IN_WATER").search(told) != null and WordLists.rx("prop_arrangement.PIER_PLACE").search(text) != null

static func pier(count: int, open: Array[bool], text: String, stretch: Vector2 = Vector2.ONE) -> Array[Dictionary]:
	LapSpy_prop_arrangement.lap("prop_arrangement:176")
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	LapSpy_prop_arrangement.lap("prop_arrangement:177")
	var along: Vector3 = axis(open)
	LapSpy_prop_arrangement.lap("prop_arrangement:178")
	var across := Vector3(along.z, 0.0, along.x)
	LapSpy_prop_arrangement.lap("prop_arrangement:179")
	var swing: float = PIER_SWING if WordLists.rx("prop_arrangement.PIER_S").search(text) != null else 0.0
	LapSpy_prop_arrangement.lap("prop_arrangement:180")
	var plus: bool = open[2] if along.z != 0.0 else open[3]
	LapSpy_prop_arrangement.lap("prop_arrangement:181")
	var minus: bool = open[0] if along.z != 0.0 else open[1]
	LapSpy_prop_arrangement.lap("prop_arrangement:182")
	var side: float = -1.0 if plus and not minus else 1.0
	LapSpy_prop_arrangement.lap("prop_arrangement:183")
	var found: Array[Dictionary] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:184")
	for index: int in range(mini(count, MOST)):
		LapSpy_prop_arrangement.lap("prop_arrangement:185")
		var share: float = (index + 0.5) / float(mini(count, MOST))
		LapSpy_prop_arrangement.lap("prop_arrangement:186")
		var reach: float = lerpf(-PIER_REACH, PIER_REACH, share)
		LapSpy_prop_arrangement.lap("prop_arrangement:187")
		if plus and minus:
			LapSpy_prop_arrangement.lap("prop_arrangement:188")
			reach = lerpf(PIER_LANE, PIER_REACH, absf(2.0 * share - 1.0)) * (-1.0 if share < 0.5 else 1.0)
		LapSpy_prop_arrangement.lap("prop_arrangement:189")
		var point: Vector3 = along * reach * along.dot(grow) + across * side * (PIER_ASIDE + swing * sin(TAU * share)) * across.dot(grow)
		LapSpy_prop_arrangement.lap("prop_arrangement:190")
		found.append({"position": Vector3(point.x / grow.x, 0.0, point.z / grow.z), "yaw": 0.0, "side": -1})
	LapSpy_prop_arrangement.lap("prop_arrangement:191")
	return found

static func axis(open: Array[bool]) -> Vector3:
	LapSpy_prop_arrangement.lap("prop_arrangement:194")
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
	LapSpy_prop_arrangement.lap("prop_arrangement:210")
	var half: float = Grid.SIZE * 0.5
	LapSpy_prop_arrangement.lap("prop_arrangement:211")
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	# In the room's own units, at its size, about its middle.
	LapSpy_prop_arrangement.lap("prop_arrangement:213")
	var points: Array[Vector3] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:214")
	var kind: String = str(plan.get("kind", ""))
	LapSpy_prop_arrangement.lap("prop_arrangement:215")
	var count: int = int(plan.get("count", 0))
	LapSpy_prop_arrangement.lap("prop_arrangement:216")
	var plural: bool = bool(plan.get("plural", false))
	LapSpy_prop_arrangement.lap("prop_arrangement:217")
	if not plural and kind != "centre" and kind != "corners":
		LapSpy_prop_arrangement.lap("prop_arrangement:218")
		return []
	# Along which axis the room runs: the one its ways lie on (north and south before east and west).
	LapSpy_prop_arrangement.lap("prop_arrangement:220")
	var along: Vector3 = axis(open)
	LapSpy_prop_arrangement.lap("prop_arrangement:221")
	var across := Vector3(along.z, 0.0, along.x)
	LapSpy_prop_arrangement.lap("prop_arrangement:222")
	var long: float = along.dot(grow)
	LapSpy_prop_arrangement.lap("prop_arrangement:223")
	var broad: float = across.dot(grow)
	LapSpy_prop_arrangement.lap("prop_arrangement:224")
	match kind:
		"walls":
			LapSpy_prop_arrangement.lap("prop_arrangement:226")
			var any_wall: bool = walled.has(true)
			LapSpy_prop_arrangement.lap("prop_arrangement:227")
			for side: int in range(4):
				LapSpy_prop_arrangement.lap("prop_arrangement:228")
				if not walled[side] and any_wall:
					LapSpy_prop_arrangement.lap("prop_arrangement:229")
					continue
				# A small room: along its two long sides only.
				LapSpy_prop_arrangement.lap("prop_arrangement:231")
				if small and absf(normals[side].dot(along)) > 0.5:
					LapSpy_prop_arrangement.lap("prop_arrangement:232")
					continue
				LapSpy_prop_arrangement.lap("prop_arrangement:233")
				var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
				LapSpy_prop_arrangement.lap("prop_arrangement:234")
				var reach: float = half * absf(normals[side].dot(grow))
				LapSpy_prop_arrangement.lap("prop_arrangement:235")
				for offset: float in (SMALL_ALONG if small else stepped(ALONG_WALL, half * absf(tangent.dot(grow)))):
					LapSpy_prop_arrangement.lap("prop_arrangement:236")
					if open[side] and absf(offset) < (4.6 if wide[side] else 2.6):
						LapSpy_prop_arrangement.lap("prop_arrangement:237")
						continue
					LapSpy_prop_arrangement.lap("prop_arrangement:238")
					points.append(normals[side] * (reach - OFF_WALL) + tangent * offset)
		"rows":
			LapSpy_prop_arrangement.lap("prop_arrangement:240")
			var each: Array[float] = SMALL_ALONG if small else stepped(ROW_ALONG, half * long)
			LapSpy_prop_arrangement.lap("prop_arrangement:241")
			if count >= 4 and count / 2 < ROW_ALONG.size():
				LapSpy_prop_arrangement.lap("prop_arrangement:242")
				each = [-4.6 * long, 4.6 * long] as Array[float]
			LapSpy_prop_arrangement.lap("prop_arrangement:243")
			for step: float in each:
				LapSpy_prop_arrangement.lap("prop_arrangement:244")
				for sign: float in [-1.0, 1.0]:
					LapSpy_prop_arrangement.lap("prop_arrangement:245")
					points.append(along * step + across * ROW_ACROSS * broad * sign)
		"flank":
			LapSpy_prop_arrangement.lap("prop_arrangement:247")
			var side: int = BakedRooms.SIDES.find(str(plan.get("toward", "")))
			LapSpy_prop_arrangement.lap("prop_arrangement:248")
			if side < 0:
				LapSpy_prop_arrangement.lap("prop_arrangement:249")
				side = open.find(true)
			LapSpy_prop_arrangement.lap("prop_arrangement:250")
			if side < 0:
				LapSpy_prop_arrangement.lap("prop_arrangement:251")
				side = 1
			LapSpy_prop_arrangement.lap("prop_arrangement:252")
			var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
			LapSpy_prop_arrangement.lap("prop_arrangement:253")
			var reach: float = half * absf(normals[side].dot(grow))
			LapSpy_prop_arrangement.lap("prop_arrangement:254")
			var apart: float = 4.9 if wide[side] else 2.9
			LapSpy_prop_arrangement.lap("prop_arrangement:255")
			for sign: float in [-1.0, 1.0]:
				LapSpy_prop_arrangement.lap("prop_arrangement:256")
				points.append(normals[side] * (reach - 1.5) + tangent * apart * sign)
			LapSpy_prop_arrangement.lap("prop_arrangement:257")
			if count >= 4:
				LapSpy_prop_arrangement.lap("prop_arrangement:258")
				for sign: float in [-1.0, 1.0]:
					LapSpy_prop_arrangement.lap("prop_arrangement:259")
					points.append(normals[side] * (reach - 5.0) + tangent * apart * sign)
		"corners":
			LapSpy_prop_arrangement.lap("prop_arrangement:261")
			for x: float in [-1.0, 1.0]:
				LapSpy_prop_arrangement.lap("prop_arrangement:262")
				for z: float in [-1.0, 1.0]:
					LapSpy_prop_arrangement.lap("prop_arrangement:263")
					points.append(Vector3(x * (half * grow.x - (half - CORNER)), 0.0, z * (half * grow.z - (half - CORNER))))
		"ring", "centre":
			LapSpy_prop_arrangement.lap("prop_arrangement:265")
			if kind == "centre" and (not plural or count == 1):
				LapSpy_prop_arrangement.lap("prop_arrangement:266")
				points.append(Vector3.ZERO)
			else:
				LapSpy_prop_arrangement.lap("prop_arrangement:268")
				var around: int = clampi(count if count > 2 else (4 if small else 6), 3, 6 if small else 10)
				LapSpy_prop_arrangement.lap("prop_arrangement:269")
				var radius: float = ring_radius(RING if kind == "ring" else RING_INNER, around)
				LapSpy_prop_arrangement.lap("prop_arrangement:270")
				for index: int in range(around):
					LapSpy_prop_arrangement.lap("prop_arrangement:271")
					var angle: float = TAU * (index + 0.5) / around
					LapSpy_prop_arrangement.lap("prop_arrangement:272")
					points.append(Vector3(cos(angle), 0.0, sin(angle)) * radius)
		_:
			# Several, not placed: the stated number, or four, holding the ceiling up at the quarter points; more than
			# four in two rows.
			LapSpy_prop_arrangement.lap("prop_arrangement:276")
			if count == 2 or (small and count == 0):
				LapSpy_prop_arrangement.lap("prop_arrangement:277")
				for sign: float in [-1.0, 1.0]:
					LapSpy_prop_arrangement.lap("prop_arrangement:278")
					points.append(across * QUARTER * broad * sign)
			elif count > 4:
				LapSpy_prop_arrangement.lap("prop_arrangement:280")
				for index: int in range(mini(count, 10) / 2):
					LapSpy_prop_arrangement.lap("prop_arrangement:281")
					var step: float = lerpf(-5.6, 5.6, (index + 0.5) / float(mini(count, 10) / 2)) * long
					LapSpy_prop_arrangement.lap("prop_arrangement:282")
					for sign: float in [-1.0, 1.0]:
						LapSpy_prop_arrangement.lap("prop_arrangement:283")
						points.append(along * step + across * ROW_ACROSS * broad * sign)
			else:
				LapSpy_prop_arrangement.lap("prop_arrangement:285")
				for x: float in [-QUARTER, QUARTER]:
					LapSpy_prop_arrangement.lap("prop_arrangement:286")
					for z: float in [-QUARTER, QUARTER]:
						LapSpy_prop_arrangement.lap("prop_arrangement:287")
						points.append(Vector3(x * grow.x, 0.0, z * grow.z))
				LapSpy_prop_arrangement.lap("prop_arrangement:288")
				if count == 3:
					LapSpy_prop_arrangement.lap("prop_arrangement:289")
					points.remove_at(3)
	LapSpy_prop_arrangement.lap("prop_arrangement:290")
	var kept: Array[Vector3] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:291")
	for point: Vector3 in points:
		LapSpy_prop_arrangement.lap("prop_arrangement:292")
		if kind == "centre" or not in_lane(point, normals, open):
			LapSpy_prop_arrangement.lap("prop_arrangement:293")
			kept.append(point)
	LapSpy_prop_arrangement.lap("prop_arrangement:294")
	var found: Array[Dictionary] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:295")
	for index: int in range(mini(kept.size(), MOST)):
		LapSpy_prop_arrangement.lap("prop_arrangement:296")
		var point: Vector3 = kept[index if kept.size() <= MOST else floori(index * kept.size() / float(MOST))]
		LapSpy_prop_arrangement.lap("prop_arrangement:297")
		found.append({"position": Vector3(point.x / grow.x, point.y, point.z / grow.z), "yaw": 0.0, "side": -1})
	LapSpy_prop_arrangement.lap("prop_arrangement:298")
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
	LapSpy_prop_arrangement.lap("prop_arrangement:311")
	var half: float = Grid.SIZE * 0.5
	LapSpy_prop_arrangement.lap("prop_arrangement:312")
	var grow := Vector3(maxf(stretch.x, 1.0), 1.0, maxf(stretch.y, 1.0))
	LapSpy_prop_arrangement.lap("prop_arrangement:313")
	var kind: String = str(plan.get("kind", ""))
	LapSpy_prop_arrangement.lap("prop_arrangement:314")
	var count: int = int(plan.get("count", 0))
	LapSpy_prop_arrangement.lap("prop_arrangement:315")
	var found: Array[Array] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:316")
	if count < 2:
		LapSpy_prop_arrangement.lap("prop_arrangement:317")
		return found
	LapSpy_prop_arrangement.lap("prop_arrangement:318")
	var along: Vector3 = axis(open)
	LapSpy_prop_arrangement.lap("prop_arrangement:319")
	var across := Vector3(along.z, 0.0, along.x)
	LapSpy_prop_arrangement.lap("prop_arrangement:320")
	if kind == "walls" and bool(plan.get("round", false)):
		LapSpy_prop_arrangement.lap("prop_arrangement:321")
		_add_rings(found, count, [half - OFF_WALL, half - RING_OFF_WALL], normals, open, grow)
		LapSpy_prop_arrangement.lap("prop_arrangement:322")
		for more: int in range(count + 1, count + RING_SPARE + 1):
			LapSpy_prop_arrangement.lap("prop_arrangement:323")
			_add_rings(found, more, [half - RING_OFF_WALL], normals, open, grow, true, more)
	elif kind == "walls":
		LapSpy_prop_arrangement.lap("prop_arrangement:325")
		for per: int in range(2, DENSEST + 1):
			LapSpy_prop_arrangement.lap("prop_arrangement:326")
			var points: Array[Vector3] = []
			LapSpy_prop_arrangement.lap("prop_arrangement:327")
			for side: int in range(4):
				LapSpy_prop_arrangement.lap("prop_arrangement:328")
				if walled[side] or not walled.has(true):
					LapSpy_prop_arrangement.lap("prop_arrangement:329")
					var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
					LapSpy_prop_arrangement.lap("prop_arrangement:330")
					var out: float = half * absf(normals[side].dot(grow)) - OFF_WALL
					LapSpy_prop_arrangement.lap("prop_arrangement:331")
					var end: float = half * absf(tangent.dot(grow)) - (half - WALL_END)
					LapSpy_prop_arrangement.lap("prop_arrangement:332")
					for offset: float in _spread(per, end, (4.6 if wide[side] else 2.6) if open[side] else 0.0):
						LapSpy_prop_arrangement.lap("prop_arrangement:333")
						points.append(normals[side] * out + tangent * offset)
			LapSpy_prop_arrangement.lap("prop_arrangement:334")
			_add(found, points, normals, open, grow, true)
	elif kind == "ring" or kind == "centre":
		LapSpy_prop_arrangement.lap("prop_arrangement:336")
		for least: float in [RING if kind == "ring" else RING_INNER, RING_MOST, half - OFF_WALL]:
			LapSpy_prop_arrangement.lap("prop_arrangement:337")
			_add_rings(found, count, [least], normals, open, grow)
	elif (kind == "rows" or kind == "") and count > 4:
		LapSpy_prop_arrangement.lap("prop_arrangement:339")
		for lines: Array in ROW_LINES:
			LapSpy_prop_arrangement.lap("prop_arrangement:340")
			for per: int in range(ceili(count / (2.0 * lines.size())), DENSEST + 1):
				LapSpy_prop_arrangement.lap("prop_arrangement:341")
				var points: Array[Vector3] = []
				LapSpy_prop_arrangement.lap("prop_arrangement:342")
				for step: float in _spread(per, ROWS_END * along.dot(grow), 0.0):
					LapSpy_prop_arrangement.lap("prop_arrangement:343")
					for line: float in lines:
						LapSpy_prop_arrangement.lap("prop_arrangement:344")
						for sign: float in [-1.0, 1.0]:
							LapSpy_prop_arrangement.lap("prop_arrangement:345")
							points.append(along * step + across * line * across.dot(grow) * sign)
				LapSpy_prop_arrangement.lap("prop_arrangement:346")
				_add(found, points, normals, open, grow, true)
	elif kind == "rows" or kind == "":
		LapSpy_prop_arrangement.lap("prop_arrangement:348")
		for reach: float in [QUARTER, CORNER]:
			LapSpy_prop_arrangement.lap("prop_arrangement:349")
			var diagonal: Array[Vector3] = []
			LapSpy_prop_arrangement.lap("prop_arrangement:350")
			var square: Array[Vector3] = []
			LapSpy_prop_arrangement.lap("prop_arrangement:351")
			for x: float in [-1.0, 1.0]:
				LapSpy_prop_arrangement.lap("prop_arrangement:352")
				diagonal.append(Vector3(x * reach * grow.x, 0.0, x * reach * grow.z))
				LapSpy_prop_arrangement.lap("prop_arrangement:353")
				for z: float in [-1.0, 1.0]:
					LapSpy_prop_arrangement.lap("prop_arrangement:354")
					square.append(Vector3(x * reach * grow.x, 0.0, z * reach * grow.z))
			LapSpy_prop_arrangement.lap("prop_arrangement:355")
			if count == 2:
				LapSpy_prop_arrangement.lap("prop_arrangement:356")
				_add(found, diagonal, normals, open, grow, true)
			LapSpy_prop_arrangement.lap("prop_arrangement:357")
			_add(found, square, normals, open, grow, true)
	LapSpy_prop_arrangement.lap("prop_arrangement:358")
	return found

static func _spread(per: int, end: float, lane: float) -> Array[float]:
	LapSpy_prop_arrangement.lap("prop_arrangement:361")
	var result: Array[float] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:362")
	if lane <= 0.0:
		LapSpy_prop_arrangement.lap("prop_arrangement:363")
		for index: int in range(per):
			LapSpy_prop_arrangement.lap("prop_arrangement:364")
			result.append(lerpf(-end, end, index / float(per - 1)) if per > 1 else 0.0)
		LapSpy_prop_arrangement.lap("prop_arrangement:365")
		return result
	LapSpy_prop_arrangement.lap("prop_arrangement:366")
	var each: int = ceili(per / 2.0)
	LapSpy_prop_arrangement.lap("prop_arrangement:367")
	for index: int in range(each):
		LapSpy_prop_arrangement.lap("prop_arrangement:368")
		var at: float = lerpf(end, lane, index / float(each - 1)) if each > 1 else end
		LapSpy_prop_arrangement.lap("prop_arrangement:369")
		result.append(-at)
		LapSpy_prop_arrangement.lap("prop_arrangement:370")
		result.append(at)
	LapSpy_prop_arrangement.lap("prop_arrangement:371")
	return result

static func _add_rings(found: Array[Array], count: int, radii: Array, normals: Array[Vector3], open: Array[bool], grow: Vector3,
		gaps: bool = false, least: int = 2) -> void:
	LapSpy_prop_arrangement.lap("prop_arrangement:375")
	for around: int in range(count, least - 1, -1):
		LapSpy_prop_arrangement.lap("prop_arrangement:376")
		for radius: float in radii:
			LapSpy_prop_arrangement.lap("prop_arrangement:377")
			for phase: float in PHASES:
				LapSpy_prop_arrangement.lap("prop_arrangement:378")
				var points: Array[Vector3] = []
				LapSpy_prop_arrangement.lap("prop_arrangement:379")
				var reach: float = maxf(radius, ring_radius(radius, around))
				LapSpy_prop_arrangement.lap("prop_arrangement:380")
				for index: int in range(around):
					LapSpy_prop_arrangement.lap("prop_arrangement:381")
					var angle: float = TAU * (index + phase) / around
					LapSpy_prop_arrangement.lap("prop_arrangement:382")
					points.append(Vector3(cos(angle) * grow.x, 0.0, sin(angle) * grow.z) * reach)
				LapSpy_prop_arrangement.lap("prop_arrangement:383")
				_add(found, points, normals, open, grow, gaps)

static func _add(found: Array[Array], points: Array[Vector3], normals: Array[Vector3], open: Array[bool], grow: Vector3, lanes_thin: bool) -> void:
	LapSpy_prop_arrangement.lap("prop_arrangement:386")
	var slots: Array[Dictionary] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:387")
	for point: Vector3 in points:
		LapSpy_prop_arrangement.lap("prop_arrangement:388")
		if not in_lane(point, normals, open):
			LapSpy_prop_arrangement.lap("prop_arrangement:389")
			slots.append({"position": Vector3(point.x / grow.x, 0.0, point.z / grow.z), "yaw": 0.0, "side": -1})
	LapSpy_prop_arrangement.lap("prop_arrangement:390")
	if slots.size() == points.size() or (lanes_thin and not slots.is_empty()):
		LapSpy_prop_arrangement.lap("prop_arrangement:391")
		found.append(slots)

static func in_lane(point: Vector3, normals: Array[Vector3], open: Array[bool]) -> bool:
	LapSpy_prop_arrangement.lap("prop_arrangement:394")
	for side: int in range(4):
		LapSpy_prop_arrangement.lap("prop_arrangement:395")
		var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
		LapSpy_prop_arrangement.lap("prop_arrangement:396")
		if open[side] and point.dot(normals[side]) > 0.8 and absf(point.dot(tangent)) < 1.5:
			LapSpy_prop_arrangement.lap("prop_arrangement:397")
			return true
	LapSpy_prop_arrangement.lap("prop_arrangement:398")
	return false

static func fullest(layouts: Array[Array], count: int, stands: Callable) -> Array[Dictionary]:
	LapSpy_prop_arrangement.lap("prop_arrangement:401")
	var best: Array[Dictionary] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:402")
	var score: int = 0
	LapSpy_prop_arrangement.lap("prop_arrangement:403")
	for layout: Array in layouts:
		LapSpy_prop_arrangement.lap("prop_arrangement:404")
		var standing: Array[Dictionary] = []
		LapSpy_prop_arrangement.lap("prop_arrangement:405")
		standing.assign(stands.call(layout))
		LapSpy_prop_arrangement.lap("prop_arrangement:406")
		var worth: int = mini(standing.size(), count) * 2 + int(standing.size() == layout.size())
		LapSpy_prop_arrangement.lap("prop_arrangement:407")
		if worth > score:
			LapSpy_prop_arrangement.lap("prop_arrangement:408")
			score = worth
			LapSpy_prop_arrangement.lap("prop_arrangement:409")
			best = standing
		LapSpy_prop_arrangement.lap("prop_arrangement:410")
		if standing.size() >= count and standing.size() == layout.size():
			LapSpy_prop_arrangement.lap("prop_arrangement:411")
			break
	LapSpy_prop_arrangement.lap("prop_arrangement:412")
	if best.size() <= count:
		LapSpy_prop_arrangement.lap("prop_arrangement:413")
		return best
	LapSpy_prop_arrangement.lap("prop_arrangement:414")
	var thinned: Array[Dictionary] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:415")
	for index: int in range(count):
		LapSpy_prop_arrangement.lap("prop_arrangement:416")
		thinned.append(best[floori(index * best.size() / float(count))])
	LapSpy_prop_arrangement.lap("prop_arrangement:417")
	return thinned

## Places along a line `reach` from its middle to its end: `unit`, as a room of a cell has them (evenly spaced about the
## middle), where the line is no longer than a cell's half; else more of them, as far apart, their ends as much further
## out as the line is longer.
static func stepped(unit: Array[float], reach: float) -> Array[float]:
	LapSpy_prop_arrangement.lap("prop_arrangement:423")
	var cell: float = Grid.SIZE * 0.5
	LapSpy_prop_arrangement.lap("prop_arrangement:424")
	if reach <= cell + 0.01 or unit.size() < 2:
		LapSpy_prop_arrangement.lap("prop_arrangement:425")
		return unit
	LapSpy_prop_arrangement.lap("prop_arrangement:426")
	var count: int = roundi((unit.size() - 1) * reach / cell) + 1
	LapSpy_prop_arrangement.lap("prop_arrangement:427")
	var end: float = absf(unit[unit.size() - 1]) * reach / cell
	LapSpy_prop_arrangement.lap("prop_arrangement:428")
	var result: Array[float] = []
	LapSpy_prop_arrangement.lap("prop_arrangement:429")
	for index: int in range(count):
		LapSpy_prop_arrangement.lap("prop_arrangement:430")
		result.append(lerpf(-end, end, index / float(count - 1)))
	LapSpy_prop_arrangement.lap("prop_arrangement:431")
	return result
