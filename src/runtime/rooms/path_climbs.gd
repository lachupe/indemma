class_name PathClimbs
extends RefCounted

# The climb of a steep trodden path (docs/current/ground-and-ways.md, "Trodden paths"; package P8).
#
# A course the path rules allow by position but that rises too steeply for a level path (PathRecord.steep), and an up or
# down exit to a room a few free cells aside (a sideways climb), are drawn as paths that climb: the trodden path over
# the cells (the floors' arms, the land's path) plus one piece at the steepest of its side crossings that touches a room
# (PathRecord.climb, PathRules.climb_of()). The piece is a way over the ground (GroundWays, part E of 2026-10-17): from
# the room's edge point toward the side the crossing goes through to as far into the cell across, over the ground's
# profile, built by the one builder (GroundWayBuilder). A K's crossing at its pivot is one of the pivot's sides, so a K
# over a face takes the same piece at its corner.
#
# Behind MapLayout.paths_drawn: off, nothing is built. With Discovery mode on, the piece shows when the whole course
# does (MapPresentation.path_shown()).

## Builds into `view` the pieces of the steep paths whose climb stands in its room (PathRecord.climb's "room").
static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	for piece: Dictionary in layout.ground.path_climbs(view.id):
		if catalogue.discovery != null and catalogue.discovery.secret_unknown(catalogue, str(piece["from"]), str(piece["dir"])):
			continue
		var way: Dictionary = piece["way"]
		# World units off the rectangle's middle (WayShape.local_points()), built at the land's scale (MapRoomView.land_frame()).
		var points: PackedVector3Array = WayShape.local_points(layout, view.id, way["profile"])
		var course: PackedVector3Array = WayShape.local_points(layout, view.id, way.get("course", PackedVector3Array()))
		var stages: Array = []
		for stage: Array in way.get("stages", []):
			var two: PackedVector3Array = WayShape.local_points(layout, view.id, PackedVector3Array([stage[0], stage[1]]))
			stages.append([two[0], two[1]])
		var node: Node3D = GroundWayBuilder.build(RoomGroundFrame.land_frame(view), points, str(way["piece"]), way.get("faces", []), WayShape.WIDTH, course,
			GroundWayBuilder.rock_for(view, str(way["piece"])), stages, str(way.get("look", "")))
		node.name = "PathClimb%s" % Grid.SIDES[int(piece["side"])].capitalize()
		node.set_meta("path_climb", str(way["piece"]))
		node.set_meta("path_climb_side", int(piece["side"]))
