class_name PropSlots
extends RefCounted
## Where a prop stands in a room: the slots MapProps.arrange() picks from (against a wall, in a quarter, beside the way in,
## along the edge, in a gap between trees, toward a direction, on the water), what is already taken there, and how a
## hanging thing is hung. Moved out of MapProps (R5 of docs/tasks/optimize/PLAN.md).

## Where a landmark stands: the centre of each quarter of the floor.
const QUADRANT: float = 4.7
## How far out on both axes a quadrant piece `radius` round stands: QUADRANT, or further where it would reach the active area's disc.
static func quadrant_reach(radius: float) -> float: return maxf(QUADRANT, (ActiveArea.RADIUS + radius + 0.05) / sqrt(2.0))
## The grid gap_slots() looks for a gap between trees on.
const GAP_STEP: float = 0.5
## A circle in occupied() wider than this is a tree's crown, which a thing hanging between the trees need only keep
## its trunk clear of (gap_slots()).
const CROWN: float = 2.0
## Where a flag-pole or a tree stands: well into a corner.
const CORNER: float = 6.3
## How far in from a side something beside the way in stands, and how far from the middle
## of that side.
const APPROACH: float = 6.3
const APPROACH_ASIDE: float = 3.2
## The band along the edges where scattered things may stand.
const EDGE_NEAR: float = 3.6
const EDGE_FAR: float = 6.5
## How far a wall prop stands in from the boundary plane. Deeper where the boundary is
## rock or hedgerow, whose pieces reach into the room, than where it is a thin stone wall.
const WALL_INSET: float = 0.75
const ROUGH_INSET: float = 1.5
## Positions along a wall, measured from its middle. The middle itself is used only when
## the side is closed, since on an open side it is the way through.
const WALL_SLOTS: Array[float] = [-5.6, -3.6, 3.6, 5.6]
## Clear space kept between two footprints.
const MARGIN: float = 0.15
## Half the depth of a wall prop, and the radius of the circles its footprint is made of.
const WALL_DEPTH: float = 0.6
## Scattered pieces smaller than this across are ground cover and do not block a prop, and
## neither do these kinds however large the scatter grew them: a chest can stand in grass.
const GROUND_COVER: float = 0.4
const GROUND_COVER_KINDS: Array[String] = ["grass", "grass_large", "reed", "stones", "scree", "slab_grass"]
## Tries at a random edge position before a prop is given up on.
const EDGE_TRIES: int = 24

## How far an accent stands in from a side, beyond its own footprint: a little way off open
## ground, and clear of a wall's or a rock face's pieces, which reach into the room.
const ACCENT_INSET: float = 0.45
## How much further than the lane's own clearance an accent keeps from the middle of a side.
const ACCENT_ASIDE: float = 0.9

## Where an accent stands, from `at`, where it was drawn: against whichever of the two sides of that
## corner of the floor it was nearer, keeping how far along the side it was drawn (though never in
## the side's way through, nor past the corner), or in the corner itself. A side with a way out is
## passed over for one without; with ways out on both, it stands in the corner. The first of these
## that is out of the stairwells and clear of what already stands there, or nothing, and then it
## finds a place along the edge as anything else scattered does. The same room puts it in the same
## place every time: nothing here is random.
static func tucked_slot(room: MapRoomView, sides: Array[Dictionary], at: Array, radius: float,
		taken: Array[Vector3]) -> Dictionary:
	var drawn: Vector3 = pinned_slot(at)["position"]
	var sign_x: float = 1.0 if drawn.x >= 0.0 else -1.0
	var sign_z: float = 1.0 if drawn.z >= 0.0 else -1.0
	var side_x: int = side_towards(room, Vector3(sign_x, 0.0, 0.0))
	var side_z: int = side_towards(room, Vector3(0.0, 0.0, sign_z))
	var reach_x: float = Grid.SIZE / 2 - side_inset(room, sides, side_x) - radius
	var reach_z: float = Grid.SIZE / 2 - side_inset(room, sides, side_z) - radius
	var aside: float = ActiveArea.WAY_HALF + radius + ACCENT_ASIDE
	var along_x: float = clampf(absf(drawn.x), minf(aside, reach_x), reach_x)
	var along_z: float = clampf(absf(drawn.z), minf(aside, reach_z), reach_z)
	var against_x := Vector3(sign_x * reach_x, 0.0, sign_z * along_z)
	var against_z := Vector3(sign_x * along_x, 0.0, sign_z * reach_z)
	var corner := Vector3(sign_x * reach_x, 0.0, sign_z * reach_z)
	var open_x: bool = side_x >= 0 and bool(sides[side_x]["opening"])
	var open_z: bool = side_z >= 0 and bool(sides[side_z]["opening"])
	var candidates: Array[Vector3] = []
	if open_x and open_z:
		candidates = [corner, against_x, against_z]
	elif open_x:
		candidates = [against_z, corner, against_x]
	elif open_z:
		candidates = [against_x, corner, against_z]
	elif absf(drawn.x) >= absf(drawn.z):
		candidates = [against_x, against_z, corner]
	else:
		candidates = [against_z, against_x, corner]
	for point: Vector3 in candidates:
		if in_stairwell(room, point, radius) or not unoccupied(point, radius, taken):
			continue
		return {"position": point, "yaw": facing(-point), "side": -1, "lane_ok": true}
	return {}

## The side of the room whose outward normal is `direction`, or -1.
static func side_towards(room: MapRoomView, direction: Vector3) -> int:
	for side: int in range(room.normals.size()):
		if (room.normals[side] as Vector3).dot(direction) > 0.5:
			return side
	return -1

## How far in from a side an accent keeps, as wall_slots() judges the side: a stone wall is thin, a
## hedge or rock face reaches into the room, open ground is nothing at all.
static func side_inset(room: MapRoomView, sides: Array[Dictionary], side: int) -> float:
	if side < 0 or sides[side]["kind"] == "none":
		return ACCENT_INSET
	var rough: bool = sides[side]["kind"] != "stone" or not room.cave_sides[side].is_empty() or CaveRule.applies_to(room.terrain)
	return (ROUGH_INSET if rough else WALL_INSET) + ACCENT_INSET * 0.5

## Where a hand put a thing: `at` is east, north and optionally height above the floor, in
## the room's own frame. Unless its facing is stated it faces the middle, as a landmark does.
static func pinned_slot(at: Array) -> Dictionary:
	var point := Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))
	var flat := Vector3(point.x, 0.0, point.z)
	return {"position": point, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}

## Whether the room across `side` builds the same kind of way through on its facing side,
## and outranks this room for it.
static func built_across(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, side: int) -> bool:
	var facing_side: String = MapPresentation.SIDES[(side + 2) % 4]
	for neighbor: String in catalogue.layout.beside(room.id, side):
		if neighbor == room.id or int(neighbor) >= int(room.id):
			continue
		for other: String in overlay.room_props(catalogue, neighbor):
			if RoomProps.kind_of(other) == kind and RoomProps.side_of(other) == facing_side:
				return true
	return false

## A slot for a prop of `kind` in room `id` (find_slot()), kept `spacing` (the kind's, in units) from where the same kind
## stands in the rooms round it with a lower number, which choose first (FIX.184; the user, 2026-10-14, at Fornost's
## Market Square: "Two lamps from two different rooms end up right next to each other"). Every street room there has
## its own lamp in its MUME objects, and each stood beside a way in with no look across the border: the lamps of
## Market Square (119803) and Western End of Market Square (3920) stood 3.4 apart, facing each other across it. The
## neighbours' places are worked out as their own builds would choose them (spaced_spots()), not read from whatever
## is built, so a room's lamp stands in the same place whatever was built first. Where nothing keeps the spacing the
## prop stands as before: each room keeps its own lamp. `room` null works the place out without a built room
## (spaced_spots()); `rng` is seeded with `seeded_with` and used as find_slot() would use it.
static func spaced_slot(id: String, catalogue: MapCatalogue, overlay: MapOverlay, room: MapRoomView, sides: Array[Dictionary],
		kind: String, spec: Dictionary, taken: Array[Vector3], rng: RandomNumberGenerator, seeded_with: int, side: int, toward: String,
		memo: Dictionary) -> Dictionary:
	if float(spec.get("spacing", 0.0)) <= 0.0:
		return find_slot(room, sides, spec, taken, rng, side, toward)
	var apart: Array[Vector3] = spaced_from(id, catalogue, overlay, kind, spec, memo)
	if apart.is_empty():
		return find_slot(room, sides, spec, taken, rng, side, toward)
	var kept: Array[Vector3] = taken.duplicate()
	kept.append_array(apart)
	var slot: Dictionary = find_slot(room, sides, spec, kept, rng, side, toward)
	if slot.is_empty():
		rng.seed = seeded_with
		slot = find_slot(room, sides, spec, taken, rng, side, toward)
	return slot

## Circles (x, z, radius) in room `id`'s own frame round where `kind` stands in the rooms beside it and at its corners
## with a lower number (spaced_spots()), each wide enough that a prop of `spec` outside it keeps the kind's `spacing`.
static func spaced_from(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, spec: Dictionary,
		memo: Dictionary) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var layout: MapLayout = catalogue.layout
	if layout == null:
		return result
	var reach: float = float(spec.get("spacing", 0.0)) - float(spec.get("footprint", 0.5)) - MARGIN
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var centre: Vector2 = layout.centre_of(id)
	var seen: Dictionary = {}
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				var neighbour: String = str(other)
				if seen.has(neighbour) or neighbour == id or not neighbour.is_valid_int() or int(neighbour) >= int(id) \
						or not layout.ground.same_band(id, neighbour) or layout.frame_of(neighbour) != frame:
					continue
				seen[neighbour] = true
				# Cells run east and north, a room's own frame east and south.
				var offset: Vector2 = (layout.centre_of(neighbour) - centre) * Grid.SIZE
				for spot: Vector2 in spaced_spots(neighbour, catalogue, overlay, kind, memo):
					result.append(Vector3(offset.x + spot.x, -offset.y + spot.y, reach))
	return result

## Where room `id`'s props of `kind` stand (x, z in its own frame), as build() places them when only the room's own
## sides and its lower neighbours' props of the kind are in the way (spaced_slot()): a hand's place where it has one.
## What else build() keeps clear of (the terrain's scatter, the room's other props) is not known without the room
## built, so a lower room whose lamp had to give way to them may stand elsewhere than said here. Kept in `memo`.
static func spaced_spots(id: String, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, memo: Dictionary) -> Array[Vector2]:
	var memo_key: String = "%s:%s" % [kind, id]
	if memo.has(memo_key):
		return memo[memo_key]
	var result: Array[Vector2] = []
	memo[memo_key] = result
	var mine: Array[Dictionary] = []
	for item: Dictionary in overlay.room_items(catalogue, id):
		if item["origin"] != "seeded" and RoomProps.kind_of(str(item["prop"])) == kind:
			mine.append(item)
	if mine.is_empty():
		return result
	var taken: Array[Vector3] = []
	var sides: Array[Dictionary] = []
	var key: String = ""
	var sky: String = RoomSky.look_sky_of(catalogue, overlay, id)
	for fixed: bool in [true, false]:
		for item: Dictionary in mine:
			if item.has("at") != fixed:
				continue
			var name: String = item["prop"]
			var spec: Dictionary = under_roof(RoomProps.kinds().get(kind, {}), sky, RoomProps.appearance_of(name))
			if fixed:
				var pinned: Vector3 = pinned_slot(item["at"])["position"]
				result.append(Vector2(pinned.x, pinned.z))
				taken.append(Vector3(pinned.x, pinned.z, float(spec.get("footprint", 0.5))))
				continue
			if float(spec.get("spacing", 0.0)) <= 0.0 or str(spec.get("place", "edge")) in ["span", "water", "center"]:
				continue
			if sides.is_empty():
				key = OverlayKeys.stable_key(catalogue, id)
				for side: int in range(4):
					sides.append(MapPresentation.boundary(catalogue, overlay, id, side))
			var toward: String = "" if bool(spec.get("sided", false)) else RoomProps.side_of(name)
			var rng := RandomNumberGenerator.new()
			rng.seed = MapProps.slot_seed(key, item)
			var slot: Dictionary = spaced_slot(id, catalogue, overlay, null, sides, kind, spec, taken, rng, MapProps.slot_seed(key, item),
				-1, toward, memo)
			if slot.is_empty():
				continue
			var point: Vector3 = slot["position"]
			result.append(Vector2(point.x, point.z))
			taken.append_array(footprints(spec, slot))
	return result

## The piece a scatter batch draws, by its name: the terrain's ("Terrain_") and the feature catalogue's (FeatureDressing,
## "Feature_") alike, so a crag stretched tall keeps its own footprint rather than the 1.0 an unknown kind gets.
static func scatter_kind(batch: Node) -> String:
	return String(batch.name).trim_prefix("Terrain_").trim_prefix(FeatureDressing.BATCH_PREFIX)

## Footprints of everything already standing in the room, as (x, z, radius).
##
## Read from the scatter batches rather than recomputed, so it agrees with what is there
## whatever the terrain code decided. Ground relief counts too: a chest on the slope of a
## mound would be half buried. The batches carry their placements as metadata; the
## MultiMesh itself cannot be read back without a renderer, which the headless checks lack.
static func occupied(room: MapRoomView, scatter: bool = true) -> Array[Vector3]:
	var result: Array[Vector3] = CaveFormations.footprints(room) if scatter else ([] as Array[Vector3])
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if not scatter or batch == null or not bool(batch.get_meta("decorative", false)):
			continue
		# What hangs overhead -- a dark wood's roof of leaves -- stands on no floor.
		if bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		if kind in GROUND_COVER_KINDS:
			continue
		var reach: float = 1.0
		if NatureKit.has(kind):
			reach = NatureKit.radius_of(kind)
		elif batch.name == "CavePillars":
			reach = 1.3
		var placements: Array = BatchPoses.of(batch)
		if placements.is_empty() and batch.multimesh != null:
			for i: int in range(batch.multimesh.instance_count):
				placements.append(batch.multimesh.get_instance_transform(i))
		for pose: Transform3D in placements.slice(0, int(batch.get_meta(DialRanks.BASE, placements.size()))):
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			# Ground cover -- a tuft of grass, a small stone -- is not an obstacle. A chest can
			# stand among grass; it cannot stand in a tree.
			if radius < GROUND_COVER:
				continue
			result.append(Vector3(pose.origin.x, pose.origin.z, radius))
	# A town's buildings and the things it leaves in the street are single meshes rather
	# than batches, and a building stands exactly where a wall prop would otherwise go: its
	# front reaches a third of the way into the room from the side it backs onto.
	for group_name: String in ["Frontage", "TownProps"]:
		if not room.has_node(group_name):
			continue
		for child: Node in room.get_node(group_name).get_children():
			var standing := child as MeshInstance3D
			if standing == null or standing.mesh == null:
				continue
			var box: AABB = standing.transform * standing.mesh.get_aabb()
			result.append_array(rect_footprints(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))))
	# What the room's cliffs take of its floor (round 9, MapRoomView.cliff_taken()): the band an upper room's floor is
	# cut back by, and the band a cliff's foot lies on. Props, containers and the room's people keep off both.
	result.append_array(RoomCliffs.cliff_taken(room))
	return result

## Whether a slot stands on the side or at the corner a prop's name says (`toward`), or anywhere when it says none.
static func on_named_side(slot: Dictionary, toward: String) -> bool:
	var direction: Vector3 = toward_direction(toward)
	if direction.is_zero_approx():
		return true
	var point: Vector3 = slot["position"]
	return Vector3(point.x, 0.0, point.z).normalized().dot(direction) > 0.6

## Takes the terrain's scatter (the decorative batches occupied() reads) off the floor under `circles`: each instance
## whose own circle overlaps one is scaled to nothing, in its batch and in the batch's "placements", so that a building
## standing there (a hut, `clears`) has no bush growing through its walls, and later props no longer keep clear of it.
static func clear_scatter(room: MapRoomView, circles: Array[Vector3]) -> void:
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not bool(batch.get_meta("decorative", false)) or bool(batch.get_meta("overhead", false)):
			continue
		var kind: String = scatter_kind(batch)
		var reach: float = NatureKit.radius_of(kind) if NatureKit.has(kind) else 1.0
		var placements: Array = BatchPoses.of(batch)
		for i: int in range(placements.size()):
			var pose: Transform3D = placements[i]
			var radius: float = reach * pose.basis.get_scale().x * DialRanks.floor_share(room, kind, pose.origin)
			if radius <= 0.0:
				continue
			for circle: Vector3 in circles:
				if Vector2(pose.origin.x, pose.origin.z).distance_to(Vector2(circle.x, circle.y)) < radius + circle.z:
					placements[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), pose.origin)
					if batch.multimesh != null and i < batch.multimesh.instance_count:
						batch.multimesh.set_instance_transform(i, placements[i])
					if NatureKit.is_tree(kind): WoodCrowns.drop_on(room, pose.origin)   # a tree's crowns go with it
					break

## A rectangle on the floor as a row of circles along its longer side, each as wide as its
## shorter one: near enough for a building's footprint, without a second kind of shape.
static func rect_footprints(rect: Rect2) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var radius: float = maxf(minf(rect.size.x, rect.size.y) * 0.5, 0.3)
	var along_x: bool = rect.size.x >= rect.size.y
	var length: float = maxf(rect.size.x, rect.size.y)
	var centre: Vector2 = rect.get_center()
	var offset: float = -length * 0.5 + radius
	while true:
		var point: Vector2 = centre + (Vector2(offset, 0.0) if along_x else Vector2(0.0, offset))
		result.append(Vector3(point.x, point.y, radius))
		if offset + radius >= length * 0.5 - 0.001:
			break
		offset = minf(offset + radius * 2.0, length * 0.5 - radius)
	return result

## The circles a prop occupies at a slot. Most props are one circle of the kind's footprint.
## A wall prop is long and thin along the wall -- a fence run, a counter, a bookshelf -- and
## one circle its whole length across would reach far into the room, so it is a row of
## small circles instead, which is near enough a rectangle for everything else to keep out
## of without a second kind of shape.
static func footprints(spec: Dictionary, slot: Dictionary) -> Array[Vector3]:
	var point: Vector3 = slot["position"]
	var radius: float = float(spec.get("footprint", 0.5))   # a littered copy's smaller size is in its spec (MapProps.build())
	var result: Array[Vector3] = []
	if radius <= 0.0:
		return result
	# A long thing -- a wagon and its horse -- is a row of circles as wide as it is, along its own front (+Z).
	var length: float = float(spec.get("length", 0.0))
	if length > radius * 2.0:
		var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
		var reach: float = length * 0.5 - radius
		var steps: int = ceili(reach * 2.0 / radius)
		for i: int in range(steps + 1):
			var centre: Vector3 = point + ahead * (-reach + reach * 2.0 * i / steps)
			result.append(Vector3(centre.x, centre.z, radius))
		return result
	if str(spec.get("place", "edge")) != "wall" or radius <= WALL_DEPTH:
		result.append(Vector3(point.x, point.z, radius))
		return result
	var along: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.RIGHT
	# A wall prop deeper than a shelf -- a hut backed onto the side (`depth`, TODO Y.13) -- takes a row of circles
	# for every WALL_DEPTH * 2 it reaches into the room, from its back at the slot towards the middle.
	var ahead: Vector3 = Basis(Vector3.UP, float(slot["yaw"])) * Vector3.BACK
	var rows: int = maxi(1, ceili(float(spec.get("depth", 0.0)) / (WALL_DEPTH * 2.0)))
	for row: int in range(rows):
		var offset: float = -radius + WALL_DEPTH
		while offset <= radius - WALL_DEPTH + 0.001:
			var centre: Vector3 = point + along * offset + ahead * (row * WALL_DEPTH * 2.0)
			result.append(Vector3(centre.x, centre.z, WALL_DEPTH))
			offset += WALL_DEPTH * 2.0
	return result

## Whether a footprint here would overlap something already placed.
static func unoccupied(point: Vector3, radius: float, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if Vector2(point.x, point.z).distance_to(Vector2(other.x, other.y)) < radius + other.z + MARGIN:
			return false
	return true

## Whether a footprint here would sit in a stairwell, wherever the room's layout puts it (by default
## up in the north-east corner and down in the north-west one; see RoomLayout.placed_ways()).
static func in_stairwell(room: MapRoomView, point: Vector3, radius: float) -> bool:
	# No room built (spaced_spots()): no stairwell known.
	return room != null and RoomExits.in_stairwell(room, point, radius)

## A candidate that is inside the room, off its active area and its ways (RoomArea; a built interior's furniture keeps its own
## slots, the area being most of its floor), the stairs and everything already placed, judged circle by circle. Wall candidates on a closed side may
## sit in that side's approach lane, which leads nowhere.
static func usable(room: MapRoomView, candidate: Dictionary, spec: Dictionary, taken: Array[Vector3]) -> bool:
	var circles: Array[Vector3] = footprints(spec, candidate)
	if circles.is_empty():
		return true
	var lane_ok: bool = bool(candidate.get("lane_ok", false))
	var area: ActiveArea = RoomArea.dressing_of(room)
	for circle: Vector3 in circles:
		var point := Vector3(circle.x, 0.0, circle.y)
		var half: float = Grid.SIZE / 2
		if absf(point.x) + circle.z > half or absf(point.z) + circle.z > half or CaveRoomField.in_rock(room, point, circle.z):
			return false
		if not lane_ok and not area.indoor and not area.keeps_clear(point, circle.z):
			return false
		if in_stairwell(room, point, circle.z):
			return false
		# A long thing also keeps off the room's roads.
		if spec.has("length") and not MapTerrain.fits_road(room, point, circle.z):
			return false
		if not unoccupied(point, circle.z, taken):
			return false
	return true

## The yaw that turns a piece's front (its local +Z) towards a direction.
static func facing(direction: Vector3) -> float:
	return atan2(direction.x, direction.z)

static func find_slot(room: MapRoomView, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], rng: RandomNumberGenerator, side: int = -1, toward: String = "", walled: bool = false) -> Dictionary:
	var place: String = str(spec.get("place", "edge"))
	if place == "center":
		var middle: Variant = moved_slot(room, "center")
		return {"position": middle if middle != null else Vector3.ZERO, "yaw": 0.0, "side": -1}
	if place == "span":
		return span_slot(room, side)
	if side >= 0 and bool(sides[side]["opening"]):
		return portal_slot(room, side)
	var candidates: Array[Dictionary] = []
	var radius: float = float(spec.get("footprint", 0.5))
	var half: float = Grid.SIZE / 2
	match place:
		"wall":
			candidates = wall_slots(room, sides, rng, bool(spec.get("closed_only", false)))
		"quadrant", "middle":
			# A large landmark sits further out, so that its edge still clears the middle; a centre piece first tries the middle.
			candidates = PropMiddle.slots(room, sides, radius, place, rng)
		"corner":
			# A wide crown sits further in, so that its trunk is not in the wall.
			candidates = quadrant_slots(rng, minf(CORNER, half - radius - 0.2), room, "corner")
		"approach":
			candidates = approach_slots(sides, rng)
			candidates.append_array(quadrant_slots(rng, minf(CORNER, half - radius - 0.2), room, "corner"))
		_:
			if spec.has("length"):
				candidates = long_slots(rng, float(spec["length"]), radius)
			else:
				candidates = edge_slots(rng)
	if not toward_direction(toward).is_zero_approx():
		var preferred: Array[Dictionary] = toward_slots(room, sides, toward, place, radius, rng)
		preferred.append_array(nearest_first(candidates, toward_direction(toward)))
		candidates = preferred
	# What hangs at a wall hangs on the wall itself, never across the gap of a way through it (clear_of_opening()).
	var hung: bool = hangs(spec)
	# A waterfront's deck (deck_front) has its quay round it, which keeps its props.
	# (No view for a neighbour's spots, spaced_spots(): nothing to keep to.)
	var deck: Dictionary = span_slot(room) if room != null and room.bridge and room.deck_front.is_empty() else {}
	for candidate: Dictionary in candidates:
		if hung and not clear_of_opening(room, sides, candidate, radius):
			continue
		# In a bridge's room nothing stands beside the deck in the air over what it crosses (stalagmites floating beside Roin's
		# Scar's deck 104262, FEAT.124): only on the deck, straight or turning, or nowhere.
		if not deck.is_empty() and not on_deck(room, deck, candidate, radius):
			continue
		if place == "wall" and way_through(room, int(candidate.get("side", -1))):
			continue
		# Only where a wall stands (`walled`: the second search of something mounted on its wall, build()).
		if walled and not MapProps.walled_slot(room, candidate):
			continue
		if usable(room, candidate, spec, taken):
			return candidate
	# A kind that hangs among trees (the cocoons, from the branches) looks for a gap between the trunks when a dark
	# wood has taken all four corners: a crown wider than CROWN keeps only its trunk, TRUNK_SHARE of it, clear.
	if place == "corner" and bool(spec.get("between_trees", false)):
		var trunks: Array[Vector3] = []
		for circle: Vector3 in taken:
			trunks.append(Vector3(circle.x, circle.y, circle.z * TerrainDressing.TRUNK_SHARE if circle.z > CROWN else circle.z))
		for candidate: Dictionary in gap_slots(radius):
			if usable(room, candidate, spec, trunks):
				return candidate
	return {}

## Whether a way up or down climbs through `side` of the room, to or from the raised room beside it (MapRoomView's
## side_steps, `climb`): the wall there has the way's opening in it, wherever along the side the way stands
## (WayOpenings), and nothing that stands at a wall stands at that one. A mine's timbering (the kind `mineworks`: two
## posts and a beam against the wall) stood at the middle of the side the timbered opening of the way down stands in,
## in Collapsed Mine (109557) of the orc mine, and read as a second opening, in the middle (the user, 2026-10-08: "The
## stairway leads up at the NE corner of the lower room, but there is an opening in the middle in the upper room").
static func way_through(room: MapRoomView, side: int) -> bool:
	if room == null or side < 0 or side >= room.side_steps.size():
		return false
	return bool((room.side_steps[side] as Dictionary).get("climb", false))

## How high the top of a hung piece may be at the most (hang_top()): under the lid of a building and the ceiling of a
## hall or a cave, whose eaves are never lower than MapRoof.BASE, and no higher under the sky, where nothing would hold it.
const HANG_HIGHEST: float = 3.6
## Head height: what hangs lower than this hangs at a wall, off the active area (a wall slot), never over where
## figures walk. A lantern's and a fire basket's foot is kept above it by their kinds' `hang` and `drop`.
const HEAD_HEIGHT: float = 1.9
## Half the gap a way through a side leaves in its wall (CaveKit.segments(), RoomBands, RoomMarks): a doorway's or an
## opening's, and a wide one's, half the side.
const OPENING_HALF: float = 2.2
const WIDE_OPENING_HALF: float = 4.2
## How far off the wall behind its slot a hung piece's back keeps, and the iron it hangs from.
const HANG_GAP: float = 0.05
const MOUNT_IRON := Color(0.2, 0.23, 0.25)

## Whether a kind hangs at its wall (a piece or a look of it names a `hang` height): a lantern, a fire basket, chains, ivy.
static func hangs(spec: Dictionary) -> bool:
	if str(spec.get("place", "edge")) != "wall":
		return false
	for piece: Variant in spec.get("pieces", []):
		if piece is Dictionary and (piece as Dictionary).has("hang"):
			return true
	for look: Variant in (spec.get("appearances", {}) as Dictionary).values():
		if look is Dictionary and (look as Dictionary).has("hang"):
			return true
	return false

## Whether a model is one that hangs from its top (its entry's `hangs`, from its catalogue item: a hanging lantern, a
## chain): stood by a piece with a `hang` height it hangs there; any other model of that piece stands on the floor.
static func model_hangs(model: String) -> bool:
	return bool(NatureKit.entry_of(model).get("hangs", false))

## Where the top of a piece hung at `wanted` over the floor sits: there, or lower under a roof, HANG_HIGHEST at the most.
static func hang_top(wanted: float) -> float:
	return minf(wanted, minf(HANG_HIGHEST, MapRoof.BASE - MapRoof.CLEARANCE))

## Whether a wall slot is clear of the way through its side, for a thing `radius` wide either way: on a side with an
## opening, beyond the gap its wall leaves in the middle (OPENING_HALF, a wide way's WIDE_OPENING_HALF), so that a
## lantern or a chain hangs on stone and not in the doorway. A slot of no side (a hand's place) is the hand's.
static func clear_of_opening(room: MapRoomView, sides: Array[Dictionary], slot: Dictionary, radius: float) -> bool:
	var side: int = int(slot.get("side", -1))
	if side < 0 or side >= sides.size() or not bool(sides[side]["opening"]):
		return true
	var normal: Vector3 = room.normals[side] if room != null and side < room.normals.size() else Vector3.ZERO
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var wide: bool = room != null and side < room.wide_sides.size() and room.wide_sides[side]
	return absf((slot["position"] as Vector3).dot(tangent)) - radius >= (WIDE_OPENING_HALF if wide else OPENING_HALF)

## A kind as it is drawn in a room under `sky`: itself, or under a roof or rock with its `indoor` entry laid over it
## (place, footprint, pieces, appearances: whatever the entry says). Not where the room's look is one only the kind
## under the sky has (`appearance`: the elven lamp stays the elven lamp in an elven house).
static func under_roof(spec: Dictionary, sky: String, appearance: String = "") -> Dictionary:
	if sky == RoomSky.OPEN or not spec.get("indoor") is Dictionary:
		return spec
	var inside: Dictionary = spec["indoor"]
	if not appearance.is_empty() and (spec.get("appearances", {}) as Dictionary).has(appearance) \
			and not (inside.get("appearances", {}) as Dictionary).has(appearance):
		return spec
	var result: Dictionary = spec.duplicate()
	result.erase("indoor")
	result.merge(inside, true)
	return result

## What a hung piece hangs from, built beside it under `parent`: an iron plate on the wall at its top (`mount`
## "plate": a chain bolted there), or the plate and an arm out over it (`mount` "arm": a lantern, a fire basket).
## `top` is the middle of the piece's top in the prop's own frame, the wall behind it at z 0.
static func add_mount(parent: Node3D, mount: String, top: Vector3) -> void:
	if not mount in ["plate", "arm"]:
		return
	var iron: StandardMaterial3D = MaterialLibrary.standard(MOUNT_IRON, 0.85)
	var shapes: ShapeLibrary = MaterialLibrary.shapes()
	var plate := MeshInstance3D.new()
	plate.name = "Mount%d" % parent.get_child_count()
	plate.mesh = shapes.box(Vector3(0.14, 0.2, 0.12))
	plate.material_override = iron
	plate.position = Vector3(top.x, top.y + (0.0 if mount == "plate" else 0.04), 0.02)
	parent.add_child(plate)
	if mount == "arm":
		var reach: float = maxf(top.z, 0.1) + 0.06
		var arm := MeshInstance3D.new()
		arm.name = "MountArm%d" % parent.get_child_count()
		arm.mesh = shapes.box(Vector3(0.05, 0.05, reach))
		arm.material_override = iron
		arm.position = Vector3(top.x, top.y + 0.04, reach * 0.5 - 0.02)
		parent.add_child(arm)

## The sides and corners a prop's name may say it stands at (RoomProps' `kind@where` on a kind that is no way through).
const TOWARDS: Array[String] = ["north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest"]

## The way a side or a corner named on a prop lies from the room's middle (north is -Z, east +X), flat and of length
## one: "north", "southeast" and the rest; zero for anything else.
static func toward_direction(toward: String) -> Vector3:
	if toward.is_empty():
		return Vector3.ZERO
	var direction := Vector3((1.0 if toward.contains("east") else 0.0) - (1.0 if toward.contains("west") else 0.0), 0.0,
		(1.0 if toward.contains("south") else 0.0) - (1.0 if toward.contains("north") else 0.0))
	if not toward in TOWARDS:
		return Vector3.ZERO
	return direction.normalized()

## Where a prop whose name says a side or a corner stands first (find_slot() tries these before the kind's own slots,
## which follow nearest that way first): against that side, at its middle where the side is closed and then along it,
## or into that corner; a landmark of the quarters in the two quarters on that side, or in that corner's quarter.
static func toward_slots(room: MapRoomView, sides: Array[Dictionary], toward: String, place: String, radius: float,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var direction: Vector3 = toward_direction(toward)
	var half: float = Grid.SIZE / 2
	var corner: bool = absf(direction.x) > 0.01 and absf(direction.z) > 0.01
	var reach: float = quadrant_reach(radius) if place == "quadrant" else minf(CORNER, half - radius - 0.2)
	if place in ["quadrant", "corner"] or (corner and place != "wall"):
		var points: Array[Vector3] = []
		if corner:
			points.append(Vector3(signf(direction.x), 0.0, signf(direction.z)) * reach)
		else:
			var tangent := Vector3(-direction.z, 0.0, direction.x)
			points.append(direction * reach + tangent * reach)
			points.append(direction * reach - tangent * reach)
			shuffle(points, rng)
		for point: Vector3 in points:
			result.append({"position": point, "yaw": facing(-point), "side": -1})
		return result
	# Against a side, or against either side meeting at the corner, towards the corner.
	var walls: Array[Vector3] = []
	if corner:
		walls.append(Vector3(signf(direction.x), 0.0, 0.0))
		walls.append(Vector3(0.0, 0.0, signf(direction.z)))
		shuffle(walls, rng)
	else:
		walls.append(direction)
	for normal: Vector3 in walls:
		var index: int = MapPresentation.SIDES.find(side_named(normal))
		var boundary: Dictionary = sides[index] if index >= 0 and index < sides.size() else {"kind": "none", "opening": false}
		var rough: bool = boundary["kind"] != "stone" or (index < room.cave_sides.size() and not room.cave_sides[index].is_empty()) \
			or CaveRule.applies_to(room.terrain)
		var inset: float = ROUGH_INSET if rough or place != "wall" else WALL_INSET
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var offsets: Array[float] = []
		if corner:
			# Along this wall, towards the other one.
			var towards: float = signf((direction - normal * direction.dot(normal)).dot(tangent))
			offsets.assign([WALL_SLOTS[3] * towards, WALL_SLOTS[2] * towards])
		else:
			offsets.assign(WALL_SLOTS.duplicate())
			shuffle(offsets, rng)
			if not bool(boundary["opening"]):
				offsets.push_front(0.0)
		for offset: float in offsets:
			var lane_ok: bool = offset == 0.0 and not bool(boundary["opening"])
			if place == "wall":
				var walled: Dictionary = wall_slot(room, normal, offset, inset, {"side": index, "lane_ok": lane_ok})
				if not walled.is_empty():
					result.append(walled)
				continue
			var point: Vector3 = normal * (half - inset) + tangent * offset
			result.append({"position": point, "yaw": facing(-point), "side": -1, "lane_ok": lane_ok})
	return result

## The side a flat unit direction along an axis names ("north" for -Z).
static func side_named(normal: Vector3) -> String:
	if normal.z < -0.5: return "north"
	if normal.z > 0.5: return "south"
	if normal.x > 0.5: return "east"
	if normal.x < -0.5: return "west"
	return ""

## `candidates` nearest `direction` first, the order kept among those as near.
static func nearest_first(candidates: Array[Dictionary], direction: Vector3) -> Array[Dictionary]:
	var ranked: Array = []
	for index: int in range(candidates.size()):
		var point: Vector3 = candidates[index]["position"]
		var flat := Vector3(point.x, 0.0, point.z)
		ranked.append([-(flat.normalized().dot(direction) if flat.length() > 0.01 else 0.0), index])
	ranked.sort()
	var result: Array[Dictionary] = []
	for entry: Array in ranked:
		result.append(candidates[int(entry[1])])
	return result

## Across the room, the way a bridge lies: along whichever axis has ways out at both ends,
## or at one end failing that. It is seeded at the middle, and takes no footprint, because
## a bridge is what the middle is walked over on rather than something standing in it.
## A side named in the prop's name settles the axis: a bridge "@north" runs north-south.
static func span_slot(room: MapRoomView, side: int = -1) -> Dictionary:
	var along_x: bool
	if side >= 0:
		along_x = side % 2 == 0
	else:
		var west_east: int = int(room.open_sides[0]) + int(room.open_sides[2])
		var north_south: int = int(room.open_sides[1]) + int(room.open_sides[3])
		along_x = west_east >= north_south
	var yaw: float = 0.0 if along_x else PI / 2
	# Ways out on two sides that meet and on no other: the deck turns the corner at the middle (FEAT.124, MAPEDIT.146), an L.
	var corner: Dictionary = turn_slot(room) if side < 0 else {}
	if not corner.is_empty():
		return corner
	return {"position": Vector3.ZERO, "yaw": yaw, "side": side, "lane_ok": true, "openings": deck_openings(room, yaw)}

## Whether a prop of `radius` at `candidate` stands on the deck of `deck` (span_slot()) in `room`: inside the deck's
## rectangle, or for one that turns a corner (`turn`) inside either arm, its footprint in from the edges.
static func on_deck(room: MapRoomView, deck: Dictionary, candidate: Dictionary, radius: float) -> bool:
	var width: float = ObjectBridges.DECK_WIDTH
	var at: Vector3 = Basis(Vector3.UP, -float(deck["yaw"])) * (candidate["position"] as Vector3)
	var point := Vector2(at.x, at.z)
	var half: float = width / 2.0
	var length: float = ObjectBridges.DECK_LENGTH / 2.0
	var arms: Array[Rect2] = [Rect2(-length, -half, 2.0 * length, width)]
	var turn: int = int(deck.get("turn", 0))
	if turn != 0:
		arms = [Rect2(-length, -half, length + half, width),
			Rect2(-half, half if turn > 0 else -length, width, length - half)]
	for arm: Rect2 in arms:
		# A prop wider than the arm has no place on it (a negative Rect2 is an engine error, not a miss).
		var inner: Rect2 = arm.grow(-radius)
		if inner.size.x > 0.0 and inner.size.y > 0.0 and inner.has_point(point):
			return true
	return false

## The slot of a deck that turns a corner (RoomObjectView.turn), {} unless the room's ways out along the ground are on
## exactly two sides that meet: turned so that its -X edge is the one side and its +Z or -Z edge the other.
static func turn_slot(room: MapRoomView) -> Dictionary:
	var open: Array[int] = []
	for at: int in range(4):
		if room.open_sides[at]:
			open.append(at)
	if open.size() != 2 or absi(open[0] - open[1]) == 2:
		return {}
	for quarter: int in range(4):
		var yaw: float = PI / 2 * quarter
		var basis := Basis(Vector3.UP, yaw)
		for pair: Array in [[open[0], open[1]], [open[1], open[0]]]:
			if not (basis * Vector3(-1, 0, 0)).is_equal_approx(room.normals[pair[0]]):
				continue
			for turn: int in [1, -1]:
				if (basis * Vector3(0, 0, turn)).is_equal_approx(room.normals[pair[1]]):
					return {"position": Vector3.ZERO, "yaw": yaw, "side": -1, "lane_ok": true, "openings": [], "turn": turn}
	return {}

## Where a bridge's deck, turned by `yaw` in `room`, leaves its parapet or rail open (RoomObjectView.openings): beside
## the landing of a way down that stands beside the deck (RoomWays.head_mode() "beside"), on the edge of the deck
## nearest it, over the landing's length along the deck and a little more, so that the landing is reached from the
## deck. The deck's rail ran on past it, and the landing, a step off the deck's edge, was reached from nowhere (a
## review of the first version, 2026-09-30). In the prop's own frame, each Vector3(from, to, edge) as openings are.
static func deck_openings(room: MapRoomView, yaw: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var anchor: Dictionary = room.anchors.get("exit:down", {})
	# Ways beside a deck are ways over the ground now (GroundWays, a rope from the deck's edge): no opening in the rail.
	# A ladder off the deck's edge (WayRules.off_deck_way()) is reached through the rail too.
	if anchor.is_empty() or not (bool(anchor.get("beside_deck", false)) or bool(anchor.get("off_deck", false))):
		return result
	var size: Vector2 = RoomWays.size_of(anchor)
	var back: float = size.y / 2.0
	var landing := Rect2(-size.x / 2.0, back - 0.7, size.x, 0.7)
	var basis := Basis(Vector3.UP, RoomLayout.exit_turn("down", anchor))
	var pivot: Vector3 = RoomLayout.point(anchor)
	var unturn := Basis(Vector3.UP, -yaw)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [landing.position, Vector2(landing.end.x, landing.position.y), landing.end, Vector2(landing.position.x, landing.end.y)]:
		var at: Vector3 = unturn * (pivot + basis * Vector3(corner.x, 0.0, corner.y))
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	var edge: float = signf(low.y + high.y)
	if edge == 0.0:
		return result
	result.append(Vector3(low.x - DECK_OPENING_MARGIN, high.x + DECK_OPENING_MARGIN, edge))
	return result

## How far past the landing of a way beside a deck the deck's parapet stays open, either way along it.
const DECK_OPENING_MARGIN: float = 0.2

## In the way through on one side: on the boundary plane, in the middle of the opening,
## facing into the room. Takes the lane, because it is the lane's own frame, and is not
## tested against the floor's clearance, which it stands outside of.
static func portal_slot(room: MapRoomView, side: int) -> Dictionary:
	var normal: Vector3 = room.normals[side]
	return {"position": normal * (Grid.SIZE / 2), "yaw": facing(-normal), "side": side, "lane_ok": true, "portal": true}

## Positions along the walls, closed sides first. A door side keeps its middle clear. A kind
## marked `closed_only` -- a hedge, which is itself a way of closing a side -- stands on a closed
## side or nowhere: a hedge along a side with a way out would read as the way being shut.
static func wall_slots(room: MapRoomView, sides: Array[Dictionary], rng: RandomNumberGenerator,
		closed_only: bool = false) -> Array[Dictionary]:
	var order: Array[int] = [0, 1, 2, 3]
	shuffle(order, rng)
	var closed: Array[Dictionary] = []
	var doored: Array[Dictionary] = []
	for side: int in order:
		var boundary: Dictionary = sides[side]
		if boundary["kind"] == "none":
			continue
		var normal: Vector3 = room.normals[side]
		var rough: bool = boundary["kind"] != "stone" or not room.cave_sides[side].is_empty() or CaveRule.applies_to(room.terrain)
		var inset: float = ROUGH_INSET if rough else WALL_INSET
		var offsets: Array[float] = WALL_SLOTS.duplicate()
		shuffle(offsets, rng)
		if not bool(boundary["opening"]):
			# The middle of a closed wall is the best place for what a room is about -- an
			# altar, a throne, a hearth -- and its lane leads nowhere, so it may be used.
			offsets.push_front(0.0)
		for offset: float in offsets:
			var slot: Dictionary = wall_slot(room, normal, offset, inset, {"side": side, "lane_ok": offset == 0.0})
			if slot.is_empty():
				continue
			if bool(boundary["opening"]):
				doored.append(slot)
			else:
				closed.append(slot)
	if not closed_only:
		closed.append_array(doored)
	return closed

## The slot at the wall of `room` whose outward normal is `normal`, `offset` along it from the middle and `inset` in from its side line,
## facing into the room, with `more` (its side, lane_ok) on it; in a cave shell's room on the rock itself (CaveRoomField.on_wall()), and {}
## where the shell's hollow does not reach that line (the cell's wall lies in the rock there: FIX.667, the lamps set along the walls of the
## Excavated Tunnel 113517 hung inside it). The one builder of a wall slot: wall_slots(), toward_slots(), MapProps.arrange_along(),
## PropAmounts.on_nearest_wall(). `keep`: how far off the rock it stands (a thing that is not a wall's own keeps its width off it).
static func wall_slot(room: MapRoomView, normal: Vector3, offset: float, inset: float, more: Dictionary = {},
		keep: float = CaveRoomField.WALL_KEEP) -> Dictionary:
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var slot: Dictionary = {"position": normal * (Grid.SIZE / 2 - inset) + tangent * offset, "yaw": facing(-normal)}
	slot.merge(more, true)
	return CaveRoomField.on_wall(room, tangent * offset, normal, slot, keep)

## The four quarters (or corners) of the floor, facing the middle, in a stable random order.
##
## A quarter the room's layout has moved stands where it was put, and may stand anywhere: a
## hand that puts the fountain's place in the middle of the floor means it. `family` names which
## of the room's slots these are, "quadrant" or "corner".
static func quadrant_slots(rng: RandomNumberGenerator, reach: float, room: MapRoomView = null,
		family: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for x: float in [-reach, reach]:
		for z: float in [-reach, reach]:
			var point := Vector3(x, 0.0, z)
			var slot: Dictionary = {"position": point, "yaw": facing(-point), "side": -1}
			if room != null and not family.is_empty():
				var moved: Variant = moved_slot(room, "%s:%s%s" % [family, "n" if z < 0.0 else "s", "w" if x < 0.0 else "e"])
				if moved != null:
					var flat := Vector3((moved as Vector3).x, 0.0, (moved as Vector3).z)
					slot = {"position": moved, "yaw": facing(-flat) if flat.length() > 0.01 else 0.0, "side": -1, "lane_ok": true}
			result.append(slot)
	shuffle(result, rng)
	return result

## Every point of the room on a grid of GAP_STEP, corner-most first: where a kind that may stand between
## trees looks when the four corners are taken (a dark wood's trunks). usable() keeps the active area and what is taken.
static func gap_slots(radius: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2 - radius - 0.2
	var steps: int = int(half * 2.0 / GAP_STEP)
	for i: int in range(steps + 1):
		for j: int in range(steps + 1):
			var point := Vector3(-half + i * GAP_STEP, 0.0, -half + j * GAP_STEP)
			result.append({"position": point, "yaw": facing(-point), "side": -1})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector3 = a["position"]
		var pb: Vector3 = b["position"]
		return absf(pa.x) + absf(pa.z) > absf(pb.x) + absf(pb.z))
	return result

## Where the room's layout has moved one of its slots to, or null where it has not.
static func moved_slot(room: MapRoomView, name: String) -> Variant:
	var anchor: Dictionary = room.anchors.get("slot:" + name, {})
	return RoomLayout.point(anchor) if bool(anchor.get("by_hand", false)) else null

## Beside each way in, facing the middle.
static func approach_slots(sides: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: int in range(4):
		if not bool(sides[side]["opening"]):
			continue
		var normal: Vector3 = MapPresentation.OFFSETS[side]
		normal = Vector3(normal.x, 0.0, -normal.y)
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		for aside: float in [-APPROACH_ASIDE, APPROACH_ASIDE]:
			var point: Vector3 = normal * APPROACH + tangent * aside
			result.append({"position": point, "yaw": facing(-point), "side": side})
	shuffle(result, rng)
	return result

## Random positions in the band along the edges.
static func edge_slots(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i: int in range(EDGE_TRIES):
		var along: float = rng.randf_range(-EDGE_FAR, EDGE_FAR)
		var out: float = rng.randf_range(EDGE_NEAR, EDGE_FAR) * (1.0 if rng.randf() < 0.5 else -1.0)
		var point := Vector3(out, 0.0, along) if rng.randf() < 0.5 else Vector3(along, 0.0, out)
		result.append({"position": point, "yaw": rng.randf_range(0.0, TAU), "side": -1})
	return result

## Where a long edge thing may stand (a kind with a `length`: a wagon and its horse): in one of the four corners of the
## room, lengthwise along the nearer side, so that it neither reaches into the active area nor across a way in (usable()). Two per corner, one along each of its sides, the thing facing either way; shuffled.
static func long_slots(rng: RandomNumberGenerator, length: float, radius: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = Grid.SIZE / 2
	var near_along: float = ActiveArea.WAY_HALF + length * 0.5
	var far_along: float = maxf(near_along, half - length * 0.5 - 0.3)
	var near_out: float = ActiveArea.WAY_HALF + radius + 0.1
	var far_out: float = maxf(near_out, half - radius - 0.3)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var along: float = rng.randf_range(near_along, far_along)
			var out: float = rng.randf_range(near_out, far_out)
			var turn: float = PI if rng.randf() < 0.5 else 0.0
			# Along a west or east side, running north-south; along a north or south side, west-east.
			result.append({"position": Vector3(sx * out, 0.0, sz * along), "yaw": turn, "side": -1})
			result.append({"position": Vector3(sx * along, 0.0, sz * out), "yaw": PI / 2 + turn, "side": -1})
	shuffle(result, rng)
	return result

## The terrains whose room is water a boat floats on: a river, a lake, rapids, and the shallows of a marsh, a pond or a
## stream. Not the bottom of the water (UNDERWATER), which lies under it.
const AFLOAT_TERRAINS: Array[String] = ["WATER", "RAPIDS", "SHALLOW"]
## How far in from a side with no water across it a river's room draws the land as its bank, mud down to the water
## (terrain.gdshader's shore, which wanders): a boat on the room's own water keeps off it. At 2.2 a boat on the
## Brandywine (17244) lay with its stern on the mud.
const BANK: float = 3.0
## How far out past a side of a room of land a boat lies on the water across it: past the bank and the shallows the
## room of water draws along that side, in that room's corner square and off its own active area.
const MOORED_OUT: float = 3.1

## Where a boat afloat lies (a kind placed "water": `boat_afloat`), at the water's level, or {} where there is no water
## to lay it on: a boat is never laid on dry land. On a room's own water -- a river, a lake, a pond, the shallows -- it
## lies as a long edge thing stands (long_slots()): lengthwise along a side in a corner square, off the active area,
## the ways in and the stairs, and off the bank the room draws along a side with no water across it (BANK). A room of
## land -- a quay, a landing, a pier, a ferry's bank -- lays it on the water across one of its sides, open water
## before shallows: MOORED_OUT past the side, lengthwise along it and off the middle of it, where the way across runs,
## at that room's floor, which is its water's level (a bridge that is its river's own cell keeps its water under the
## deck, MapLayout.deck_water()). The slot's `afloat` is the room whose water it lies on.
static func water_slot(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, taken: Array[Vector3],
		rng: RandomNumberGenerator) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var length: float = float(spec.get("length", 0.0))
	var radius: float = float(spec.get("footprint", 0.5))
	var half: float = Grid.SIZE / 2
	var kinds: Vector4 = MapPresentation.water_kinds(catalogue, room.id)
	var terrain: String = catalogue.field(room.id, "terrain", "")
	# A room of water drawn as a waterfront's deck (MapRoomView.deck_front, FIX.73's second step) is the deck over its
	# water: a boat lies on the water across a side, as at a quay, not on the room's own water under the planks.
	if terrain in AFLOAT_TERRAINS and room.deck_front.is_empty():
		var level: float = water_of(layout, room.id) - layout.ground.room_floor(room.id)
		# Only a river's or a lake's room draws a bank; the shallows are water to their sides.
		var banked: bool = terrain != "SHALLOW"
		# Four draws of the corner squares' places: off the banks, a boat on a river between two has few of them.
		var candidates: Array[Dictionary] = []
		for draw: int in range(4):
			candidates.append_array(long_slots(rng, length, radius))
		for candidate: Dictionary in candidates:
			if not usable(room, candidate, spec, taken) or (banked and ashore(room, catalogue, spec, candidate, kinds)):
				continue
			# The shallows' water is their ground, which may be shaped; a river's and a lake's lie level.
			var at: Vector3 = candidate["position"]
			candidate["position"] = Vector3(at.x, level + GroundHeight.in_room(room, at), at.z)
			candidate["afloat"] = room.id
			return candidate
		# No room on its own water, what already stands there taking it: on the water across a side, as a quay does.
	var found: Array[Dictionary] = moorings(catalogue, room.id)
	if found.is_empty():
		return {}
	# Open water first, then the shallows, then the world's own water; one side of the best at random.
	var best: int = int(found[0]["rank"])
	var choice: Array[Dictionary] = found.filter(func(entry: Dictionary) -> bool: return int(entry["rank"]) == best)
	shuffle(choice, rng)
	var side: int = int(choice[0]["side"])
	var offset: Vector3i = Grid.OFFSETS[side]
	var out := Vector3(offset.x, 0.0, -offset.y)
	var along := Vector3(-out.z, 0.0, out.x)
	var near: float = ActiveArea.WAY_HALF + length * 0.5 + 0.2
	var reach: float = rng.randf_range(near, maxf(near, half - length * 0.5 - 0.2))
	var point: Vector3 = out * (half + MOORED_OUT) + along * reach * (1.0 if rng.randf() < 0.5 else -1.0)
	var yaw: float = facing(along) + (PI if rng.randf() < 0.5 else 0.0)
	return {"position": Vector3(point.x, float(choice[0]["level"]), point.z), "yaw": yaw, "side": -1,
		"afloat": str(choice[0]["across"])}

## The water across the sides of a room of land that a boat may be moored on (water_slot()), best first, each
## {side, rank, level, across}: a room of open water across the side (rank 0) or of shallows (rank 1), whose floor is
## its water's level; or, where no room stands across it, a cell of the world the land draws as water, the sea or a
## river no room was mapped for (rank 2, `across` ""), at the land's height there. The Grey Havens' quays, the ferry
## landings of the Shire: their water is often the world's and not a room's. `level` is in the room's own frame, from
## its floor.
static func moorings(catalogue: MapCatalogue, id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var own_cell: Vector3i = layout.cell_of(id)
	var own: float = RectIndex.units(own_cell).y + layout.ground.room_floor(id)
	var result: Array[Dictionary] = []
	for side: int in range(4):
		var across: String = ""
		var rank: int = 2
		for other: Variant in layout.beside(id, side):
			var terrain: String = catalogue.field(str(other), "terrain", "")
			if terrain in AFLOAT_TERRAINS and (across.is_empty() or terrain != "SHALLOW"):
				across = str(other)
				rank = 1 if terrain == "SHALLOW" else 0
		if not across.is_empty():
			var level: float = RectIndex.units(layout.cell_of(across)).y + water_of(layout, across) - own
			result.append({"side": side, "rank": rank, "level": level, "across": across})
			continue
		# The world's own water, drawn by the land (WorldTerrain: blue in its classes is the sea or a river), where
		# nothing of the world's frame stands across the side, on the land's level.
		var cell: Vector3i = own_cell + Grid.OFFSETS[side]
		if not layout.has_land() or layout.frame_of(id) != MapLayout.WORLD or not layout.beside(id, side).is_empty() \
				or not layout.cell_free(MapLayout.WORLD, cell) or not LandClasses.is_boat_water(LayoutLand.land_kind(layout, cell)):
			continue
		result.append({"side": side, "rank": 2, "level": layout.ground.at_cell(cell) - own, "across": ""})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	return result

## Whether a boat at `candidate` on a room's own water would reach onto its bank: by the water the floor paints
## (GroundField.water_margin(), R.3 P1: the copy of the floor shader's river branch -- a course's channel, a lake's or a
## wide river's shore, the bank along a side the land lies across, a pool or a creek's run), each of its circles' middle
## lying its radius inside the painted water; where the floor paints none (no material built) the bank the room draws
## along a side with no water across it (BANK; `kinds` is what lies across each side, MapPresentation.water_kinds()). It
## was that side rule alone, which knew nothing of a course's swing or a shore's bend.
static func ashore(room: MapRoomView, catalogue: MapCatalogue, spec: Dictionary, candidate: Dictionary, kinds: Vector4) -> bool:
	var inputs: Dictionary = GroundField.inputs_of(room)
	if not inputs.has("pool") and room.has_meta("pool"):
		inputs["pool"] = room.get_meta("pool")
	if GroundField.paints_line(inputs):
		# The margin is near enough the distance to the bank: a circle is on the water where its middle lies its radius
		# inside it (one copy of the paint a circle, the inputs read once: five a circle cost the window's fill frames).
		var scale: float = room.ground_facts.relief_scale
		for circle: Vector3 in footprints(spec, candidate):
			if GroundField.water_margin(inputs, Vector2(circle.x, circle.y) * scale) <= circle.z * scale:
				return true
		return false
	var half: float = Grid.SIZE / 2
	for circle: Vector3 in footprints(spec, candidate):
		# How far towards each side, west, north, east, south, the circle's middle lies.
		var towards: Array[float] = [-circle.x, -circle.y, circle.x, circle.y]
		for side: int in range(4):
			if kinds[side] == 0.0 and towards[side] + circle.z > half - BANK:
				return true
	return false

## The level of a room's water, as its floor is measured (GroundHeight.room_floor()): its floor, or for a bridge that is its
## river's own cell the water under its deck.
static func water_of(layout: MapLayout, id: String) -> float:
	return layout.deck_water(id) if layout.is_deck(id) else layout.ground.room_floor(id)

## Fisher-Yates with the room's own generator, so the order is the same on every machine.
static func shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
