class_name RoomGround
extends RefCounted

# The shape of the ground a room stands on where the solved surface owns it (R2, docs/tasks/archive/height-field/render.md; design/render.md
# sections 5 and 1): the bake's PLATE of the room, a blob at the room's floor whose radius for each of eight bearings is in
# surface.json (`plates`: {"f" floor, "c" centre in cells, "rim" the bake's rim, 32 radii in units from east, counter clockwise, "tilt"}).
# The client reads it through here and never reads side letters or rect edges to place things (surface.md section 6).
#
# What it is for: STAND content -- the slots the rules place landmarks, corner and centre pieces into, the spots people stand
# on -- is kept inside the plate (clip_slot()): a slot at 4.7 or 6.3 units that falls outside a mountain's plate would float over
# the land beside it. EDGE content -- stairwells, ways up and down, doors and entrances -- is not clipped: it stands on the plate's
# edge or in the corridor toward its target, facing it, on GroundHeight.at() with a footing (the user's rule, 2026-10-17, relayed
# by the coordinator), so RoomLayout leaves the ways' anchors where RoomWays put them -- but a way down's opening, whose lining goes down
# through the floor: it lies on the plate at the spot the bake decided (its way record, WayRules.fit_on_plate(): FIX.518, FIX.606, FIX.795), never through
# the face where the plate's edge drops.
#
# Without the bake's plates (a room the bake lists no plate for, MUME_SURFACE=all) every owned room has the STUB plate: a round plate of STUB_RADIUS.

## The radius of the stub plate, in units, and how far from the plate's rim a prop's middle is kept (its own radius, and a margin).
const STUB_RADIUS: float = 6.0
const PROP_RADIUS: float = 1.0
const RIM_MARGIN: float = 0.3

## The plate of a room, {"r": 8 radii, "c": the plate's centre in units east and north of the room's middle}, or {} where the surface
## does not own the room's ground (or the room has none).
## The centre is taken from the room's MIDDLE, the centre of its rectangle (the plate's own `middle`, which the bake measured `c`
## from, else MapLayout.centre_of()), never from the integer cell it stands in: a room a hand or a miniature put between cells
## (573 on adra) had its plate read up to half a cell off, and its stand point clipped to the far edge of the room (MAPEDIT.881:
## 2736 Edge of the Valley at [189.5, -69], the body put 6.3 east of its middle, almost off the east cliff).
static func plate_of(layout: MapLayout, id: String) -> Dictionary:
	var ground: GroundHeight = layout.ground
	if ground == null or not ground.owns_any() or ground.surface == null:
		return {}
	var entry: Variant = ground.surface.plates.get(id)
	return plate_from(entry if entry is Dictionary else {}, layout.centre_of(id))

## The plate of a surface.json `plates` entry (`entry`, {} for none: the STUB plate), its centre measured from the bake's `middle` (the
## room's rectangle's centre as the bake laid it), else from `centre`, the layout's MapLayout.centre_of() of the room, in cells.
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

## Whether a prop of `radius` standing at `at` (units east and north of the room's middle) lies on the plate.
static func holds(plate: Dictionary, at: Vector2, radius: float = PROP_RADIUS) -> bool:
	var offset: Vector2 = at - (plate["c"] as Vector2)
	return offset.length() + radius <= PlateRim.radius_toward(plate["r"], offset.angle()) - RIM_MARGIN + 0.0001

## A slot moved inward along its bearing from the plate's centre until a prop of PROP_RADIUS stands on the plate with RIM_MARGIN
## to spare: the slot itself where it does already. Stand content only.
static func clip_slot(plate: Dictionary, at: Vector2) -> Vector2:
	var centre: Vector2 = plate["c"]
	var offset: Vector2 = at - centre
	var reach: float = maxf(PlateRim.radius_toward(plate["r"], offset.angle()) - RIM_MARGIN - PROP_RADIUS, 0.0)
	if offset.length() <= reach:
		return at
	return centre + offset.normalized() * reach

## How far inside the plate's rim a way down's opening is kept (the ONE plate margin: WayRules.fit_on_plate() stands a way down where its
## plate holds the opening so, FIX.606, FIX.795).
const HOLE_MARGIN: float = 0.5

## Whether a way down's opening `outline` (its record's `opening`: east and north of the room's middle, x0 y0 x1 y1 as a Rect2 of
## position (x0, y0) and end (x1, y1)) lies on `plate`, HOLE_MARGIN inside the rim: its corners and the middles of its sides.
static func opening_on(plate: Dictionary, outline: Rect2) -> bool:
	var a: Vector2 = outline.position
	var b: Vector2 = outline.end
	for point: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), Vector2((a.x + b.x) * 0.5, a.y), Vector2(b.x, (a.y + b.y) * 0.5),
			Vector2((a.x + b.x) * 0.5, b.y), Vector2(a.x, (a.y + b.y) * 0.5)]:
		var edge: Vector2 = point - (plate["c"] as Vector2)
		if edge.length() + HOLE_MARGIN > PlateRim.radius_toward(plate["r"], edge.angle()):
			return false
	return true

## Whether room `id` is a marsh (FIX.547, the one marsh rule, bake/marsh.py marsh_rooms()): a SHALLOW room MARSH_FROM marshy or more
## (GroundEdges.marshiness()), or a room of the open land the bake lists in heights.json `marsh_land` (a field, a wood or scrub named for one).
const MARSH_FROM: float = 0.5
static func is_marsh(catalogue: MapCatalogue, id: String) -> bool:
	if GroundEdges.marshiness(catalogue, id) >= MARSH_FROM:
		return true
	var story: Variant = BakeFolder.heights_of() if BakeFolder.story_on() else null
	return story is Dictionary and ((story as Dictionary).get("marsh_land", []) as Array).has(id)
