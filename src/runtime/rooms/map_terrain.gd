class_name MapTerrain
extends RefCounted

const GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain.gdshader")
const CLIFF_GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain_cliff.gdshader")
const LAND_GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain_land.gdshader")
const MapElevation = preload("res://bake/ground/map_elevation.gd")
const LIFT_SHADE: float = 0.35
const STYLE_IDS: Dictionary = {"trail": 0.0, "dirt": 1.0, "gravel": 2.0, "paved": 3.0}

static func build(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, tint: Color, overlay: MapOverlay = null) -> void:
	var relief_scale: float = ReliefScale.of(catalogue.layout, room.id)
	room.ground_facts.relief_scale = relief_scale if relief_scale < 1.0 else 1.0
	if room.bridge:
		if BakedRooms.flag(catalogue, room.id, "over_lava"):
			lay_floor(room, catalogue, Color(0.72, 0.24, 0.07), GroundEdges.TYPES["WATER"], -2.5, false)
			return
		if not LayoutLand.river_under(catalogue.layout, room.id).is_empty() or (not room.deck_front.is_empty() and RectIndex.below(catalogue.layout,
				room.id).any(func(under: Variant) -> bool: return catalogue.field(str(under), "terrain", "") in Vocab.terrain("water_and_under"))):
			return
		if catalogue.layout.ground != null and catalogue.layout.ground.land_under_deck(room.id):
			return
		var water: bool = BakedRooms.flag(catalogue, room.id, "over_water") or not room.deck_front.is_empty()
		var level: float = catalogue.layout.deck_water(room.id)
		if not is_nan(level):
			water = true
		var deck_floor: float = catalogue.layout.ground.room_floor(room.id)
		var beside: float = water_beside(catalogue, room.id)
		var drop: float = -4.5
		if not is_nan(level):
			drop = level - deck_floor
		elif not room.deck_front.is_empty():
			drop = waterfront_drop(catalogue, room.id, overlay)
		elif water:
			drop = minf(beside - deck_floor, -BRIDGE_SHEET) if not is_nan(beside) else -BRIDGE_SHEET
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
		var under: Color = DECK_WATER if not room.deck_front.is_empty() else tint
		lay_floor(room, catalogue, under if water else tint.darkened(0.45),
			GroundEdges.TYPES["WATER"] if water else GroundEdges.TYPES.get(room.terrain, 2), drop, false)
		return
	if not room.miniature:
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, room.id, not room.indoor)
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
	if GroundEdges.ground_type(catalogue, room.id) in GroundEdges.WATER_TYPES and overlay != null and not room.ground_across.is_empty():
		room.set_meta("course", course_sides(catalogue, overlay, room.id))
	else:
		room.remove_meta("course")
	var pool: Vector4 = BakedRooms.vector(catalogue, room.id, "pool") if overlay != null and not room.ground_across.is_empty() else Vector4.ZERO
	if pool != Vector4.ZERO:
		room.set_meta("pool", pool)
	else:
		room.remove_meta("pool")
	var plans: RoomPlans = room.plans if room.plans != null and room.plans.deferring else null
	lay_floor(room, catalogue, tint, GroundEdges.ground_type(catalogue, room.id), 0.0, true, plans)
	if room.terrain == "UNDERWATER":
		build_water_over(room, catalogue)
	if not ZoneDressing.dressed(room.id): return
	if CaveRule.applies_to(room.terrain) and CaveRule.available(room.masonry):
		FrameBudget.begin(&"room.dressing", room.id)
		var cave_bytes: int = GpuReadback.gpu_bytes()
		TerrainDressing.build_cave_details(room, catalogue)
		GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - cave_bytes)
		FrameBudget.end(&"room.dressing")
		return
	if room.indoor: return
	if room.has_meta("aloft"): return
	if catalogue.layout.ground.raise_of(room.id) > MapElevation.SAME \
			and str(catalogue.layout.elevation_record(room.id).get("kind", "")) == "tree":
		room.set_meta("canopy", true)
	FrameBudget.begin(&"room.dressing", room.id)
	var bytes: int = GpuReadback.gpu_bytes()
	var copies: int = int(GpuReadback.count()["copies"]) if GpuReadback.logging() else 0
	var began: int = Time.get_ticks_usec()
	TerrainDressing.build_details(room, catalogue, patch, overlay)
	GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - bytes)
	if GpuReadback.logging():
		print("DRESS room=%s frame=%d ms=%.1f gpu_new_mb=%.1f copies=%d" % [room.id, Engine.get_process_frames(),
			(Time.get_ticks_usec() - began) / 1000.0, (GpuReadback.gpu_bytes() - bytes) / 1048576.0, int(GpuReadback.count()["copies"]) - copies])
	FrameBudget.end(&"room.dressing")

const WATERFRONT_DROP: float = SeaLevel.SEA_DROP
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

const BRIDGE_SHEET: float = 0.6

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

static func span_vectors(spans: Array) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for side: int in range(4):
		var here: Array = spans[side]
		var first: Vector2 = here[0] if here.size() > 0 else Vector2(1.0, -1.0)
		var second: Vector2 = here[1] if here.size() > 1 else Vector2(1.0, -1.0)
		result.append(Vector4(first.x, first.y, second.x, second.y))
	return result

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
		var targets: Array = (catalogue.exits_of(room_id).get(BakedRooms.SIDES[side], {}) as Dictionary).get("outgoing", [])
		partner = RoomFacts.way_partner(catalogue, room_id, side, targets)
		toward = MapRoomView.toward_way(layout, room_id, side, targets, partner)
	return {"offset": toward.z * dims.y if side % 2 == 0 else toward.x * dims.x, "partner": partner,
		"room": INF if partner.is_empty() else RectIndex.crossing_width(layout, room_id, partner, lists)}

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

static func road_bend(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = clampf(along / bend, 0.0, 1.0)
	return offset * t * t * (3.0 - 2.0 * t)

static func road_bend_slope(offset: float, reach: float, width: float, along: float) -> float:
	var bend: float = maxf(reach - width * 0.5, reach * 0.5)
	var t: float = along / bend
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return offset * 6.0 * t * (1.0 - t) / bend


const ROAD_CORNER: float = 4.0
const TRAIL_CORNER: float = 3.0
const ROAD_BREATH: float = 0.12
const ROAD_CLEAR: float = 0.5

const TRUNK_CLEAR: float = 0.25

static func road_amplitude(style: float) -> float:
	return 0.0 if style > 2.5 else 0.8 if style > 1.5 else 1.1 if style > 0.5 else 0.6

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

static func road_corner(part: Dictionary, styles: Vector4, offsets: Vector4, reach: Vector2) -> Dictionary:
	var h: int = part["sides"][0]
	var v: int = part["sides"][1]
	var turn := Vector2(1.0 if h == 0 else -1.0, 1.0 if v == 1 else -1.0)
	var corner := Vector2(offsets[v], offsets[h]) * turn
	var radius: float = TRAIL_CORNER if styles[h] < 0.5 and styles[v] < 0.5 else ROAD_CORNER
	radius = clampf(minf(corner.x + reach.x, corner.y + reach.y) - 1.0, 0.0, radius)
	return {"turn": turn, "corner": corner, "radius": radius, "hub": corner - Vector2(radius, radius)}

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

static func road_record(widths: Vector4, edges: Vector4, styles: Vector4, offsets: Vector4, dims: Vector2) -> Dictionary:
	if widths == Vector4.ZERO:
		return {}
	return {"parts": road_parts(widths), "widths": widths, "edges": edges, "styles": styles, "offsets": offsets,
		"reach": dims * Grid.SIZE * 0.5, "scale": dims}

static func fits_road(room: Node, point: Vector3, radius: float, trunk: bool = false) -> bool:
	return clear_of_roads(RoomGroundFacts.of(room).road_lines, point, radius, trunk)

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

static func lay_floor(room: MapRoomView, catalogue: MapCatalogue, tint: Color, terrain_type: int,
		height: float, roads: bool, plans: RoomPlans = null) -> void:
	if height == 0.0 and roads and terrain_type < GroundEdges.TYPES["WATER"] and terrain_type != GroundEdges.TYPES["CAVERN"] \
			and room.sky == BakedRooms.UNDERGROUND and SpaceFloor.cave(catalogue.layout, room.id):
		terrain_type = GroundEdges.TYPES["CAVERN"]
		if tint.is_equal_approx(Color(str(GroundModel.COLOURS.get(room.terrain, GroundModel.COLOUR_NONE)))):
			tint = Color(str(GroundModel.COLOURS["CAVERN"]))
	var material := ShaderMaterial.new()
	var cliff: Array = RoomFaces.cliff_facts(room, catalogue) if height == 0.0 and roads and terrain_type < GroundEdges.TYPES["WATER"] else [Vector4.ZERO, [], Vector4.ZERO]
	var cliff_sides: Vector4 = cliff[0]
	material.shader = CLIFF_GROUND_SHADER if cliff_sides != Vector4.ZERO \
		else LAND_GROUND_SHADER if terrain_type < GroundEdges.TYPES["WATER"] else GROUND_SHADER
	material.set_shader_parameter("ground_color", tint)
	var coordinate: Vector3i = catalogue.layout.cell_of(room.id)
	material.set_shader_parameter("map_origin", Vector2(coordinate.x, -coordinate.y) * Grid.SIZE)
	room.ground_facts.set_cell(coordinate)
	material.set_shader_parameter("terrain_type", terrain_type)
	material.set_shader_parameter("water_edges", BakedRooms.vector(catalogue, room.id, "water_edges"))
	if terrain_type >= GroundEdges.TYPES["WATER"]:
		set_water(material, room, catalogue)
		if terrain_type in GroundEdges.WATER_TYPES and height == 0.0:
			material.set_shader_parameter("land_cells", land_cells(catalogue, room.id))
	elif shallows_round(room.ground_across):
		set_corner_flows(material, room, catalogue)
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
	var partner_styles := Vector4(-1.0, -1.0, -1.0, -1.0)
	for side: int in range(4):
		var road: Dictionary = room.road_data.get(BakedRooms.SIDES[side], {}) if roads else {}
		if road.is_empty(): continue
		widths[side] = float(road["width"])
		edges[side] = float(road["edge_width"])
		styles[side] = float(STYLE_IDS[road["style"]])
		partner_styles[side] = float(STYLE_IDS[road.get("partner_style", road["style"])])
	var layout: MapLayout = catalogue.layout
	var dims: Vector2 = layout.dims_of(room.id)
	var offsets := Vector4.ZERO
	for side: int in range(4):
		if widths[side] <= 0.0:
			continue
		var said: Dictionary = room.road_data.get(BakedRooms.SIDES[side], {})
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
	var lines: Dictionary = road_record(widths, edges, styles, offsets, dims)
	if not lines.is_empty(): lines["scale"] = dims * room.ground_facts.relief_scale
	room.ground_facts.road_lines = lines
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	if dims != Vector2.ONE or middle != Vector3.ZERO or offsets != Vector4.ZERO:
		material.set_shader_parameter("room_scale", dims)
		material.set_shader_parameter("map_origin", Vector2(coordinate.x, -coordinate.y) * Grid.SIZE + Vector2(middle.x, middle.z))
		material.set_shader_parameter("road_offsets", offsets)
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
		if cliff_sides != Vector4.ZERO:
			material.set_shader_parameter("cliff_sides", cliff_sides)
			material.set_shader_parameter("cliff_spans", span_vectors(cliff[1]))
			material.set_shader_parameter("cliff_rock", CLIFF_ROCK)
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
	if room.surfaced and terrain_type < GroundEdges.TYPES["WATER"]:
		return
	var hidden_water: bool = room.surfaced or (terrain_type >= GroundEdges.TYPES["WATER"] and FrameLandFile.sheet_room(catalogue.layout, room.id))
	if height == 0.0 and not relief.is_empty():
		var shaped := MeshInstance3D.new()
		shaped.name = "TerrainSurface"
		var holes: Array[Rect2] = inner_floors(catalogue, room.id)
		if "down" in room.vertical_exits:
			holes.append(RoomExits.stair_hole(room))
		var edge: PackedFloat32Array = room.ground_facts.land_edge
		shaped.mesh = relief_mesh(relief, holes, 0.0, raise_controls(catalogue, room.id) if relief.size() >= TerrainFacts.LIFT_AT + 9 else PackedFloat32Array(),
			edge, plans)
		room.set_meta("floor_mesh", shaped.mesh)
		if not MapElevation.whole_cells(catalogue.layout, room.id):
			var sized: Vector2 = catalogue.layout.dims_of(room.id)
			shaped.scale = Vector3(1.0 + FLOOR_SKIRT / (8.0 * maxf(sized.x, 0.01)), 1.0, 1.0 + FLOOR_SKIRT / (8.0 * maxf(sized.y, 0.01)))
		material.set_shader_parameter("relief_in_uv2", relief.size() >= TerrainFacts.LIFT_AT + 9 or not edge.is_empty())
		shaped.material_override = material
		DrawReach.none(shaped)
		shaped.visible = not hidden_water and not room.has_meta(CaveRoomField.META)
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
	DrawReach.none(view)
	view.visible = not hidden_water and not room.has_meta(CaveRoomField.META)
	RoomGroundFrame.ground_node(room).add_child(view)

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
			if other.is_empty():
				natural = layout.frame_of(id) != MapLayout.WORLD or LandClasses.is_land(LayoutLand.land_kind(layout, layout.around_cell(id, east, -south)))
			if natural:
				bits |= 1 << ((south + 1) * 3 + east + 1)
	return bits

static func bank_slopes(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (bank_profile(catalogue, room.id, room.ground_across)["slopes"] as Array)[0]

static func bank_shades(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (bank_profile(catalogue, room.id, room.ground_across)["shades"] as Array)[0]

static func bank_profile(catalogue: MapCatalogue, id: String, cells: PackedColorArray) -> Dictionary:
	var slopes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var shades: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var result: Dictionary = {"slopes": slopes, "shades": shades}
	if cells.size() != 9:
		return result
	var layout: MapLayout = catalogue.layout
	for side: int in range(4):
		var across: Color = cells[[3, 1, 5, 7][side]]
		if across.a < 0.5 or int(across.a + 0.5) - 1 in GroundEdges.WATER_TYPES:
			continue
		var other: String = LayoutLand.facing_in(layout, id, layout.beside(id, side))
		if other.is_empty():
			continue
		if not MapElevation.whole_cells(layout, other) or layout.dims_of(other) != Vector2.ONE:
			var controls: PackedFloat32Array = MapElevation.controls(catalogue, other)
			if controls.size() >= 5:
				var rise: float = -controls[1 + (side + 2) % 4] / (Grid.SIZE * 0.5)
				for k: int in range(3):
					slopes[k][side] = rise
			continue
		var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, other)
		var outward: Vector2 = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)][(side + 2) % 4]
		var along: Vector2 = Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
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

static func water_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 in GroundEdges.WATER_TYPES:
			return true
	return false

static func shallows_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 == GroundEdges.TYPES["SHALLOW"]:
			return true
	return false

static func course_through(kinds: PackedInt32Array) -> Array[int]:
	var wet: Array[int] = []
	if kinds.size() != 9 or not kinds[4] in GroundEdges.WATER_TYPES:
		return wet
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in BakedRooms.COURSE_WET:
			wet.append(side)
		elif across in GroundEdges.LAND_TYPES:
			land = true
	if not land or wet.size() < 2 or wet.size() > 3:
		wet.clear()
		return wet
	for side: int in wet:
		var next: int = (side + 1) % 4
		if next in wet and kinds[[0, 2, 8, 6][side]] in BakedRooms.COURSE_WET:
			wet.clear()
			return wet
	return wet

static func course_wet(catalogue: MapCatalogue, overlay: MapOverlay, id: String, kinds: PackedInt32Array = PackedInt32Array()) -> Array[int]:
	if kinds.is_empty():
		kinds = BakedRooms.kinds(catalogue, id, "course_kinds")
	var wet: Array[int] = course_through(kinds)
	if not wet.is_empty() or kinds.size() != 9 or not kinds[4] in GroundEdges.WATER_TYPES:
		return wet
	var sides: Array[int] = []
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in BakedRooms.COURSE_WET:
			sides.append(side)
		elif across in GroundEdges.LAND_TYPES:
			land = true
	if sides.size() != 1 or not land:
		return wet
	var other: String = GroundEdges.cell_room(catalogue.layout, id, [-1, 0, 1, 0][sides[0]], [0, -1, 0, 1][sides[0]])
	if kinds[[3, 1, 5, 7][sides[0]]] == GroundEdges.TYPES["SHALLOW"]:
		if GroundEdges.marshiness(catalogue, other) <= MARSH_STREAM:
			wet.append(sides[0])
	elif not course_through(BakedRooms.kinds(catalogue, other, "course_kinds")).is_empty():
		wet.append(sides[0])
	return wet

const MARSH_STREAM: float = 0.6

static func course_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Vector4:
	var result := Vector4.ZERO
	var kinds: PackedInt32Array = BakedRooms.kinds(catalogue, id, "course_kinds")
	for side: int in course_wet(catalogue, overlay, id, kinds):
		result[side] = 2.0
		if kinds[[3, 1, 5, 7][side]] in GroundEdges.WATER_TYPES:
			var other: String = GroundEdges.cell_room(catalogue.layout, id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
			if not course_wet(catalogue, overlay, other).is_empty():
				result[side] = 1.0
	return result

const WATER_SURFACE_SHADER: Shader = preload("res://src/runtime/world/shaders/water_surface.gdshader")
const WATER_OVER: float = Grid.LEVEL_HEIGHT * 0.86

static func build_water_over(room: MapRoomView, catalogue: MapCatalogue) -> void:
	build_water_sheet(room, catalogue, WATER_OVER, "WaterOver")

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
		if sea_look(catalogue, room.id, room._overlay, room.sky):
			var material := sheet.material_override as ShaderMaterial
			material.set_shader_parameter("open_sea", 1.0)
			material.set_shader_parameter("sea_color", SEA_COLOUR)

static func build_water_sheet(room: MapRoomView, catalogue: MapCatalogue, height: float, sheet_name: String) -> MeshInstance3D:
	var plane := ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	var view := MeshInstance3D.new()
	view.name = sheet_name
	view.mesh = plane
	view.position = Vector3(0.0, height, 0.0)
	var material := ShaderMaterial.new()
	material.shader = WATER_SURFACE_SHADER
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(room.id)
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	material.set_shader_parameter("map_origin", Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z))
	material.set_shader_parameter("room_scale", layout.dims_of(room.id))
	set_corner_flows(material, room, catalogue)
	view.material_override = material
	DrawReach.none(view)
	view.set_meta("decorative", true)
	room.add_child(view)
	return view

static func set_water(material: ShaderMaterial, room: MapRoomView, catalogue: MapCatalogue) -> void:
	material.set_shader_parameter("flow_direction", WaterFlow.flow(catalogue, room.id))
	set_corner_flows(material, room, catalogue)
	material.set_shader_parameter("edge_kinds", BakedRooms.vector(catalogue, room.id, "water_kinds"))
	material.set_shader_parameter("marsh", GroundEdges.marshiness(catalogue, room.id))
	if GroundEdges.TYPES.get(room.terrain, 0) in GroundEdges.WATER_TYPES:
		material.set_shader_parameter("quay_corners", quay_corners(catalogue, room))
		set_sea(material, room, catalogue)
	material.set_shader_parameter("caustics", 1.0 if room.sky == BakedRooms.OPEN else 0.25)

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

const SEA_COLOUR: Color = SeaLevel.SEA_COLOUR

static func sea_code(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if id.is_empty():
		return -1.0
	var kind: int = GroundEdges.TYPES.get(str(catalogue.field(id, "terrain", "")), 0)
	if kind == GroundEdges.TYPES["SHALLOW"]:
		return 2.0
	if not kind in GroundEdges.WATER_TYPES:
		return -1.0
	return 1.0 if sea_look(catalogue, id, overlay) else 0.0

static func sea_look(catalogue: MapCatalogue, id: String, overlay: MapOverlay, sky: String = "") -> bool:
	if catalogue.field(id, "terrain", "") != "WATER" or not catalogue.rooms.has(id):
		return false
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return FrameLandFile.sea_room(layout, id) if FrameLandFile.has(layout.frame_of(id)) else SeaLevel.open_water(catalogue, id, sky, overlay)
	if (sky if not sky.is_empty() else BakedRooms.sky(catalogue, id)) != BakedRooms.OPEN:
		return false
	if LandClasses.is_sea(LayoutLand.land_kind(layout, layout.cell_of(id))) \
			and SeaLevel.sea_words(str((catalogue.rooms[id] as Dictionary).get("name", "")), str(catalogue.field(id, "description", ""))) >= 0:
		return true
	if overlay == null:
		return false
	var resolved: Dictionary = overlay.resolve(catalogue, id)
	return SeaLevel.sea_sides(resolved).size() > SeaLevel.front_sides(resolved).size()

static func set_corner_flows(material: ShaderMaterial, room: MapRoomView, catalogue: MapCatalogue) -> void:
	var corners: Array[Vector2] = WaterFlow.corners(catalogue, room.id) if WaterFlow.field(catalogue).has(room.id) \
		else water_corners(catalogue, room.id)
	material.set_shader_parameter("flow_north", Vector4(corners[0].x, corners[0].y, corners[1].x, corners[1].y))
	material.set_shader_parameter("flow_south", Vector4(corners[2].x, corners[2].y, corners[3].x, corners[3].y))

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

static func quay_corners(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	var layout: MapLayout = catalogue.layout
	var result := Vector4.ZERO
	var edges: Vector4 = BakedRooms.vector(catalogue, room.id, "water_beside")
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

static func floor_without(holes: Array[Rect2]) -> Array[Rect2]:
	var parts: Array[Rect2] = [Rect2(-8, -8, 16, 16)]
	for hole: Rect2 in holes:
		var left: Array[Rect2] = []
		for part: Rect2 in parts:
			left.append_array(RectCut.less(part, hole))
		parts = left
	var kept: Array[Rect2] = []
	for part: Rect2 in parts:
		if part.size.x > 0.0001 and part.size.y > 0.0001:
			kept.append(part)
	return kept

const FLOOR_SKIRT: float = 0.06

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

const INNER_LEVEL: float = 0.5

const CLIFF_ROCK := Color("62625e")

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
			if layout.ground.entrance_lift(member) > MapElevation.SAME:
				continue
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

static func register_deck(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var bridge: String = LayoutLand.under_bridge(catalogue.layout, room.id)
	if bridge.is_empty():
		if room.has_meta("deck"):
			room.remove_meta("deck")
		return
	room.set_meta("deck", catalogue.layout.ground.room_floor(bridge) - catalogue.layout.ground.room_floor(room.id))

static func raise_shade(standing: float, raises: PackedFloat32Array, local: Vector2) -> float:
	return (standing + (GroundHeight.raised_lift_at(raises, local) if raises.size() == 9 else 0.0)) * LIFT_SHADE

static func raise_controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var result := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	if not MapElevation.by_cell(layout, id):
		return result
	var frame: StringName = layout.frame_of(id)
	var own: float = layout.ground.raise_of(id)
	var raised: Array[float] = []
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = id if dx == 0 and dy == 0 \
				else MapElevation.standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			raised.append(layout.ground.raise_of(room) if not room.is_empty() else 0.0)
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

static func relief_mesh(relief: PackedFloat32Array, holes: Array[Rect2] = [], drop: float = 0.0,
		raises: PackedFloat32Array = PackedFloat32Array(), land_edge: PackedFloat32Array = PackedFloat32Array(),
		plans: RoomPlans = null) -> ArrayMesh:
	if plans != null:
		return plans.defer_floor([relief, holes.duplicate(), drop, raises, land_edge])
	var mesh := ArrayMesh.new()
	var arrays: Array = relief_arrays(relief, holes, drop, raises, land_edge)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	RoomRelief.keep_grid(mesh, arrays)
	return mesh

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
