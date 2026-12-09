class_name PiecePlacer
extends RefCounted
## The one placer of standing pieces (FEAT.298's rank half, built as FEAT.306 step 2 asks: a function, not code woven into a
## chunk builder; the trees are to call it later). One call lays every possible piece of one kind once, at the finest level the
## distance dial can ask, each with a rank: place(area, clear, row, amount, seed) -> ranked poses.
##
## - The area: a rectangle and an optional mask (Area): a patch the land shader draws, a field's plot, a ground's share. Where
##   the pieces stand inside it is its layout: darts on a jittered grid (scatter), along fixed lines (a field's ridges: lines),
##   or on a fixed grid (an orchard: grid). Lines and grid are the land's own and never move with the dial.
## - The clear places (Clear): each room's active area (ActiveArea, from RoomArea) at its middle: nothing taller than
##   ActiveArea.LOW on the area or a way, the low pieces thinned (ActiveArea.allows()).
## - The row: the kind's density at its own rank (`step`, units between pieces), its heights, and its dial class (`class`, one of
##   CLASSES, whose numbers come with the row in `dial`: the cover block of data/render/distance_dial.json).
## - The amount (amount()): how much the words say there is (AMOUNTS), one scale for the cover and the props (FEAT.306 step 2b: the
##   kinds' file's `amounts`, amount_row(); a prop's word through of_words(), its pieces through pieces()). counted(n) is exactly n
##   pieces near and far, never multiplied; few is a fixed count (size only); patches and whole by the area; many and littered `near`
##   times as many, the rise on top.
## - The seed: the kind's own salt, so two kinds in one area do not stand on the same darts.
##
## A pose: [point (Vector2, the caller's frame: absolute units x east, z south), yaw, height (units), start (the dial's t at which
## the piece starts to grow in: 0 for the near ranks), class code (INSTANCE_CUSTOM.g), size far (INSTANCE_CUSTOM.b)].
## How a rank is given (the FillerRanks pattern, FEAT.295): of the finest darts a share 1 / count_far are the near ranks (start 0);
## the others start evenly between the dial's `starts`, by their own hash, so a view far off shows count_far times as many,
## smaller (distance_dial.gdshaderinc dial_scale()). Deterministic: the same inputs give the same poses on every machine.
##
## The room's trees, undergrowth and stones (TerrainDressing, DialRanks) and the forest band's trees (MapFiller, FillerRanks) take
## their dial class (class_of(), customs_of(), tree_custom()) and their extra ranks (extra_ranks()) here too (FEAT.306 step B): no
## other source names a standing piece's class or rank (tests/test_dial_class_forbid.py). Their own pieces are still drawn by
## their callers' rules (a room's draw, the band's cell rule) until the area record (step 4) gives them an area to place().
##
## A kind's numbers are its data row (FEAT.306 step 3: kinds(), kind_row(), data/render/piece_kinds.json): its look, heights, layout
## (step, ridges, jitter) and dial class, one row per kind; a caller builds place()'s row from it and keeps no number of its own.

const COUNTED: String = "counted"
const FEW: String = "few"
const PATCHES: String = "patches"
const WHOLE: String = "whole"
const MANY: String = "many"
const LITTERED: String = "littered"
const AMOUNTS: Array[String] = [COUNTED, FEW, PATCHES, WHOLE, MANY, LITTERED]

## The dial classes of standing ground pieces (ground-cover-pieces.md): rank and size; a flatter count curve and size (stooks,
## haycocks); height only (a vine row: no gap, never thinned); size only, count fixed (few accents, mid boulders); counted (stumps,
## fallen trees, what the words count), size only and holding more of it: DistanceDial.COUNTED, the dial's one counted class, its
## numbers the dial's (cover_classes()), as a room's counted pieces (class_of()).
const RANK: String = "cover_rank"
const FLAT: String = "cover_flat"
const HEIGHT: String = "cover_height"
const SIZE: String = "cover_size"
const COUNT: String = "cover_counted"
## The near grass (CoverPlan.plan_grass_cell()): a carpet round the figure, its ranks mostly near (a low count_far), shrinking less.
const GRASS: String = "cover_grass"
const CODES: Dictionary = {RANK: DistanceDial.UNDERGROWTH, FLAT: DistanceDial.UNDERGROWTH, GRASS: DistanceDial.UNDERGROWTH, HEIGHT: DistanceDial.LINE, SIZE: DistanceDial.PIECE,
	COUNT: DistanceDial.COUNTED}
const TAU_F: float = 6.2831853
## The kinds' data rows (kinds()).
const KINDS_FILE: String = "res://data/render/piece_kinds.json"

## What a rank's take (extra_ranks()) says of a dart: it stood, try another dart for the slot, or the slot is given up.
const TAKEN: int = 0
const AGAIN: int = 1
const DROP: int = 2

## A layer's block of the kinds' file (`name` "cover": the ground cover's; its fields, fallow share, counted spacing and kinds), {}
## where the file has none. Read once for the process and shared between threads: read it, never write into it.
static func layer(name: String = "cover") -> Dictionary:
	var data: Variant = JsonFile.fixed(KINDS_FILE)
	return (data as Dictionary).get(name, {}) if data is Dictionary else {}

## A layer's rows by kind (every one with its `class`, one of CODES' keys).
static func kinds(name: String = "cover") -> Dictionary:
	return layer(name).get("kinds", {})

## The data row of `kind` in a layer, {} for a kind it does not name.
static func kind_row(kind: String, name: String = "cover") -> Dictionary:
	return kinds(name).get(kind, {})

## The class (DistanceDial's) of a room's piece of `kind` placed at `pose`: of the feature catalogue's dressing when `feature`.
## Ground pieces are off; a feature's is PIECE; a counted kind (the dial's `counted_kinds`) or a pose of `counted` (what the room's
## words count: the one tree a room is named for, DialRanks.COUNTED) COUNTED; a tree TREE; a rock piece reaching at most the dial's
## `stone_most` STONE, a bigger one ROCK; anything else UNDERGROWTH.
static func class_of(dial: Dictionary, kind: String, pose: Transform3D, feature: bool, counted: Array = []) -> int:
	if kind in TerrainDressing.GROUND_PIECES:
		return DistanceDial.OFF
	if feature:
		return DistanceDial.PIECE
	if kind in (dial.get("counted_kinds", []) as Array) or pose in counted:
		return DistanceDial.COUNTED
	if NatureKit.is_tree(kind):
		return DistanceDial.TREE
	if NatureKit.is_rock(kind):
		var reach: float = (NatureKit.radius_of(kind) if NatureKit.has(kind) else 0.5) * pose.basis.get_scale().x
		return DistanceDial.STONE if reach <= float(dial.get("stone_most", 0.5)) else DistanceDial.ROCK
	return DistanceDial.UNDERGROWTH

## A room's LANDMARK (FEAT.328, DistanceDial.LANDMARK) among its props as stood (`stood`: [holder, item] each, MapProps.build()):
## the one thing its words centre on, a kind of the dial's `landmark_kinds` (a standing stone, a cairn, a statue, a ruin, a lone
## rock, a well) they give as one (amount `one`, no stated count, not a copy nor a seeded accent), the tallest where there are
## several; null for none or where the dial is off. One a room at most, at every t: only its size follows the dial.
static func landmark_of(dial: Dictionary, stood: Array) -> Node3D:
	if not DistanceDial.on(dial):
		return null
	var kinds: Array = dial.get("landmark_kinds", [])
	var found: Node3D = null
	var tallest: float = -1.0
	for pair: Array in stood:
		var holder: Node3D = pair[0]
		var item: Dictionary = pair[1]
		if str(item.get("origin", "")) == "seeded" or not PropNames.kind_of(str(item.get("prop", ""))) in kinds \
				or str(item.get("amount", "one")) != "one" or int(item.get("n", 0)) > 1 or item.has("amount_copy"):
			continue
		var height: float = MapProps.extent_of(holder).size.y * holder.scale.y
		if height > tallest:
			found = holder
			tallest = height
	return found

## The custom data of a tree of a wood (the forest band's, a hung crown): class tree, off where the dial is.
static func tree_custom(dial: Dictionary, start: float, lift: float = 0.0) -> Color:
	return DistanceDial.custom(dial, DistanceDial.TREE if DistanceDial.on(dial) else DistanceDial.OFF, start, lift)

## The custom data of a crown hung `lift` over the ground (its own units) from the foot `pivot` across from it (its own x-z units;
## zero: the ground under it): class tree, or COUNTED when `counted` (a crown of the one tree a room is named for, which it keeps
## with), sized with that trunk about its base (DistanceDial.pivot_of()). Off where the dial is.
static func crown_custom(dial: Dictionary, counted: bool, lift: float, pivot: Vector2) -> Color:
	if not DistanceDial.on(dial):
		return DistanceDial.custom(dial, DistanceDial.OFF, 0.0)
	return DistanceDial.custom(dial, DistanceDial.COUNTED if counted else DistanceDial.TREE, 0.0, lift, pivot)

## The cover block's classes (`cover`, {} where the dial is off), its counted class's numbers the dial's one COUNTED class.
static func cover_classes(cover: Dictionary, dial: Dictionary) -> Dictionary:
	if cover.is_empty():
		return {}
	var classes: Dictionary = (cover.get("classes", {}) as Dictionary).duplicate()
	classes[COUNT] = DistanceDial.class_numbers(dial, DistanceDial.COUNTED)
	return classes

## The custom data of a room's batch of `kind`: its `placements`, the first `base` the room's own and the rest extra ranks starting
## at `starts` (pose -> t, read before the poses are settled on the ground), of the feature catalogue when `feature`; the poses
## of `fixed` (against a cliff face) stay off, those of `counted` (what its words count, DialRanks.COUNTED) are COUNTED.
static func customs_of(dial: Dictionary, kind: String, placements: Array, base: int, starts: Dictionary, feature: bool,
		fixed: Array, counted: Array = []) -> Array[Color]:
	var result: Array[Color] = []
	for i: int in range(placements.size()):
		var pose: Transform3D = placements[i]
		if i < base and pose in fixed:
			result.append(DistanceDial.custom(dial, DistanceDial.OFF, 0.0))
			continue
		result.append(DistanceDial.custom(dial, class_of(dial, kind, pose, feature, counted if i < base else []),
			float(starts.get(pose, 0.0)) if i >= base else 0.0))
	return result

## How far round a piece of `kind` at `scale` reaches.
static func footprint(kind: String, scale: float) -> float:
	return (NatureKit.radius_of(kind) if NatureKit.has(kind) else 0.5) * scale

## The dial's `ranks` row: how many darts a slot tries, and the [least, most] factor an extra rank's size takes of its model's.
static func tries(dial: Dictionary) -> int:
	return int((dial.get("ranks", {}) as Dictionary).get("tries", 6))

static func size_jitter(dial: Dictionary) -> Vector2:
	var span: Array = (dial.get("ranks", {}) as Dictionary).get("size_jitter", [0.85, 1.1])
	return Vector2(float(span[0]), float(span[1]))

## The extra ranks of class `kind_class` for `own` pieces of it already standing (in `crowd`): (count_far - 1) for each, at most
## most_extra (the class's numbers in the dial, capped by `tier`'s budget row). Slot n starts at the n-th of evenly spread ts
## between the dial's starts (rising: the later ones are smaller when they first show and fit closer in). Each slot tries
## tries() darts: `dart` (slot, attempt, start) -> [kind, point (Vector3), footprint at full size, ...the caller's own] draws
## one; a dart its class's spacing from the crowd at the largest footprint it ever has (DistanceDial.peak()) goes to `take`
## (dart, start, footprint) -> TAKEN (it stands: added to the crowd), AGAIN or DROP. The number of ranks that stood.
static func extra_ranks(dial: Dictionary, kind_class: int, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	var want: int = wanted(dial, kind_class, own, tier)
	var spacing: float = float(DistanceDial.class_numbers(dial, kind_class).get("spacing", 0.7))
	var span: Vector2 = DistanceDial.starts(dial)
	var attempts: int = tries(dial)
	var stood: int = 0
	for slot: int in range(want):
		var start: float = lerpf(span.x, span.y, (float(slot) + 0.5) / float(want))
		for attempt: int in range(attempts):
			var d: Array = dart.call(slot, attempt, start)
			if d.is_empty():
				continue
			var point: Vector3 = d[1]
			var foot: float = float(d[2]) * DistanceDial.peak(dial, kind_class, start)
			if crowd.crowded(point, foot, spacing):
				continue
			var said: int = int(take.call(d, start, foot))
			if said == TAKEN:
				crowd.add(point, foot)
				stood += 1
				break
			if said == DROP:
				break
	return stood

## The extra ranks of a wood's trees (the forest band's: class tree), as extra_ranks().
static func wood_ranks(dial: Dictionary, own: int, tier: String, crowd: Crowd, dart: Callable, take: Callable) -> int:
	return extra_ranks(dial, DistanceDial.TREE, own, tier, crowd, dart, take)

## Whether pieces of `kind_class` take extra ranks far off (its count_far over 1).
static func multiplies(dial: Dictionary, kind_class: int) -> bool:
	return DistanceDial.count_far(dial, kind_class) > 1.0

## How many extra ranks `own` pieces of `kind_class` ask (extra_ranks()).
static func wanted(dial: Dictionary, kind_class: int, own: int, tier: String = "") -> int:
	if own <= 0 or not DistanceDial.on(dial):
		return 0
	return maxi(mini(roundi(own * (DistanceDial.count_far(dial, kind_class, tier) - 1.0)), DistanceDial.most_extra(dial, kind_class, tier)), 0)

## The pieces placed so far of one class, by cells, for the spacing rule.
class Crowd:
	const CELL: float = 2.0
	var cells: Dictionary[Vector2i, Array] = {}

	func add(point: Vector3, foot: float) -> void:
		var cell := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(Vector3(point.x, point.z, foot))

	## Whether a piece reaching `foot` at `point` stands closer than `spacing` of the two footprints to one placed.
	func crowded(point: Vector3, foot: float, spacing: float) -> bool:
		var cell := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
		var span: int = ceili((foot + TerrainDressing.MAX_FOOTPRINT) * spacing / CELL)
		for dx: int in range(-span, span + 1):
			for dz: int in range(-span, span + 1):
				for other: Vector3 in cells.get(cell + Vector2i(dx, dz), []):
					if Vector2(point.x - other.x, point.z - other.y).length() < (foot + other.z) * spacing:
						return true
		return false

## Where the pieces of one call may stand.
class Area:
	extends RefCounted
	var rect: Rect2
	## (Vector2) -> float 0..1, or none: all of the rectangle.
	var mask: Callable = Callable()
	## A dart stands where the mask is `keep` or more; with `by_share` where it beats the dart's own hash (a share of ground).
	var keep: float = 0.5
	var by_share: bool = false
	## "scatter", "lines" (along `along`, one line at each of `lines` across, keyed by `keys`) or "grid" (round `origin`).
	var layout: String = "scatter"
	var along: Vector2 = Vector2.RIGHT
	var across: Vector2 = Vector2(0.0, 1.0)
	var lines: PackedFloat32Array = PackedFloat32Array()
	var keys: PackedInt32Array = PackedInt32Array()
	## Lines: the span along them (dot with `along`). Grid: its middle (dot with across, along) and how many steps either side.
	var span: Vector2 = Vector2.ZERO
	var origin: Vector2 = Vector2.ZERO
	var reach: int = 0

	func holds(p: Vector2, h: float) -> bool:
		if not rect.has_point(p):
			return false
		if not mask.is_valid():
			return true
		var m: float = float(mask.call(p))
		return m > h if by_share else m >= keep

	func strength(p: Vector2) -> float:
		return float(mask.call(p)) if mask.is_valid() else 1.0

## A room's clear places: its active area (room-local) and the room's middle in the caller's frame.
class Clear:
	extends RefCounted
	var area: ActiveArea
	var middle: Vector2

static func clear_of(area: ActiveArea, middle: Vector2) -> Clear:
	var c := Clear.new()
	c.area = area
	c.middle = middle
	return c

static func area_of(rect: Rect2, mask: Callable = Callable(), keep: float = 0.5) -> Area:
	var a := Area.new()
	a.rect = rect
	a.mask = mask
	a.keep = keep
	return a

## An amount: its class (AMOUNTS), the count of a counted one, and its numbers (amount_row(): near, far).
static func amount(kind: String, n: int = 0) -> Dictionary:
	var row: Dictionary = amount_row(kind)
	return {"class": kind, "n": n, "near": float(row.get("near", 1.0)), "far": float(row.get("far", 1.0))}

## The amount row of class `kind` (the kinds' file's `amounts`), {} for one it does not name.
static func amount_row(kind: String) -> Dictionary:
	return (layer("amounts").get("classes", {}) as Dictionary).get(kind, {})

## The amount of a prop whose words say `word` (the props layer's `amount`: one, few, many, littered, an older layer's covers;
## none: one) with a stated count `n` (0: none): a number of 2 or more is counted, exactly n, whatever the word; else the word's
## class (`words`), a word the scale does not know counted. `stated`: the words gave a number (a boat, two lamps), which the prop holds as far as its room.
static func of_words(word: String, n: int = 0) -> Dictionary:
	var kind: String = str((layer("amounts").get("words", {}) as Dictionary).get(word if word != "" else "one", COUNTED))
	if n >= 2 or not kind in AMOUNTS:
		kind = COUNTED
	var how: Dictionary = amount(kind, maxi(n, 1) if kind == COUNTED else 0)
	how["stated"] = n >= 1 and kind == COUNTED
	return how

## What lies on a room's ground by its words (PlaceCover; readings_ground.json's `amount`: thin, patches, deep, none whole) on the
## same scale (`ground_words`): [the count's factor, the size's] (its class's `ground`).
static func of_ground(word: String) -> Array:
	var kind: String = str((layer("amounts").get("ground_words", {}) as Dictionary).get(word, WHOLE))
	return amount_row(kind).get("ground", [1.0, 1.0])

## The dial ranks of a prop's `pieces` pieces of amount `amount_` (FIX.754; the user's amount rule, FEAT.306: "when zooming in the
## amount should go up"): for each piece by its number (0 the item itself), the t at which it has thinned out (DistanceDial.faded_at()),
## or INF for one that stands at every t. A scattered (many) or littered installation stands all its pieces near and 1 / its class's
## `near` of them far (at least one): the rest thin out between the dial's starts, the last pieces first. Counted and few never thin
## (their `near` is 1). One rule for every builder's piece of an amount: the cover's own near density is the same row's `near`.
static func thinning(amount_: Dictionary, pieces_: int) -> PackedFloat32Array:
	var ends := PackedFloat32Array()
	ends.resize(maxi(pieces_, 0))
	ends.fill(INF)
	var kind: String = str(amount_.get("class", COUNTED))
	if kind != MANY and kind != LITTERED or pieces_ <= 1:
		return ends
	var far: int = clampi(ceili(float(pieces_) / maxf(float(amount_.get("near", 1.0)), 1.0)), 1, pieces_)
	var span: Vector2 = DistanceDial.starts(DistanceDial.numbers())
	for k: int in range(far, pieces_):
		ends[k] = lerpf(span.y, span.x, (float(k - far) + 0.5) / float(pieces_ - far))
	return ends

## How many pieces a prop of amount `amount_` stands for, of a kind that scatters up to `cap` (its `scatter_max`; 1 or less: it
## does not scatter and stands one, unless counted) in a room of `cells` cells, by `seed` (the room's and item's hash): counted
## exactly n; else the class's least, plus turn for each of three turns of the seed, plus per_cell for each cell past the first,
## at most `most` a cell; a room of more cells raises the most and (where the class grows with the room) the cap by its cells, up
## to scale_most times; bounded by the cap unless the class is not `capped` (littered). Never below 1.
static func pieces(amount_: Dictionary, cap: int, cells: float, seed: int) -> int:
	var kind: String = str(amount_.get("class", COUNTED))
	if kind == COUNTED:
		return maxi(int(amount_.get("n", 1)), 1)
	var row: Dictionary = amount_row(kind)
	if cap <= 1 or row.is_empty():
		return 1
	var scale: float = clampf(cells, 1.0, float(layer("amounts").get("scale_most", 3.0)))
	var per_cell: float = float(row.get("per_cell", 0.0))
	var least: int = int(row.get("least", 1))
	var count: int = least + roundi((maxf(cells, 1.0) - 1.0) * per_cell) + (absi(seed) % 3) * int(row.get("turn", 0))
	count = clampi(count, least, roundi(float(row.get("most", least)) * scale))
	if bool(row.get("capped", true)):
		count = mini(count, roundi(cap * (scale if per_cell > 0.0 else 1.0)))
	return maxi(count, 1)

static func h(p: Vector2, salt: int) -> float:
	return ValueHash.cell(roundi(p.x * 100.0), roundi(p.y * 100.0), salt)

## The ranked poses of one kind (the head above). `row`: step, height [least, most], class, dial (the cover block's classes),
## starts (Vector2), share (the tier's share of the near ranks kept), jitter (a line's pieces along it, a share of their step),
## yaw "free" or "along", spacing (counted: the least distance between two).
static func place(area: Area, clear: Array, row: Dictionary, amount_: Dictionary, seed: int) -> Array:
	var kind: String = amount_.get("class", WHOLE)
	var cls: String = row.get("class", RANK)
	if kind == COUNTED:
		return _counted(area, clear, row, int(amount_.get("n", 1)), seed)
	if kind == FEW and (cls == RANK or cls == FLAT):
		cls = SIZE
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(cls, {})
	var count_far: float = maxf(float(numbers.get("count_far", 1.0)), 1.0)
	var near: float = 1.0
	if kind != FEW:
		count_far *= maxf(float(amount_.get("far", 1.0)), 1.0)
		near = maxf(float(amount_.get("near", 1.0)), 0.01)
	var code: int = int(CODES.get(cls, DistanceDial.UNDERGROWTH))
	var size_far: float = float(numbers.get("size_far", 1.0))
	var out: Array = []
	match area.layout:
		"lines":
			_lines(area, clear, row, count_far, code, size_far, seed, out)
		"grid":
			_grid(area, clear, row, count_far, code, size_far, seed, out)
		_:
			_scatter(area, clear, row, near, count_far, code, size_far, seed, out)
	return out

## The t a piece of hash `u` starts at: 0 for the near share 1 / count_far, else evenly between the starts.
static func start_of(u: float, count_far: float, starts: Vector2) -> float:
	var own: float = 1.0 / maxf(count_far, 1.0)
	if u < own:
		return 0.0
	return lerpf(starts.x, starts.y, (u - own) / maxf(1.0 - own, 1e-6))

static func _height(row: Dictionary, u: float) -> float:
	var range_: Array = row.get("height", [1.0, 1.0])
	return lerpf(float(range_[0]), float(range_[1]), u)

## Whether every room's clear places (Clear) let a piece `height` tall stand at `p` (ActiveArea.allows()).
static func clear_allows(clear: Array, p: Vector2, height: float) -> bool:
	for c: Clear in clear:
		if not c.area.allows(Vector3(p.x - c.middle.x, 0.0, p.y - c.middle.y), 0.0, height):
			return false
	return true

static func _scatter(area: Area, clear: Array, row: Dictionary, near: float, count_far: float, code: int, size_far: float, seed: int,
		out: Array) -> void:
	var step: float = float(row.get("step", 1.0)) / sqrt(near * count_far)
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	var box: Rect2 = area.rect
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			if not area.holds(p, h(p, seed + 5)):
				continue
			var start: float = start_of(h(p, seed + 1), count_far, starts)
			if start == 0.0 and h(p, seed + 2) > share:
				continue
			var tall: float = _height(row, h(p, seed + 3))
			if not clear_allows(clear, p, tall):
				continue
			out.append([p, h(p, seed + 4) * TAU_F, tall, start, code, size_far])

## Along fixed lines: a line's own pieces `step` apart (shifted along it by its key's hash), the finest round(count_far) times as many,
## every round(count_far)-th the near rank; positions never move with the dial.
static func _lines(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	var s: int = maxi(roundi(count_far), 1)
	var step: float = float(row.get("step", 1.0))
	var fine: float = step / s
	var jitter: float = float(row.get("jitter", 0.0))
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	var along_yaw: bool = str(row.get("yaw", "free")) == "along"
	for n: int in range(area.lines.size()):
		var line: float = area.lines[n]
		var k: int = area.keys[n] if n < area.keys.size() else n
		var shift: float = ValueHash.cell(k, seed, 3) * step
		for m: int in range(floori((area.span.x - shift) / fine) - s, ceili((area.span.y - shift) / fine) + s):
			var own: bool = posmod(m, s) == 0
			var at_along: float = (float(m) / s + 0.5) * step + shift + (ValueHash.cell(k, m, 5 + seed) - 0.5) * fine * jitter
			var p: Vector2 = area.across * line + area.along * at_along
			if not area.holds(p, ValueHash.cell(k, m, 8 + seed)):
				continue
			var start: float = 0.0
			if own:
				if ValueHash.cell(k, floori(float(m) / s), 7 + seed) > share:
					continue
			else:
				start = lerpf(starts.x, starts.y, ValueHash.cell(k, m, 6 + seed))
			var tall: float = _height(row, ValueHash.cell(m, k, 4 + seed))
			if not clear_allows(clear, p, tall):
				continue
			var yaw: float = atan2(-area.along.y, area.along.x) if along_yaw else ValueHash.cell(k, m, 9 + seed) * TAU_F
			out.append([p, yaw, tall, start, code, size_far])

## A fixed grid round `origin` (across, along), `step` apart at its own rank, the finest round(sqrt(count_far)) times as fine each way.
static func _grid(area: Area, clear: Array, row: Dictionary, count_far: float, code: int, size_far: float, seed: int, out: Array) -> void:
	var s: int = maxi(roundi(sqrt(count_far)), 1)
	var step: float = float(row.get("step", 1.0))
	var jitter: float = float(row.get("jitter", 0.0))
	var share: float = float(row.get("share", 1.0))
	var starts: Vector2 = row.get("starts", Vector2(0.05, 0.85))
	for k: int in range(-area.reach * s, area.reach * s):
		for m: int in range(-area.reach * s, area.reach * s):
			var own: bool = posmod(k, s) == 0 and posmod(m, s) == 0
			var p: Vector2 = area.across * (area.origin.x + (float(k) / s + 0.5) * step) + area.along * (area.origin.y + (float(m) / s + 0.5) * step)
			var u: float = h(p, seed + 11)
			p += (area.along * (h(p, seed + 12) - 0.5) + area.across * (h(p, seed + 13) - 0.5)) * step * jitter * 2.0
			if not area.holds(p, u):
				continue
			var start: float = 0.0
			if own:
				if u > share:
					continue
			else:
				start = lerpf(starts.x, starts.y, h(p, seed + 16))
			var tall: float = _height(row, h(p, seed + 15))
			if not clear_allows(clear, p, tall):
				continue
			out.append([p, h(p, seed + 14) * TAU_F, tall, start, code, size_far])

## Exactly `n` pieces where the area holds most strongly (ties by hash), `spacing` apart; near and far alike (start 0, class counted).
## Fewer only where the area has no room for them.
static func _counted(area: Area, clear: Array, row: Dictionary, n: int, seed: int) -> Array:
	var numbers: Dictionary = (row.get("dial", {}) as Dictionary).get(COUNT, {})
	var spacing: float = float(row.get("spacing", 3.0))
	var step: float = float(row.get("step", 1.0)) * 0.5
	var darts: Array = []
	var box: Rect2 = area.rect
	for i: int in range(floori(box.position.x / step), ceili(box.end.x / step)):
		for j: int in range(floori(box.position.y / step), ceili(box.end.y / step)):
			var p := Vector2((i + ValueHash.cell(i, j, 101 + seed)) * step, (j + ValueHash.cell(j, i, 211 + seed)) * step)
			if not box.has_point(p):
				continue
			var m: float = area.strength(p)
			if m >= area.keep or not area.mask.is_valid():
				darts.append([m, h(p, seed + 1), p])
	darts.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and float(a[1]) < float(b[1])))
	var out: Array = []
	var taken: Array[Vector2] = []
	for d: Array in darts:
		if out.size() >= n:
			break
		var p: Vector2 = d[2]
		var near_one: bool = false
		for q: Vector2 in taken:
			near_one = near_one or q.distance_to(p) < spacing
		var tall: float = _height(row, h(p, seed + 3))
		if near_one or not clear_allows(clear, p, tall):
			continue
		taken.append(p)
		out.append([p, h(p, seed + 4) * TAU_F, tall, 0.0, int(CODES[COUNT]), float(numbers.get("size_far", 1.0))])
	return out
