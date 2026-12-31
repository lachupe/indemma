class_name GroundField
extends RefCounted
const LapSpy_ground_field = preload("res://tools/lap_spy.gd")

const LAND: String = "land"
const BANK: String = "bank"
const SHALLOW: String = "shallow"
const OPEN: String = "open"
const DECK: String = "deck"
const UNDER_DECK: String = "under_deck"

## How far inside a river course's painted channel its water is waded rather than swum: the shader paints the open
## water from a margin of -0.25 to 0.15 and its depth over 3.4 (the water sheet's `open`, `depth`).
const WADE_REACH: float = 1.0

# --- The shore's constants (the water floors' old shader, drawn offline into the floor pictures). ---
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
var top: ModelTop = null

func _init(map: MapCatalogue = null, land_height: LandHeight = null, room_views: Dictionary = {}, sea_query: Callable = Callable(),
		shaped_rooms: ShapedRooms = null) -> void:
	LapSpy_ground_field.lap("ground_field:60")
	shaped = shaped_rooms
	LapSpy_ground_field.lap("ground_field:61")
	catalogue = map
	LapSpy_ground_field.lap("ground_field:62")
	land = land_height
	LapSpy_ground_field.lap("ground_field:63")
	views = room_views
	LapSpy_ground_field.lap("ground_field:64")
	sea = sea_query

func surface(x: float, z: float, y_hint: float, water: bool = true) -> Dictionary:
	LapSpy_ground_field.lap("ground_field:67")
	var point := Vector3(x, y_hint, z)
	LapSpy_ground_field.lap("ground_field:68")
	var found: Dictionary = shaped.surface_room(point) if shaped != null else {}
	LapSpy_ground_field.lap("ground_field:69")
	var room: MapRoomView = found.get("room") as MapRoomView
	LapSpy_ground_field.lap("ground_field:70")
	var ground: float = float(found.get("y", NAN))
	LapSpy_ground_field.lap("ground_field:71")
	if room == null:
		LapSpy_ground_field.lap("ground_field:72")
		room = level_room(point)
		LapSpy_ground_field.lap("ground_field:73")
		if room != null and (room.roof_walk != null or room.surfaced or CaveRoomField.of(room) != null) and not room.bridge:
			LapSpy_ground_field.lap("ground_field:74")
			var on: Vector3 = room.global_transform.affine_inverse() * point
			LapSpy_ground_field.lap("ground_field:75")
			ground = (room.global_transform * Vector3(on.x, DrawnGround.in_room(room, on), on.z)).y
		elif room != null:
			LapSpy_ground_field.lap("ground_field:77")
			ground = room.global_position.y + floor_offset(room) + (DrawnGround.deck_lift(room, point) if room.bridge else 0.0)
	LapSpy_ground_field.lap("ground_field:78")
	if room == null:
		LapSpy_ground_field.lap("ground_field:79")
		var at_sea: Dictionary = sea_at(x, z)
		LapSpy_ground_field.lap("ground_field:80")
		if not at_sea.is_empty():
			LapSpy_ground_field.lap("ground_field:81")
			return at_sea
		LapSpy_ground_field.lap("ground_field:82")
		var on_land: float = land.drawn_at(Vector2(x, z)) if land != null else ground_at(x, z)
		LapSpy_ground_field.lap("ground_field:83")
		return {"ground_y": on_land, "water_y": NAN, "kind": LAND, "room": ""}
	LapSpy_ground_field.lap("ground_field:84")
	var result: Dictionary = {"ground_y": ground, "water_y": NAN, "kind": LAND, "room": room.id}
	LapSpy_ground_field.lap("ground_field:85")
	if bool(found.get("deck", false)) or room.bridge:
		LapSpy_ground_field.lap("ground_field:86")
		result["kind"] = DECK
		LapSpy_ground_field.lap("ground_field:87")
		return result
	LapSpy_ground_field.lap("ground_field:88")
	if not water:
		LapSpy_ground_field.lap("ground_field:89")
		return result
	LapSpy_ground_field.lap("ground_field:90")
	var local: Vector3 = room.global_transform.affine_inverse() * point
	LapSpy_ground_field.lap("ground_field:91")
	var at := Vector2(local.x, local.z)
	LapSpy_ground_field.lap("ground_field:92")
	var stream := CaveStream.water_y(room, at)
	LapSpy_ground_field.lap("ground_field:93")
	if not is_nan(stream):
		LapSpy_ground_field.lap("ground_field:94")
		result["kind"] = SHALLOW
		LapSpy_ground_field.lap("ground_field:95")
		result["water_y"] = (room.global_transform * Vector3(at.x, stream, at.y)).y
		LapSpy_ground_field.lap("ground_field:96")
		return result
	LapSpy_ground_field.lap("ground_field:97")
	var kind := _floor_water_at(room, at * RoomGroundFacts.of(room).relief_scale)
	LapSpy_ground_field.lap("ground_field:98")
	result["kind"] = kind
	LapSpy_ground_field.lap("ground_field:99")
	if kind in [SHALLOW, OPEN, UNDER_DECK]:
		LapSpy_ground_field.lap("ground_field:100")
		result["water_y"] = ground
	LapSpy_ground_field.lap("ground_field:101")
	return result

## The ground GroundHeight gives at (x, z) where the land as drawn is none, the world's frame only: NAN in an instance's or a
## patch's frame, which stands on no land (the frame of the rooms the window draws says which), and without a ground (a
## figure then keeps the height it came with, as it did).
func ground_at(x: float, z: float) -> float:
	LapSpy_ground_field.lap("ground_field:107")
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	LapSpy_ground_field.lap("ground_field:108")
	if layout == null or layout.ground == null or not layout.ground.has_land():
		LapSpy_ground_field.lap("ground_field:109")
		return NAN
	LapSpy_ground_field.lap("ground_field:110")
	for view: Variant in views.values():
		LapSpy_ground_field.lap("ground_field:111")
		if layout.frame_of((view as MapRoomView).id) != MapLayout.WORLD:
			LapSpy_ground_field.lap("ground_field:112")
			return NAN
		LapSpy_ground_field.lap("ground_field:113")
		break
	LapSpy_ground_field.lap("ground_field:114")
	return layout.ground.at_local(Vector2(x, z), origin)

## The instance sea at the world's point (x, z) (FIX.69), outside every room: {ground_y (its bed), water_y (its level,
## the frame's sea level in the world), kind OPEN, room ""}, or {} where the surround stands no sea there.
func sea_at(x: float, z: float) -> Dictionary:
	LapSpy_ground_field.lap("ground_field:119")
	if not sea.is_valid():
		LapSpy_ground_field.lap("ground_field:120")
		return {}
	LapSpy_ground_field.lap("ground_field:121")
	var found: Dictionary = sea.call(x, z)
	LapSpy_ground_field.lap("ground_field:122")
	if found.is_empty():
		LapSpy_ground_field.lap("ground_field:123")
		return {}
	LapSpy_ground_field.lap("ground_field:124")
	return {"ground_y": float(found["ground_y"]), "water_y": float(found["water_y"]), "kind": OPEN, "room": ""}

## The height a figure, a prop or a walk's point stands at over the world's point (x, z), from the height `y_hint` it
## is looked for at (surface()): the drawn ground of the room there, the deck where that is nearer the hint, the surface
## of the instance sea (a body there swims at its level, not on its bed); the land as drawn only within `reach` of the
## hint, since the land knows no storeys (a place on a storey over the ground floor is not stood on the land under it);
## `otherwise` where none of those answers.
func stand_y(x: float, z: float, y_hint: float, otherwise: float, reach: float = Grid.LEVEL_HEIGHT * 0.5) -> float:
	LapSpy_ground_field.lap("ground_field:132")
	if top != null and top.carries(Vector3(x, y_hint, z)):
		LapSpy_ground_field.lap("ground_field:133")
		return top.height(Vector3(x, y_hint, z))
	LapSpy_ground_field.lap("ground_field:134")
	var found: Dictionary = surface(x, z, y_hint, false)
	LapSpy_ground_field.lap("ground_field:135")
	if str(found["room"]).is_empty():
		LapSpy_ground_field.lap("ground_field:136")
		found = sea_at(x, z) if sea.is_valid() else {}
		LapSpy_ground_field.lap("ground_field:137")
		if not found.is_empty():
			LapSpy_ground_field.lap("ground_field:138")
			return float(found["water_y"])
		LapSpy_ground_field.lap("ground_field:139")
		var on_land: float = land.drawn_at(Vector2(x, z)) if land != null else ground_at(x, z)
		LapSpy_ground_field.lap("ground_field:140")
		return on_land if not is_nan(on_land) and absf(on_land - y_hint) <= reach else otherwise
	LapSpy_ground_field.lap("ground_field:141")
	var y: float = float(found["ground_y"])
	LapSpy_ground_field.lap("ground_field:142")
	return otherwise if is_nan(y) else y

func water_at(room: MapRoomView, at: Vector2) -> String:
	LapSpy_ground_field.lap("ground_field:145")
	if room.has_meta(CaveStream.META) and not is_nan(CaveStream.water_y(room, at / RoomGroundFacts.of(room).relief_scale)):
		LapSpy_ground_field.lap("ground_field:146")
		return SHALLOW
	LapSpy_ground_field.lap("ground_field:147")
	return _floor_water_at(room, at)

func _floor_water_at(room: MapRoomView, at: Vector2) -> String:
	LapSpy_ground_field.lap("ground_field:150")
	var inputs: Dictionary = inputs_of(room)
	LapSpy_ground_field.lap("ground_field:151")
	if not inputs.has("pool") and room.has_meta("pool"):
		LapSpy_ground_field.lap("ground_field:152")
		inputs["pool"] = room.get_meta("pool")
	LapSpy_ground_field.lap("ground_field:153")
	var margin: float = water_margin(inputs, at)
	LapSpy_ground_field.lap("ground_field:154")
	var swum: String = BakedRooms.word(catalogue, room.id, "water_kind") if catalogue != null else ""
	LapSpy_ground_field.lap("ground_field:155")
	var under: bool = room.has_meta("deck")
	LapSpy_ground_field.lap("ground_field:156")
	var kind: String
	LapSpy_ground_field.lap("ground_field:157")
	var terrain: int = int(inputs.get("terrain_type", -1))
	LapSpy_ground_field.lap("ground_field:158")
	if Vector4(inputs.get("pool", Vector4.ZERO)) != Vector4.ZERO:
		LapSpy_ground_field.lap("ground_field:159")
		kind = SHALLOW if margin > 0.0 else BANK
	elif on_course(inputs) or (swum == "swim" and (terrain == 4 or terrain == 6)):
		LapSpy_ground_field.lap("ground_field:161")
		kind = BANK if margin <= 0.0 else SHALLOW if margin < WADE_REACH else OPEN
	elif swum == "swim":
		LapSpy_ground_field.lap("ground_field:163")
		kind = OPEN
	elif int(inputs.get("terrain_type", -1)) == 5 or (catalogue != null and catalogue.room_table.has(room.id) and BakedRooms.water_terrain(catalogue, room.id) == "SHALLOW"):
		LapSpy_ground_field.lap("ground_field:165")
		kind = SHALLOW
	else:
		LapSpy_ground_field.lap("ground_field:167")
		kind = LAND
	LapSpy_ground_field.lap("ground_field:168")
	if under and kind == OPEN:
		LapSpy_ground_field.lap("ground_field:169")
		kind = UNDER_DECK
	LapSpy_ground_field.lap("ground_field:170")
	return kind

static func inputs_of(room: MapRoomView) -> Dictionary:
	LapSpy_ground_field.lap("ground_field:173")
	var result: Dictionary = {}
	LapSpy_ground_field.lap("ground_field:174")
	for name: String in ["terrain_type", "course", "pool", "map_origin", "room_scale", "cell_blend", "world_grid", "rect_count", "cell_grounds",
			"water_edges", "land_sides", "land_spanned", "land_spans", "land_round", "quay_corners", "land_cells", "water_near", "grid_shift"]:
		LapSpy_ground_field.lap("ground_field:176")
		var value: Variant = room.floor_inputs.get(name)
		LapSpy_ground_field.lap("ground_field:177")
		if value != null:
			LapSpy_ground_field.lap("ground_field:178")
			result[name] = value
	LapSpy_ground_field.lap("ground_field:179")
	return result

## Whether the shader draws the room's water as a river's course (the old water floor's `on_course`).
static func on_course(inputs: Dictionary) -> bool:
	LapSpy_ground_field.lap("ground_field:183")
	var terrain: int = int(inputs.get("terrain_type", 0))
	LapSpy_ground_field.lap("ground_field:184")
	var river: bool = terrain == 4 or terrain == 6
	LapSpy_ground_field.lap("ground_field:185")
	var blending: bool = bool(inputs.get("cell_blend", false)) and terrain != 7
	LapSpy_ground_field.lap("ground_field:186")
	return river and Vector4(inputs.get("course", Vector4.ZERO)) != Vector4.ZERO and blending \
		and not bool(inputs.get("world_grid", false)) and int(inputs.get("rect_count", 0)) == 0

## Whether the room's floor paints a line between its water and its bank that water_margin() follows: a pool, a creek's
## run, a river's or a lake's room (its course, its shore, its banks).
static func paints_line(inputs: Dictionary) -> bool:
	LapSpy_ground_field.lap("ground_field:192")
	var terrain: int = int(inputs.get("terrain_type", -1))
	LapSpy_ground_field.lap("ground_field:193")
	return Vector4(inputs.get("pool", Vector4.ZERO)) != Vector4.ZERO or terrain == 4 or terrain == 6

## How far inside the painted water of a pool or a river's course the point `q` (the floor's own units) lies, negative
## outside it; 100 where the room paints neither (open water throughout, or none). the old water floor shader's
## pool_margin() and the course's `reach` in fragment().
static func water_margin(inputs: Dictionary, q: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:199")
	var origin: Vector2 = inputs.get("map_origin", Vector2.ZERO)
	LapSpy_ground_field.lap("ground_field:200")
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	LapSpy_ground_field.lap("ground_field:201")
	var p: Vector2 = origin + q * scale
	LapSpy_ground_field.lap("ground_field:202")
	var terrain: int = int(inputs.get("terrain_type", -1))
	LapSpy_ground_field.lap("ground_field:203")
	if terrain == 4 or terrain == 6:
		LapSpy_ground_field.lap("ground_field:204")
		return river_margin(inputs, q, p)
	LapSpy_ground_field.lap("ground_field:205")
	var pool: Vector4 = inputs.get("pool", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:206")
	if pool != Vector4.ZERO:
		LapSpy_ground_field.lap("ground_field:207")
		return pool_margin(q, p, pool, origin)
	LapSpy_ground_field.lap("ground_field:208")
	return 100.0

## The river branch of the shader's fragment() (terrain 4, a river or a lake, and 6, rapids): `margin`, how far inside
## the open water the point `q` (the floor's own units) lies, from every bound the shader draws it by (the file's head).
static func river_margin(inputs: Dictionary, q: Vector2, p: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:213")
	var origin: Vector2 = inputs.get("map_origin", Vector2.ZERO)
	LapSpy_ground_field.lap("ground_field:214")
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	LapSpy_ground_field.lap("ground_field:215")
	var grounds: PackedColorArray = inputs.get("cell_grounds", PackedColorArray())
	LapSpy_ground_field.lap("ground_field:216")
	var terrain: int = int(inputs.get("terrain_type", 0))
	LapSpy_ground_field.lap("ground_field:217")
	var blending: bool = bool(inputs.get("cell_blend", false)) and terrain != 7
	LapSpy_ground_field.lap("ground_field:218")
	var world_grid: bool = bool(inputs.get("world_grid", false))
	LapSpy_ground_field.lap("ground_field:219")
	var rect_count: int = int(inputs.get("rect_count", 0))
	LapSpy_ground_field.lap("ground_field:220")
	var pool: Vector4 = inputs.get("pool", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:221")
	var course: Vector4 = inputs.get("course", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:222")
	var land_cells: int = int(inputs.get("land_cells", 0))
	LapSpy_ground_field.lap("ground_field:223")
	var grid_point: Vector2 = q * scale + Vector2(inputs.get("grid_shift", Vector2.ZERO)) if world_grid else q
	# A river's room blends wherever its ground does (no cells_reach() for water).
	LapSpy_ground_field.lap("ground_field:225")
	var warp: Vector2 = ground_warp(p) if blending else Vector2.ZERO
	LapSpy_ground_field.lap("ground_field:226")
	var into_water: float = -100.0
	LapSpy_ground_field.lap("ground_field:227")
	var straight: float = 100.0
	LapSpy_ground_field.lap("ground_field:228")
	if blending and bool(inputs.get("water_near", false)):
		LapSpy_ground_field.lap("ground_field:229")
		straight = water_field_through(grounds, grid_point, Vector4.ZERO)
		LapSpy_ground_field.lap("ground_field:230")
		into_water = water_field_through(grounds, grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, absf(straight)), Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:231")
	var on: bool = on_course(inputs)
	# The streams that run on into it across its sides, and the funnel their channels open into.
	LapSpy_ground_field.lap("ground_field:233")
	var streams := Vector4.ZERO
	LapSpy_ground_field.lap("ground_field:234")
	var shares := Vector4.ZERO
	LapSpy_ground_field.lap("ground_field:235")
	var funnel: float = 100.0
	LapSpy_ground_field.lap("ground_field:236")
	if blending and not world_grid and rect_count == 0:
		LapSpy_ground_field.lap("ground_field:237")
		for side: int in range(4):
			LapSpy_ground_field.lap("ground_field:238")
			var beyond: Vector2 = side_middle(side) / 8.0
			LapSpy_ground_field.lap("ground_field:239")
			if cell_kind(grounds, beyond) != 5:
				LapSpy_ground_field.lap("ground_field:240")
				continue
			LapSpy_ground_field.lap("ground_field:241")
			var share: float = marsh_of(grounds[int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)].a)
			LapSpy_ground_field.lap("ground_field:242")
			var left := Vector2(-beyond.y, beyond.x)
			LapSpy_ground_field.lap("ground_field:243")
			var left_kind: int = cell_kind(grounds, left)
			LapSpy_ground_field.lap("ground_field:244")
			var right_kind: int = cell_kind(grounds, -left)
			LapSpy_ground_field.lap("ground_field:245")
			if 1.0 - smoothstep(0.3, 0.9, share) < 0.5 or (not on and (water_kind(left_kind) or water_kind(right_kind)
					or left_kind == 5 or right_kind == 5)):
				LapSpy_ground_field.lap("ground_field:247")
				continue
			LapSpy_ground_field.lap("ground_field:248")
			streams[side] = 1.0
			LapSpy_ground_field.lap("ground_field:249")
			shares[side] = share
			LapSpy_ground_field.lap("ground_field:250")
			funnel = minf(funnel, stream_margin(q - beyond * 16.0, p, (side + 2) % 4, 2.0, share, origin))
	# The sides: the land across, a side kept straight.
	LapSpy_ground_field.lap("ground_field:252")
	var margin: float = 100.0
	LapSpy_ground_field.lap("ground_field:253")
	var wobble: float = noise(p * 0.28)
	LapSpy_ground_field.lap("ground_field:254")
	var land_sides: Vector4 = inputs.get("land_sides", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:255")
	var water_edges: Vector4 = inputs.get("water_edges", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:256")
	var wander: float = 0.0
	LapSpy_ground_field.lap("ground_field:257")
	if land_sides != Vector4.ZERO:
		LapSpy_ground_field.lap("ground_field:258")
		wander = footprint_reach(p) if float(inputs.get("land_round", 0.0)) > 0.0 else ReliefMaths.edge_reach(p)
	LapSpy_ground_field.lap("ground_field:259")
	var from_side := Vector4(q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y)
	LapSpy_ground_field.lap("ground_field:260")
	for side: int in range(4):
		LapSpy_ground_field.lap("ground_field:261")
		var beyond: Vector2 = side_middle(side) / 8.0
		LapSpy_ground_field.lap("ground_field:262")
		if land_sides[side] > 0.5:
			LapSpy_ground_field.lap("ground_field:263")
			var past: float = land_past(inputs, side, q) / (scale.y if side % 2 == 0 else scale.x)
			LapSpy_ground_field.lap("ground_field:264")
			margin = minf(margin, Vector2(from_side[side], past).length() - wander - (0.55 + wobble * 0.6))
		elif water_edges[side] <= 0.5 and not (blending and cell_kind(grounds, beyond) >= 0):
			LapSpy_ground_field.lap("ground_field:266")
			margin = minf(margin, from_side[side] - (0.65 + wobble * 1.35))
	LapSpy_ground_field.lap("ground_field:267")
	var quays: Vector4 = inputs.get("quay_corners", Vector4.ZERO)
	LapSpy_ground_field.lap("ground_field:268")
	for k: int in range(4):
		LapSpy_ground_field.lap("ground_field:269")
		if quays[k] > 0.5:
			LapSpy_ground_field.lap("ground_field:270")
			var corner := Vector2(-8.0 if k == 0 or k == 3 else 8.0, -8.0 if k < 2 else 8.0)
			LapSpy_ground_field.lap("ground_field:271")
			margin = minf(margin, q.distance_to(corner) - (0.65 + wobble * 1.35))
	LapSpy_ground_field.lap("ground_field:272")
	if blending:
		LapSpy_ground_field.lap("ground_field:273")
		var marshy: float = marsh_near(grounds, grid_point + warp * SHORE_WARP)
		LapSpy_ground_field.lap("ground_field:274")
		var bent: Vector2 = grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, absf(straight))
		LapSpy_ground_field.lap("ground_field:275")
		var shore: float = water_field_through(grounds, bent, streams) if streams != Vector4.ZERO else into_water
		LapSpy_ground_field.lap("ground_field:276")
		var shore_margin: float = shore - lerpf(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy)
		LapSpy_ground_field.lap("ground_field:277")
		if world_grid or scale == Vector2.ONE:
			LapSpy_ground_field.lap("ground_field:278")
			var keep_off: float = shore - lerpf(1.65 + wobble * 0.5, BANK_LEAST + wobble * 0.3, marshy)
			LapSpy_ground_field.lap("ground_field:279")
			shore_margin = smooth_min(water_shore(grounds, land_cells, bent, streams) - lerpf(0.15 + wobble * 1.35, 0.1 + wobble * 0.5, marshy),
				keep_off, SHORE_ROUND)
		LapSpy_ground_field.lap("ground_field:281")
		if pool.x > 0.5:
			LapSpy_ground_field.lap("ground_field:282")
			margin = minf(margin, pool_margin(q, p, pool, origin))
		elif not on:
			LapSpy_ground_field.lap("ground_field:284")
			margin = minf(margin, shore_margin)
		LapSpy_ground_field.lap("ground_field:285")
		if on:
			LapSpy_ground_field.lap("ground_field:286")
			var rapids: float = water_rapids(grounds, grid_point + warp, terrain)
			LapSpy_ground_field.lap("ground_field:287")
			var reach: float = course_reach(q, p, course, origin, grounds, rapids)
			# The mouth into wide water, and the stop short of a marsh.
			LapSpy_ground_field.lap("ground_field:289")
			for side: int in range(4):
				LapSpy_ground_field.lap("ground_field:290")
				var beyond: Vector2 = side_middle(side) / 8.0
				LapSpy_ground_field.lap("ground_field:291")
				if course[side] > 1.5 and water_kind(cell_kind(grounds, beyond)):
					LapSpy_ground_field.lap("ground_field:292")
					var mouth: float = shore_margin - MOUTH_FADE * smoothstep(0.0, MOUTH_REACH, from_side[side])
					LapSpy_ground_field.lap("ground_field:293")
					reach = smooth_max(reach, mouth, 0.001 + 1.5 * smoothstep(0.0, 3.0, from_side[side]))
				elif course[side] > 1.5 and cell_kind(grounds, beyond) == 5 and streams[side] < 0.5:
					LapSpy_ground_field.lap("ground_field:295")
					var cut: float = from_side[side] - lerpf(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy)
					LapSpy_ground_field.lap("ground_field:296")
					var soften: float = maxf(2.0 - absf(reach - cut), 0.0) * 0.5
					LapSpy_ground_field.lap("ground_field:297")
					reach = minf(reach, cut) - soften * soften * 0.5
			LapSpy_ground_field.lap("ground_field:298")
			margin = minf(margin, reach)
		else:
			LapSpy_ground_field.lap("ground_field:300")
			margin = minf(margin, funnel)
	LapSpy_ground_field.lap("ground_field:301")
	if not blending and land_cells != 0 and not world_grid and scale == Vector2.ONE:
		LapSpy_ground_field.lap("ground_field:302")
		margin = minf(margin, water_shore(grounds, land_cells, q, Vector4.ZERO) - (0.15 + wobble * 1.35))
	LapSpy_ground_field.lap("ground_field:303")
	return margin

# --- The copy of the old water floor shader ---------------------------------------------------------------------------

## The shader's noise(): cell_hash() (ValueHash.cell()) of the lattice's corners moved by (7919, 4099), smoothed.
## The move is made on the corners' whole numbers, as the shader does, not on the point: added to the point in 32-bit
## floats it shifted the fraction by up to 1e-4 at map positions in the hundreds.
static func noise(p: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:311")
	var i: Vector2 = p.floor()
	LapSpy_ground_field.lap("ground_field:312")
	var f: Vector2 = p - i
	LapSpy_ground_field.lap("ground_field:313")
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	LapSpy_ground_field.lap("ground_field:314")
	var x: int = int(i.x) + 7919
	LapSpy_ground_field.lap("ground_field:315")
	var y: int = int(i.y) + 4099
	LapSpy_ground_field.lap("ground_field:316")
	return lerpf(lerpf(ValueHash.cell(x, y), ValueHash.cell(x + 1, y), f.x),
		lerpf(ValueHash.cell(x, y + 1), ValueHash.cell(x + 1, y + 1), f.x), f.y)

## pool_margin(): a pool (pool.x 1) or a creek's run (2, the way it runs in y and z).
static func pool_margin(q: Vector2, p: Vector2, pool: Vector4, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:321")
	var seed: Vector2 = origin * 0.013
	LapSpy_ground_field.lap("ground_field:322")
	if pool.x < 1.5:
		LapSpy_ground_field.lap("ground_field:323")
		var rim: Vector2 = q / maxf(q.length(), 0.001)
		LapSpy_ground_field.lap("ground_field:324")
		var radius: float = lerpf(4.3, 5.9, noise(seed + rim * 1.3 + Vector2(3.0, 3.0)) * 0.7 + noise(seed * 2.1 + rim * 3.1) * 0.3)
		LapSpy_ground_field.lap("ground_field:325")
		return radius - q.length()
	LapSpy_ground_field.lap("ground_field:326")
	var way: Vector2 = Vector2(pool.y, pool.z).normalized()
	LapSpy_ground_field.lap("ground_field:327")
	var across := Vector2(-way.y, way.x)
	LapSpy_ground_field.lap("ground_field:328")
	var a: float = q.dot(way)
	LapSpy_ground_field.lap("ground_field:329")
	var on: float = clampf(a, -POOL_RUN, POOL_RUN)
	LapSpy_ground_field.lap("ground_field:330")
	var bend: float = (noise(seed + Vector2(11.0, 11.0)) - 0.5) * 3.0
	LapSpy_ground_field.lap("ground_field:331")
	var middle: float = bend * cos(on * 1.5708 / POOL_RUN)
	LapSpy_ground_field.lap("ground_field:332")
	var rise: float = -bend * 1.5708 / POOL_RUN * sin(on * 1.5708 / POOL_RUN)
	LapSpy_ground_field.lap("ground_field:333")
	var off: float = Vector2(a - on, (q.dot(across) - middle) / sqrt(1.0 + rise * rise)).length()
	LapSpy_ground_field.lap("ground_field:334")
	var half_width: float = lerpf(2.4, 3.1, noise(p * 0.3 + Vector2(2.0, 2.0))) * (1.0 - 0.45 * (on / POOL_RUN) * (on / POOL_RUN))
	LapSpy_ground_field.lap("ground_field:335")
	return half_width - off

static func side_middle(side: int) -> Vector2:
	LapSpy_ground_field.lap("ground_field:338")
	return [Vector2(-8.0, 0.0), Vector2(0.0, -8.0), Vector2(8.0, 0.0), Vector2(0.0, 8.0)][side]

static func along_axis(p: Vector2, side: int, origin: Vector2) -> Vector2:
	LapSpy_ground_field.lap("ground_field:341")
	return Vector2(p.x, origin.y) if side % 2 == 0 else Vector2(origin.x, p.y)

static func course_bend(p: Vector2, side: int, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:344")
	var shift: float = float(side % 2) * 5.3
	LapSpy_ground_field.lap("ground_field:345")
	return (noise(along_axis(p, side, origin) * 0.11 + Vector2(shift, shift)) - 0.5) * 5.0

static func meander_swing(p: Vector2, side: int, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:348")
	var cell: Vector2 = (origin / 16.0 + Vector2(0.5, 0.5)).floor()
	LapSpy_ground_field.lap("ground_field:349")
	var parity: float = 1.0 if fposmod(cell.x if side % 2 == 0 else cell.y, 2.0) < 0.5 else -1.0
	LapSpy_ground_field.lap("ground_field:350")
	var axis: float = float(side % 2)
	LapSpy_ground_field.lap("ground_field:351")
	var shift: float = 17.0 + axis * 3.1
	LapSpy_ground_field.lap("ground_field:352")
	return parity * lerpf(COURSE_SWING_LEAST, COURSE_SWING_MOST, noise(along_axis(p, side, origin) * 0.09 + Vector2(shift, shift)))

## course_line(): (how far off the straight line, its slope).
static func course_line(a: float, p: Vector2, side: int, stream: bool, origin: Vector2) -> Vector2:
	LapSpy_ground_field.lap("ground_field:356")
	var swing: float = meander_swing(p, side, origin)
	LapSpy_ground_field.lap("ground_field:357")
	var middle: float = swing * cos(a * 0.19635)
	LapSpy_ground_field.lap("ground_field:358")
	var rise: float = -swing * 0.19635 * sin(a * 0.19635)
	LapSpy_ground_field.lap("ground_field:359")
	if stream:
		LapSpy_ground_field.lap("ground_field:360")
		var bend: float = course_bend(p, side, origin) * (1.0 if side % 2 == 0 else -1.0)
		LapSpy_ground_field.lap("ground_field:361")
		var taken: float = smoothstep(0.0, COURSE_TAPER, 8.0 - absf(a))
		LapSpy_ground_field.lap("ground_field:362")
		middle = lerpf(bend * sin(a * 0.3927), middle, taken)
		LapSpy_ground_field.lap("ground_field:363")
		rise = lerpf(bend * 0.3927 * cos(a * 0.3927), rise, taken)
	LapSpy_ground_field.lap("ground_field:364")
	return Vector2(middle, rise)

static func course_arm(q: Vector2, p: Vector2, side: int, stream: bool, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:367")
	var a: float = q.x if side % 2 == 0 else q.y
	LapSpy_ground_field.lap("ground_field:368")
	var across: float = q.y if side % 2 == 0 else q.x
	LapSpy_ground_field.lap("ground_field:369")
	var on: float = clampf(a, -8.0, 0.0) if side < 2 else clampf(a, 0.0, 8.0)
	LapSpy_ground_field.lap("ground_field:370")
	var line: Vector2 = course_line(on, p, side, stream, origin)
	LapSpy_ground_field.lap("ground_field:371")
	return Vector2(a - on, (across - line.x) / sqrt(1.0 + line.y * line.y)).length()

static func course_turn(q: Vector2, p: Vector2, first: int, second: int, first_stream: bool, second_stream: bool, origin: Vector2) -> Vector2:
	LapSpy_ground_field.lap("ground_field:374")
	var e1: Vector2 = side_middle(first)
	LapSpy_ground_field.lap("ground_field:375")
	var e2: Vector2 = side_middle(second)
	LapSpy_ground_field.lap("ground_field:376")
	var v: Vector2 = q - (e1 + e2)
	LapSpy_ground_field.lap("ground_field:377")
	var theta: float = clampf(atan2(v.dot(-e1 / 8.0), v.dot(-e2 / 8.0)), 0.0, 1.5708)
	LapSpy_ground_field.lap("ground_field:378")
	var round_on: float = smoothstep(0.0, 1.0, theta / 1.5708)
	LapSpy_ground_field.lap("ground_field:379")
	var out1: Vector2 = Vector2(0.0, 1.0) if first % 2 == 0 else Vector2(1.0, 0.0)
	LapSpy_ground_field.lap("ground_field:380")
	var out2: Vector2 = Vector2(0.0, 1.0) if second % 2 == 0 else Vector2(1.0, 0.0)
	LapSpy_ground_field.lap("ground_field:381")
	var towards1: float = out1.dot(-e2 / 8.0)
	LapSpy_ground_field.lap("ground_field:382")
	var towards2: float = out2.dot(-e1 / 8.0)
	LapSpy_ground_field.lap("ground_field:383")
	var line1: Vector2 = course_line(q.x if first % 2 == 0 else q.y, p, first, first_stream, origin)
	LapSpy_ground_field.lap("ground_field:384")
	var line2: Vector2 = course_line(q.x if second % 2 == 0 else q.y, p, second, second_stream, origin)
	LapSpy_ground_field.lap("ground_field:385")
	var half_way: float = sin(2.0 * theta)
	LapSpy_ground_field.lap("ground_field:386")
	half_way *= half_way
	LapSpy_ground_field.lap("ground_field:387")
	var swinging: float = 1.0 - TURN_STEADY * half_way
	LapSpy_ground_field.lap("ground_field:388")
	var radius: float = 8.0 + TURN_ROUND * half_way + lerpf(line1.x * towards1, line2.x * towards2, round_on) * swinging
	LapSpy_ground_field.lap("ground_field:389")
	var grows: float = lerpf(-signf(e1.x + e1.y) * line1.y * towards1, signf(e2.x + e2.y) * line2.y * towards2, round_on) * swinging \
		+ TURN_ROUND * sin(4.0 * theta) * 0.25
	LapSpy_ground_field.lap("ground_field:391")
	return Vector2((v.length() - radius) / sqrt(1.0 + grows * grows), half_way)

## cell_kind(): the ground of the cell `c` (-1, 0 or 1 each way) round the room, -1 where it does not blend.
static func cell_kind(grounds: PackedColorArray, c: Vector2) -> int:
	LapSpy_ground_field.lap("ground_field:395")
	var k: int = int(c.y + 1.0) * 3 + int(c.x + 1.0)
	LapSpy_ground_field.lap("ground_field:396")
	if grounds.size() <= k:
		LapSpy_ground_field.lap("ground_field:397")
		return -1
	LapSpy_ground_field.lap("ground_field:398")
	var a: float = grounds[k].a
	LapSpy_ground_field.lap("ground_field:399")
	return -1 if a < 0.5 else int(a + 0.5) - 1

static func stream_half_width(p: Vector2, kind: float, share: float) -> float:
	LapSpy_ground_field.lap("ground_field:402")
	return lerpf(1.1, 1.9, noise(p * 0.3 + Vector2(2.0, 2.0))) * (1.6 if kind > 1.5 else 1.0) * lerpf(1.0, 0.5, share)

## The course's `reach` in fragment() before its mouths (river_margin()): how far inside the channel `q` lies, `rapids`
## being how much of the water round it is rapids (water_rapids()), which narrows it.
static func course_reach(q: Vector2, p: Vector2, course: Vector4, origin: Vector2, grounds: PackedColorArray, rapids: float = 0.0) -> float:
	# The streams that run on into it across its sides (the river branch of fragment(), on a course).
	LapSpy_ground_field.lap("ground_field:408")
	var streams := Vector4.ZERO
	LapSpy_ground_field.lap("ground_field:409")
	var shares := Vector4.ZERO
	LapSpy_ground_field.lap("ground_field:410")
	for side: int in range(4):
		LapSpy_ground_field.lap("ground_field:411")
		var beyond: Vector2 = side_middle(side) / 8.0
		LapSpy_ground_field.lap("ground_field:412")
		if cell_kind(grounds, beyond) != 5:
			LapSpy_ground_field.lap("ground_field:413")
			continue
		LapSpy_ground_field.lap("ground_field:414")
		var k: int = int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)
		LapSpy_ground_field.lap("ground_field:415")
		var share: float = clampf((grounds[k].a - 6.0) / 0.4, 0.0, 1.0)
		LapSpy_ground_field.lap("ground_field:416")
		if 1.0 - smoothstep(0.3, 0.9, share) < 0.5:
			LapSpy_ground_field.lap("ground_field:417")
			continue
		LapSpy_ground_field.lap("ground_field:418")
		streams[side] = 1.0
		LapSpy_ground_field.lap("ground_field:419")
		shares[side] = share
	LapSpy_ground_field.lap("ground_field:420")
	var half_width: float = lerpf(RIVER_NARROW, RIVER_WIDE, noise(p * 0.07 + Vector2(31.0, 31.0))) * lerpf(1.0, RAPIDS_NARROW, rapids)
	LapSpy_ground_field.lap("ground_field:421")
	var from_side := Vector4(q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y)
	LapSpy_ground_field.lap("ground_field:422")
	var first: int = -1
	LapSpy_ground_field.lap("ground_field:423")
	var second: int = -1
	LapSpy_ground_field.lap("ground_field:424")
	var crossed: int = 0
	LapSpy_ground_field.lap("ground_field:425")
	for side: int in range(4):
		LapSpy_ground_field.lap("ground_field:426")
		if course[side] < 0.5:
			LapSpy_ground_field.lap("ground_field:427")
			continue
		LapSpy_ground_field.lap("ground_field:428")
		crossed += 1
		LapSpy_ground_field.lap("ground_field:429")
		if first < 0:
			LapSpy_ground_field.lap("ground_field:430")
			first = side
		elif second < 0:
			LapSpy_ground_field.lap("ground_field:432")
			second = side
		LapSpy_ground_field.lap("ground_field:433")
		if streams[side] > 0.5:
			LapSpy_ground_field.lap("ground_field:434")
			half_width = lerpf(stream_half_width(p, 2.0, shares[side]), half_width, smoothstep(0.0, COURSE_TAPER, from_side[side]))
		elif cell_kind(grounds, side_middle(side) / 8.0) == 5:
			LapSpy_ground_field.lap("ground_field:436")
			half_width = lerpf(MARSH_END, half_width, smoothstep(0.0, COURSE_TAPER, from_side[side]))
	LapSpy_ground_field.lap("ground_field:437")
	var reach: float = -100.0
	LapSpy_ground_field.lap("ground_field:438")
	if crossed == 2 and (second - first) % 2 == 1:
		LapSpy_ground_field.lap("ground_field:439")
		var turn: Vector2 = course_turn(q, p, first, second, streams[first] > 0.5, streams[second] > 0.5, origin)
		LapSpy_ground_field.lap("ground_field:440")
		reach = half_width + turn.y * (TURN_WIDEN if turn.x > 0.0 else -TURN_NARROW) - absf(turn.x)
	else:
		LapSpy_ground_field.lap("ground_field:442")
		for side: int in range(4):
			LapSpy_ground_field.lap("ground_field:443")
			if course[side] > 0.5:
				LapSpy_ground_field.lap("ground_field:444")
				reach = maxf(reach, half_width - course_arm(q, p, side, streams[side] > 0.5, origin))
		LapSpy_ground_field.lap("ground_field:445")
		if crossed == 1:
			LapSpy_ground_field.lap("ground_field:446")
			reach = maxf(reach, half_width + 1.0 - q.length())
	LapSpy_ground_field.lap("ground_field:447")
	return reach

## water_blend()'s `rapids`: how much of the water round the corner nearest `q` (bent as the land's blend is) is rapids,
## each cell of water weighed as land_blend() weighs the land; the room's own terrain where none is water.
static func water_rapids(grounds: PackedColorArray, q: Vector2, terrain: int) -> float:
	LapSpy_ground_field.lap("ground_field:452")
	var corner: Vector2 = ((q + Vector2(8.0, 8.0)) / 16.0 + Vector2(0.5, 0.5)).floor() * 16.0 - Vector2(8.0, 8.0)
	LapSpy_ground_field.lap("ground_field:453")
	var off: Vector2 = q - corner
	LapSpy_ground_field.lap("ground_field:454")
	const SOFT: float = 1.6
	LapSpy_ground_field.lap("ground_field:455")
	var reach: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	LapSpy_ground_field.lap("ground_field:456")
	var cells: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	LapSpy_ground_field.lap("ground_field:457")
	var nearest: float = 1e4
	LapSpy_ground_field.lap("ground_field:458")
	for k: int in range(4):
		LapSpy_ground_field.lap("ground_field:459")
		var side := Vector2(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0)
		LapSpy_ground_field.lap("ground_field:460")
		var cell: Vector2 = ((corner + side * 8.0 + Vector2(8.0, 8.0)) / 16.0).floor()
		LapSpy_ground_field.lap("ground_field:461")
		cells[k] = cell
		LapSpy_ground_field.lap("ground_field:462")
		if absf(cell.x) > 1.0 or absf(cell.y) > 1.0 or not water_kind(cell_kind(grounds, cell)):
			LapSpy_ground_field.lap("ground_field:463")
			continue
		LapSpy_ground_field.lap("ground_field:464")
		reach[k] = (-side * off).max(Vector2.ZERO).length()
		LapSpy_ground_field.lap("ground_field:465")
		nearest = minf(nearest, reach[k])
	LapSpy_ground_field.lap("ground_field:466")
	var rapids: float = 0.0
	LapSpy_ground_field.lap("ground_field:467")
	var total: float = 0.0
	LapSpy_ground_field.lap("ground_field:468")
	for k: int in range(4):
		LapSpy_ground_field.lap("ground_field:469")
		if reach[k] < 0.0:
			LapSpy_ground_field.lap("ground_field:470")
			continue
		LapSpy_ground_field.lap("ground_field:471")
		var w: float = 1.0 / (1.0 + pow((reach[k] - nearest) / SOFT, 4.0))
		LapSpy_ground_field.lap("ground_field:472")
		rapids += w if cell_kind(grounds, cells[k]) == 6 else 0.0
		LapSpy_ground_field.lap("ground_field:473")
		total += w
	LapSpy_ground_field.lap("ground_field:474")
	if total <= 0.0:
		LapSpy_ground_field.lap("ground_field:475")
		return 1.0 if terrain == 6 else 0.0
	LapSpy_ground_field.lap("ground_field:476")
	return rapids / total

static func water_kind(kind: int) -> bool:
	LapSpy_ground_field.lap("ground_field:479")
	return kind == 4 or kind == 6

## A cell of shallows carries a fifth of its marsh share over its terrain_type + 1 (GroundEdges.cell_grounds()).
static func marsh_of(a: float) -> float:
	LapSpy_ground_field.lap("ground_field:483")
	return clampf((a - 6.0) / 0.4, 0.0, 1.0)

## Whether a cell's ground is a stream's shallows (stream_ground()).
static func stream_ground(a: float) -> bool:
	LapSpy_ground_field.lap("ground_field:487")
	return a >= 0.5 and int(a + 0.5) - 1 == 5 and marsh_of(a) <= STREAM_SHARE

## stream_across(): the cell `c` across a side whose stream runs on into the room.
static func stream_across(c: Vector2, streams: Vector4) -> bool:
	LapSpy_ground_field.lap("ground_field:491")
	return (c == Vector2(-1.0, 0.0) and streams.x > 0.5) or (c == Vector2(0.0, -1.0) and streams.y > 0.5) \
		or (c == Vector2(1.0, 0.0) and streams.z > 0.5) or (c == Vector2(0.0, 1.0) and streams.w > 0.5)

## water_field_through(): how far `q` lies inside the water of the cells round the room, negative outside it.
static func water_field_through(grounds: PackedColorArray, q: Vector2, streams: Vector4) -> float:
	LapSpy_ground_field.lap("ground_field:496")
	var at: Vector2 = ((q + Vector2(8.0, 8.0)) / 16.0).floor().clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	LapSpy_ground_field.lap("ground_field:497")
	var here: int = cell_kind(grounds, at)
	LapSpy_ground_field.lap("ground_field:498")
	if here < 0:
		LapSpy_ground_field.lap("ground_field:499")
		here = cell_kind(grounds, Vector2.ZERO)
	LapSpy_ground_field.lap("ground_field:500")
	var inside: bool = water_kind(here) or stream_across(at, streams)
	LapSpy_ground_field.lap("ground_field:501")
	var best: float = 100.0
	LapSpy_ground_field.lap("ground_field:502")
	for k: int in range(9):
		LapSpy_ground_field.lap("ground_field:503")
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		LapSpy_ground_field.lap("ground_field:504")
		var kind: int = cell_kind(grounds, c)
		LapSpy_ground_field.lap("ground_field:505")
		if kind < 0 or (water_kind(kind) or stream_across(c, streams)) == inside:
			LapSpy_ground_field.lap("ground_field:506")
			continue
		LapSpy_ground_field.lap("ground_field:507")
		var d: Vector2 = (q - c * 16.0).abs() - Vector2(8.0, 8.0)
		LapSpy_ground_field.lap("ground_field:508")
		best = minf(best, d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0))
	LapSpy_ground_field.lap("ground_field:509")
	return best if inside else -best

## cell_spline(): the B-spline weights of the cells -1, 0, 1 at `u` and how they change, [weight, change].
static func cell_spline(u: float) -> Array[Vector3]:
	LapSpy_ground_field.lap("ground_field:513")
	var weight := Vector3.ZERO
	LapSpy_ground_field.lap("ground_field:514")
	var change := Vector3.ZERO
	LapSpy_ground_field.lap("ground_field:515")
	for k: int in range(3):
		LapSpy_ground_field.lap("ground_field:516")
		var t: float = u - float(k - 1)
		LapSpy_ground_field.lap("ground_field:517")
		var a: float = absf(t)
		LapSpy_ground_field.lap("ground_field:518")
		weight[k] = 0.75 - t * t if a < 0.5 else 0.5 * (1.5 - a) * (1.5 - a) if a < 1.5 else 0.0
		LapSpy_ground_field.lap("ground_field:519")
		change[k] = -2.0 * t if a < 0.5 else -signf(t) * (1.5 - a) if a < 1.5 else 0.0
	LapSpy_ground_field.lap("ground_field:520")
	return [weight, change]

## water_shore(): how far inside the smoothed water's line `q` lies.
static func water_shore(grounds: PackedColorArray, land_cells: int, q: Vector2, streams: Vector4) -> float:
	LapSpy_ground_field.lap("ground_field:524")
	var x: Array[Vector3] = cell_spline(q.x / 16.0)
	LapSpy_ground_field.lap("ground_field:525")
	var y: Array[Vector3] = cell_spline(q.y / 16.0)
	LapSpy_ground_field.lap("ground_field:526")
	var level: float = 0.0
	LapSpy_ground_field.lap("ground_field:527")
	var rise := Vector2.ZERO
	LapSpy_ground_field.lap("ground_field:528")
	for k: int in range(9):
		LapSpy_ground_field.lap("ground_field:529")
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		LapSpy_ground_field.lap("ground_field:530")
		var kind: int = cell_kind(grounds, c)
		LapSpy_ground_field.lap("ground_field:531")
		var natural: bool = (land_cells & (1 << k)) != 0
		LapSpy_ground_field.lap("ground_field:532")
		if not (k == 4 or (kind < 0 and not natural) or water_kind(kind) or stream_across(c, streams)):
			LapSpy_ground_field.lap("ground_field:533")
			continue
		LapSpy_ground_field.lap("ground_field:534")
		var i: int = k % 3
		LapSpy_ground_field.lap("ground_field:535")
		var j: int = k / 3
		LapSpy_ground_field.lap("ground_field:536")
		level += x[0][i] * y[0][j]
		LapSpy_ground_field.lap("ground_field:537")
		rise += Vector2(x[1][i] * y[0][j], x[0][i] * y[1][j])
	LapSpy_ground_field.lap("ground_field:538")
	return clampf((level - SHORE_LEVEL) / maxf(rise.length() / 16.0, 0.004), -8.0, 8.0)

static func smooth_min(a: float, b: float, k: float) -> float:
	LapSpy_ground_field.lap("ground_field:541")
	var h: float = clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	LapSpy_ground_field.lap("ground_field:542")
	return lerpf(b, a, h) - k * h * (1.0 - h)

static func smooth_max(a: float, b: float, k: float) -> float:
	LapSpy_ground_field.lap("ground_field:545")
	return -smooth_min(-a, -b, k)

## marsh_near(): how much of the land round `q` is a marsh.
static func marsh_near(grounds: PackedColorArray, q: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:549")
	var share: float = 0.0
	LapSpy_ground_field.lap("ground_field:550")
	var total: float = exp(-MARSH_FAR * 0.7)
	LapSpy_ground_field.lap("ground_field:551")
	for k: int in range(9):
		LapSpy_ground_field.lap("ground_field:552")
		var c := Vector2(float(k % 3) - 1.0, float(k / 3) - 1.0)
		LapSpy_ground_field.lap("ground_field:553")
		var kind: int = cell_kind(grounds, c)
		LapSpy_ground_field.lap("ground_field:554")
		if kind < 0 or water_kind(kind):
			LapSpy_ground_field.lap("ground_field:555")
			continue
		LapSpy_ground_field.lap("ground_field:556")
		var d: Vector2 = (q - c * 16.0).abs() - Vector2(8.0, 8.0)
		LapSpy_ground_field.lap("ground_field:557")
		var w: float = exp(-d.max(Vector2.ZERO).length() * 0.7)
		LapSpy_ground_field.lap("ground_field:558")
		share += w if kind == 5 and not stream_ground(grounds[k].a) else 0.0
		LapSpy_ground_field.lap("ground_field:559")
		total += w
	LapSpy_ground_field.lap("ground_field:560")
	return share / total if total > 0.0 else 0.0

## ground_warp(): the grounds' lines' bend at the map's point (road_noise() is ReliefMaths.edge_noise()).
static func ground_warp(p: Vector2) -> Vector2:
	LapSpy_ground_field.lap("ground_field:564")
	return (Vector2(ReliefMaths.edge_noise(p * 0.07 + Vector2(3.1, 7.7)), ReliefMaths.edge_noise(p * 0.07 + Vector2(11.3, 1.9))) - Vector2(0.5, 0.5)) * 5.0 \
		+ (Vector2(ReliefMaths.edge_noise(p * 0.23 + Vector2(5.2, 0.4)), ReliefMaths.edge_noise(p * 0.23 + Vector2(17.8, 9.6))) - Vector2(0.5, 0.5)) * 5.0 \
		+ (Vector2(ReliefMaths.edge_noise(p * 0.8 + Vector2(1.7, 4.4)), ReliefMaths.edge_noise(p * 0.8 + Vector2(8.3, 2.6))) - Vector2(0.5, 0.5)) * 1.6

## footprint_reach() (edge_wander.gdshaderinc).
static func footprint_reach(p: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:570")
	return ReliefMaths.edge_reach(p) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, ReliefMaths.edge_noise(p * 0.025 + Vector2(-31.0, 11.0)))

## land_past(): how far along the side `side` the point lies past the nearest stretch of it the land lies across.
static func land_past(inputs: Dictionary, side: int, local: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:574")
	if not bool(inputs.get("land_spanned", false)):
		LapSpy_ground_field.lap("ground_field:575")
		return 0.0
	LapSpy_ground_field.lap("ground_field:576")
	var all: Variant = inputs.get("land_spans", [])
	LapSpy_ground_field.lap("ground_field:577")
	var count: int = (all as Array).size() if all is Array else (all as PackedVector4Array).size() if all is PackedVector4Array else 0
	LapSpy_ground_field.lap("ground_field:578")
	if side >= count:
		LapSpy_ground_field.lap("ground_field:579")
		return 0.0
	LapSpy_ground_field.lap("ground_field:580")
	var spans: Vector4 = all[side]
	LapSpy_ground_field.lap("ground_field:581")
	var scale: Vector2 = inputs.get("room_scale", Vector2.ONE)
	LapSpy_ground_field.lap("ground_field:582")
	var along: float = local.y if side % 2 == 0 else local.x
	LapSpy_ground_field.lap("ground_field:583")
	var past: float = 1e4
	LapSpy_ground_field.lap("ground_field:584")
	if spans.x <= spans.y:
		LapSpy_ground_field.lap("ground_field:585")
		past = minf(past, maxf(maxf(spans.x - along, along - spans.y), 0.0))
	LapSpy_ground_field.lap("ground_field:586")
	if spans.z <= spans.w:
		LapSpy_ground_field.lap("ground_field:587")
		past = minf(past, maxf(maxf(spans.z - along, along - spans.w), 0.0))
	LapSpy_ground_field.lap("ground_field:588")
	return past * (scale.y if side % 2 == 0 else scale.x)

## course_off() and stream_margin(): how far inside a stream's channel from the side `side` the point `at` lies.
static func course_off(at: Vector2, p: Vector2, side: int, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:592")
	var end_point: Vector2 = side_middle(side)
	LapSpy_ground_field.lap("ground_field:593")
	var t: float = clampf(at.dot(end_point) / 64.0, 0.0, 2.0)
	LapSpy_ground_field.lap("ground_field:594")
	var perp := Vector2(-end_point.y, end_point.x) / 8.0
	LapSpy_ground_field.lap("ground_field:595")
	var bend: float = course_bend(p, side, origin) * sin(t * 3.14159)
	LapSpy_ground_field.lap("ground_field:596")
	return (at - end_point * t - perp * bend).length()

static func stream_margin(at: Vector2, p: Vector2, side: int, kind: float, share: float, origin: Vector2) -> float:
	LapSpy_ground_field.lap("ground_field:599")
	var t: float = clampf(at.dot(side_middle(side)) / 64.0, 0.0, 2.0)
	LapSpy_ground_field.lap("ground_field:600")
	var half_width: float = stream_half_width(p, kind, share)
	LapSpy_ground_field.lap("ground_field:601")
	var past: float = maxf(t - 1.0, 0.0) * 8.0 if kind > 1.5 else 0.0
	LapSpy_ground_field.lap("ground_field:602")
	half_width += past * past * STREAM_SPREAD * (0.8 + noise(p * 0.21 + Vector2(9.0, 9.0)) * 0.4)
	LapSpy_ground_field.lap("ground_field:603")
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
	LapSpy_ground_field.lap("ground_field:617")
	return shaped.version() if shaped != null else 0

func level_candidates(point: Vector3) -> Array:
	LapSpy_ground_field.lap("ground_field:620")
	var version: int = shaped_version()
	LapSpy_ground_field.lap("ground_field:621")
	if version != _level_version or views.size() != _level_count:
		LapSpy_ground_field.lap("ground_field:622")
		_level_version = version
		LapSpy_ground_field.lap("ground_field:623")
		_level_count = views.size()
		LapSpy_ground_field.lap("ground_field:624")
		_level_cells = {}
		LapSpy_ground_field.lap("ground_field:625")
		for id: Variant in views:
			LapSpy_ground_field.lap("ground_field:626")
			var held: Variant = views[id]
			LapSpy_ground_field.lap("ground_field:627")
			if not is_instance_valid(held) or not (held is Node3D) or not (held as Node3D).is_inside_tree():
				# Not placed yet: indexed once it is, at the next count's change; looked at in every cell meanwhile.
				LapSpy_ground_field.lap("ground_field:629")
				if is_instance_valid(held):
					LapSpy_ground_field.lap("ground_field:630")
					if not _level_cells.has("loose"):
						LapSpy_ground_field.lap("ground_field:631")
						_level_cells["loose"] = []
					LapSpy_ground_field.lap("ground_field:632")
					(_level_cells["loose"] as Array).append(held)
				LapSpy_ground_field.lap("ground_field:633")
				continue
			LapSpy_ground_field.lap("ground_field:634")
			var view: Node3D = held
			LapSpy_ground_field.lap("ground_field:635")
			var low := Vector2(INF, INF)
			LapSpy_ground_field.lap("ground_field:636")
			var high := Vector2(-INF, -INF)
			LapSpy_ground_field.lap("ground_field:637")
			for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8), Vector3(-8, 0, 8)]:
				LapSpy_ground_field.lap("ground_field:638")
				var room := view as MapRoomView
				LapSpy_ground_field.lap("ground_field:639")
				var world: Vector3 = view.global_transform * (room.roof_walk.reach(corner) if room != null and room.roof_walk != null else corner)
				LapSpy_ground_field.lap("ground_field:640")
				low = Vector2(minf(low.x, world.x), minf(low.y, world.z))
				LapSpy_ground_field.lap("ground_field:641")
				high = Vector2(maxf(high.x, world.x), maxf(high.y, world.z))
			LapSpy_ground_field.lap("ground_field:642")
			for cx: int in range(floori((low.x - 0.05) / LEVEL_CELL), floori((high.x + 0.05) / LEVEL_CELL) + 1):
				LapSpy_ground_field.lap("ground_field:643")
				for cz: int in range(floori((low.y - 0.05) / LEVEL_CELL), floori((high.y + 0.05) / LEVEL_CELL) + 1):
					LapSpy_ground_field.lap("ground_field:644")
					var key := Vector2i(cx, cz)
					LapSpy_ground_field.lap("ground_field:645")
					if not _level_cells.has(key):
						LapSpy_ground_field.lap("ground_field:646")
						_level_cells[key] = []
					LapSpy_ground_field.lap("ground_field:647")
					(_level_cells[key] as Array).append(view)
	LapSpy_ground_field.lap("ground_field:648")
	var found: Array = _level_cells.get(Vector2i(floori(point.x / LEVEL_CELL), floori(point.z / LEVEL_CELL)), [])
	LapSpy_ground_field.lap("ground_field:649")
	if _level_cells.has("loose"):
		LapSpy_ground_field.lap("ground_field:650")
		found = found + (_level_cells["loose"] as Array)
	LapSpy_ground_field.lap("ground_field:651")
	return found

## The built room of `views` whose square holds `point` and whose floor is nearest its height, for rooms MapTerrain's
## index of shaped rooms leaves out; null for none within half a storey.
func level_room(point: Vector3) -> MapRoomView:
	LapSpy_ground_field.lap("ground_field:656")
	var best: MapRoomView = null
	LapSpy_ground_field.lap("ground_field:657")
	var nearest: float = Grid.LEVEL_HEIGHT * 0.5 + 0.5
	LapSpy_ground_field.lap("ground_field:658")
	for held: Variant in level_candidates(point):
		# A view freed while it is still listed (a window swapping its rooms between frames, town_edges.gd's count of
		# 2026-10-04) cannot even be cast: test it before the cast.
		LapSpy_ground_field.lap("ground_field:661")
		if not is_instance_valid(held):
			LapSpy_ground_field.lap("ground_field:662")
			continue
		LapSpy_ground_field.lap("ground_field:663")
		var view: MapRoomView = held as MapRoomView
		LapSpy_ground_field.lap("ground_field:664")
		if view == null or not view.is_inside_tree() or not view.is_visible_in_tree():
			LapSpy_ground_field.lap("ground_field:665")
			continue
		LapSpy_ground_field.lap("ground_field:666")
		var local: Vector3 = view.global_transform.affine_inverse() * point
		LapSpy_ground_field.lap("ground_field:667")
		if not (view.roof_walk.holds(local) if view.roof_walk != null else maxf(absf(local.x), absf(local.z)) <= Grid.SIZE * 0.5):
			LapSpy_ground_field.lap("ground_field:668")
			continue
		LapSpy_ground_field.lap("ground_field:669")
		var off: float = absf(view.global_position.y + floor_offset(view) - point.y)
		# A room the land holds is found from near its drawn ground too (surface() stands it there): a closed side drawn
		# as a bank 3.4 over the river's level (Bend in the River, 7721) was more than half a storey off the level, and a
		# figure standing on it found no room and swam on the bank's top.
		LapSpy_ground_field.lap("ground_field:673")
		if (view.roof_walk != null or view.surfaced or CaveRoomField.of(view) != null) and not view.bridge:
			LapSpy_ground_field.lap("ground_field:674")
			off = minf(off, absf(view.global_position.y + DrawnGround.in_room(view, view.to_local(point)) - point.y))
		LapSpy_ground_field.lap("ground_field:675")
		if view.bridge and view.has_meta(DrawnGround.DECK_ARCH):
			# An arched deck (BridgeArch) is stood on anywhere from its level up to the arch there.
			LapSpy_ground_field.lap("ground_field:677")
			var lift: float = DrawnGround.deck_lift(view, point)
			LapSpy_ground_field.lap("ground_field:678")
			off = maxf(0.0, maxf(view.global_position.y - point.y, point.y - view.global_position.y - lift))
		LapSpy_ground_field.lap("ground_field:679")
		if off < nearest:
			LapSpy_ground_field.lap("ground_field:680")
			nearest = off
			LapSpy_ground_field.lap("ground_field:681")
			best = view
	LapSpy_ground_field.lap("ground_field:682")
	return best

static func floor_offset(view: Node3D) -> float:
	LapSpy_ground_field.lap("ground_field:685")
	if view is MapRoomView and (view as MapRoomView).bridge:
		LapSpy_ground_field.lap("ground_field:686")
		return 0.0
	LapSpy_ground_field.lap("ground_field:687")
	var held: MapRoomView = view as MapRoomView
	LapSpy_ground_field.lap("ground_field:688")
	return held.floor_transform.origin.y if held != null and held.floor_laid else 0.0
