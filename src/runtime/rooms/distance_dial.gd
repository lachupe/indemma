class_name DistanceDial
extends RefCounted
## The distance dial (FEAT.294, docs/tasks/distance-dial/spec.md): every outdoor piece on it has a value t from 0 (near) to 1
## (far), t = max(t_dist, t_zoom), and a class that says how it reacts. t_dist follows the piece's distance from the figure
## (the shaders' `focus_point`), t_zoom the map camera's size (`dial_zoom`); DialFollow sends both, each frame. The numbers
## are data/render/distance_dial.json's (numbers()), handed to every function here; the shader side is distance_dial.gdshaderinc's
## dial_scale() and dial_vertex(), which read them as global uniforms; size_at(), drop_at() and lowered_at() are their CPU twins.
##
## A piece is on the dial through its MultiMesh's custom data (INSTANCE_CUSTOM, custom()): .r the t at which an extra rank
## starts to grow (0 for a room's own pieces), .g its class (0: off, the default of every batch and mesh without custom
## data), .b its class's size at t = 1, .a how high a hung piece's origin stands over the ground in its own units (0 for a
## piece standing on it; drop_at()), or for a LINE piece how high its origin stands over its pivot (lowered_at()). A room's ranks:
## DialRanks; the filler's: FillerRanks; a side's pieces: SideDial; the count drawn: DialFollow.

const FILE: String = "res://data/render/distance_dial.json"
## Where a map's catalogue keeps numbers other than the file's (use(): the tests, the capture console's #dial).
const TABLE: StringName = &"distance_dial"

## Classes (INSTANCE_CUSTOM.g); their names in the data file are NAMES.
const OFF: int = 0
## A wood's trees: shrink, and extra ranks fill in far away.
const TREE: int = 1
## Bushes, plants, ferns, reeds, tufts and flowers.
const UNDERGROWTH: int = 2
## A small stone (a rock piece reaching at most stone_most round).
const STONE: int = 3
## A bigger rock: a boulder, a crag, a tor. Shrinks, never multiplied: a room's rock stands in composed groups (FEAT.91).
const ROCK: int = 4
## A counted or meaningful piece (a stump, a fallen log, what the feature catalogue names): shrinks, never multiplied.
const PIECE: int = 5
## What stands on a line along a room's side (FEAT.296, SideDial: hedges, field walls, fences, rock lines, thickets): only gets
## lower, its length and depth kept; .a carries its pivot (lowered_at()). distance_dial.gdshaderinc's DIAL_LINE.
const LINE: int = 6
## What stands on a line along a side and is a growth or a heap (FEAT.296, SideDial: hedges, thickets, tussocks, rock lines): gets
## lower as LINE does and thinner across its side by the same size (thinned_at()), its length along the side kept; .r carries the
## side's across direction in the piece's own x-z plane (radians). distance_dial.gdshaderinc's DIAL_LINE_THIN.
const LINE_THIN: int = 7
## What the words count (FEAT.319): a stump, a fallen log, the cover's counted accents, the one tree a room is named for and the
## crowns hung from it. Never multiplied and never thinned (no extra ranks, always a near rank); it shrinks only down to its
## size_far, its floor, so a landmark stays one recognisable thing far off. One class, no numbers of its own per piece.
const COUNTED: int = 8
## A room's one striking thing among its props (FEAT.328, PiecePlacer.landmark_of(): a standing stone, a cairn, a statue, a ruin,
## a lone rock, a well): one at every t, shrinking only to its size_far, and never drawn under its `pixels` tall on screen
## (landmark_at()). A prop is a node, not a batch's piece: DialFollow draws it at its size each frame, never through custom().
const LANDMARK: int = 9
## A building seen from outside (FEAT.297, BuildingFront.dial_class(): a house, a hut, a chapel, a house model on its pad): its
## near size is the bake's row, and with t it shrinks to the trees' size_far (the class `follows` "tree", ADR 0215), never taller
## than near and never multiplied, about its door (BuildingFront.size_structure()), so the door stays where the room's ground
## meets it. Its t is measured to the nearest point of its near box (BuildingFront.structure_t()), with no hold. A node, as LANDMARK:
## DialFollow draws it at structure_at() each frame. Towers, gates, town miniatures and hobbit holes are not on it (they keep their size).
const STRUCTURE: int = 10
const NAMES: Dictionary[int, String] = {TREE: "tree", UNDERGROWTH: "undergrowth", STONE: "stone", ROCK: "rock", PIECE: "piece",
	LINE: "line", LINE_THIN: "line_thin", COUNTED: "counted", LANDMARK: "landmark", STRUCTURE: "structure"}

## The dial's numbers: those `catalogue` keeps (use()), else the file's, read once for the process (JsonFile.fixed(); read
## them, never write into them).
static func numbers(catalogue: MapCatalogue = null) -> Dictionary:
	if catalogue != null:
		var kept: Variant = catalogue.derived_get(TABLE, 0)
		if kept is Dictionary:
			return kept
	var shipped: Variant = JsonFile.fixed(FILE)
	return shipped if shipped is Dictionary else {"on": false}

## Draws `catalogue`'s rooms built from now on with `dial` (the file's form) instead of the file's: the tests, the tools.
static func use(catalogue: MapCatalogue, dial: Dictionary) -> void:
	catalogue.derived_set(TABLE, 0, dial)

## A copy of the file's numbers with `key` set to `value` (for use()).
static func with(key: String, value: Variant) -> Dictionary:
	var changed: Dictionary = numbers().duplicate(true)
	changed[key] = value
	return changed

## Whether anything is on the dial (the numbers' `on`).
static func on(dial: Dictionary) -> bool:
	return bool(dial.get("on", false))

## Whether the batches draw only the ranks that can show (`saving`, DialFollow).
static func saving(dial: Dictionary) -> bool:
	return bool(dial.get("saving", true))

## t_dist's ends: 0 within .x units of the figure, 1 from .y.
static func reach(dial: Dictionary) -> Vector2:
	var ends: Array = dial.get("distance", [16.0, 96.0])
	return Vector2(float(ends[0]), float(ends[1]))

static func grow(dial: Dictionary) -> float:
	return float(dial.get("grow", 0.15))

## The t the first and the last extra rank start to grow at.
static func starts(dial: Dictionary) -> Vector2:
	var ends: Array = dial.get("starts", [0.05, 0.85])
	return Vector2(float(ends[0]), float(ends[1]))

## The least start of an extra rank that may stand on a room's active area and its ways (FEAT.303): high enough that it has
## shrunk to nothing before the figure reaches the room (t is 0 within distance[0] of the figure).
static func area_start(dial: Dictionary) -> float:
	return float(dial.get("area_start", 0.3))

## A class's numbers ({} for OFF or one the numbers do not name).
static func class_numbers(dial: Dictionary, kind: int) -> Dictionary:
	return (dial.get("classes", {}) as Dictionary).get(NAMES.get(kind, ""), {})

## A class's size at t = 1 (1 for none). A class that `follows` another (the buildings follow the trees, ADR 0215: "They need to
## scale down about as the forests do") has no number of its own: it takes that class's, so the two can never drift.
static func size_far(dial: Dictionary, kind: int) -> float:
	var numbers: Dictionary = class_numbers(dial, kind)
	var follows: String = str(numbers.get("follows", ""))
	if not follows.is_empty():
		numbers = (dial.get("classes", {}) as Dictionary).get(follows, {})
	return float(numbers.get("size_far", 1.0))

## The quality tier whose budget row caps the counts (budget()): the numbers' own `tier` where they name one (the tests, the
## tools), else the Graphics dialog's small-prop detail (the laptop preset's is near).
static func tier_of(dial: Dictionary) -> String:
	return str(dial.get("tier", GraphicsSettings.live_prop_detail()))

## The budget row of `tier` (tier_of() where empty), {} for a tier the table does not name (FEAT.300).
static func budget(dial: Dictionary, tier: String = "") -> Dictionary:
	return (dial.get("budget", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, {})

## A class's cap in `tier`'s budget row for `key`, null where the row names none.
static func _capped(dial: Dictionary, kind: int, key: String, tier: String) -> Variant:
	return (budget(dial, tier).get(NAMES.get(kind, ""), {}) as Dictionary).get(key)

## How many of a class show far off for each of a room's own (1: never multiplied), at most `tier`'s budget allows.
static func count_far(dial: Dictionary, kind: int, tier: String = "") -> float:
	var own: float = maxf(float(class_numbers(dial, kind).get("count_far", 1.0)), 1.0)
	var cap: Variant = _capped(dial, kind, "count_far", tier)
	return own if cap == null else clampf(float(cap), 1.0, own)

## The most extra ranks of a class one room (or one band cell) carries, at most `tier`'s budget allows.
static func most_extra(dial: Dictionary, kind: int, tier: String = "") -> int:
	var own: int = int(class_numbers(dial, kind).get("most_extra", 60))
	var cap: Variant = _capped(dial, kind, "most_extra", tier)
	return own if cap == null else mini(int(cap), own)

## The forest band's cap on a mesh's extra ranks over its whole reach in `tier` (-1: none).
static func filler_extra(dial: Dictionary, tier: String = "") -> int:
	return int(budget(dial, tier).get("filler_extra", -1))

## How far from the figure (ground units) the words of label kind `kind` (LabelKinds) show in third person when the camera is
## seen at `size` (CameraRig.seen_size()) and the small-prop detail tier is `tier` (tier_of() where empty): the kind's base
## reach, scaled by the tier and by the zoom (size over the reference, held between the numbers' least and most). FEAT.316.
static func label_reach(dial: Dictionary, kind: StringName, size: float, tier: String = "") -> float:
	var labels: Dictionary = dial.get("labels", {})
	var base: float = float((labels.get("base", {}) as Dictionary).get(kind, INF))
	var zoom: Dictionary = labels.get("zoom", {})
	var factor: float = clampf(size / maxf(float(zoom.get("ref", 36.0)), 0.001), float(zoom.get("least", 0.25)), float(zoom.get("most", 12.0)))
	var by_tier: float = float((labels.get("tier", {}) as Dictionary).get(tier_of(dial) if tier.is_empty() else tier, 1.0))
	return base * by_tier * factor

## The share of a label's reach, at its far end, over which it shrinks out (the numbers' labels.fade).
static func label_fade(dial: Dictionary) -> float:
	return clampf(float((dial.get("labels", {}) as Dictionary).get("fade", 0.25)), 0.0, 1.0)

## The floor in pixels a CRITICAL thing (the figure, players, mobs, loot, corpses) is drawn no smaller than far off, on a
## figure's ruler (the numbers' hold.pixels; FEAT.299, ReadableSize).
static func hold_pixels(dial: Dictionary) -> float:
	return float((dial.get("hold", {}) as Dictionary).get("pixels", 0.0))

## The factor a CRITICAL thing is drawn at, at dial value `t`, where a figure of its true size stands `pixels` tall on screen
## (FEAT.299): 1 at t = 0 (near is true size); from there towards the factor that holds it at hold_pixels(), reached at t =
## hold.ramp; never under 1 (nothing is drawn smaller than it is) nor over hold.most. Off (1) where the dial is off.
static func held(dial: Dictionary, t: float, pixels: float) -> float:
	var hold: Dictionary = dial.get("hold", {})
	if not on(dial) or hold.is_empty() or t <= 0.0:
		return 1.0
	var most: float = maxf(float(hold.get("most", 12.0)), 1.0)
	var wanted: float = clampf(hold_pixels(dial) / maxf(pixels, 0.001), 1.0, most)
	var ramp: float = maxf(float(hold.get("ramp", 0.15)), 0.0001)
	return lerpf(1.0, wanted, smoothstep(0.0, ramp, t))

## The factor a LANDMARK is drawn at, at dial value `t`, where at its own size it stands `pixels` tall on screen (FEAT.328): 1 at
## t = 0 (near is its own size); it shrinks with t only to its size_far, and never below the factor that holds it at its class's
## `pixels`, reached over its class's `ramp` of t (slower than the held sizes', held(): a landmark a room or two off stays
## near its own size, one some five rooms off is held), at most its class's `most`. Off (1) where the dial is off.
static func landmark_at(dial: Dictionary, t: float, pixels: float) -> float:
	if not on(dial) or t <= 0.0:
		return 1.0
	var numbers: Dictionary = class_numbers(dial, LANDMARK)
	var wanted: float = minf(float(numbers.get("pixels", 0.0)) / maxf(pixels, 0.001), maxf(float(numbers.get("most", 1.0)), 1.0))
	var ramp: float = maxf(float(numbers.get("ramp", 1.0)), 0.0001)
	return maxf(lerpf(1.0, size_far(dial, LANDMARK), t), lerpf(1.0, wanted, smoothstep(0.0, ramp, t)))

## The factor a STRUCTURE is drawn at, at dial value `t` (FEAT.297): 1 at t = 0 (the bake's near size), linearly to its class's
## size_far at t = 1, never over 1 (never taller than near) nor under size_far. Off (1) where the dial is off.
static func structure_at(dial: Dictionary, t: float) -> float:
	if not on(dial) or t <= 0.0:
		return 1.0
	var far: float = clampf(size_far(dial, STRUCTURE), 0.0, 1.0)
	return clampf(lerpf(1.0, far, clampf(t, 0.0, 1.0)), far, 1.0)

## t_zoom for a map camera of `size` (0 in first person).
static func zoom_of(dial: Dictionary, size: float, first_person: bool) -> float:
	if first_person:
		return 0.0
	var ends: Array = dial.get("zoom", [40.0, 300.0])
	return clampf(log(maxf(size, 0.001) / float(ends[0])) / log(float(ends[1]) / float(ends[0])), 0.0, 1.0)

## t_dist for a piece `away` units (on the ground plane) from the figure.
static func t_of(dial: Dictionary, away: float) -> float:
	var ends: Vector2 = reach(dial)
	return clampf((away - ends.x) / maxf(ends.y - ends.x, 0.001), 0.0, 1.0)

## t for a piece standing at `point`, the figure at `focus`, t_zoom `zoom`.
static func t_at(dial: Dictionary, point: Vector3, focus: Vector3, zoom: float) -> float:
	return maxf(t_of(dial, Vector2(point.x - focus.x, point.z - focus.z).length()), zoom)

## The size factor of a piece carrying `custom_data` (custom()) at dial value `t`: the shader's dial_scale() on the CPU.
static func size_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	if custom_data.g < 0.5:
		return 1.0
	var size: float = lerpf(1.0, custom_data.b, t)
	if custom_data.r > 0.0 and not upright(custom_data):
		size *= smoothstep(custom_data.r, custom_data.r + grow(dial), t)
	return size

## The size factor at dial value `t` of a piece that thins out at `end` (a scattered or littered prop's spare, PiecePlacer.thinning(),
## FIX.754): whole under `end`, nothing from `end` + grow(), the extra ranks' growing in reversed (size_at()). INF never thins.
static func faded_at(dial: Dictionary, t: float, end: float) -> float:
	if not on(dial) or is_inf(end):
		return 1.0
	return 1.0 - smoothstep(end, end + grow(dial), t)

## How big a piece of class `kind` whose rank starts at `start` stands at `point` now, the figure at `focus` and the camera
## at t_zoom `zoom`: what the CPU asks of a piece on the dial (size_at() at t_at()).
static func size_now(dial: Dictionary, point: Vector3, kind: int, start: float, focus: Vector3, zoom: float) -> float:
	return size_at(dial, t_at(dial, point, focus, zoom), custom(dial, kind, start))

## The largest size a piece of class `kind` whose rank starts at `start` ever stands at: its footprint for the placing rules
## (a bound: the size at its start, before it has grown).
static func peak(dial: Dictionary, kind: int, start: float) -> float:
	return lerpf(1.0, size_far(dial, kind), start)

## How far a piece carrying `custom_data` comes down at dial value `t`, in its own units: a piece hung over the ground (a
## wood's crown, WoodCrowns) carries its height over the ground in .a and comes down with its size, so it stays over its
## trunk. The shader's vertex() on the CPU, as size_at() is dial_scale().
static func drop_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	return maxf(custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

## A hung piece's pivot across the ground (custom()'s `pivot`, its own x-z units) rides in its .r, which a hung piece never needs
## as a start: negative, -(1 + qx + PIVOT_SPAN * qz), each q the offset in 1 / PIVOT_STEP units shifted by PIVOT_SPAN / 2. Whole
## numbers under 2^24, so float32 holds them exactly. distance_dial.gdshaderinc's dial_pivot().
const PIVOT_STEP: float = 64.0
const PIVOT_SPAN: int = 2048

## The point a piece carrying `custom_data` is sized about, in its own units: a hung piece's (its .a over 0) the foot it hangs
## from -- the ground under its origin, or the foot of the trunk it is a crown of (custom()'s `pivot`) --, so trunk and crown are
## one piece sized together about the trunk's base; anything else's its origin. The shader's dial_pivot().
static func pivot_of(custom_data: Color) -> Vector3:
	if custom_data.a <= 0.0 or upright(custom_data):
		return Vector3.ZERO
	var across := Vector2.ZERO
	if custom_data.r < 0.0:
		var v: float = -custom_data.r - 1.0
		var qz: float = floorf(v / float(PIVOT_SPAN))
		across = (Vector2(v - qz * PIVOT_SPAN, qz) - Vector2.ONE * (PIVOT_SPAN * 0.5)) / PIVOT_STEP
	return Vector3(across.x, -custom_data.a, across.y)

## Where a point `vertex` (the piece's own units) of a piece carrying `custom_data` is drawn at dial value `t`, one not upright():
## sized about its pivot (pivot_of()). The shader's dial_vertex() on the CPU.
static func drawn_at(dial: Dictionary, t: float, custom_data: Color, vertex: Vector3) -> Vector3:
	var pivot: Vector3 = pivot_of(custom_data)
	return pivot + (vertex - pivot) * size_at(dial, t, custom_data)

## Whether a piece carrying `custom_data` stands on a side's line (class LINE or LINE_THIN): it gets lower, never shorter along
## its side, and never grows in (its .r is no start). The shader's dial_upright().
static func upright(custom_data: Color) -> bool:
	return absf(custom_data.g - LINE) < 0.5 or absf(custom_data.g - LINE_THIN) < 0.5

## How much a piece carrying `custom_data` is drawn across (along the ground) at dial value `t`: its size, or 1 for one standing on
## a side's line (upright()), whose length along its side never changes (a LINE_THIN one's depth across it: thinned_at()).
static func spread_at(dial: Dictionary, t: float, custom_data: Color) -> float:
	return 1.0 if upright(custom_data) else size_at(dial, t, custom_data)

## Where a point `y` units over its origin (the piece's own units) of an upright() piece carrying `custom_data` is drawn at dial
## value `t`: over its pivot (.a units under the origin: the land under it) it comes down towards the pivot by the size, under it
## it stays. The shader's dial_vertex() on the CPU.
static func lowered_at(dial: Dictionary, t: float, custom_data: Color, y: float) -> float:
	return y - maxf(y + custom_data.a, 0.0) * (1.0 - size_at(dial, t, custom_data))

## Where a point `xz` (the piece's own x-z plane, from its origin) of a piece carrying `custom_data` is drawn across the ground at
## dial value `t`, an upright() one's: a LINE_THIN piece's comes in towards its middle across its side (.r) by the size, along it
## it stays; a LINE piece's stays. The shader's dial_vertex() on the CPU.
static func thinned_at(dial: Dictionary, t: float, custom_data: Color, xz: Vector2) -> Vector2:
	if absf(custom_data.g - LINE_THIN) >= 0.5:
		return xz
	var across := Vector2(cos(custom_data.r), sin(custom_data.r))
	return xz - across * xz.dot(across) * (1.0 - size_at(dial, t, custom_data))

## The .a of a piece that stands in for a room's own wood beyond the detail window (MapFiller's trees on a room's cell): at
## nothing inside the window's square (`dial_window`, DialFollow), on the dial outside it.
const BEYOND: float = -1.0

## Whether a piece carrying `custom_data` at `point` (the world's ground plane) is hidden by the detail window's square
## `window` (x, z: its least corner; its size): the shader's dial_window test on the CPU.
static func hidden_by_window(window: Rect2, point: Vector3, custom_data: Color) -> bool:
	return custom_data.g >= 0.5 and custom_data.a < 0.0 and not upright(custom_data) and point.x > window.position.x and point.x < window.end.x \
		and point.z > window.position.y and point.z < window.end.y

## The custom data a piece carries; `lift`: how high it hangs over the ground in its own units (drop_at()), or BEYOND; for a LINE
## piece how high its origin stands over its pivot (lowered_at()). `pivot`: for a hung piece (lift over 0, start 0) the offset
## across the ground, in its own x-z units, of the foot it hangs from (pivot_of()), within PIVOT_SPAN / PIVOT_STEP / 2.
static func custom(dial: Dictionary, kind: int, start: float, lift: float = 0.0, pivot: Vector2 = Vector2.ZERO) -> Color:
	if kind == OFF:
		return Color(start, 0.0, 1.0, 0.0)
	var r: float = start
	var half: int = PIVOT_SPAN >> 1
	var q := Vector2i(clampi(roundi(pivot.x * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1), clampi(roundi(pivot.y * PIVOT_STEP) + half, 0, PIVOT_SPAN - 1))
	if lift > 0.0 and q != Vector2i(half, half):
		r = -float(1 + q.x + PIVOT_SPAN * q.y)
	return Color(r, float(kind), size_far(dial, kind), lift)
