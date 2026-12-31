class_name PathClimbs
extends RefCounted
const LapSpy_path_climbs = preload("res://tools/lap_spy.gd")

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
static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_path_climbs.lap("path_climbs:19")
	var layout: MapLayout = catalogue.layout
	LapSpy_path_climbs.lap("path_climbs:20")
	for piece: Dictionary in layout.ground.path_climbs(view.id):
		LapSpy_path_climbs.lap("path_climbs:21")
		if not KnownExits.course_shown(catalogue, str(piece["from"]), str(piece["to"]), str(piece["dir"])):
			LapSpy_path_climbs.lap("path_climbs:22")
			continue
		LapSpy_path_climbs.lap("path_climbs:23")
		var way: Dictionary = piece["way"]
		LapSpy_path_climbs.lap("path_climbs:24")
		var points: PackedVector3Array = WayShape.local_points(layout, view.id, way["profile"])
		LapSpy_path_climbs.lap("path_climbs:25")
		var course: PackedVector3Array = WayShape.local_points(layout, view.id, way.get("course", PackedVector3Array()))
		LapSpy_path_climbs.lap("path_climbs:26")
		var stages: Array = []
		LapSpy_path_climbs.lap("path_climbs:27")
		for stage: Array in way.get("stages", []):
			LapSpy_path_climbs.lap("path_climbs:28")
			var two: PackedVector3Array = WayShape.local_points(layout, view.id, PackedVector3Array([stage[0], stage[1]]))
			LapSpy_path_climbs.lap("path_climbs:29")
			stages.append([two[0], two[1]])
		LapSpy_path_climbs.lap("path_climbs:30")
		var node: Node3D = GroundWayBuilder.build(RoomGroundFrame.land_frame(view), points, str(way["piece"]), way.get("faces", []), WayShape.width(), course,
			GroundWayBuilder.rock_for(view, points), stages, str(way.get("look", "")), "", Color.WHITE, Vector3.RIGHT, GroundWayBuilder.local_legs(layout, view.id, way))
		LapSpy_path_climbs.lap("path_climbs:32")
		node.name = "PathClimb%s" % Grid.SIDES[int(piece["side"])].capitalize()
		LapSpy_path_climbs.lap("path_climbs:33")
		node.set_meta("path_climb", str(way["piece"]))
		LapSpy_path_climbs.lap("path_climbs:34")
		node.set_meta("path_climb_side", int(piece["side"]))
