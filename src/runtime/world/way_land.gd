class_name WayLand
extends RefCounted

const REACH: float = 40.0
const SPREAD: float = PI * 5.0 / 12.0
const SLICES: int = 40
const RINGS: int = 14
const MOUTH_MARGIN: float = 2.0
const EASE: float = 8.0
const RIM: float = 0.8
const CORE_FORWARD: float = 4.0
const SINK: float = 0.15
const RIM_SINK: float = 1.0
const STEEP: float = 0.55
const WOODED: float = 0.4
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
		var beyond: Rect2 = layout.rect_of(far)
		found.append({"mouth": mouth, "out": out, "half": absf(out.cross(rect.size)) * 0.5,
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
			tones.append([catalogue.layout.rect_of(id).get_center(), InstanceSurround.room_ground(catalogue, null, id)])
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

static func within(way: Dictionary, at: Vector2, seed: int, share: float, ahead: float) -> bool:
	var out: Vector2 = way["out"]
	if out.dot(at - (way["mouth"] as Vector2)) <= ahead:
		return false
	var from: Vector2 = at - apex_of(way)
	var angle: float = out.angle_to(from)
	return absf(angle) < SPREAD and from.length() < reach_of(way, angle, seed) * share

static func covers(ways: Array, at: Vector2, seed: int) -> bool:
	for way: Dictionary in ways:
		if within(way, at, seed, RIM, CORE_FORWARD):
			return true
	return false

static func world_point(way: Dictionary, at: Vector2) -> Vector2:
	return (way["anchor"] as Vector2) + (at - (way["mouth"] as Vector2)).rotated(float(way["turn"]))

static func height_at(way: Dictionary, ground: GroundHeight, at: Vector2, share: float) -> float:
	var there: Vector2 = world_point(way, at)
	var anchor: Vector2 = way["anchor"]
	var land: float = ground.land_at_point(there.x, there.y)
	var water: float = ground.water_over(there.x, there.y)
	if not is_nan(water):
		land = maxf(land, water)
	var forward: float = (way["out"] as Vector2).dot(at - (way["mouth"] as Vector2))
	var floor_y: float = float(way["floor"]) - SINK
	var height: float = floor_y + (land - ground.land_at_point(anchor.x, anchor.y)) * smoothstep(0.0, EASE, forward)
	return lerpf(height, floor_y - RIM_SINK, smoothstep(RIM, 1.0, share))

static func colour_at(way: Dictionary, ground: GroundHeight, at: Vector2, slope: float) -> Color:
	var there: Vector2 = world_point(way, at)
	if not is_nan(ground.water_over(there.x, there.y)):
		return GroundKinds.DEEP_SEA_COLOUR
	var sum := Color(0, 0, 0, 0)
	var weight: float = 0.0
	for tone: Array in way["tones"]:
		var pull: float = 1.0 / pow(maxf((tone[0] as Vector2).distance_to(there), 1.0), 4.0)
		sum += (tone[1] as Color) * pull
		weight += pull
	var colour: Color = sum / weight
	if ground.land.surface != null:
		var kind: Color = ground.land.surface.class_at(roundi(there.x / Grid.SIZE), roundi(-there.y / Grid.SIZE))
		colour = colour.lerp(Color(Vocab.ground_colour("FOREST")), clampf(kind.r / WOODED, 0.0, 1.0) * 0.7)
	return colour.lerp(Color(Vocab.ground_colour("MOUNTAINS")), smoothstep(STEEP, STEEP * 2.0, slope))

static func buried(way: Dictionary, field: SurroundField, points: Array[Vector3]) -> bool:
	var centre: Vector3 = (points[0] + points[1] + points[2]) / 3.0
	if (way["out"] as Vector2).dot(Vector2(centre.x, centre.z) - (way["mouth"] as Vector2)) < 0.0:
		return true
	if not field.voids.is_empty() and field.in_void(centre):
		return true
	for point: Vector3 in [points[0], points[1], points[2], centre]:
		var at := Vector2(point.x, point.z)
		if field.rock_stands(at):
			return true
		for room: Rect2 in way["rooms"]:
			if room.grow(-0.2).has_point(at):
				return true
	return false

static func make(ways: Array, ground: GroundHeight, field: SurroundField, seed: int) -> Array:
	var faces := SurroundFaces.new()
	for index: int in range(ways.size()):
		var way: Dictionary = ways[index]
		var earlier: Array = ways.slice(0, index)
		var apex: Vector2 = apex_of(way)
		var out: Vector2 = way["out"]
		var spots: Array[Vector3] = []
		var tints: Array[Color] = []
		for ring: int in range(RINGS + 1):
			var share: float = float(ring) / RINGS
			for slice: int in range(SLICES + 1):
				var angle: float = lerpf(-SPREAD, SPREAD, float(slice) / SLICES)
				var at: Vector2 = apex + out.rotated(angle) * reach_of(way, angle, seed) * share
				var height: float = height_at(way, ground, at, share)
				var slope: float = absf(height_at(way, ground, at + out, share) - height)
				spots.append(Vector3(at.x, height, at.y))
				tints.append(colour_at(way, ground, at, slope) * (1.0 + 0.04 * RoomCeiling.lattice(seed, ring, slice)))
		for ring: int in range(RINGS):
			for slice: int in range(SLICES):
				var near: int = ring * (SLICES + 1) + slice
				var far: int = near + SLICES + 1
				for corners: Array in [[near, far, far + 1], [near, far + 1, near + 1]]:
					var points: Array[Vector3] = [spots[corners[0]], spots[corners[1]], spots[corners[2]]]
					var centre: Vector3 = (points[0] + points[1] + points[2]) / 3.0
					var taken: bool = earlier.any(func(other: Dictionary) -> bool: return within(other, Vector2(centre.x, centre.z), seed, 1.0, 0.0))
					if not taken and not buried(way, field, points):
						SurroundMesh.add_face(faces, points, [tints[corners[0]], tints[corners[1]], tints[corners[2]]])
	return faces.arrays()
