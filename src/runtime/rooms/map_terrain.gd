class_name MapTerrain
extends RefCounted

const GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain.gdshader")
## The same floor for a room with a cliff side (lay_floor()): terrain_body.gdshaderinc with CLIFF defined, the cliff's
## cut and its two bands. Every other floor is drawn with GROUND_SHADER, which compiles none of it (round 10).
const CLIFF_GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain_cliff.gdshader")
## The floor of a room of land, terrain_type 0 to 3 (lay_floor()): GROUND_SHADER without a river's or shallows' own water,
## half its instructions and none of its register spills on an Intel GPU, the same picture (TODO P.16).
const LAND_GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain_land.gdshader")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
## How much of the height a raised room stands at, beside its hills, shades its ground as a top:
## enough that a scarp's edge reads a shade drier than its foot from above, and no more.
const LIFT_SHADE: float = 0.35
const STYLE_IDS: Dictionary = {"trail": 0.0, "dirt": 1.0, "gravel": 2.0, "paved": 3.0}

static func build(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, tint: Color, overlay: MapOverlay = null) -> void:
	# A mild miniature's ground keeps the land's scale (ReliefScale): GroundHeight.in_room() and the roads' record read it so.
	var relief_scale: float = ReliefScale.of(catalogue.layout, room.id)
	room.ground_facts.relief_scale = relief_scale if relief_scale < 1.0 else 1.0
	if room.bridge:
		# The room is the bridge. Under the deck lies what it crosses: the water of the rooms
		# beside it, molten rock where the words say so (the water look, run red), or, where
		# there is neither, a drop into shadow. Nothing else grows here.
		if MapPresentation.over_lava(catalogue, room.id):
			lay_floor(room, catalogue, Color(0.72, 0.24, 0.07), GroundEdges.TYPES["WATER"], -2.5, false)
			return
		# The river's room under the deck (place_under_bridges()) or a room of water under a stacked waterfront (110713 over 110704, FIX.596) is its water.
		if not LayoutLand.river_under(catalogue.layout, room.id).is_empty() or (not room.deck_front.is_empty() and RectIndex.below(catalogue.layout,
				room.id).any(func(under: Variant) -> bool: return catalogue.field(str(under), "terrain", "") in Vocab.terrain("water_and_under"))):
			return
		# Where the surface owns the deck's cell (GroundHeight.land_under_deck(), root B): the land runs on under the deck -- the river's
		# bed, a gorge -- and the reaches draw the water; the bridge lays no floor, no sheet and no drop into shadow of its own.
		if catalogue.layout.ground != null and catalogue.layout.ground.land_under_deck(room.id):
			return
		var water: bool = MapPresentation.over_water(catalogue, room.id) or not room.deck_front.is_empty()
		# A deck stood at its banks over its own water (MapLayout.set_decks()) lays that water at its level, the
		# land at its cell, however far under the deck.
		var level: float = catalogue.layout.deck_water(room.id)
		if not is_nan(level):
			water = true
		# Any other bridge over water lays it at the level of the water beside it, and never less than BRIDGE_SHEET under
		# the deck. At BRIDGE_SHEET under the deck always, the water under 13 of the 20 such bridges on adra.xml stood more
		# than 0.3 off the water beside it, and under the bridge in 8088 10.4 over it.
		var deck_floor: float = catalogue.layout.ground.room_floor(room.id)
		var beside: float = water_beside(catalogue, room.id)
		var drop: float = -4.5
		if not is_nan(level):
			drop = level - deck_floor
		elif not room.deck_front.is_empty():
			drop = waterfront_drop(catalogue, room.id, overlay)
		elif water:
			drop = minf(beside - deck_floor, -BRIDGE_SHEET) if not is_nan(beside) else -BRIDGE_SHEET
		# Under a bridge an UNDER path runs under (LayoutLand.waters_under(), docs/current/ground-and-ways.md, "Trodden paths"): the river's
		# channel runs on from the water either side, its nine grounds and course as a room of the river would lay them,
		# at the river's level, with the deck's roads kept off the water. The square sheet below was a straight edge.
		var waters: Array = LayoutLand.waters_under(catalogue.layout, room.id) if water and overlay != null else []
		if not waters.is_empty():
			var grounds := PackedColorArray()
			for south: int in range(-1, 2):
				for east: int in range(-1, 2):
					var ground: Array = GroundEdges.blend_ground(catalogue, overlay,
						str(waters[0]) if east == 0 and south == 0 else GroundEdges.cell_room(catalogue.layout, room.id, east, south))
					var colour: Color = ground[1] if not ground.is_empty() else Color(0.0, 0.0, 0.0, 0.0)
					grounds.append(Color(0.0, 0.0, 0.0, 0.0) if ground.is_empty() \
						else Color(colour.r, colour.g, colour.b, float(int(ground[0]) + 1) + float(ground[2]) * 0.4))
			var course := Vector4.ZERO
			for side: int in range(4):
				var other: String = GroundEdges.cell_room(catalogue.layout, room.id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
				if other in waters:
					course[side] = 1.0 if not course_wet(catalogue, overlay, other).is_empty() else 2.0
			room.ground_across = grounds
			room.set_meta("course", course)
			var roads: Dictionary = room.road_data
			room.road_data = {}
			lay_floor(room, catalogue, GroundEdges.ground_colour(catalogue, overlay, str(waters[0])), GroundEdges.TYPES["WATER"], 0.0, true)
			room.road_data = roads
			var laid: Node = RoomGroundFrame.ground_node(room)
			(laid.get_child(laid.get_child_count() - 1) as Node3D).position.y += drop
			return
		# A waterfront's deck stands over the water's own colour, not its street's paving tinted as water.
		var under: Color = DECK_WATER if not room.deck_front.is_empty() else tint
		lay_floor(room, catalogue, under if water else tint.darkened(0.45),
			GroundEdges.TYPES["WATER"] if water else GroundEdges.TYPES.get(room.terrain, 2), drop, false)
		return
	# A miniature's floors are level (docs/current/map-layout.md, "Drawing a space"). Hills are
	# ground under the sky; a raised room's ground is shaped indoors and under rock as well, where a
	# ramp runs up to a cave's upper room (MapElevation).
	if not room.miniature:
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, room.id, not room.indoor)
		# In steep country its edge eases down to the land (TerrainFacts.land_edge(), TODO R.2 L4-A): a room with no
		# hills is shaped for it.
		var edge: PackedFloat32Array = PackedFloat32Array() if room.indoor else TerrainFacts.land_edge(catalogue, room.id)
		if not edge.is_empty():
			room.ground_facts.land_edge = edge
			if relief.is_empty():
				relief = TerrainFacts.flat_relief(catalogue, room.id)
		else:
			room.ground_facts.land_edge = PackedFloat32Array()
		if not relief.is_empty():
			room.ground_facts.relief = relief
			if room.ground_facts.shaped != null:
				(room.ground_facts.shaped as ShapedRooms).add(room)
		register_deck(room, catalogue)
	var by_rect: Dictionary = GroundEdges.ground_rects(catalogue, overlay, room.id)
	if not by_rect.is_empty():
		room.set_meta("ground_rects", by_rect)
	# On a river's course its water is a channel through the cell (course_sides()), which lay_floor() gives the shader.
	if GroundEdges.ground_type(catalogue, room.id) in GroundEdges.WATER_TYPES and overlay != null and not room.ground_across.is_empty():
		room.set_meta("course", course_sides(catalogue, overlay, room.id))
	else:
		room.remove_meta("course")
	# A pool of one room, or a creek's short run through it (WaterRooms.floor_pool()), which lay_floor() gives the shader too.
	var pool: Vector4 = WaterRooms.floor_pool(catalogue, overlay, room.id, room.ground_across)
	if pool != Vector4.ZERO:
		room.set_meta("pool", pool)
	else:
		room.remove_meta("pool")
	# A room built in steps (RoomPlans) leaves its shaped floor's arrays to a worker: lay_floor() is handed its plans, and
	# relief_mesh() defers into them (ARCH.27; it was Engine's meta, set round this one call).
	var plans: RoomPlans = room.plans if room.plans != null and room.plans.deferring else null
	lay_floor(room, catalogue, tint, GroundEdges.ground_type(catalogue, room.id), 0.0, true, plans)
	# A miniature's rooms under water have it too, at the miniature's scale (the Rushing Torrent was a square of green silt).
	if room.terrain == "UNDERWATER":
		build_water_over(room, catalogue)
	if not ZoneDressing.dressed(room.id): return   # a bare play zone: the place's model is the room (FEAT.268)
	if CaveRule.applies_to(room.terrain) and CaveRule.available(room.masonry):
		FrameBudget.begin(&"room.dressing", room.id)
		var cave_bytes: int = GpuReadback.gpu_bytes()
		TerrainDressing.build_cave_details(room, catalogue)
		GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - cave_bytes)
		FrameBudget.end(&"room.dressing")
		return
	if room.indoor: return
	# A room up a tree (MapRoomView.stands_aloft()) stands on its deck among the tree's boughs
	# (MapRoomView.build_tree()): nothing grows on the planks.
	if room.has_meta("aloft"): return
	# A room raised up into a tree (MapElevation) is its canopy: undergrowth and leaves, and no trees
	# standing on top of it.
	if catalogue.layout.ground.raise_of(room.id) > MapElevation.SAME \
			and str(catalogue.layout.elevation_record(room.id).get("kind", "")) == "tree":
		room.set_meta("canopy", true)
	# Named in the long-frame log (fill-stalls, 2026-10-11): the trees, undergrowth and stones of the room.
	FrameBudget.begin(&"room.dressing", room.id)
	var bytes: int = GpuReadback.gpu_bytes()
	var copies: int = int(GpuReadback.count()["copies"]) if GpuReadback.logging() else 0
	var began: int = Time.get_ticks_usec()
	TerrainDressing.build_details(room, catalogue, patch, overlay)
	GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - bytes)
	# INDEMMA_READBACK_LOG=1: each room's dressing, its time, the GPU memory it made and the meshes it copied.
	if GpuReadback.logging():
		print("DRESS room=%s frame=%d ms=%.1f gpu_new_mb=%.1f copies=%d" % [room.id, Engine.get_process_frames(),
			(Time.get_ticks_usec() - began) / 1000.0, (GpuReadback.gpu_bytes() - bytes) / 1048576.0, int(GpuReadback.count()["copies"]) - copies])
	FrameBudget.end(&"room.dressing")

## How far under a waterfront's deck its water lies (TODO FIX.73, build()): in the world the water beside it as a
## bridge's (never less than BRIDGE_SHEET under the deck). In an instance's frame the frame's own sea, the level the
## instance's surround lays its sea at (SeaLevel.sea_level(), with `overlay`, which knows the frame's waterfronts),
## never less than BRIDGE_SHEET under the deck; WATERFRONT_DROP under the deck where neither is known (no sea in the
## frame, or no overlay given), which is the drop of an instance's sea under its waterfronts (SeaLevel.SEA_DROP).
const WATERFRONT_DROP: float = SeaLevel.SEA_DROP
## The colour of the water under a waterfront's deck: open water's ground colour (MapRoomView's WATER).
const DECK_WATER: Color = Color("425154")

static func waterfront_drop(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		var beside: float = water_beside(catalogue, id)
		if not is_nan(beside):
			return minf(beside - layout.ground.room_floor(id), -BRIDGE_SHEET)
		return -WATERFRONT_DROP
	var level: float = SeaLevel.of_room(catalogue, id, overlay)
	if not is_nan(level):
		return minf(level - SeaLevel.floor_in_frame(layout, id, frame), -BRIDGE_SHEET)
	return -WATERFRONT_DROP

## How far under a bridge's deck at the least the water it crosses is laid, where the water beside it lies higher or there
## is none to read (build()).
const BRIDGE_SHEET: float = 0.6

## The level of the water beside a room, for the water laid under a bridge (build()): the mean of the floors of the rooms
## of open water or shallows across its sides, the first of each side; NAN where there is none.
static func water_beside(catalogue: MapCatalogue, id: String) -> float:
	var layout: MapLayout = catalogue.layout
	var total: float = 0.0
	var count: int = 0
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			if catalogue.field(other, "terrain", "") in Vocab.terrain("water"):
				total += layout.ground.room_floor(other)
				count += 1
				break
	return total / count if count > 0 else NAN

## The shader's land_spans (terrain.gdshader): for each side two stretches of land_spans(), (from, to, from, to), an
## empty one as (1, -1); a third or more on one side is left straight.
static func span_vectors(spans: Array) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for side: int in range(4):
		var here: Array = spans[side]
		var first: Vector2 = here[0] if here.size() > 0 else Vector2(1.0, -1.0)
		var second: Vector2 = here[1] if here.size() > 1 else Vector2(1.0, -1.0)
		result.append(Vector4(first.x, first.y, second.x, second.y))
	return result

## Where a room's road the way `side` leaves it (lay_floor()): "offset", from the side's middle in the world's
## units as terrain.gdshader's road_offsets reads it (x for a north or south side, z, south, for a west or east
## one); "partner", the room beside it the way crosses into (MapRoomView.way_partner()), "" for none; "room",
## how wide the road may be where it leaves, in cells: the stretch the two share (MapLayout.crossing_width()),
## INF with nobody across. `facts`, where given, is the side's RoomFacts.side_facts(), which the room being built
## worked out once.
static func road_leaves(catalogue: MapCatalogue, room_id: String, side: int, facts: Dictionary = {}) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var dims: Vector2 = layout.dims_of(room_id)
	var partner: String
	var toward: Vector3
	var lists: Array = []
	if not facts.is_empty():
		partner = facts["partner"]
		toward = facts["toward"]
		lists = facts["lists"]
	else:
		var targets: Array = (catalogue.exits_of(room_id).get(MapPresentation.SIDES[side], {}) as Dictionary).get("outgoing", [])
		partner = RoomFacts.way_partner(catalogue, room_id, side, targets)
		toward = MapRoomView.toward_way(layout, room_id, side, targets, partner)
	return {"offset": toward.z * dims.y if side % 2 == 0 else toward.x * dims.x, "partner": partner,
		"room": INF if partner.is_empty() else RectIndex.crossing_width(layout, room_id, partner, lists)}

## The point, in cells of the room's frame (x east, y north), where a road leaving `side` with `offset` (road_leaves(),
## the shader's road_offsets) ends at the room's side.
static func road_end(layout: MapLayout, room_id: String, side: int, offset: float) -> Vector2:
	var rect: Rect2 = layout.rect_of(room_id)
	var centre: Vector2 = rect.get_center()
	match side:
		0:
			return Vector2(rect.position.x, centre.y - offset / Grid.SIZE)
		1:
			return Vector2(centre.x + offset / Grid.SIZE, rect.end.y)
		2:
			return Vector2(rect.end.x, centre.y - offset / Grid.SIZE)
	return Vector2(centre.x + offset / Grid.SIZE, rect.position.y)

## Where the middle of a road leaving a room `offset` off its side's middle runs, across the room's axis from its
## middle line, at `along` from the room's middle towards that side (world units): terrain.gdshader draws the road
## round this line, which leaves the side square to it at the crossing, `reach` from the middle, runs straight for
## half the road's `width`, and eases over to the middle line by the room's middle (a smoothstep). It turned in
## square along the middle line, "a sharp square notch".
static func road_bend(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = clampf(along / bend, 0.0, 1.0)
	return offset * t * t * (3.0 - 2.0 * t)

## How steeply road_bend() runs across the room's axis at `along`: its slope, 0 at the middle and from the end of the
## bend to the side.
static func road_bend_slope(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = along / bend
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return offset * 6.0 * t * (1.0 - t) / bend

# --- The roads' lines (road_line.gdshaderinc), without their meander -------------------------------------------
# What the floor's shader draws a room's roads round, for what is planted clear of them (fits_road()) and for the
# tests (tests/roads_smoke.gd): the same parts and the same curves, in the room's own units from its middle, x east
# and y south (the floor's `real`). The shader wanders off these lines by at most road_amplitude() and breathes by
# ROAD_BREATH, which is what fits_road() leaves room for.

## The radius a road turns round from one side to the next, a footpath's, and how much a road's width breathes
## either way (road_line.gdshaderinc's ROAD_LINE_CORNER, ROAD_LINE_TRAIL_CORNER, ROAD_LINE_BREATH).
const ROAD_CORNER: float = 4.0
const TRAIL_CORNER: float = 3.0
const ROAD_BREATH: float = 0.12
## How much ground a thing planted leaves between its footprint and the furthest a road's edge can reach.
const ROAD_CLEAR: float = 0.5

## How far a tree's trunk stands at least from a road's edge, as the road runs before its meander (fits()): a tree grows
## at the verge of a woodland track and its crown leans over it, where a bush or a stone would stand on the road.
const TRUNK_CLEAR: float = 0.25

## How far a road of `style` (STYLE_IDS) meanders off its line at most (road_line_amplitude()).
static func road_amplitude(style: float) -> float:
	return 0.0 if style > 2.5 else 0.8 if style > 1.5 else 1.1 if style > 0.5 else 0.6

## The parts the floor draws a room's roads as, by which sides -- west, north, east, south -- have one (`widths`
## non-zero): {"kind": "through", "sides": [low, high]} for a road on through the room from a side to the opposite
## one, one line from crossing to crossing; {"kind": "corner", "sides": [west or east, north or south]} for a road
## turning from one side to the next where those are the room's only two; {"kind": "arm", "sides": [k], "capped"} for
## a road ending in the room ("capped" false: at its middle) or meeting a road through it ("capped" true).
static func road_parts(widths: Vector4) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var has: Array[bool] = [widths.x > 0.0, widths.y > 0.0, widths.z > 0.0, widths.w > 0.0]
	var west_east: bool = has[0] and has[2]
	var north_south: bool = has[1] and has[3]
	if west_east:
		parts.append({"kind": "through", "sides": [0, 2]})
	if north_south:
		parts.append({"kind": "through", "sides": [1, 3]})
	if has.count(true) == 2 and not west_east and not north_south:
		parts.append({"kind": "corner", "sides": [0 if has[0] else 2, 1 if has[1] else 3]})
		return parts
	for k: int in range(4):
		if not has[k] or (k % 2 == 0 and west_east) or (k % 2 == 1 and north_south):
			continue
		parts.append({"kind": "arm", "sides": [k], "capped": north_south if k % 2 == 0 else west_east})
	return parts

## A corner's frame (road_parts()): the room turned so that its two sides are the west and the north -- "turn", what
## a point is multiplied by, either way --, where the two roads' lines would meet ("corner"), the radius the road
## turns round there and the middle of that circle ("hub"), all in the turned frame.
static func road_corner(part: Dictionary, styles: Vector4, offsets: Vector4, reach: Vector2) -> Dictionary:
	var h: int = part["sides"][0]
	var v: int = part["sides"][1]
	var turn := Vector2(1.0 if h == 0 else -1.0, 1.0 if v == 1 else -1.0)
	var corner := Vector2(offsets[v], offsets[h]) * turn
	var radius: float = TRAIL_CORNER if styles[h] < 0.5 and styles[v] < 0.5 else ROAD_CORNER
	radius = clampf(minf(corner.x + reach.x, corner.y + reach.y) - 1.0, 0.0, radius)
	return {"turn": turn, "corner": corner, "radius": radius, "hub": corner - Vector2(radius, radius)}

## The middle line of one part of a room's roads (road_parts()) before its meander, as points `step` units apart
## along it, x east and y south from the room's middle: from the crossing of its first side on -- to the crossing of
## the opposite side for a road through, round the corner to the crossing of the other side for a corner, to the
## room's middle for an arm. `widths`, `styles` and `offsets` as the floor has them (lay_floor()), `reach` how far the
## room's sides are from its middle. The shader draws the same lines (road_line.gdshaderinc).
static func road_line(part: Dictionary, widths: Vector4, styles: Vector4, offsets: Vector4, reach: Vector2,
		step: float = 0.05) -> PackedVector2Array:
	var points := PackedVector2Array()
	var sides: Array = part["sides"]
	match str(part["kind"]):
		"through":
			var low: int = sides[0]
			var high: int = sides[1]
			var span: float = reach.x if low == 0 else reach.y
			var count: int = ceili(span * 2.0 / step)
			for n: int in range(count + 1):
				var u: float = -span + span * 2.0 * n / count
				var across: float = road_bend(offsets[low], span, widths[low], -u) if u < 0.0 \
					else road_bend(offsets[high], span, widths[high], u)
				points.append(Vector2(u, across) if low == 0 else Vector2(across, u))
		"corner":
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			var turn: Vector2 = frame["turn"]
			var corner: Vector2 = frame["corner"]
			var hub: Vector2 = frame["hub"]
			var radius: float = frame["radius"]
			var turned := PackedVector2Array()
			var x: float = -reach.x
			while x < hub.x - step * 0.5:
				turned.append(Vector2(x, corner.y))
				x += step
			var sweep: int = maxi(1, ceili(radius * PI * 0.5 / step))
			for n: int in range(sweep + 1):
				var angle: float = PI * 0.5 * (1.0 - float(n) / sweep)
				turned.append(hub + Vector2(cos(angle), sin(angle)) * radius)
			var y: float = hub.y - step
			while y > -reach.y + step * 0.5:
				turned.append(Vector2(corner.x, y))
				y -= step
			turned.append(Vector2(corner.x, -reach.y))
			for point: Vector2 in turned:
				points.append(point * turn)
		_:
			var k: int = sides[0]
			var span: float = reach.x if k % 2 == 0 else reach.y
			var toward: float = -1.0 if k < 2 else 1.0
			var count: int = ceili(span / step)
			for n: int in range(count + 1):
				var u: float = span - span * n / count
				var across: float = road_bend(offsets[k], span, widths[k], u)
				points.append(Vector2(u * toward, across) if k % 2 == 0 else Vector2(across, u * toward))
	return points

## How far `point` (x east, y south from the room's middle, in its own units) lies from one part's middle line before
## its meander (road_line()), worked out directly rather than from the points.
static func road_distance(part: Dictionary, point: Vector2, widths: Vector4, styles: Vector4, offsets: Vector4,
		reach: Vector2) -> float:
	var sides: Array = part["sides"]
	match str(part["kind"]):
		"through":
			var low: int = sides[0]
			var high: int = sides[1]
			var span: float = reach.x if low == 0 else reach.y
			var u: float = clampf(point.x if low == 0 else point.y, -span, span)
			var v: float = point.y if low == 0 else point.x
			var side: int = low if u < 0.0 else high
			var line: float = road_bend(offsets[side], span, widths[side], absf(u))
			var slope: float = road_bend_slope(offsets[side], span, widths[side], absf(u))
			return absf(v - line) / sqrt(1.0 + slope * slope)
		"corner":
			var frame: Dictionary = road_corner(part, styles, offsets, reach)
			var at: Vector2 = point * (frame["turn"] as Vector2)
			var corner: Vector2 = frame["corner"]
			var hub: Vector2 = frame["hub"]
			if at.x > hub.x and at.y > hub.y:
				return absf(at.distance_to(hub) - float(frame["radius"]))
			if at.x <= hub.x and at.y <= hub.y:
				return minf(absf(at.y - corner.y), absf(at.x - corner.x))
			return absf(at.y - corner.y) if at.x <= hub.x else absf(at.x - corner.x)
	var k: int = sides[0]
	var span: float = reach.x if k % 2 == 0 else reach.y
	var u: float = minf((point.x if k % 2 == 0 else point.y) * (-1.0 if k < 2 else 1.0), span)
	var v: float = point.y if k % 2 == 0 else point.x
	if u < 0.0:
		return Vector2(u, v).length()
	var slope: float = road_bend_slope(offsets[k], span, widths[k], u)
	return absf(v - road_bend(offsets[k], span, widths[k], u)) / sqrt(1.0 + slope * slope)

## What lay_floor() keeps on a room of its roads for fits_road(): {"parts", "widths", "edges", "styles", "offsets",
## "reach" (how far its sides are from its middle, in its own units), "scale" (its size in cells, which its things'
## places are multiplied by to reach its own units)}; {} without roads.
static func road_record(widths: Vector4, edges: Vector4, styles: Vector4, offsets: Vector4, dims: Vector2) -> Dictionary:
	if widths == Vector4.ZERO:
		return {}
	return {"parts": road_parts(widths), "widths": widths, "edges": edges, "styles": styles, "offsets": offsets,
		"reach": dims * Grid.SIZE * 0.5, "scale": dims}

## Whether something planted at `point` in a room (its own frame, x east and z south), reaching `radius` round it,
## stands clear of the room's roads as the floor draws them (road_record()): its footprint no nearer any road's line
## than the road's half-width as it breathes, the most it meanders (road_amplitude()) and ROAD_CLEAR -- 3.4 units
## for an earth road. The walkable cross (fits()) left only 0.4 units against a road that sways. A tree's `trunk`,
## `radius` round, stands TRUNK_CLEAR from the road's edge before its meander.
static func fits_road(room: Node, point: Vector3, radius: float, trunk: bool = false) -> bool:
	return clear_of_roads(RoomGroundFacts.of(room).road_lines, point, radius, trunk)

## fits_road() for a room's road_record().
static func clear_of_roads(record: Dictionary, point: Vector3, radius: float, trunk: bool = false) -> bool:
	if record.is_empty():
		return true
	var scale: Vector2 = record["scale"]
	var at := Vector2(point.x * scale.x, point.z * scale.y)
	var reach: float = radius * maxf(scale.x, scale.y)
	var widths: Vector4 = record["widths"]
	var edges: Vector4 = record["edges"]
	var styles: Vector4 = record["styles"]
	for part: Dictionary in record["parts"]:
		var half: float = 0.0
		var amplitude: float = 0.0
		for side: int in part["sides"]:
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
			amplitude = maxf(amplitude, road_amplitude(styles[side]))
		var clear: float = half + TRUNK_CLEAR if trunk else half * (1.0 + ROAD_BREATH) + amplitude + ROAD_CLEAR
		if road_distance(part, at, widths, styles, record["offsets"], record["reach"]) < reach + clear:
			return false
	return true

## The ground itself: one shaded plane at `height`, drawn as `terrain_type`, with the room's
## roads painted across it unless told not to. A room with a way down leaves a hole for it.
static func lay_floor(room: MapRoomView, catalogue: MapCatalogue, tint: Color, terrain_type: int,
		height: float, roads: bool, plans: RoomPlans = null) -> void:
	# In a space whose floor is a cave's (SpaceFloor: its entry's `floor`, as the generated layer says of Goblin-town), a
	# dry room under rock lays the cave's rock whatever its terrain: MMapper marks an orc city's guard rooms and kennels
	# INDOORS, and they were cobbled like a town's street. A colour a region or a hand gave the room stays; a terrain's
	# own (a street's, a field's) gives way to the cavern's. Water keeps its water. A room under a roof or the sky keeps
	# its ground: that one blends with the grounds round it (GroundEdges.blend_kind()), as a room under rock never does,
	# so nothing round a room laid here reads another ground for it. Its height is not this function's: the room stands
	# level on its storey as its frame has it (GroundHeight.room_floor()).
	if height == 0.0 and roads and terrain_type < GroundEdges.TYPES["WATER"] and terrain_type != GroundEdges.TYPES["CAVERN"] \
			and room.sky == SkyRule.UNDERGROUND and SpaceFloor.cave(catalogue.layout, room.id):
		terrain_type = GroundEdges.TYPES["CAVERN"]
		if tint.is_equal_approx(Color(str(GroundModel.COLOURS.get(room.terrain, GroundModel.COLOUR_NONE)))):
			tint = Color(str(GroundModel.COLOURS["CAVERN"]))
	var material := ShaderMaterial.new()
	# A cliff between this room and the one across a side (GroundEdges.cliff_sides()): the upper room's floor is cut
	# back along the cliff's wandering line, and the rock stands there (MapRoomView.build_cliff()). Said apart from the
	# land's sides: a cliff is no land. Such a floor is drawn with the shader's cliff variant, every other with the
	# plain one. Water under a cliff keeps its surface: the cliff's foot stands in it, and no scree is painted on it.
	var cliff: Array = RoomFaces.cliff_facts(room, catalogue) if height == 0.0 and roads and terrain_type < GroundEdges.TYPES["WATER"] else [Vector4.ZERO, [], Vector4.ZERO]
	var cliff_sides: Vector4 = cliff[0]
	material.shader = CLIFF_GROUND_SHADER if cliff_sides != Vector4.ZERO \
		else LAND_GROUND_SHADER if terrain_type < GroundEdges.TYPES["WATER"] else GROUND_SHADER
	material.set_shader_parameter("ground_color", tint)
	# The cell of the room's own frame (MapLayout): its MMapper cell in the world, and in a local
	# space where the local layout stands it, so the space and its miniature are one grain.
	var coordinate: Vector3i = catalogue.layout.cell_of(room.id)
	material.set_shader_parameter("map_origin", Vector2(coordinate.x, -coordinate.y) * Grid.SIZE)
	# Kept on the room as well: the road's grain follows the map position, and so does what is
	# built along the room's sides (MapRoomView.edge_key), so both look the same in every build.
	room.ground_facts.set_cell(coordinate)
	material.set_shader_parameter("terrain_type", terrain_type)
	material.set_shader_parameter("water_edges", MapPresentation.water_edges(catalogue, room.id, room._overlay))
	if terrain_type >= GroundEdges.TYPES["WATER"]:
		set_water(material, room, catalogue)
		if terrain_type in GroundEdges.WATER_TYPES and height == 0.0:
			material.set_shader_parameter("land_cells", land_cells(catalogue, room.id))
	elif shallows_round(room.ground_across):
		# A room of land draws the marsh or the stream beside it where the line gives it their ground (terrain.gdshader's
		# land_blend()): its water runs as theirs does, from the flows at its corners, which it shares with them.
		set_corner_flows(material, room, catalogue)
	# A room of shallows level on the land (no relief of its own) is lit at its sides as the land across comes down to it,
	# as a river's bank is (terrain.gdshader's bank_lit): the ford below the Bruinen's pool (6283) was a pale square
	# between the slopes of the fields either side, its sides straight lines of shade.
	var lit_shallows: bool = terrain_type == GroundEdges.TYPES["SHALLOW"] and height == 0.0 and not room.ground_facts.has_relief()
	if (terrain_type in GroundEdges.WATER_TYPES or lit_shallows) and height == 0.0:
		material.set_shader_parameter("bank_lit", lit_shallows)
		var bank: Dictionary = bank_profile(catalogue, room.id, room.ground_across)
		var slopes: Array = bank["slopes"]
		var shades: Array = bank["shades"]
		material.set_shader_parameter("bank_slopes", slopes[0])
		material.set_shader_parameter("bank_slope_ends", PackedVector4Array([slopes[1], slopes[2]]))
		material.set_shader_parameter("bank_shades", shades[0])
		material.set_shader_parameter("bank_shade_ends", PackedVector4Array([shades[1], shades[2]]))
	var widths := Vector4.ZERO
	var edges := Vector4.ZERO
	var styles := Vector4.ZERO
	# The style the room across each side draws its end of the road in (MapPresentation.roads()' partner_style), which
	# the floor's road goes over to at the side (terrain.gdshader's road_partner_styles); -1 where there is no road.
	var partner_styles := Vector4(-1.0, -1.0, -1.0, -1.0)
	for side: int in range(4):
		var road: Dictionary = room.road_data.get(MapPresentation.SIDES[side], {}) if roads else {}
		if road.is_empty(): continue
		widths[side] = float(road["width"])
		edges[side] = float(road["edge_width"])
		styles[side] = float(STYLE_IDS[road["style"]])
		partner_styles[side] = float(STYLE_IDS[road.get("partner_style", road["style"])])
	# Each road leaves its side where the way crosses into the room beside it, a point of the pair
	# (MapRoomView.way_partner(), RectIndex.way_crossing()), so the two rooms' ends of it meet whatever their
	# sizes -- off the side's middle between most rooms of one cell in open country as well (MapLayout.crossing_shift())
	# --, and wanders between (road_line.gdshaderinc). Where the two share less of the side than the road is wide, it
	# narrows to what they share there.
	var layout: MapLayout = catalogue.layout
	var dims: Vector2 = layout.dims_of(room.id)
	var offsets := Vector4.ZERO
	for side: int in range(4):
		if widths[side] <= 0.0:
			continue
		# A road that says where it leaves its side leaves there: a trodden path's arm, or the course's own way out over
		# a road (MapPresentation.roads(), path_offset()), at the course's crossing, where the path over the land comes
		# to the side and the walk (Walker.path_points()) goes. (Ground part E took this out with the ledge roads that
		# also said it, and the paths' arms fell back to the door's offset, off their course.)
		var said: Dictionary = room.road_data.get(MapPresentation.SIDES[side], {})
		if said.has("offset"):
			offsets[side] = float(said["offset"])
			continue
		var leaves: Dictionary = road_leaves(catalogue, room.id, side,
			room.sides_known[side] if room.sides_known.size() == 4 else {})
		offsets[side] = leaves["offset"]
		edges[side] = minf(edges[side], float(leaves["room"]) * Grid.SIZE)
	material.set_shader_parameter("road_widths", widths)
	material.set_shader_parameter("edge_widths", edges)
	material.set_shader_parameter("road_styles", styles)
	material.set_shader_parameter("road_partner_styles", partner_styles)
	# What build_details() plants keeps clear of the roads as they are drawn (fits_road()).
	var lines: Dictionary = road_record(widths, edges, styles, offsets, dims)
	if not lines.is_empty(): lines["scale"] = dims * room.ground_facts.relief_scale
	room.ground_facts.road_lines = lines
	# A room not of one whole cell -- a hand drew it over several, or smaller than one, or off its cell's middle --:
	# its grain and roads at their own size, in the world's units, the grain running on from the rooms round it.
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	if dims != Vector2.ONE or middle != Vector3.ZERO or offsets != Vector4.ZERO:
		material.set_shader_parameter("room_scale", dims)
		material.set_shader_parameter("map_origin", Vector2(coordinate.x, -coordinate.y) * Grid.SIZE + Vector2(middle.x, middle.z))
		material.set_shader_parameter("road_offsets", offsets)
	# Where the ground gives way to the land between the rooms, along the stretches of each side the land lies across.
	# The slit the land left under the floor's wandering edge there, lying lower than the floor, through which the sky
	# showed as a dark line that crawled as the camera moved, was closed by a copy of the floor laid LAND_DROP (0.32)
	# under it; the soil skirt hung from that edge closes it now (SoilSkirt, R.3 P3), whatever the gap, and reads the
	# stretches kept on the room ("land_spans").
	if height == 0.0 and roads:
		var spans: Array = room.land_spans_of(catalogue, terrain_type)
		room.ground_facts.set_land_spans(spans)
		var sides := Vector4.ZERO
		for side: int in range(4):
			sides[side] = 0.0 if (spans[side] as Array).is_empty() else 1.0
		material.set_shader_parameter("land_sides", sides)
		if sides != Vector4.ZERO:
			material.set_shader_parameter("land_spanned", true)
			material.set_shader_parameter("land_spans", span_vectors(spans))
		# The cliff variant's own uniforms (the shader was picked above).
		if cliff_sides != Vector4.ZERO:
			material.set_shader_parameter("cliff_sides", cliff_sides)
			material.set_shader_parameter("cliff_spans", span_vectors(cliff[1]))
			material.set_shader_parameter("cliff_rock", CLIFF_ROCK)
	# The room's own ground runs into the grounds round it where they meet (cell_grounds()).
	if height == 0.0 and roads and not room.ground_across.is_empty():
		material.set_shader_parameter("cell_blend", true)
		material.set_shader_parameter("cell_grounds", room.ground_across)
		material.set_shader_parameter("water_near", water_round(room.ground_across))
		material.set_shader_parameter("course", room.get_meta("course", Vector4.ZERO))
		material.set_shader_parameter("pool", room.get_meta("pool", Vector4.ZERO))
		if GroundEdges.world_grid(catalogue.layout, room.id):
			var shift: Vector3 = RectIndex.size_offset(catalogue.layout, room.id)
			material.set_shader_parameter("world_grid", true)
			material.set_shader_parameter("grid_shift", Vector2(shift.x, shift.z))
		# The land blends by the rooms' rectangles where the room does (ground_rects(), set by build()).
		var by_rect: Dictionary = room.get_meta("ground_rects", {})
		if not by_rect.is_empty():
			var rects: Array[Vector4] = by_rect["rects"]
			var grounds: PackedColorArray = by_rect["grounds"]
			var padded_rects := PackedVector4Array()
			var padded_grounds := PackedColorArray()
			for k: int in range(GroundEdges.GROUND_RECTS):
				padded_rects.append(rects[k] if k < rects.size() else Vector4.ZERO)
				padded_grounds.append(grounds[k] if k < grounds.size() else Color(0.0, 0.0, 0.0, 0.0))
			material.set_shader_parameter("rect_count", rects.size())
			material.set_shader_parameter("ground_rects", padded_rects)
			material.set_shader_parameter("rect_grounds", padded_grounds)
	var relief: PackedFloat32Array = room.ground_facts.relief
	if room.has_meta("floor_mesh"):
		room.remove_meta("floor_mesh")
	# A room the surface owns (GroundHeight.land_holds()) has no plate: the land draws its ground, and the shader that
	# would have drawn it, its roads and its grain is the land's (room_grounds, room_roads); what stands on it reads
	# GroundHeight.at() (GroundHeight.in_room()). A room of water keeps its water's sheet.
	if room.surfaced and terrain_type < GroundEdges.TYPES["WATER"]:
		return
	# A room of water the surface owns: its reach's sheet (WaterReaches) draws the water, inside the bake's mask and under its level, the
	# land its bed and banks; a marsh's shallows are the land's paint. Its floor stays, unseen, for what it says about the water
	# (GroundField.water_at(), the swimmer's ground): a sheet of the room's own was a square at the land's own height (114495's swamp). So in a frame's land (FrameLandFile.sheet_room()).
	var hidden_water: bool = room.surfaced or (terrain_type >= GroundEdges.TYPES["WATER"] and FrameLandFile.sheet_room(catalogue.layout, room.id))
	if height == 0.0 and not relief.is_empty():
		var shaped := MeshInstance3D.new()
		shaped.name = "TerrainSurface"
		# A way down through the floor is cut out of it as out of a level one; a way down that stands
		# on a side, to a lower room beside this one, goes through no floor.
		var holes: Array[Rect2] = inner_floors(catalogue, room.id)
		if "down" in room.vertical_exits:
			holes.append(RoomExits.stair_hole(room))
		var edge: PackedFloat32Array = room.ground_facts.land_edge
		shaped.mesh = relief_mesh(relief, holes, 0.0, raise_controls(catalogue, room.id) if relief.size() >= TerrainFacts.LIFT_AT + 9 else PackedFloat32Array(),
			edge, plans)
		# What stands on the floor reads the grid kept with its mesh (GroundHeight.in_room()).
		room.set_meta("floor_mesh", shaped.mesh)
		# A room not of whole cells reaches a skirt past its edges, under the floor beside it (with_skirt()).
		if not MapElevation.whole_cells(catalogue.layout, room.id):
			var sized: Vector2 = catalogue.layout.dims_of(room.id)
			shaped.scale = Vector3(1.0 + FLOOR_SKIRT / (8.0 * maxf(sized.x, 0.01)), 1.0, 1.0 + FLOOR_SKIRT / (8.0 * maxf(sized.y, 0.01)))
		# The ground of a raised room is shaded by its hills and by how high it stands, which runs on
		# across the sides it shares with its neighbours, rather than by its height over its own floor.
		# An eased edge is shaded by the ground's height before it eases, so the band down to the land is not lit as low
		# ground (relief_mesh()).
		material.set_shader_parameter("relief_in_uv2", relief.size() >= TerrainFacts.LIFT_AT + 9 or not edge.is_empty())
		shaped.material_override = material
		shaped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaped.visible = not hidden_water and not room.has_meta(CaveRoomField.META)   # FEAT.212 POC: the shell is this room's floor
		RoomGroundFrame.ground_node(room).add_child(shaped)
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holes: Array[Rect2] = []
	if height == 0.0:
		holes = inner_floors(catalogue, room.id)
		if "down" in room.vertical_exits:
			holes.append(RoomExits.stair_hole(room))
	var rectangles: Array[Rect2] = floor_without(holes)
	if not MapElevation.whole_cells(catalogue.layout, room.id):
		rectangles = with_skirt(rectangles, catalogue.layout.dims_of(room.id))
	for rectangle: Rect2 in rectangles:
		var a := Vector3(rectangle.position.x, height, rectangle.position.y)
		var b := Vector3(rectangle.end.x, height, rectangle.position.y)
		var c := Vector3(rectangle.end.x, height, rectangle.end.y)
		var d := Vector3(rectangle.position.x, height, rectangle.end.y)
		for point: Vector3 in [a, b, c, a, c, d]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(point)
	var mesh: ArrayMesh = surface.commit()
	var view := MeshInstance3D.new()
	view.name = "TerrainSurface"
	view.mesh = mesh
	view.material_override = material
	# The ground receives shadows but casts none. A floor lies under everything in its room,
	# and a hill's relief is gentle enough that its slopes are shaded by the light's angle
	# alone; casting cost one more draw per room in each of the sun's shadow splits, 117 to
	# 151 draw calls in every open-air view. The relief above is left out the same way.
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visible = not hidden_water and not room.has_meta(CaveRoomField.META)   # FEAT.212 POC: the shell is this room's floor
	RoomGroundFrame.ground_node(room).add_child(view)

## Which of the nine cells round a room of water (as cell_grounds() orders them, row by row from the north-west, the
## room fifth) are natural land -- a field, a wood, scrub, hills, mountains or a road through them, not built or dug --
## as bits, 1 << k (terrain.gdshader's land_cells), and a cell of the world with no room in it where the land between
## the rooms is not water: the land its shore turns round smoothly (water_shore()), whether or not its ground blends. A wood under its canopy does not blend (MapLighting.sky_of()), and the Withywindle kept a
## straight shore a set width off each side of the Old Forest's rooms and of the land between them, in steps of whole
## cells. Anything else -- water, a street, a quay, a room under a roof -- keeps the straight edge the room draws. 0 for a room
## not of one whole cell among such rooms (MapElevation.by_cell()).
const NATURAL_LAND: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD"]
static func land_cells(catalogue: MapCatalogue, id: String) -> int:
	var layout: MapLayout = catalogue.layout
	if not MapElevation.by_cell(layout, id):
		return 0
	var bits: int = 0
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			if east == 0 and south == 0:
				continue
			var other: String = GroundEdges.cell_room(layout, id, east, south)
			var natural: bool = not other.is_empty() and catalogue.field(other, "terrain", "FIELD") in NATURAL_LAND \
				and not layout.built_or_dug(other)
			# A cell with no room in it is the land between the rooms (WorldTerrain) or a space's ground round its rooms,
			# unless the world's land says it is water there.
			if other.is_empty():
				natural = layout.frame_of(id) != MapLayout.WORLD or LandClasses.is_land(LayoutLand.land_kind(layout, layout.around_cell(id, east, -south)))
			if natural:
				bits |= 1 << ((south + 1) * 3 + east + 1)
	return bits

## How steeply the ground rises from a river's room across each side -- west, north, east, south --
## where a room of land or shallows lies across it: the slope its ground comes down to the water's level
## at (MapElevation), which terrain.gdshader lights the bank drawn in the river's room by, going on down
## to the waterline. The bank there lies level at the water's height, and the fold between it and the
## slope across was lit as a straight line along the river's side. At the middle of each side: bank_profile()
## has its ends too.
static func bank_slopes(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (bank_profile(catalogue, room.id, room.ground_across)["slopes"] as Array)[0]

## How the ground across each side of a river's room is shaded at the middle of the side (bank_profile()).
static func bank_shades(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (bank_profile(catalogue, room.id, room.ground_across)["shades"] as Array)[0]

## How the ground of the rooms of land or shallows across the sides of a river's room -- west, north, east, south --
## meets it, for the bank the river's room draws of each to take on across the side (terrain.gdshader's bank_slopes,
## bank_slope_ends, bank_shades and bank_shade_ends): {"slopes": how steeply that ground rises from the side, "shades":
## what the shader's `relief` reads in that room at the side -- its height over its floor, or where it is raised or beside
## a raised room its hills and LIFT_SHADE of how high it stands (relief_mesh())}, each three Vector4s: at the middle of
## the side, and at its two ends, the north or west one first. The slope is its shaped floor's, the difference of its
## heights a step either way, as its normals are read (relief_mesh()); it runs from the middle to each end as its lift
## does along its side (MapElevation.piece_height()), so that where two rooms of land meet along the river, the banks the river's two
## rooms draw of them meet at one slope. The bank took the middle's slope for the whole side, and the banks of the ford
## and of the field beside it met across the river in a straight line (5003 and 5037). A room across not of one whole
## cell gives its middle's slope (MapElevation.controls()) to the whole side, and no shade. `cells` are the river's room's
## nine grounds (cell_grounds()), which say which sides have land across.
static func bank_profile(catalogue: MapCatalogue, id: String, cells: PackedColorArray) -> Dictionary:
	var slopes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var shades: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var result: Dictionary = {"slopes": slopes, "shades": shades}
	if cells.size() != 9:
		return result
	var layout: MapLayout = catalogue.layout
	for side: int in range(4):
		# The ground across, as the room's nine have it (cell_grounds()): only land that blends has a bank.
		var across: Color = cells[[3, 1, 5, 7][side]]
		if across.a < 0.5 or int(across.a + 0.5) - 1 in GroundEdges.WATER_TYPES:
			continue
		# The room across whose ground meets this one there: under a bridge, the river run under the deck, not the
		# deck, whose side, raised over the water, lit the bank beside it as a slope (MapLayout.facing_in()).
		var other: String = LayoutLand.facing_in(layout, id, layout.beside(id, side))
		if other.is_empty():
			continue
		if not MapElevation.whole_cells(layout, other) or layout.dims_of(other) != Vector2.ONE:
			var controls: PackedFloat32Array = MapElevation.controls(catalogue, other)
			if controls.size() >= 5:
				# Its ground meets the side sloping as the straight line from its middle (MapElevation.lift_at()).
				var rise: float = -controls[1 + (side + 2) % 4] / (Grid.SIZE * 0.5)
				for k: int in range(3):
					slopes[k][side] = rise
			continue
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, other)
		# Its own side facing this room, in its own units: which way is out of it there, and along it.
		var outward: Vector2 = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)][(side + 2) % 4]
		var along: Vector2 = Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
		# A room whose floor is the grid's (TerrainFacts.grid_floor()) has no relief: its ground across the side is the grid's.
		if relief.is_empty() and GroundHeight.room_on_grid(layout, other):
			var grid: PackedFloat32Array = TerrainFacts.land_edge(catalogue, other)
			if grid.size() == TerrainFacts.GRID_SIZE:
				for k: int in range(3):
					var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
					slopes[k][side] = (GroundHeight.grid_edge_at(grid, at - outward * TerrainFacts.RELIEF_STEP)
						- GroundHeight.grid_edge_at(grid, at + outward * TerrainFacts.RELIEF_STEP)) / (2.0 * TerrainFacts.RELIEF_STEP)
					shades[k][side] = GroundHeight.grid_edge_at(grid, at)
			continue
		if relief.is_empty():
			continue
		var lifted: bool = relief.size() >= TerrainFacts.LIFT_AT + 9
		var standing: float = relief[TerrainFacts.LIFT_AT + 9] if relief.size() > TerrainFacts.LIFT_AT + 9 else 0.0
		var raises: PackedFloat32Array = raise_controls(catalogue, other) if lifted else PackedFloat32Array()
		for k: int in range(3):
			var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
			var inside: float = GroundHeight.room_relief_at(relief, at - outward * TerrainFacts.RELIEF_STEP)
			var beyond: float = GroundHeight.room_relief_at(relief, at + outward * TerrainFacts.RELIEF_STEP)
			slopes[k][side] = (inside - beyond) / (2.0 * TerrainFacts.RELIEF_STEP)
			var height: float = GroundHeight.room_relief_at(relief, at)
			if lifted:
				height = height - GroundHeight.room_lift_at(relief, at) + raise_shade(standing, raises, at)
			shades[k][side] = height
	return result

## Whether any of a room's nine grounds (cell_grounds()) is open water.
static func water_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 in GroundEdges.WATER_TYPES:
			return true
	return false

## Whether any of a room's nine grounds (cell_grounds()) is shallows: a marsh or a stream.
static func shallows_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 == GroundEdges.TYPES["SHALLOW"]:
			return true
	return false

## The sides -- 0 west, 1 north, 2 east, 3 south -- a river's course crosses in a room (the note above COURSE_WET), from
## its nine kinds (course_kinds()), not counting a room with one; [] for a room not on a course.
static func course_through(kinds: PackedInt32Array) -> Array[int]:
	var wet: Array[int] = []
	if kinds.size() != 9 or not kinds[4] in GroundEdges.WATER_TYPES:
		return wet
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in WaterRooms.COURSE_WET:
			wet.append(side)
		elif across in GroundEdges.LAND_TYPES:
			land = true
	if not land or wet.size() < 2 or wet.size() > 3:
		wet.clear()
		return wet
	for side: int in wet:
		var next: int = (side + 1) % 4
		# The cell between two sides of water, on the diagonal: wet is a lake's corner or a wide river.
		if next in wet and kinds[[0, 2, 8, 6][side]] in WaterRooms.COURSE_WET:
			wet.clear()
			return wet
	return wet

## The sides a river's course crosses in a room (course_through()), and for a room with water across one side only, that
## side, where the room across is shallows no marsh (marshiness() at most MARSH_STREAM) or itself on a course: the end
## of a river or of a stream's run into it, drawn as a pool the channel ends in. [] off a course.
static func course_wet(catalogue: MapCatalogue, overlay: MapOverlay, id: String, kinds: PackedInt32Array = PackedInt32Array()) -> Array[int]:
	if kinds.is_empty():
		kinds = WaterRooms.course_kinds(catalogue, overlay, id)
	var wet: Array[int] = course_through(kinds)
	if not wet.is_empty() or kinds.size() != 9 or not kinds[4] in GroundEdges.WATER_TYPES:
		return wet
	var sides: Array[int] = []
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in WaterRooms.COURSE_WET:
			sides.append(side)
		elif across in GroundEdges.LAND_TYPES:
			land = true
	if sides.size() != 1 or not land:
		return wet
	var other: String = GroundEdges.cell_room(catalogue.layout, id, [-1, 0, 1, 0][sides[0]], [0, -1, 0, 1][sides[0]])
	if kinds[[3, 1, 5, 7][sides[0]]] == GroundEdges.TYPES["SHALLOW"]:
		if GroundEdges.marshiness(catalogue, other) <= MARSH_STREAM:
			wet.append(sides[0])
	elif not course_through(WaterRooms.course_kinds(catalogue, overlay, other)).is_empty():
		wet.append(sides[0])
	return wet

## Up to how much of a marsh (marshiness()) shallows across a river's side are a stream that runs on into it: its channel
## opens into the river's (terrain.gdshader, the funnel's test, 1 - smoothstep(0.3, 0.9, share) >= 0.5).
const MARSH_STREAM: float = 0.6

## What a room on a river's course has across each side, west, north, east, south (terrain.gdshader's `course`): 1 a
## room of water on the course too, whose channel runs on from this one's at their side in the same width; 2 other water
## the course runs into or out of -- shallows, whose stream's channel it narrows to, or a lake, a wide river, the sea,
## into which it opens out (the shader tells them apart by the grounds round the room); 0 a side the course does not
## cross, and all four 0 off a course. Both rooms either side of a side say 1 there, or neither does.
static func course_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Vector4:
	var result := Vector4.ZERO
	var kinds: PackedInt32Array = WaterRooms.course_kinds(catalogue, overlay, id)
	for side: int in course_wet(catalogue, overlay, id, kinds):
		result[side] = 2.0
		if kinds[[3, 1, 5, 7][side]] in GroundEdges.WATER_TYPES:
			var other: String = GroundEdges.cell_room(catalogue.layout, id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
			if not course_wet(catalogue, overlay, other).is_empty():
				result[side] = 1.0
	return result

const WATER_SURFACE_SHADER: Shader = preload("res://src/runtime/world/shaders/water_surface.gdshader")
## How far up the surface of the water stands over a room at its bottom: a little under the storey
## above, the floor of the river the bottom lies under, and under the rock of a flooded cave.
const WATER_OVER: float = Grid.LEVEL_HEIGHT * 0.86

## The surface of the water over a room at the bottom of it (water_surface.gdshader): a see-through
## sheet of moving water overhead, which is what says the room is under water, seen from above or
## from inside. The 165 rooms of adra.xml under water -- river bottoms, flooded tunnels, the Rushing
## Torrent -- were drawn as the surface of water themselves, with nothing over them.
static func build_water_over(room: MapRoomView, catalogue: MapCatalogue) -> void:
	build_water_sheet(room, catalogue, WATER_OVER, "WaterOver")

## A see-through floor (Storeys.see_through(): a room of a miniature's entrance storey seen into from over it, the
## Shallow Gulf over the Sunken Wreck, MAPEDIT.6): the floor laid (TerrainSurface) is taken away and, where the room is
## water, a sheet of the water over a room at its bottom (build_water_over()) lies at its height instead, so that the
## storey under it is faintly seen through the sea. The soil skirt round its edge stays, the sides of the opening.
static func see_through_floor(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var ground: Node3D = RoomGroundFrame.ground_node(room)
	var floor := ground.get_node_or_null("TerrainSurface") as Node3D
	var height: float = 0.0
	if floor != null:
		height = (ground.transform * floor.transform).origin.y
		floor.visible = false
	room.set_meta("see_through", true)
	if GroundEdges.ground_type(catalogue, room.id) in GroundEdges.WATER_TYPES:
		var sheet: MeshInstance3D = build_water_sheet(room, catalogue, height, "WaterSeen")
		# A room of the sea's floor (the Shallow Gulf): the sheet is that room's sea, its colour and calm waves, as the
		# rooms of the sea round it are (water_surface.gdshader's open_sea, FEAT.54), see-through as before.
		if sea_look(catalogue, room.id, room._overlay, room.sky):
			var material := sheet.material_override as ShaderMaterial
			material.set_shader_parameter("open_sea", 1.0)
			material.set_shader_parameter("sea_color", SEA_COLOUR)

## A sheet of moving water over the room `room`, `height` over its origin (water_surface.gdshader): see-through, its
## ripples at the map's point and with the room's flows, named `sheet_name`. Returns the sheet.
static func build_water_sheet(room: MapRoomView, catalogue: MapCatalogue, height: float, sheet_name: String) -> MeshInstance3D:
	var plane := ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	var view := MeshInstance3D.new()
	view.name = sheet_name
	view.mesh = plane
	view.position = Vector3(0.0, height, 0.0)
	var material := ShaderMaterial.new()
	material.shader = WATER_SURFACE_SHADER
	# Its ripples at the map's point and with the flows at the room's corners, as the ground's (lay_floor(),
	# set_corner_flows()), so that two rooms' sheets run on across their side: at the cell's middle and with the room's
	# own flow, 29 of adra.xml's 98 sides between two rooms under water broke (the review of 2026-09-30, T9).
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(room.id)
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	material.set_shader_parameter("map_origin", Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z))
	material.set_shader_parameter("room_scale", layout.dims_of(room.id))
	set_corner_flows(material, room, catalogue)
	material.set_shader_parameter("daylight", 1.0 if room.sky == RoomSky.OPEN else 0.3)
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.set_meta("decorative", true)
	room.add_child(view)
	return view

## What the ground's shader needs to draw a room's water: which way it runs across the room, from
## corner to corner (WaterFlow), what lies across each side, how much of a room of shallows is marsh,
## and how much sky lights the bottom of the water.
static func set_water(material: ShaderMaterial, room: MapRoomView, catalogue: MapCatalogue) -> void:
	material.set_shader_parameter("flow_direction", WaterFlow.flow(catalogue, room.id))
	set_corner_flows(material, room, catalogue)
	material.set_shader_parameter("edge_kinds", MapPresentation.water_kinds(catalogue, room.id))
	material.set_shader_parameter("marsh", GroundEdges.marshiness(catalogue, room.id))
	if GroundEdges.TYPES.get(room.terrain, 0) in GroundEdges.WATER_TYPES:
		material.set_shader_parameter("quay_corners", quay_corners(catalogue, room))
		set_sea(material, room, catalogue)
	material.set_shader_parameter("caustics", 1.0 if room.sky == RoomSky.OPEN else 0.25)

## One sea (TODO FIX.112): a room of open water that is the sea's (sea_look()) is drawn with the world's sea's colour,
## mottle and grain (terrain.gdshader's open_sea), so it runs on into the world's sea beyond its open sides as one
## water instead of ending on the cell's line, darker and streaked, against it. Where the sea meets a river's or a
## lake's water, or shallows, the shader eases its share between the cells' middles from the codes of the eight cells
## round the room (sea_ring_a, sea_ring_b: -1 no room of water, 0 a river or a lake, 1 the sea, 2 shallows; sea_code()),
## which every room round reads alike. Set for every room of open water.
static func set_sea(material: ShaderMaterial, room: MapRoomView, catalogue: MapCatalogue) -> void:
	var own: bool = sea_look(catalogue, room.id, room._overlay, room.sky)
	var codes: Array[float] = []
	var any: bool = own
	for south: int in [-1, 0, 1]:
		for east: int in [-1, 0, 1]:
			if east == 0 and south == 0:
				continue
			var code: float = sea_code(catalogue, room._overlay, GroundEdges.cell_room(catalogue.layout, room.id, east, south))
			codes.append(code)
			any = any or code == 1.0
	material.set_shader_parameter("open_sea", 1.0 if own else 0.0)
	material.set_shader_parameter("sea_ring_a", Vector4(codes[0], codes[1], codes[2], codes[3]))
	material.set_shader_parameter("sea_ring_b", Vector4(codes[4], codes[5], codes[6], codes[7]))
	if any:
		material.set_shader_parameter("sea_color", SEA_COLOUR)

## A room of the sea's colour (SeaLevel.SEA_COLOUR), which it takes (set_sea()): lighter and calmer than the deep sea
## where no room stands (SeaLevel.DEEP_SEA_COLOUR, FEAT.54), so the water that can be entered reads apart. Its mottle
## and grain come from WorldTerrain's noise, a global shader parameter (sea_noise).
const SEA_COLOUR: Color = SeaLevel.SEA_COLOUR

## A cell's code for set_sea(), by the room standing in it: -1 none or not water, 0 a river's or a lake's open water,
## 1 the sea's (sea_look()), 2 shallows.
static func sea_code(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if id.is_empty():
		return -1.0
	var kind: int = GroundEdges.TYPES.get(str(catalogue.field(id, "terrain", "")), 0)
	if kind == GroundEdges.TYPES["SHALLOW"]:
		return 2.0
	if not kind in GroundEdges.WATER_TYPES:
		return -1.0
	return 1.0 if sea_look(catalogue, id, overlay) else 0.0

## Whether a room of open water is drawn as the sea (set_sea()). In the world's frame: the world's own sea or lake
## stands in its cell (the baked classes, LayoutLand.land_kind() b of LandCodecs.READ_SEA or more: the water the world draws
## round it, which the bake's coast carve put under every room of the gulf) and its words are not a river's or a lake's
## (SeaLevel.sea_words(): the River Lhun's broad lower course keeps its current), or a side of it is read as a sea edge by
## the user's hand list (MAPEDIT.5: the Lhun's mouth 104390 to 104392 are the sea by the user's word). Not by the
## words alone: a river's rooms say the sea it runs to ("The Water", the Anduin), and not by SeaLevel.open_water()'s
## neighbours, which takes a river beside a dock for the sea. In an instance, the sea its surround lays
## (SeaLevel.open_water(), InstanceSurround).
static func sea_look(catalogue: MapCatalogue, id: String, overlay: MapOverlay, sky: String = "") -> bool:
	if catalogue.field(id, "terrain", "") != "WATER" or not catalogue.rooms.has(id):
		return false
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return FrameLandFile.sea_room(layout, id) if FrameLandFile.has(layout.frame_of(id)) else SeaLevel.open_water(catalogue, id, sky, overlay)
	if (sky if not sky.is_empty() else RoomSky.sky_of(catalogue, overlay, id)) != RoomSky.OPEN:
		return false
	if LandClasses.is_sea(LayoutLand.land_kind(layout, layout.cell_of(id))) \
			and SeaLevel.sea_words(str((catalogue.rooms[id] as Dictionary).get("name", "")), str(catalogue.field(id, "description", ""))) >= 0:
		return true
	if overlay == null:
		return false
	var resolved: Dictionary = overlay.resolve(catalogue, id)
	return SeaLevel.sea_sides(resolved).size() > SeaLevel.front_sides(resolved).size()

## The flow of the water at a room's corners (terrain.gdshader's flow_north and flow_south), which the rooms round each
## corner share, so that the ripples run on across every side: a room of water's own (WaterFlow.corners()), and for a
## room of land the water's round it (water_corners()).
static func set_corner_flows(material: ShaderMaterial, room: MapRoomView, catalogue: MapCatalogue) -> void:
	var corners: Array[Vector2] = WaterFlow.corners(catalogue, room.id) if WaterFlow.field(catalogue).has(room.id) \
		else water_corners(catalogue, room.id)
	material.set_shader_parameter("flow_north", Vector4(corners[0].x, corners[0].y, corners[1].x, corners[1].y))
	material.set_shader_parameter("flow_south", Vector4(corners[2].x, corners[2].y, corners[3].x, corners[3].y))

## The flow at each corner of a room of land, north-west, north-east, south-west and south-east, as the water round it
## has it (WaterFlow.corners()): the mean of the water of the cells that meet there, the land left out, which is the
## number each room of water at that corner works out. WaterFlow.corners() takes a room's own flow into its mean, and
## a room of land borrows one from the water beside it (WaterFlow.flow()).
static func water_corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	var layout: MapLayout = catalogue.layout
	var flows: Dictionary = WaterFlow.field(catalogue)
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var result: Array[Vector2] = []
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var total := Vector2.ZERO
		var count: int = 0
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
				if flows.has(str(other)):
					total += WaterFlow.flow(catalogue, str(other))
					count += 1
					break
		result.append(total / float(maxi(count, 1)))
	return result

## The corners of a river's room, north-west, north-east, south-east, south-west, as 1 where a room of ground that does not
## blend (a quay, a street, a room under a roof) stands past it on the diagonal and rooms of water across both sides
## there (terrain.gdshader's quay_corners): its water keeps its edge round the corner, running on from the edge the
## room across keeps along the quay's side. The ground of the room there does not blend where the room's nine grounds
## (cell_grounds()) have none there, or, where they are not worked out, where its terrain is not one that blends.
static func quay_corners(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	var layout: MapLayout = catalogue.layout
	var result := Vector4.ZERO
	var edges: Vector4 = MapPresentation.water_edges(catalogue, room.id)
	var rect: Rect2 = layout.rect_of(room.id)
	var frame: StringName = layout.frame_of(room.id)
	var storey: int = layout.storey_of(room.id)
	var corners: Array[Vector2i] = [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	for k: int in range(4):
		var corner: Vector2i = corners[k]
		if edges[0 if corner.x < 0 else 2] < 0.5 or edges[1 if corner.y > 0 else 3] < 0.5:
			continue
		var point := Vector2(rect.end.x if corner.x > 0 else rect.position.x, rect.end.y if corner.y > 0 else rect.position.y) \
			+ Vector2(corner) * MapElevation.PROBE
		var holders: Array = MapElevation.rooms_holding(layout, frame, storey, point)
		# A space's footprint past the corner, where no room of it holds the point, keeps its edge as a quay does: the room
		# beside, whose side the footprint takes, keeps a straight shore along it, and this room's water ran up to the
		# corner, a straight seam across the river where they met (the Water under the Bridge over the Water, 2466 and 2465,
		# Hobbiton's footprint north of them).
		if holders.is_empty() and frame == MapLayout.WORLD and layout.covered(frame, RectIndex.cell_at(point, storey)):
			result[k] = 1.0
			continue
		for other: Variant in holders:
			if catalogue.field(str(other), "terrain") in Vocab.terrain("water_and_under"):
				continue
			var blends: bool = int(GroundEdges.TYPES.get(catalogue.field(str(other), "terrain", "FIELD"), 0)) in GroundEdges.BLENDED_TYPES
			if room.ground_across.size() == 9:
				blends = room.ground_across[[0, 2, 8, 6][k]].a >= 0.5
			if not blends:
				result[k] = 1.0
	return result

## The floor of a room as rectangles around an opening in it: the strips west and east of the
## opening full length, and the pieces north and south of it between them. An opening outside
## the room, or none, leaves the whole floor.
static func floor_around(hole: Rect2) -> Array[Rect2]:
	var whole := Rect2(-8, -8, 16, 16)
	var cut: Rect2 = hole.intersection(whole)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		return [whole]
	var result: Array[Rect2] = []
	for piece: Rect2 in [Rect2(-8, -8, cut.position.x + 8, 16), Rect2(cut.end.x, -8, 8 - cut.end.x, 16),
			Rect2(cut.position.x, -8, cut.size.x, cut.position.y + 8), Rect2(cut.position.x, cut.end.y, cut.size.x, 8 - cut.end.y)]:
		if piece.size.x > 0.0001 and piece.size.y > 0.0001:
			result.append(piece)
	return result

## The floor of a room less some openings in it (floor_around() for each in turn), as rectangles.
static func floor_without(holes: Array[Rect2]) -> Array[Rect2]:
	var parts: Array[Rect2] = [Rect2(-8, -8, 16, 16)]
	for hole: Rect2 in holes:
		var left: Array[Rect2] = []
		for part: Rect2 in parts:
			left.append_array(LocalSpaceRoot.less(part, hole))
		parts = left
	var kept: Array[Rect2] = []
	for part: Rect2 in parts:
		if part.size.x > 0.0001 and part.size.y > 0.0001:
			kept.append(part)
	return kept

## How far, in the world's units, the floor of a room not of whole cells reaches past its rectangle's edges, under
## the floor beside it (lay_floor()). Two rooms 0.75 wide in different cells stand on their own heights and shape
## their floors to meet at the side between them (relief_of()), reading their neighbours by cell, which for such a
## room can be itself; the two did not agree on that side's height and the sky showed through, a "thin dashed dark
## seam" dashed along the relief's grid. The strip the two share is the same ground.
const FLOOR_SKIRT: float = 0.06

## The floor's rectangles (floor_without()) with the edges on the room's own edges pushed out by FLOOR_SKIRT, in the
## room's units, which are drawn `dims` cells wide.
static func with_skirt(parts: Array[Rect2], dims: Vector2) -> Array[Rect2]:
	var reach := Vector2(FLOOR_SKIRT / maxf(dims.x, 0.01), FLOOR_SKIRT / maxf(dims.y, 0.01))
	var grown: Array[Rect2] = []
	for part: Rect2 in parts:
		var from: Vector2 = part.position
		var to: Vector2 = part.end
		from.x -= reach.x if from.x <= -8.0 + 0.0001 else 0.0
		from.y -= reach.y if from.y <= -8.0 + 0.0001 else 0.0
		to.x += reach.x if to.x >= 8.0 - 0.0001 else 0.0
		to.y += reach.y if to.y >= 8.0 - 0.0001 else 0.0
		grown.append(Rect2(from, to - from))
	return grown

## How near a miniature's floor must lie to a room's for the room's floor to be left open under it
## (inner_floors()): a storey is Grid.LEVEL_HEIGHT.
const INNER_LEVEL: float = 0.5

## The cliff's rock as the floor beside a cliff is told it (terrain.gdshader's cliff_rock, round 9): the land's own
## rock, the mountains' ground of the shipped layers, which a cliff over RoomCliffs.CLIFF_TONE.x high is drawn in
## (NatureKit.ROCK_TONES["cliff"]).
const CLIFF_ROCK := Color("62625e")

## Where a miniature standing inside a room lays its rooms' floors on the room's own, in the room's
## units round its middle: the room's floor is left open there, as a footprint's ground is under a
## miniature's rooms (LocalSpaceRoot.build_ground()), a little inside each room's edge. A space made
## "inside" its anchor by a hand (the editor's `sinto`) stood level with that room's floor, and the two
## fought in stripes that crawled as the camera turned: "This flickering is also annoying." A room of
## it raised over the rest (GroundHeight.open_lift()), the storeys above and a miniature standing under
## the room -- a smial under the bank it is entered from -- stand clear of the floor, which stays whole.
static func inner_floors(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var layout: MapLayout = catalogue.layout
	var result: Array[Rect2] = []
	var middle_units: Vector3 = RectIndex.units(layout.cell_of(id))
	var floor_height: float = middle_units.y + layout.ground.room_floor(id)
	for space: StringName in SpaceNesting.fronts_from(layout, id):
		var record: Dictionary = layout.space(space)
		if not bool(record.get("inside", false)) or str(record.get("display", "")) != "miniature":
			continue
		var placed: Transform3D = layout.frame_transform(space)
		for member: String in SpaceNesting.members_at(layout, space, int(record.get("front_level", 0))):
			# In the miniature's own frame, which frame_transform() places (RectIndex.authored_cell(), R3).
			if layout.ground.entrance_lift(member) > MapElevation.SAME:
				continue
			# A room not drawn (Discovery mode, not entered yet) lays no floor of its own there: the room's floor stays
			# whole over it, or a dark hole showed through to under the floor (FIX.39, the Guild of Warriors in Fornost
			# round the house behind its hidden west door).
			if not catalogue.drawn(member):
				continue
			var middle: Vector3 = RectIndex.units(RectIndex.authored_cell(layout, member))
			if absf((placed * middle).y - floor_height) > INNER_LEVEL:
				continue
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				var at: Vector3 = placed * (middle + corner * (Grid.SIZE * 0.5 - LocalSpaceRoot.GROUND_TUCK)) - middle_units
				low = low.min(Vector2(at.x, at.z))
				high = high.max(Vector2(at.x, at.z))
			result.append(Rect2(low, high - low))
	return result

## Keeps on the view of a river run under a bridge (MapLayout.place_under_bridges()) how high the deck stands
## over its floor, for surface_at(): the bridge's view, sharing its cell, lays no ground of its own there and
## is never shaped, and the deck is walked on at its floor, level.
static func register_deck(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var bridge: String = LayoutLand.under_bridge(catalogue.layout, room.id)
	if bridge.is_empty():
		if room.has_meta("deck"):
			room.remove_meta("deck")
		return
	room.set_meta("deck", catalogue.layout.ground.room_floor(bridge) - catalogue.layout.ground.room_floor(room.id))

## How a room's ground is shaded for how high it is raised at `local` (relief_mesh()'s UV2): LIFT_SHADE of the room's
## raising, `standing`, run out to its neighbours' as its ground runs out to theirs (MapElevation.lift_at() of
## `raises`, raise_controls()). It was LIFT_SHADE of the raising and of the ground's height over the room's own floor,
## which stands on the land as well (GroundHeight.room_floor()): where two rooms stand on land at different heights, each
## read its side as half the step up or down from its own floor, and the shade stepped by LIFT_SHADE of the whole step
## along the side between them, a straight edge of 1 to 9 % in brightness on some 10,000 sides of adra.xml (the review
## of 2026-09-30, T5a).
static func raise_shade(standing: float, raises: PackedFloat32Array, local: Vector2) -> float:
	return (standing + (GroundHeight.raised_lift_at(raises, local) if raises.size() == 9 else 0.0)) * LIFT_SHADE

## The nine of MapElevation.controls() for how high the rooms round a room are raised (GroundHeight.raise_of()), not
## where their floors stand, relative to the room's own raising: at each side's middle halfway to the raising of the
## room across, at each corner the mean of the four round it, a cell with no room in it raised by nothing. The same for
## every room round a side or a corner, since each reads the rooms of those cells alone. All 0 for a room not of one
## whole cell among such rooms (MapElevation.by_cell()), whose shade then stands level at its own raising.
static func raise_controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var result := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	if not MapElevation.by_cell(layout, id):
		return result
	var frame: StringName = layout.frame_of(id)
	var own: float = layout.ground.raise_of(id)
	# The raising of each of the nine cells, (dy + 1) * 3 + (dx + 1), dx east and dy north.
	var raised: Array[float] = []
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = id if dx == 0 and dy == 0 \
				else MapElevation.standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			raised.append(layout.ground.raise_of(room) if not room.is_empty() else 0.0)
	# West, north, east, south; then north-west, north-east, south-east, south-west.
	var sides: Array[int] = [3, 7, 5, 1]
	for side: int in range(4):
		result[1 + side] = (raised[sides[side]] - own) * 0.5
	var corners: Array = [[3, 7, 6], [5, 7, 8], [5, 1, 2], [3, 1, 0]]
	for k: int in range(4):
		var total: float = own
		for index: int in corners[k]:
			total += raised[index]
		result[5 + k] = total / 4.0 - own
	return result

## The shaped floor: a grid over the room, each point raised to relief_height, with normals from
## its neighbours, including one step beyond the edge so the light is continuous across it. The
## squares of the grid over `holes` -- the opening a way down cuts in the floor, the rooms of a
## miniature standing inside the room -- are left out. With `drop` the grid is laid a second time that
## far under itself (lay_floor() laid its edge's copy LAND_DROP, 0.32, under it until the soil skirt, SoilSkirt).
##
## A raised room's ground, or the ground beside one, carries what shades it in UV2.x (see
## terrain.gdshader's relief_in_uv2): its hills, and LIFT_SHADE of how high it stands off the level
## (raise_shade(), from `raises`, raise_controls()), which is the same on both sides of every side.
##
## With `land_edge` (TerrainFacts.land_edge()) its heights ease down to the land at its edge (GroundHeight.room_ground_at()),
## and UV2.x carries the height before easing, which shades it.
static func relief_mesh(relief: PackedFloat32Array, holes: Array[Rect2] = [], drop: float = 0.0,
		raises: PackedFloat32Array = PackedFloat32Array(), land_edge: PackedFloat32Array = PackedFloat32Array(),
		plans: RoomPlans = null) -> ArrayMesh:
	# The floor of a room built in steps (`plans`, handed down by build() through lay_floor()): its arrays are made on a
	# worker and its surface added when they are (RoomPlans.finish()); the mesh handed back has none yet.
	if plans != null:
		return plans.defer_floor([relief, holes.duplicate(), drop, raises, land_edge])
	var mesh := ArrayMesh.new()
	var arrays: Array = relief_arrays(relief, holes, drop, raises, land_edge)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	RoomRelief.keep_grid(mesh, arrays)
	return mesh

## relief_mesh()'s surface as arrays (Mesh.ARRAY_*): a function of its arguments alone, which a worker thread may run
## (RoomPlans.work()).
static func relief_arrays(relief: PackedFloat32Array, holes: Array[Rect2], drop: float, raises: PackedFloat32Array,
		land_edge: PackedFloat32Array) -> Array:
	var lines: Array = RoomRelief.relief_lines(holes)
	var cuts: Array[Rect2] = lines[2]
	var cut: bool = not cuts.is_empty()
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var count: int = int(round(Grid.SIZE / TerrainFacts.RELIEF_STEP)) + 1
	var lifted: bool = relief.size() >= TerrainFacts.LIFT_AT + 9
	var eased: bool = not land_edge.is_empty()
	var standing: float = relief[TerrainFacts.LIFT_AT + 9] if relief.size() > TerrainFacts.LIFT_AT + 9 else 0.0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var shades := PackedVector2Array()
	var indices := PackedInt32Array()
	# On the even grid every height is worked out once, a ring beyond the edge included, and the
	# normals read from it; the lines an opening adds need their own.
	var ring: int = count + 2
	var heights := PackedFloat32Array()
	if not cut:
		heights.resize(ring * ring)
		for row: int in range(ring):
			for column: int in range(ring):
				heights[row * ring + column] = GroundHeight.room_ground_at(relief, land_edge,
					Vector2(-8.0 + (column - 1) * TerrainFacts.RELIEF_STEP, -8.0 + (row - 1) * TerrainFacts.RELIEF_STEP))
	for row: int in range(zs.size()):
		for column: int in range(xs.size()):
			var point := Vector2(xs[column], zs[row])
			var height: float
			if not cut:
				var at: int = (row + 1) * ring + column + 1
				height = heights[at]
				normals.append(Vector3(heights[at - 1] - heights[at + 1], 2.0 * TerrainFacts.RELIEF_STEP,
					heights[at - ring] - heights[at + ring]).normalized())
			else:
				height = GroundHeight.room_ground_at(relief, land_edge, point)
				normals.append(Vector3(GroundHeight.room_ground_at(relief, land_edge, point - Vector2(TerrainFacts.RELIEF_STEP, 0.0))
					- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(TerrainFacts.RELIEF_STEP, 0.0)), 2.0 * TerrainFacts.RELIEF_STEP,
					GroundHeight.room_ground_at(relief, land_edge, point - Vector2(0.0, TerrainFacts.RELIEF_STEP))
					- GroundHeight.room_ground_at(relief, land_edge, point + Vector2(0.0, TerrainFacts.RELIEF_STEP))).normalized())
			vertices.append(Vector3(point.x, height, point.y))
			if lifted:
				shades.append(Vector2(height - GroundHeight.room_lift_at(relief, point) + raise_shade(standing, raises, point), 0.0))
			elif eased:
				shades.append(Vector2(GroundHeight.room_relief_at(relief, point), 0.0))
	var width: int = xs.size()
	for row: int in range(zs.size() - 1):
		for column: int in range(width - 1):
			var centre := Vector2((xs[column] + xs[column + 1]) * 0.5, (zs[row] + zs[row + 1]) * 0.5)
			var open: bool = false
			for hole: Rect2 in cuts:
				open = open or hole.has_point(centre)
			if open:
				continue
			var a: int = row * width + column
			var b: int = a + 1
			var c: int = a + width + 1
			var d: int = a + width
			indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	if drop > 0.0:
		var laid: int = vertices.size()
		for index: int in range(laid):
			vertices.append(vertices[index] - Vector3(0.0, drop, 0.0))
			normals.append(normals[index])
			if lifted or eased:
				shades.append(shades[index])
		var faces: int = indices.size()
		for index: int in range(faces):
			indices.append(indices[index] + laid)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	if lifted or eased:
		arrays[Mesh.ARRAY_TEX_UV2] = shades
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
