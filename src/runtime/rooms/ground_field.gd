class_name GroundField
extends RefCounted

# The one surface query of R.3 (docs/current/ground-and-ways.md, "The surface query", package P1): what a figure, a prop or an item stands on at a
# point of the world, and whether that is water. surface(x, z, y_hint) gives
#   ground_y  the drawn ground there in world space: the room's floor as its mesh draws it (ShapedRooms.surface_room():
#             the shaped rooms' kept grid, DrawnGround.in_room(); a deck over a river where that is nearer the
#             hint), a level room's floor, or outside every room the land as drawn (LandHeight, the CPU copy of
#             world_terrain's land_height());
#   water_y   the water's surface there, NAN where none is painted. Water in a room is painted on its floor (the river
#             dipped under the land, a creek's run, a pool), so where there is water it stands at the ground;
#   kind      LAND, BANK (dry ground of a room of water: a pool's or a creek's bank, a river course's painted bank),
#             SHALLOW (water waded: shallows, a creek's run or a pool, the edge of a river's channel), OPEN (water
#             swum in), DECK (a bridge's deck), UNDER_DECK (swum in under a bridge's deck);
#   room      the room's id, "" on the land.
# Where the water is painted is worked out from the same inputs the floor's shader paints from -- the uniforms of the
# floor's own material (course, pool, map_origin, room_scale, cell_grounds, ...) -- by a copy of the shader's math
# (water_margin(): terrain_body.gdshaderinc pool_margin(), course_reach's channel); tests/ground_field_smoke.gd holds
# the copy to the shader's constants and formula.
#
# The copy is the river branch of the shader's fragment() whole (river_margin()): the bank along a side the land lies
# across or a side kept straight (a quay, a wall), a quay's corner, the shore of a lake or a wide river off a course
# (water_shore(), water_field_through(), the marsh's soak by marsh_near()), a pool or a creek's run, a stream's funnel, and
# on a course its channel (course_reach()) narrowed as rapids (water_rapids(), RAPIDS_NARROW), opening out at its mouth
# into wide water and stopping short of a marsh (MOUTH_REACH, MOUTH_FADE). Until 2026-10-04 it was the pool and the
# course's channel alone: rapids were read up to 15 % wider than painted, a mouth's water as bank, and a lake's shore as
# open water throughout.
#
# Main thread only: it reads the built room views.

const LAND: String = "land"
const BANK: String = "bank"
const SHALLOW: String = "shallow"
const OPEN: String = "open"
const DECK: String = "deck"
const UNDER_DECK: String = "under_deck"

## How far inside a river course's painted channel its water is waded rather than swum: the shader paints the open
## water from a margin of -0.25 to 0.15 and its depth over 3.4 (terrain_body's `open`, `depth`).
const WADE_REACH: float = 1.0

# --- The shader's constants (terrain_body.gdshaderinc); the test reads them out of the shader's source. ---
const POOL_RUN: float = 5.2
const RIVER_NARROW: float = 3.5
const RIVER_WIDE: float = 4.7
const COURSE_TAPER: float = 6.0
const TURN_WIDEN: float = 0.8
const TURN_NARROW: float = 0.6
const COURSE_SWING_LEAST: float = 0.6
const COURSE_SWING_MOST: float = 1.4
const TURN_ROUND: float = 1.2
const TURN_STEADY: float = 0.5
const MARSH_END: float = 1.2
const RAPIDS_NARROW: float = 0.85
const MOUTH_REACH: float = 7.0
const MOUTH_FADE: float = 12.0
const SHORE_WARP: float = 0.26
const BANK_LEAST: float = 1.55
const SHORE_EASE: float = 2.0
const SHORE_LEVEL: float = 0.6
const SHORE_ROUND: float = 2.5
const STREAM_SPREAD: float = 0.35
const MARSH_FAR: float = 6.0
const STREAM_SHARE: float = 0.6
const FOOTPRINT_SWEEP: float = 4.0

var catalogue: MapCatalogue
## The land as drawn, for points outside every room; null: NAN there.
var land: LandHeight = null
## The window's origin cell, which x and z are from: where GroundHeight.at_local() reads the ground when the land as drawn
## (`land`) is none. Set by the walker.
var origin := Vector3i.ZERO
## The window's views by id (MapWindow.views), for rooms whose floor is level (not in MapTerrain's index of shaped
## rooms); empty: those are not found.
var views: Dictionary = {}
## The sea of the surround standing round the instance the body is in (FIX.69; SurroundSea.sea_at_world() of
## MapWindow.surround, handed in from above so that this layer names no surround): (x, z) -> {ground_y, water_y} where
## the surround stands sea there, {} elsewhere. Outside every room such a point is OPEN water at its level; an empty
## Callable leaves the land's answer.
var sea: Callable = Callable()
## The window's shaped rooms (MapWindow.shaped), which the floors of the rooms are looked up in; null: no room is shaped.
var shaped: ShapedRooms = null

func _init(map: MapCatalogue = null, land_height: LandHeight = null, room_views: Dictionary = {}, sea_query: Callable = Callable(),
		shaped_rooms: ShapedRooms = null) -> void:
	shaped = shaped_rooms
	catalogue = map
	land = land_height
	views = room_views
	sea = sea_query

## What stands at the world's point (x, z), on the floor nearest the height `y_hint` (see the file's head). With `water`
## false the kind of water is not worked out (a room's ground is LAND or DECK then): what only wants the height, a figure
## stood on the ground each frame of its walk, is spared the copy of the shader's paint.
func surface(x: float, z: float, y_hint: float, water: bool = true) -> Dictionary:
	var point := Vector3(x, y_hint, z)
	var found: Dictionary = shaped.surface_room(point) if shaped != null else {}
	var room: MapRoomView = found.get("room") as MapRoomView
	var ground: float = float(found.get("y", NAN))
	if room == null:
		room = level_room(point)
		if room != null and (not room.roof_walk.is_empty() or room.surfaced or CaveRoomField.of(room) != null) and not room.bridge:
			# A room the land holds is stood on the land under the point (DrawnGround.in_room(): the land it kept), not
			# on its level: where the land slopes across the room, figures off its middle floated or sank (BUGHUNT 1.2).
			# A cave's room, on its shell's floor (DrawnGround.in_room() reads it, FEAT.212), not on its level: what lay on
			# the floor of a cave stood up to half a metre in or over the rock drawn (FIX.829).
			var on: Vector3 = room.global_transform.affine_inverse() * point
			ground = (room.global_transform * Vector3(on.x, DrawnGround.in_room(room, on), on.z)).y
		elif room != null:
			# A bridge's own view is walked at its deck, arched where its banks cannot rise (BridgeArch).
			ground = room.global_position.y + floor_offset(room) + (DrawnGround.deck_lift(room, point) if room.bridge else 0.0)
	if room == null:
		var at_sea: Dictionary = sea_at(x, z)
		if not at_sea.is_empty():
			return at_sea
		var on_land: float = land.drawn_at(Vector2(x, z)) if land != null else ground_at(x, z)
		return {"ground_y": on_land, "water_y": NAN, "kind": LAND, "room": ""}
	var result: Dictionary = {"ground_y": ground, "water_y": NAN, "kind": LAND, "room": room.id}
	if bool(found.get("deck", false)) or room.bridge:
		result["kind"] = DECK
		return result
	if not water:
		return result
	var local: Vector3 = room.global_transform.affine_inverse() * point
	var kind: String = water_at(room, Vector2(local.x, local.z) * RoomGroundFacts.of(room).relief_scale)
	result["kind"] = kind
	if kind in [SHALLOW, OPEN, UNDER_DECK]:
		result["water_y"] = ground
	return result

## The ground GroundHeight gives at (x, z) where the land as drawn is none, the world's frame only: NAN in an instance's or a
## patch's frame, which stands on no land (the frame of the rooms the window draws says which), and without a ground (a
## figure then keeps the height it came with, as it did).
func ground_at(x: float, z: float) -> float:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.ground == null or not layout.ground.has_land():
		return NAN
	for view: Variant in views.values():
		if layout.frame_of((view as MapRoomView).id) != MapLayout.WORLD:
			return NAN
		break
	return layout.ground.at_local(Vector2(x, z), origin)

## The instance sea at the world's point (x, z) (FIX.69), outside every room: {ground_y (its bed), water_y (its level,
## the frame's sea level in the world), kind OPEN, room ""}, or {} where the surround stands no sea there.
func sea_at(x: float, z: float) -> Dictionary:
	if not sea.is_valid():
		return {}
	var found: Dictionary = sea.call(x, z)
	if found.is_empty():
		return {}
	return {"ground_y": float(found["ground_y"]), "water_y": float(found["water_y"]), "kind": OPEN, "room": ""}

## The height a figure, a prop or a walk's point stands at over the world's point (x, z), from the height `y_hint` it
## is looked for at (surface()): the drawn ground of the room there, the deck where that is nearer the hint, the surface
## of the instance sea (a body there swims at its level, not on its bed); the land as drawn only within `reach` of the
## hint, since the land knows no storeys (a place on a storey over the ground floor is not stood on the land under it);
## `otherwise` where none of those answers.
func stand_y(x: float, z: float, y_hint: float, otherwise: float, reach: float = Grid.LEVEL_HEIGHT * 0.5) -> float:
	var found: Dictionary = surface(x, z, y_hint, false)
	if str(found["room"]).is_empty():
		found = sea_at(x, z) if sea.is_valid() else {}
		if not found.is_empty():
			return float(found["water_y"])
		var on_land: float = land.drawn_at(Vector2(x, z)) if land != null else ground_at(x, z)
		return on_land if not is_nan(on_land) and absf(on_land - y_hint) <= reach else otherwise
	var y: float = float(found["ground_y"])
	return otherwise if is_nan(y) else y

## The kind of water (or none) at `at`, the floor's own units about its middle, in the room of `room`.
func water_at(room: MapRoomView, at: Vector2) -> String:
	var inputs: Dictionary = inputs_of(room)
	# The room's own record of its pool where the material was given none (MapTerrain.build()).
	if not inputs.has("pool") and room.has_meta("pool"):
		inputs["pool"] = room.get_meta("pool")
	var margin: float = water_margin(inputs, at)
	var swum: String = BakedRooms.word(catalogue, room.id, "water_kind") if catalogue != null else ""
	var under: bool = room.has_meta("deck")
	var kind: String
	var terrain: int = int(inputs.get("terrain_type", -1))
	if Vector4(inputs.get("pool", Vector4.ZERO)) != Vector4.ZERO:
		# A pool or a creek's short run, painted on the floor with no depth under it: waded (FIX.45).
		kind = SHALLOW if margin > 0.0 else BANK
	elif on_course(inputs) or (swum == "swim" and (terrain == 4 or terrain == 6)):
		# A river's course, and a lake's or a wide river's water within its painted shore.
		kind = BANK if margin <= 0.0 else SHALLOW if margin < WADE_REACH else OPEN
	elif swum == "swim":
		kind = OPEN
	elif int(inputs.get("terrain_type", -1)) == 5 or (catalogue != null and catalogue.rooms.has(room.id) and str(catalogue.field(room.id, "terrain", "")) == "SHALLOW"):
		kind = SHALLOW
	else:
		kind = LAND
	if under and kind == OPEN:
		kind = UNDER_DECK
	return kind

## The shader's inputs for a room's floor: the uniforms of the floor's material (RoomFloor.lay()), {} where it
## has none built.
static func inputs_of(room: Node) -> Dictionary:
	var floor_view: MeshInstance3D = room.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	if floor_view == null or not (floor_view.material_override is ShaderMaterial):
		return {}
	var material: ShaderMaterial = floor_view.material_override
	var result: Dictionary = {}
	for name: String in ["terrain_type", "course", "pool", "map_origin", "room_scale", "cell_blend", "world_grid", "rect_count", "cell_grounds",
			"water_edges", "land_sides", "land_spanned", "land_spans", "land_round", "quay_corners", "land_cells", "water_near", "grid_shift"]:
		var value: Variant = material.get_shader_parameter(name)
		if value != null:
			result[name] = value
	return result

## Whether the shader draws the room's water as a river's course (terrain_body's `on_course`).
static func on_course(inputs: Dictionary) -> bool:
	var terrain: int = int(inputs.get("terrain_type", 0))
	var river: bool = terrain == 4 or terrain == 6
	var blending: bool = bool(inputs.get("cell_blend", false)) and terrain != 7
	return river and Vector4(inputs.get("course", Vector4.ZERO)) != Vector4.ZERO and blending \
		and not bool(inputs.get("world_grid", false)) and int(inputs.get("rect_count", 0)) == 0

## Whether the room's floor paints a line between its water and its bank that water_margin() follows: a pool, a creek's
## run, a river's or a lake's room (its course, its shore, its banks).
static func paints_line(inputs: Dictionary) -> bool:
	var terrain: int = int(inputs.get("terrain_type", -1))
	return Vector4(inputs.get("pool", Vector4.ZERO)) != Vector4.ZERO or terrain == 4 or terrain == 6

## How far inside the painted water of a pool or a river's course the point `q` (the floor's own units) lies, negative
## outside it; 100 where the room paints neither (open water throughout, or none). terrain_body.gdshaderinc's
## pool_margin() and the course's `reach` in fragment().
static func water_margin(inputs: Dictionary, q: Vector2) -> float:
	var origin: Vector2 = inputs.get("map_origin", Vector2.ZERO)
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	var p: Vector2 = origin + q * scale
	var terrain: int = int(inputs.get("terrain_type", -1))
	if terrain == 4 or terrain == 6:
		return river_margin(inputs, q, p)
	var pool: Vector4 = inputs.get("pool", Vector4.ZERO)
	if pool != Vector4.ZERO:
		return pool_margin(q, p, pool, origin)
	return 100.0

## The river branch of the shader's fragment() (terrain 4, a river or a lake, and 6, rapids): `margin`, how far inside
## the open water the point `q` (the floor's own units) lies, from every bound the shader draws it by (the file's head).
static func river_margin(inputs: Dictionary, q: Vector2, p: Vector2) -> float:
	var origin: Vector2 = inputs.get("map_origin", Vector2.ZERO)
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	var grounds: PackedColorArray = inputs.get("cell_grounds", PackedColorArray())
	var terrain: int = int(inputs.get("terrain_type", 0))
	var blending: bool = bool(inputs.get("cell_blend", false)) and terrain != 7
	var world_grid: bool = bool(inputs.get("world_grid", false))
	var rect_count: int = int(inputs.get("rect_count", 0))
	var pool: Vector4 = inputs.get("pool", Vector4.ZERO)
	var course: Vector4 = inputs.get("course", Vector4.ZERO)
	var land_cells: int = int(inputs.get("land_cells", 0))
	var grid_point: Vector2 = q * scale + Vector2(inputs.get("grid_shift", Vector2.ZERO)) if world_grid else q
	# A river's room blends wherever its ground does (no cells_reach() for water).
	var warp: Vector2 = ground_warp(p) if blending else Vector2.ZERO
	var into_water: float = -100.0
	var straight: float = 100.0
	if blending and bool(inputs.get("water_near", false)):
		straight = water_field_through(grounds, grid_point, Vector4.ZERO)
		into_water = water_field_through(grounds, grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, absf(straight)), Vector4.ZERO)
	var on: bool = on_course(inputs)
	# The streams that run on into it across its sides, and the funnel their channels open into.
	var streams := Vector4.ZERO
	var shares := Vector4.ZERO
	var funnel: float = 100.0
	if blending and not world_grid and rect_count == 0:
		for side: int in range(4):
			var beyond: Vector2 = side_middle(side) / 8.0
			if cell_kind(grounds, beyond) != 5:
				continue
			var share: float = marsh_of(grounds[int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)].a)
			var left := Vector2(-beyond.y, beyond.x)
			var left_kind: int = cell_kind(grounds, left)
			var right_kind: int = cell_kind(grounds, -left)
			if 1.0 - smoothstep(0.3, 0.9, share) < 0.5 or (not on and (water_kind(left_kind) or water_kind(right_kind)
					or left_kind == 5 or right_kind == 5)):
				continue
			streams[side] = 1.0
			shares[side] = share
			funnel = minf(funnel, stream_margin(q - beyond * 16.0, p, (side + 2) % 4, 2.0, share, origin))
	# The sides: the land across, a side kept straight.
	var margin: float = 100.0
	var wobble: float = noise(p * 0.28)
	var land_sides: Vector4 = inputs.get("land_sides", Vector4.ZERO)
	var water_edges: Vector4 = inputs.get("water_edges", Vector4.ZERO)
	var wander: float = 0.0
	if land_sides != Vector4.ZERO:
		wander = footprint_reach(p) if float(inputs.get("land_round", 0.0)) > 0.0 else ReliefMaths.edge_reach(p)
	var from_side := Vector4(q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y)
	for side: int in range(4):
		var beyond: Vector2 = side_middle(side) / 8.0
		if land_sides[side] > 0.5:
			var past: float = land_past(inputs, side, q) / (scale.y if side % 2 == 0 else scale.x)
			margin = minf(margin, Vector2(from_side[side], past).length() - wander - (0.55 + wobble * 0.6))
		elif water_edges[side] <= 0.5 and not (blending and cell_kind(grounds, beyond) >= 0):
			margin = minf(margin, from_side[side] - (0.65 + wobble * 1.35))
	var quays: Vector4 = inputs.get("quay_corners", Vector4.ZERO)
	for k: int in range(4):
		if quays[k] > 0.5:
			var corner := Vector2(-8.0 if k == 0 or k == 3 else 8.0, -8.0 if k < 2 else 8.0)
			margin = minf(margin, q.distance_to(corner) - (0.65 + wobble * 1.35))
	if blending:
		var marshy: float = marsh_near(grounds, grid_point + warp * SHORE_WARP)
		var bent: Vector2 = grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, absf(straight))
		var shore: float = water_field_through(grounds, bent, streams) if streams != Vector4.ZERO else into_water
		var shore_margin: float = shore - lerpf(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy)
		if world_grid or scale == Vector2.ONE:
			var keep_off: float = shore - lerpf(1.65 + wobble * 0.5, BANK_LEAST + wobble * 0.3, marshy)
			shore_margin = smooth_min(water_shore(grounds, land_cells, bent, streams) - lerpf(0.15 + wobble * 1.35, 0.1 + wobble * 0.5, marshy),
				keep_off, SHORE_ROUND)
		if pool.x > 0.5:
			margin = minf(margin, pool_margin(q, p, pool, origin))
		elif not on:
			margin = minf(margin, shore_margin)
		if on:
			var rapids: float = water_rapids(grounds, grid_point + warp, terrain)
			var reach: float = course_reach(q, p, course, origin, grounds, rapids)
			# The mouth into wide water, and the stop short of a marsh.
			for side: int in range(4):
				var beyond: Vector2 = side_middle(side) / 8.0
				if course[side] > 1.5 and water_kind(cell_kind(grounds, beyond)):
					var mouth: float = shore_margin - MOUTH_FADE * smoothstep(0.0, MOUTH_REACH, from_side[side])
					reach = smooth_max(reach, mouth, 0.001 + 1.5 * smoothstep(0.0, 3.0, from_side[side]))
				elif course[side] > 1.5 and cell_kind(grounds, beyond) == 5 and streams[side] < 0.5:
					var cut: float = from_side[side] - lerpf(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy)
					var soften: float = maxf(2.0 - absf(reach - cut), 0.0) * 0.5
					reach = minf(reach, cut) - soften * soften * 0.5
			margin = minf(margin, reach)
		else:
			margin = minf(margin, funnel)
	if not blending and land_cells != 0 and not world_grid and scale == Vector2.ONE:
		margin = minf(margin, water_shore(grounds, land_cells, q, Vector4.ZERO) - (0.15 + wobble * 1.35))
	return margin

# --- The copy of terrain_body.gdshaderinc ---------------------------------------------------------------------------

## The shader's noise(): cell_hash() (ValueHash.cell()) of the lattice's corners moved by (7919, 4099), smoothed.
## The move is made on the corners' whole numbers, as the shader does, not on the point: added to the point in 32-bit
## floats it shifted the fraction by up to 1e-4 at map positions in the hundreds.
static func noise(p: Vector2) -> float:
	var i: Vector2 = p.floor()
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var x: int = int(i.x) + 7919
	var y: int = int(i.y) + 4099
	return lerpf(lerpf(ValueHash.cell(x, y), ValueHash.cell(x + 1, y), f.x),
		lerpf(ValueHash.cell(x, y + 1), ValueHash.cell(x + 1, y + 1), f.x), f.y)

## pool_margin(): a pool (pool.x 1) or a creek's run (2, the way it runs in y and z).
static func pool_margin(q: Vector2, p: Vector2, pool: Vector4, origin: Vector2) -> float:
	var seed: Vector2 = origin * 0.013
	if pool.x < 1.5:
		var rim: Vector2 = q / maxf(q.length(), 0.001)
		var radius: float = lerpf(4.3, 5.9, noise(seed + rim * 1.3 + Vector2(3.0, 3.0)) * 0.7 + noise(seed * 2.1 + rim * 3.1) * 0.3)
		return radius - q.length()
	var way: Vector2 = Vector2(pool.y, pool.z).normalized()
	var across := Vector2(-way.y, way.x)
	var a: float = q.dot(way)
	var on: float = clampf(a, -POOL_RUN, POOL_RUN)
	var bend: float = (noise(seed + Vector2(11.0, 11.0)) - 0.5) * 3.0
	var middle: float = bend * cos(on * 1.5708 / POOL_RUN)
	var rise: float = -bend * 1.5708 / POOL_RUN * sin(on * 1.5708 / POOL_RUN)
	var off: float = Vector2(a - on, (q.dot(across) - middle) / sqrt(1.0 + rise * rise)).length()
	var half_width: float = lerpf(2.4, 3.1, noise(p * 0.3 + Vector2(2.0, 2.0))) * (1.0 - 0.45 * (on / POOL_RUN) * (on / POOL_RUN))
	return half_width - off

static func side_middle(side: int) -> Vector2:
	return [Vector2(-8.0, 0.0), Vector2(0.0, -8.0), Vector2(8.0, 0.0), Vector2(0.0, 8.0)][side]

static func along_axis(p: Vector2, side: int, origin: Vector2) -> Vector2:
	return Vector2(p.x, origin.y) if side % 2 == 0 else Vector2(origin.x, p.y)

static func course_bend(p: Vector2, side: int, origin: Vector2) -> float:
	var shift: float = float(side % 2) * 5.3
	return (noise(along_axis(p, side, origin) * 0.11 + Vector2(shift, shift)) - 0.5) * 5.0

static func meander_swing(p: Vector2, side: int, origin: Vector2) -> float:
	var cell: Vector2 = (origin / 16.0 + Vector2(0.5, 0.5)).floor()
	var parity: float = 1.0 if fposmod(cell.x if side % 2 == 0 else cell.y, 2.0) < 0.5 else -1.0
	var axis: float = float(side % 2)
	var shift: float = 17.0 + axis * 3.1
	return parity * lerpf(COURSE_SWING_LEAST, COURSE_SWING_MOST, noise(along_axis(p, side, origin) * 0.09 + Vector2(shift, shift)))

## course_line(): (how far off the straight line, its slope).
static func course_line(a: float, p: Vector2, side: int, stream: bool, origin: Vector2) -> Vector2:
	var swing: float = meander_swing(p, side, origin)
	var middle: float = swing * cos(a * 0.19635)
	var rise: float = -swing * 0.19635 * sin(a * 0.19635)
	if stream:
		var bend: float = course_bend(p, side, origin) * (1.0 if side % 2 == 0 else -1.0)
		var taken: float = smoothstep(0.0, COURSE_TAPER, 8.0 - absf(a))
		middle = lerpf(bend * sin(a * 0.3927), middle, taken)
		rise = lerpf(bend * 0.3927 * cos(a * 0.3927), rise, taken)
	return Vector2(middle, rise)

static func course_arm(q: Vector2, p: Vector2, side: int, stream: bool, origin: Vector2) -> float:
	var a: float = q.x if side % 2 == 0 else q.y
	var across: float = q.y if side % 2 == 0 else q.x
	var on: float = clampf(a, -8.0, 0.0) if side < 2 else clampf(a, 0.0, 8.0)
	var line: Vector2 = course_line(on, p, side, stream, origin)
	return Vector2(a - on, (across - line.x) / sqrt(1.0 + line.y * line.y)).length()

static func course_turn(q: Vector2, p: Vector2, first: int, second: int, first_stream: bool, second_stream: bool, origin: Vector2) -> Vector2:
	var e1: Vector2 = side_middle(first)
	var e2: Vector2 = side_middle(second)
	var v: Vector2 = q - (e1 + e2)
	var theta: float = clampf(atan2(v.dot(-e1 / 8.0), v.dot(-e2 / 8.0)), 0.0, 1.5708)
	var round_on: float = smoothstep(0.0, 1.0, theta / 1.5708)
	var out1: Vector2 = Vector2(0.0, 1.0) if first % 2 == 0 else Vector2(1.0, 0.0)
	var out2: Vector2 = Vector2(0.0, 1.0) if second % 2 == 0 else Vector2(1.0, 0.0)
	var towards1: float = out1.dot(-e2 / 8.0)
	var towards2: float = out2.dot(-e1 / 8.0)
	var line1: Vector2 = course_line(q.x if first % 2 == 0 else q.y, p, first, first_stream, origin)
	var line2: Vector2 = course_line(q.x if second % 2 == 0 else q.y, p, second, second_stream, origin)
	var half_way: float = sin(2.0 * theta)
	half_way *= half_way
	var swinging: float = 1.0 - TURN_STEADY * half_way
	var radius: float = 8.0 + TURN_ROUND * half_way + lerpf(line1.x * towards1, line2.x * towards2, round_on) * swinging
	var grows: float = lerpf(-signf(e1.x + e1.y) * line1.y * towards1, signf(e2.x + e2.y) * line2.y * towards2, round_on) * swinging \
		+ TURN_ROUND * sin(4.0 * theta) * 0.25
	return Vector2((v.length() - radius) / sqrt(1.0 + grows * grows), half_way)

## cell_kind(): the ground of the cell `c` (-1, 0 or 1 each way) round the room, -1 where it does not blend.
static func cell_kind(grounds: PackedColorArray, c: Vector2) -> int:
	var k: int = int(c.y + 1.0) * 3 + int(c.x + 1.0)
	if grounds.size() <= k:
		return -1
	var a: float = grounds[k].a
	return -1 if a < 0.5 else int(a + 0.5) - 1

static func stream_half_width(p: Vector2, kind: float, share: float) -> float:
	return lerpf(1.1, 1.9, noise(p * 0.3 + Vector2(2.0, 2.0))) * (1.6 if kind > 1.5 else 1.0) * lerpf(1.0, 0.5, share)

## The course's `reach` in fragment() before its mouths (river_margin()): how far inside the channel `q` lies, `rapids`
## being how much of the water round it is rapids (water_rapids()), which narrows it.
static func course_reach(q: Vector2, p: Vector2, course: Vector4, origin: Vector2, grounds: PackedColorArray, rapids: float = 0.0) -> float:
	# The streams that run on into it across its sides (the river branch of fragment(), on a course).
	var streams := Vector4.ZERO
	var shares := Vector4.ZERO
	for side: int in range(4):
		var beyond: Vector2 = side_middle(side) / 8.0
		if cell_kind(grounds, beyond) != 5:
			continue
		var k: int = int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)
		var share: float = clampf((grounds[k].a - 6.0) / 0.4, 0.0, 1.0)
		if 1.0 - smoothstep(0.3, 0.9, share) < 0.5:
			continue
		streams[side] = 1.0
		shares[side] = share
	var half_width: float = lerpf(RIVER_NARROW, RIVER_WIDE, noise(p * 0.07 + Vector2(31.0, 31.0))) * lerpf(1.0, RAPIDS_NARROW, rapids)
	var from_side := Vector4(q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y)
	var first: int = -1
	var second: int = -1
	var crossed: int = 0
	for side: int in range(4):
		if course[side] < 0.5:
			continue
		crossed += 1
		if first < 0:
			first = side
		elif second < 0:
			second = side
		if streams[side] > 0.5:
			half_width = lerpf(stream_half_width(p, 2.0, shares[side]), half_width, smoothstep(0.0, COURSE_TAPER, from_side[side]))
		elif cell_kind(grounds, side_middle(side) / 8.0) == 5:
			half_width = lerpf(MARSH_END, half_width, smoothstep(0.0, COURSE_TAPER, from_side[side]))
	var reach: float = -100.0
	if crossed == 2 and (second - first) % 2 == 1:
		var turn: Vector2 = course_turn(q, p, first, second, streams[first] > 0.5, streams[second] > 0.5, origin)
		reach = half_width + turn.y * (TURN_WIDEN if turn.x > 0.0 else -TURN_NARROW) - absf(turn.x)
	else:
		for side: int in range(4):
			if course[side] > 0.5:
				reach = maxf(reach, half_width - course_arm(q, p, side, streams[side] > 0.5, origin))
		if crossed == 1:
			reach = maxf(reach, half_width + 1.0 - q.length())
	return reach

## water_blend()'s `rapids`: how much of the water round the corner nearest `q` (bent as the land's blend is) is rapids,
## each cell of water weighed as land_blend() weighs the land; the room's own terrain where none is water.
static func water_rapids(grounds: PackedColorArray, q: Vector2, terrain: int) -> float:
	var corner: Vector2 = ((q + Vector2(8.0, 8.0)) / 16.0 + Vector2(0.5, 0.5)).floor() * 16.0 - Vector2(8.0, 8.0)
	var off: Vector2 = q - corner
	const SOFT: float = 1.6
	var reach: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	var cells: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var nearest: float = 1e4
	for k: int in range(4):
		var side := Vector2(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0)
		var cell: Vector2 = ((corner + side * 8.0 + Vector2(8.0, 8.0)) / 16.0).floor()
		cells[k] = cell
		if absf(cell.x) > 1.0 or absf(cell.y) > 1.0 or not water_kind(cell_kind(grounds, cell)):
			continue
		reach[k] = (-side * off).max(Vector2.ZERO).length()
		nearest = minf(nearest, reach[k])
	var rapids: float = 0.0
	var total: float = 0.0
	for k: int in range(4):
		if reach[k] < 0.0:
			continue
		var w: float = 1.0 / (1.0 + pow((reach[k] - nearest) / SOFT, 4.0))
		rapids += w if cell_kind(grounds, cells[k]) == 6 else 0.0
		total += w
	if total <= 0.0:
		return 1.0 if terrain == 6 else 0.0
	return rapids / total

static func water_kind(kind: int) -> bool:
	return kind == 4 or kind == 6

## A cell of shallows carries a fifth of its marsh share over its terrain_type + 1 (GroundEdges.cell_grounds()).
static func marsh_of(a: float) -> float:
	return clampf((a - 6.0) / 0.4, 0.0, 1.0)

## Whether a cell's ground is a stream's shallows (stream_ground()).
static func stream_ground(a: float) -> bool:
	return a >= 0.5 and int(a + 0.5) - 1 == 5 and marsh_of(a) <= STREAM_SHARE

## stream_across(): the cell `c` across a side whose stream runs on into the room.
static func stream_across(c: Vector2, streams: Vector4) -> bool:
	return (c == Vector2(-1.0, 0.0) and streams.x > 0.5) or (c == Vector2(0.0, -1.0) and streams.y > 0.5) \
		or (c == Vector2(1.0, 0.0) and streams.z > 0.5) or (c == Vector2(0.0, 1.0) and streams.w > 0.5)

## water_field_through(): how far `q` lies inside the water of the cells round the room, negative outside it.
static func water_field_through(grounds: PackedColorArray, q: Vector2, streams: Vector4) -> float:
	var at: Vector2 = ((q + Vector2(8.0, 8.0)) / 16.0).floor().clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	var here: int = cell_kind(grounds, at)
	if here < 0:
		here = cell_kind(grounds, Vector2.ZERO)
	var inside: bool = water_kind(here) or stream_across(at, streams)
	var best: float = 100.0
	for k: int in range(9):
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		var kind: int = cell_kind(grounds, c)
		if kind < 0 or (water_kind(kind) or stream_across(c, streams)) == inside:
			continue
		var d: Vector2 = (q - c * 16.0).abs() - Vector2(8.0, 8.0)
		best = minf(best, d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0))
	return best if inside else -best

## cell_spline(): the B-spline weights of the cells -1, 0, 1 at `u` and how they change, [weight, change].
static func cell_spline(u: float) -> Array[Vector3]:
	var weight := Vector3.ZERO
	var change := Vector3.ZERO
	for k: int in range(3):
		var t: float = u - float(k - 1)
		var a: float = absf(t)
		weight[k] = 0.75 - t * t if a < 0.5 else 0.5 * (1.5 - a) * (1.5 - a) if a < 1.5 else 0.0
		change[k] = -2.0 * t if a < 0.5 else -signf(t) * (1.5 - a) if a < 1.5 else 0.0
	return [weight, change]

## water_shore(): how far inside the smoothed water's line `q` lies.
static func water_shore(grounds: PackedColorArray, land_cells: int, q: Vector2, streams: Vector4) -> float:
	var x: Array[Vector3] = cell_spline(q.x / 16.0)
	var y: Array[Vector3] = cell_spline(q.y / 16.0)
	var level: float = 0.0
	var rise := Vector2.ZERO
	for k: int in range(9):
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		var kind: int = cell_kind(grounds, c)
		var natural: bool = (land_cells & (1 << k)) != 0
		if not (k == 4 or (kind < 0 and not natural) or water_kind(kind) or stream_across(c, streams)):
			continue
		var i: int = k % 3
		var j: int = k / 3
		level += x[0][i] * y[0][j]
		rise += Vector2(x[1][i] * y[0][j], x[0][i] * y[1][j])
	return clampf((level - SHORE_LEVEL) / maxf(rise.length() / 16.0, 0.004), -8.0, 8.0)

static func smooth_min(a: float, b: float, k: float) -> float:
	var h: float = clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)

static func smooth_max(a: float, b: float, k: float) -> float:
	return -smooth_min(-a, -b, k)

## marsh_near(): how much of the land round `q` is a marsh.
static func marsh_near(grounds: PackedColorArray, q: Vector2) -> float:
	var share: float = 0.0
	var total: float = exp(-MARSH_FAR * 0.7)
	for k: int in range(9):
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		var kind: int = cell_kind(grounds, c)
		if kind < 0 or water_kind(kind):
			continue
		var d: Vector2 = (q - c * 16.0).abs() - Vector2(8.0, 8.0)
		var w: float = exp(-d.max(Vector2.ZERO).length() * 0.7)
		share += w if kind == 5 and not stream_ground(grounds[k].a) else 0.0
		total += w
	return share / total if total > 0.0 else 0.0

## ground_warp(): the grounds' lines' bend at the map's point (road_noise() is ReliefMaths.edge_noise()).
static func ground_warp(p: Vector2) -> Vector2:
	return (Vector2(ReliefMaths.edge_noise(p * 0.07 + Vector2(3.1, 7.7)), ReliefMaths.edge_noise(p * 0.07 + Vector2(11.3, 1.9))) - Vector2(0.5, 0.5)) * 5.0 \
		+ (Vector2(ReliefMaths.edge_noise(p * 0.23 + Vector2(5.2, 0.4)), ReliefMaths.edge_noise(p * 0.23 + Vector2(17.8, 9.6))) - Vector2(0.5, 0.5)) * 5.0 \
		+ (Vector2(ReliefMaths.edge_noise(p * 0.8 + Vector2(1.7, 4.4)), ReliefMaths.edge_noise(p * 0.8 + Vector2(8.3, 2.6))) - Vector2(0.5, 0.5)) * 1.6

## footprint_reach() (edge_wander.gdshaderinc).
static func footprint_reach(p: Vector2) -> float:
	return ReliefMaths.edge_reach(p) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, ReliefMaths.edge_noise(p * 0.025 + Vector2(-31.0, 11.0)))

## land_past(): how far along the side `side` the point lies past the nearest stretch of it the land lies across.
static func land_past(inputs: Dictionary, side: int, local: Vector2) -> float:
	if not bool(inputs.get("land_spanned", false)):
		return 0.0
	var all: Variant = inputs.get("land_spans", [])
	var count: int = (all as Array).size() if all is Array else (all as PackedVector4Array).size() if all is PackedVector4Array else 0
	if side >= count:
		return 0.0
	var spans: Vector4 = all[side]
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	var along: float = local.y if side % 2 == 0 else local.x
	var past: float = 1e4
	if spans.x <= spans.y:
		past = minf(past, maxf(maxf(spans.x - along, along - spans.y), 0.0))
	if spans.z <= spans.w:
		past = minf(past, maxf(maxf(spans.z - along, along - spans.w), 0.0))
	return past * (scale.y if side % 2 == 0 else scale.x)

## course_off() and stream_margin(): how far inside a stream's channel from the side `side` the point `at` lies.
static func course_off(at: Vector2, p: Vector2, side: int, origin: Vector2) -> float:
	var end_point: Vector2 = side_middle(side)
	var t: float = clampf(at.dot(end_point) / 64.0, 0.0, 2.0)
	var perp := Vector2(-end_point.y, end_point.x) / 8.0
	var bend: float = course_bend(p, side, origin) * sin(t * 3.14159)
	return (at - end_point * t - perp * bend).length()

static func stream_margin(at: Vector2, p: Vector2, side: int, kind: float, share: float, origin: Vector2) -> float:
	var t: float = clampf(at.dot(side_middle(side)) / 64.0, 0.0, 2.0)
	var half_width: float = stream_half_width(p, kind, share)
	var past: float = maxf(t - 1.0, 0.0) * 8.0 if kind > 1.5 else 0.0
	half_width += past * past * STREAM_SPREAD * (0.8 + noise(p * 0.21 + Vector2(9.0, 9.0)) * 0.4)
	return half_width - course_off(at, p, side, origin)

# --- Rooms whose floor is level ---------------------------------------------------------------------------------------

## The views of `views` by the 16-unit cells of the world their squares reach (level_room()), built when MapTerrain's
## count of placed rooms (ShapedRooms.shaped_changed(), bumped by every room the window makes or places) or the number of
## views has changed since: every view was tested at every lookup, and a crowd walking reads the ground every frame.
var _level_cells: Dictionary = {}
var _level_version: int = -1
var _level_count: int = -1
const LEVEL_CELL: float = 16.0

## How many times the shaped rooms changed (ShapedRooms.shaped_changed()); 0 with none.
func shaped_version() -> int:
	return int(shaped.surface_index().get("version", 0)) if shaped != null else 0

func level_candidates(point: Vector3) -> Array:
	var version: int = shaped_version()
	if version != _level_version or views.size() != _level_count:
		_level_version = version
		_level_count = views.size()
		_level_cells = {}
		for id: Variant in views:
			var held: Variant = views[id]
			if not is_instance_valid(held) or not (held is Node3D) or not (held as Node3D).is_inside_tree():
				# Not placed yet: indexed once it is, at the next count's change; looked at in every cell meanwhile.
				if is_instance_valid(held):
					if not _level_cells.has("loose"):
						_level_cells["loose"] = []
					(_level_cells["loose"] as Array).append(held)
				continue
			var view: Node3D = held
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8), Vector3(-8, 0, 8)]:
				var extent := corner
				if view is MapRoomView and (view as MapRoomView).roof_walk == "saddle" and corner.x > 0:
					extent.x += Grid.SIZE
				var world: Vector3 = view.global_transform * extent
				low = Vector2(minf(low.x, world.x), minf(low.y, world.z))
				high = Vector2(maxf(high.x, world.x), maxf(high.y, world.z))
			for cx: int in range(floori((low.x - 0.05) / LEVEL_CELL), floori((high.x + 0.05) / LEVEL_CELL) + 1):
				for cz: int in range(floori((low.y - 0.05) / LEVEL_CELL), floori((high.y + 0.05) / LEVEL_CELL) + 1):
					var key := Vector2i(cx, cz)
					if not _level_cells.has(key):
						_level_cells[key] = []
					(_level_cells[key] as Array).append(view)
	var found: Array = _level_cells.get(Vector2i(floori(point.x / LEVEL_CELL), floori(point.z / LEVEL_CELL)), [])
	if _level_cells.has("loose"):
		found = found + (_level_cells["loose"] as Array)
	return found

## The built room of `views` whose square holds `point` and whose floor is nearest its height, for rooms MapTerrain's
## index of shaped rooms leaves out; null for none within half a storey.
func level_room(point: Vector3) -> MapRoomView:
	var best: MapRoomView = null
	var nearest: float = Grid.LEVEL_HEIGHT * 0.5 + 0.5
	for held: Variant in level_candidates(point):
		# A view freed while it is still listed (a window swapping its rooms between frames, town_edges.gd's count of
		# 2026-10-04) cannot even be cast: test it before the cast.
		if not is_instance_valid(held):
			continue
		var view: MapRoomView = held as MapRoomView
		if view == null or not view.is_inside_tree() or not view.is_visible_in_tree():
			continue
		if view.roof_walk == "air":
			continue
		var local: Vector3 = view.global_transform.affine_inverse() * point
		if view.roof_walk == "tower" and Vector2(local.x, local.z).length() > RoofWalk.HALF:
			continue
		if maxf(absf(local.x), absf(local.z)) > Grid.SIZE * 0.5 and not RoofWalk.on_beam(view.roof_walk, local):
			continue
		var off: float = absf(view.global_position.y + floor_offset(view) - point.y)
		# A room the land holds is found from near its drawn ground too (surface() stands it there): a closed side drawn
		# as a bank 3.4 over the river's level (Bend in the River, 7721) was more than half a storey off the level, and a
		# figure standing on it found no room and swam on the bank's top.
		if (not view.roof_walk.is_empty() or view.surfaced or CaveRoomField.of(view) != null) and not view.bridge:
			off = minf(off, absf(view.global_position.y + DrawnGround.in_room(view, view.to_local(point)) - point.y))
		if view.bridge and view.has_meta(DrawnGround.DECK_ARCH):
			# An arched deck (BridgeArch) is stood on anywhere from its level up to the arch there.
			var lift: float = DrawnGround.deck_lift(view, point)
			off = maxf(0.0, maxf(view.global_position.y - point.y, point.y - view.global_position.y - lift))
		if off < nearest:
			nearest = off
			best = view
	return best

## How far the drawn floor of a room whose floor is level stands off the view (a river's floor laid a step under it).
## A bridge's room is walked on its deck, at the view's own height: the water its floor lays under the deck (MapTerrain
## .build(), from BRIDGE_SHEET to 4.5 under it) is not what stands on it, and a crowd on a bridge whose sheet lay within
## half a storey sank to the water.
static func floor_offset(view: Node3D) -> float:
	if view is MapRoomView and (view as MapRoomView).bridge:
		return 0.0
	var floor_view: Node3D = view.get_node_or_null("Ground/TerrainSurface") as Node3D
	return floor_view.position.y if floor_view != null else 0.0
