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
	if anchor.has("way") and WayShape.arrow_only(anchor):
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
	var arrow: Vector3 = way.position + WayShape.mouth(anchor) + Vector3.UP * 0.35
	# A way down that the land the room stands on covers (a surfaced room: the land draws its ground) is seen through a hole the land
	# cuts at its opening (LandHoles, ADR 0247): the real well, its lining and its way, never a painting on the land.
	var far_down: String = BakedRooms.far_end(catalogue, view.id, "down") if direction == "down" else ""
	var deep: bool = not far_down.is_empty() and view.laid_out(far_down) \
		and catalogue.layout.ground.stand_height(view.id) - catalogue.layout.ground.stand_height(far_down) > GroundWays.STAIR_MOST
	var covered: bool = direction == "down" and view.surfaced and view.buried_way(stairs)
	if direction == "down" and not covered:
		LandHoles.forget(view)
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
		# At the way's opening, where its door lies over it (RoomExits.build_vertical_door(), WayShape.opening()): one mouth, the
		# door on it, never a ring of stones beside the door's lid (review 2026-10-18 round 5, 104685 Cleared Forest's stump).
		var ground: Node3D = RoomGroundFrame.ground_node(view)
		var at: Vector3 = ground.transform.affine_inverse() * (carry * (way.position + WayShape.opening(anchor)))
		at.y = GroundHeight.in_room(view, at)
		# The label stands over the mouth, not under the land.
		arrow = carry.affine_inverse() * (ground.transform * (at + Vector3.UP * 0.9))
		if covered:
			# The land cuts the way's opening (WorldTerrain.set_cuts(), gathered by LandHoles.of_views()).
			LandHoles.mark(view, carry * way.transform, anchor)
		else:
			# Out of water (MapLayout.water_down()) the mouth on the bed is dark too: the one sign of the way down under the surface.
			var watery: bool = catalogue.layout.water_down(view.id, direction)
			GroundWayBuilder.mouth(ground, at, watery).set_meta(&"way_direction", direction)
	return arrow
