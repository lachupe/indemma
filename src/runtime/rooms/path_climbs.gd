class_name PathClimbs
extends RefCounted

class Climb:
	extends RefCounted
	var side: int
	var piece: String
	var ground: GroundWayPlan
	var draft: WayDraft

static func plan(view: MapRoomView, catalogue: MapCatalogue) -> Array[Climb]:
	var climbs: Array[Climb] = []
	var layout: MapLayout = catalogue.layout
	for piece: Dictionary in layout.ground.path_climbs(view.id):
		if not KnownExits.course_shown(catalogue, str(piece["from"]), str(piece["to"]), str(piece["dir"])):
			continue
		var way: Dictionary = piece["way"]
		var points: PackedVector3Array = WayShape.local_points(layout, view.id, way["profile"])
		var course: PackedVector3Array = WayShape.local_points(layout, view.id, way.get("course", PackedVector3Array()))
		var stages: Array = []
		for stage: Array in way.get("stages", []):
			var two: PackedVector3Array = WayShape.local_points(layout, view.id, PackedVector3Array([stage[0], stage[1]]))
			stages.append([two[0], two[1]])
		var climb := Climb.new()
		climb.side = int(piece["side"])
		climb.piece = str(way["piece"])
		climb.ground = GroundWayBuilder.plan(points, climb.piece, way.get("faces", []), WayShape.width(), course, GroundWayBuilder.rock_for(view, points),
			stages, str(way.get("look", "")), "", Color.WHITE, Vector3.RIGHT, GroundWayBuilder.local_legs(layout, view.id, way))
		climb.draft = climb.ground.draft()
		climbs.append(climb)
	return climbs

static func hang(view: MapRoomView, climbs: Array[Climb]) -> void:
	for climb: Climb in climbs:
		var node: Node3D = GroundWayBuilder.hang(RoomGroundFrame.land_frame(view), climb.ground, climb.draft)
		node.name = "PathClimb%s" % Grid.SIDES[climb.side].capitalize()
		node.set_meta("path_climb", climb.piece)
		node.set_meta("path_climb_side", climb.side)
