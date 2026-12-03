class_name WayBuilder
extends RefCounted

# The one builder of a room's way up or down (ARCH.15; the user, 2026-10-30: one builder, the look -- rope, wood, stone -- from the
# room's words, its colour washed by the region). Whichever planner made the way, it is built here:
#   - a way over the ground between two rooms (GroundWays: a path, steps, a ladder or a rope against a face, a ledge), drawn by the
#     pair's one drawing room on its profile (GroundWayBuilder's pieces);
#   - a way in the room (RoomWays: a stair, a ladder, a rope, a hole, a winding stair, a slope ...) at its anchor
#     (RoomWaysBuilder.build(), its Mesher);
#   - or only its arrow, where the pair's other room draws the one piece.
# The timber of both -- a ladder, a rope ladder, a rope -- is one drawing (RoomWaysBuilder.Mesher's ladder(), rope_ladder(), rope()),
# in one palette (WayPalette), its material washed by the region of the room that draws it (MapRoomView.kit_tint). A way with no kind is built as a stair (the
# Mesher's flight): the old short flight of boxes (RoomTown.build_stepped_exit) is gone.

## Builds the way `direction` of room `view` at `anchor` (RoomLayout.resolve()'s "exit:<direction>"): `well` the stairwell's node in
## the room's Ground, `stairs` the frame of its pieces inside it. Returns where the way's arrow stands in `stairs`' frame.
static func build(view: MapRoomView, well: Node3D, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	# A way up out of a river into a cave is climbed by its mouth's footholds on the bank (BankMouth, FIX.636): nothing of it in the stream.
	if direction == "up" and BankMouth.from_room(view.room_build.catalogue, view.id):
		return RoomLayout.exit_pivot(direction) + Vector3.UP * 0.35
	if anchor.has("ground_way"):
		return build_ground(view, well, direction, anchor)
	if anchor.has("way") and RoomWays.arrow_only(anchor):
		# The upper room of a facing pair, or either end of a flat one (RoomWays.place_facing_arrow()): the lower room's
		# one flight is the way, and here stands only its arrow, at the side or corner facing it.
		return RoomLayout.exit_pivot(direction) + Vector3.UP * 0.35
	return build_room(view, stairs, direction, anchor)

## A way over the ground (GroundWays): built by the pair's drawing room from its profile, in the Ground's frame; elsewhere only its
## arrow at this room's end where the other room draws it.
static func build_ground(view: MapRoomView, well: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	well.position = Vector3.ZERO
	well.rotation.y = 0.0
	if bool(anchor.get("drawn_here", false)):
		var planned: Dictionary = anchor["ground_way"]
		var points: PackedVector3Array = GroundWays.local_profile(catalogue.layout, view.id, planned)
		# A side passage's upper room draws its landing alone: the stretch from its head down to the record's `landing_from` (a share of
		# the way from its foot), what its storey opens (FIX.795 step 3, WayRules.passage_landing()). The profile runs from this end.
		var from: float = float(anchor.get("landing_from", 0.0))
		if from > 0.0 and points.size() > 2:
			points = points.slice(0, int(floorf((1.0 - from) * (points.size() - 1))) + 1)
		# The way's points are world units off the rectangle's middle (GroundWays.local_points()): built at the land's scale
		# (land_frame()), not in the Ground the room's rectangle stretches (the 101918 ladder to 101929 drawn 1.77 short of its
		# rim and 2.4 over the land, 2026-10-19).
		var land: Node3D = RoomGroundFrame.land_frame(view, well)
		# A stair model on the way (a hand's, or a kit flight in place of steps, GroundWayBuilder.stair_model()); else the plain piece.
		var model: String = GroundWayBuilder.stair_model(view, direction, anchor)
		if model.is_empty() or GroundWayBuilder.laid_stair(view, land, points, model, str(planned["piece"]) == "model") == null:
			var piece: String = "steps" if str(planned["piece"]) == "model" else str(planned["piece"])
			# The faces as the local profile runs (reversed with it where this room is the pair's upper id), and the ladder's stages on the
			# land (GroundWays.land_stages()) in this room's frame.
			var stages: Array = []
			for stage: Array in planned.get("stages", []):
				var two: PackedVector3Array = GroundWays.local_points(catalogue.layout, view.id, PackedVector3Array([stage[0], stage[1]]))
				stages.append([two[0], two[1]])
			GroundWayBuilder.build(land, points, piece, GroundWays.local_faces(catalogue.layout, view.id, planned),
				GroundWays.WIDTH, GroundWays.local_points(catalogue.layout, view.id, planned.get("course", PackedVector3Array())),
				GroundWayBuilder.rock_for(view, piece), stages, str(planned.get("look", "")), str(planned.get("look_by", "")),
				view.kit_tint)
	return RoomLayout.point(anchor) + Vector3.UP * 0.35 + RoomLayout.exit_pivot(direction)

## A way in the room (RoomWays), in its own frame at the pivot inside the pieces' frame `stairs`, so that it is carried with them.
static func build_room(view: MapRoomView, stairs: Node3D, direction: String, anchor: Dictionary) -> Vector3:
	var catalogue: MapCatalogue = view.room_build.catalogue
	var way := Node3D.new()
	way.name = "Way"
	way.position = RoomLayout.exit_pivot(direction)
	stairs.add_child(way)
	RoomWaysBuilder.build(view, way, direction, anchor)
	var arrow: Vector3 = way.position + RoomWays.mouth(anchor) + Vector3.UP * 0.35
	# A way down that the land the room stands on covers (a surfaced room has no hole cut in its floor) keeps its piece:
	# a mouth in the land, ringed with stones (the 101262 Slag Pit's way down into a space, 2026-10-18 review item 10).
	var far_down: String = RoomWays.far_end(catalogue, view.id, "down") if direction == "down" else ""
	var deep: bool = not far_down.is_empty() and view.laid_out(far_down) \
		and catalogue.layout.ground.stand_height(view.id) - catalogue.layout.ground.stand_height(far_down) > GroundWays.STAIR_MOST
	var covered: bool = direction == "down" and view.surfaced and view.buried_way(stairs)
	# Or a way down through a built floor to a room far below (8551 Below a Ledge): a ring on the floor marks the opening.
	# A model that is the way (WayModel.is_way(): the catacomb) is its own mouth: no ring beside it.
	if (covered or (direction == "down" and deep)) and not WayModel.is_way(view, direction):
		# Carried up the nodes by hand: the view is not in the tree yet while it is built (to_global would fail there).
		var carry := Transform3D.IDENTITY
		var walk: Node = stairs
		while walk != null and walk != view:
			if walk is Node3D:
				carry = (walk as Node3D).transform * carry
			walk = walk.get_parent()
		# At the way's opening, where its door lies over it (RoomExits.build_vertical_door(), RoomWays.opening()): one mouth, the
		# door on it, never a ring of stones beside the door's lid (review 2026-10-18 round 5, 104685 Cleared Forest's stump).
		var ground: Node3D = RoomGroundFrame.ground_node(view)
		var at: Vector3 = ground.transform.affine_inverse() * (carry * (way.position + RoomWays.opening(anchor)))
		at.y = GroundHeight.in_room(view, at)
		# The label stands over the mouth, not under the land.
		arrow = carry.affine_inverse() * (ground.transform * (at + Vector3.UP * 0.9))
		if covered:
			# The land, which no way cuts, hides the climb: its own opening is drawn on the land, the shape of the hole it cuts,
			# with the top of the way the edge says going down into the dark (throat()).
			throat(view, ground, ground.transform.affine_inverse() * carry * way.transform, anchor).set_meta(&"way_direction", direction)
		else:
			# Out of water (MapLayout.water_down()) the mouth on the bed is dark too: the one sign of the way down under the surface.
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	return arrow

## How far over the land the opening of a covered way down is drawn (throat()): its dark, and over it the way's treads or rungs.
const THROAT_LIFT: float = 0.03
const THROAT_WAY_LIFT: float = 0.05
## How many treads or rungs of the way are drawn going down into the dark.
const THROAT_STEPS: int = 6
const THROAT_DARK := Color(0.03, 0.025, 0.02)

## A way down that the land of a surfaced room covers (MapRoomView.buried_way()): its opening drawn on the land, a node "Mouth" under
## `ground` (the room's Ground) with "Dark", the hole the way cuts (RoomWays.hole()) laid on the land, and "Way", the top of the
## way going down into it: a flight's treads (stairs, a slope, a winding stair), a ladder's rails and rungs (a ladder, a rope ladder,
## a trapdoor's ladder), a rope; each fades into the dark as it goes down. `frame` carries the way's own frame into the Ground's.
## The rule (FIX.430): an opened way down shows an opening and the way the edge says, wherever the room below is laid; a lid over
## it (RoomExits.build_vertical_door()) lies on the same opening, open or shut as the game says.
static func throat(view: MapRoomView, ground: Node3D, frame: Transform3D, anchor: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.name = "Mouth"
	ground.add_child(node)
	var cut: Rect2 = RoomWays.hole(anchor)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		cut = RoomWays.footprint(anchor)
	# A point of the way's frame (x across, z down the way from its top) on the land, `lift` over it, in the Ground's frame.
	var on_land: Callable = func(x: float, z: float, lift: float) -> Vector3:
		var at: Vector3 = frame * Vector3(x, 0.0, z)
		at.y = GroundHeight.in_room(view, at) + lift
		return at
	# The hole's dark (OpeningDark.flat(), FIX.715: 518's mine shaft, the user's black square): its UVs 0..1 across the cut, lighter at
	# the hole's rim, near black in its middle.
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across: Callable = func(x: float, z: float) -> Vector2:
		return Vector2((x - cut.position.x) / cut.size.x, (z - cut.position.y) / cut.size.y)
	var cells: int = 4
	for i: int in range(cells):
		for j: int in range(cells):
			var x0: float = cut.position.x + cut.size.x * i / cells
			var x1: float = cut.position.x + cut.size.x * (i + 1) / cells
			var z0: float = cut.position.y + cut.size.y * j / cells
			var z1: float = cut.position.y + cut.size.y * (j + 1) / cells
			flat_quad(dark, on_land.call(x0, z0, THROAT_LIFT), on_land.call(x1, z0, THROAT_LIFT), on_land.call(x1, z1, THROAT_LIFT),
				on_land.call(x0, z1, THROAT_LIFT), [across.call(x0, z0), across.call(x1, z0), across.call(x1, z1), across.call(x0, z1)])
	var way := SurfaceTool.new()
	way.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kind: String = str(anchor.get("way", "stairs"))
	var timber: bool = str(anchor.get("way_material", "")) in ["wood", "timber"]
	var steps: int = THROAT_STEPS
	var lift: float = THROAT_WAY_LIFT
	match kind:
		"stairs", "slope", "winding", "climb":
			# Treads across the hole from its top (the way's mouth side, -z) down, each a little darker, with the dark between.
			var tread: float = cut.size.y / steps
			for k: int in range(steps):
				var shade: Color = (WayPalette.WOOD if timber else WayPalette.TREAD).lerp(THROAT_DARK, float(k) / steps)
				way.set_color(shade)
				var z0: float = cut.position.y + tread * k
				var z1: float = z0 + tread * 0.7
				var x0: float = cut.position.x + 0.08
				var x1: float = cut.end.x - 0.08
				flat_quad(way, on_land.call(x0, z0, lift), on_land.call(x1, z0, lift), on_land.call(x1, z1, lift), on_land.call(x0, z1, lift))
		"ladder", "rope_ladder", "trapdoor":
			var rail: float = minf(0.25, cut.size.x * 0.3)
			var half: float = minf(0.35, cut.size.x * 0.5 - rail * 0.5)
			var wood: Color = WayPalette.ROPE if kind == "rope_ladder" else WayPalette.WOOD
			for side: float in [-1.0, 1.0]:
				way.set_color(wood.lerp(THROAT_DARK, 0.4))
				var x: float = side * half
				flat_quad(way, on_land.call(x - 0.04, cut.position.y, lift), on_land.call(x + 0.04, cut.position.y, lift),
					on_land.call(x + 0.04, cut.end.y, lift), on_land.call(x - 0.04, cut.end.y, lift))
			var gap: float = cut.size.y / steps
			for k: int in range(steps):
				way.set_color((WayPalette.WOOD_DARK if kind != "rope_ladder" else WayPalette.WOOD).lerp(THROAT_DARK, float(k) / steps))
				var z: float = cut.position.y + gap * (k + 0.5)
				flat_quad(way, on_land.call(-half, z - 0.03, lift), on_land.call(half, z - 0.03, lift), on_land.call(half, z + 0.03, lift),
					on_land.call(-half, z + 0.03, lift))
		"rope":
			way.set_color(WayPalette.ROPE)
			var middle: float = cut.get_center().x
			flat_quad(way, on_land.call(middle - 0.04, cut.position.y, lift), on_land.call(middle + 0.04, cut.position.y, lift),
				on_land.call(middle + 0.04, cut.end.y, lift), on_land.call(middle - 0.04, cut.end.y, lift))
	for part: Array in [[dark, "Dark"], [way, "Way"]]:
		var builder: SurfaceTool = part[0]
		var mesh: ArrayMesh = builder.commit()
		if mesh.get_surface_count() == 0:
			continue
		var shown := MeshInstance3D.new()
		shown.name = part[1]
		shown.mesh = mesh
		shown.material_override = OpeningDark.flat(WayPalette.STONE) if part[1] == "Dark" \
			else WayMaterial.plain(Color.WHITE, WayMaterial.TIMBER if timber else WayMaterial.STONE)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(shown)
	return node

## A flat four-cornered piece `a b c d`, both faces, so that it shows from above whichever way its corners run.
static func flat_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uvs: Array = []) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	for i: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
		st.set_normal(Vector3.UP)
		if not uvs.is_empty():
			st.set_uv(uvs[i])
		st.add_vertex(corners[i])
