extends WindowHook


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const SHADER: Shader = preload("res://src/runtime/world/shaders/waterfall.gdshader")
const CRASH_SHADER: Shader = preload("res://src/runtime/world/shaders/water_crash.gdshader")

const MIN_DROP: float = 1.2
const INSET: float = 1.1
const RUN: float = 4.0
const LIFT: float = 0.15
const FOOT_REACH: float = 6.0
const FOOT_RISE: float = 0.3
const FOOT_FLAT: float = 0.15
const FOOT_LOWER: float = 0.5
const FOOT_SLOPE: float = 0.3
const WIDTH: Dictionary = {"WATER": 6.4, "RAPIDS": 5.6, "UNDERWATER": 5.0, "SHALLOW": 4.2}
const WIDTH_LAND: float = 2.6
const SIDE_SHARE: float = 0.8
const PUSH: float = 0.8
const PUSH_PER_DROP: float = 0.06
const SPREAD: float = 0.25
const RAGGED: float = 0.22
const BOW: float = 0.35
const SINK: float = 0.4
const FLAT_RUN: float = 0.4
const LIP_WANDER: float = 0.45
const LIP_TEAR: float = 0.7
const ROWS: int = 12
const COLUMNS: int = 6
const DEEP := Color(0.5, 0.58, 0.61)
const SHEET_REACH: float = 140.0
const SPRAY_REACH: float = 60.0
const MOST_FALLS: int = 16
const MOST_SPRAYS: int = 8
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const VERTICAL: Dictionary = {"down": "down", "up": "up"}
const STREAM_TINT := Color(0.78, 0.86, 0.9)
const CHANNEL_STEPS: int = 7
const OPENING_HIGH: float = 3.2
const OPENING_SHARE: float = 0.8
const OPENING_ASPECT: float = 0.38
const OPENING_OFF: float = 0.12
const FACE := Color(0.54, 0.51, 0.46)
const FACE_WIDTH: float = 0.9
const FACE_BACK: float = 0.06
const REACH_BEHIND: float = 0.3
const WALL_HIGH: float = 2.6
const HOLE_HIGH: float = 1.5
const HOLE_SPAN: float = 0.6
const HOLE_COLUMN: float = 0.25
const HOLE_SEEK: float = 0.375
const SLOPE_STEP: float = 1.0 / 64.0
const HOLE_TINT := Color(0.16, 0.155, 0.15)
const WALL_SINK: float = 0.6
const WALL_SEEK: float = 0.4
const WALL_LEVEL: float = 0.8
const POOL_DEPTH: float = 1.1
const BASIN_DEPTH: float = 1.8
const POOL_SPREAD: float = 0.8
const POOL_SEGMENTS: int = 16
const BASIN_CENTRE: float = 0.35
const BEND_STEPS: int = 32

var shown: bool = true
var falls: Array[Dictionary] = []
var skipped: Dictionary[String, String] = {}
var build_count: int = 0
var measured_count: int = 0

var _seen := WindowSeen.new()
var _fall_rooms: Array[String] = []
var _desired_seen: Array[String] = []
var _built: int = -1
var _rooms: Array[String] = []
var _partners: Array[String] = []
var _entries: Dictionary[String, Dictionary] = {}
var _placed: Dictionary[String, Dictionary] = {}
var _reads: Array[String] = []
var _sources: Dictionary[String, String] = {}
var material: ShaderMaterial

func _init() -> void:
	name = "Waterfalls"
	material = WaterShaders.reach_of(self)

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

static func entries_of(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if map == null or overlay == null:
		return found
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and (entry as Dictionary).get("waterfall") is Dictionary and map.room_table.has(str(id)):
			found[str(id)] = (entry as Dictionary)["waterfall"]
	return found

static func is_water(map: MapCatalogue, id: String) -> bool:
	return map.room_table.has(id) and BakedRooms.water_terrain(map, id, "FIELD") in Vocab.terrain("water_and_under")

static func cascade_sources(entries: Dictionary[String, Dictionary], layout: MapLayout) -> Dictionary[String, String]:
	var basins: Dictionary[String, String] = {}
	var sources: Dictionary[String, String] = {}
	for id: String in entries:
		var course := TypedRead.text(entries[id], "cascade")
		if not course.is_empty() and entries[id].has("basin"):
			basins[course] = id
	for id: String in entries:
		var source: String = basins.get(TypedRead.text(entries[id], "cascade"), "")
		if not source.is_empty() and not entries[id].has("basin") and layout.frame_of(source) == layout.frame_of(id):
			sources[id] = source
	return sources

static func cascade_rooms(desired: Array[String], sources: Dictionary[String, String], policy: DiscoveryPolicy) -> Array[String]:
	var rooms: Array[String] = desired.duplicate()
	for lower: String in sources:
		var upper: String = sources[lower]
		if not policy.mapped(lower) or not policy.mapped(upper):
			continue
		if lower in desired and upper not in rooms:
			rooms.append(upper)
		elif upper in desired and lower not in rooms:
			rooms.append(lower)
	return rooms

func stale(window: MapWindow) -> bool:
	if _seen.differs(window):
		return true
	if not is_same(window.desired, _desired_seen):
		_desired_seen = window.desired
		if fall_rooms_of(window.desired) != _fall_rooms or falls.size() > MOST_SPRAYS:
			return true
	return built_count(window) != _built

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

func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_entries = entries_of(window.catalogue, window.overlay)
		_sources = cascade_sources(_entries, window.catalogue.layout)
	if _seen.differs(window):
		_placed.clear()
	_seen.take(window)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	_desired_seen = window.desired
	_fall_rooms = fall_rooms_of(window.desired)
	var kept: Dictionary[String, Node3D] = {}
	for fall: Dictionary in falls:
		var node: Node3D = fall.get("node")
		if is_instance_valid(node):
			kept[shape_key(fall, node.has_node("Spray"))] = node
	falls.clear()
	skipped.clear()
	_partners.clear()
	_rooms = cascade_rooms(_fall_rooms, _sources, policy)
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
			if fall.has("behind"):
				by_pair[pair]["behind"] = fall["behind"]
			continue
		fall["rooms"] = [id]
		by_pair[pair] = fall
		found.append(fall)
	for id: String in _sources:
		var source: String = _sources[id]
		var upper := TypedRead.dict(by_pair, source + "|" + source)
		var lower := TypedRead.dict(by_pair, id + "|" + id)
		if not upper.is_empty() and TypedRead.flag(lower, "sheet"):
			var outlet: Vector3 = lower["lip"]
			var direction: Vector3 = lower["out"]
			var line := cascade_line(upper, outlet, direction)
			if not line.is_empty():
				upper["channel"] = line
				upper["outlet_width"] = lower["width"]
				upper["outlet_direction"] = direction
				lower["fed"] = true
	var here: Vector3 = window.center(window.current) if window.catalogue.room_table.has(window.current) else Vector3.ZERO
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

static func shape_key(fall: Dictionary, spray: bool) -> String:
	return var_to_str([fall["top"], fall["foot"], fall["side"], fall["profile"], fall["width"], fall["scale"],
		fall.get("hanging", false), fall["tint"], spray, fall.get("behind", ""), fall.get("reaches", false), fall.get("hole", false), fall.get("sheet", false),
		TypedRead.num(fall, "basin"), fall.get("channel"), fall.get("outlet_width"), fall.get("outlet_direction"), fall.get("fed"),
		fall.get("hole_high", HOLE_HIGH), fall.get("lean", 0.0), fall.get("recess", {}).hash()])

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

static func views_seen(window: MapWindow, id: String, reads: Array[String]) -> PackedInt64Array:
	var seen := PackedInt64Array()
	for room: String in [id] + reads:
		var view: Variant = window.views.get(room)
		seen.append((view as Object).get_instance_id() if is_instance_valid(view) else 0)
	return seen

func read(room: String) -> void:
	if not room in _reads:
		_reads.append(room)
	if not room in _partners:
		_partners.append(room)

func place(window: MapWindow, field: GroundField, id: String, entry: Dictionary) -> Dictionary:
	var partner: String = str(entry.get("partner", "across"))
	var role: String = str(entry.get("role", ""))
	var named: int = Grid.SIDES.find(str(entry.get("side", "")))
	var corner: int = Grid.SIDES.find(str(entry.get("corner", ""))) if partner == "across" and named >= 0 else -1
	var sides: Array[int] = [0, 1, 2, 3]
	if named >= 0:
		sides = [named]
	if partner != "across" and named < 0:
		return {"why": "a fall between storeys with no side"}
	if partner == "wall":
		return wall_fall(window, field, id, named, entry)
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
			if other == id or not window.catalogue.room_table.has(other):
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
				var channel: float = channel_of(window, field, id, other, side)
				if is_nan(channel):
					var stream: Array[String] = stream_beside(window, id, other, side)
					if stream.is_empty():
						why = "neither room is water, and no stream's channel is drawn at the side"
						continue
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
	if TypedRead.text(entry, "behind") == "opening" and not TypedRead.flag(best, "hanging") \
			and not DiscoveryPolicy.of(window.catalogue).way_unknown(window.catalogue, id, TypedRead.text(entry, "side")):
		best["behind"] = "opening"
	if entry.has("width") and not bool(best.get("hanging", false)):
		best["width"] = minf(float(entry["width"]) * float(best.get("scale", 1.0)), Grid.SIZE * float(best.get("scale", 1.0)) * HAND_SIDE_MOST)
	return best

const HAND_SIDE_MOST: float = 0.8

static func hand_shift(entry: Dictionary, side: int) -> float:
	if not entry.has("along"):
		return 0.0
	var toward_east_or_north: float = 1.0 if side == 0 or side == 1 else -1.0
	return float(entry["along"]) * Grid.SIZE * toward_east_or_north

static func reaches_step(surface: WorldSurfaceScript, a: String, b: String) -> bool:
	return not step_between(surface, a, b).is_empty()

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

func measure(window: MapWindow, field: GroundField, id: String, other: String, side: int, partner: String,
		shift: float = 0.0, corner: int = -1, opening: bool = false) -> Dictionary:
	var unseen: bool = partner != "across" and not window.views.has(other)
	if not window.views.has(id) or not (window.views.has(other) or unseen):
		return {"why": "not built in detail"}
	var views: Dictionary = window.views
	var reaches: bool = false
	var reach_lip := Vector3(NAN, NAN, NAN)
	var reach_out := Vector3.ZERO
	if (views.get(id) as MapRoomView).surfaced and (unseen or (views.get(other) as MapRoomView).surfaced) \
			and is_water(window.catalogue, id) and is_water(window.catalogue, other) \
			and (unseen or reaches_step(window.catalogue.layout.ground.land.surface, id, other)):
		if not opening:
			return {"why": "a step of the reaches"}
		reaches = true
		var surface: WorldSurfaceScript = window.catalogue.layout.ground.land.surface
		var lip: Array = lip_of(surface, step_between(surface, id, other), window.origin) if not unseen else []
		if not lip.is_empty():
			reach_lip = window.to_local(lip[0] as Vector3)
			reach_out = lip[1]
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	if not policy.mapped(other):
		return {"why": "the room it falls to not entered"}
	var placed: Transform3D = window.placement(id)
	var normal: Vector3 = NORMALS[side]
	var half: float = Grid.SIZE * 0.5
	var along := Vector3(-normal.z, 0.0, normal.x)
	var middle: Vector3 = placed * (normal * half + along * shift)
	var side_length: float = (placed * (normal * half + along * half) - placed * (normal * half - along * half)).length()
	var out: Vector3 = placed.basis * normal
	if corner >= 0:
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
			var room: String = id if s <= 0.0 else other
			var y: float = ground_y(window, field, room, point)
			if is_nan(y) and is_zero_approx(s):
				y = ground_y(window, field, other, point)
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
		var there_y: float = ground_y(window, field, other, inside) if not unseen \
			else here_y + (-1.0 if partner == "down" else 1.0) * Grid.LEVEL_HEIGHT * scale
		if is_nan(here_y) or is_nan(there_y):
			return {"why": "no drawn ground found"}
		section.append(Vector3(middle.x, here_y, middle.z))
		section.append(Vector3(middle.x, there_y, middle.z))
	var top_is_here: bool = section[0].y >= section[section.size() - 1].y
	if not top_is_here:
		section.reverse()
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
		"foot_unseen": unseen and top_is_here, "unseen": unseen,
		"tint": window.catalogue.layout.ground.ground_colour(id if is_water(window.catalogue, id) else other)}

func wall_fall(window: MapWindow, field: GroundField, id: String, side: int, entry: Dictionary) -> Dictionary:
	var opening: bool = TypedRead.text(entry, "behind") == "opening"
	if not opening and not window.catalogue.known_targets(id, Grid.SIDES[side]).is_empty():
		return {"why": "a way leaves by that side"}
	var shown_opening := opening and not DiscoveryPolicy.of(window.catalogue).way_unknown(window.catalogue, id, Grid.SIDES[side])
	var on_sheet := is_water(window.catalogue, id) and FrameLandFile.sheet_room(window.catalogue.layout, id)
	if not window.views.has(id) and not (entry.has("cascade") and (entry.has("basin") or (on_sheet and _sources.has(id)))):
		return {"why": "not built in detail"}
	var placed: Transform3D = window.placement(id)
	var normal: Vector3 = NORMALS[side]
	var along := Vector3(-normal.z, 0.0, normal.x)
	var out: Vector3 = placed.basis * -normal
	out.y = 0.0
	if out.length() < 0.001:
		return {"why": "a room with no extent"}
	out = out.normalized()
	var scale: float = window.drawn_scale(id)
	var half: float = Grid.SIZE * 0.5
	var shift: Vector3 = along * hand_shift(entry, side)
	var sheet: bool = on_sheet
	var basin := TypedRead.num(entry, "basin") * scale
	var foot := Vector3(NAN, NAN, NAN)
	if basin > 0.0:
		var layout := window.catalogue.layout
		var frame := layout.frame_of(id)
		var edge: Vector3 = placed * (normal * half + shift)
		foot = basin_foot(FrameLandFile.of(window.catalogue), frame, edge, out, basin, window.origin)
	else:
		var middle_y: float = placed.origin.y if sheet else ground_y(window, field, id, placed * Vector3.ZERO)
		var level: bool = sheet or (is_water(window.catalogue, id) and not is_nan(middle_y))
		var from: float = half - WALL_SINK * scale / (placed.basis * normal).length()
		while from > half * 0.25:
			var point: Vector3 = placed * (normal * from + shift)
			var y: float = middle_y if level else ground_y(window, field, id, point)
			if not is_nan(y) and (is_nan(middle_y) or absf(y - middle_y) <= WALL_LEVEL * scale):
				foot = Vector3(point.x, y, point.z)
				break
			from -= WALL_SEEK
	if is_nan(foot.y):
		return {"why": "no drawn ground found"}
	var hole_high: float = TypedRead.num(entry, "hole_high", HOLE_HIGH)
	var rock := Vector2(NAN, NAN)
	if entry.has("hole"):
		rock = rock_past(window.catalogue, id, side, TypedRead.num(entry, "along", 0.0), TypedRead.num(entry, "hole", 0.0), hole_high)
	var bored: bool = not is_nan(rock.x)
	var side_length: float = (placed * (normal * half + along * half) - placed * (normal * half - along * half)).length()
	var width: float = minf(float(entry.get("width", WIDTH_LAND)) * scale, side_length * SIDE_SHARE)
	var recess: Dictionary = {}
	if bored:
		var layout: MapLayout = window.catalogue.layout
		var toward := Vector2(normal.x, -normal.z)
		var stretch: float = (placed.basis * normal).length()
		var turn: float = Vector3(normal.z, 0.0, -normal.x).dot(Vector3.FORWARD if absf(normal.x) > 0.5 else Vector3.RIGHT)
		var count: int = int(ceilf(width * HOLE_SPAN * (1.0 + OpeningDark.WANDER * 0.5) / HOLE_COLUMN))
		var columns: Array[PackedFloat32Array] = rock_columns(rock_height(window.catalogue, layout.frame_of(id)),
			side_middle(layout, id, side, TypedRead.num(entry, "along", 0.0)), toward,
			toward.orthogonal().abs() * turn * HOLE_COLUMN / (stretch * Grid.SIZE), count)
		recess = {"columns": columns, "first": -count * HOLE_COLUMN, "near": -HOLE_SEEK * Grid.SIZE * stretch,
			"step": SLOPE_STEP * Grid.SIZE * stretch, "face": rock.x * stretch, "base": window.origin.z * Grid.LEVEL_HEIGHT}
	var high: float = (TypedRead.num(entry, "hole") if bored else TypedRead.num(entry, "drop", WALL_HIGH)) * scale
	if bored:
		var face: Vector3 = placed * (normal * (half + rock.x) + shift)
		foot = Vector3(face.x, foot.y, face.z)
	var lip: Vector3 = foot + Vector3.UP * high
	return {"top": id, "foot": id, "side": side, "lip": lip, "out": out, "drop": high, "width": width,
		"hole": bored, "hole_high": hole_high, "recess": recess, "lean": (rock.y - rock.x) / hole_high if bored else 0.0,
		"behind": "opening" if shown_opening else "", "sheet": sheet, "scale": scale, "basin": basin,
		"profile": PackedVector3Array([lip, foot]), "hanging": true, "wall": true, "reaches": false,
		"reach_lip": Vector3(NAN, NAN, NAN), "reach_out": Vector3.ZERO, "foot_unseen": false, "unseen": false,
		"tint": STREAM_TINT}

static func basin_foot(land: FrameLandFile, frame: StringName, edge: Vector3, out: Vector3, basin: float, origin: Vector3i) -> Vector3:
	var foot := edge - out * basin
	var centre := Vector2(origin.x + foot.x / Grid.SIZE, origin.y - foot.z / Grid.SIZE)
	foot.y = land.bed_at(frame, centre) + BASIN_DEPTH - origin.z * Grid.LEVEL_HEIGHT
	return foot

static func rock_past(catalogue: MapCatalogue, id: String, side: int, along: float, hole: float, hole_high: float) -> Vector2:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var toward := Vector2(NORMALS[side].x, -NORMALS[side].z)
	var middle: Vector2 = side_middle(layout, id, side, along)
	var lip: float = SpaceRead.floor_in_frame(layout, id, frame) + hole
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if frame == MapLayout.WORLD and not land.has_frame(frame):
		return slope_face(rock_height(catalogue, frame), middle, toward, lip, lip + hole_high)
	var rock: float = rock_beyond(land, frame, middle, toward, lip + hole_high)
	return Vector2(rock, rock)

static func side_middle(layout: MapLayout, id: String, side: int, along: float) -> Vector2:
	var rect: Rect2 = layout.rect_of(id)
	var toward := Vector2(NORMALS[side].x, -NORMALS[side].z)
	return rect.get_center() + toward * rect.size * 0.5 + toward.orthogonal().abs() * along

static func rock_height(catalogue: MapCatalogue, frame: StringName) -> Callable:
	var layout: MapLayout = catalogue.layout
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if frame == MapLayout.WORLD and not land.has_frame(frame):
		return func(cell: Vector2) -> float: return layout.ground.land_at_point(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	return func(cell: Vector2) -> float: return land.bed_at(frame, cell)

static func rock_columns(height: Callable, middle: Vector2, toward: Vector2, along: Vector2, count: int) -> Array[PackedFloat32Array]:
	var columns: Array[PackedFloat32Array] = []
	for k: int in range(-count, count + 1):
		var column := PackedFloat32Array()
		for i: int in range(int(ceilf(HOLE_SEEK * 2.0 / SLOPE_STEP)) + 1):
			column.append(height.call(middle + along * k + toward * (i * SLOPE_STEP - HOLE_SEEK)))
		columns.append(column)
	return columns

static func face_at(recess: Dictionary, offset: float, level: float) -> float:
	var columns: Array[PackedFloat32Array] = recess["columns"]
	var place: float = clampf((offset - float(recess["first"])) / HOLE_COLUMN, 0.0, columns.size() - 1.0)
	var low: PackedFloat32Array = columns[int(place)]
	var next: PackedFloat32Array = columns[mini(int(place) + 1, columns.size() - 1)]
	var share: float = place - int(place)
	var before: float = INF
	for i: int in range(low.size()):
		var high: float = lerpf(low[i], next[i], share)
		if high >= level:
			return NAN if i == 0 else float(recess["near"]) + float(recess["step"]) * (i - 1 + (level - before) / (high - before))
		before = high
	return NAN

static func slope_face(height: Callable, middle: Vector2, toward: Vector2, lip: float, top: float) -> Vector2:
	var none := Vector2(NAN, NAN)
	var face: float = NAN
	for k: int in range(int(ceilf(HOLE_SEEK * 2.0 / SLOPE_STEP)) + 1):
		var past: float = k * SLOPE_STEP - HOLE_SEEK
		var high: float = height.call(middle + toward * past)
		if is_nan(face) and high >= lip:
			if k == 0:
				return none
			face = past
		if high >= top:
			return Vector2(face, past) * Grid.SIZE
	return none

static func rock_beyond(land: FrameLandFile, frame: StringName, middle: Vector2, toward: Vector2, level: float) -> float:
	if not land.has_frame(frame):
		return NAN
	var step: float = 1.0 / float(land.header.get("per", 8))
	for k: int in range(int(ceilf(HOLE_SEEK / step))):
		if land.bed_at(frame, middle + toward * (k + 0.5) * step) >= level:
			return k * step * Grid.SIZE
	return NAN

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

func stream_beside(window: MapWindow, id: String, other: String, side: int) -> Array[String]:
	var catalogue: MapCatalogue = window.catalogue
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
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

func stands_on(window: MapWindow, id: String, point: Vector3) -> bool:
	var local: Vector3 = window.placement(id).affine_inverse() * point
	return maxf(absf(local.x), absf(local.z)) <= Grid.SIZE * 0.5 + 0.05

func ground_y(window: MapWindow, field: GroundField, id: String, point: Vector3) -> float:
	var view: MapRoomView = window.views.get(id)
	if view == null:
		return NAN
	var world: Vector3 = window.to_global(point)
	var found: Dictionary = field.surface(world.x, world.z, view.global_position.y + FigureWalk.offset_of(view))
	if str(found.get("room", "")) != id or is_nan(float(found.get("ground_y", NAN))):
		return NAN
	return window.to_local(Vector3(world.x, float(found["ground_y"]), world.z)).y

func draw_fall(window: MapWindow, fall: Dictionary, spray: bool) -> Node3D:
	var node := Node3D.new()
	node.name = "Fall"
	add_child(node)
	var sound := Node3D.new()
	sound.name = "Sound"
	sound.position = face_point(fall)
	SoundMarks.mark(sound, SoundMarks.WATERFALL, str((fall["rooms"] as Array)[0]))
	node.add_child(sound)
	var own: bool = not bool(fall.get("reaches", false))
	if own:
		var sheet := MeshInstance3D.new()
		sheet.name = "Sheet"
		sheet.mesh = sheet_mesh(fall)
		sheet.material_override = MaterialLibrary.shaded(SHADER)
		DrawReach.none(sheet)
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		DrawReach.camera_end(sheet, SHEET_REACH)
		node.add_child(sheet)
	if spray and own:
		node.add_child(crash_of(fall))
	var bored: bool = bool(fall.get("hole", false))
	if TypedRead.flag(fall, "wall") and not bored:
		node.add_child(face_of(fall))
	if TypedRead.flag(fall, "wall") and not TypedRead.flag(fall, "sheet"):
		var pool := MeshInstance3D.new()
		pool.name = "Pool"
		pool.mesh = pool_mesh(fall)
		pool.material_override = pool_material()
		DrawReach.none(pool)
		DrawReach.camera_end(pool, SHEET_REACH)
		node.add_child(pool)
	if fall.has("channel"):
		var river := MeshInstance3D.new()
		river.name = "Channel"
		river.mesh = cascade_mesh(fall["channel"], TypedRead.num(fall, "basin"), TypedRead.num(fall, "outlet_width"), fall["outlet_direction"])
		river.material_override = material
		DrawReach.none(river)
		DrawReach.camera_end(river, SHEET_REACH)
		node.add_child(river)
	if bored:
		var dark: MeshInstance3D = hole_of(hole_mesh(fall), HOLE_TINT)
		dark.transform = leaning(fall)
		node.add_child(dark)
	if str(fall.get("behind", "")) == "opening":
		node.add_child(hole_of(opening_mesh(fall)))
		if not own:
			node.add_child(face_of(fall))
	return node

static func leaning(fall: Dictionary) -> Transform3D:
	var back: Vector3 = -(fall["out"] as Vector3) * float(fall["lean"])
	var lip: Vector3 = fall["lip"]
	return Transform3D(Basis(Vector3.RIGHT, Vector3.UP + back, Vector3.BACK), -back * lip.y)

static func hole_of(mesh: ArrayMesh, tint: Color = OpeningDark.ROCK) -> MeshInstance3D:
	var hole := MeshInstance3D.new()
	hole.name = "Opening"
	hole.mesh = mesh
	hole.material_override = OpeningDark.fan(tint)
	DrawReach.none(hole)
	DrawReach.camera_end(hole, SHEET_REACH)
	return hole

static func face_of(fall: Dictionary) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	face.name = "Face"
	face.mesh = face_mesh(fall)
	face.material_override = face_material()
	DrawReach.none(face)
	DrawReach.camera_end(face, SHEET_REACH)
	return face

static func cascade_line(upper: Dictionary, outlet: Vector3, direction: Vector3) -> PackedVector3Array:
	var profile: PackedVector3Array = upper["profile"]
	var towards: Vector3 = upper["out"]
	var start := profile[profile.size() - 1] + towards * TypedRead.num(upper, "basin") * BASIN_CENTRE
	var distance := (outlet - start).dot(direction)
	var points := PackedVector3Array()
	if distance <= 0.0 or start.y <= outlet.y:
		return points
	var turn := outlet - direction * distance
	turn.y = start.y
	for k: int in range(BEND_STEPS + 1):
		var t := float(k) / BEND_STEPS
		var point := start.lerp(turn, 1.0 - pow(1.0 - t, 2.5)) + direction * distance * t * t * (1.15 - 0.15 * t)
		var step := (smoothstep(0.22, 0.3, t) + smoothstep(0.46, 0.54, t) + smoothstep(0.7, 0.78, t)) / 3.0
		point.y = lerpf(start.y, outlet.y, lerpf(t, step, 0.6))
		points.append(point)
	return points

static func cascade_mesh(line: PackedVector3Array, basin: float, width: float, outlet_direction: Vector3) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var uvs := PackedVector2Array()
	var last := line.size() - 1
	for k: int in range(line.size()):
		var flow := line[mini(k + 1, last)] - line[maxi(k - 1, 0)]
		var speed := clampf(WaterReachesScript.RUN_BASE + absf(flow.y) * WaterReachesScript.RUN_PER_RAMP, 0.0, 1.0)
		flow.y = 0.0
		flow = outlet_direction if k == last else flow.normalized()
		var half := lerpf(basin * 1.15, width * 0.5, smoothstep(0.7, 0.9, float(k) / last))
		var side := Vector3(-flow.z, 0.0, flow.x) * half
		vertices.append(line[k] - side)
		vertices.append(line[k] + side)
		for _edge: int in 2:
			colours.append(Color(flow.x * 0.5 + 0.5, flow.z * 0.5 + 0.5, speed, 1.0))
			uvs.append(Vector2.ZERO)
		if k < last:
			var i := k * 2
			indices.append_array(PackedInt32Array([i, i + 2, i + 1, i + 1, i + 2, i + 3]))
	return WaterReachesScript.sheets_mesh(vertices, colours, uvs, uvs, indices)

static func pool_material() -> Material:
	return MaterialLibrary.standard(Color.WHITE, 0.1, MaterialLibrary.CULL_OFF | MaterialLibrary.VERTEX_COLOURS)

static func pool_mesh(fall: Dictionary) -> ArrayMesh:
	var out: Vector3 = fall["out"]
	var along := Vector3(-out.z, 0.0, out.x)
	var scale: float = float(fall["scale"])
	var section: PackedVector3Array = fall["profile"]
	var reach: float = POOL_DEPTH * scale
	var centre: Vector3 = section[section.size() - 1] + out * reach * 0.8 + Vector3.UP * LIFT * 0.5 * scale
	var half: float = float(fall["width"]) * POOL_SPREAD
	var basin := TypedRead.num(fall, "basin")
	if basin > 0.0:
		reach = basin * 0.65
		centre = section[section.size() - 1] + out * basin * BASIN_CENTRE
		half *= 1.35
	var tint: Color = fall["tint"]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color(tint.r * DEEP.r, tint.g * DEEP.g, tint.b * DEEP.b))
	tool.set_normal(Vector3.UP)
	tool.add_vertex(centre)
	for k: int in range(POOL_SEGMENTS):
		var angle: float = TAU * k / POOL_SEGMENTS
		var ragged: float = 1.0 + (hashed(centre, 1300 + k) - 0.5) * RAGGED
		tool.set_color(Color(tint.r * DEEP.r, tint.g * DEEP.g, tint.b * DEEP.b))
		tool.set_normal(Vector3.UP)
		var radial := Vector2(cos(angle), sin(angle))
		if basin > 0.0:
			radial /= maxf(absf(radial.x), absf(radial.y))
			ragged = 1.0
		tool.add_vertex(centre + (along * radial.x * half + out * radial.y * reach) * ragged)
	for k: int in range(POOL_SEGMENTS):
		tool.add_index(0)
		tool.add_index(1 + k)
		tool.add_index(1 + (k + 1) % POOL_SEGMENTS)
	return GpuReadback.shown(tool)

static func warm_drawn() -> Array[Dictionary]:
	var fall: Dictionary = {"out": Vector3.LEFT, "lip": Vector3.ZERO, "scale": 1.0, "width": 2.0, "drop": 1.6, "tint": Color.WHITE,
		"profile": PackedVector3Array([Vector3(1.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0), Vector3(-0.5, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)])}
	var sheet := MeshInstance3D.new()
	sheet.mesh = sheet_mesh(fall)
	sheet.material_override = MaterialLibrary.shaded(SHADER)
	var hole := MeshInstance3D.new()
	hole.mesh = opening_mesh(fall)
	hole.material_override = OpeningDark.fan()
	var face := MeshInstance3D.new()
	face.mesh = face_mesh(fall)
	face.material_override = face_material()
	return [{"piece": sheet}, {"piece": crash_of(fall)}, {"piece": hole}, {"piece": face}]

static func face_material() -> Material:
	return MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.CULL_OFF | MaterialLibrary.VERTEX_COLOURS)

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

static func opening_at(fall: Dictionary) -> Array:
	var out: Vector3 = fall["out"]
	var scale: float = float(fall["scale"])
	var section: PackedVector3Array = fall["profile"]
	var foot_y: float = section[section.size() - 1].y
	var at: Vector3 = face_point(fall)
	var base := Vector3(at.x, foot_y - SINK * scale, at.z) + out * OPENING_OFF * scale
	var reach_lip: Vector3 = fall.get("reach_lip", Vector3(NAN, NAN, NAN))
	if bool(fall.get("reaches", false)) and not is_nan(reach_lip.x):
		out = fall["reach_out"]
		base = Vector3(reach_lip.x, foot_y - SINK * scale, reach_lip.z) - out * REACH_BEHIND * scale
	return [base, out]

static func opening_mesh(fall: Dictionary) -> ArrayMesh:
	var placed: Array = opening_at(fall)
	var scale: float = float(fall["scale"])
	var high: float = minf(float(fall["drop"]) * OPENING_SHARE, OPENING_HIGH * scale) + SINK * scale
	var half: float = minf(float(fall["width"]) * 0.32, (high - SINK * scale) * OPENING_ASPECT)
	return OpeningDark.arch_fan(placed[0], placed[1], half, high)

static func hole_mesh(fall: Dictionary) -> ArrayMesh:
	var out: Vector3 = fall["out"]
	var scale: float = float(fall["scale"])
	var base: Vector3 = (fall["lip"] as Vector3) + out * OPENING_OFF * scale + Vector3.DOWN * 0.1 * scale
	var high: float = float(fall["hole_high"]) * scale
	var recess: Dictionary = fall.get("recess", {})
	var lip: Vector3 = fall["lip"]
	var lean: float = TypedRead.num(fall, "lean")
	var onto_rock := func(point: Vector3) -> Vector3:
		var rise: float = point.y - lip.y
		var face: float = face_at(recess, (point - base).dot(Vector3(-out.z, 0.0, out.x)), point.y + float(recess["base"]))
		return point - out * (face - float(recess["face"]) - lean * rise)
	return OpeningDark.arch_fan(base, out, float(fall["width"]) * HOLE_SPAN, high, Callable() if recess.is_empty() else onto_rock)

static func face_mesh(fall: Dictionary) -> ArrayMesh:
	var placed: Array = opening_at(fall)
	var out: Vector3 = placed[1]
	var along := Vector3(-out.z, 0.0, out.x)
	var scale: float = float(fall["scale"])
	var section: PackedVector3Array = fall["profile"]
	var base: Vector3 = placed[0] - out * FACE_BACK * scale
	var top: float = section[0].y - 0.08 * scale - base.y
	var fed := TypedRead.flag(fall, "fed")
	var half: float = float(fall["width"]) * 0.5 * FACE_WIDTH
	var cliff := TypedRead.flag(fall, "wall") and TypedRead.num(fall, "drop") > WALL_HIGH * scale
	var columns: int = 16 if cliff else 10
	var front: int = 4
	var rows: int = front * 2 if cliff else front
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(rows + 1):
		for column: int in range(columns + 1):
			var u: float = float(column) / columns
			var v: float = float(mini(row, front)) / front
			var salt: int = 1100 + row * 32 + column
			var x: float = lerpf(-half, half, u) * (1.0 + (hashed(base, salt) - 0.5) * 0.12 * float(column % columns == 0))
			var y: float = top * v - (hashed(base, salt + 7) * 0.12 * scale if row == front else 0.0)
			var push: float = hashed(base, salt + 13) * 0.22 * scale * float(row > 0)
			var shade: float = 0.85 + hashed(base, salt + 19) * 0.25
			if cliff:
				var back := float(maxi(row - front, 0)) / front
				var shoulder := smoothstep(0.55, 1.0, absf(u * 2.0 - 1.0))
				var crag := hashed(base, salt + 31)
				if fed:
					x *= 1.85 + 0.4 * back + 0.12 * crag
					push += Grid.SIZE * scale * back + shoulder * (0.55 + crag) * scale
					y += (0.8 + crag) * shoulder * v * scale
					y *= (1.0 - smoothstep(0.75, 1.0, back)) * (1.0 - smoothstep(0.6, 1.0, shoulder))
				else:
					x *= 1.25 + 0.25 * back + 0.18 * crag
					push += top * (back * 1.45 + shoulder * (0.25 + 0.2 * crag))
					y *= (1.0 - back * back) * (1.0 - shoulder * shoulder)
					y += top * 0.18 * crag * shoulder * v * (1.0 - back) * (1.0 - shoulder)
				shade *= 0.68 + 0.22 * crag + 0.12 * v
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
	return GpuReadback.shown(tool)

static func hashed(point: Vector3, salt: int) -> float:
	var x: int = int(roundf(point.x * 4.0))
	var z: int = int(roundf(point.z * 4.0))
	return ValueHash.cell(x, z, salt)

static func sheet_mesh(fall: Dictionary) -> ArrayMesh:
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
	var fed := TypedRead.flag(fall, "fed")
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
			var bow: float = BOW * scale * (1.0 - pow(2.0 * u - 1.0, 2.0)) * (1.0 - smoothstep(0.0, 0.3, v))
			var wobble: float = (hashed(lip, 100 + row * 16 + column) - 0.5) * 0.12 * scale
			if row < 2:
				wobble += (hashed(lip, 700 + row * 16 + column) - 0.5) * 2.0 * LIP_WANDER * scale * (1.0 - 0.5 * row)
			var point: Vector3 = line[row] + along * x + out * (bow + wobble)
			if fed and row == 0:
				x = lerpf(-half, half, u)
				point = lip + along * x
			elif row == 0:
				point.y += (hashed(lip, 400 + column) - 0.5) * 0.1 * scale
			points.append(point)
			var torn: float = LIP_TEAR * scale * (0.6 * hashed(lip, 900 + column) + pow(2.0 * u - 1.0, 2.0)) \
				* (1.0 - smoothstep(0.0, 2.0 * scale, fallen))
			uvs.append(Vector2(x, fallen if fed else fallen - torn))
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
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func path_of(fall: Dictionary) -> PackedVector3Array:
	var section: PackedVector3Array = fall["profile"]
	var scale: float = float(fall["scale"])
	var line := PackedVector3Array()
	var fed := TypedRead.flag(fall, "fed")
	if fed or str(fall.get("behind", "")) == "opening":
		var edge: int = 0
		for k: int in range(section.size()):
			if section[k].y >= section[0].y - 0.3 * scale:
				edge = k
		var first: int = edge
		while first > 0 and Vector2(section[first - 1].x - section[edge].x, section[first - 1].z - section[edge].z).length() <= FLAT_RUN * scale:
			first -= 1
		for k: int in range(first, edge + 1):
			line.append(section[k] if fed else section[k] + Vector3.UP * LIFT * scale)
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
	var lean: float = TypedRead.num(fall, "lean")
	if lean > 0.0:
		push = maxf(push, lean * (drop + SINK * scale) + (SLOPE_STEP * Grid.SIZE + LIFT) * scale)
	line.append(lip - out * WaterReachesScript.ROLL_BACK * scale + Vector3.UP * WaterReachesScript.ROLL_OVER)
	for row: int in range(ROWS + 1):
		var v: float = float(row) / ROWS
		line.append(lip + out * push * sqrt(v) + Vector3.DOWN * v * (drop + SINK * scale))
	return line

static func crash_of(fall: Dictionary) -> MeshInstance3D:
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
	crash.mesh = GpuReadback.shown(tool)
	crash.material_override = MaterialLibrary.shaded(CRASH_SHADER)
	DrawReach.none(crash)
	crash.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	crash.extra_cull_margin = CRASH_MARGIN
	DrawReach.camera_end(crash, SPRAY_REACH)
	return crash

const CRASH_MARGIN: float = 8.0

func falls_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for fall: Dictionary in falls:
		if id in (fall["rooms"] as Array):
			found.append(fall)
	return found
