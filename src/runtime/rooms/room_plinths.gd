class_name RoomPlinths
extends RefCounted
## The slab under an open room that stands on a building, moved out of MapRoomView (the architecture plan's phase 3).
## (The plinth a built room stood on over the land below it went with the second solver, height-field step 2b: the world's
## ground is the grid's band or cliff, GroundHeight.) Each function takes the room it builds in as `view`.

## The slab under an open room that stands on a building (the user, 2026-10-04, the Post Office in Forlond: "Roof slab
## under open rooms"). A room under a room is covered by it, so the building below gets no lid (MapBuildings.describe(),
## `capped`), and where the room over it is open -- a platform on the city wall, battlements, a patio, a look-out -- its
## floor floated a storey up over the building's walls with the gap between them open: the building read roofless. The
## open room now stands on a slab of the building's stone from the top of the walls below up to under its floor, so the
## building is closed and the open room is its flat roof. Built with the open room, whichever storey the window or the
## miniature draws.
const TERRACE_TOP: float = -0.02

## How tall the slab under room `id` is, in units: from the top of the walls of the building room straight under it up
## to its floor; 0 where there is none (the room encloses itself, nothing roofed stands under it in its frame, or its
## floor is no higher than those walls). `under` receives the room below, or for a wall top over open ground the wall
## top itself, whose stone the slab is (MapPresentation.wall_top()), or for the top of a green earth wall with nothing
## under it the room itself (MapPresentation.earth_wall_top()).
static func terrace_gap(catalogue: MapCatalogue, id: String, under: Array[String] = []) -> float:
	var layout: MapLayout = catalogue.layout
	if layout == null or BakedRooms.flag(catalogue, id, "encloses"):
		return 0.0
	var frame: StringName = layout.space_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var rect: Rect2 = layout.rect_in(id, frame)
	var height: float = cell.z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(id)
	# The storey under it, and its own storey: a stack drawn in one cell lifts its upper room by its floor rather than
	# a storey (the Post Office's platform, 1750, stands 4.6 over 1751 on the same storey of the Grey Havens' patch).
	var candidates: Array[String] = layout.taken_by(rect, frame, cell.z - 1)
	candidates.append_array(layout.taken_by(rect, frame, cell.z, [id]))
	# A wall room of Caras Galadhon on its own cell of the city's ring reaches a sliver over the side of the room its way
	# down leads to (tools/place_by_hand/caras_galadhon_wall.json, FIX.212), so that the two meet over and under: that
	# room stands beside it, not under it, and its earth stops at that room's side (earth_slab_rect()).
	var earth: bool = BakedRooms.flag(catalogue, id, "earth_wall_top")
	if earth:
		candidates = candidates.filter(func(other: String) -> bool: return not reaches_over(layout, id, other, frame))
		# A wall room of a miniature drawn in its place's frame (the Southern Wall, 22041 and 22042, a storey of the gate's
		# stack stack:mume:10019152) stands over that frame's rooms too: Galadriel's Garden (21958) and the Fountain Stream
		# (21959). Its earth would bury them: none where a room of the frame drawn stands under it.
		if buries_drawn(catalogue, layout, id):
			return 0.0
	# The highest open floor under it, for a wall top over a street or a yard (below).
	var ground: float = -INF
	for other: String in candidates:
		var below: float = layout.cell_of(other).z * Grid.LEVEL_HEIGHT + layout.ground.room_floor(other)
		if below >= height - 0.01:
			continue
		if not BakedRooms.flag(catalogue, other, "encloses"):
			if catalogue.drawn(other):
				ground = maxf(ground, below)
			continue
		var gap: float = height - below - MapRoof.wall_height()
		if gap + TERRACE_TOP <= 0.01:
			continue
		under.append(other)
		return minf(gap, Grid.LEVEL_HEIGHT)
	# A wall top over a street or a yard (FIX.71: Atop the City Wall 1710 over Rampart Road, the Watchtower 1703 over
	# Valinor Street) stands on the wall's own masonry, from the floor of the room under it up to its floor, not floating
	# a storey over the street: the slab is the wall's mass, in the wall top's own stone (build_terrace()).
	if ground > -INF and height - ground + TERRACE_TOP > 0.01 and BakedRooms.flag(catalogue, id, "wall_top"):
		under.append(id)
		return minf(height - ground, Grid.LEVEL_HEIGHT)
	# The top of Caras Galadhon's green earth wall (MapPresentation.earth_wall_top()) with nothing drawn under it stands
	# on the wall's mass, a slab of green earth from its frame's ground up to its floor (build_terrace()). Not where a
	# room stands under it in its cell (the Wall above the Gates, 22040, over the Peleryn of the Guards 21957): the
	# slab would bury that room.
	if ground == -INF and height + TERRACE_TOP > 0.01 and earth:
		under.append(id)
		return minf(height, Grid.LEVEL_HEIGHT)
	return 0.0

## The slab under an open room standing on a building (terrace_gap()): a box over the room's own floor (the view's
## frame is its rectangle), from `gap` under the floor to just under it, in the stone of the building below.
static func build_terrace(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if view.surfaced:
		return
	if view.terrain == "CITY" and view.sky == BakedRooms.ROOFED and view.vertical_exits.is_empty():
		var layout := catalogue.layout
		var space := layout.frame_of(view.id)
		if space != MapLayout.WORLD:
			var land := FrameLandFile.of(catalogue)
			var centre := layout.rect_of(view.id).get_center()
			var water := land.body_at(space, centre)
			if not water.is_empty() and int(water["storey"]) + 1 == layout.storey_of(view.id):
				var floor_y := SpaceRead.floor_in_frame(layout, view.id, space)
				if floor_y - float(water["level"]) > 2.8:
					RoomGroundFrame.ground_node(view).add_child(river_piers(floor_y - land.bed_at(space, centre)))
					return
	var under: Array[String] = []
	var gap: float = terrace_gap(catalogue, view.id, under)
	if gap <= 0.0:
		return
	var slab: MeshInstance3D
	if under[0] == view.id and BakedRooms.flag(catalogue, view.id, "earth_wall_top"):
		slab = terrace_slab(gap, EARTH_WALL_TINT, Palette.DETAIL_NONE)
		fit_slab(slab, catalogue.layout, view.id, earth_slab_rect(catalogue.layout, view.id))
	else:
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, under[0]))
		slab = terrace_slab(gap, (colours[0] as Color).lerp(Color.WHITE, 0.35))
	# A way down through the floor goes through the slab under it too (open_over()).
	if "down" in view.vertical_exits:
		open_over(slab, RoomExits.stair_hole(view))
	RoomGroundFrame.ground_node(view).add_child(slab)

## The slab (terrace_slab(), fit_slab()) drawn round `hole`, the opening a way down cuts in the room's floor (RoomExits.stair_hole(), the
## one opening the floor, a tree's deck and this slab leave): one mesh of the boxes round it, the slab's node and place kept. Left whole where
## the hole misses it. FIX.879: 106703 Creaking Boughs, up a tree over a room inside its trunk, stood on this slab under its deck, and the
## slab's pale top filled the deck's opening, a flat untextured square where the slope goes down.
static func open_over(slab: MeshInstance3D, hole: Rect2) -> void:
	var box: BoxMesh = slab.mesh as BoxMesh
	if box == null or not hole.has_area():
		return
	var whole := Rect2(slab.position.x - box.size.x * 0.5, slab.position.z - box.size.z * 0.5, box.size.x, box.size.z)
	if not whole.intersects(hole):
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Rect2 in RectCut.less(whole, hole):
		if part.size.x < 0.01 or part.size.y < 0.01:
			continue
		var piece: BoxMesh = ShapeLibrary.make_box(Vector3(part.size.x, box.size.y, part.size.y))
		var centre: Vector2 = part.get_center()
		GpuReadback.append(surface, piece, 0, Transform3D(Basis.IDENTITY, Vector3(centre.x - slab.position.x, 0.0, centre.y - slab.position.z)))
	slab.mesh = GpuReadback.made(surface)

## How much of a room's rectangle another of the storey under it, or of its own, may cover and still stand beside it
## rather than under it (reaches_over()): a sliver across their shared side.
const REACH_SHARE: float = 0.25

## Whether room `other` only reaches over a sliver of room `id`'s rectangle in `frame` (less than REACH_SHARE of it),
## across a side: the street room a wall room of Caras Galadhon's ring meets over and under by its way down (FIX.212).
static func reaches_over(layout: MapLayout, id: String, other: String, frame: StringName) -> bool:
	var rect: Rect2 = layout.rect_in(id, frame)
	var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
	return shared.get_area() < REACH_SHARE * rect.get_area()

## Whether a slab of earth under room `id`, a room of a miniature drawn in another frame, would stand in a drawn room of
## that frame (terrace_gap()): one on the storey it is drawn on, of no space of its own, covering more than a sliver of it.
static func buries_drawn(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	var drawn_in: StringName = layout.frame_of(id)
	var own: StringName = layout.space_of(id)
	if drawn_in == own:
		return false
	for other: String in layout.taken_by(layout.rect_of(id), drawn_in, layout.storey_of(id), [id]):
		if layout.space_of(other) != own and catalogue.drawn(other) and not reaches_over(layout, id, other, drawn_in):
			return true
	return false

## The part of an earth wall room's rectangle its slab of earth stands under (build_terrace()), in cells of its frame:
## the rectangle, cut back off any room of the storey under it that reaches over a sliver of it (reaches_over()), so the
## earth stops at that room's side rather than standing inside it.
static func earth_slab_rect(layout: MapLayout, id: String) -> Rect2:
	var frame: StringName = layout.space_of(id)
	var rect: Rect2 = layout.rect_in(id, frame)
	var cut: Rect2 = rect
	for other: String in layout.taken_by(rect, frame, layout.cell_of(id).z - 1):
		var shared: Rect2 = rect.intersection(layout.rect_in(other, frame))
		if not reaches_over(layout, id, other, frame):
			continue
		# Off the side the sliver lies along: the one it spans the whole of.
		if shared.size.x >= shared.size.y:
			if is_equal_approx(shared.position.y, cut.position.y):
				cut = Rect2(cut.position.x, shared.end.y, cut.size.x, cut.end.y - shared.end.y)
			else:
				cut.size.y = shared.position.y - cut.position.y
		else:
			if is_equal_approx(shared.position.x, cut.position.x):
				cut = Rect2(shared.end.x, cut.position.y, cut.end.x - shared.end.x, cut.size.y)
			else:
				cut.size.x = shared.position.x - cut.position.x
	return cut

## Moves and shapes a slab (terrace_slab(), a cell across in the view's Ground, which is drawn stretched as the room
## is) over `part`, a part of room `id`'s rectangle in cells of its frame (x east, y north; the view's z is south).
static func fit_slab(slab: MeshInstance3D, layout: MapLayout, id: String, part: Rect2) -> void:
	var rect: Rect2 = layout.rect_in(id, layout.space_of(id))
	if part.is_equal_approx(rect) or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var box: BoxMesh = slab.mesh as BoxMesh
	box.size = Vector3(box.size.x * part.size.x / rect.size.x, box.size.y, box.size.z * part.size.y / rect.size.y)
	var offset: Vector2 = part.get_center() - rect.get_center()
	slab.position = Vector3(offset.x / rect.size.x * Grid.SIZE, slab.position.y, -offset.y / rect.size.y * Grid.SIZE)

## The colour of a green earth wall's mass (terrace_gap()): turf, near the crest's own green (LowWallRun's earth_wall).
const EARTH_WALL_TINT: Color = Color(0.56, 0.68, 0.42)

## The slab itself (build_terrace()): a box a room wide and deep, its top TERRACE_TOP under the floor, `detail` its
## grain (Palette.DETAIL_ROCK: masonry; DETAIL_NONE: an earth wall's turf).
static func terrace_slab(gap: float, tint: Color, detail: int = Palette.DETAIL_ROCK) -> MeshInstance3D:
	var slab := MeshInstance3D.new()
	slab.name = "Terrace"
	var box := ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, gap + TERRACE_TOP, Grid.SIZE - 0.1))
	slab.mesh = box
	slab.position = Vector3(0.0, (TERRACE_TOP - gap) * 0.5, 0.0)
	slab.material_override = Palette.shade(null, tint * Color(0.82, 0.78, 0.72), 1.0, 0.0, detail)
	return slab


static func river_piers(drop: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := Grid.SIZE
	var height := drop + BridgeAbutment.FOOT
	HouseKitCrown._append_box(tool, Vector3(size, 0.42, size), Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.22))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var centre := Vector3(x, 0, z) * (size * 0.5 - 1.15)
			HouseKitCrown._append_box(tool, Vector3(1.7, height, 1.7), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * (height * 0.5 + 0.02)))
			HouseKitCrown._append_box(tool, Vector3(2.2, 0.56, 2.2), Transform3D(Basis.IDENTITY, centre + Vector3.DOWN * 0.65))
	var piers := MeshInstance3D.new()
	piers.name = "RiverPiers"
	piers.mesh = GpuReadback.made(tool)
	piers.material_override = Palette.shade(null, Color("7c7668"), Palette.SATURATION, 0.0, Palette.DETAIL_MASONRY)
	return piers
