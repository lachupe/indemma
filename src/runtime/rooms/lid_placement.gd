class_name LidPlacement
extends RefCounted
## Where a building's lid stands, from the layout alone: static, so that the lids of a whole map can be checked without a window
## (tests/buildings_smoke.gd) and the bake's local space roots (LocalSpaceRoot.fit_lid()) need not name the window (ARCH.22: moved
## out of WindowRoofs, which the bake's Godot reach no longer takes in).

## WindowRoofs.lay_lid()'s placement of a building's lid, from the window's origin: its origin at the anchor cell (fitted), and
## its scale east and north, and up by its rooms' drawn scale. Static, so that the lids of a whole map can be checked without a window
## (tests/buildings_smoke.gd).
static func lid_transform(layout: MapLayout, cluster: Dictionary, active: StringName, from: Vector3i) -> Transform3D:
	var anchor: String = str(cluster["anchor"])
	var cells: Array = cluster["cells"]
	var at: int = maxi((cluster["rooms"] as Array).find(anchor), 0)
	var anchor_cell: Vector3i = cells[at]
	var placed := Transform3D(Basis.IDENTITY, RectIndex.cell_origin(layout, anchor, anchor_cell, active, from))
	if layout.frame_of(anchor) != active:
		return placed
	# The lid stands on the building's one base (Placement.building_base()): its floor where its rooms are built floors, as its walls
	# do, else the highest floor its rooms' walls stand on (walls_floor()); the walls lift it from there (MapRoof.fit()).
	placed = Placement.building_base(layout, cluster["rooms"], placed, walls_floor(layout, cluster))
	# Its height by its rooms' (MAPEDIT.14): a room drawn smaller than its cell has its walls lowered with it
	# (MapLayout.scale_of(): the hand's scale, else the square root of its area), and the lid kept the full height, so
	# it hung in the air over them (the Stables on Lhun Street, half a cell by half: walls 2.2 high under eaves at
	# 4.55). The tallest of its rooms says how high, since the lid has to clear every wall under it.
	var tall: float = 0.0
	for room: Variant in cluster["rooms"]:
		tall = maxf(tall, layout.scale_of(str(room)))
	if tall > 0.0 and tall < 1.0:
		placed.basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
	var boxed := Rect2()
	var drawn := Rect2()
	for i: int in range(cells.size()):
		var cell: Vector3i = cells[i]
		var square := Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE)
		var room: Rect2 = layout.rect_of(str(cluster["rooms"][i]))
		boxed = square if i == 0 else boxed.merge(square)
		drawn = room if i == 0 else drawn.merge(room)
	# The cluster is one footprint (MapBuildings.on_level() with the layout cuts it to its largest), so no gap lies under the stretch.
	if not drawn.has_area() or (absf(drawn.position.x - boxed.position.x) < MapLayout.RECT_EPSILON
			and absf(drawn.position.y - boxed.position.y) < MapLayout.RECT_EPSILON
			and absf(drawn.end.x - boxed.end.x) < MapLayout.RECT_EPSILON and absf(drawn.end.y - boxed.end.y) < MapLayout.RECT_EPSILON):
		return placed
	var stretch := Vector2(drawn.size.x / boxed.size.x, drawn.size.y / boxed.size.y)
	# The anchor cell's middle goes where the drawn box puts the same share of its width and depth.
	var middle := Vector2(anchor_cell.x, anchor_cell.y)
	var moved: Vector2 = drawn.position + (middle - boxed.position) * stretch - middle
	placed.origin += Vector3(moved.x * Grid.SIZE, 0.0, -moved.y * Grid.SIZE)
	placed.basis = Basis.from_scale(Vector3(stretch.x, placed.basis.get_scale().y, stretch.y))
	return placed

## The highest floor a building's rooms on their ground (base_rooms()) on the world's ground storey stand on (GroundHeight.room_floor(): where each room is built, and its
## walls with it); NAN without the land or off that storey. Not the highest ground over their rectangle: the land rising at one corner of
## A Shack 108324 put its lid 0.53 over the floor its walls stand on, floating 1.13 over them (FIX.399; the walls only lift a lid).
static func walls_floor(layout: MapLayout, cluster: Dictionary) -> float:
	if layout.ground == null or not layout.ground.has_land():
		return NAN
	var anchor: String = str(cluster["anchor"])
	if layout.frame_of(anchor) != MapLayout.WORLD or layout.storey_of(anchor) != 0:
		return NAN
	var highest: float = -INF
	for room: String in base_rooms(layout, cluster["rooms"]):
		highest = maxf(highest, layout.ground.room_floor(room))
	return highest if highest > -INF else NAN

## The rooms of a building its base stands on (walls_floor()): those on their ground (MapLayout.on_its_ground()), never a loft lifted
## over it or a cellar dug under it, which stand off the base, their walls lifting the lid (MapRoof.fit()); all of them where none is
## (FIX.703 review: a miniature's model house with a loft, 96169 +2.3, took the loft's floor for its base).
static func base_rooms(layout: MapLayout, rooms: Array) -> Array[String]:
	var on: Array[String] = []
	var every: Array[String] = []
	for room: Variant in rooms:
		every.append(str(room))
		if layout.on_its_ground(str(room)):
			on.append(str(room))
	return on if not on.is_empty() else every
