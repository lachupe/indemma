extends RefCounted

# The queries of the ground between rooms the solve raised or sank: what a room's relief is at a point, which sides have a
# face, a ledge or an easing, the controls a room's floor is laid with. The solve itself, which works out the raised rooms
# of the spaces (instances, patches, miniatures), is SpaceElevation (src/shared/map/height/space_elevation.gd).

# Since the height field's step 2b (docs/tasks/archive/height-field/SPEC.md section 2) this solves the frames of the SPACES only
# (instances, patches, a miniature solved in its own frame): no pair of rooms of the world's frame is raised, whatever
# follows describes. The world stands on the grid (GroundHeight) and the bake's heights.json; a way up or down between two
# rooms of the world is a constraint the bake enforces (step 3), and on_grid() rooms have no controls, face or plinth.
#
# Raised rooms: where MMapper drew two rooms beside each other on one level although a way up or
# down joins them, the upper one is lifted a little off the level instead -- a scarp's edge over
# the foot of the scarp, a ledge, a ramp in a cave, a platform up a tree -- and the ground of both
# is shaped so that it runs on as a slope where an exit joins them along the ground, and stops at a
# face of rock where nothing does. It is the "tall rock the exit is on" of At the Foot of the Scarp.
#
# Worked out at every load, on the loader thread, from the map and the layout's frames
# (MapLayout), for every up or down exit between two rooms of one frame standing on one level of
# it 1 to NEAR cells apart. A pair the layout already stacks -- the storeys of a local space -- is
# not on one level of its frame, and a way into or out of a space joins two frames, so neither is
# counted: those are the spaces' to draw.
#
# The pairs joined into groups are solved group by group, by least squares: every way up asks for
# its upper room's floor to stand its step over its lower room's, the land under both included, so
# that the raising makes up only what the land does not give, and at most HAND_REACH where the land falls
# against the way (the land draws many a summit in a hollow); every exit along the ground inside the group
# asks, more softly, for its two rooms to stand at one height, and the group then stands so that the
# lowest of its rooms that open onto the level world along the ground is at the level's own height.
# A loop of ways that cannot close keeps the nearest solution there is and says which ways it could
# not give their step. The step is read from the words of the two rooms of each way, and the group
# takes the strongest any of its ways has, since its ways are one scarp or one lake -- a cliff or a
# scarp 3.0 units, a ledge, a rock or a climb 2.5, a hill 2.0, a slope 1.5, 2.0 when the words say
# nothing; a ramp underground is half a storey, a shaft or a tree a whole one. Rooms of the very same
# name joined along the ground to a raised room are raised with it: the rest of the scarp's edge.
#
# The kinds are the survey's (docs/current/map-layout.md, "Where spaces come from"): outdoor terrain
# steps, ramps and shafts underground, trees, cave mouths and water are raised or sunk here; a
# storey left flat indoors, a built stair or wall walk, the way into a building, its cellar and its
# roof are a whole storey of a building and are left to a local space to stack.
#
# Every height says why it is what it is: the words and the rule that gave it, or that a hand set it
# in the overlay -- a room's `elevation`, in room units, or `elevation: null` to keep it on its level.
# Nothing is stored that the map and the overlay do not already say.
#
# No scene nodes: it runs on the loader thread with the catalogue, the overlay and the layout of the
# spaces, and its regular expressions are its own, so nothing is shared with the main thread.

## How far apart two rooms on one level may stand, in cells of their frame, for a way up or down
## between them to be a step of the ground and not the way to a storey somewhere else.
const NEAR: int = 3
## A whole storey, as Grid.LEVEL_HEIGHT, and half of one.
const STOREY: float = Grid.LEVEL_HEIGHT
const RAMP: float = STOREY * 0.5
## Two heights nearer than this are one.
const SAME: float = 0.05
## What a way up or down between two rooms of the grid is drawn as by its rise (grid_ledge()): a slope up to GRID_WALK (the bake's step_max),
## steps cut into the slope up to GRID_STEEP (climb_max), over that the face's zigzag.
const GRID_WALK: float = 2.4
const GRID_STEEP: float = 6.9
## Where two rooms side by side stand more than twice this apart, the land under them included, and
## no exit joins them, or a room and the land in the cell beside it do, they meet at a face of rock
## rather than a slope: halfway to a floor thirty units off, a room's ground stood up as a sheet into
## the sky. In the mountains rooms side by side stand fifty units apart and more.
const CLIFF: float = 5.0
## Whether a room's rectangle is whole cells of its frame, its edges on the cells' edges (MapLayout.rect_of()).
static func whole_cells(layout: MapLayout, id: String) -> bool:
	var rect: Rect2 = layout.rect_of(id)
	for value: float in [rect.position.x + 0.5, rect.position.y + 0.5, rect.size.x, rect.size.y]:
		if absf(value - roundf(value)) > 0.001:
			return false
	return true
## How far from its middle lines a room of water lies level (lift_at()): with the ground eased all the way to the
## middle, the water gently sloping from one room of a river to the next stood 0.15 over its floor where a swimmer
## comes down to it from the bridge over the Nen-i-Sul (5375, under_bridge_smoke).
const LEVEL_MIDDLE: float = 4.4
## How far a room may stand off its level, in room units: two storeys. A hand may raise or sink a room so
## far and no further, a group of raised rooms that climbs more is a stack of storeys left to a local space,
## and a way between rooms of two frames is walked only between doors no further apart in height
## (MapLayout.WALK_RISE).
const HAND_REACH: float = 2.0 * Grid.LEVEL_HEIGHT
## The kinds of group, as the survey named them, and whether they are raised here or left to a
## local space.
const KINDS: Dictionary = {
	"terrain": {"title": "outdoor terrain step", "raised": true},
	"ramp": {"title": "underground ramp", "raised": true},
	"shaft": {"title": "underground shaft", "raised": true},
	"tree": {"title": "tree", "raised": true},
	"cave": {"title": "cave mouth", "raised": true},
	"water": {"title": "water", "raised": true},
	"storey": {"title": "indoor storey left flat", "raised": false},
	"built": {"title": "built stair or wall in the open", "raised": false},
	"entrance": {"title": "building entrance up or down", "raised": false},
	"cellar": {"title": "cellar or crypt under a building", "raised": false},
	"roof": {"title": "roof or balcony", "raised": false},
}


# --- For the ground and the boundaries --------------------------------------------------------

## Whether a room stands on the grid (GroundHeight): in the world's frame, on its storey 0. Its ground is the grid's and
## no room's raising or neighbour's floor shapes it (SPEC section 2); every other room, an instance's or a storey's, keeps
## the ground controls() and across() work out.
static func on_grid(layout: MapLayout, id: String) -> bool:
	return layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0

## What lies across one side of a room for its ground: the room of its frame there, how much higher
## its floor stands, whether an exit either way across that side joins the two, and so whether the
## ground runs on over the side as a slope or stops at a face. {} where no room stands across it. `on` is the layout
## asked, the catalogue's where null: a layout laid out again on a worker is not the catalogue's yet (package 1.12c).
static func across(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	if not BuildClock.on:
		return _across_body(catalogue, id, side, on)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _across_body(catalogue, id, side, on)
	BuildClock.leave(&"MapElevation.across", clock_at)
	return result

static func _across_body(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	# The grid is the ground of the world's storey 0 (SPEC section 2): no face, plinth or ledge stands on a cell's line there.
	if on_grid(layout, id):
		return {}
	var beyond: Array = layout.beside(id, side)
	if beyond.is_empty():
		return {}
	# The room whose floor this one meets there (MapLayout.facing_in()), as the ground reads it: where a river runs under
	# a bridge, the river for the water on its course and the deck for its banks. The first of the cell was the bridge,
	# and A Natural Bridge (7014), raised 3.57 by the solve, stood the river either side of it under a face of rock 7.6
	# and 8.8 high across the water at the bridge's cell: "a big grey slab" (the user's bridge survey, 2026-09-30).
	var other: String = LayoutLand.facing_in(layout, id, beyond)
	# `rise` is the raising's alone, which is what makes a face; `ground` is where the other floor
	# stands, the land under it included (the world surface), which is how high a face reaches.
	var rise: float = layout.ground.raise_of(other) - layout.ground.raise_of(id)
	var ground: float = layout.ground.room_floor(other) - layout.ground.room_floor(id)
	# A climb left as a slope (eased_between()) joins the two as an exit along the ground does: the ground runs on.
	var joined: bool = joined_across(catalogue, id, side, other) or eased_between(layout, id, other) \
		or squeezed(catalogue, id, other, layout)
	# A ledge between the two (ledge_between()): its face stands at the side whatever gives the rise, the land too.
	var ledge: bool = ledge_between(layout, id, other)
	var cliff: bool = not joined and (absf(ground) > face_step(layout, id, other) or ledge)
	# Whether a way up or down, either way, joins the two: the way climbs the face between them.
	var climb: bool = false
	for direction: String in ["up", "down"]:
		climb = climb or other in ExitRule.of_room(catalogue.rooms, id, direction) or id in ExitRule.of_room(catalogue.rooms, other, direction)
	# A bridge over the river run under it lays no ground of its own (MapTerrain.build()): across a side with no way
	# over it lies open air over the water, not a face down from the deck; the river meets the water beside it.
	var open_air: bool = not joined and not LayoutLand.river_under(layout, id).is_empty()
	return {"room": other, "rise": rise, "ground": ground, "joined": joined, "face": not joined and not open_air and (absf(rise) > SAME or cliff),
		# `held` and `plinth` are the world's open-land walls and plinths (SPEC section 2: the grid's band or cliff has none);
		# the keys stay for the readers.
		"climb": climb, "held": "", "plinth": false, "ledge": ledge,
		# Whether one of the two has a climb of the overlay's (a ledge, a bank): every face of such a room is drawn as
		# the cliff its ledge climbs is (MapRoomView.build_face()), not as a plain slab.
		"rocky": ledge or LayoutLand.has_ledge(layout, id) or LayoutLand.has_ledge(layout, other)}

## How far apart two rooms side by side may stand, the land under them included, and no exit joining them, before
## they meet at a face of rock rather than a slope (across(), continuous()): twice CLIFF, and LAND_FACE between two rooms
## of natural ground on the land that are not raised -- `other` "" for the land where no room stands -- whose step is
## the land's own. At twice CLIFF the Top of the Downs (118020), 11 over the field north of it on the land, stood over
## it on a flat dark wall of rock 11 high, and so did hilltops map-wide ("This view is quite broken", the user,
## 2026-09-30); run as ground from room to room (lift_at()), such a step rises at most LAND_FACE / 16, 45 degrees.
##
## In rock country it stays twice CLIFF: where either of the two (the room alone, against the land) is ROCK_FACE_TERRAIN,
## a step of more than 2 * CLIFF with no exit joining them is a face (the cliff the mountain block draws), not the room's
## own floor shaped up to its neighbour. Rocky Path (8283, 8293) stood 15.81 and 15.88 under Trail on a Mountainside
## (8285) at the Slag Pit, just under LAND_FACE, and each floor was a ruled 45-degree plane as wide as the room, its
## texture stretched up it ("Let it be a cliff, nice looking one, with natural sides and natural rock and no straight
## lines", the user, 2026-10-02). Hills, fields, forest, brush and roads keep LAND_FACE (the Downs). Joined rooms run on
## as a slope at any step, as before; a ledge stands at a face at any step, as before.
const LAND_FACE: float = 16.0
const LAND_FACE_TERRAIN: Array[String] = ["MOUNTAINS", "HILLS", "FIELD", "FOREST", "BRUSH", "ROAD"]
const ROCK_FACE_TERRAIN: Array[String] = ["MOUNTAINS"]
## The step past which rock country (ROCK_FACE_TERRAIN) with no exit joining meets at a face: twice CLIFF, as any
## room that is not natural ground.
const ROCK_FACE: float = 2.0 * CLIFF
static func face_step(layout: MapLayout, id: String, other: String) -> float:
	var terrains: Array[String] = []
	for room: String in [id, other]:
		if room.is_empty():
			continue
		if layout.frame_of(room) != MapLayout.WORLD or absf(layout.ground.raise_of(room)) > SAME:
			return 2.0 * CLIFF
		terrains.append(layout.terrain_of(room))
	var rock: bool = false
	for terrain: String in terrains:
		if not terrain in LAND_FACE_TERRAIN:
			return 2.0 * CLIFF
		rock = rock or terrain in ROCK_FACE_TERRAIN
	return ROCK_FACE if rock else LAND_FACE

## The cliff a face is drawn as (MapRoomView.build_cliff(), which takes these as its own): its foot stands out towards the
## lower room by CLIFF_REACH.x and CLIFF_REACH.y for every unit of the gap, CLIFF_REACH.z at the most, and its rim
## CLIFF_FORWARD at the most; on the upper ground the rock goes back from the rim as a shoulder, CLIFF_SHOULDER deep
## (least, most; 0.6 and a quarter of the gap, CLIFF_SHOULDER_PLAIN of the most under no crest); over a fall the foot
## stands out FALL_REACH at the most. Here so that the ways (RoomWays.wall_depths(), face_depth()) keep clear of the
## same rock the room draws.
const CLIFF_REACH: Vector3 = Vector3(0.6, 0.2, 4.0)
const CLIFF_FORWARD: float = 1.8
const CLIFF_SHOULDER: Vector2 = Vector2(0.8, 4.0)
const CLIFF_SHOULDER_PLAIN: float = 0.8
const FALL_REACH: float = 1.0
## How much further than the rock a way keeps from a face: the scree and boulders at its foot and the crest's wander.
const FACE_CLEAR: float = 0.3

## Whether the way up between two rooms side by side is drawn as a ledge (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"; Solver.border_ways()
## marks it): the side they share is then a face from the lower floor to the upper, which the ledge climbs, where
## the ground would have run on as a slope had the land given the rise.
static func ledge_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LayoutLand.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LayoutLand.border_way(layout, str(pair[0]), "up")
		if bool(way.get("ledge", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false

## Whether the way up between two rooms side by side is a climb left as a slope (RoomWays.LEDGE_KINDS "slope";
## Solver.border_ways() marks it `eased`): no ledge and no face, the ground of the two runs on over the side they
## share as it does where an exit along the ground joins them, whatever raised the upper one.
static func eased_between(layout: MapLayout, id: String, other: String) -> bool:
	if not LayoutLand.has_ledge(layout, id):
		return false
	for pair: Array in [[id, other], [other, id]]:
		var way: Dictionary = LayoutLand.border_way(layout, str(pair[0]), "up")
		if bool(way.get("eased", false)) and str(way.get("to", "")) == str(pair[1]):
			return true
	return false

## FIX.36 (1), the user (2026-10-03): "If it's just one room, it should be in stead squeezed on the trail / land of the
## parent room, most of the time. Otherwise the cliff." Whether the ground runs on between two rooms side by side because
## one of them is a lone mild miniature (ReliefScale.lone(): drawn smaller, with no other beside it on its storey): such a
## room is a stretch of the trail or the slope round it, not a plateau of its own, so it stands on no face -- its ground
## runs on into the ground of the rooms beside it as a slope, as two rooms an exit joins do (across() `joined`,
## controls()), however high the step, and the faces, the slab's straight edge on the cell's line and the ribs at its
## corners go. Not where something climbs between the two -- a ledge (ledge_between()) or a way up or down -- whose face
## the climb needs, nor beside a built room or a miniature's (holds_level()), whose level floor keeps its wall. A group of
## mild miniatures (two or more beside each other) is not squeezed: its faces take the cliff look (GroundEdges.cliff_room()).
static func squeezed(catalogue: MapCatalogue, id: String, other: String, on: MapLayout = null) -> bool:
	var layout: MapLayout = on if on != null else catalogue.layout
	if other.is_empty() or not (ReliefScale.lone(layout, id) or ReliefScale.lone(layout, other)):
		return false
	if holds_level(layout, id) or holds_level(layout, other) or ledge_between(layout, id, other):
		return false
	for direction: String in ["up", "down"]:
		if other in ExitRule.of_room(catalogue.rooms, id, direction) or id in ExitRule.of_room(catalogue.rooms, other, direction):
			return false
	return true

## Whether an exit across `side` of a room leads to `other`, or one of `other`'s leads back across
## the same side: the opening MapPresentation.boundary() draws there.
static func joined_across(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	return other in ExitRule.of_room(catalogue.rooms, id, Grid.SIDES[side]) \
		or id in ExitRule.of_room(catalogue.rooms, other, Grid.SIDES[(side + 2) % 4])

## Whether the ground runs on from a room across `side` into `other`: joined there, or raised alike
## and near enough in height (CLIFF) for a slope between them.
static func continuous(catalogue: MapCatalogue, id: String, side: int, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if joined_across(catalogue, id, side, other) or eased_between(layout, id, other) or squeezed(catalogue, id, other):
		return true
	if ledge_between(layout, id, other):
		return false
	return absf(layout.ground.raise_of(other) - layout.ground.raise_of(id)) < SAME \
		and absf(layout.ground.room_floor(other) - layout.ground.room_floor(id)) <= face_step(layout, id, other)

## How the ground of a raised room, or of a room beside one, lies: nine heights relative to its own
## floor -- its middle, the middle of each side (west, north, east, south) and each corner
## (north-west, north-east, south-east, south-west) -- or nothing where it is level.
##
## A side the ground runs on across stands halfway between the two floors, so both rooms work out
## the same height for it; a face stands at the room's own floor. A corner stands at the mean of the
## floors of every room round it the ground runs on between, which is again the same for all of
## them. See lift_at().
static func controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	if on_grid(layout, id):
		return PackedFloat32Array()
	var land: bool = layout.has_land()
	if not layout.has_elevation() and not land:
		return PackedFloat32Array()
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	# Heights are of whole floors: the land under a room of the world (the world surface) and its
	# own raising. Whether the ground runs on across a side is still the raising's business alone
	# (continuous()), so the land never makes a face.
	var raised: float = layout.ground.raise_of(id)
	var own: float = layout.ground.room_floor(id)
	# A street, a hall or a tunnel keeps a level floor on the land (level_floor()), as a miniature's room
	# does anywhere (holds_level()): the ground round it meets that floor at the edge instead.
	if holds_level(layout, id):
		return PackedFloat32Array()
	# Water lies flat: it runs on into the water beside it, sloping gently down its course, but never
	# climbs its banks, which come down to meet it at the waterline instead.
	var watery: bool = water_level(layout, id)
	var ground_of: Dictionary = {"own": own, "watery": watery}
	# A room not of one whole cell, or with one round it, reads the rooms round it by point, a side at a time
	# (controls_by_point()): read by cell, such a room could find itself across its own side.
	if not by_cell(layout, id):
		return controls_by_point(catalogue, id, ground_of)
	# The first room of each of the nine cells, (dy + 1) * 3 + (dx + 1), dx east and dy north.
	var around: Array[String] = []
	var any: bool = land or absf(raised) > 0.0001
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			if dx == 0 and dy == 0:
				room = id
			around.append(room)
			if not room.is_empty() and absf(layout.ground.raise_of(room)) > 0.0001:
				any = true
	if not any:
		return PackedFloat32Array()
	var edges: Array[float] = []
	for side: int in range(4):
		var index: int = [3, 7, 5, 1][side]
		edges.append(side_height(catalogue, id, side, around[index], layout.around_cell(id, index % 3 - 1, index / 3 - 1), ground_of))
	# Each corner: this room, the room across the first side, the one across the second, and the one
	# on the diagonal, with the two sides of this room that meet there.
	var corners: Array[float] = []
	for corner: Array in [[3, 7, 6, 0, 1], [5, 7, 8, 2, 1], [5, 1, 2, 2, 3], [3, 1, 0, 0, 3]]:
		# The rooms across the corner's two sides at that corner and on its diagonal: those at that end of the
		# sides of a room drawn over several cells (MapLayout.corner_cell()), round its cell for one of one.
		var dx: int = int(corner[2]) % 3 - 1
		var dy: int = int(corner[2]) / 3 - 1
		var corner_cells: Array[Vector3i] = [layout.corner_cell(id, dx, dy, Vector2i(dx, 0)),
			layout.corner_cell(id, dx, dy, Vector2i(0, dy)), layout.corner_cell(id, dx, dy, Vector2i(dx, dy))]
		var at_corner: Array[String] = []
		for there: Vector3i in corner_cells:
			at_corner.append(standing_in(layout, layout.rooms_at(frame, there), ""))
		corners.append(corner_height(catalogue, id, at_corner, corner_cells, int(corner[3]), int(corner[4]), ground_of))
	var result := PackedFloat32Array([0.0, edges[0], edges[1], edges[2], edges[3],
		corners[0], corners[1], corners[2], corners[3]])
	# A bank of a bridge's deck holds the deck's height along its side under the deck's whole width (abutment()).
	for side: int in range(4):
		var index: int = [3, 7, 5, 1][side]
		if abutment(catalogue, id, side, around[index], watery):
			# The corners at the side's two ends, along it as side_lift() reads it: the north or west one first.
			var ends: Array[float] = [corners[[0, 0, 1, 3][side]], corners[[3, 1, 2, 2][side]]]
			result.append_array(PackedFloat32Array([side + ABUTMENT_CODE, -8.0, -ABUTMENT_HALF, 0.0, ends[0], edges[side],
				side + ABUTMENT_CODE, -ABUTMENT_HALF, ABUTMENT_HALF, 0.0, edges[side], edges[side],
				side + ABUTMENT_CODE, ABUTMENT_HALF, 8.0, 0.0, edges[side], ends[1]]))
	return kept_controls(result, raised)

## How far either way from the middle of a bank's side a bridge's deck stands on the ground at the deck's height
## (abutment()): the deck's half width (RoomWays.DECK_WIDTH, the rule's, which RoomObjectView builds the deck to) and a
## little more.
const ABUTMENT_HALF: float = RoomWays.DECK_WIDTH / 2.0 + 0.3
## A stretch of a side (controls_by_point()) coded side + ABUTMENT_CODE runs from its one end's height to the other's
## eased (side_lift()), rather than out from a middle as a stretch between two rooms does: a plateau, or a bank dropping
## off one.
const ABUTMENT_CODE: int = 4

## Whether the side `side` of room `id` is a bank a bridge's deck stands on, `other` across it: dry ground across
## which the bridge is raised over the river run under it (MapLayout.place_under_bridges()) or stood at its banks
## over its own water (MapLayout.set_decks()), or any other bridge (MapLayout.is_bridge()). The bank there meets the deck at its middle and the water at the
## corners, and between ran up to the deck only within LIFT_FLAT of the middle, so that the deck, 13 of the 16
## wide, stood out over low ground past the land coming up to it: "The bridge is too wide for the land - it sticks
## out on the sides. either bridge has to be smaller or land wider" -- both a bit (the user, 2026-09-30). Its side
## is held at the deck's height under the whole deck and a little past it, ABUTMENT_HALF either way, and falls to
## its corners over what is left, as a bridge's abutment does; the corners, which the water round them holds at its
## level, stay (corner_height()).
static func abutment(catalogue: MapCatalogue, id: String, side: int, other: String, watery: bool) -> bool:
	if watery or other.is_empty():
		return false
	var layout: MapLayout = catalogue.layout
	if LayoutLand.river_under(layout, other).is_empty() and not layout.is_deck(other) and not layout.is_bridge(other):
		return false
	return continuous(catalogue, id, side, other)

## A raised room keeps its nine even where they are all level, so that its ground is shaded by how high it
## stands (MapTerrain.relief_mesh()); any other room keeps them only where one is off its floor.
static func kept_controls(result: PackedFloat32Array, raised: float) -> PackedFloat32Array:
	if absf(raised) > 0.0001:
		return result
	for value: float in result:
		if absf(value) > 0.0001:
			return result
	return PackedFloat32Array()

## The room standing in `there` (a cell's list, or the rooms holding a point) whose floor the ground of `asker`
## meets across its side, or with `asker` "" at a corner of it (MapLayout.facing_in()): the first, or where a
## river runs under a bridge there, the river for the water on its course and at every corner, the deck for
## its banks. Taking the bridge as its neighbour, the Water either side of the Bridge over the Water climbed two
## units to meet the deck and was seen "flowing upwards"; open water alone was sent to the river then, and the
## ford south of the Nen-i-Sul bridge, shallows, still climbed.
static func standing_in(layout: MapLayout, there: Array, asker: String) -> String:
	return LayoutLand.facing_in(layout, asker, there)

## How high, off the room's own floor, its ground stands at a side where `other` stands across it, or nobody
## ("") with `beyond` the cell there: halfway to a floor the ground runs on to, the room's own floor at a face,
## a bridge's deck or a street's floor. `ground_of`: the room's "own" floor, and whether it is "watery" (controls()).
## Both rooms of a side work it out alike.
static func side_height(catalogue: MapCatalogue, id: String, side: int, other: String, beyond: Vector3i, ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var own: float = ground_of["own"]
	var watery: bool = ground_of["watery"]
	# Nobody across: a room of an instance or a storey has no land beside it to run on to.
	if other.is_empty():
		return 0.0
	if not continuous(catalogue, id, side, other):
		return 0.0
	if not watery and (holds_level(layout, other) or not LayoutLand.river_under(layout, other).is_empty() or layout.is_deck(other)
			or layout.is_bridge(other)):
		# A bridge raised over the river run under it (the bake's BRIDGE_CLEARANCE, bake/settle.py), or standing at its banks
		# over its own water (MapLayout.set_decks()), lays no ground to meet halfway: the bank comes up to its
		# deck, as a street's floor is met at its edge. The water beside it, or beside a quay or a street,
		# keeps its level (below). And so at any other bridge (MapLayout.is_bridge(), TODO FIX.84): met halfway, the
		# deck of the Bridge in the Pass (15265) stood 2.2 over the trail at one end and 2.8 inside the slope at the
		# other, and 18 more of the world's 39 bridges with no river under them stood a step off a bank.
		return layout.ground.room_floor(other) - own
	if watery != water_level(layout, other):
		# Water and a bank meet at the water's level.
		return 0.0 if watery else layout.ground.room_floor(other) - own
	return (layout.ground.room_floor(other) - own) * 0.5

## How high, off the room's own floor, its ground stands at a corner: `at_corner` the rooms across its first
## side there, across its second and on the diagonal ("" for nobody), `corner_cells` their cells, `first_side`
## and `second_side` the room's two sides that meet there. The mean of the floors round it the ground runs on
## between, and of the land where nobody stands, or the level a street, water or a footprint holds it at: the
## same for every room round the corner.
static func corner_height(catalogue: MapCatalogue, id: String, at_corner: Array[String], corner_cells: Array[Vector3i],
		first_side: int, second_side: int, ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var own: float = ground_of["own"]
	var watery: bool = ground_of["watery"]
	var first: String = at_corner[0]
	var second: String = at_corner[1]
	var diagonal: String = at_corner[2]
	var links: Array[Array] = [[id, first_side, first], [id, second_side, second],
		[first, second_side, diagonal], [second, first_side, diagonal]]
	var reached: Dictionary[String, bool] = {id: true}
	var grew: bool = true
	while grew:
		grew = false
		for link: Array in links:
			var a: String = link[0]
			var b: String = link[2]
			if a.is_empty() or b.is_empty() or reached.has(a) == reached.has(b):
				continue
			var from: String = a if reached.has(a) else b
			var to: String = b if reached.has(a) else a
			var side: int = int(link[1]) if from == a else (int(link[1]) + 2) % 4
			if continuous(catalogue, from, side, to):
				reached[to] = true
				grew = true
	# A level floor (holds_level()) at the corner holds it at its height; otherwise the corner is the mean of the floors
	# round it.
	var held: float = NAN
	for room: String in reached:
		if holds_level(layout, room) and not watery:
			held = layout.ground.room_floor(room)
			break
	# Water at a corner holds it at the water's level, the mean where more than one water room meets.
	if is_nan(held):
		var water_total: float = 0.0
		var water_rooms: int = 0
		for room: String in reached:
			if water_level(layout, room):
				water_total += layout.ground.room_floor(room)
				water_rooms += 1
		if water_rooms > 0 and water_rooms < reached.size():
			held = water_total / water_rooms
	if not is_nan(held):
		return held - own
	var total: float = 0.0
	for room: String in reached:
		total += layout.ground.room_floor(room)
	return total / reached.size() - own

## Whether a room's ground reads the rooms round it by cell, as it always did: a room of one whole cell with only
## rooms of whole cells in the nine cells round it. Any other reads them by point (controls_by_point()).
static func by_cell(layout: MapLayout, id: String) -> bool:
	if layout.data_cache != null:
		return layout.data_cache.by_cell(layout, id)
	if not BuildClock.on:
		return _by_cell_body(layout, id)
	var clock_at: int = BuildClock.enter()
	var result: bool = _by_cell_body(layout, id)
	BuildClock.leave(&"MapElevation.by_cell", clock_at)
	return result

static func _by_cell_body(layout: MapLayout, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	if not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(cell)):
		return false
	var frame: StringName = layout.frame_of(id)
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(dx, dy, 0)):
				if not whole_cells(layout, str(other)):
					return false
	return true

## How far off a side a point is looked at to find who stands across it or at a corner, in cells: past the gap
## two rooms beside each other may leave (MapLayout.BESIDE_GAP).
const PROBE: float = 0.03

## The rooms of a frame's storey whose rectangles hold a point, in the order of its cell's list.
static func rooms_holding(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	if not BuildClock.on:
		return _rooms_holding_body(layout, frame, storey, point)
	var clock_at: int = BuildClock.enter()
	var result: Array = _rooms_holding_body(layout, frame, storey, point)
	BuildClock.leave(&"MapElevation.rooms_holding", clock_at)
	return result

static func _rooms_holding_body(layout: MapLayout, frame: StringName, storey: int, point: Vector2) -> Array:
	var found: Array = []
	for other: Variant in layout.rooms_at(frame, RectIndex.cell_at(point, storey)):
		if layout.rect_of(str(other)).has_point(point):
			found.append(other)
	return found

## The nine of controls() for a room not of one whole cell, or with one round it, read by point; after them, for
## each side not met along its whole length by one room (or by nobody), the stretches the rooms across cut it into,
## each [side, from, to, its middle's height, its ends' heights], along the side in the room's own units (x east
## for a north or south side, z south for a west or east one), heights off the room's floor (lift_at()). A stretch
## is a pair's: its middle stands at side_height() between the two, each end at the height of that point
## (corner_height() of the four rooms round it), so both rooms of a side, whatever their sizes and wherever the
## stretch lies along each one's side, work out one height for every point of it. Two rooms 0.75 wide in different
## cells read each other's cell, which held themselves too, and stood a third of a unit apart at the side between
## them: a faint straight change of shading along it.
static func controls_by_point(catalogue: MapCatalogue, id: String, ground_of: Dictionary) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var centre: Vector2 = rect.get_center()
	var knots: Dictionary = {}
	var stretches: Array = []
	var middles: Array[float] = []
	var any: bool = layout.has_land() or absf(layout.ground.raise_of(id)) > 0.0001
	for side: int in range(4):
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var span: Vector2 = RoomFacts.side_span(rect, side)
		var line: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]
		# Who reaches across the side anywhere along it, and where along it each does.
		var across: Array = []
		var seen: Dictionary[String, bool] = {}
		var cuts: Array[float] = [span.x, span.y]
		var strip: Rect2 = RectIndex.side_strip(rect, side)
		for there: Vector3i in RectIndex.rect_cells(strip, storey):
			for other: Variant in layout.rooms_at(frame, there):
				var key: String = str(other)
				if key == id or seen.has(key):
					continue
				seen[key] = true
				var theirs: Rect2 = layout.rect_of(key)
				var shared: Vector2 = RectIndex.overlap_along(rect, theirs, side)
				if not theirs.intersects(strip) or shared.y - shared.x <= MapLayout.RECT_EPSILON:
					continue
				across.append([key, shared])
				if absf(layout.ground.raise_of(key)) > 0.0001:
					any = true
				for at: float in [shared.x, shared.y]:
					if at > span.x + MapLayout.RECT_EPSILON and at < span.y - MapLayout.RECT_EPSILON:
						cuts.append(at)
		cuts.sort()
		# Runs of the side with one room across (the one standing_in() takes where several are), or nobody.
		var runs: Array = []
		for k: int in range(cuts.size() - 1):
			if cuts[k + 1] - cuts[k] <= MapLayout.RECT_EPSILON:
				continue
			var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
			var holding: Array = []
			for entry: Array in across:
				var shared: Vector2 = entry[1]
				if shared.x <= middle and middle <= shared.y:
					holding.append(entry[0])
			var other: String = standing_in(layout, holding, id)
			if not runs.is_empty() and str((runs.back() as Array)[2]) == other:
				var last: Array = runs.back()
				last[1] = cuts[k + 1]
			else:
				runs.append([cuts[k], cuts[k + 1], other])
		var here: Array = []
		for run: Array in runs:
			var middle: float = (float(run[0]) + float(run[1])) * 0.5
			var point: Vector2 = (Vector2(line, middle) if side % 2 == 0 else Vector2(middle, line)) + normal * PROBE
			var height: float = side_height(catalogue, id, side, str(run[2]), RectIndex.cell_at(point, storey), ground_of)
			here.append([float(run[0]), float(run[1]), height, knot_height(catalogue, id, side, line, float(run[0]), knots, ground_of),
				knot_height(catalogue, id, side, line, float(run[1]), knots, ground_of)])
		stretches.append(here)
		middles.append(stretch_height(here, (span.x + span.y) * 0.5))
	if not any:
		return PackedFloat32Array()
	# The corners, north-west, north-east, south-east and south-west: the ends of the west and east sides.
	var west: Array = stretches[0]
	var east: Array = stretches[2]
	var result := PackedFloat32Array([0.0, middles[0], middles[1], middles[2], middles[3],
		float((west.back() as Array)[4]), float((east.back() as Array)[4]), float((east.front() as Array)[3]),
		float((west.front() as Array)[3])])
	for side: int in range(4):
		var here: Array = stretches[side]
		if here.size() == 1:
			continue
		for stretch: Array in here:
			# Along the side in the room's own units: x east for north and south, z south for west and east.
			var ends: Array[float] = []
			for at: float in [float(stretch[0]), float(stretch[1])]:
				ends.append((at - centre.x) / rect.size.x * Grid.SIZE if side % 2 == 1
					else -(at - centre.y) / rect.size.y * Grid.SIZE)
			var heights: Array[float] = [float(stretch[3]), float(stretch[4])]
			if ends[0] > ends[1]:
				ends.reverse()
				heights.reverse()
			result.append_array(PackedFloat32Array([side, ends[0], ends[1], float(stretch[2]), heights[0], heights[1]]))
	return kept_controls(result, layout.ground.raise_of(id))

## A side's height at `along` from its stretches (controls_by_point(), in cells along it; lift_at(), in the room's
## units): the stretch's middle height running out to its ends' (piece_height()).
static func stretch_height(stretches: Array, along: float) -> float:
	for stretch: Array in stretches:
		if along >= float(stretch[0]) - MapLayout.RECT_EPSILON and along <= float(stretch[1]) + MapLayout.RECT_EPSILON:
			return piece_height(float(stretch[0]), float(stretch[1]), float(stretch[2]), float(stretch[3]), float(stretch[4]), along)
	return 0.0

## The height of a stretch of a side from `from` to `to` at `along`: `middle` over its middle, running out to
## `at_from` and `at_to` at its ends as a room's ground runs out from its middle to its side (hermite()): at the middle
## sloping as the stretch does from end to end (limited_slope()), at each end as the straight line from the middle, the
## stretch taken for the side of a room of one cell, so it is the same function of the point in both rooms and the
## same curve as the side of a room of one whole cell beside it (lift_at()).
static func piece_height(from: float, to: float, middle: float, at_from: float, at_to: float, along: float) -> float:
	var centre: float = (from + to) * 0.5
	var half: float = maxf((to - from) * 0.5, 0.0001)
	var t: float = absf(along - centre) / half
	var outward: float = 1.0 if along >= centre else -1.0
	var end: float = at_to if along >= centre else at_from
	return hermite(middle, end, limited_slope(middle - at_from, at_to - middle) * outward, end - middle, t)

## The cubic from `v0` at t 0 to `v1` at t 1, sloping `m0` and `m1` there (in the rise over the whole way): the ground's
## profile from a room's middle to its side, and along a side from its middle to its corner. Past 1 it runs on as the
## cubic does, for the normals read a step past the room's edge (MapTerrain.relief_mesh()).
static func hermite(v0: float, v1: float, m0: float, m1: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return v0 * (1.0 - 3.0 * t2 + 2.0 * t3) + v1 * (3.0 * t2 - 2.0 * t3) + m0 * (t - 2.0 * t2 + t3) + m1 * (t3 - t2)

## The slope at a point between two stretches rising `before` and `after` (Fritsch-Butland): their harmonic mean, the
## same slope as both on an even slope, and level where they rise the opposite ways -- a room between a river's bank
## and level land neither dips nor humps.
static func limited_slope(before: float, after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	return 2.0 * before * after / (before + after)

## The height, off the room's floor, of the point of the line of its side `side` at `along` (cells along it):
## corner_height() of the four rooms round the point, the room's own among them, each read a PROBE off it. Kept
## in `knots` by point, so a corner two sides share is one height.
static func knot_height(catalogue: MapCatalogue, id: String, side: int, line: float, along: float, knots: Dictionary,
		ground_of: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	var point: Vector2 = Vector2(line, along) if side % 2 == 0 else Vector2(along, line)
	var key := Vector2(snappedf(point.x, 0.0001), snappedf(point.y, 0.0001))
	if knots.has(key):
		return knots[key]
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	# The room's own quarter is inside it on its side of the line, towards its middle along the line; the others
	# are across the line from it, beside it along the line, and on the diagonal.
	var inward: float = 1.0 if rect.has_point(point - normal * PROBE + tangent * PROBE) else -1.0
	var quarters: Array[Vector2] = [point + normal * PROBE + tangent * PROBE * inward,
		point - normal * PROBE - tangent * PROBE * inward, point + normal * PROBE - tangent * PROBE * inward]
	var at_corner: Array[String] = []
	var cells: Array[Vector3i] = []
	for quarter: Vector2 in quarters:
		at_corner.append(standing_in(layout, rooms_holding(layout, frame, storey, quarter), ""))
		cells.append(RectIndex.cell_at(quarter, storey))
	# The side of the room's own quarter the one beside it along the line is across.
	var along_side: int = (3 if inward > 0.0 else 1) if side % 2 == 0 else (0 if inward > 0.0 else 2)
	var height: float = corner_height(catalogue, id, at_corner, cells, side, along_side, ground_of)
	knots[key] = height
	return height

## Whether a room is water lying on the land, which keeps its level against its banks: a river, a
## lake or rapids, in the world's frame and not raised. Not the shallows: a marsh is wet ground, and a
## stream runs down with the land it crosses. Kept level, a bog sat flat among its fields and they came
## down to it the whole way at its side, a slope as steep as a bank that folded into the bog's level
## ground along the side in a straight line (the Rushock Bog, 2397).
static func water_level(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD \
		and layout.terrain_of(id) in Vocab.terrain("open_water") and absf(layout.ground.raise_of(id)) <= SAME and not layout.is_deck(id)

## Whether a room keeps a level floor on the land: built or dug (MapLayout.built_or_dug()), in the
## world's frame, and not raised. Its streets, halls and tunnels stand flat where settle_surface() laid
## their group, and never slope to the land or to their neighbours; the open country round meets them.
##
## Never a fall (a deathtrap, which the map calls INDOORS and nobody draws): the land is drawn in its cell, and the
## rooms beside it meet that land halfway, as beside any other. Taken for a hall, Bottom of a Crevice (15252) in the
## Redhorn Pass "held" the sides of the three rooms round it: the pass's room south of it (15254) sloped all of 8.4
## down to the fall's floor, 4 under the land drawn there, and Mountain Trail (15279) east of it stood a unit over
## that land along its whole west side on a ruled edge, with no rock to close it (the pictures of 2026-10-08).
static func level_floor(layout: MapLayout, id: String) -> bool:
	return layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and layout.built_or_dug(id) \
		and absf(layout.ground.raise_of(id)) <= SAME and not layout.deathtrap(id)

## Whether a room's floor stays level whatever stands round it, so that the ground beside meets it at its
## edge rather than halfway: a level floor on the land (level_floor()), or a room of a miniature drawn in the
## frame round it (MapLayout.realised()), whose floor MapTerrain never shapes. Met halfway, the raised Steep
## Canyon (111861) stood 1.25 over the level floor of the Carved Hollow (111866), a hideout's room drawn
## beside it in the Mirkwood Morass (FIX.29).
static func holds_level(layout: MapLayout, id: String) -> bool:
	return level_floor(layout, id) or layout.realised(id)

## How far the ground at `local` (east and south of the room's middle) stands off the room's floor,
## from the nine controls at `base` in `relief`: in each quarter of the room a bicubic Hermite patch through the
## middle, the two side middles and the corner of that quarter. At the middle it slopes as the rooms either way rise
## through it (limited_slope()); at a side's middle across it as the straight line from the room's middle to the side,
## and along it as the side rises through it; at a corner as the straight lines from the two side middles beside it.
## Where a side stands halfway between the two floors and a corner at the mean of the four, the room across works out
## the same height and the same slope for every point of their side, so the ground runs on smoothly over it, and land
## sloping evenly across several rooms is one even slope. It was level out to LIFT_FLAT (4.4) from the middle lines and
## rose as the square of the way to the side from there: each room a terrace, its step up to the next at 30 to 40
## degrees along its sides where their floors differ by 2 to 5, lit as bands in a grid of lighter and darker squares
## from above ("way too square rocks and edges", the user, 2026-09-30). The room's middle stands at its floor still;
## the people in it stand on the ground wherever it is (MapTerrain.on_ground()).
static func lift_at(relief: PackedFloat32Array, base: int, local: Vector2, level_middle: bool = false) -> float:
	if relief.size() < base + 9:
		return 0.0
	# Water keeps a level middle (TerrainFacts.relief_of()): the same ground eased to its floor inside LEVEL_MIDDLE of both
	# middle lines and kept near it most of the way to the sides (the cube of the share), by a share that is whole and
	# flat at every side, so the sides and the slopes across them stay.
	if level_middle:
		var share_x: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.x))
		var share_z: float = smoothstep(LEVEL_MIDDLE, Grid.SIZE * 0.5, absf(local.y))
		var keep: float = 1.0 - (1.0 - share_x * share_x * share_x) * (1.0 - share_z * share_z * share_z)
		return relief[base] + (lift_at(relief, base, local) - relief[base]) * keep
	var east: bool = local.x >= 0.0
	var south: bool = local.y >= 0.0
	var tx: float = absf(local.x) / (Grid.SIZE * 0.5)
	var ty: float = absf(local.y) / (Grid.SIZE * 0.5)
	var centre: float = relief[base]
	# The side middles of the quarter and those opposite; its corner, the corner at the other end of the east or west
	# side, and the one at the other end of the north or south side (NW 5, NE 6, SE 7, SW 8).
	var across_x: float = relief[base + (3 if east else 1)]
	var opposite_x: float = relief[base + (1 if east else 3)]
	var across_z: float = relief[base + (4 if south else 2)]
	var opposite_z: float = relief[base + (2 if south else 4)]
	var corner: float = relief[base + ((7 if south else 6) if east else (8 if south else 5))]
	var corner_along_x: float = relief[base + ((6 if south else 7) if east else (5 if south else 8))]
	var corner_along_z: float = relief[base + ((8 if south else 5) if east else (7 if south else 6))]
	# The slopes out of the quarter, each over half a room.
	var middle_x: float = limited_slope(centre - opposite_x, across_x - centre)
	var middle_z: float = limited_slope(centre - opposite_z, across_z - centre)
	# Past the nine and the height the room stands at (TerrainFacts.relief_of()), the stretches of the sides that
	# are not met whole by one room (controls_by_point()): each side is its own function of the point along it,
	# and the ground blends the two sides of its quarter with the middle lines (a Coons patch), so it meets every
	# side at that side's height all along it, which is what the room across works out there too.
	if relief.size() > base + 10:
		# On a bank a bridge's deck stands on (abutment()), whose side runs level under the deck and drops to its corners
		# in a unit or so, the sides are taken in only near them, from LEVEL_MIDDLE out and as the square of a smoothstep,
		# much as the ground was before it ran as a cubic: taken in from the middle, that drop and the corners' low ground made a trough two units and more into
		# the bank, a dark fold beside the deck (the east bank of the Nen-i-Sul bridge, 5024, 2026-09-30).
		var held: bool = false
		for side: int in range(4):
			held = held or held_side(relief, base, side)
		var start: float = LEVEL_MIDDLE / (Grid.SIZE * 0.5) if held else 0.0
		var u: float = smoothstep(start, 1.0, tx)
		var v: float = smoothstep(start, 1.0, ty)
		if held:
			u *= u
			v *= v
		var line_x: float = hermite(centre, across_x, middle_x, across_x - centre, tx)
		var line_z: float = hermite(centre, across_z, middle_z, across_z - centre, ty)
		var along_x: float = side_lift(relief, base, 2 if east else 0, local.y)
		var along_z: float = side_lift(relief, base, 3 if south else 1, local.x)
		return (1.0 - u) * line_z + u * along_x + (1.0 - v) * line_x + v * along_z \
			- (centre * (1.0 - u) * (1.0 - v) + across_x * u * (1.0 - v) + across_z * (1.0 - u) * v + corner * u * v)
	var ax: Array[float] = [1.0 - 3.0 * tx * tx + 2.0 * tx * tx * tx, 3.0 * tx * tx - 2.0 * tx * tx * tx]
	var bx: Array[float] = [tx - 2.0 * tx * tx + tx * tx * tx, tx * tx * tx - tx * tx]
	var az: Array[float] = [1.0 - 3.0 * ty * ty + 2.0 * ty * ty * ty, 3.0 * ty * ty - 2.0 * ty * ty * ty]
	var bz: Array[float] = [ty - 2.0 * ty * ty + ty * ty * ty, ty * ty * ty - ty * ty]
	# Each point of the quarter: its height, its slope outward along x, and along z.
	var points: Array = [
		[centre, middle_x, middle_z],
		[across_x, across_x - centre, limited_slope(across_x - corner_along_x, corner - across_x)],
		[across_z, limited_slope(across_z - corner_along_z, corner - across_z), across_z - centre],
		[corner, corner - across_z, corner - across_x],
	]
	var total: float = 0.0
	for k: int in range(4):
		var i: int = k % 2
		var j: int = k / 2
		var point: Array = points[k]
		total += float(point[0]) * ax[i] * az[j] + float(point[1]) * bx[i] * az[j] + float(point[2]) * ax[i] * bz[j]
	return total

## Whether the side `side` of a relief at `base` has a stretch held by a bridge's deck (abutment(), ABUTMENT_CODE).
static func held_side(relief: PackedFloat32Array, base: int, side: int) -> bool:
	var k: int = base + 10
	while k + 5 < relief.size():
		if int(relief[k]) == side + ABUTMENT_CODE:
			return true
		k += 6
	return false

## How high the ground stands off the floor on the side `side` of a room at `along` its own units along it (x
## east on a north or south side, z south on a west or east one), from a relief at `base` (lift_at()): from the
## side's stretches where it has them (controls_by_point()), else from its middle's height and its corners'.
static func side_lift(relief: PackedFloat32Array, base: int, side: int, along: float) -> float:
	var half: float = Grid.SIZE * 0.5
	var at: float = clampf(along, -half, half)
	var k: int = base + 10
	while k + 5 < relief.size():
		var coded: int = int(relief[k])
		if coded % ABUTMENT_CODE == side and at >= relief[k + 1] - 0.001 and at <= relief[k + 2] + 0.001:
			if coded >= ABUTMENT_CODE:
				var t: float = clampf((at - relief[k + 1]) / maxf(relief[k + 2] - relief[k + 1], 0.0001), 0.0, 1.0)
				return lerpf(relief[k + 4], relief[k + 5], smoothstep(0.0, 1.0, t))
			return piece_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along)
		k += 6
	# The corners at its ends, the north or west one first: north-west 5, north-east 6, south-east 7, south-west 8.
	var ends: Array = [[5, 8], [5, 6], [6, 7], [8, 7]]
	return piece_height(-half, half, relief[base + 1 + side], relief[base + int(ends[side][0])], relief[base + int(ends[side][1])], along)

## The kind of a group, in the survey's words.
static func title_of(kind: String) -> String:
	return str((KINDS.get(kind, {}) as Dictionary).get("title", kind))

# --- The solve ---------------------------------------------------------------------------------

