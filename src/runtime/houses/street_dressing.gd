class_name StreetDressing
extends RefCounted

const SIDEWALK_WIDTH: float = 1.65
const SIDEWALK_HEIGHT: float = 0.14
const CURB_WIDTH: float = 0.28
const CURB_HEIGHT: float = 0.18
const HALF := Grid.SIZE * 0.5
const DROP_LENGTH := 0.85
const ACROSS_STEPS := 4
const BLOCK := 1.45
const SWELL_MOST := 0.03
const LOOSE: Array[String] = ["gravel", "earth", "sand"]
const FLOWERS: Array[String] = ["flower_yellow", "flower_purple", "fern", "flower_yellow"]
const FLOWER_STEP := 0.55
const FLOWER_BAND := 0.9
const SLAB_REACH := 0.8
const RUN_MIN := SIDEWALK_WIDTH + CURB_WIDTH * 0.5 + DROP_LENGTH

static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.is_zero_approx():
		return
	var flip := normal.dot(out) < 0
	tool.set_normal(-normal if flip else normal)
	tool.add_vertex(a)
	tool.add_vertex(c if flip else b)
	tool.add_vertex(b if flip else c)

static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_triangle(tool, a, b, c, out)
	_triangle(tool, a, c, d, out)

static func breadth(catalogue: MapCatalogue, id: String) -> Vector2:
	return RectIndex.room_units(catalogue.layout, id) if catalogue != null and catalogue.layout != null and catalogue.room_table.has(id) else Vector2.ONE

# Return to the ordinary curb at a square. Matching street ends use the
# same width from either room. Keep the centre line free at the tightest point.
static func lane_edge(profile: Vector4, along: float, across: float = 1.0) -> float:
	var end := profile.x if along < 0 else profile.z
	var t := clampf(absf(along) / HALF, 0.0, 1.0)
	if end > 0.0:
		return lerpf(profile.y, end, t) * 0.5
	return lerpf(profile.y * 0.5, maxf(profile.y * 0.5, HALF * across - SIDEWALK_WIDTH - CURB_WIDTH * 0.5), smoothstep(0.0, 1.0, t))

static func ordinary_edge(units: float) -> float:
	return HALF * units - SIDEWALK_WIDTH - CURB_WIDTH * 0.5

static func is_plated(lane: Vector4, units: float) -> bool:
	for step: int in range(-8, 9):
		if ordinary_edge(units) - lane_edge(lane, float(step), units) > SIDEWALK_WIDTH:
			return true
	return false

static func fronted(profile: Dictionary, across: int, sign: float) -> bool:
	var fronts := TypedRead.dict(profile, "fronts")
	for side: int in range(Grid.SIDES.size()):
		var normal: Vector3 = RectIndex.side_normal(side)
		if is_equal_approx(normal[across], sign) and fronts.has(Grid.SIDES[side]):
			return true
	return false

static func keeps_width(profile: Dictionary, lane: Vector4, across: int, sign: float, units: float) -> bool:
	return lane.y > 0.0 and not fronted(profile, across, sign) and is_plated(lane, units)

static func lane_bend(catalogue: MapCatalogue, id: String) -> Vector2:
	var lane := HouseKitCrown.street_widths(id)
	var bend := Vector2.ZERO
	if lane.y <= 0.0 or catalogue == null or catalogue.layout == null:
		return bend
	var first := 0 if lane.w > 0.5 else 1
	var plot := breadth(catalogue, id)
	for end: int in range(2):
		var side := first + end * 2
		if (lane.x if end == 0 else lane.z) > 0.0:
			bend[end] = RoomAttach.face_opening(HouseDoor.known_face(catalogue, id, Grid.SIDES[side]), side, plot, 1.0).x
	return bend

static func bent_edge(lane: Vector4, bend: Vector2, side: int, along: float, plot: Vector2 = Vector2.ONE) -> float:
	var edge := lane_edge(lane, along, plot[side % 2])
	var offset := bend.x if along < 0.0 else bend.y
	if offset == 0.0:
		return edge
	var reach := HALF * plot[1 - side % 2]
	var wide := lane.x if along < 0.0 else lane.z
	var out := absf(along) * plot[1 - side % 2]
	var slope := RoadLines.road_bend_slope(offset, reach, wide, out)
	return edge * sqrt(1.0 + slope * slope) + RoadLines.road_bend(offset, reach, wide, out) * (-1.0 if side < 2 else 1.0)

static func flank_edge(profile: Dictionary, lane: Vector4, bend: Vector2, side: int, along: float, plot: Vector2) -> float:
	if bend.is_zero_approx() and not TypedRead.text(profile, "bay_kit").is_empty():
		var flare := clampf((HALF - absf(along)) / RUN_MIN, 0.0, 1.0)
		along = signf(along) * HALF * (1.0 - flare)
	var edge := bent_edge(lane, bend, side, along, plot)
	var axis: int = 2 if side % 2 == 1 else 0
	if keeps_width(profile, lane, axis, signf(RectIndex.side_normal(side)[axis]), plot[side % 2]):
		return maxf(edge, ordinary_edge(plot[side % 2]))
	return edge

static func in_lane(lane: Vector4, bend: Vector2, at: Vector3, radius: float, plot: Vector2) -> bool:
	var across := 2 if lane.w > 0.5 else 0
	var first := int(lane.w)
	var from_middle := at[across] * plot[first]
	return from_middle < bent_edge(lane, bend, first + 2, at[2 - across], plot) + radius \
		and -from_middle < bent_edge(lane, bend, first, at[2 - across], plot) + radius

static func section(view: MapRoomView, at: Vector3, inward: Vector3, raised: bool) -> PackedVector3Array:
	return Kerb.new(view).section(at, inward, raised)

class Kerb:
	var room: MapRoomView
	var plot: Vector2
	var lane: Vector4
	var bend: Vector2
	var profile: Dictionary
	var loose: bool
	var runs: Array[Array] = []

	func _init(view: MapRoomView) -> void:
		room = view
		plot = StreetDressing.breadth(view.catalogue_of(), view.id)
		lane = HouseKitCrown.street_widths(view.id)
		bend = StreetDressing.lane_bend(view.catalogue_of(), view.id)
		profile = HouseKitCrown.street_profile(view.id)
		loose = StreetDressing.paving_of(view) in ["earth", "sand"]

	func section(at: Vector3, inward: Vector3, raised: bool) -> PackedVector3Array:
		return StreetDressing.shape(plot, Vector4.ZERO if flank_is_open(at) else lane, bend, profile, loose, at, inward, raised, ground)

	func ground(point: Vector3) -> float:
		return DrawnGround.in_room(room, point)

	func flank_is_open(at: Vector3) -> bool:
		var across := 2 if lane.w > 0.5 else 0
		if lane.y <= 0.0 or room.catalogue_of() == null or not is_equal_approx(absf(at[2 - across]), HALF):
			return false
		if runs.is_empty():
			runs = StreetDressing.pavement_runs(room.id, room.catalogue_of())
		var first := 1 if lane.w > 0.5 else 0
		return runs[first if at[across] < 0.0 else first + 2].is_empty()

static func shape(plot: Vector2, lane: Vector4, bend: Vector2, profile: Dictionary, loose: bool, at: Vector3, inward: Vector3, raised: bool, ground: Callable) -> PackedVector3Array:
	var within := inward / Vector3(plot.x, 1.0, plot.y)
	var lip := at + within * (SIDEWALK_WIDTH - CURB_WIDTH * 0.5)
	var toe := at + within * (SIDEWALK_WIDTH + CURB_WIDTH * 0.5)
	if lane.y > 0.0:
		var across := 2 if lane.w > 0.5 else 0
		if is_equal_approx(absf(at[across]), HALF) and absf(inward[across]) > 0.99:
			var wide := plot.y if across == 2 else plot.x
			var side := int(lane.w) + (0 if at[across] < 0.0 else 2)
			var edge := flank_edge(profile, lane, bend, side, toe[2 - across], plot)
			toe[across] = signf(at[across]) * edge / wide
			lip[across] = signf(at[across]) * (edge + CURB_WIDTH) / wide
	var at_height: float = ground.call(at)
	var lip_height: float = ground.call(lip)
	var toe_height: float = ground.call(toe)
	at.y = at_height
	lip.y = lip_height
	toe.y = toe_height
	if raised:
		var between := PackedFloat32Array()
		for step: int in range(1, ACROSS_STEPS):
			var here: float = ground.call(at.lerp(lip, float(step) / ACROSS_STEPS))
			between.append(here)
		var over := swell(at.y, between, lip.y)
		at.y += over
		lip.y += over
	if raised and loose:
		return PackedVector3Array([at, at + Vector3.UP * 0.075, lip + Vector3.UP * 0.05, lip + Vector3.UP * 0.05, toe, toe])
	var slab := Vector3.UP * (SIDEWALK_HEIGHT if raised else 0.0)
	var curb := Vector3.UP * (CURB_HEIGHT if raised else 0.0)
	return PackedVector3Array([at, at + slab, lip + slab, lip + curb, toe + curb, toe])

static func swell(from: float, between: PackedFloat32Array, to: float) -> float:
	var over := 0.0
	for step: int in range(between.size()):
		over = maxf(over, between[step] - lerpf(from, to, float(step + 1) / (between.size() + 1)))
	return over

static func slab_line(ground: MapRoomView, edge_points: PackedVector3Array, steps: int) -> PackedVector3Array:
	var from := edge_points[1]
	var to := edge_points[2]
	var over_from := from.y - DrawnGround.in_room(ground, from)
	var over_to := to.y - DrawnGround.in_room(ground, to)
	var line := PackedVector3Array()
	for step: int in range(steps + 1):
		var part := float(step) / steps
		var at := from.lerp(to, part)
		at.y = DrawnGround.in_room(ground, at) + lerpf(over_from, over_to, part)
		line.append(at)
	return line

static func strip(walk: SurfaceTool, curb: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, tone: float = 1.0, ground: MapRoomView = null) -> void:
	walk.set_color(Color(tone, tone, tone, 1))
	curb.set_color(Color(tone, tone, tone, 1))
	var across := a[5] - a[0] + b[5] - b[0]
	across.y = 0.0
	_quad(walk, a[0], b[0], b[1], a[1], -across)
	if ground == null:
		_quad(walk, a[1], b[1], b[2], a[2], Vector3.UP)
	else:
		var steps := maxi(1, ceili(maxf(a[1].distance_to(a[2]), b[1].distance_to(b[2])) / SLAB_REACH))
		var near := slab_line(ground, a, steps)
		var far := slab_line(ground, b, steps)
		for step: int in range(steps):
			_quad(walk, near[step], far[step], far[step + 1], near[step + 1], Vector3.UP)
	_quad(curb, a[2], b[2], b[3], a[3], -across)
	_quad(curb, a[3], b[3], b[4], a[4], Vector3.UP)
	_quad(curb, a[4], b[4], b[5], a[5], across)

static func smooth_run(view: MapRoomView, start: Vector3, finish: Vector3, length: float) -> bool:
	var steps := maxi(2, roundi(length / BLOCK) * 2)
	var last := DrawnGround.in_room(view, start)
	var middle := last
	for step: int in range(1, steps + 1):
		var here := DrawnGround.in_room(view, start.lerp(finish, float(step) / steps))
		if step % 2 == 0:
			if absf(middle - (last + here) * 0.5) > SWELL_MOST:
				return false
			last = here
		else:
			middle = here
	return true

static func laid_run(kerb: Kerb, walk: SurfaceTool, curb: SurfaceTool, start: Vector3, finish: Vector3,
		start_dir: Vector3, end_dir: Vector3) -> void:
	var view := kerb.room
	var length := ((finish - start) * Vector3(kerb.plot.x, 1.0, kerb.plot.y)).length()
	var blocks := maxi(1, roundi(length / (BLOCK if smooth_run(view, start, finish, length) else BLOCK / 3.0)))
	if is_equal_approx(start.distance_to(finish), Grid.SIZE) and kerb.lane.y > 0.0:
		blocks += blocks % 2
	var previous := kerb.section(start, start_dir, true)
	var loose := kerb.loose
	var ground: MapRoomView = view if kerb.bend != Vector2.ZERO else null
	var seed := (view.id + str(start)).hash()
	for i: int in range(blocks):
		var tone := 0.81 + 0.19 * float(hash(seed + i) & 255) / 255.0
		var last := i == blocks - 1
		var cut := float(i + 1) / blocks
		var stop := cut if last or loose else cut - 0.023 / length
		var edge := kerb.section(start.lerp(finish, stop), start_dir.lerp(end_dir, stop), true)
		strip(walk, curb, previous, edge, 1.0 if loose else tone, ground)
		if loose:
			previous = edge
		elif not last:
			var joint := kerb.section(start.lerp(finish, cut), start_dir.lerp(end_dir, cut), true)
			for index: int in range(1, 5):
				joint[index].y -= 0.014
			strip(walk, curb, edge, joint, 0.48, ground)
			var next := cut + 0.023 / length
			previous = kerb.section(start.lerp(finish, next), start_dir.lerp(end_dir, next), true)
			strip(walk, curb, joint, previous, 0.65, ground)


static func front_runs(face: Dictionary, tangent: Vector3, long: float = 1.0) -> Array[Vector2]:
	var half := Grid.SIZE * 0.5
	if face.is_empty():
		return [Vector2(-half, half)]
	var middle := WayObject.window_transform(face).origin.dot(tangent)
	var clearance := TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 + CURB_WIDTH
	clearance /= long
	var runs: Array[Vector2] = []
	if middle - clearance > -half + RUN_MIN / long:
		runs.append(Vector2(-half, middle - clearance))
	if middle + clearance < half - RUN_MIN / long:
		runs.append(Vector2(middle + clearance, half))
	return runs


static func _runs(catalogue: MapCatalogue, id: String, side: int, placing := false) -> Array[Vector2]:
	var direction := Grid.SIDES[side]
	var face := {}
	var kept := HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, direction), id)
	if (placing or not kept) and not catalogue.room_table.leads(id, direction).is_empty():
		face = HouseDoor.entry_face(catalogue, id, direction)
		var far := TypedRead.text(face, "far")
		if far.is_empty() or BakedRooms.sky(catalogue, far) != BakedRooms.ROOFED:
			return []
		if catalogue.layout.frame_of(far) != catalogue.layout.frame_of(id):
			return []
	var tangent := Vector3.RIGHT if side % 2 else Vector3.BACK
	var long := breadth(catalogue, id)[1 - side % 2]
	var runs := front_runs(face, tangent, long)
	return shared_runs(runs, front_runs(painted_before(catalogue, id, side), tangent, long)) if placing else runs

static func painted_before(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var finishes := BuildingIndex.resolved(catalogue, "finishes")
	for other: String in catalogue.layout.beside(id, side):
		var wide := HouseWays.painted_leaf(TypedRead.dict(TypedRead.dict(finishes, other), "plan"), other, (side + 2) % 4)
		if wide <= 0.0:
			wide = HouseKitRoofs.painted_leaf(catalogue.layout, other, (side + 2) % 4)
		if wide > 0.0:
			var apart := (catalogue.layout.centre_of(other) - catalogue.layout.centre_of(id)) * Grid.SIZE / breadth(catalogue, id)
			return {"window": {"at": [apart.x, apart.y], "width": wide}}
	return {}

static func shared_runs(runs: Array[Vector2], others: Array[Vector2]) -> Array[Vector2]:
	var shared: Array[Vector2] = []
	for run: Vector2 in runs:
		for other: Vector2 in others:
			var both := Vector2(maxf(run.x, other.x), minf(run.y, other.y))
			if both.x < both.y:
				shared.append(both)
	return shared

static func is_street(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.layout.terrain_of(id) == "CITY" and BakedRooms.sky(catalogue, id) == BakedRooms.OPEN \
		and TypedRead.dict(BakedRooms.record(catalogue, id, "look"), "stands_on").is_empty() \
		and not catalogue.layout.is_bridge(id) and not BakedRooms.flag(catalogue, id, "natural_city") \
		and PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, id)).get("kind") != "embankment"

static func reaches(runs: Array, end: int) -> bool:
	for run: Vector2 in runs:
		if (run.x == -HALF if end < 2 else run.y == HALF):
			return true
	return false

static func _incoming(catalogue: MapCatalogue, id: String, across: int, along: int) -> bool:
	var targets := catalogue.room_table.leads(id, Grid.SIDES[across])
	for other: String in catalogue.layout.beside(id, across):
		if other in targets and is_street(catalogue, other) and reaches(_runs(catalogue, other, along), (across + 2) % 4):
			return true
	return false

# The shell and its street edge read the same resolved floor. A room's
# floor takes precedence over the street inherited from its area.
static func paving_of(view: MapRoomView) -> String:
	if view.shell_facts == null:
		return ""
	var look := view.shell_facts.floor
	var floor := TypedRead.text(look, MaterialFacts.FLOOR)
	return TypedRead.text(look, MaterialFacts.STREET) if floor.is_empty() else floor

static func side_ground(view: MapRoomView, side: int) -> Material:
	var catalogue := view.catalogue_of()
	if is_street(catalogue, view.id) and not (pavement_runs(view.id, catalogue)[side] as Array).is_empty():
		var finish := edge_finish(paving_of(view), false)
		return HouseScans.shared_for(finish[0], finish[1])
	return RoomAttach.floor_look(view)

static func edge_material(surface: String, curb: bool, shader: Shader = HouseScans.RELIEF_SHADER) -> Material:
	var finish := edge_finish(surface, curb)
	return HouseScans.material_for(finish[0], finish[1], shader)

static func edge_finish(surface: String, curb: bool) -> PackedStringArray:
	match surface:
		"gravel":
			return ["stone", "d7d0bc"] if curb else ["earth", "c4bcaa"]
		"earth":
			return ["earth", "80674b" if curb else "917859"]
		"sand":
			return ["earth", "b3a17d" if curb else "c7b690"]
		"planks":
			return ["timber", "705339"] if curb else ["boards", "886a49"]
	return ["cut_stone", "625f59" if curb else "6e6b64"]

const FENCES := "res://data/house_kit/street_fences.json"

static func fence_side(catalogue: MapCatalogue, edge: String, room: String) -> int:
	var layout := catalogue.layout
	var found := -1
	var faces := SidePieces.sides_of(edge)
	if faces.size() != 2:
		return -1
	for face: Array in faces:
		var id := str(face[0])
		var side := TypedRead.int_val(face[1])
		if side < 0 or not layout.room_table.has(id) or not is_equal_approx(layout.scale_of(id), 1.0) or BakedRooms.sky(catalogue, id) != BakedRooms.OPEN:
			return -1
		if not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty():
			return -1
		if id == room:
			found = side
	var near := TypedRead.int_val(faces[0][1])
	if near != (TypedRead.int_val(faces[1][1]) + 2) % 4 \
			or RectIndex.stretch_between(layout.rect_of(str(faces[0][0])), layout.rect_of(str(faces[1][0])), near) == Vector2.ZERO:
		return -1
	return found

static func fenced(catalogue: MapCatalogue, room: String, side: int, fences: Dictionary = JsonFile.fixed(FENCES)) -> bool:
	for edge: String in fences:
		if TypedRead.num(TypedRead.dict(fences, edge), "height") > 0.0 and fence_side(catalogue, edge, room) == side:
			return true
	return false

static func replaces_fence(catalogue: MapCatalogue, room: String, at: Vector3) -> bool:
	var fences: Dictionary = JsonFile.fixed(FENCES)
	for edge: String in fences:
		if TypedRead.num(TypedRead.dict(fences, edge), "height") <= 0.0:
			continue
		var side := fence_side(catalogue, edge, room)
		if side < 0:
			continue
		var across := breadth(catalogue, room)[side % 2]
		if at.dot(RectIndex.side_normal(side)) >= HALF - SIDEWALK_WIDTH / across - CURB_WIDTH / across:
			return true
	return false

static func open_edge(profile: Vector4, side: int, across: float = 1.0) -> float:
	if profile.y <= 0.0:
		return HALF * across - SIDEWALK_WIDTH - CURB_WIDTH * 0.5
	return lane_edge(profile, HALF if side >= 2 else -HALF, across)

static func way_on(catalogue: MapCatalogue, id: String, side: int, placing := false) -> Dictionary:
	var face := HouseDoor.entry_face(catalogue, id, Grid.SIDES[side]) if placing else HouseDoor.known_face(catalogue, id, Grid.SIDES[side])
	var far := TypedRead.text(face, "far")
	if far.is_empty() or catalogue.layout.frame_of(far) != catalogue.layout.frame_of(id) or not is_street(catalogue, far):
		return face
	var kind := TypedRead.text(WayRecords.side_row(catalogue, id, Grid.SIDES[side]), "kind")
	if not kind.is_empty() and kind != "open":
		return face
	var beyond := HouseKitCrown.street_widths(far)
	if beyond.y > 0.0 and side % 2 == int(beyond.w):
		return face
	var window := TypedRead.dict(face, "window").duplicate()
	window["width"] = maxf(TypedRead.num(window, "width"), open_edge(beyond, (side + 2) % 4, breadth(catalogue, far)[1 - side % 2]) * 2.0)
	var whole := face.duplicate()
	whole["window"] = window
	return whole

static func pavement_runs(id: String, catalogue: MapCatalogue, placing := false) -> Array[Array]:
	var runs: Array[Array] = []
	var lane := HouseKitCrown.street_widths(id)
	for side: int in range(4):
		if lane.y > 0.0 and side % 2 == int(lane.w):
			var face := way_on(catalogue, id, side, placing)
			if not face.is_empty() and not TypedRead.flag(face, "secret"):
				runs.append(front_runs(face, Vector3.RIGHT if side % 2 else Vector3.BACK, breadth(catalogue, id)[1 - side % 2]))
				continue
		runs.append(_runs(catalogue, id, side, placing))
	return runs

# Reserve the post's whole foot on the flat part of the walk. Avoid
# ramps, corner mitres and the central path to each doorway.
static func lamp_sites(run: Vector2, radius: float, long: float = 1.0) -> Array[float]:
	var low := maxf(-HALF + RUN_MIN / long, run.x + DROP_LENGTH / long + radius / long)
	var high := minf(HALF - RUN_MIN / long, run.y - DROP_LENGTH / long - radius / long)
	var sites: Array[float] = []
	if low > high or 2.0 * radius > SIDEWALK_WIDTH - CURB_WIDTH * 0.5:
		return sites
	for along: float in [low, high, (low + high) * 0.5]:
		if not sites.has(along):
			sites.append(along)
	return sites

static func lamp_edge(profile: Dictionary, lane: Vector4, bend: Vector2, side: int, along: float, reach: float, plot: Vector2) -> float:
	if lane.y <= 0.0 or side % 2 != int(lane.w):
		return ordinary_edge(plot[side % 2])
	return maxf(flank_edge(profile, lane, bend, side, along - reach, plot), flank_edge(profile, lane, bend, side, along + reach, plot))

static func post_slot(id: String, view: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3], preferred: Dictionary) -> Dictionary:
	var runs := pavement_runs(id, catalogue, true)
	if runs.all(func(side: Array) -> bool: return side.is_empty()):
		return preferred
	var lane := HouseKitCrown.street_widths(id)
	var profile := HouseKitCrown.street_profile(id)
	var bend := lane_bend(catalogue, id)
	var plot := breadth(catalogue, id)
	var radius := TypedRead.num(spec, "footprint")
	var target: Vector3 = preferred.get("position", Vector3.ZERO)
	var nearest := INF
	var result := {}
	var level := 0.06 if view != null and paving_of(view) in ["earth", "sand"] else SIDEWALK_HEIGHT
	if view != null and village_lane(BakedRooms.word(catalogue, id, "culture"), paving_of(view)):
		level = 0.0
	for side: int in range(4):
		var normal: Vector3 = RectIndex.side_normal(side)
		var tangent: Vector3 = RectIndex.side_normal(3 - side % 2)
		var long := plot[1 - side % 2]
		var across := HALF * plot[side % 2]
		for run: Vector2 in runs[side]:
			for along: float in lamp_sites(run, radius, long):
				var edge := lamp_edge(profile, lane, bend, side, along, radius / long, plot)
				var reach := maxf(across - 1.1, edge + CURB_WIDTH + radius + 0.08)
				if reach + radius > across - 0.5:
					continue
				var at := normal * reach / plot[side % 2] + tangent * along + Vector3.UP * level
				var distance := target.distance_squared_to(at)
				var slot := {"position": at, "yaw": PropSlots.facing(-normal), "side": side}
				if distance >= nearest or not PropSlots.unoccupied(at, radius, taken):
					continue
				if view == null or PropSlots.usable(view, slot, spec, taken):
					result = slot
					nearest = distance
	return result

static func village_lane(culture: String, paving: String) -> bool:
	return culture == "hobbit" and paving in LOOSE

static func flower_border(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if not NatureKit.available():
		return
	var plot := breadth(catalogue, view.id)
	var runs := pavement_runs(view.id, catalogue)
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.id + ":flowers").hash()
	var beds: Dictionary[String, Array] = {}
	for side: int in range(4):
		var normal: Vector3 = view.normals[side]
		var tangent: Vector3 = view.normals[3 - side % 2]
		var long := plot[1 - side % 2]
		for run: Vector2 in runs[side]:
			if run.x <= -HALF and run.y >= HALF and not catalogue.room_table.leads(view.id, Grid.SIDES[side]).is_empty():
				continue
			var along := run.x * long + FLOWER_STEP
			while along < run.y * long - FLOWER_STEP:
				var deep := 0.25 + rng.randf() * FLOWER_BAND
				var at := normal * (HALF - deep / plot[side % 2]) + tangent * (along / long)
				at.y = DrawnGround.in_room(view, at)
				var kind := FLOWERS[rng.randi() % FLOWERS.size()]
				if not beds.has(kind):
					beds[kind] = []
				beds[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), at))
				along += FLOWER_STEP * rng.randf_range(0.6, 1.5)
	if beds.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "FlowerBorder"
	view.add_child(holder)
	for kind: String in beds:
		var mesh := NatureMeshes.mesh(kind)
		if mesh == null:
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = beds[kind].size()
		var poses: Array[Transform3D] = []
		poses.assign(beds[kind])
		for index: int in range(poses.size()):
			many.set_instance_transform(index, Placement.base_on_origin(poses[index], mesh.get_aabb()))
		var node: MultiMeshInstance3D = DrawReach.batch(many, FarLevels.bias_of(poses))
		node.name = kind
		node.material_override = view.shaded_material(mesh, 0)
		holder.add_child(node)

static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or catalogue == null or view.bridge or not is_street(catalogue, view.id):
		return
	if village_lane(BakedRooms.word(catalogue, view.id, "culture"), paving_of(view)):
		flower_border(view, catalogue)
		return
	var walk_st := SurfaceTool.new()
	walk_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var kerb := Kerb.new(view)
	var plot := kerb.plot
	var runs := pavement_runs(view.id, catalogue)
	kerb.runs = runs
	for side: int in range(4):
		var n: Vector3 = view.normals[side]
		var first := 1 - side % 2
		var last := first + 2
		var t: Vector3 = view.normals[last]
		var drop := t * DROP_LENGTH / plot[1 - side % 2]
		for run: Vector2 in runs[side]:
			var start := n * HALF + t * run.x
			var finish := n * HALF + t * run.y
			var start_dir := t - n if run.x == -HALF and reaches(runs[first], side) else -n
			var end_dir := -t - n if run.y == HALF and reaches(runs[last], side) else -n
			if run.x > -HALF:
				strip(walk_st, curb_st, kerb.section(start, -n, false), kerb.section(start + drop, -n, true))
				start += drop
			if run.y < HALF:
				strip(walk_st, curb_st, kerb.section(finish - drop, -n, true), kerb.section(finish, -n, false))
				finish -= drop
			laid_run(kerb, walk_st, curb_st, start, finish, start_dir, end_dir)
			any = true
		var adjacent := (side + 1) % 4
		if not runs[side].is_empty() or not runs[adjacent].is_empty():
			continue
		if _incoming(catalogue, view.id, side, adjacent) and _incoming(catalogue, view.id, adjacent, side):
			var other: Vector3 = view.normals[adjacent]
			var corner := (n + other) * HALF
			strip(walk_st, curb_st, kerb.section(corner, -n, true), kerb.section(corner, -other, true))
			any = true
	if not any:
		return
	var holder := Node3D.new()
	holder.name = "StreetDressing"
	view.add_child(holder)
	var surface := paving_of(view)
	var walk_mesh: ArrayMesh = GpuReadback.made(walk_st)
	if walk_mesh.get_surface_count() > 0:
		var walk := MeshInstance3D.new()
		walk.name = "Sidewalks"
		walk.mesh = walk_mesh
		walk.material_override = edge_material(surface, false)
		DrawReach.none(walk)
		walk.set_meta(StandClear.WALKABLE, true)
		holder.add_child(walk)
	var curb_mesh: ArrayMesh = GpuReadback.made(curb_st)
	if curb_mesh.get_surface_count() > 0:
		var curb := MeshInstance3D.new()
		curb.name = "Curbs"
		curb.mesh = curb_mesh
		curb.material_override = edge_material(surface, true)
		DrawReach.none(curb)
		curb.set_meta(StandClear.WALKABLE, true)
		holder.add_child(curb)

static func bank_section(view: MapRoomView, at: Vector2, outward: Vector2, radius: float, scale: Vector2) -> PackedVector3Array:
	var centre := Vector3(at.x / scale.x, 0, at.y / scale.y)
	var axis := Vector3(outward.x / scale.x, 0, outward.y / scale.y)
	var edge := centre + axis * radius
	edge.y = DrawnGround.in_room(view, centre)
	var cap := edge + Vector3.UP * 0.08
	var lip := cap + axis * 0.65
	return PackedVector3Array([edge + Vector3.DOWN * 2.6, cap, lip, lip + axis * 0.45 + Vector3.DOWN * 2.7])

static func embankment(view: MapRoomView, spec: Dictionary) -> void:
	if spec.get("kind") != "embankment" or spec.get("material") != "stone" or spec.get("condition") == "ruined":
		return
	var road := view.ground_facts.road_lines
	var widths: Vector4 = road["widths"]
	var edges: Vector4 = road["edges"]
	var styles: Vector4 = road["styles"]
	var offsets: Vector4 = road["offsets"]
	var reach: Vector2 = road["reach"]
	var scale: Vector2 = road["scale"]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var built := false
	for part: Dictionary in road["parts"]:
		var sides: Array = part["sides"]
		if sides.size() != 2:
			continue
		var line := RoadLines.road_line(part, widths, styles, offsets, reach, 0.6)
		for hand: float in [-1.0, 1.0]:
			var prev := PackedVector3Array()
			for i: int in line.size():
				var along := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
				var outward := along.normalized().orthogonal() * hand
				var span := lerpf(edges[sides[0]], edges[sides[1]], float(i) / (line.size() - 1))
				var next := bank_section(view, line[i], outward, span * 0.5, scale)
				if not prev.is_empty():
					var face := Vector3(outward.x, 0, outward.y)
					_quad(tool, prev[0], prev[1], next[1], next[0], -face)
					_quad(tool, prev[1], prev[2], next[2], next[1], Vector3.UP)
					_quad(tool, prev[2], prev[3], next[3], next[2], face)
					built = true
				prev = next
	if built:
		var bank := MeshInstance3D.new()
		bank.name = "Causeway"
		bank.mesh = GpuReadback.made(tool)
		bank.material_override = edge_material("stone", true)
		bank.set_meta(StandClear.WALKABLE, true)
		DrawReach.none(bank)
		view.add_child(bank)
