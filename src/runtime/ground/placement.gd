class_name Placement
extends RefCounted

# ONE placement for everything that stands on the land (the refactor of 2026-10-17, part C; the review of 2026-10-18, root A):
# place(node, spot, footing). The footing is the rule that says how high `node` stands, from the ground the spot reads
# (GroundHeight.at() through the frame the node stands in); nothing outside this file writes a placed thing's y
# (tests/architecture_smoke.gd, kind placement_y). Every placed node keeps what was done in its META, which
# tests/placement_contract_smoke.gd checks against at() itself.
#
#   LEVEL      buildings, huts, towers: level, on the highest ground under their footprint (never sunk into the hill), a foot or
#              plinth (the caller's, ModelFooting) down to the lowest. Every part of one building from that one base.
#   INTO_FACE  a cave's mouth, and a gate or door cut into a rock face: at the floor of the room it is entered from (spot.level),
#              its back in the face; a foot down to the lowest ground where the land falls away.
#   SLOPE      rocks, grass, scatter, props of the open: on the ground under them, turned to the slope where asked.
#   STAND      mobs, players, items: inside the room's stand area (surface.json's plate, RoomGround), on the ground.
#   EDGE       stairwells, doors, signs: at the stand area's edge (GroundHeight.edge_point()), facing their target, on the ground.
#   HANG       ladders and ropes against a face or a deck's edge: at the height given (spot.level, GroundWays' own).
#   WALL       murals and what hangs on a wall: at the wall's own seat (spot.level).
#   SINK       an earthen model (a barrow's mound; PortalIcon.earthen): at the level given (spot.level, its footprint's level), sunk
#              into the land round it as an earthen mound sits down into it; never raised to the highest ground, no foot.
#              A whole settlement's model (a walled town, a village; ModelFooting.SETTLED) is SINK at the ground under its middle and
#              then draped (drape()): every vertex follows the land under it, so it sits in the land with no plinth (FIX.308).

enum Footing { LEVEL, INTO_FACE, SLOPE, STAND, EDGE, HANG, WALL, SINK }

const NAMES: Array[String] = ["LEVEL", "INTO_FACE", "SLOPE", "STAND", "EDGE", "HANG", "WALL", "SINK"]
## The label of the foot of rock laid under a model (ModelFooting.add_foot()), and of no other piece: a model's own pieces take other names.
const FOOT: String = "Foot"

## Whether `piece` is a foot of rock (FOOT), by the label PortalIcon.add_piece() keeps (its meta "label"), never by the node's name, which
## Godot renames where a piece of that name is already there: a waymark's own base named "Foot" left the rock foot under it renamed and read
## as the model, its bottom 2.8 under the stone (FIX.665: the rivendell-2 waymark at 7488 W read as a door under the land), as a dark
## tower's ground storey once did (cave:mume:5892487).
static func is_foot(piece: Node) -> bool:
	return piece != null and str(piece.get_meta("label", piece.name)) == FOOT

## What place() leaves on the node: {"footing", "lift", "low", "high", "level", "foot"}.
const META: StringName = &"placed"
## How far a LEVEL model's base goes into the highest ground under it: a few centimetres, so no sliver of air shows at its uphill
## side (MapProps' FRONTAGE_SINK).
const LEVEL_SINK: float = 0.05
## How far over the lowest ground a LEVEL or INTO_FACE base may stand before it needs a foot.
const FOOT_LEAST: float = 0.3
## The most a SLOPE node leans to the slope, in radians.
const MAX_LEAN: float = 0.3
## How far over the water's surface what stands on the water (a dock's or a pier's deck, a stepping stone) stands at the least: never
## at it, where the one flat sheet of the water would fight it (the user, 708 A Small Pond: "the dock flickers").
const WATER_CLEAR: float = 0.3
## The node's meta holding the water's surface under it in its parent's frame (Spot.water for every later place() of it, seat()).
const WATER: StringName = &"placed_water"
## The grid a footprint's ground is read on (LEVEL, INTO_FACE): GRID x GRID points over its box.
const GRID: int = 5

## Where and on what a node is placed.
class Spot:
	extends RefCounted
	## Where it stands, in its parent's frame (x, z); INF keeps the node's own.
	var xz := Vector2.INF
	var ground: Callable = Callable()
	## The node's footprint in its own frame (LEVEL, INTO_FACE; SLOPE's reach). Empty: a point.
	var box := AABB()
	## INTO_FACE: the door's floor; HANG and WALL: the height given (parent's frame).
	var level: float = NAN
	## Over the rule: the model's pivot over its foot (+), a sink into the ground (-).
	var lift: float = 0.0
	## SLOPE: lean the node to the slope (at most MAX_LEAN).
	var lean: bool = false
	## SLOPE with `lean`: lean only along this horizontal direction (parent's frame), pitched to the ground's rise along it and never
	## rolled across it, at most MAX_PITCH: a wall's or a fence's piece following the land along its line. ZERO leans every way.
	var lean_along := Vector3.ZERO
	## STAND: the stand area (PlateRim.plate_of()), the spot kept inside it; its units are the parent frame's.
	var stand: Dictionary = {}
	## EDGE: the point it faces (parent's frame); INF faces as it is.
	var facing := Vector3.INF
	## The water's surface under it (parent's frame), NAN on dry land: LEVEL, SLOPE, STAND and EDGE never put it under that + WATER_CLEAR
	## (else the node's WATER meta).
	var water: float = NAN
	## LEVEL, INTO_FACE: where the air under the base is too little for a foot (FOOT_LEAST or less), the base comes down to the
	## lowest ground under it: a model sits on the land, never a hand over it (MAPEDIT.90 C, the dolmen at 12904). SINK: the
	## base never stands over the lowest ground under it.
	var close_air: bool = false
	## LEVEL, INTO_FACE: the base never stands over the lowest ground under it, however far that is below: no air, so no foot of rock
	## (a way-in model's: the bake owns what stands under it, ModelFooting.seat()).
	var no_foot: bool = false

## A spot at `xz` on `ground`.
static func spot(ground: Callable, xz: Vector2 = Vector2.INF, lift: float = 0.0) -> Spot:
	var made := Spot.new()
	made.ground = ground
	made.xz = xz
	made.lift = lift
	return made

## Places `node` by `footing` on `spot`. Returns {"y", "low", "high", "foot"}: the y given, the lowest and the highest ground
## under it, and how far its base stands over the lowest ground (LEVEL, INTO_FACE: the foot the caller builds), 0 otherwise.
static func place(node: Node3D, where: Spot, footing: Footing) -> Dictionary:
	if where.xz != Vector2.INF:
		var at: Vector2 = where.xz
		if footing == Footing.STAND and not where.stand.is_empty():
			at = PlateRim.clip_slot(where.stand, Vector2(at.x, -at.y)) * Vector2(1.0, -1.0)
		node.position = Vector3(at.x, node.position.y, at.y)
	var done := {"y": node.position.y, "low": NAN, "high": NAN, "foot": 0.0}
	if not where.ground.is_valid() and footing in [Footing.LEVEL, Footing.SLOPE, Footing.STAND, Footing.EDGE]:
		return done
	match footing:
		Footing.LEVEL, Footing.INTO_FACE:
			var under: Vector2 = ground_under(node, where)
			done["low"] = under.x
			done["high"] = under.y
			var base: float = under.y - LEVEL_SINK if footing == Footing.LEVEL else where.level
			if is_nan(base):
				base = under.y - LEVEL_SINK
			if base > under.x and (where.no_foot or (where.close_air and base - under.x <= FOOT_LEAST)):
				base = under.x
			node.position.y = base - bottom_of(node, where.box) + where.lift
			var air: float = base - under.x
			done["foot"] = air if air > FOOT_LEAST else 0.0
		Footing.SLOPE, Footing.STAND, Footing.EDGE:
			var here: float = where.ground.call(node.position)
			done["low"] = here
			done["high"] = here
			node.position.y = here + where.lift
			if footing == Footing.SLOPE and where.lean:
				lean_to(node, where)
			if footing == Footing.EDGE and where.facing != Vector3.INF:
				var toward := Vector3(where.facing.x - node.position.x, 0.0, where.facing.z - node.position.z)
				if toward.length() > 0.001:
					node.rotation.y = atan2(-toward.x, -toward.z)
		Footing.HANG, Footing.WALL:
			node.position.y = where.level + where.lift
		Footing.SINK:
			node.position.y = where.level + where.lift
			if where.ground.is_valid() and where.box.size != Vector3.ZERO:
				var under_sink: Vector2 = ground_under(node, where)
				done["low"] = under_sink.x
				done["high"] = under_sink.y
				# Sunk, and never over the lowest land under it where a spot asks (close_air): a hobbit hole's mound at Scary's field
				# (2625) stood 0.8 over the land at its footprint's level.
				var sunk_base: float = node.position.y + bottom_of(node, where.box) - where.lift
				if where.close_air and sunk_base > under_sink.x:
					node.position.y -= sunk_base - under_sink.x
	var water: float = where.water if not is_nan(where.water) else TypedRead.num_of(node.get_meta(WATER, NAN), NAN)
	if not is_nan(water) and footing in [Footing.LEVEL, Footing.SLOPE, Footing.STAND, Footing.EDGE]:
		node.position.y = maxf(node.position.y, water + WATER_CLEAR)
		node.set_meta(WATER, water)
	done["y"] = node.position.y
	node.set_meta(META, {"footing": int(footing), "lift": where.lift, "low": done["low"], "high": done["high"], "level": where.level,
		"foot": done["foot"], "bottom": bottom_of(node, where.box), "box": where.box, "close_air": where.close_air, "no_foot": where.no_foot})
	return done

## How far under the land a draped model's base is laid (drape()): a hair, as LEVEL_SINK, so its yard neither floats nor fights the land.
const DRAPE_SINK: float = 0.03
## The grid the land under a draped model is read on, in units: vertices closer than this share one reading.
const DRAPE_STEP: float = 0.1
## The meta of a draped piece holding its mesh as built, so that a second seat drapes from it, never twice.
const DRAPED: StringName = &"undraped_mesh"
const BEND_LIMIT: float = 1.5
const BEND_LEAST: float = 0.01
const BEND_CELL: float = 0.5
const STEEP_SPAN: float = 1.5

## Bends `pieces` of `node` (its children) so that every vertex follows the land under it (FIX.308, the user, 2026-10-28: "The city icon
## sits on this bulky thermopaste like glue strip"): a vertex moves up or down by the land under it less the land at `middle` (the
## parent frame's height the node was placed at, SINK), so the model's base lies on the land everywhere under it and its walls and roofs
## keep their height over it. A model that carries a ground of its own over its lowest point (own_ground(): the Meshy Bree_Village.glb's
## plate stands 1.1 over its bottom, only its back skirt reaches down) is laid that much lower, so its ground, not its skirt, meets the
## land (the Bree icon floated 0.8 over the land round it, rules_build_smoke, 2026-10-29). `node` turns about the vertical only.
## Returns the most a vertex was moved. A foot of rock (is_foot()) is left.
static func drape(node: Node3D, pieces: Array[MeshInstance3D], ground: Callable, middle: float, limited: bool = false,
		joined: bool = false, taken: Callable = Callable()) -> float:
	SettlementHouses.unstand(pieces)
	var most: float = 0.0
	var readings: Dictionary[Vector2i, float] = {}
	var up: Vector3 = node.basis.inverse() * Vector3.UP
	var under: Rect2 = drape_extent(node, pieces)
	var land: PackedFloat32Array = land_under(under, ground) if limited else PackedFloat32Array()
	var steep: bool = span_of(land) > STEEP_SPAN
	if not joined and limited and (steep or taken.is_valid()):
		var spot := SettlementHouses.Footprint.new(under, land, taken)
		var moved: float = SettlementHouses.stand(node, pieces, spot, steep) if steep or not spot.taken.is_empty() else NAN
		if is_finite(moved):
			node.set_meta(DRAPED, moved)
			return moved
	var down: float = own_ground(node, pieces)
	var bounded: PackedFloat32Array = bounded_land(land, bend_columns(under)) if limited else PackedFloat32Array()
	for piece: MeshInstance3D in pieces:
		if is_foot(piece) or piece.mesh == null:
			continue
		var built: Mesh = piece.get_meta(DRAPED, piece.mesh)
		piece.set_meta(DRAPED, built)
		var to_node: Transform3D = piece.transform
		var back: Transform3D = to_node.affine_inverse()
		var bent := ArrayMesh.new()
		for surface: int in range(built.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(built, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in range(vertices.size()):
				var in_node: Vector3 = to_node * vertices[i]
				var in_parent: Vector3 = node.transform * in_node
				var key := Vector2i(roundi(in_parent.x / DRAPE_STEP), roundi(in_parent.z / DRAPE_STEP))
				if not readings.has(key):
					var spot: Vector2 = Vector2(key) * DRAPE_STEP
					var read_at: float = ground.call(Vector3(spot.x, 0.0, spot.y)) if bounded.is_empty() else bounded_at(bounded, under, spot)
					readings[key] = read_at
				var rise: float = readings[key] - middle - DRAPE_SINK - down
				most = maxf(most, absf(rise))
				vertices[i] = back * (in_node + up * rise)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			var primitive := GpuReadback.surface_primitive(built, surface) as Mesh.PrimitiveType
			var levels: Dictionary = GpuReadback.levels_at(built as ArrayMesh, surface) if built is ArrayMesh else {}
			if levels.is_empty():
				GpuReadback.add_held(bent, primitive, arrays)
			else:
				GpuReadback.add_surface(bent, primitive, arrays, [], levels)
			bent.surface_set_material(surface, built.surface_get_material(surface))
		piece.mesh = bent
	node.set_meta(DRAPED, most)
	return most

static func drape_extent(node: Node3D, pieces: Array[MeshInstance3D]) -> Rect2:
	var extent := Rect2()
	var begun: bool = false
	for piece: MeshInstance3D in pieces:
		if is_foot(piece) or piece.mesh == null:
			continue
		var built: Mesh = piece.get_meta(DRAPED, piece.mesh)
		var box: AABB = node.transform * piece.transform * built.get_aabb()
		var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		extent = extent.merge(flat) if begun else flat
		begun = true
	return extent

static func bend_columns(under: Rect2) -> Vector2i:
	return Vector2i(ceili(under.size.x / BEND_CELL) + 1, ceili(under.size.y / BEND_CELL) + 1)

static func land_under(under: Rect2, ground: Callable) -> PackedFloat32Array:
	var count: Vector2i = bend_columns(under)
	var land := PackedFloat32Array()
	land.resize(count.x * count.y)
	for row: int in range(count.y):
		for column: int in range(count.x):
			var height: float = ground.call(Vector3(under.position.x + column * BEND_CELL, 0.0, under.position.y + row * BEND_CELL))
			land[row * count.x + column] = height
	return land

static func span_of(land: PackedFloat32Array) -> float:
	var low: float = INF
	var high: float = -INF
	for height: float in land:
		if is_finite(height):
			low = minf(low, height)
			high = maxf(high, height)
	return high - low if low <= high else 0.0

static func bounded_land(land: PackedFloat32Array, count: Vector2i) -> PackedFloat32Array:
	var below: PackedFloat32Array = lowest_within_bend(land, count)
	var turned := PackedFloat32Array()
	turned.resize(land.size())
	for i: int in range(land.size()):
		turned[i] = -land[i]
	var above: PackedFloat32Array = lowest_within_bend(turned, count)
	var bounded := PackedFloat32Array()
	bounded.resize(land.size())
	var changed: float = 0.0
	for i: int in range(land.size()):
		bounded[i] = (below[i] - above[i]) * 0.5
		changed = maxf(changed, absf(bounded[i] - land[i]))
	return bounded if changed > BEND_LEAST else PackedFloat32Array()

static func lowest_within_bend(land: PackedFloat32Array, count: Vector2i) -> PackedFloat32Array:
	var reached: PackedFloat32Array = land.duplicate()
	var step: float = BEND_LIMIT * BEND_CELL
	var before: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
	for way: int in [1, -1]:
		for nth: int in range(reached.size()):
			var i: int = nth if way == 1 else reached.size() - 1 - nth
			var cell := Vector2i(i % count.x, floori(float(i) / count.x))
			for side: Vector2i in before:
				var other: Vector2i = cell + side * way
				if other.x < 0 or other.y < 0 or other.x >= count.x or other.y >= count.y:
					continue
				reached[i] = minf(reached[i], reached[other.y * count.x + other.x] + step * Vector2(side).length())
	return reached

static func bounded_at(bounded: PackedFloat32Array, under: Rect2, at: Vector2) -> float:
	var count: Vector2i = bend_columns(under)
	var spot: Vector2 = ((at - under.position) / BEND_CELL).clamp(Vector2.ZERO, Vector2(count - Vector2i.ONE))
	var low := Vector2i(spot)
	var high: Vector2i = (low + Vector2i.ONE).min(count - Vector2i.ONE)
	var part: Vector2 = spot - Vector2(low)
	return lerpf(lerpf(bounded[low.y * count.x + low.x], bounded[low.y * count.x + high.x], part.x),
		lerpf(bounded[high.y * count.x + low.x], bounded[high.y * count.x + high.x], part.x), part.y)

## The cell, in the parent frame's units, on which own_ground() reads a model's lowest surface.
const OWN_GROUND_CELL: float = 0.5
## The share of those cells whose lowest surface may lie under the model's ground (own_ground()): its skirt, a cellar, a stray vertex.
const OWN_GROUND_SHARE: float = 0.2

## How high a model's own ground stands over its lowest point, in the parent frame (FIX.308): the lowest of its vertices (as built,
## drape() never bends twice) in each OWN_GROUND_CELL of its footprint, and of those the one OWN_GROUND_SHARE up from the lowest, over
## the lowest. 0 for a model built on a flat base (a yard, a village's green); 1.1 for the Meshy Bree_Village.glb, whose plate
## stands over a skirt that reaches its bottom only along its back.
static func own_ground(node: Node3D, pieces: Array[MeshInstance3D]) -> float:
	var cells: Dictionary[Vector2i, float] = {}
	for piece: MeshInstance3D in pieces:
		if is_foot(piece) or piece.mesh == null:
			continue
		var built: Mesh = piece.get_meta(DRAPED, piece.mesh)
		var to_parent: Transform3D = node.transform * piece.transform
		for surface: int in range(built.get_surface_count()):
			var surface_arrays: Array = GpuReadback.arrays(built, surface)
			var surface_vertices: PackedVector3Array = surface_arrays[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in surface_vertices:
				var at: Vector3 = to_parent * vertex
				var cell := Vector2i(floori(at.x / OWN_GROUND_CELL), floori(at.z / OWN_GROUND_CELL))
				var lowest: float = cells.get(cell, INF)
				cells[cell] = minf(lowest, at.y)
	if cells.is_empty():
		return 0.0
	var lows: Array = cells.values()
	lows.sort()
	return lows[floori((lows.size() - 1) * OWN_GROUND_SHARE)] - lows[0]

## SLOPE on a ground already read in the node's parent's frame (a room's relief through its view's helpers, lie_on_slope(),
## lowest_ground(), in a room the land does not hold): the node at `ground` + `lift`.
## In a room the land holds (`view` with its LAND, the node to stand under `parent`), the land itself under the node is read instead:
## the relief's lowest ground over a reach sank side pieces up to 3 into the land there (placement_contract_smoke).
## `reach_down`: what stands against a line between two grounds (a spur at a cave wall's seam, the wall at its foot reaching the floor on
## both sides of it, cave_wall_foot_smoke): in a room the land holds it sinks, too, to `ground` where that is lower than the land under it
## (the lowest ground across the line, the floor of a miniature beside the room), the sink kept as its lift.
static func settle(node: Node3D, ground: float, lift: float = 0.0, view: Node3D = null, parent: Node3D = null, reach_down: bool = false) -> void:
	if view != null and view.get("surfaced") == true and view.has_meta(LAND):
		var land: Callable = under_ground(view, parent if parent != null else view)
		var sink: float = 0.0
		if reach_down:
			var land_here: float = land.call(node.position)
			sink = minf(0.0, ground - land_here)
		place(node, spot(land, Vector2.INF, lift + sink), Footing.SLOPE)
		return
	place(node, spot(func(_at: Vector3) -> float: return ground, Vector2.INF, lift), Footing.SLOPE)

## The lowest and the highest ground under the node's box as it stands now (GRID x GRID points), in the parent's frame.
static func ground_under(node: Node3D, where: Spot) -> Vector2:
	var box: AABB = where.box
	var low: float = INF
	var high: float = -INF
	var steps: int = GRID if box.size.x > 0.0 or box.size.z > 0.0 else 1
	for i: int in range(steps):
		for j: int in range(steps):
			var f: float = i / float(maxi(steps - 1, 1))
			var g: float = j / float(maxi(steps - 1, 1))
			var local := Vector3(lerpf(box.position.x, box.end.x, f), 0.0, lerpf(box.position.z, box.end.z, g))
			var at: Vector3 = node.transform * local
			var h: float = where.ground.call(at)
			if is_nan(h) or is_inf(h):
				continue
			low = minf(low, h)
			high = maxf(high, h)
	if low == INF:
		return Vector2(node.position.y, node.position.y)
	return Vector2(low, high)

## How far under the node's origin its box's base stands, in the parent's frame (the node's own scale and turn).
static func bottom_of(node: Node3D, box: AABB) -> float:
	return (node.basis * Vector3(0.0, box.position.y, 0.0)).y if box.size != Vector3.ZERO else 0.0

static func base_on_origin(pose: Transform3D, box: AABB) -> Transform3D:
	return Transform3D(pose.basis, pose.origin - Vector3.UP * (pose.basis * Vector3(0.0, box.position.y, 0.0)).y)

## The most a SLOPE node with `lean_along` is pitched along its line, in radians.
const MAX_PITCH: float = 0.45

## Leans a SLOPE node to the ground's slope round it, at most MAX_LEAN, keeping its turn about the vertical; with `lean_along`, pitched
## along that direction only (at most MAX_PITCH), the ground read at the node's reach either way along it.
static func lean_to(node: Node3D, where: Spot) -> void:
	var reach: float = maxf(maxf(where.box.size.x, where.box.size.z) * 0.5 * node.basis.get_scale().x, 0.5)
	var p: Vector3 = node.position
	var along := Vector3(where.lean_along.x, 0.0, where.lean_along.z)
	if along.length() > 0.001:
		along = along.normalized()
		var length: float = maxf(absf((node.basis * where.box.size).dot(along)), 0.5) * 0.5
		var ahead: float = where.ground.call(p + along * length)
		var behind: float = where.ground.call(p - along * length)
		var rise: float = ahead - behind
		var pitch: float = clampf(atan2(rise, 2.0 * length), -MAX_PITCH, MAX_PITCH)
		if absf(pitch) >= 0.005:
			node.basis = Basis(Vector3.UP.cross(along).normalized(), -pitch) * node.basis
		return
	var east_far: float = where.ground.call(p + Vector3(reach, 0, 0))
	var east_near: float = where.ground.call(p - Vector3(reach, 0, 0))
	var south_far: float = where.ground.call(p + Vector3(0, 0, reach))
	var south_near: float = where.ground.call(p - Vector3(0, 0, reach))
	var east: float = east_far - east_near
	var south: float = south_far - south_near
	var normal := Vector3(-east, 2.0 * reach, -south).normalized()
	var angle: float = Vector3.UP.angle_to(normal)
	if angle < 0.01:
		return
	var axis: Vector3 = Vector3.UP.cross(normal).normalized()
	node.basis = Basis(axis, minf(angle, MAX_LEAN)) * node.basis

## How far the land along the rim of `box` (the node's own frame) at the height `y` of that frame lies over that rim as `node` stands,
## on the mean, RIM_POINTS a side: what a node set into the land by a line of its own (WayModel.ground_line()), leaned or not, is
## raised by to meet the land there.
const RIM_POINTS: int = 6
static func rim_gap(node: Node3D, box: AABB, y: float, ground: Callable) -> float:
	var total: float = 0.0
	var count: int = 0
	for side: int in range(4):
		for step: int in range(RIM_POINTS):
			var t: float = (float(step) + 0.5) / float(RIM_POINTS)
			var local := Vector3(box.position.x + box.size.x * t, y, box.position.z if side == 0 else box.end.z) if side < 2 \
				else Vector3(box.position.x if side == 2 else box.end.x, y, box.position.z + box.size.z * t)
			var at: Vector3 = node.transform * local
			var land_at: float = ground.call(at)
			total += land_at - at.y
			count += 1
	return total / float(count)

## Raises or lowers `node` till the line `y` of its own frame meets the land along the rim of `box` (rim_gap()), `sink` under it: a
## node set into the land by its ground layer (WayModel.ground_line(), the catacomb over a room's way down).
static func set_to_line(node: Node3D, box: AABB, y: float, ground: Callable, sink: float) -> void:
	node.position.y += rim_gap(node, box, y, ground) - sink

static func lay_on_land(node: Node3D, box: AABB, ground: Callable) -> void:
	var y: float = box.position.y
	var mid: Vector3 = box.get_center()
	if box.size.x > 0.0 and box.size.z > 0.0:
		var west: Vector3 = node.transform * Vector3(box.position.x, y, mid.z)
		var east: Vector3 = node.transform * Vector3(box.end.x, y, mid.z)
		var north: Vector3 = node.transform * Vector3(mid.x, y, box.position.z)
		var south: Vector3 = node.transform * Vector3(mid.x, y, box.end.z)
		var east_land: float = ground.call(east)
		var west_land: float = ground.call(west)
		var south_land: float = ground.call(south)
		var north_land: float = ground.call(north)
		var across := Vector3(east.x - west.x, east_land - west_land, east.z - west.z)
		var along := Vector3(south.x - north.x, south_land - north_land, south.z - north.z)
		var normal: Vector3 = along.cross(across).normalized()
		if normal.y < 0.0:
			normal = -normal
		var angle: float = Vector3.UP.angle_to(normal)
		if angle >= 0.01:
			var pivot: Vector3 = node.transform * Vector3(mid.x, y, mid.z)
			var turn := Basis(Vector3.UP.cross(normal).normalized(), minf(angle, MAX_LEAN))
			node.transform = Transform3D(turn, pivot - turn * pivot) * node.transform
	var over: float = -INF
	for side: int in range(4):
		for step: int in range(RIM_POINTS + 1):
			var t: float = float(step) / float(RIM_POINTS)
			var local := Vector3(box.position.x + box.size.x * t, y, box.position.z if side == 0 else box.end.z) if side < 2 \
				else Vector3(box.position.x if side == 2 else box.end.x, y, box.position.z + box.size.z * t)
			var at: Vector3 = node.transform * local
			var land_at: float = ground.call(at)
			over = maxf(over, at.y - land_at)
	node.position.y -= over

# --- The grounds a spot reads -------------------------------------------------------------------------------------------------

## The meta a room view the land holds keeps for its ground (MapRoomView.build_map_room(), keep_land()): {"ground": its GroundHeight,
## "placed": the room's own transform in the world (RectIndex.room_transform(), its drawn size included)}. A view lets go of its catalogue
## once it is built, and what stands in it after (props, people, items) still reads the land through this.
const LAND: StringName = &"placement_land"

static func frozen_heights(view: Node) -> Callable:
	if view == null or view.get("surfaced") != true or not view.has_meta(LAND):
		return Callable()
	var land: Dictionary = view.get_meta(LAND)
	var kept_ground: GroundHeight = land["ground"]
	var placed: Transform3D = land["placed"]
	return LandPoints.land_heights(kept_ground.frozen(), Vector3i.ZERO, placed)

static func view_heights(view: Node) -> Callable:
	if view != null and view.get("surfaced") == true and view.has_meta(LAND):
		var land: Dictionary = view.get_meta(LAND)
		var kept_ground: GroundHeight = land["ground"]
		var placed: Transform3D = land["placed"]
		return LandPoints.land_heights(kept_ground, Vector3i.ZERO, placed)
	return LandPoints.each_point(view_ground(view))

## Keeps on a room view the land is the ground of what view_ground() reads (LAND). Called where the view knows its layout.
static func keep_land(view: Node, layout: MapLayout) -> void:
	if layout == null or layout.ground == null or not layout.ground.has_land():
		return
	view.set_meta(LAND, {"ground": layout.ground, "placed": RectIndex.room_transform(layout, str(view.get("id")))})

## The ground of a room view, in the view's own frame: the land itself where the land holds the room (its `surfaced`, LAND kept), read
## through the room's own transform, else the room's drawn floor (DrawnGround.in_room()). DrawnGround.in_room() asked the land only
## while the view still held its catalogue, and props, built after, stood on the flat relief: the crate at 87 2.7 in the air, the
## boulder of 8569 4.8 (review 2026-10-18 point 7).
static func view_ground(view: Node) -> Callable:
	if view != null and view.get("surfaced") == true and view.has_meta(LAND):
		var land: Dictionary = view.get_meta(LAND)
		var kept_ground: GroundHeight = land["ground"]
		var placed: Transform3D = land["placed"]
		return LandPoints.land_through(kept_ground, Vector3i.ZERO, placed)
	return func(local: Vector3) -> float: return DrawnGround.in_room(view, local)

## view_ground() for a node under `parent`, a descendant of `view` (a holder of props, a group of pieces): the view's ground read
## through the transforms between them.
static func under_ground(view: Node3D, parent: Node3D) -> Callable:
	return _through_parents(view_ground(view), view, parent)

## under_ground() that a worker may read (RoomBorders' plans on RoomPlans' worker, FEAT.91 package 13): the land the view keeps (LAND)
## through a frozen copy of it (GroundHeight.frozen()) and the transforms between as values, no node read when it is called. An
## invalid Callable where the view's ground is its drawn floor (DrawnGround.in_room() reads the view).
static func frozen_ground(view: Node3D, parent: Node3D) -> Callable:
	if view == null or view.get("surfaced") != true or not view.has_meta(LAND):
		return Callable()
	var land: Dictionary = view.get_meta(LAND)
	var kept_ground: GroundHeight = land["ground"]
	var placed: Transform3D = land["placed"]
	return _through_parents(LandPoints.land_through(kept_ground.frozen(), Vector3i.ZERO, placed), view, parent)

static func _through_parents(ground: Callable, view: Node3D, parent: Node3D) -> Callable:
	var between := Transform3D.IDENTITY
	var walk: Node = parent
	while walk != null and walk != view:
		if walk is Node3D:
			between = (walk as Node3D).transform * between
		walk = walk.get_parent()
	if between == Transform3D.IDENTITY:
		return ground
	var back: Transform3D = between.affine_inverse()
	return func(local: Vector3) -> float:
		var at: Vector3 = between * Vector3(local.x, 0.0, local.z)
		var h: float = ground.call(at)
		return (back * Vector3(at.x, h, at.z)).y

## The one base of a building (LEVEL; review 2026-10-18 point 2: 7623's hut had its walls on its floor and its roof on the highest land
## round it): `placed` (its lid's place, at its anchor's floor) where every room of it is a built floor (GroundHeight.built_floor(): the
## bake lays the land at that floor over its rectangle, and its walls stand on it), else on `highest`, the highest floor its rooms' walls
## stand on (LidPlacement.walls_floor()). NAN keeps `placed`.
static func building_base(layout: MapLayout, rooms: Array, placed: Transform3D, highest: float) -> Transform3D:
	if is_nan(highest):
		return placed
	for room: Variant in rooms:
		if not GroundHeight.built_floor(layout, str(room)):
			return Transform3D(placed.basis, Vector3(placed.origin.x, highest, placed.origin.z))
	return placed

static func hang_at(node: Node3D, level: float) -> void:
	node.position.y = level
