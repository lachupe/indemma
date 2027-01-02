class_name WayLand
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const REACH: float = 40.0
const SPREAD: float = PI * 5.0 / 12.0
const SLICES: int = 40
const RINGS: int = 14
const MOUTH_MARGIN: float = 2.0
const EASE: float = 8.0
const RIM: float = 0.8
const CORE_FORWARD: float = 4.0
const SINK: float = 0.15
const WATER_DROP: float = 0.25
const RIM_SINK: float = 1.0
const STEEP: float = 0.55
const WOODED: float = 0.4
const ROCK_ALPHA: float = 0.09
const GROVE_SPACING: float = 5.0
const GROVE_SHARE: float = 0.75
const GROVE_FROM: float = 5.0
const GROVE_PATH: float = 3.0
const GROVE_PATH_REACH: float = 16.0
const TONE_DEPTH: int = 3
const WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

static func of(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, ways: Array) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var found: Array[Dictionary] = []
	if layout.ground == null or not layout.ground.has_land():
		return found
	var rooms: Array[Rect2] = []
	for cell: Vector3i in SpaceRead.footprints(layout, space):
		rooms.append(SurroundMesh.window_rect(RectIndex.cell_rect(cell), window.origin))
	for way: Variant in ways:
		var room: String = str((way as Array)[0])
		var side: String = str((way as Array)[1])
		if not catalogue.drawn(room) or layout.frame_of(room) != space or not InstanceSurround.SIDE_FACING.has(side):
			continue
		if RectIndex.authored_cell(layout, room).z != storey:
			continue
		var far: String = world_beyond(catalogue, room, side)
		if far.is_empty():
			continue
		var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(room), window.origin)
		var out: Vector2 = InstanceSurround.SIDE_FACING[side]
		var mouth: Vector2 = rect.get_center() + out * absf(out.dot(rect.size)) * 0.5
		var world_out: Vector2 = out
		for back: String in InstanceSurround.SIDE_FACING:
			if catalogue.known_targets(far, back).has(room):
				world_out = -(InstanceSurround.SIDE_FACING[back] as Vector2)
				break
		var beyond: Rect2 = SurroundMesh.window_rect(layout.rect_of(far), Vector3i.ZERO)
		var surface: WorldSurfaceScript = layout.ground.land.surface
		found.append({"level": surface.water_level_of(far) if surface != null else NAN,
			"reach": int(surface.water_rooms.get(far, 0)) if surface != null else 0,
			"gravel": WaterReachesScript.gravel_bed(catalogue, RectIndex.authored_cell(layout, far).x, RectIndex.authored_cell(layout, far).y),
			"mouth": mouth, "out": out, "half": absf(out.cross(rect.size)) * 0.5,
			"floor": RectIndex.room_transform(layout, room, space, window.origin).origin.y,
			"anchor": beyond.get_center() - world_out * absf(world_out.dot(beyond.size)) * 0.5,
			"turn": out.angle_to(world_out), "tones": tones_of(catalogue, far), "rooms": rooms})
	return found

static func world_beyond(catalogue: MapCatalogue, room: String, side: String) -> String:
	if WayRecords.side_concealed(catalogue, room, side):
		return ""
	for target: String in catalogue.known_targets(room, side):
		if catalogue.room_table.has(target) and catalogue.layout.frame_of(target) == MapLayout.WORLD:
			return target
	return ""

static func tones_of(catalogue: MapCatalogue, first: String) -> Array:
	var seen: Dictionary[String, bool] = {first: true}
	var edge: Array[String] = [first]
	var tones: Array = []
	for depth: int in range(TONE_DEPTH + 1):
		var next: Array[String] = []
		for id: String in edge:
			if not BakedRooms.water_terrain(catalogue, id) in WaterReachesScript.REACH_TERRAINS:
				var centre: Vector2 = SurroundMesh.window_rect(catalogue.layout.rect_of(id), Vector3i.ZERO).get_center()
				tones.append([centre, InstanceSurround.room_ground(catalogue, null, id),
					1.0 if str(catalogue.field(id, "terrain", "FIELD")) == "MOUNTAINS" else 0.0,
					1.0 if str(catalogue.field(id, "terrain", "FIELD")) == "FOREST" else 0.0])
			for way: String in WAYS:
				for target: String in catalogue.known_targets(id, way):
					if not seen.has(target) and catalogue.room_table.has(target) and catalogue.layout.frame_of(target) == MapLayout.WORLD:
						seen[target] = true
						next.append(target)
		edge = next
	return tones

static func reach_of(way: Dictionary, angle: float, seed: int) -> float:
	var phase: float = float(posmod(seed + int((way["anchor"] as Vector2).x * 7.0), 628)) * 0.01
	var wave: float = 1.0 + 0.2 * sin(3.0 * angle + phase) + 0.12 * sin(7.0 * angle + phase * 2.3) + 0.06 * sin(17.0 * angle + phase * 4.1)
	return REACH * wave * (1.0 - 0.45 * pow(minf(absf(angle) / SPREAD, 1.0), 4.0))

static func apex_of(way: Dictionary) -> Vector2:
	return (way["mouth"] as Vector2) - (way["out"] as Vector2) * (float(way["half"]) + MOUTH_MARGIN) / tan(SPREAD)

static func is_wet(way: Dictionary) -> bool:
	return not is_nan(float(way.get("level", NAN)))

static func edge_of(way: Dictionary, at: Vector2, seed: int) -> float:
	var from: Vector2 = at - apex_of(way)
	var angle: float = (way["out"] as Vector2).angle_to(from)
	return maxf(from.length() / reach_of(way, angle, seed), absf(angle) / SPREAD)

static func ahead_of(way: Dictionary, at: Vector2) -> float:
	return (way["out"] as Vector2).dot(at - (way["mouth"] as Vector2))

static func within(way: Dictionary, at: Vector2, seed: int, share: float, ahead: float) -> bool:
	var out: Vector2 = way["out"]
	if out.dot(at - (way["mouth"] as Vector2)) <= ahead:
		return false
	var from: Vector2 = at - apex_of(way)
	var angle: float = out.angle_to(from)
	return absf(angle) < SPREAD and from.length() < reach_of(way, angle, seed) * share

static func covers(ways: Array, at: Vector2, seed: int) -> bool:
	for way: Dictionary in ways:
		if not is_wet(way) and within(way, at, seed, RIM, CORE_FORWARD):
			return true
	return false

static func sunk(ways: Array, at: Vector3, seed: int) -> Vector3:
	var flat := Vector2(at.x, at.z)
	for way: Dictionary in ways:
		if is_wet(way) and ahead_of(way, flat) > 0.0 and edge_of(way, flat, seed) < 1.0:
			at.y = minf(at.y, float(way["floor"]) - SINK * 2.0 - WATER_DROP - RIM_SINK)
	return at

static func world_point(way: Dictionary, at: Vector2) -> Vector2:
	return (way["anchor"] as Vector2) + (at - (way["mouth"] as Vector2)).rotated(float(way["turn"]))

static func base_of(way: Dictionary, ground: GroundHeight) -> float:
	var anchor: Vector2 = way["anchor"]
	var land: float = ground.land_at_point(anchor.x, anchor.y)
	var water: float = ground.water_over(anchor.x, anchor.y)
	return land if is_nan(water) else maxf(land, water)

static func lay(floor_y: float, base: float, land: float, level: float, forward: float, share: float) -> Vector2:
	var wet: bool = not is_nan(level)
	var excess: float = maxf(level - base, 0.0) if wet else 0.0
	var height: float = floor_y + (land - base - excess) * smoothstep(0.0, EASE, forward)
	if wet:
		return Vector2(height, floor_y + minf(level - base, 0.0) - WATER_DROP)
	return Vector2(lerpf(height, floor_y - RIM_SINK, smoothstep(RIM, 1.0, share)), NAN)

static func shore(floor_y: float, level: float, land: float, forward: float, wide: float, edge: float) -> Vector2:
	var water_y: float = floor_y - WATER_DROP
	var rise: float = clampf(land - level, -RIM_SINK, maxf(STEEP * wide, -RIM_SINK))
	rise = lerpf(rise, -RIM_SINK, smoothstep(RIM, 1.0, edge))
	return Vector2(lerpf(floor_y, water_y + rise, smoothstep(0.0, EASE, forward)), water_y)

static func laid_at(way: Dictionary, ground: GroundHeight, at: Vector2, share: float, ways: Array = []) -> Vector2:
	var there: Vector2 = world_point(way, at)
	var land: float = ground.land_at_point(there.x, there.y)
	var forward: float = ahead_of(way, at)
	var floor_y: float = float(way["floor"]) - SINK
	if not is_wet(way):
		return lay(floor_y, base_of(way, ground), land, ground.water_over(there.x, there.y), forward, share)
	var wide: float = INF
	for other: Dictionary in [way] + ways:
		if is_wet(other) and (ahead_of(other, at) > 0.0 or is_same(other, way)):
			wide = minf(wide, absf((other["out"] as Vector2).cross(at - (other["mouth"] as Vector2))) - float(other["half"]))
	return shore(floor_y, float(way["level"]), land, forward, wide, share)

static func height_at(way: Dictionary, ground: GroundHeight, at: Vector2, share: float, ways: Array = []) -> float:
	return laid_at(way, ground, at, share, ways).x

static func colour_at(way: Dictionary, ground: GroundHeight, at: Vector2, slope: float) -> Color:
	var there: Vector2 = world_point(way, at)
	var sum := Color(0, 0, 0, 0)
	var weight: float = 0.0
	for tone: Array in way["tones"]:
		var pull: float = 1.0 / pow(maxf((tone[0] as Vector2).distance_to(there), 1.0), 4.0)
		sum += (tone[1] as Color) * pull
		weight += pull
	var colour: Color = sum / weight if weight > 0.0 else Color(Vocab.ground_colour("FIELD"))
	if ground.land.surface != null:
		var kind: Color = ground.land.surface.class_at(roundi(there.x / Grid.SIZE), roundi(-there.y / Grid.SIZE))
		colour = colour.lerp(Color(Vocab.ground_colour("FOREST")), clampf(kind.r / WOODED, 0.0, 1.0) * 0.7)
	return colour.lerp(Color(Vocab.ground_colour("MOUNTAINS")), smoothstep(STEEP, STEEP * 2.0, slope))

static func tone_share(way: Dictionary, there: Vector2, index: int) -> float:
	var sum: float = 0.0
	var weight: float = 0.0
	for tone: Array in way["tones"]:
		var pull: float = 1.0 / pow(maxf((tone[0] as Vector2).distance_to(there), 1.0), 4.0)
		sum += float(tone[index]) * pull
		weight += pull
	return sum / weight if weight > 0.0 else 0.0

static func rock_at(way: Dictionary, at: Vector2, slope: float) -> float:
	return maxf(tone_share(way, world_point(way, at), 2), smoothstep(STEEP, STEEP * 2.0, slope))

static func wood_at(way: Dictionary, ground: GroundHeight, at: Vector2) -> float:
	var there: Vector2 = world_point(way, at)
	var share: float = tone_share(way, there, 3)
	if ground.land.surface != null:
		var kind: Color = ground.land.surface.class_at(roundi(there.x / Grid.SIZE), roundi(-there.y / Grid.SIZE))
		share = maxf(share, clampf(kind.r / WOODED, 0.0, 1.0))
	return share

static func groves(ways: Array, ground: GroundHeight, field: SurroundField, seed: int) -> Dictionary[String, Array]:
	var trees: Dictionary[String, Array] = {}
	for index: int in range(ways.size()):
		var way: Dictionary = ways[index]
		var earlier: Array = ways.slice(0, index)
		var apex: Vector2 = apex_of(way)
		var out: Vector2 = way["out"]
		var across: Vector2 = out.orthogonal()
		var far: int = ceili(REACH * 1.4 / GROVE_SPACING)
		for row: int in range(far + 1):
			for column: int in range(-far, far + 1):
				var roll := Vector2i(row * 97 + index * 7919, column)
				var at: Vector2 = apex + out * (row + 0.4 * RoomCeiling.lattice(seed + 31, roll.x, roll.y)) * GROVE_SPACING \
					+ across * (column + 0.4 * RoomCeiling.lattice(seed + 37, roll.x, roll.y)) * GROVE_SPACING
				if not within(way, at, seed, RIM, GROVE_FROM) or earlier.any(func(other: Dictionary) -> bool: return within(other, at, seed, 1.0, 0.0)):
					continue
				if ahead_of(way, at) < GROVE_PATH_REACH and absf(across.dot(at - (way["mouth"] as Vector2))) < GROVE_PATH:
					continue
				if (RoomCeiling.lattice(seed + 41, roll.x, roll.y) + 1.0) * 0.5 >= wood_at(way, ground, at) * GROVE_SHARE:
					continue
				var laid: Vector2 = laid_at(way, ground, at, edge_of(way, at, seed), ways)
				if not is_nan(laid.y) and laid.x < laid.y + 0.3:
					continue
				var spot := Vector3(at.x, laid.x, at.y)
				if buried(way, field, [spot, spot, spot]):
					continue
				var pick: float = RoomCeiling.lattice(seed + 43, roll.x, roll.y)
				var species: String = "pine" if tone_share(way, world_point(way, at), 2) > 0.5 else "oak" if pick < 0.2 else "beech"
				if not trees.has(species):
					trees[species] = []
				var size: float = 1.0 + 0.2 * RoomCeiling.lattice(seed + 47, roll.x, roll.y)
				trees[species].append(Transform3D(Basis(Vector3.UP, pick * PI).scaled(Vector3.ONE * size), spot - Vector3(0.0, ForestBand.SINK, 0.0)))
	return trees

static func tint_at(way: Dictionary, ground: GroundHeight, at: Vector2, slope: float, grain: float) -> Color:
	var tint: Color = colour_at(way, ground, at, slope) * grain
	tint.a = 1.0 - ROCK_ALPHA * rock_at(way, at, slope)
	return tint

static func water_look(way: Dictionary, ground: GroundHeight, at: Vector2, pace: PackedFloat32Array) -> Array:
	var surface: WorldSurfaceScript = ground.land.surface
	var there: Vector2 = world_point(way, at)
	var spot: Vector2 = ground.quad_index(there.x, there.y)
	return look_of(way, surface, surface.reach_at(floori(spot.x), floori(spot.y)), pace)

static func look_of(way: Dictionary, surface: WorldSurfaceScript, reach: int, pace: PackedFloat32Array) -> Array:
	var flow: Vector2 = surface.water_flows[reach] if reach < surface.water_flows.size() else Vector2.ZERO
	var turned: Vector2 = Vector2(flow.x, -flow.y).rotated(-float(way["turn"]))
	var marsh: bool = reach < surface.water_marsh.size() and surface.water_marsh[reach] == 1
	var sea: bool = reach < surface.water_sea.size() and surface.water_sea[reach] == 1
	var gravel: bool = not sea and not marsh and bool(way.get("gravel", false))
	return [WaterReachesScript.sheet_tint(turned, pace[reach] if reach < pace.size() else 0.0, 0.0, marsh),
		Vector2(1.0 if sea else 0.0, 0.0), Vector2(0.0, 1.0 if gravel else 0.0)]

static func add_water(water: Array, points: Array[Vector3], looks: Array) -> void:
	var level: float = 0.0
	var wet: Array = []
	for corner: int in range(3):
		if not (looks[corner] as Array).is_empty():
			wet = looks[corner]
			level += points[corner].y
	if wet.is_empty():
		return
	level /= 3 - looks.count([])
	var order: Array[int] = [0, 1, 2]
	if (points[1] - points[0]).cross(points[2] - points[0]).y > 0.0:
		order = [0, 2, 1]
	for corner: int in order:
		var own: Array = wet if (looks[corner] as Array).is_empty() else looks[corner]
		water[4].append(water[0].size())
		water[0].append(Vector3(points[corner].x, level, points[corner].z))
		water[1].append(own[0])
		water[2].append(own[1])
		water[3].append(own[2])

static func water_mesh(water: Array) -> ArrayMesh:
	if water.is_empty() or (water[0] as Array).is_empty():
		return null
	return WaterReachesScript.sheets_mesh(PackedVector3Array(water[0]), PackedColorArray(water[1]), PackedVector2Array(water[2]),
		PackedVector2Array(water[3]), PackedInt32Array(water[4]))

static func buried(way: Dictionary, field: SurroundField, points: Array[Vector3]) -> bool:
	var centre: Vector3 = (points[0] + points[1] + points[2]) / 3.0
	if (way["out"] as Vector2).dot(Vector2(centre.x, centre.z) - (way["mouth"] as Vector2)) < -0.001:
		return true
	if not field.voids.is_empty() and field.in_void(centre):
		return true
	for point: Vector3 in [points[0], points[1], points[2], centre]:
		var at := Vector2(point.x, point.z)
		if field.rock_stands(at) and (not is_wet(way) or point.y > float(way["floor"])):
			return true
		for room: Rect2 in way["rooms"]:
			if room.grow(-0.2).has_point(at):
				return true
	return false

static func make(ways: Array, ground: GroundHeight, field: SurroundField, seed: int) -> Array:
	var faces := SurroundFaces.new()
	var water: Array = [[], [], [], [], []]
	var pace := PackedFloat32Array() if ground.land.surface == null else WaterReachesScript.pace_of(ground.land.surface)
	for index: int in range(ways.size()):
		var way: Dictionary = ways[index]
		var earlier: Array = ways.slice(0, index)
		var apex: Vector2 = apex_of(way)
		var out: Vector2 = way["out"]
		var spots: Array[Vector3] = []
		var tints: Array[Color] = []
		var sheet: Array[Vector3] = []
		var looks: Array = []
		var wet: bool = is_wet(way)
		var own_look: Array = look_of(way, ground.land.surface, int(way["reach"]), pace) if wet else []
		for ring: int in range(RINGS + 1):
			var share: float = float(ring) / RINGS
			for slice: int in range(SLICES + 1):
				var angle: float = lerpf(-SPREAD, SPREAD, float(slice) / SLICES)
				var at: Vector2 = apex + out.rotated(angle) * reach_of(way, angle, seed) * share
				var edge: float = share
				if wet:
					at += out * maxf(-ahead_of(way, at), 0.0)
					for other: Dictionary in ways:
						if is_wet(other):
							edge = minf(edge, edge_of(other, at, seed))
				var laid: Vector2 = laid_at(way, ground, at, edge, ways)
				var slope: float = absf(height_at(way, ground, at + out, edge, ways) - laid.x)
				spots.append(Vector3(at.x, laid.x, at.y))
				tints.append(tint_at(way, ground, at, slope, 1.0 + 0.04 * RoomCeiling.lattice(seed, ring, slice)))
				sheet.append(Vector3(at.x, laid.y, at.y))
				looks.append([] if is_nan(laid.y) else own_look if wet else water_look(way, ground, at, pace))
		for ring: int in range(RINGS):
			for slice: int in range(SLICES):
				var near: int = ring * (SLICES + 1) + slice
				var far: int = near + SLICES + 1
				for corners: Array in [[near, far, far + 1], [near, far + 1, near + 1]]:
					var points: Array[Vector3] = [spots[corners[0]], spots[corners[1]], spots[corners[2]]]
					var centre: Vector3 = (points[0] + points[1] + points[2]) / 3.0
					if (points[1] - points[0]).cross(points[2] - points[0]).length() < 0.01:
						continue
					var taken: bool = earlier.any(func(other: Dictionary) -> bool: return within(other, Vector2(centre.x, centre.z), seed, 1.0, 0.0))
					if not taken and not buried(way, field, points):
						SurroundMesh.add_face(faces, points, [tints[corners[0]], tints[corners[1]], tints[corners[2]]], [], false)
						add_water(water, [sheet[corners[0]], sheet[corners[1]], sheet[corners[2]]], [looks[corners[0]], looks[corners[1]], looks[corners[2]]])
	return [faces.arrays(), water]
