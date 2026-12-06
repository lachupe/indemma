class_name RoomBuild
extends RefCounted
## What a room is built from, for the length of its build (R4 of docs/tasks/optimize/PLAN.md): the map and the overlay
## MapRoomView.build_map_room() was given and the map's layout. Made once a build, at its start, held as the view's
## `room_build` until the build ends (null otherwise), and read by what builds the room's sides (RoomBands, RoomBorders)
## in place of the view's own private fields.

var catalogue: MapCatalogue
var overlay: MapOverlay
## `catalogue.layout`, as the build starts.
var layout: MapLayout

func _init(from_catalogue: MapCatalogue, from_overlay: MapOverlay) -> void:
	catalogue = from_catalogue
	overlay = from_overlay
	layout = from_catalogue.layout

## The edge through room `id`'s side `side` with the bake's looks (EdgeWays.record(): `arch`, `portal`, `home`, `door`), null for none.
func edge_at(id: String, side: int) -> EdgeWay:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	return ways.record(id, Grid.SIDES[side]) if ways != null else null

## Whether SideDraw draws room `id`'s side `side` (SidePieces.drawn_in()): a closed course, or an opening's enclosure and frame.
func drawn_by_bake(id: String, side: int) -> bool:
	return in_shell(id) or SidePieces.shell_drawn(catalogue, overlay, id, side) or SidePieces.drawn_in(catalogue, overlay, id, side)

## Whether a cave shell (FEAT.212 POC) walls and roofs room `id`: its own builders stand down.
func in_shell(id: String) -> bool:
	return CaveShellFile.of(catalogue).owns(id)

## The rock a door on room `id`'s side is where a cave shell holds it (a boulder in the shell's opening), "" for any other door.
func shell_door(id: String, side: int) -> String:
	return CaveShellFile.of(catalogue).door_leaf(id, Grid.SIDES[side])

## The cave's own rock for a rock door in room `id`, so that the boulder is a piece of its wall.
func shell_rock(id: String) -> Material:
	return RockMass.shared_material(Color.html(CaveShellFile.of(catalogue).rock_of[id]))

## The opening a rock door fills in room `id`'s shell: half its width, its top, half its depth.
func shell_door_clear(id: String, side: int) -> Vector3:
	return CaveShellFile.of(catalogue).door_clear(id, Grid.SIDES[side])

## Where the bake framed the entrance on room `id`'s side `side` (SidePieces.entrance_of()): Vector2(along, width), NAN where it framed none.
func entrance_of(id: String, side: int) -> Vector2:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces.entrance_of(ways, id, side) if pieces != null else Vector2(NAN, NAN)

## Whether a ring's gate tower stands over room `id`'s way through side `side` (SidePieces.under_tower()): its arch is the gate, no leaf.
func under_tower(id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces != null and pieces.under_tower(ways, id, side)

## The bake's fitted look of the entrance on room `id`'s side `side` (SidePieces.look_of(): frame, leaf, material, leaf_size), {} for none.
func entrance_look(id: String, side: int) -> Dictionary:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces.look_of(ways, id, side) if pieces != null else {}

## The piece in the way through room `id`'s side `side` where the bake walls the side with a kit (SidePieces.kit_way()), "" where it does not.
func kit_way(id: String, side: int) -> String:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces.kit_way(ways, id, side) if pieces != null else ""

## The building's rooms where room `id`'s side `side` is a building model's kit wall seen from inside only (SidePieces.inside_only, MAPEDIT.971),
## [] for any other side.
func inside_only(id: String, side: int) -> PackedStringArray:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	return PackedStringArray(pieces.inside_only.get(key, []) as Array) if not key.is_empty() else PackedStringArray()

## Whether the bake's pieces on room `id`'s side `side` are a wall standing corner to corner (SidePieces.wall_drawn(): a kit's walls, a plank door's
## plain wall), what is mounted on a wall may hang on (RoomSides.walled(), PropWallArt.wall_stretches(): FEAT.67 S3.4 D1).
func walled_by_bake(id: String, side: int) -> bool:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces != null and pieces.wall_drawn(ways, id, side)

## How high the bake's wall on room `id`'s side `side` stands over the floor (SidePieces.wall_top()), 0.0 where it draws none.
func wall_top_by_bake(id: String, side: int) -> float:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	return pieces.wall_top(ways, id, side) if pieces != null else 0.0

## Begins room `view`'s build of `catalogue` and `overlay` (its `room_build`, null without a map), and keeps the bake's facts of its four sides in
## `view.bake_sides` (bake_sides()): the passes that run after the build ends, when `room_build` is gone, read them there (side()).
static func begin(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> RoomBuild:
	var made: RoomBuild = RoomBuild.new(catalogue, overlay) if catalogue != null else null
	if made != null and made.in_shell(view.id):   # FEAT.212 POC: what stands here reads the shell's real walls and floor
		CaveRoomField.attach(view, CaveShellFile.of(catalogue).field_of(view.id))
	view.bake_sides = made.bake_sides(view.id) if made != null and overlay != null and catalogue.rooms.has(view.id) else ([] as Array[Dictionary])
	return made

## The bake's facts of room `id`'s four sides, per side: `drawn` (drawn_by_bake()), `walled` (walled_by_bake()), `top` (wall_top_by_bake()),
## `entrance` (entrance_of()) and `kit_way` (kit_way()). What the room's ceiling (RoomSides.side_top()) and what is mounted on its walls
## (RoomSides.walled(), PropWallArt.wall_stretches()) meet after the build: read through `room_build` then, they found no bake (null), and a risen
## ceiling stood over a kit wall with a slot under it, a mural on a bake's wall found no wall (FEAT.67 S4c's verifier reds).
func bake_sides(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for side: int in range(4):
		var drawn: bool = drawn_by_bake(id, side)
		found.append({"drawn": drawn, "walled": walled_by_bake(id, side), "top": wall_top_by_bake(id, side),
			"entrance": entrance_of(id, side), "kit_way": kit_way(id, side)})
	return found

## The bake's facts of `view`'s side `side` (bake_sides()), {} where none were read (no map, no bake, or no build yet).
static func side(view: MapRoomView, side_index: int) -> Dictionary:
	if view == null or side_index < 0 or side_index >= view.bake_sides.size():
		return {}
	return view.bake_sides[side_index]

## How high the bake's wall on `view`'s side `side` stands in the room's own frame (side()'s `top` over the ground at the side's middle, where the
## bake stands it: RoomSides.side_top() measures the room's own walls so), 0.0 where the bake draws none. Read as the top over the room's level, a
## sloping room's ceiling came down to a wall that stood lower (34062 east, First Hall of Moria: skirt 6.4 over a wall of 4.15 on ground 2.25 down).
static func wall_top(view: MapRoomView, side_index: int) -> float:
	var top: float = float(side(view, side_index).get("top", 0.0))
	if top <= 0.0 or side_index >= view.normals.size():
		return top
	var middle: Vector3 = view.normals[side_index] * Grid.SIZE * 0.5
	return top + GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(middle.x, middle.z))
