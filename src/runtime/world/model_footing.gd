class_name ModelFooting
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

# ONE footing for every portal model (the user, 2026-10-17, review item 11 R2: "two houses drawn in the air"), through Placement
# (src/runtime/ground/placement.gd, review 2026-10-18 root A): a free-standing model (a house, a hut, a tower, a town) stands LEVEL on the
# highest ground under its REAL footprint (the model's own bounds on a 5 x 5 grid), never sunk into the hill, with a foot of rock down
# to the lowest ground (but a whole settlement, SETTLED, which is draped over the land: FIX.308); a cave's mouth, and a gate or a door with a rock face behind it, go INTO_FACE at the floor of the room they are
# entered from, their back in the face, a foot under them where the land falls away. Nothing is left in the air or sunk whole.

## The kinds that stand free on the land (may_drop()): LEVEL, unless a face stands behind a gate or a door.
const SET_INTO: Array[String] = ["house", "hut", "door", "path", "village", "town", "tower", "dark_tower", "gate", "chapel"]
## The icons of a whole settlement (a walled town, a village) drawn on its footprint, which sit into the land (FIX.308).
const SETTLED: Array[String] = ["town", "village"]
## The free markers of a way in, small pieces standing apart (a path's signpost, cairn and stone), each laid on the land where it stands
## (seat(): SINK and Placement.drape(), as SETTLED), never one LEVEL seat and one foot of rock under them all (FIX.531).
const DRAPED_MARKERS: Array[String] = ["path"]
## The least air under a model on a room's floor (a rim, a mouth against a side) that gets a foot.
const FOOT_LEAST: float = 0.5
const TAKEN_WITHIN: float = 0.5
## The farthest a model is moved to get off water.
const MOVE_LIMIT: float = 8.0
## The widest model that is moved off water.
const OFF_WATER_LARGEST: float = 12.0
## The foot of rock: how far it reaches out past the model, and how far under the lowest ground it ends.
const FOOT_OUTSET: float = 0.3
const FOOT_SINK: float = 0.8
const FOOT_PIECE: String = "night_crag_foot"
const FOOT_SHELF := Rect2(0.265, 0.13, 0.621, 0.687)

## How far either side of a waymark in a water room the bank is read (on_bank()).
const WAYMARK_BANK_STEP: float = 0.7

## The height a side door's model stands at inside `room` at `at` (facing `facing`) once `height`, the room's drawn floor there, is
## raised to the bank: a waymark at a water room's side (FIX.434: the muted waymark for any way in from water) stands no lower than
## the land at its spot and a step either side of it along its facing, not sunk into the bank that rises steeply beside the river
## (Tharbad's west gate, 11262 east: the bank 1.5 over its foot). Any other model keeps `height`.
static func on_bank(layout: MapLayout, room: String, way: Dictionary, at: Vector2, facing: float, height: float, outer: StringName) -> float:
	if str(way["icon"]) != PortalIcon.WAYMARK or not Vocab.has_terrain("open_water", layout.terrain_of(room)) or outer != MapLayout.WORLD \
			or not layout.has_land():
		return height
	var middle: Vector2 = layout.centre_of(room) * Grid.SIZE
	var along := Vector2(sin(deg_to_rad(facing)), cos(deg_to_rad(facing)))
	for step: float in [-WAYMARK_BANK_STEP, 0.0, WAYMARK_BANK_STEP]:
		var spot: Vector2 = at + along * step
		height = maxf(height, layout.ground.at(middle.x + spot.x, -middle.y - spot.y) - layout.ground.room_floor(room))
	return height

## How far into the land at its front a knob's foot stands (knob_on_land()).
const KNOB_SINK: float = 0.2

static func knob_on_land(root: LocalSpaceRoot, origin: Vector3i) -> void:
	var icon: PortalIcon = root.icon
	if icon != null and icon.has_meta(StoneRing.META) and applies(root):
		for piece: MeshInstance3D in icon.pieces.duplicate():
			if Placement.is_foot(piece):
				icon.pieces.erase(piece)
				icon.remove_child(piece)
				piece.queue_free()
		if not icon.pieces.is_empty():
			Placement.drape(icon, icon.pieces, LandPoints.ground_through(root.catalogue.layout, origin, root.transform), icon.position.y)
		return
	if icon == null or not icon.has_meta(CaveMouth.KNOB) or root.catalogue == null or not applies(root):
		return
	if icon.way_in().has(BankMouth.SILL):
		bank_to_shore(root, origin)
	if str(icon.get_meta(CaveMouth.LOOK, "")) == CaveMouth.ABUTMENT:
		abutment_to_shore(root, origin)
	var box: AABB = bounds(icon)
	if box.size == Vector3.ZERO:
		return
	for piece: MeshInstance3D in icon.pieces.duplicate():
		if Placement.is_foot(piece):
			icon.pieces.erase(piece)
			icon.remove_child(piece)
			piece.queue_free()
	var where: Placement.Spot = Placement.spot(LandPoints.ground_through(root.catalogue.layout, origin, root.transform))
	where.box = box
	var water: float = door_floor(root, origin) if icon.has_meta(CaveMouth.WATER) else NAN
	if not is_nan(water):
		where.level = (root.transform.affine_inverse() * Vector3(0.0, water, 0.0)).y - KNOB_SINK + minf(box.position.y, 0.0)
		where.close_air = false
	else:
		where.level = front_land(where.ground, icon, box) - KNOB_SINK
		where.close_air = false
		var row: Dictionary = marker_row(root)
		if where.level - knob_low(root, origin, box) >= FOOT_LEAST and row.has("back") and stand_back(root, origin, box, float(row["back"])):
			where.level = knob_low(root, origin, box)
	Placement.place(icon, where, Placement.Footing.INTO_FACE)
	if is_nan(water):
		var air: float = where.level - knob_low(root, origin, box)
		if air > 0.0:
			add_foot(icon, box, air + FOOT_SINK, root.look())

static func front_land(ground: Callable, icon: PortalIcon, box: AABB) -> float:
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING, Vector2.ZERO)
	var highest: float = -INF
	for across: float in [-0.35, 0.0, 0.35]:
		for depth: float in [0.0, 0.6]:
			highest = maxf(highest, float(ground.call(icon.transform * Vector3(box.get_center().x + across * opening.x, 0.0, box.position.z + depth))))
	return highest

static func knob_low(root: LocalSpaceRoot, origin: Vector3i, box: AABB) -> float:
	return (root.transform.affine_inverse() * Vector3(0.0, ground_under(root.catalogue.layout, box, root.transform * root.icon.transform, origin).x, 0.0)).y

const DRAWN_OPENING: StringName = &"drawn_opening"

static func stand_back(root: LocalSpaceRoot, origin: Vector3i, box: AABB, back: float) -> bool:
	var icon: PortalIcon = root.icon
	var layout: MapLayout = root.catalogue.layout
	var way: Dictionary = EntranceModels.way_of(root.catalogue, root.record, icon.way_in())
	var room: String = str(way.get("room", ""))
	var side: int = CaveMouth.SIDES.find(str(way.get("dir", "")))
	if side < 0 or not root.catalogue.room_table.has(room):
		return false
	var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), origin)
	var inverse: Transform3D = root.transform.affine_inverse()
	var line: Vector3 = inverse * (in_room * RectIndex.door_local(layout, room, side))
	var out: Vector3 = (inverse.basis * (in_room.basis * RectIndex.side_normal(side))).normalized()
	var turned: AABB = icon.transform * box
	var near: float = INF
	var far: float = -INF
	for corner: int in 8:
		near = minf(near, turned.get_endpoint(corner).dot(out))
		far = maxf(far, turned.get_endpoint(corner).dot(out))
	var move: Vector3 = out * (line.dot(out) - back - far)
	icon.position += Vector3(move.x, 0.0, move.z)
	var middle: Vector3 = icon.transform * box.get_center()
	var mouth: Vector3 = in_room.affine_inverse() * (root.transform * (middle - out * (middle.dot(out) - near - move.dot(out))))
	root.set_meta(DRAWN_OPENING, {"room": room, "side": side, "at": Vector3(mouth.x, 0.0, mouth.z)})
	return true

const SUBMERGED_CLEAR: float = 0.1
const SUBMERGED_DEPTH_LEAST: float = 0.5
const SUBMERGED_REACH: float = 3.0

static func submerge(root: LocalSpaceRoot, origin: Vector3i) -> void:
	var icon: PortalIcon = root.icon
	if not applies(root) or not LocalSpaceRoot.vertical_of(root.entry).is_empty():
		return
	var outside: String = root.outside_room()
	var layout: MapLayout = root.catalogue.layout
	if not root.catalogue.room_table.has(outside) or layout.terrain_of(outside) != "UNDERWATER":
		return
	var floor_y: float = door_floor(root, origin)
	for piece: MeshInstance3D in icon.pieces.duplicate():
		if Placement.is_foot(piece):
			icon.pieces.erase(piece)
			icon.remove_child(piece)
			piece.queue_free()
	var box: AABB = bounds(icon)
	if is_nan(floor_y) or box.end.y <= 0.0:
		return
	var front := Vector3(box.get_center().x, 0.0, box.position.z)
	var held: Vector3 = icon.transform * front
	var inward: Vector3 = -icon.transform.basis.z.normalized()
	var land := func(back: float) -> float:
		var at: Vector3 = root.transform * (held + inward * back)
		return layout.ground.at_local(Vector2(at.x, at.z), origin)
	var bed: float = land.call(SUBMERGED_REACH)
	var surface: float = floor_y
	if is_nan(bed) or floor_y - bed < SUBMERGED_DEPTH_LEAST:
		bed = floor_y
		surface = floor_y + MapTerrain.WATER_OVER
	else:
		var back: float = 0.0
		while back < SUBMERGED_REACH and float(land.call(back)) > bed + SUBMERGED_CLEAR:
			back += SHORE_STEP
		held += inward * back
	icon.scale *= minf((surface - bed - SUBMERGED_CLEAR) / (box.end.y * icon.scale.y), 1.0)
	icon.position += held - icon.transform * front
	var where: Placement.Spot = Placement.spot(Callable())
	where.level = (root.transform.affine_inverse() * Vector3(0.0, bed, 0.0)).y
	Placement.place(icon, where, Placement.Footing.WALL)

## How far in from the room's side line bank_to_shore() looks for the bank's foot, and its step.
const SHORE_REACH: float = 8.0
const SHORE_STEP: float = 0.5

static func bank_to_shore(root: LocalSpaceRoot, origin: Vector3i) -> void:
	var icon: PortalIcon = root.icon
	var front := Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front", bounds(icon).position.z)))
	var spots := PackedVector3Array()
	for x: float in [-1.0, 0.0, 1.0]:
		for depth: float in [0.3, 0.6, 0.9]:
			spots.append(front + Vector3(x, 0.0, depth * float(icon.get_meta(BankMouth.DEEP, 2.0))))
	move_to_shore(root, origin, spots, door_floor(root, origin) + float(icon.get_meta(BankMouth.SILL, 0.0)))

static func abutment_to_shore(root: LocalSpaceRoot, origin: Vector3i) -> void:
	var face: float = float(root.icon.get_meta(CaveMouth.KNOB_BACKING))
	var spots := PackedVector3Array()
	for across: float in [-0.5, 0.0, 0.5]:
		spots.append(Vector3(across * CaveMouth.ABUT_OPENING.x, 0.0, face))
	move_to_shore(root, origin, spots, door_floor(root, origin))

static func move_to_shore(root: LocalSpaceRoot, origin: Vector3i, spots: PackedVector3Array, highest: float) -> void:
	var icon: PortalIcon = root.icon
	var layout: MapLayout = root.catalogue.layout
	if layout.ground == null or is_nan(highest):
		return
	var placed: Transform3D = root.transform * icon.transform
	var back: float = 0.0
	while back < SHORE_REACH:
		var high: float = -INF
		for spot: Vector3 in spots:
			var at: Vector3 = placed * (spot - Vector3(0.0, 0.0, back))
			high = maxf(high, layout.ground.at_local(Vector2(at.x, at.z), origin))
		if is_nan(high) or high <= highest:
			break
		back += SHORE_STEP
	if back > 0.0:
		icon.position -= icon.transform.basis * Vector3(0.0, 0.0, back)
		icon.set_meta("shore_back", back)

## The model's bounds, in the icon's own frame, without its foot.
static func bounds(icon: PortalIcon) -> AABB:
	var box := AABB()
	for piece: MeshInstance3D in icon.pieces:
		if Placement.is_foot(piece) or piece.mesh == null:
			continue
		var part: AABB = piece.transform * piece.mesh.get_aabb()
		if piece.has_meta(MouthFrame.FLOOR_CLIP) and part.position.y < 0.0:
			# a frame model sunk to its sill (MouthFrame.build()): read from the door's floor up, so its sill, not its sunk base, meets the floor
			part = AABB(Vector3(part.position.x, 0.0, part.position.z), Vector3(part.size.x, maxf(part.end.y, 0.0), part.size.z))
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box

## How far base_at() first looks round its point for a draped model's vertices; it doubles the reach until it meets one.
const BASE_REACH: float = 1.0

## The model's base under `at` (the frame `root` stands in, `root.transform` away from the icon's parent): the bottom of its bounds for
## a model seated whole, which stands level; for a draped one (Placement.drape(), FIX.308) the lowest of its vertices round `at`, as it
## follows the land there. What a check of a model's front, its door, reads against: a draped town on a slope has its lowest point on
## the land's lowest side, its door at the land at its front (Hobbiton's front stood 3.5 over that lowest point, entrances_smoke).
static func base_at(root: LocalSpaceRoot, at: Vector3) -> float:
	var icon: PortalIcon = root.icon
	var placed: Transform3D = root.transform * icon.transform
	var box: AABB = bounds(icon)
	if not icon.has_meta(Placement.DRAPED):
		return placed.origin.y + box.position.y
	var reach: float = BASE_REACH
	var widest: float = maxf(box.size.x, box.size.z) * maxf(placed.basis.get_scale().x, 1.0)
	while reach <= 2.0 * widest:
		var lowest: float = INF
		for piece: MeshInstance3D in icon.pieces:
			if Placement.is_foot(piece) or piece.mesh == null:
				continue
			var to_root: Transform3D = placed * piece.transform
			for surface: int in range(piece.mesh.get_surface_count()):
				for vertex: Vector3 in (GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var point: Vector3 = to_root * vertex
					if point.y < lowest and Vector2(point.x - at.x, point.z - at.z).length() <= reach:
						lowest = point.y
		if is_finite(lowest):
			return lowest
		reach *= 2.0
	return placed.origin.y + box.position.y

## The lowest and the highest ground under `box` (the icon's frame) as it stands under `to_window`, on a 5 x 5 grid.
static func ground_under(layout: MapLayout, box: AABB, to_window: Transform3D, origin: Vector3i) -> Vector2:
	return sample_site(box, to_window, func(xz: Vector2) -> float: return layout.ground.at_local(xz, origin))

static func storey_bed(catalogue: MapCatalogue, id: String, floor_y: float) -> float:
	var layout := catalogue.layout
	var frame := layout.frame_of(id)
	var low := floor_y - 0.45
	if layout.storey_of(id) != 0:
		return low
	var transform := RectIndex.room_transform(layout, id, frame)
	var extent := Grid.SIZE + 1.0
	var box := AABB(Vector3(-extent, 0, -extent) * 0.5, Vector3(extent, 0, extent))
	if frame == MapLayout.WORLD:
		return minf(low, ground_under(layout, box, transform, Vector3i.ZERO).x)
	var land := FrameLandFile.of(catalogue)
	if not land.has_frame(frame):
		return low
	var read := func(xz: Vector2) -> float:
		var at := land.index_of(frame, Vector2(xz.x, -xz.y) / Grid.SIZE + Vector2.ONE * 0.5)
		if at < 0 or land.storey_at_index(frame, at) != 0 or land.plane_at_index(frame, 1, at) not in [FrameLandFile.OPEN, FrameLandFile.ROOM]:
			return floor_y
		return land.height_at_index(frame, at)
	return minf(low, sample_site(box, transform, read).x)

static func sample_site(box: AABB, to_window: Transform3D, ground: Callable) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for i: int in range(5):
		for j: int in range(5):
			var local := Vector3(lerpf(box.position.x, box.end.x, i / 4.0), 0.0, lerpf(box.position.z, box.end.z, j / 4.0))
			var at: Vector3 = to_window * local
			var h: float = float(ground.call(Vector2(at.x, at.z)))
			low = minf(low, h)
			high = maxf(high, h)
	return Vector2(low, high)

## The lowest and the highest ground the model of `root` stands over (ground_under() of its bounds, in the frame `root`
## stands in): where seat() stood it on the floor of a miniature's room drawn over the land (its Placement meta's
## "floor", in the root's frame), that floor wherever the land lies lower. What a check of a seated model reads its ground
## against, as seat() did (Moria's gate on The Great Gates' terrace, 17903, d285047d4).
static func standing_ground(root: LocalSpaceRoot, origin: Vector3i) -> Vector2:
	var icon: PortalIcon = root.icon
	var placed: Transform3D = root.transform * icon.transform
	var under: Vector2 = ground_under(root.catalogue.layout, bounds(icon), placed, origin)
	var meta: Variant = icon.get_meta(Placement.META, {})
	if meta is Dictionary and (meta as Dictionary).has("floor"):
		var floor_y: float = (root.transform * Vector3(0.0, float((meta as Dictionary)["floor"]), 0.0)).y
		under = Vector2(maxf(under.x, floor_y), maxf(under.y, floor_y))
	return under

static func applies(root: LocalSpaceRoot) -> bool:
	if root.icon == null or root.icon.pieces.is_empty() or root.display != "portal":
		return false
	var record: Dictionary = root.record
	if str(record.get("icon", "")) == "ship":
		return false
	var layout: MapLayout = root.catalogue.layout
	var outside: String = root.outside_room()
	var stands_in: StringName = layout.frame_of(outside) if not outside.is_empty() and root.catalogue.room_table.has(outside) \
		else StringName(str(record.get("parent", MapLayout.WORLD)))
	return stands_in == MapLayout.WORLD and layout.has_land()

## Whether the model may be lowered into the slope: a free-standing model of the land, not one on a room's floor.
static func may_drop(root: LocalSpaceRoot) -> bool:
	var record: Dictionary = root.record
	# A hand that stands it on its anchor room's floor (`stands`: "anchor") keeps it there.
	if bool(record.get("inside", false)) or str(record.get("stands", "")) == "room":
		return false
	if not LocalSpaceRoot.vertical_of(root.entry).is_empty() and str(record.get("stairwell_model", "")).is_empty():
		return false
	return root.icon.kind in SET_INTO or not str(record.get("stairwell_model", "")).is_empty()

static func may_settle(root: LocalSpaceRoot, origin: Vector3i) -> bool:
	if may_drop(root):
		return true
	return root.icon.kind in SETTLED and bool(root.record.get("inside", false)) and str(root.record.get("stands", "")) != "room" \
		and LocalSpaceRoot.vertical_of(root.entry).is_empty() and is_nan(miniature_floor(root, origin))

## How many of the 5 x 5 points under `box` (the icon's frame, as it stands under `to_window`) lie on water: the classes' water
## share (b) over half. The baked classes carry the rivers and lakes, the hand's river courses included.
static func wet_points(layout: MapLayout, box: AABB, to_window: Transform3D, origin: Vector3i) -> int:
	var surface: WorldSurfaceScript = layout.ground.land.surface
	if surface == null or surface.classes == null or surface.width <= 0 or surface.height <= 0:
		return 0
	var wet: int = 0
	for i: int in range(5):
		for j: int in range(5):
			var local := Vector3(lerpf(box.position.x, box.end.x, i / 4.0), 0.0, lerpf(box.position.z, box.end.z, j / 4.0))
			if wet_at(layout, to_window * local, origin):
				wet += 1
	return wet

## Whether the point `at` (the window's frame) lies on water in the baked classes; false off the surface or without it.
static func wet_at(layout: MapLayout, at: Vector3, origin: Vector3i) -> bool:
	var surface: WorldSurfaceScript = layout.ground.land.surface
	if surface == null or surface.classes == null or surface.width <= 0 or surface.height <= 0:
		return false
	var image: Image = surface.classes
	var uv: Vector2 = surface.uv_of(Vector2(at.x, at.z), origin)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	return LandClasses.is_water(image.get_pixel(int(uv.x * image.get_width()), int(uv.y * image.get_height())))

static func taken_round(root: LocalSpaceRoot, origin: Vector3i) -> Callable:
	var layout: MapLayout = root.catalogue.layout
	var outside: String = root.outside_room()
	if not may_drop(root) or outside.is_empty() or layout.frame_of(outside) != MapLayout.WORLD:
		return Callable()
	var own := PackedStringArray([outside])
	for way: Dictionary in layout.portals_of(root.space):
		own.append(str(way["room"]))
	var level: int = layout.cell_of(outside).z
	var placed: Transform3D = root.transform
	return func(nodes: PackedVector3Array) -> PackedByteArray: return ModelFooting.taken_among(layout, placed, nodes, origin, level, own)

static func taken_among(layout: MapLayout, placed: Transform3D, nodes: PackedVector3Array, origin: Vector3i, level: int,
		own: PackedStringArray) -> PackedByteArray:
	var spots := PackedVector2Array()
	spots.resize(nodes.size())
	var over := Rect2()
	for index: int in range(nodes.size()):
		var at: Vector3 = placed * nodes[index]
		spots[index] = Vector2(at.x, -at.z) / Grid.SIZE + Vector2(origin.x, origin.y)
		over = over.expand(spots[index]) if index > 0 else Rect2(spots[index], Vector2.ZERO)
	var others: Array[Rect2] = []
	for column: int in range(roundi(over.position.x) - 1, roundi(over.end.x) + 2):
		for row: int in range(roundi(over.position.y) - 1, roundi(over.end.y) + 2):
			for id: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(column, row, level)):
				var rect: Rect2 = layout.rect_of(str(id)).grow(-TAKEN_WITHIN / Grid.SIZE)
				if not str(id) in own and rect.intersects(over, true):
					others.append(rect)
	var taken := PackedByteArray()
	taken.resize(nodes.size())
	for index: int in range(nodes.size()):
		var held: bool = wet_at(layout, placed * nodes[index], origin)
		for rect: Rect2 in others:
			held = held or rect.has_point(spots[index])
		taken[index] = 1 if held else 0
	return taken

## Moves the model off water (the user, 2026-10-17: 8278's portal stood on the new river and hid it): to the nearest spot
## within MOVE_LIMIT, in ways_off(), where none of its points is wet. Returns the distance moved, 0 where it stood dry
## or no dry spot was found.
static func off_water(root: LocalSpaceRoot, origin: Vector3i) -> float:
	var icon: PortalIcon = root.icon
	var box: AABB = bounds(icon)
	var layout: MapLayout = root.catalogue.layout
	# A cave's hill or a town is not moved for a bit of shore; a house or a mark is.
	if maxf(box.size.x, box.size.z) > OFF_WATER_LARGEST or wet_points(layout, box, root.transform * icon.transform, origin) == 0:
		return 0.0
	var turn: Basis = root.transform.basis.inverse()
	for step: int in range(1, int(MOVE_LIMIT) + 1):
		for direction: Vector3 in ways_off(root):
			var local: Vector3 = turn * (direction * float(step))
			var moved: Transform3D = root.transform * Transform3D(icon.transform.basis, icon.transform.origin + local)
			if wet_points(layout, box, moved, origin) == 0:
				icon.position += local
				icon.set_meta("off_water", float(step))
				return float(step)
	return 0.0

## The ways off_water() tries, in the map: a piece to_side() stood on its way's line (AT_SIDE) only along that way, into its room
## before out of it, never along the side; any other piece the eight round it.
static func ways_off(root: LocalSpaceRoot) -> Array[Vector3]:
	if root.icon.has_meta(AT_SIDE):
		var out: Vector3 = root.transform.basis.z.normalized()
		return [-out, out]
	var round_it: Array[Vector3] = []
	for direction: int in range(8):
		round_it.append(Vector3(cos(direction * PI * 0.25), 0.0, sin(direction * PI * 0.25)))
	return round_it

## How far the land behind a door's front must rise over the floor it is entered from, within FACE_REACH of the front, for the door to
## be cut into a rock face (INTO_FACE) rather than stand free on the land (LEVEL).
const FACE_RISE: float = 2.5
const FACE_REACH: float = 4.0
## The icons that may be cut into a face: a cave's mouth always is; a gate or a door only where a face stands behind it.
const MOUTHS: Array[String] = ["cave"]
const FACE_DOORS: Array[String] = ["gate", "door"]

## The footing of the model of `root` (Placement): a cave's mouth, and a gate or a door with a rock face behind it (face_behind()), go
## INTO_FACE at the floor of the room they are entered from; everything else stands LEVEL. Replaces the icon-keyed
## seat_on_door_floor() that sank the hut west of 8344 (icon "door") into its hill (review 2026-10-18 point 11).
static func footing_of(root: LocalSpaceRoot, origin: Vector3i) -> Placement.Footing:
	var record: Dictionary = root.record
	var kind: String = str(record.get("icon", ""))
	if bool(record.get("inside", false)):
		return Placement.Footing.LEVEL
	if kind in MOUTHS:
		return Placement.Footing.INTO_FACE
	if kind in FACE_DOORS and face_behind(root, origin):
		return Placement.Footing.INTO_FACE
	return Placement.Footing.LEVEL

static func door_floor(root: LocalSpaceRoot, origin: Vector3i) -> float:
	var layout: MapLayout = root.catalogue.layout
	var outside: String = root.outside_room()
	if outside.is_empty() or not root.catalogue.room_table.has(outside) or layout.frame_of(outside) != MapLayout.WORLD:
		return NAN
	return RectIndex.room_transform(layout, outside, MapLayout.WORLD, origin).origin.y

## The floor an inset mouth (inset()) stands at: its door's floor, and a way up out of a river's sill over it, where the land stage cut its
## pocket into the bank at that sill (the way's BankMouth.SILL; bake/planes/mouth_land.py mouth_floor(), FIX.645).
static func mouth_floor(root: LocalSpaceRoot, origin: Vector3i) -> float:
	return door_floor(root, origin) + float(root.entry.get(BankMouth.SILL, 0.0))

static func miniature_floor(root: LocalSpaceRoot, origin: Vector3i) -> float:
	var layout: MapLayout = root.catalogue.layout
	var outside: String = root.outside_room()
	if outside.is_empty() or not root.catalogue.room_table.has(outside) or not layout.realised(outside):
		return NAN
	var floor_y: float = RectIndex.room_transform(layout, outside, MapLayout.WORLD, origin).origin.y
	return (root.transform.affine_inverse() * Vector3(0.0, floor_y, 0.0)).y

## Whether a rock face stands behind the model's front: the land FACE_REACH behind its front, across its middle, rises more than FACE_RISE
## over the floor it is entered from (the model faces -Z, toward that room).
static func face_behind(root: LocalSpaceRoot, origin: Vector3i) -> bool:
	var floor_y: float = door_floor(root, origin)
	if is_nan(floor_y) or root.icon == null:
		return false
	var box: AABB = bounds(root.icon)
	var placed: Transform3D = root.transform * root.icon.transform
	var layout: MapLayout = root.catalogue.layout
	for share: float in [0.3, 0.5, 0.7]:
		var at: Vector3 = placed * Vector3(lerpf(box.position.x, box.end.x, share), 0.0, box.position.z + minf(FACE_REACH, box.size.z))
		if layout.ground.at_local(Vector2(at.x, at.z), origin) - floor_y > FACE_RISE:
			return true
	return false

## A way in set into the rock wall behind it (MAPEDIT.90 round 3; the user, 2026-10-25: "Why can't the entrance be IN the wall
## beneath the room? ... Just the entrance, preferable with a fitting door leaf"; "This kind of cave entrance from above fits
## everywhere, where we have a rock wall behind"): a cave's mouth or a door whose way in faces a wall -- the land behind the model,
## within INSET_SEEK of its room's edge, rising from INSET_FOOT over the floor it is entered from to INSET_HOLD within INSET_STEEP --
## is rebuilt as PortalIcon.build_inset() and moved back to stand with its front at the wall's foot, at that floor. A hand's
## model file, a stair head and an earthen mound keep theirs.
const INSET_ICONS: Array[String] = ["cave", "door"]
## Read from the model's middle, 14 past it, an inset stood 5 to 22 past its room's side, out in the open before a far face (the
## user, MAPEDIT.333, 347, 353, 442: "like a room away and yet it also just stands there almost in the open"): from the room's
## edge, a face farther than this leaves the way's own model at the room's side, its rock and hill behind it.
const INSET_SEEK: float = 6.0
const INSET_STEP: float = 0.25
const INSET_FOOT: float = 0.3
const INSET_HOLD: float = PortalIcon.INSET_HEIGHT + 1.2
const INSET_STEEP: float = 6.0
## How far before the model's front (toward the room) the wall's foot is looked for from.
const INSET_FRONT: float = 3.0
## How far behind the wall's foot the inset's front is set (less than nothing: in front of it), so that its dark (PortalIcon.INSET_DARK
## behind the front) begins about at the foot, where the land does not yet stand in front of it, and the frame's rock reaches back
## into the rising face.
const INSET_INTO: float = -0.4
## The same for a dressed model (CaveMouth.DRESSED, its own front meets the foot): a unit before the foot, so that a cut face the bake raised
## (a step at the foot line, bake/planes/mouth_land.py) stands behind its front lip, not over it (8109, 14265: the land 6 to 9 over the door's floor
## at the front when it stood 0.4 before the foot), its dark (CaveMouth.PLUG_IN behind the front) in the cut.
const DRESSED_INTO: float = -1.0
## The opening's half width the wall must hold across (the land is read at its middle and both sides).
const INSET_HALF: float = PortalIcon.INSET_WIDTH * 0.5

## Where a wall stands behind a way in, from the rise of the land over its floor along the model's back (`rise`: z in the model's
## frame -> units over the floor across the opening: a float, or Vector2(least, most)): the z of the wall's foot, or NAN where no wall
## stands within `seek` -- the land must rise past INSET_HOLD (all across) within INSET_STEEP of where it first rises past INSET_FOOT
## (anywhere across: the opening's front never stands in land). Pure.
static func wall_foot(rise: Callable, seek: float = INSET_SEEK, start: float = 0.0, hold: float = INSET_HOLD) -> float:
	# Each rise is tried once, at its foot: a slope that only gets there over a long run is no wall, wherever it is read from.
	# Read from INSET_FRONT before the model's front (`start`), toward the room: land already over the floor there is no foot (the
	# room's floor lies under the land round it, and the inset's front would stand in that land).
	var z: float = start - INSET_FRONT
	var up: bool = spread(rise.call(z)).y > INSET_FOOT
	while z <= start + seek:
		var here: float = spread(rise.call(z)).y
		if here > INSET_FOOT and not up:
			up = true
			var ahead: float = z
			while ahead <= z + INSET_STEEP:
				if spread(rise.call(ahead)).x >= hold:
					return z
				ahead += INSET_STEP
		elif here <= INSET_FOOT:
			up = false
		z += INSET_STEP
	return NAN

## A rise read across the opening as Vector2(least, most): a float is both.
static func spread(value: Variant) -> Vector2:
	return value if value is Vector2 else Vector2(float(value), float(value))

## The kinds of way-in piece smaller than a cell that stand AT THE SIDE the way leaves their room by (to_side()): a cave's mouth, a
## door, a hut, a thicket's gap, a path's cairn and signpost, the waymark. A building, a tower, a town or a village fills its footprint,
## its front on the footprint's front (PortalIcon.place_model()) or where the bake stood it (BuildingFront).
const SIDE_ICONS: Array[String] = ["cave", "door", "hut", "path", "thicket", PortalIcon.WAYMARK]
## The buildings that stand at the side too where the bake stood none (BuildingFront: the world's land only) and they are smaller than a
## cell: a gate, a house, a tower or a chapel entered from a room of a miniature, or one the bake has no row for.
const SIDE_BUILDINGS: Array[String] = ["gate", "house", "tower", "dark_tower", "chapel"]
## Set on a model to_side() stood: inset() then keeps it at the side line where no face is found.
const AT_SIDE: StringName = &"at_side"
## How far short of the side line the back of a piece standing inside its room is kept (units).
const SIDE_BACK: float = 0.25
## How far the land under a free-standing piece (at its front and SIDE_PROBE behind it: where entrances_smoke reads a door's ground) may
## stand over its base before to_side() keeps it back before that land, and how far inside the side line its front may then stand at most.
const SIDE_LAND: float = 1.0
## ... and how far it may fall under the base (half of FOOT_LEAST: seat() reads more points and gave 112378 N's waymark a foot at 0.5).
const SIDE_FALL: float = 0.25
const SIDE_PROBE: float = 0.6
const SIDE_DEEP: float = 2.75

## The way-in piece of `root` at its side (to_side()), and a door standing free on the land as a hut there (`hut`:
## LocalSpaceRoot.free_door_as_hut(), asked once the door stands at the side; the hut built in its place is stood again).
static func at_side(root: LocalSpaceRoot, origin: Vector3i, hut: bool) -> void:
	to_side(root, origin)
	var was: PortalIcon = root.icon
	if hut:
		root.free_door_as_hut(origin)
	if root.icon != was:
		to_side(root, origin)

static func to_side(root: LocalSpaceRoot, origin: Vector3i) -> bool:
	var icon: PortalIcon = root.icon
	if icon == null or icon.pieces.is_empty() or root.display != "portal" or root.catalogue == null:
		return false
	var record: Dictionary = root.record
	if not (icon.kind in SIDE_ICONS or icon.kind in SIDE_BUILDINGS) or icon.has_meta(BuildingFront.META) or str(record.get("footprint_by", "")) == "hand" \
			or not LocalSpaceRoot.vertical_of(root.entry).is_empty() or not (record.get("stairwell", {}) as Dictionary).is_empty():
		return false
	var layout: MapLayout = root.catalogue.layout
	var way: Dictionary = EntranceModels.way_of(root.catalogue, record, icon.way_in())
	var room: String = str(way.get("room", ""))
	var side: int = CaveMouth.SIDES.find(str(way.get("dir", "")))
	if side < 0 or not root.catalogue.room_table.has(room):
		return false
	var active: StringName = layout.frame_of(room)
	if active != MapLayout.WORLD and not root.transform.basis.get_scale().is_equal_approx(Vector3.ONE):
		return false
	var box: AABB = icon.transform * bounds(icon)
	if box.size == Vector3.ZERO or box.size.x >= Grid.SIZE or box.size.z >= Grid.SIZE:
		return false
	var in_room: Transform3D = RectIndex.room_transform(layout, room, active, origin)
	var inverse: Transform3D = root.transform.affine_inverse()
	var line: Vector3 = inverse * (in_room * RectIndex.door_local(layout, room, side))
	var out: Vector3 = (inverse.basis * (in_room.basis * RectIndex.side_normal(side))).normalized()
	if out.z < 0.9:
		return false
	var front: float = box.position.z
	var middle: float = box.get_center().x
	if icon.has_meta("mouth_front"):
		var mouth: Vector3 = icon.transform * Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))
		front = mouth.z
		middle = mouth.x
	var inside: bool = bool(record.get("inside", false)) or icon.has_meta(CaveMouth.CLEAR)
	var move := Vector3(line.x - middle, 0.0, maxf(line.z - SIDE_BACK - box.end.z, 0.0) if inside else (line.z - front))
	# A waymark or a thicket stands where the bake laid its land: `back` behind the side line, its outer edge inside, its inner one outside.
	var row: Dictionary = marker_row(root) if icon.kind in MARKERS else {}
	if row.has("back"):
		move.z = line.z - float(row["back"]) - (box.end.z if bool(row.get("inside", false)) else front)
	if icon.kind == PortalIcon.WAYMARK:
		var tangent: Vector3 = in_room.basis.z if side % 2 == 0 else in_room.basis.x
		var reach: float = maxf(tangent.length() * Grid.SIZE * 0.5 - box.size.x * 0.5 - SIDE_BACK, 0.0)
		move.x = clampf(middle - line.x, -reach, reach) - (middle - line.x)
	# A waymark or a thicket with the bake's row walks nowhere to meet the land: the bake laid the land for it there (marker_floor()).
	if not icon.kind in INSET_ICONS and not row.has("back") and layout.ground != null and active == MapLayout.WORLD:
		var across: float = box.get_center().x + move.x
		var half: float = minf(box.size.x * 0.5, INSET_HALF)
		var land := func(x: float, z: float) -> float:
			var at: Vector3 = root.transform * Vector3(across + x, 0.0, z)
			return (inverse * Vector3(0.0, layout.ground.at_local(Vector2(at.x, at.z), origin), 0.0)).y
		var behind: float = minf(box.size.z, SIDE_PROBE)
		var base: float = box.position.y
		while true:
			var front_z: float = box.position.z + move.z
			var here: float = float(land.call(0.0, front_z))
			if is_nan(here):
				break
			base = maxf(box.position.y, here)
			var most: float = -INF
			var least: float = INF
			for x: float in [-half, 0.0, half]:
				for z: float in [front_z, front_z + behind]:
					var height: float = float(land.call(x, z))
					most = maxf(most, height)
					least = minf(least, height)
			if (most - base <= SIDE_LAND and base - least <= SIDE_FALL) or line.z - (front_z - INSET_STEP) > SIDE_DEEP:
				break
			move.z -= INSET_STEP
		move.y = base - box.position.y
	icon.position += move
	icon.set_meta(AT_SIDE, true)
	return true

## The small way-in pieces: the bake seats them (bake/planes/small_seats.py) and none gets a foot of rock.
const MARKERS: Array[String] = [PortalIcon.WAYMARK, "thicket"]

## The bake's row (mouth_seats `markers`) of the way of `root`'s waymark or thicket, {} with none.
static func marker_row(root: LocalSpaceRoot) -> Dictionary:
	var way: Dictionary = EntranceModels.way_of(root.catalogue, root.record, root.icon.way_in())
	var seats: Variant = KeptClear.mouth_seats(root.catalogue)
	if not seats is Dictionary:
		return {}
	var row: Variant = ((seats as Dictionary).get("markers", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))])
	return (row as Dictionary) if row is Dictionary else {}

## The height the bake seated `root`'s waymark or thicket at (its row's rise over its way's room's floor), NAN with no row.
static func marker_floor(root: LocalSpaceRoot, origin: Vector3i) -> float:
	var layout: MapLayout = root.catalogue.layout
	var row: Dictionary = marker_row(root)
	var room: String = str(EntranceModels.way_of(root.catalogue, root.record, root.icon.way_in()).get("room", ""))
	if not row.has("rise") or not root.catalogue.room_table.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		return NAN
	return RectIndex.room_transform(layout, room, MapLayout.WORLD, origin).origin.y + float(row["rise"])

## Rebuilds the model of `root` as an inset where a wall stands behind it (INSET_ICONS; CaveMouth's keeps its own), moves it back; true where it did. The model is then seated INTO_FACE at its door's floor (seat()).
static func inset(root: LocalSpaceRoot, origin: Vector3i, look: Dictionary) -> bool:
	var icon: PortalIcon = root.icon
	var record: Dictionary = root.record
	if not LocalSpaceRoot.vertical_of(root.entry).is_empty() or not (record.get("stairwell", {}) as Dictionary).is_empty():
		return false
	# E21 rule 4: a mouth the bake laid a pocket for is the inset in that pocket whatever the icon (2212 S's hobbit-hole hill and its turf
	# slab over the cut: the land is the hill); any other model only where it is a cave's or a door's and not an earthen mound.
	var pocketed: bool = CaveMouth.mouth_of(root.catalogue, record, EntranceModels.way_of(root.catalogue, record, icon.way_in())) \
		in CaveMouth.SEATED and not is_nan(CaveMouth.seat_of(root.catalogue, record, icon.way_in(), root.overlay).x)
	# A hand's model of the place keeps its own seat, but where the bake sets this way into the land (CaveMouth.SET_IN_PIECES) and laid its pocket:
	# the record still names the model the way does not show (the Dwarven Halls' hold; their gate stood on a tower of foot rock, MAPEDIT.330).
	var this_way: Dictionary = EntranceModels.way_of(root.catalogue, record, icon.way_in())
	var way_set_in: bool = str(BakedEdges.portal_on(root.catalogue, str(this_way.get("room", "")), str(this_way.get("dir", "")), str(record.get("id", ""))).get("piece", "")) in CaveMouth.SET_IN_PIECES
	if not str(record.get("model", "")).is_empty() and str(record.get("model", "")) != EntranceModels.BUILT and not (pocketed and way_set_in):
		return false
	if not pocketed and (not icon.kind in INSET_ICONS or icon.earthen or str(record.get("kind", "")) == "barrow"):
		return false
	var floor_y: float = door_floor(root, origin)
	if is_nan(floor_y):
		return false
	var layout: MapLayout = root.catalogue.layout
	var placed: Transform3D = root.transform * icon.transform
	# Across the opening: a dressed model's stands `aside` along the front (DressedMouth.dress(), its meta), not at the footprint's middle, which
	# on a footprint of two cells is a cell along the side from the room (5800: read 8 off, where the knoll the bake raised was not).
	var mid: float = float(icon.get_meta(CaveMouth.MIDDLE, 0.0))
	var rise := func(z: float) -> Vector2:
		var least: float = INF
		var most: float = -INF
		for x: float in [-INSET_HALF, 0.0, INSET_HALF]:
			var at: Vector3 = placed * Vector3(mid + x, 0.0, z)
			var over: float = layout.ground.at_local(Vector2(at.x, at.z), origin) - floor_y
			least = minf(least, over)
			most = maxf(most, over)
		return Vector2(least, most)
	# From the room's own edge on the way's side, not the footprint's middle nor its front: a footprint's front stood 5 to 10 past
	# its room's edge (71268, 14265: probe of 2026-11-07), the land already up in the gap, so no foot was found or one too deep.
	var front: float = float(icon.get_meta("mouth_front", bounds(icon).position.z))
	var way: Dictionary = EntranceModels.way_of(root.catalogue, record, icon.way_in())
	var edge: Vector3 = layout.ground.edge_point(str(way.get("room", "")), CaveMouth.SIDES.find(str(way.get("dir", ""))))
	var start: float = minf(front, (placed.affine_inverse() * Vector3(edge.x - origin.x * Grid.SIZE, 0.0, edge.z + origin.y * Grid.SIZE)).z)
	var dressed: bool = icon.has_meta("mouth_front")
	var side: int = CaveMouth.SIDES.find(str(way.get("dir", "")))
	var mouth: String = CaveMouth.mouth_of(root.catalogue, record, way)
	# A mouth the bake raised rock or a knoll for, or cut into a water room's bank, stands where the bake says (its seat, the land stage's
	# mouth_seats.json, CaveMouth.seat_of(): the opening's front at the foot of the face, across the side's middle; a bank's at the shore, its floor the
	# water's level); nothing is searched for in the land (FEAT.224 D1, 1c). One notion of the room's edge: the side line.
	if side >= 0 and mouth in CaveMouth.SEATED:
		var seat: Vector2 = CaveMouth.seat_of(root.catalogue, record, way, root.overlay)
		if not is_nan(seat.x):
			var line: Vector2 = seat_point(layout.rect_of(str(way.get("room", ""))), side, seat)
			var at_side: Vector3 = placed.affine_inverse() * Vector3(line.x - origin.x * Grid.SIZE, 0.0, -line.y + origin.y * Grid.SIZE)
			if icon.earthen:            # a hobbit-hole's hill or a mound: the bake's land is the hill, the inset its door (E21 rule 4)
				dressed = false
				icon.earthen = false
				icon.remove_meta("mouth_front")
			if not dressed: icon.build_inset(look, mouth != "hump",
					CaveMouth.crawl_of(root.catalogue, record, way), CaveMouth.frame_of(root.catalogue, record, way))
			var across: float = float(icon.get_meta(CaveMouth.MIDDLE, 0.0))
			var ahead: float = at_side.z + seat.x + CaveMouth.SEAT_FRONT - (front if dressed else 0.0)
			icon.position += icon.transform.basis * Vector3(at_side.x - across, 0.0, ahead)
			icon.set_meta("inset", at_side.z + seat.x)
			return true
		icon.position += icon.transform.basis * Vector3(0.0, 0.0, start - front)
		return false
	var foot: float = wall_foot(rise, INSET_SEEK, start, CaveMouth.HOLD if dressed else INSET_HOLD)
	if is_nan(foot):
		# No face: a cave's or a door's way in stands at its room's side all the same (MAPEDIT.333, 347, 353, 442): on the side line
		# where to_side() stood it (FIX.531: the plate's edge, `start`, lies up to a third of a cell inside the room, and the opening
		# stood there on flat ground, "a plain door standing like in the middle"), back toward the plate only as far as the land
		# stands over the floor at its front (the opening's front never stands in land).
		var stand: float = start
		if icon.has_meta(AT_SIDE):
			stand = front
			while stand > start and spread(rise.call(stand)).y > INSET_FOOT:
				stand = maxf(stand - INSET_STEP, start)
		icon.position += icon.transform.basis * Vector3(0.0, 0.0, stand - front)
		return false
	# CaveMouth's keeps its own model: its front, not the origin (the inset's front), meets the foot.
	if not dressed: icon.build_inset(look)
	icon.position += icon.transform.basis * Vector3(0.0, 0.0, foot + (DRESSED_INTO - front if dressed else INSET_INTO))
	icon.set_meta("inset", foot)
	return true

## The point on the side `side` (Grid.OFFSETS' order) of the room drawn at `rect` (cells) where a baked seat `seat` (out, along: units past
## the side, units along it from its middle; mouth_seats.json) stands, in the map's units (x east, y north), at the side line: the seat's
## `along` east on a north or south side, north on an east or west side (bake/planes/mouth_land.py frame(); E20: a pocket slid along its side).
static func seat_point(rect: Rect2, side: int, seat: Vector2) -> Vector2:
	var offset := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var along := Vector2(absf(offset.y), absf(offset.x)) * seat.y
	return (rect.get_center() + offset * rect.size * 0.5) * Grid.SIZE + along

## Seats the model of `root` on the ground under it through Placement: LEVEL on the highest ground under its real footprint, or
## INTO_FACE at its door's floor; a model that stands on a room's floor (inside it, a hand's `stands`: "anchor", the head of a way)
## stays at the level it was given. A foot of rock goes down to the lowest ground under it. Returns {"drop", "foot", "footing"}.
static func seat(root: LocalSpaceRoot, origin: Vector3i, look: Dictionary) -> Dictionary:
	var done := {"drop": 0.0, "foot": 0.0, "footing": -1}
	if not applies(root):
		return done
	var icon: PortalIcon = root.icon
	var box: AABB = bounds(icon)
	if box.size == Vector3.ZERO:
		return done
	# A building's front the bake stood on its side line (BuildingFront): at its room's floor, never moved off water, set into a face or
	# lowered onto the land; the bake laid the land under it at that floor (bake/planes/building_fronts.py).
	var stood: bool = icon.has_meta(BuildingFront.META)
	var set_in: bool = false if stood else inset(root, origin, look)
	if set_in:
		box = bounds(icon)
	elif not stood and not bool(root.record.get("inside", false)) and not icon.has_meta(CaveMouth.WATER):
		off_water(root, origin)     # (never the free rock in a room of water: it stands in the water at its side, knob_on_land())
	var layout: MapLayout = root.catalogue.layout
	var where: Placement.Spot = Placement.spot(LandPoints.ground_through(layout, origin, root.transform))
	where.box = box
	var footing: Placement.Footing = Placement.Footing.INTO_FACE if stood or set_in or str(icon.get_meta("entrance_look", "")) in CaveMouth.DRESSED \
		else footing_of(root, origin)
	# A model with too little air under it for a foot sits down on the land (MAPEDIT.90 C, the user, 2026-10-23, of the dolmen over
	# the way down at the Old Cemetery 12904: "The model needs to be dipped into the ground, so that at least its lower plane touches
	# the ground").
	where.close_air = not stood
	# A way-in model (PortalIcon.build_entrance()) gets no rock of the game's under it: the bake seated it (`stood`) or left it to this
	# plain spot, where its base comes down to the lowest land under it, the uphill side in the slope (B3 step 2c).
	var entrance: bool = icon.has_meta(PortalIcon.ENTRANCE_META)
	# Never one under a waymark or a thicket either, row or none (FIX.1304).
	var marker: bool = icon.kind in MARKERS
	where.no_foot = marker or (entrance and not stood)
	var was: float = icon.position.y
	var on_floor: float = NAN
	# A model that is its own ground where the land is cut away under it (FootRead.cuts_land(), FIX.308: Rivendell's valley,
	# its river in a gorge of its own) sinks till the top of its banks (`model_rim`, a share of its height) meets the land along
	# its footprint's edge (rim_ground()): no foot, nothing of its sides over the land round it. At its lowest land it sank
	# under the land's own river, whose water covered it.
	# A hand's footing "draped" (Fornost's tile under the Downs) lays its ground on the land's slope over the hole, as a town's is.
	var said: String = str(root.record.get("footing", ""))
	var cut: bool = not stood and said == "cut" and FootRead.cuts_land(root.catalogue.layout, root.space) and may_drop(root) and where.ground.is_valid()
	# A model with a ground layer (its piece's `ground_line`, WayModel.ground_line(): the ruined catacomb's paving over its narrow
	# base) sinks alike till that layer meets the land along its footprint's edge, a little under it: the base in the ground, never on
	# a plinth and a foot of rock (the user, 2026-11-05).
	var line: float = WayModel.ground_line_of_path(str(icon.get_meta("model", "")))
	# Whether or not it may drop: the catacomb at a space's way down stands on its anchor room's floor, where it stood on its base and
	# a foot of rock (Earthy Passage at 13612).
	var grounded: bool = not stood and not cut and line > 0.0 and footing == Placement.Footing.LEVEL and where.ground.is_valid()
	# A free marker (DRAPED_MARKERS) is laid on the land the same way, piece by piece: its signpost and its stone stand up to a cell apart,
	# and one LEVEL seat of that wide box hung a crag foot under the whole of it (FIX.531: 110774 N, 11950 N, a dark slab along the side).
	var settled: bool = not stood and not cut and not grounded and (icon.kind in SETTLED or said == "draped" or icon.kind in DRAPED_MARKERS) \
		and (may_settle(root, origin) or icon.kind in DRAPED_MARKERS) and footing == Placement.Footing.LEVEL and where.ground.is_valid()
	var middle: float = NAN
	if cut:
		var tall: float = (icon.basis * Vector3(0.0, box.size.y, 0.0)).y
		where.level = rim_ground(icon, box, where.ground) - float(root.record.get("model_rim", 1.0)) * tall - Placement.bottom_of(icon, box)
		where.close_air = false
		footing = Placement.Footing.SINK
	elif grounded:
		# Leaned to the land (at most Placement.MAX_LEAN), then raised or lowered till its ground layer meets the land along its edge: on a
		# steep slope a level one showed its base on the downhill side (the user, 2026-11-05: "Tilt with the slope").
		var lean: Placement.Spot = Placement.spot(where.ground)
		lean.box = box
		Placement.lean_to(icon, lean)
		where.level = icon.position.y + Placement.rim_gap(icon, box, box.position.y + line * box.size.y, where.ground) - WayModel.GROUND_LINE_SINK
		where.close_air = false
		footing = Placement.Footing.SINK
	elif settled:
		# A whole settlement (a walled town, a village) sits in the land, never on a plinth (FIX.308, the user, 2026-10-28: "The city icon
		# sits on this bulky thermopaste like glue strip"; Fornost stood 5.2 over the lowest land under it on a foot of rock, Bree 1.6):
		# SINK at the land under its middle, then draped over the land (Placement.drape()), no foot.
		middle = float(where.ground.call(icon.position))
		where.level = middle - Placement.bottom_of(icon, box) - Placement.DRAPE_SINK
		where.close_air = false
		footing = Placement.Footing.SINK
	elif stood:
		var floor_y: float = door_floor(root, origin) + BuildingFront.rise_of(icon.get_meta(BuildingFront.META) as Dictionary)
		where.level = (root.transform.affine_inverse() * Vector3(0.0, floor_y, 0.0)).y if not is_nan(floor_y) \
			else icon.position.y + Placement.bottom_of(icon, box)
	elif head_aloft(root, icon, box):
		where.level = icon.position.y
		footing = Placement.Footing.HANG
	elif icon.earthen:
		# An earthen mound (a barrow's) sits down into the land at its footprint's level, the level it was given, never raised onto the
		# highest ground under it on a foot of rock (the user, 2026-10-21; the Angmar Burial Mound stood 4.16 over its footprint).
		where.level = icon.position.y
		footing = Placement.Footing.SINK
	elif not may_drop(root) and footing == Placement.Footing.LEVEL:
		# On a room's floor: the level it was given, a foot under it where the land falls away.
		where.level = icon.position.y + Placement.bottom_of(icon, box)
		footing = Placement.Footing.INTO_FACE
		# A room of a miniature drawn over the land (a terrace on its ledge, its own skirt round it): the ground it stands on is that
		# floor where the land lies lower. Moria's gate on The Great Gates' terrace (17903, gate:hand:great-gates) hung a crag of
		# 4.9 down to the land through the terrace, out over the marble stair's head before it.
		on_floor = miniature_floor(root, origin)
		if not is_nan(on_floor):
			var land: Callable = where.ground
			var floor_local: float = on_floor
			where.ground = func(local: Vector3) -> float: return maxf(float(land.call(local)), floor_local)
	elif footing == Placement.Footing.INTO_FACE:
		var floor_y: float = mouth_floor(root, origin) if set_in else door_floor(root, origin)
		# A free-standing piece to_side() stood on the land of the side line (a waymark, a thicket) keeps that level before a face:
		# at the room's floor it stood under the land there (112378 N, 112132 W, FIX.531).
		var on_land: bool = icon.has_meta(AT_SIDE) and not icon.kind in INSET_ICONS
		where.level = (root.transform.affine_inverse() * Vector3(0.0, floor_y, 0.0)).y if not is_nan(floor_y) and not on_land \
			else icon.position.y + Placement.bottom_of(icon, box)
	var seated: float = marker_floor(root, origin) if marker and not settled else NAN
	if not is_nan(seated):
		where.level = (root.transform.affine_inverse() * Vector3(0.0, seated, 0.0)).y
		footing = Placement.Footing.INTO_FACE
	var placed: Dictionary = Placement.place(icon, where, footing)
	if not is_nan(on_floor):
		# What the contract reads the foot against (placement_contract_smoke): the floor it stands on, over the land.
		var meta: Dictionary = icon.get_meta(Placement.META)
		meta["floor"] = on_floor
		icon.set_meta(Placement.META, meta)
	if settled:
		var taken: Callable = taken_round(root, origin) if icon.kind in SETTLED else Callable()
		icon.set_meta(SettlementHouses.PLACE, "%s at room %s" % [root.space, root.entry.get("room", "")])
		var lay := DrapeJob.new(icon, icon.pieces, where.ground, middle, icon.kind not in DRAPED_MARKERS, icon.kind == "town", taken)
		if icon.kind in SETTLED and DrapeJob.runs_later():
			root.lay_later(lay)
		else:
			lay.now()
	var foot: float = float(placed["foot"])
	# A front the bake stood raises no foot of rock (a kit house gets a stone footing where the land falls away, FrontFooting): the bake owns the land under it (a hole is the bake's to fill, not a grey crag of the game's).
	# A way-in model, seated or not, raises none either (`entrance`: its base is already at the lowest land, Placement no_foot).
	if foot > 0.0 and not marker and not stood and not entrance and not settled and not cut and not grounded:
		lay_foot(icon, box, foot + FOOT_SINK, look)
		done["foot"] = foot
	if stood and icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		FrontFooting.lay(icon, where.ground)
	done["drop"] = was - icon.position.y
	done["footing"] = int(footing)
	icon.set_meta("footing", done)
	return done

static func head_aloft(root: LocalSpaceRoot, icon: PortalIcon, box: AABB) -> bool:
	return not LocalSpaceRoot.vertical_of(root.entry).is_empty() and icon.position.y + Placement.bottom_of(icon, box) > Placement.FOOT_LEAST

## The mean height of the land along the edge of `box` (the model's bounds in its own frame) as `icon` stands, RIM_POINTS a side:
## what the banks of a model set into a hole cut in the land meet (seat(), FootRead.cuts_land()).
const RIM_POINTS: int = 6
static func rim_ground(icon: Node3D, box: AABB, ground: Callable) -> float:
	var total: float = 0.0
	var count: int = 0
	for side: int in range(4):
		for step: int in range(RIM_POINTS):
			var t: float = (float(step) + 0.5) / float(RIM_POINTS)
			var local := Vector3(box.position.x + box.size.x * t, 0.0, box.position.z if side == 0 else box.end.z) if side < 2 \
				else Vector3(box.position.x if side == 2 else box.end.x, 0.0, box.position.z + box.size.z * t)
			total += float(ground.call(icon.transform * local))
			count += 1
	return total / float(count)

static func lay_foot(icon: PortalIcon, box: AABB, depth: float, look: Dictionary) -> void:
	if icon.has_meta(HouseKitCrown.PLAN_FOOT_META):
		HouseKitCrown.sink_plan_foot(icon, depth - box.position.y)
	else:
		add_foot(icon, box, depth, look)

## A crag of rock under the model from its base down `depth`, the box's rectangle and a little more.
## Never under a way-in model: the bake seats those (tests/test_entrance_no_foot.py).
static func add_foot(icon: PortalIcon, box: AABB, depth: float, look: Dictionary) -> void:
	assert(not icon.has_meta(PortalIcon.ENTRANCE_META), "a way-in model's footing is the bake's, never a foot of rock of the game's")
	var low := Vector2(box.position.x - FOOT_OUTSET, box.position.z - FOOT_OUTSET)
	var high := Vector2(box.end.x + FOOT_OUTSET, box.end.z + FOOT_OUTSET)
	var top: float = box.position.y + 0.05
	var crag: Mesh = NatureMeshes.mesh(FOOT_PIECE)
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var rock: Material = Palette.shade(crag.surface_get_material(0) as StandardMaterial3D, tint, float(look.get("saturation", Palette.SATURATION))) \
		if crag != null else PortalIcon.plain_material(tint * RockSkin.TONE)
	if crag != null:
		var shape: AABB = crag.get_aabb()
		var across: float = (high.x - low.x) / (FOOT_SHELF.size.x * shape.size.x)
		var along: float = (high.y - low.y) / (FOOT_SHELF.size.y * shape.size.z)
		var down: float = depth / shape.size.y
		var seat := Vector3(low.x - (shape.position.x + FOOT_SHELF.position.x * shape.size.x) * across, top - shape.end.y * down,
			low.y - (shape.position.z + FOOT_SHELF.position.y * shape.size.z) * along)
		icon.add_piece(crag, Transform3D(Basis.from_scale(Vector3(across, down, along)), seat), rock, Placement.FOOT)
		return
	var block := ShapeLibrary.make_box(Vector3(high.x - low.x, depth, high.y - low.y))
	icon.add_piece(block, Transform3D(Basis(), Vector3((low.x + high.x) * 0.5, top - depth * 0.5, (low.y + high.y) * 0.5)), rock, Placement.FOOT)

## A face of a stone footing seen from the side `toward` points to. Stone is drawn on its front only and Godot's front runs
## clockwise, unlike MapRoof.facing_triangle(), whose faces are for materials drawn on both sides.
static func stone_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	var outward: bool = normal.dot(toward) >= 0.0
	tool.set_normal((normal if outward else -normal).normalized())
	for point: Vector3 in ([a, c, b] if outward else [a, b, c]):
		tool.add_vertex(point)


static func stone_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	stone_triangle(tool, a, b, c, toward)
	stone_triangle(tool, a, c, d, toward)


static func house_skirt(outline: PackedVector2Array, top: float, soil: Callable, scale: float, capped: bool = false) -> ArrayMesh:
	if outline.size() < 4 or scale <= 0.0:
		return null
	var rim := PackedVector2Array()
	var bottom := PackedFloat32Array()
	var centre := Vector2.ZERO
	var exposed := false
	for i: int in range(outline.size() - 1):
		var a := outline[i]
		var b := outline[i + 1]
		var count := maxi(1, ceili(a.distance_to(b) * scale / 0.5))
		for j: int in range(count):
			var p := a.lerp(b, float(j) / count)
			var ground := float(soil.call(p))
			if not is_finite(ground):
				return null
			exposed = exposed or (top - ground) * scale > 0.08
			rim.append(p)
			centre += p
			bottom.append(minf(top, ground) - 0.12 / scale)
	if not exposed:
		return null
	centre /= rim.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(rim.size()):
		var j := (i + 1) % rim.size()
		var a := Vector3(rim[i].x, top, rim[i].y)
		var b := Vector3(rim[j].x, top, rim[j].y)
		var out := (a + b) * 0.5 - Vector3(centre.x, top, centre.y)
		stone_quad(tool, a, b, Vector3(b.x, bottom[j], b.z), Vector3(a.x, bottom[i], a.z), out)
	if capped:
		var corners := outline.slice(0, outline.size() - 1)
		var order := Geometry2D.triangulate_polygon(corners)
		for i: int in range(0, order.size(), 3):
			stone_triangle(tool, Vector3(corners[order[i]].x, top, corners[order[i]].y), Vector3(corners[order[i + 1]].x, top, corners[order[i + 1]].y),
				Vector3(corners[order[i + 2]].x, top, corners[order[i + 2]].y), Vector3.UP)
	return GpuReadback.made(tool)


const SLAB_THICK: float = 0.45
const CHANNEL_CLEAR: float = 0.25
const BANK_THICK: float = 0.5
const SUPPORT_STEP: float = 0.5

static func polygon_unique(outline: PackedVector2Array) -> PackedVector2Array:
	var unique := PackedVector2Array()
	for point: Vector2 in outline:
		if unique.is_empty() or unique[unique.size() - 1].distance_to(point) > 0.0001:
			unique.append(point)
	if unique.size() > 1 and unique[0].distance_to(unique[unique.size() - 1]) <= 0.0001:
		unique.remove_at(unique.size() - 1)
	return unique

static func segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var length_sq := ab.length_squared()
	if length_sq <= 0.0:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
	return point.distance_to(a + ab * t)

static func path_distance(point: Vector2, path: PackedVector2Array) -> float:
	var least := INF
	for i: int in range(path.size() - 1):
		least = minf(least, segment_distance(point, path[i], path[i + 1]))
	return least

static func polygon_distance(point: Vector2, polygon: PackedVector2Array) -> float:
	var least := INF
	for i: int in range(polygon.size()):
		least = minf(least, segment_distance(point, polygon[i], polygon[(i + 1) % polygon.size()]))
	return least

static func polygon_centre(polygon: PackedVector2Array) -> Vector2:
	var centre := Vector2.ZERO
	for point: Vector2 in polygon:
		centre += point
	return centre / maxf(float(polygon.size()), 1.0)

static func waterway_under(layout: MapLayout, roof: MapRoof, origin: Vector3i, hull: PackedVector2Array) -> Dictionary:
	if layout.ground == null or layout.ground.land == null or layout.ground.land.surface == null or hull.size() < 3:
		return {}
	var surface := layout.ground.land.surface
	var polygon := polygon_unique(hull)
	if polygon.size() < 3:
		return {}
	var scale := maxf(absf(roof.scale.x), 0.001)
	var back: Transform3D = roof.transform.affine_inverse()
	var shift := Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE)
	var best := {}
	var best_gap := INF
	var footprint := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon:
		footprint = footprint.expand(point)
	for row: Dictionary in surface.sockets:
		if not row.has("waterway") or not row["waterway"] is Dictionary:
			continue
		var spec: Dictionary = row["waterway"]
		var raw_path: Variant = spec.get("path", [])
		var centre: Variant = row.get("centre", [])
		if not raw_path is Array or (raw_path as Array).size() < 2 or not centre is Array or (centre as Array).size() < 2:
			continue
		var width := float(spec.get("width", 0.0))
		if width <= 0.0:
			continue
		var local_path := PackedVector2Array()
		for raw: Variant in (raw_path as Array):
			if not raw is Array or (raw as Array).size() < 2:
				continue
			var world := Vector3(float(centre[0]) * Grid.SIZE + float(raw[0]), 0.0, -float(centre[1]) * Grid.SIZE - float(raw[1]))
			var local: Vector3 = back * (world - shift)
			local_path.append(Vector2(local.x, local.z))
		if local_path.size() < 2:
			continue
		var half := width * 0.5 / scale
		var bounds := Rect2(local_path[0], Vector2.ZERO)
		for point: Vector2 in local_path:
			bounds = bounds.expand(point)
		if not footprint.intersects(bounds.grow(half + CHANNEL_CLEAR), true):
			continue
		var near := false
		for i: int in range(local_path.size() - 1):
			var a := local_path[i]
			var b := local_path[i + 1]
			var count := maxi(1, ceili(a.distance_to(b) / SUPPORT_STEP))
			for k: int in range(count + 1):
				var point := a.lerp(b, float(k) / float(count))
				if Geometry2D.is_point_in_polygon(point, polygon) or polygon_distance(point, polygon) <= half + CHANNEL_CLEAR:
					near = true
					break
			if near:
				break
		if not near:
			continue
		var gap := path_distance(polygon_centre(polygon), local_path) - half
		if gap < best_gap:
			best_gap = gap
			best = {"path": local_path, "half": half}
	return best

static func waterway_support(outline: PackedVector2Array, top: float, soil: Callable, scale: float, channel: Dictionary) -> ArrayMesh:
	var polygon := polygon_unique(outline)
	if polygon.size() < 3 or scale <= 0.0:
		return null
	var path: PackedVector2Array = channel.get("path", PackedVector2Array())
	var half := float(channel.get("half", 0.0))
	var clearance := half + CHANNEL_CLEAR / scale
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var slab_bottom := top - SLAB_THICK / scale
	var centre := polygon_centre(polygon)
	for i: int in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var out := ((a + b) * 0.5) - centre
		var out3 := Vector3(out.x, 0.0, out.y)
		stone_quad(tool, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, slab_bottom, b.y), Vector3(a.x, slab_bottom, a.y), out3)
		stone_triangle(tool, Vector3(centre.x, top, centre.y), Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3.UP)
		stone_triangle(tool, Vector3(centre.x, slab_bottom, centre.y), Vector3(a.x, slab_bottom, a.y), Vector3(b.x, slab_bottom, b.y), Vector3.DOWN)
		any = true
	var step := SUPPORT_STEP / maxf(scale, 0.01)
	for i: int in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var count := maxi(1, ceili(a.distance_to(b) / step))
		for j: int in range(count):
			var p0 := a.lerp(b, float(j) / float(count))
			var p1 := a.lerp(b, float(j + 1) / float(count))
			var mid := (p0 + p1) * 0.5
			if path_distance(mid, path) <= clearance:
				continue
			var ground0 := float(soil.call(p0))
			var ground1 := float(soil.call(p1))
			if not is_finite(ground0) or not is_finite(ground1):
				return null
			var bottom0 := minf(top, ground0) - 0.12 / scale
			var bottom1 := minf(top, ground1) - 0.12 / scale
			var out := mid - centre
			stone_quad(tool, Vector3(p0.x, top, p0.y), Vector3(p1.x, top, p1.y),
				Vector3(p1.x, bottom1, p1.y), Vector3(p0.x, bottom0, p0.y), Vector3(out.x, 0.0, out.y))
			any = true
	if path.size() >= 2:
		for i: int in range(path.size() - 1):
			var a := path[i]
			var b := path[i + 1]
			var count := maxi(1, ceili(a.distance_to(b) / step))
			for j: int in range(count):
				var q0 := a.lerp(b, float(j) / float(count))
				var q1 := a.lerp(b, float(j + 1) / float(count))
				var direction := q1 - q0
				if direction.length_squared() < 1e-8:
					continue
				direction = direction.normalized()
				var normal := Vector2(-direction.y, direction.x)
				for side: float in [-1.0, 1.0]:
					var bank := normal * (clearance + BANK_THICK * 0.5 / scale) * side
					var w0 := q0 + bank
					var w1 := q1 + bank
					if not Geometry2D.is_point_in_polygon((w0 + w1) * 0.5, polygon):
						continue
					if minf(path_distance(w0, path), path_distance(w1, path)) < clearance + BANK_THICK * 0.49 / scale:
						continue
					var ground0 := float(soil.call(w0))
					var ground1 := float(soil.call(w1))
					if not is_finite(ground0) or not is_finite(ground1):
						continue
					var bottom0 := minf(top, ground0) - 0.12 / scale
					var bottom1 := minf(top, ground1) - 0.12 / scale
					var thick := normal * BANK_THICK * side / scale
					var inner := normal * clearance * side
					var face0 := Vector3(q0.x + inner.x, 0.0, q0.y + inner.y)
					var face1 := Vector3(q1.x + inner.x, 0.0, q1.y + inner.y)
					var back0 := face0 + Vector3(thick.x, 0.0, thick.y)
					var back1 := face1 + Vector3(thick.x, 0.0, thick.y)
					var toward := Vector3(-normal.x * side, 0.0, -normal.y * side)
					stone_quad(tool, Vector3(face0.x, top, face0.z), Vector3(face1.x, top, face1.z),
						Vector3(face1.x, bottom1, face1.z), Vector3(face0.x, bottom0, face0.z), toward)
					stone_quad(tool, Vector3(back0.x, top, back0.z), Vector3(back1.x, top, back1.z),
						Vector3(back1.x, bottom1, back1.z), Vector3(back0.x, bottom0, back0.z), -toward)
					any = true
	return GpuReadback.made(tool) if any else null

static func support_house(roof: MapRoof, layout: MapLayout, origin: Vector3i) -> void:
	if not TypedRead.flag(roof.house, "masonry_foundation"):
		return
	if not roof.has_meta("turf_model") or roof.named_model.is_empty() or roof.dug_in or roof.rooms.size() != 1:
		return
	if not layout.has_land() or not layout.on_its_ground(roof.anchor_id) or layout.terrain_of(roof.anchor_id) != "INDOORS":
		return
	var box := roof.turf_extent
	var scale := roof.scale.y
	if scale <= 0.0 or box.size.y <= 0.0:
		return
	var top := box.position.y
	var floor_y := roof.position.y + top * scale
	var drop := floor_y - ground_under(layout, box, roof.transform, origin).x
	if drop <= 0.08:
		var low := Vector2(box.position.x, box.position.z)
		var high := Vector2(box.end.x, box.end.z)
		var extent := PackedVector2Array([low, Vector2(low.x, high.y), high, Vector2(high.x, low.y)])
		if waterway_under(layout, roof, origin, extent).is_empty():
			return
	var points := PackedVector2Array()
	for piece: MeshInstance3D in roof.pieces:
		if roof.label_of(piece) != MapRoof.TURF_MODEL or piece.has_meta(HouseDoor.LEAF):
			continue
		for surface: int in range(piece.mesh.get_surface_count()):
			var vertices: PackedVector3Array = GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				var p := piece.transform * vertex
				if p.y <= top + box.size.y * 0.08:
					points.append(Vector2(p.x, p.z))
	if points.size() < 3:
		return
	var hull := Geometry2D.convex_hull(points)
	if hull.size() < 3:
		return
	var soil := func(point: Vector2) -> float:
		var at := roof.transform * Vector3(point.x, top, point.y)
		return top + (layout.ground.at_local(Vector2(at.x, at.z), origin) - floor_y) / scale
	var channel := waterway_under(layout, roof, origin, hull)
	if channel.is_empty() and drop <= 0.08:
		return
	if not channel.is_empty():
		var support := waterway_support(hull, top, soil, scale, channel)
		if support != null:
			roof.add_mesh(support, HouseScans.material_for("stone"), Placement.FOOT)
		return
	var skirt := house_skirt(hull, top, soil, scale)
	if skirt != null:
		roof.add_mesh(skirt, HouseScans.material_for("stone"), Placement.FOOT)
