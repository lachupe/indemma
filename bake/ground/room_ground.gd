class_name RoomGround
extends RefCounted


const STUB_RADIUS: float = 6.0
const PROP_RADIUS: float = 1.0
const RIM_MARGIN: float = 0.3

static func plate_of(layout: MapLayout, id: String) -> Dictionary:
	var ground: GroundHeight = layout.ground
	if ground == null or not ground.owns_any() or ground.surface == null:
		return {}
	var entry: Variant = ground.surface.plates.get(id)
	return plate_from(entry if entry is Dictionary else {}, layout.centre_of(id))

static func plate_from(entry: Dictionary, centre: Vector2) -> Dictionary:
	var radii: Array = entry.get("rim", [])
	var at: Array = entry.get("c", [])
	if radii.size() == PlateRim.BEARINGS and at.size() == 2:
		var middle: Array = entry.get("middle", [centre.x, centre.y])
		return {"r": PackedFloat32Array(radii), "c": Vector2(float(at[0]) - float(middle[0]), float(at[1]) - float(middle[1])) * Grid.SIZE}
	var stub := PackedFloat32Array()
	stub.resize(PlateRim.BEARINGS)
	stub.fill(STUB_RADIUS)
	return {"r": stub, "c": Vector2.ZERO}

static func holds(plate: Dictionary, at: Vector2, radius: float = PROP_RADIUS) -> bool:
	var offset: Vector2 = at - (plate["c"] as Vector2)
	return offset.length() + radius <= PlateRim.radius_toward(plate["r"], offset.angle()) - RIM_MARGIN + 0.0001

static func clip_slot(plate: Dictionary, at: Vector2) -> Vector2:
	var centre: Vector2 = plate["c"]
	var offset: Vector2 = at - centre
	var reach: float = maxf(PlateRim.radius_toward(plate["r"], offset.angle()) - RIM_MARGIN - PROP_RADIUS, 0.0)
	if offset.length() <= reach:
		return at
	return centre + offset.normalized() * reach

const HOLE_MARGIN: float = 0.5

static func opening_on(plate: Dictionary, outline: Rect2) -> bool:
	var a: Vector2 = outline.position
	var b: Vector2 = outline.end
	for point: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), Vector2((a.x + b.x) * 0.5, a.y), Vector2(b.x, (a.y + b.y) * 0.5),
			Vector2((a.x + b.x) * 0.5, b.y), Vector2(a.x, (a.y + b.y) * 0.5)]:
		var edge: Vector2 = point - (plate["c"] as Vector2)
		if edge.length() + HOLE_MARGIN > PlateRim.radius_toward(plate["r"], edge.angle()):
			return false
	return true

const MARSH_FROM: float = 0.5
static func is_marsh(catalogue: MapCatalogue, id: String) -> bool:
	if GroundEdges.marshiness(catalogue, id) >= MARSH_FROM:
		return true
	var story: Variant = BakeFolder.heights_of() if BakeFolder.story_on() else null
	return story is Dictionary and ((story as Dictionary).get("marsh_land", []) as Array).has(id)
