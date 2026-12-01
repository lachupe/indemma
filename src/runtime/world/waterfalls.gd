extends WindowHook

# The waterfalls (TODO Y.15; archive: readings-proposals/the-rest.md (git tag docs-archive-2026-10-21), rank 5 item 2): a falling sheet of water and a little
# spray at its foot, where a room's overlay gives it a `waterfall` (data/overlays/readings_water.json, written by
# tools/readings_water.py from the readings' quoted waterfall rows) and the drawn ground really drops there.
#
# Where: the entry's `partner` says between which two rooms the water falls -- "across" its `side` (the room its exit
# that way leads to, or the layout's room beside it), or "down" / "up" to the room its down or up exit leads to,
# stacked under or over it, at its `side`. A side "" is tried all round, and the side of the largest drop to water
# wins. The drop is the drawn ground's (GroundField.surface()): across a side, the two rooms' floors read from RUN
# inside the one to RUN inside the other (the floors ease into each other, so a step between rooms is drawn as a slope
# over the side, or a drawn cliff's face), and the higher end is the top; between storeys, straight down at the side.
# No waterfall where it drops less than MIN_DROP (a weir is not drawn), where the words say the room is the top and its
# ground is the lower (or the reverse), where neither room is water (nor both read as waterfalls), or where the partner
# is not drawn just across the side (or over or under it). A fall two rooms'
# entries both name (a top and its foot both read) is drawn once.
#
# The look (the muted Tolkien look; nothing natural on a straight line): a sheet a stream's or a river's width, not the
# whole side, lying just over the drawn ground's line (a cascade down a slope, a curtain down a cliff's face; between
# storeys hanging straight down, arcing out a little from the lip) and widening as it falls; its two edges and its lip wander by a hash of
# where it stands, and its shader (shaders/waterfall.gdshader) tears the edges with noise running down the fall, darker
# water with streaks of muted white, lit so that it darkens at night. At its foot the crash (WaterCrash,
# shaders/water_crash.gdshader): a foam ring on the water and puffs of spray as large as the drop and width ask, one mesh.
#
# Hand entries (data/overlays/readings.json, which wins over the generated layer) may say more, for single places only:
# `corner`, the side next to `side` that names the corner two rooms meet at, for a fall across that corner to the room
# on the diagonal (the Stair Falls, Top of the Stairfalls 116235 down to Base of Stairfalls 14975); and `behind`:
# "opening", a curtain falling clear of the rock with a dark opening in the face behind it, the only hint of a hidden
# place entered through the fall (the Falls of the Glanduin, 12354 down to 12353, MAPEDIT.25).
#
# The cost: built only for the window's rooms, again only when they change (stale(), as MazeMist): a step whose window
# has the same waterfall rooms is no change, and a fall measured as it was keeps its node (perf-quick, 2026-10-09: the
# whole set was made again at nearly every step, about 28 ms on the ThinkPad), and a room is measured again only when a
# view it read is built or freed (placed(); 2026-10-21: while rooms streamed in near the falls every new view measured
# them all again, 0.2 to 1.3 s a frame); each fall a node of
# its own, so the renderer culls it by its bounds, and cut off past SHEET_REACH (the sheet) and SPRAY_REACH (the spray);
# at most MOST_FALLS in the window, the spray on the MOST_SPRAYS nearest the window's room, each WaterCrash.PUFFS_MOST puffs at
# the most. Hidden in the whole-map view with the rooms (MapWindow.details_shown). Discovery mode: both rooms of a fall
# must have been entered.
#
# Wire what's read, package 5 (the user, 2026-10-04, TODO Y.15): "yes to falls in the stream's channel beside the 27
# land rooms" -- where neither room is water, the fall is drawn where a stream's channel is painted at the side
# (channel_of(): water waded or swum in either room's ground along the side), a creek's width, in a stream's colour;
# else between the stream's own two rooms beside them across the same side (stream_beside()); none where neither is. "Yes to falls between storeys (the sheet hangs into the storey that isn't
# drawn)" -- a fall to a room of another storey that the window does not draw hangs a storey (Grid.LEVEL_HEIGHT) down
# from the lip, or falls a storey from above onto the room, with spray only where its foot is drawn. The cliff step
# under each fall changes the land, so it is the world bake's (TODO, package 6), not this node's.
#
# No class_name: MapWindow preloads it, as it does the maze mist.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const SHADER: Shader = preload("res://src/runtime/world/shaders/waterfall.gdshader")
const CRASH_SHADER: Shader = preload("res://src/runtime/world/shaders/water_crash.gdshader")

## The least drop drawn, in units (a figure stands about 3.9 tall, a storey is Grid.LEVEL_HEIGHT 4.6): under it the
## water runs on over a step, which the floor's own shader already draws as running water.
const MIN_DROP: float = 1.2
## How far inside each room its ground is read, from the side, in units at full size: off the side itself, where the
## two floors meet and either may be found (a fall between storeys).
const INSET: float = 1.1
## How far either side of the side the drawn ground is followed (a fall across a side), and how far over it the sheet
## lies: the floors of two rooms at different heights ease into each other over the side, so the drop is a slope a few
## units long (or a drawn cliff's face) and the water runs down it as a cascade.
const RUN: float = 4.0
const LIFT: float = 0.15
## Past RUN, the foot's drawn ground is followed on while it still falls steeply to a pool further in (measure()): at most
## FOOT_REACH further, until it rises FOOT_RISE over the lowest found; the water lands at the first point within FOOT_FLAT
## of the lowest, where that is FOOT_LOWER or more under RUN's end and the way there falls FOOT_SLOPE or steeper (a river
## sloping on downstream is no fall).
const FOOT_REACH: float = 6.0
const FOOT_RISE: float = 0.3
const FOOT_FLAT: float = 0.15
const FOOT_LOWER: float = 0.5
const FOOT_SLOPE: float = 0.3
## How wide the sheet is, by the top room's water: a river's channel, a stream's, a creek's on land. At most
## SIDE_SHARE of the side.
const WIDTH: Dictionary = {"WATER": 6.4, "RAPIDS": 5.6, "UNDERWATER": 5.0, "SHALLOW": 4.2}
const WIDTH_LAND: float = 2.6
const SIDE_SHARE: float = 0.8
## How far out the water arcs from the lip at the foot, in units (and a little more for a long fall), how much wider the
## sheet is at its foot than at its lip, and how far its edges wander, as a share of its half width.
const PUSH: float = 0.8
const PUSH_PER_DROP: float = 0.06
const SPREAD: float = 0.25
const RAGGED: float = 0.22
## How far the lip's middle bows out over the edge, and how far under the foot's ground the sheet goes on.
const BOW: float = 0.35
const SINK: float = 0.4
## A curtain falling clear of the rock (`behind`: "opening"): how much of the top's ground it lies over before the edge,
## how far its lip's points wander in and out over the edge, and how much later the fade in over the lip begins at
## some columns than at others (sheet_mesh()).
const FLAT_RUN: float = 0.4
const LIP_WANDER: float = 0.45
const LIP_TEAR: float = 0.7
## The sheet's rows down (the ground's profile is read at each) and columns across.
const ROWS: int = 12
const COLUMNS: int = 6
## The water's colour from the room's tint, as terrain_body darkens deep water.
const DEEP := Color(0.5, 0.58, 0.61)
## How far away the sheet and the spray are still drawn, in world units (FireView's flame 110, its smoke 60).
const SHEET_REACH: float = 140.0
const SPRAY_REACH: float = 60.0
## The most falls built in the window, and the most with their crash.
const MOST_FALLS: int = 16
const MOST_SPRAYS: int = 8
## The sides' outward normals in a room's own frame, in Grid.SIDES order (west, north, east, south), as MazeMist's.
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
## The partners' exits, by the entry's partner.
const VERTICAL: Dictionary = {"down": "down", "up": "up"}
## A stream's water on land (a fall in a stream's channel between two rooms of land): muted grey-blue, as the water's
## ground colour of a creek would tint it (multiplied by DEEP in sheet_mesh()).
const STREAM_TINT := Color(0.78, 0.86, 0.9)
## How many points along the side are looked at for a stream's channel (channel_of()), either side of its middle.
const CHANNEL_STEPS: int = 7
## The opening behind a curtain (a hand's `behind`, opening_mesh(); its dark OpeningDark's): the most it stands over the foot's water,
## its share of the drop and its half width over its height (a cave mouth standing upright, taller than wide: a low wide
## arch read as a dark hump through the curtain, the user 2026-10-25), and how far off the face it stands, towards the
## foot, in units at full size.
const OPENING_HIGH: float = 3.2
const OPENING_SHARE: float = 0.8
const OPENING_ASPECT: float = 0.38
const OPENING_OFF: float = 0.12
## The rock face behind a curtain of the reaches (face_mesh()): no drawn cliff stands there, so the opening stands in this
## wall of rock, FACE_WIDTH of the curtain's width (its sides behind the curtain), FACE_BACK behind the opening, from the foot's water to under the lip.
const FACE := Color(0.54, 0.51, 0.46)
const FACE_WIDTH: float = 0.9
const FACE_BACK: float = 0.06
## How far behind the lip's line of a fall of the reaches its opening stands (the curtain leans out from the lip in front of it).
const REACH_BEHIND: float = 0.3

var shown: bool = true
## What the last build drew: each fall {"rooms" (the rooms whose entries name it), "top", "foot", "side" (Grid.SIDES
## of the room it hangs at), "lip" (its middle at the top's ground), "out" (from the top towards the foot), "drop",
## "width", "node"}.
var falls: Array[Dictionary] = []
## Why the window's waterfall rooms drew none at the build, by room id, and the count of each reason.
var skipped: Dictionary[String, String] = {}
var build_count: int = 0
## How many of the window's waterfall rooms the last build measured afresh (the rest were placed as before: _placed).
var measured_count: int = 0

## What the falls were built for (compare MazeMist.stale()).
var _seen := WindowSeen.new()
## The window's rooms with a waterfall entry at the build (a step that keeps them is no change, unless more falls stood
## than have spray: then which are nearest matters).
var _fall_rooms: Array[String] = []
var _desired_seen: Array[String] = []
var _built: int = -1
## The window's rooms with a waterfall, and every room they might fall to, at the build.
var _rooms: Array[String] = []
var _partners: Array[String] = []
## Every room's waterfall entry, read once for the map and overlay.
var _entries: Dictionary[String, Dictionary] = {}
## What place() gave each room, by id, while the map, overlay, layout, frame, origin and discovery stay as they were:
## {"fall" (its result), "reads" (the rooms it read besides its own), "seen" (the instance ids of those rooms' views and
## its own, 0 for none)}. A room is measured again only when one of those views is built or freed: while the window
## streams rooms in, each new view made every fall be measured again (1.1 to 1.3 s a frame near the falls, 2026-10-21).
var _placed: Dictionary[String, Dictionary] = {}
## The rooms the place() under way has read besides its own (read()).
var _reads: Array[String] = []

func _init() -> void:
	name = "Waterfalls"

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"waterfalls")
	process_frame_work()
	FrameBudget.end()

func process_frame_work() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		rebuild()
	visible = shown and window.details_shown

## Every room's `waterfall` entry, from the overlay's own room entries, by id: rooms not on the map left out.
static func entries_of(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if map == null or overlay == null:
		return found
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and (entry as Dictionary).get("waterfall") is Dictionary and map.rooms.has(str(id)):
			found[str(id)] = (entry as Dictionary)["waterfall"]
	return found

static func is_water(map: MapCatalogue, id: String) -> bool:
	return map.rooms.has(id) and map.field(id, "terrain", "FIELD") in RoomWays.WATER_TERRAINS

## Whether the window has changed since the falls were built: another map, overlay, layout, frame or origin, what was
## discovered, other rooms, or another of the rooms they need built in detail.
func stale(window: MapWindow) -> bool:
	if _seen.differs(window):
		return true
	if not is_same(window.desired, _desired_seen):
		_desired_seen = window.desired
		if fall_rooms_of(window.desired) != _fall_rooms or falls.size() > MOST_SPRAYS:
			return true
	return built_count(window) != _built

## The rooms of `desired` with a waterfall entry, in its order.
func fall_rooms_of(desired: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for id: String in desired:
		if _entries.has(id):
			found.append(id)
	return found

func built_count(window: MapWindow) -> int:
	var count: int = 0
	for id: String in _rooms:
		if window.views.has(id):
			count += 1
	for id: String in _partners:
		if window.views.has(id):
			count += 1
	return count

## Builds the falls of the window's rooms as the window stands now.
func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_entries = entries_of(window.catalogue, window.overlay)
	if _seen.differs(window):
		_placed.clear()
	_seen.take(window)
	var policy: DiscoveryPolicy = window.catalogue.discovery
	_desired_seen = window.desired
	_fall_rooms = fall_rooms_of(window.desired)
	# The nodes of the last build, by what they draw (shape_key()): a fall measured the same again keeps its node.
	var kept: Dictionary[String, Node3D] = {}
	for fall: Dictionary in falls:
		var node: Node3D = fall.get("node")
		if is_instance_valid(node):
			kept[shape_key(fall, node.has_node("Spray"))] = node
	falls.clear()
	skipped.clear()
	_rooms.clear()
	_partners.clear()
	for id: String in window.desired:
		if _entries.has(id):
			_rooms.append(id)
	var field := FigureWalk.over_rooms(window)
	var by_pair: Dictionary[String, Dictionary] = {}
	var found: Array[Dictionary] = []
	measured_count = 0
	for id: String in _rooms:
		if not policy.mapped(id):
			skipped[id] = "not entered"
			continue
		var fall: Dictionary = placed(window, field, id)
		if fall.has("why"):
			skipped[id] = str(fall["why"])
			continue
		var pair: String = "%s|%s" % [fall["top"], fall["foot"]]
		if by_pair.has(pair):
			(by_pair[pair]["rooms"] as Array).append(id)
			# A hand's opening behind the water, from whichever of the two entries says it.
			if fall.has("behind"):
				by_pair[pair]["behind"] = fall["behind"]
			continue
		fall["rooms"] = [id]
		by_pair[pair] = fall
		found.append(fall)
	# The nearest the window's room first, up to MOST_FALLS; the spray on the nearest MOST_SPRAYS.
	var here: Vector3 = window.center(window.current) if window.catalogue.rooms.has(window.current) else Vector3.ZERO
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["lip"] as Vector3).distance_squared_to(here) < (b["lip"] as Vector3).distance_squared_to(here))
	for k: int in range(found.size()):
		if k >= MOST_FALLS:
			for id: String in found[k]["rooms"]:
				skipped[id] = "past the most falls built"
			continue
		var fall: Dictionary = found[k]
		var sprays: bool = k < MOST_SPRAYS and not bool(fall.get("foot_unseen", false))
		var key: String = shape_key(fall, sprays)
		if kept.has(key):
			fall["node"] = kept[key]
			kept.erase(key)
		else:
			fall["node"] = draw_fall(window, fall, sprays)
		falls.append(fall)
	for node: Node3D in kept.values():
		node.queue_free()
	_built = built_count(window)
	build_count += 1

## What a fall's node draws: its rooms, side, line, width, tint and whether it has spray. Two builds that give the same
## key draw the same node.
static func shape_key(fall: Dictionary, spray: bool) -> String:
	return var_to_str([fall["top"], fall["foot"], fall["side"], fall["profile"], fall["width"], fall["scale"],
		fall.get("hanging", false), fall["tint"], spray, fall.get("behind", ""), fall.get("reaches", false)])

## place() for room `id`, or what it gave the last time while the views it read are the same (_placed). The rooms it
## read stay among the partners, so a view built or freed there makes the falls stale (built_count()).
func placed(window: MapWindow, field: GroundField, id: String) -> Dictionary:
	var before: Dictionary = _placed.get(id, {})
	if not before.is_empty() and views_seen(window, id, before["reads"]) == before["seen"]:
		for room: String in before["reads"]:
			if not room in _partners:
				_partners.append(room)
		return (before["fall"] as Dictionary).duplicate()
	_reads = []
	var fall: Dictionary = place(window, field, id, _entries[id])
	measured_count += 1
	_placed[id] = {"fall": fall.duplicate(), "reads": _reads, "seen": views_seen(window, id, _reads)}
	return fall

## The instance ids of the views of room `id` and of `reads`, in that order, 0 for a room not built.
static func views_seen(window: MapWindow, id: String, reads: Array[String]) -> PackedInt64Array:
	var seen := PackedInt64Array()
	for room: String in [id] + reads:
		var view: Variant = window.views.get(room)
		seen.append((view as Object).get_instance_id() if is_instance_valid(view) else 0)
	return seen

## Notes that the place() under way reads room `room`: a partner of the falls, and one of the views its result rests on.
func read(room: String) -> void:
	if not room in _reads:
		_reads.append(room)
	if not room in _partners:
		_partners.append(room)

## Where a room's waterfall falls as the window draws it: {"top", "foot", "side", "lip", "out", "drop", "width"}, or
## {"why"} when there is none to draw.
func place(window: MapWindow, field: GroundField, id: String, entry: Dictionary) -> Dictionary:
	var partner: String = str(entry.get("partner", "across"))
	var role: String = str(entry.get("role", ""))
	var named: int = Grid.SIDES.find(str(entry.get("side", "")))
	# A hand's fall across the corner of `side` and `corner` (OverlaySchema: an `across` partner and a side).
	var corner: int = Grid.SIDES.find(str(entry.get("corner", ""))) if partner == "across" and named >= 0 else -1
	var sides: Array[int] = [0, 1, 2, 3]
	if named >= 0:
		sides = [named]
	if partner != "across" and named < 0:
		return {"why": "a fall between storeys with no side"}
	var best: Dictionary = {}
	var why: String = "no room across the side drawn"
	for side: int in sides:
		var candidates: Array[String] = []
		if corner >= 0:
			var layout: MapLayout = window.catalogue.layout
			for other: Variant in layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Grid.OFFSETS[side] + Grid.OFFSETS[corner]):
				if not str(other) in candidates:
					candidates.append(str(other))
		elif partner == "across":
			for other: String in window.catalogue.known_targets(id, Grid.SIDES[side]):
				if not other in candidates:
					candidates.append(other)
			for other: Variant in window.catalogue.layout.beside(id, side):
				if not str(other) in candidates:
					candidates.append(str(other))
		else:
			candidates.assign(window.catalogue.known_targets(id, str(VERTICAL[partner])))
		for other: String in candidates:
			if other == id or not window.catalogue.rooms.has(other):
				continue
			read(other)
			var measured: Dictionary = measure(window, field, id, other, side, partner, hand_shift(entry, side), corner,
				str(entry.get("behind", "")) == "opening")
			if measured.has("why"):
				why = str(measured["why"])
				continue
			var top_is_here: bool = str(measured["top"]) == id
			if (role == "top" and not top_is_here) or (role == "foot" and top_is_here):
				why = "the ground rises where the words say it falls"
				continue
			if not is_water(window.catalogue, id) and not is_water(window.catalogue, other) and not _entries.has(other):
				# Two rooms of land: the fall stands in the stream's channel at the side, where one is drawn in their
				# ground; else in the stream beside them, between its two rooms across the same side (stream_beside()).
				var channel: float = channel_of(window, field, id, other, side)
				if is_nan(channel):
					var stream: Array[String] = stream_beside(window, id, other, side)
					if stream.is_empty():
						why = "neither room is water, and no stream's channel is drawn at the side"
						continue
					# Read before it is measured: a stream room not built yet makes the falls stale once it is.
					for room: String in stream:
						read(room)
					measured = measure(window, field, stream[0], stream[1], side, partner)
					if measured.has("why"):
						why = str(measured["why"])
						continue
					if (role == "top" and str(measured["top"]) != stream[0]) or (role == "foot" and str(measured["top"]) == stream[0]):
						why = "the ground rises where the words say it falls"
						continue
					measured["stream"] = stream
					if float(measured["drop"]) >= MIN_DROP and (best.is_empty() or float(measured["drop"]) > float(best["drop"])):
						best = measured
					elif float(measured["drop"]) < MIN_DROP:
						why = "a drop of %.2f, under MIN_DROP" % float(measured["drop"])
					continue
				measured = measure(window, field, id, other, side, partner, channel)
				if measured.has("why"):
					why = str(measured["why"])
					continue
				if (role == "top" and str(measured["top"]) != id) or (role == "foot" and str(measured["top"]) == id):
					why = "the ground rises where the words say it falls"
					continue
				measured["land"] = true
				measured["tint"] = STREAM_TINT
			if float(measured["drop"]) < MIN_DROP:
				why = "a drop of %.2f, under MIN_DROP" % float(measured["drop"])
				continue
			if best.is_empty() or float(measured["drop"]) > float(best["drop"]):
				best = measured
	if best.is_empty():
		return {"why": why}
	if str(entry.get("behind", "")) == "opening" and not bool(best.get("hanging", false)):
		best["behind"] = "opening"
	# A hand's massive fall (`width`, the 16477 Dimrill Stair's water wall, the user: "some massive waterfall place"): its sheet that wide,
	# most of the side at the most (the rest the way up beside it: GroundWays.plan()'s `fall_aside`).
	if entry.has("width") and not bool(best.get("hanging", false)):
		best["width"] = minf(float(entry["width"]) * float(best.get("scale", 1.0)), Grid.SIZE * float(best.get("scale", 1.0)) * HAND_SIDE_MOST)
	return best

## How much of a side a hand's wide fall takes at the most.
const HAND_SIDE_MOST: float = 0.8

## A hand entry's `along` (where its fall's middle stands on the side, -0.5 the side's west or south end to 0.5 its east or north end)
## as measure()'s `shift` along `side`, in room units (its tangent runs east along a north side, west along a south one, south along
## an east side, north along a west one). 0 where it says none.
static func hand_shift(entry: Dictionary, side: int) -> float:
	if not entry.has("along"):
		return 0.0
	var toward_east_or_north: float = 1.0 if side == 0 or side == 1 else -1.0
	return float(entry["along"]) * Grid.SIZE * toward_east_or_north

## Whether the bake's water has a step between the reaches of two rooms (water.json `steps`): WaterReaches draws the fall there. Two
## rooms of water whose water does not meet (a way up or down between two pools side by side, 16477 under 16476, with land between
## their water points) have none, and their fall is this node's.
static func reaches_step(surface: WorldSurfaceScript, a: String, b: String) -> bool:
	return not step_between(surface, a, b).is_empty()

## The bake's step between the reaches of two rooms (water.json `steps`), or {} for none.
static func step_between(surface: WorldSurfaceScript, a: String, b: String) -> Dictionary:
	if surface == null:
		return {}
	var ra: int = int(surface.water_rooms.get(a, 0))
	var rb: int = int(surface.water_rooms.get(b, 0))
	if ra <= 0 or rb <= 0:
		return {}
	for step: Variant in surface.water_steps:
		var u: int = int((step as Dictionary).get("upper", 0))
		var l: int = int((step as Dictionary).get("lower", 0))
		if (u == ra and l == rb) or (u == rb and l == ra):
			return step
	return {}

## The middle of a step's lip in the scene (x east, z south: WaterReaches.point_scene() of its points, the window's `origin` the
## frame's) and its way there (level, unit; the bake's `way`, east and north), as [middle, way]; [] where it has no lip or way.
static func lip_of(surface: WorldSurfaceScript, step: Dictionary, origin: Vector3i) -> Array:
	var lip: Array = step.get("lip", [])
	var way: Array = step.get("way", [])
	if lip.is_empty() or way.size() != 2:
		return []
	var middle := Vector2.ZERO
	for p: Variant in lip:
		var cell := Vector2(float(surface.west) - 0.5 + (float(p[0]) + 0.5) / 8.0, float(surface.north) + 0.5 - (float(p[1]) + 0.5) / 8.0)
		middle += Vector2((cell.x - origin.x) * Grid.SIZE, -(cell.y - origin.y) * Grid.SIZE)
	middle /= lip.size()
	var out := Vector3(float(way[0]), 0.0, -float(way[1]))
	if out.length() < 0.01:
		return []
	return [Vector3(middle.x, 0.0, middle.y), out.normalized()]

## The drawn drop between room `id` and `other` at `id`'s side `side`, and the line the water takes down it: across the
## side, the drawn ground of both rooms from RUN inside the one to RUN inside the other (the floors ease into each
## other, so a step between rooms is a slope over the side, or the face of a drawn cliff), the drop the difference of
## its two ends; or (`partner` "down" / "up") between the storeys, straight down at the side. {"why"} where either floor
## is not drawn there or `other` does not stand across the side (or over or under it).
func measure(window: MapWindow, field: GroundField, id: String, other: String, side: int, partner: String,
		shift: float = 0.0, corner: int = -1, opening: bool = false) -> Dictionary:
	# A room of another storey the window does not draw (the world draws one storey at a time): a fall between storeys
	# hangs into it (unseen()).
	var unseen: bool = partner != "across" and not window.views.has(other)
	if not window.views.has(id) or not (window.views.has(other) or unseen):
		return {"why": "not built in detail"}
	# Two rooms of water whose water is the bake's reaches: the step between them is the bake's, and WaterReaches draws its fall from the
	# reaches' levels (water.json's steps), hanging from the upper reach's lip; a sheet stretched over the drawn ground here was the V.
	var views: Dictionary = window.views
	var reaches: bool = false
	var reach_lip := Vector3(NAN, NAN, NAN)
	var reach_out := Vector3.ZERO
	if (views.get(id) as MapRoomView).surfaced and (unseen or (views.get(other) as MapRoomView).surfaced) \
			and is_water(window.catalogue, id) and is_water(window.catalogue, other) \
			and (unseen or reaches_step(window.catalogue.layout.ground.surface, id, other)):
		# A hand's opening behind it (`behind`: "opening", the Falls of the Glanduin, MAPEDIT.25: "some dark opening behind the
		# waterfall"): measured on, its opening alone drawn here (draw_fall(): "reaches"), the curtain and its crash the reaches'.
		if not opening:
			return {"why": "a step of the reaches"}
		reaches = true
		var surface: WorldSurfaceScript = window.catalogue.layout.ground.surface
		var lip: Array = lip_of(surface, step_between(surface, id, other), window.origin) if not unseen else []
		if not lip.is_empty():
			reach_lip = window.to_local(lip[0] as Vector3)
			reach_out = lip[1]
	var policy: DiscoveryPolicy = window.catalogue.discovery
	if not policy.mapped(other):
		return {"why": "the room it falls to not entered"}
	var placed: Transform3D = window.placement(id)
	var normal: Vector3 = NORMALS[side]
	var half: float = Grid.SIZE * 0.5
	var along := Vector3(-normal.z, 0.0, normal.x)
	# `shift` along the side from its middle, in the room's own units (a stream's channel: channel_of()).
	var middle: Vector3 = placed * (normal * half + along * shift)
	var side_length: float = (placed * (normal * half + along * half) - placed * (normal * half - along * half)).length()
	var out: Vector3 = placed.basis * normal
	if corner >= 0:
		# Across the corner (a hand's `corner`): from the corner point out along the diagonal.
		middle = placed * ((normal + NORMALS[corner]) * half)
		out = placed.basis * (normal + NORMALS[corner]).normalized()
	out.y = 0.0
	if out.length() < 0.001:
		return {"why": "a room with no extent"}
	out = out.normalized()
	var scale: float = window.drawn_scale(id)
	var run: float = RUN * scale
	var section := PackedVector3Array()
	if partner == "across":
		if not stands_on(window, other, middle + out * run):
			return {"why": "the room it falls to is not drawn across the side"}
		for row: int in range(ROWS + 1):
			var s: float = lerpf(-run, run, float(row) / ROWS)
			var point: Vector3 = middle + out * s
			# On the side itself either floor may be found: the one the line comes from.
			var room: String = id if s <= 0.0 else other
			var y: float = ground_y(window, field, room, point)
			if is_nan(y) and is_zero_approx(s):
				y = ground_y(window, field, other, point)
			# The corner itself may be another room's, of the two on the other diagonal: the line steps over it.
			if is_nan(y) and is_zero_approx(s) and corner >= 0:
				continue
			if is_nan(y):
				return {"why": "no drawn ground found"}
			section.append(Vector3(point.x, y, point.z))
	else:
		var inside: Vector3 = middle - out * INSET * scale
		if not stands_on(window, other, inside):
			return {"why": "the room it falls to is not drawn over or under it"}
		var here_y: float = ground_y(window, field, id, inside)
		# Into a storey not drawn: a storey's height down, or up, from the room's own ground (Y.15, the user: "the sheet
		# hangs into the storey that isn't drawn").
		var there_y: float = ground_y(window, field, other, inside) if not unseen \
			else here_y + (-1.0 if partner == "down" else 1.0) * Grid.LEVEL_HEIGHT * scale
		if is_nan(here_y) or is_nan(there_y):
			return {"why": "no drawn ground found"}
		section.append(Vector3(middle.x, here_y, middle.z))
		section.append(Vector3(middle.x, there_y, middle.z))
	var top_is_here: bool = section[0].y >= section[section.size() - 1].y
	if not top_is_here:
		section.reverse()
	# The foot's ground may go on falling past RUN to a pool further in (The Dimrill Stair 16477: the sheet stopped some 4
	# over its pool, the user 2026-10-25: "the water does not land all the way down, but stays about 1 room higher").
	if partner == "across":
		section.append_array(foot_beyond(window, field, other if top_is_here else id, section, out if top_is_here else -out,
			run * 2.0 / ROWS, scale))
	var width_of: String = id if top_is_here else other
	var terrain: String = str(window.catalogue.field(width_of, "terrain", "FIELD"))
	var width: float = minf(float(WIDTH.get(terrain, WIDTH_LAND)) * scale, side_length * SIDE_SHARE)
	return {"top": id if top_is_here else other, "foot": other if top_is_here else id, "side": side, "lip": section[0],
		"out": out if top_is_here else -out, "drop": section[0].y - section[section.size() - 1].y, "width": width,
		"scale": scale, "profile": section, "hanging": partner != "across", "reaches": reaches,
		"reach_lip": reach_lip, "reach_out": reach_out,
		# The foot in a storey not drawn: no spray there (rebuild()).
		"foot_unseen": unseen and top_is_here, "unseen": unseen,
		"tint": GroundEdges.ground_colour(window.catalogue, window.overlay, id if is_water(window.catalogue, id) else other)}

## The points of room `foot`'s drawn ground past the profile's end, `down` from it `step` apart, down to where the water
## lands (FOOT_REACH ... FOOT_SLOPE), or none where the ground there does not fall on to a pool.
func foot_beyond(window: MapWindow, field: GroundField, foot: String, section: PackedVector3Array, down: Vector3,
		step: float, scale: float) -> PackedVector3Array:
	var end: Vector3 = section[section.size() - 1]
	var lowest: float = end.y
	var beyond := PackedVector3Array()
	for k: int in range(1, int(ceilf(FOOT_REACH * scale / step)) + 1):
		var point: Vector3 = end + down * step * k
		var y: float = ground_y(window, field, foot, point)
		if is_nan(y) or y > lowest + FOOT_RISE * scale:
			break
		beyond.append(Vector3(point.x, y, point.z))
		lowest = minf(lowest, y)
	var landed := PackedVector3Array()
	if end.y - lowest < FOOT_LOWER * scale:
		return landed
	for point: Vector3 in beyond:
		landed.append(point)
		if point.y <= lowest + FOOT_FLAT * scale:
			break
	var run: float = Vector2(landed[landed.size() - 1].x - end.x, landed[landed.size() - 1].z - end.z).length()
	if (end.y - landed[landed.size() - 1].y) / maxf(run, 0.001) < FOOT_SLOPE:
		return PackedVector3Array()
	return landed

## The stream beside two rooms of land a fall is read between: [a room of water beside `id`, the room of water beside
## `other` across the same side from it], both entered, or [] for none. The stream's own rooms carry the fall then (the
## user: "falls in the stream's channel beside the 27 land rooms").
func stream_beside(window: MapWindow, id: String, other: String, side: int) -> Array[String]:
	var catalogue: MapCatalogue = window.catalogue
	var policy: DiscoveryPolicy = catalogue.discovery
	var theirs: Array[String] = neighbours(window, other)
	for here: String in neighbours(window, id):
		if here == other or not is_water(catalogue, here) or not policy.mapped(here):
			continue
		var across: Array[String] = []
		across.assign(catalogue.known_targets(here, Grid.SIDES[side]))
		for beside: Variant in catalogue.layout.beside(here, side):
			across.append(str(beside))
		for there: String in across:
			if there != id and there in theirs and is_water(catalogue, there):
				return [here, there]
	return []

## The rooms beside room `id` on its four sides, by its ways and by the layout.
func neighbours(window: MapWindow, id: String) -> Array[String]:
	var found: Array[String] = []
	for side: int in range(4):
		for there: String in window.catalogue.known_targets(id, Grid.SIDES[side]):
			if not there in found:
				found.append(there)
		for there: Variant in window.catalogue.layout.beside(id, side):
			if not str(there) in found:
				found.append(str(there))
	return found

## Where along room `id`'s side `side` a stream's channel is drawn, as a shift from the side's middle in the room's
## own units, or NAN for none: the points CHANNEL_STEPS either side of the middle, INSET inside each of the two rooms,
## whose drawn ground (GroundField.surface()) is water waded or swum in; the run of them nearest the middle, its middle.
func channel_of(window: MapWindow, field: GroundField, id: String, other: String, side: int) -> float:
	var placed: Transform3D = window.placement(id)
	var normal: Vector3 = NORMALS[side]
	var along := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE * 0.5
	var step: float = (half - INSET) / CHANNEL_STEPS
	var wet: Array[int] = []
	for k: int in range(-CHANNEL_STEPS, CHANNEL_STEPS + 1):
		for room: String in [id, other]:
			var view: MapRoomView = window.views.get(room)
			if view == null:
				continue
			var depth: float = half - INSET if room == id else half + INSET
			var world: Vector3 = window.to_global(placed * (normal * depth + along * (k * step)))
			var found: Dictionary = field.surface(world.x, world.z, view.global_position.y + FigureWalk.offset_of(view))
			if str(found.get("room", "")) == room and str(found.get("kind", "")) in [GroundField.SHALLOW, GroundField.OPEN]:
				if not k in wet:
					wet.append(k)
	return channel_middle(wet, step)

## The middle of the run of wet points (`wet`, steps from the side's middle) nearest the middle, in units of `step`
## apart; NAN for none.
static func channel_middle(wet: Array[int], step: float) -> float:
	if wet.is_empty():
		return NAN
	var nearest: int = wet[0]
	for k: int in wet:
		if absi(k) < absi(nearest) or (absi(k) == absi(nearest) and k < nearest):
			nearest = k
	var low: int = nearest
	var high: int = nearest
	while (low - 1) in wet:
		low -= 1
	while (high + 1) in wet:
		high += 1
	return (low + high) * 0.5 * step

## Whether room `id`'s rectangle, as the window draws it, holds the point (window space).
func stands_on(window: MapWindow, id: String, point: Vector3) -> bool:
	var local: Vector3 = window.placement(id).affine_inverse() * point
	return maxf(absf(local.x), absf(local.z)) <= Grid.SIZE * 0.5 + 0.05

## The drawn ground of room `id` at a point of the window (GroundField.surface(), asked near the room's own floor), in
## the window's space; NAN where the field finds another room there or none.
func ground_y(window: MapWindow, field: GroundField, id: String, point: Vector3) -> float:
	var view: MapRoomView = window.views.get(id)
	if view == null:
		return NAN
	var world: Vector3 = window.to_global(point)
	var found: Dictionary = field.surface(world.x, world.z, view.global_position.y + FigureWalk.offset_of(view))
	if str(found.get("room", "")) != id or is_nan(float(found.get("ground_y", NAN))):
		return NAN
	return window.to_local(Vector3(world.x, float(found["ground_y"]), world.z)).y

## A fall's node: its sheet, and its spray when `spray`.
func draw_fall(window: MapWindow, fall: Dictionary, spray: bool) -> Node3D:
	var node := Node3D.new()
	node.name = "Fall"
	add_child(node)
	# A fall of the reaches (a hand's opening behind it: measure()): WaterReaches draws its curtain and its crash, this node the opening.
	var own: bool = not bool(fall.get("reaches", false))
	if own:
		var sheet := MeshInstance3D.new()
		sheet.name = "Sheet"
		sheet.mesh = sheet_mesh(fall)
		sheet.material_override = MaterialLibrary.shaded(SHADER)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		sheet.visibility_range_end = SHEET_REACH
		node.add_child(sheet)
	if spray and own:
		node.add_child(crash_of(fall))
	if str(fall.get("behind", "")) == "opening":
		var hole := MeshInstance3D.new()
		hole.name = "Opening"
		hole.mesh = opening_mesh(fall)
		hole.material_override = OpeningDark.fan()
		hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hole.visibility_range_end = SHEET_REACH
		node.add_child(hole)
		if not own:
			var face := MeshInstance3D.new()
			face.name = "Face"
			face.mesh = face_mesh(fall)
			face.material_override = MaterialLibrary.standard(Color.WHITE, 1.0,
				MaterialLibrary.CULL_OFF | MaterialLibrary.VERTEX_COLOURS)
			face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			face.visibility_range_end = SHEET_REACH
			node.add_child(face)
	return node

## Where a fall's water leaves the rock: the middle of the steepest step of its profile (a drawn cliff's face).
static func face_point(fall: Dictionary) -> Vector3:
	var section: PackedVector3Array = fall["profile"]
	var best: int = 0
	var steepest: float = -INF
	for k: int in range(section.size() - 1):
		var step: float = section[k].y - section[k + 1].y
		if step > steepest:
			steepest = step
			best = k
	return (section[best] + section[mini(best + 1, section.size() - 1)]) * 0.5

## Where the opening behind a curtain stands and which way it faces: [its foot's middle, sunk SINK in the foot's water,
## the way the water falls]; just off the face, or behind the reaches' curtain just inside its lip's line.
static func opening_at(fall: Dictionary) -> Array:
	var out: Vector3 = fall["out"]
	var scale: float = float(fall["scale"])
	var section: PackedVector3Array = fall["profile"]
	var foot_y: float = section[section.size() - 1].y
	var at: Vector3 = face_point(fall)
	var base := Vector3(at.x, foot_y - SINK * scale, at.z) + out * OPENING_OFF * scale
	# Behind the reaches' curtain (a fall of the bake's water, measure()): just inside its lip's line, the curtain falling in front.
	var reach_lip: Vector3 = fall.get("reach_lip", Vector3(NAN, NAN, NAN))
	if bool(fall.get("reaches", false)) and not is_nan(reach_lip.x):
		out = fall["reach_out"]
		base = Vector3(reach_lip.x, foot_y - SINK * scale, reach_lip.z) - out * REACH_BEHIND * scale
	return [base, out]

## The dark opening in the rock behind a curtain (a hand's `behind`: "opening", MAPEDIT.25): a cave mouth standing
## upright, straight sides under a round top, taller than wide (OPENING_SHARE of the drop, OPENING_ASPECT), its outline
## wandering by hashed(), standing in the foot's water, facing the foot.
func opening_mesh(fall: Dictionary) -> ArrayMesh:
	var placed: Array = opening_at(fall)
	var base: Vector3 = placed[0]
	var out: Vector3 = placed[1]
	var along := Vector3(-out.z, 0.0, out.x)
	var scale: float = float(fall["scale"])
	var high: float = minf(float(fall["drop"]) * OPENING_SHARE, OPENING_HIGH * scale) + SINK * scale
	# Its width from its height over the water, the part seen.
	var half: float = minf(float(fall["width"]) * 0.32, (high - SINK * scale) * OPENING_ASPECT)
	var shoulder: float = high * 0.55
	var points := PackedVector3Array([base, base + along * half])
	var steps: int = 12
	for k: int in range(steps + 1):
		var a: float = PI * float(k) / steps
		var wander: float = 1.0 + (hashed(base, 700 + k) - 0.5) * 0.24
		points.append(base + along * cos(a) * half * wander + Vector3.UP * (shoulder + sin(a) * (high - shoulder) * wander))
	points.append(base - along * half)
	var indices := PackedInt32Array()
	for k: int in range(1, steps + 3):
		indices.append_array([0, k, k + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	# The fan's rim (OpeningDark.fan()): 0 at its foot, the middle of its sill, 1 round its outline.
	var rim := PackedColorArray()
	for k: int in range(points.size()):
		rim.append(Color.BLACK if k == 0 else Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = rim
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## The rock face behind a curtain of the reaches, its opening in it (FACE ... FACE_BACK): a rough wall from the foot's water
## to just under the top's, its points pushed in and out by hashed(), its sides and top wandering, the water over the top
## hiding its upper edge.
func face_mesh(fall: Dictionary) -> ArrayMesh:
	var placed: Array = opening_at(fall)
	var out: Vector3 = placed[1]
	var along := Vector3(-out.z, 0.0, out.x)
	var scale: float = float(fall["scale"])
	var section: PackedVector3Array = fall["profile"]
	var base: Vector3 = placed[0] - out * FACE_BACK * scale
	var top: float = section[0].y - 0.08 * scale - base.y
	var half: float = float(fall["width"]) * 0.5 * FACE_WIDTH
	var columns: int = 10
	var rows: int = 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(rows + 1):
		for column: int in range(columns + 1):
			var u: float = float(column) / columns
			var v: float = float(row) / rows
			var salt: int = 1100 + row * 32 + column
			var x: float = lerpf(-half, half, u) * (1.0 + (hashed(base, salt) - 0.5) * 0.12 * float(column % columns == 0))
			var y: float = top * v - (hashed(base, salt + 7) * 0.12 * scale if row == rows else 0.0)
			# Only further in, never through the opening in front of it.
			var push: float = hashed(base, salt + 13) * 0.22 * scale * float(row > 0)
			var shade: float = 0.85 + hashed(base, salt + 19) * 0.25
			tool.set_color(Color(FACE.r * shade, FACE.g * shade, FACE.b * shade))
			tool.add_vertex(base + along * x + Vector3.UP * y - out * push)
	for row: int in range(rows):
		for column: int in range(columns):
			var a: int = row * (columns + 1) + column
			var b: int = a + columns + 1
			tool.add_index(a)
			tool.add_index(a + 1)
			tool.add_index(b)
			tool.add_index(a + 1)
			tool.add_index(b + 1)
			tool.add_index(b)
	tool.generate_normals()
	return tool.commit()

## A whole number hash of a point and a seed, 0 to 1 (as the shaders' road_hash(): no sine hash).
static func hashed(point: Vector3, salt: int) -> float:
	var x: int = int(roundf(point.x * 4.0))
	var z: int = int(roundf(point.z * 4.0))
	return ValueHash.cell(x, z, salt)

## The sheet along the fall's profile: down the drawn ground from the top's end to the foot's, LIFT over it (a slope
## is a cascade, a drawn cliff's face a falling curtain), or straight down between storeys arcing out a little from the
## lip; ROWS rows, COLUMNS across, widening as it falls, its edges and its lip wandering by hashed() of where it stands,
## so no line of it is straight.
func sheet_mesh(fall: Dictionary) -> ArrayMesh:
	var lip: Vector3 = fall["lip"]
	var out: Vector3 = fall["out"]
	var along := Vector3(-out.z, 0.0, out.x)
	var scale: float = float(fall["scale"])
	var half: float = float(fall["width"]) * 0.5
	var line: PackedVector3Array = path_of(fall)
	var length: float = 0.0
	for k: int in range(1, line.size()):
		length += line[k].distance_to(line[k - 1])
	var tint: Color = fall["tint"]
	var colour := Color(tint.r * DEEP.r, tint.g * DEEP.g, tint.b * DEEP.b, 1.0)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var fallen: float = 0.0
	for row: int in range(line.size()):
		if row > 0:
			fallen += line[row].distance_to(line[row - 1])
		var v: float = float(row) / (line.size() - 1)
		var width: float = half * (1.0 + SPREAD * v)
		var left: float = width * (1.0 + (hashed(lip, row * 2) - 0.5) * 2.0 * RAGGED)
		var right: float = width * (1.0 + (hashed(lip, row * 2 + 1) - 0.5) * 2.0 * RAGGED)
		for column: int in range(COLUMNS + 1):
			var u: float = float(column) / COLUMNS
			var x: float = lerpf(-left, right, u)
			# The lip bows out over the edge in its middle, and every point wanders a little along the fall.
			var bow: float = BOW * scale * (1.0 - pow(2.0 * u - 1.0, 2.0)) * (1.0 - smoothstep(0.0, 0.3, v))
			var wobble: float = (hashed(lip, 100 + row * 16 + column) - 0.5) * 0.12 * scale
			# The lip itself and the row under it wander in and out over the edge, each point on its own, so that the top
			# of the sheet is no ruled line (MAPEDIT.25: "the curtain's top ends in a straight blurred band").
			if row < 2:
				wobble += (hashed(lip, 700 + row * 16 + column) - 0.5) * 2.0 * LIP_WANDER * scale * (1.0 - 0.5 * row)
			var point: Vector3 = line[row] + along * x + out * (bow + wobble)
			if row == 0:
				point.y += (hashed(lip, 400 + column) - 0.5) * 0.1 * scale
			points.append(point)
			# The fade in over the lip (waterfall.gdshader's `lip`, by how far fallen) begins further down at some columns
			# than at others, so that the sheet's top edge is torn too; nothing of it is moved past the first rows.
			# Later still towards its two ends, so that its top corners are no dark smudges against the sky.
			var torn: float = LIP_TEAR * scale * (0.6 * hashed(lip, 900 + column) + pow(2.0 * u - 1.0, 2.0)) \
				* (1.0 - smoothstep(0.0, 2.0 * scale, fallen))
			uvs.append(Vector2(x, fallen - torn))
			uv2s.append(Vector2(maxf(left, right), length))
			colours.append(colour)
	for row: int in range(line.size() - 1):
		for column: int in range(COLUMNS):
			var a: int = row * (COLUMNS + 1) + column
			var b: int = a + COLUMNS + 1
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## The middle line of a fall's sheet, ROWS + 1 points from the lip to the foot: the profile LIFT over the drawn ground,
## or, for a fall between storeys, straight down from the lip arcing out to PUSH and on SINK under the foot's ground.
func path_of(fall: Dictionary) -> PackedVector3Array:
	var section: PackedVector3Array = fall["profile"]
	var scale: float = float(fall["scale"])
	var line := PackedVector3Array()
	if str(fall.get("behind", "")) == "opening":
		# A curtain falling clear of the rock (a hand's opening behind it): over the top's ground to the edge, then
		# down from there arcing out, as a fall between storeys hangs, into the water at the foot.
		var edge: int = 0
		for k: int in range(section.size()):
			if section[k].y >= section[0].y - 0.3 * scale:
				edge = k
		# Only the last of that run, FLAT_RUN at most: laid along the top's water for all of RUN, the sheet stood as a
		# straight blurred band over the lip, seen from the pool (MAPEDIT.25's eye pictures, 2026-10-15).
		var first: int = edge
		while first > 0 and Vector2(section[first - 1].x - section[edge].x, section[first - 1].z - section[edge].z).length() <= FLAT_RUN * scale:
			first -= 1
		for k: int in range(first, edge + 1):
			line.append(section[k] + Vector3.UP * LIFT * scale)
		var from: Vector3 = section[edge]
		var fall_drop: float = from.y - section[section.size() - 1].y
		var push_out: float = (PUSH + PUSH_PER_DROP * fall_drop) * scale
		var away: Vector3 = fall["out"]
		for row: int in range(1, ROWS + 1):
			var v: float = float(row) / ROWS
			line.append(from + away * push_out * sqrt(v) + Vector3.DOWN * v * (fall_drop + SINK * scale))
		return line
	if not bool(fall.get("hanging", false)):
		for point: Vector3 in section:
			line.append(point + Vector3.UP * LIFT * scale)
		return line
	var lip: Vector3 = fall["lip"]
	var out: Vector3 = fall["out"]
	var drop: float = float(fall["drop"])
	var push: float = (PUSH + PUSH_PER_DROP * drop) * scale
	# A tongue back over the top's water first, as the reaches' curtains begin (WaterReaches.ROLL_BACK): the water rolls over the lip
	# from the top's sheet, no straight edge of it hanging over the fall
	line.append(lip - out * WaterReachesScript.ROLL_BACK * scale + Vector3.UP * WaterReachesScript.ROLL_OVER)
	for row: int in range(ROWS + 1):
		var v: float = float(row) / ROWS
		line.append(lip + out * push * sqrt(v) + Vector3.DOWN * v * (drop + SINK * scale))
	return line

## The crash at the foot (WaterCrash, shaders/water_crash.gdshader; the waterfall rework, MAPEDIT.108): the foam ring on the water
## there, the spray scaled by the fall's drop and width, and a big fall's cloud over its pool; one mesh, no particles.
func crash_of(fall: Dictionary) -> MeshInstance3D:
	var out: Vector3 = fall["out"]
	var scale: float = float(fall["scale"])
	var line: PackedVector3Array = path_of(fall)
	var section: PackedVector3Array = fall["profile"]
	var foot: Vector3 = line[line.size() - 1]
	foot.y = section[section.size() - 1].y
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	WaterCrash.add(tool, foot, out, float(fall["width"]), float(fall["drop"]), int(hashed(foot, 31) * 1000000.0))
	var crash := MeshInstance3D.new()
	crash.name = "Spray"
	crash.mesh = tool.commit()
	crash.material_override = MaterialLibrary.shaded(CRASH_SHADER)
	crash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crash.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	crash.extra_cull_margin = CRASH_MARGIN
	crash.visibility_range_end = SPRAY_REACH
	return crash

## How far round its bounds the crash is still drawn (its puffs stand up out of the foam's flat quad).
const CRASH_MARGIN: float = 8.0

## The falls drawn that a room's entry names.
func falls_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for fall: Dictionary in falls:
		if id in (fall["rooms"] as Array):
			found.append(fall)
	return found
