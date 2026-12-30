# tier: fast
extends "res://tests/test_support.gd"

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")

const RISE := 4.6
const MID := 2.2207
const RISERS_PAST_THE_GATE := 28
const NEAR := 0.001
const PASSAGE_FOOT := -2.0
const PASSAGE_JOG := 5.0


func front_stair() -> Dictionary:
	return {"flights": [[-8.0, -2.0, 0.0, MID, 14], [-1.0, 5.0, MID, RISE, 15]], "landings": [[-2.0, -1.0, MID], [5.0, 8.0, RISE]],
		"stair": [1.0, 7.0], "kerb": [0.5, 1.0], "road": [-3.0, 0.5], "material": "white_stone", "off": 0.0}


func height_at(stair: Dictionary, x: float, z: float) -> float:
	return HallStair.walked(Vector3(x, 0.0, z), stair)


func treads_and_landings(stair: Dictionary) -> void:
	var middle := HallStair.middle(stair)
	for flight: Array in stair["flights"]:
		var going := (float(flight[1]) - float(flight[0])) / int(flight[4])
		var riser := (float(flight[3]) - float(flight[2])) / int(flight[4])
		for tread: int in int(flight[4]):
			var x := float(flight[0]) + going * (tread + 0.5)
			var top := float(flight[2]) + riser * (tread + 1) + SurfaceRank.offset(SurfaceRank.Layer.APRON)
			check(absf(height_at(stair, x, middle) - top) < NEAR, "Tread %d from %.1f stands at %.2f" % [tread, flight[0], top])
	for landing: Array in stair["landings"]:
		var x := (float(landing[0]) + float(landing[1])) * 0.5
		check(absf(height_at(stair, x, middle) - float(landing[2]) - SurfaceRank.offset(SurfaceRank.Layer.APRON)) < NEAR, "The landing at %.1f is level" % x)
	check(absf(height_at(stair, 6.5, 0.75) - RISE - SurfaceRank.offset(SurfaceRank.Layer.APRON)) < NEAR, "No kerb stands on the top landing")
	check(height_at(stair, 0.0, 0.75) > HallStair.ramp(stair, 0.0) + SurfaceRank.offset(SurfaceRank.Layer.APRON), "The kerb stands beside the flights")
	check(absf(height_at(stair, 0.0, -1.0) - HallStair.ramp(stair, 0.0) - SurfaceRank.offset(SurfaceRank.Layer.APRON)) < NEAR, "The road runs on the ramp")


func climbed(points: PackedVector3Array, up: float, what: String) -> void:
	var steps := 0
	for index: int in range(1, points.size()):
		var change := (points[index].y - points[index - 1].y) * up
		check(change > -NEAR, "%s never turns back at %.2f" % [what, points[index].x])
		if change > NEAR:
			steps += 1
	check_eq(steps, RISERS_PAST_THE_GATE, "%s takes every riser past the west gate" % what)


func stops_both_ways(stair: Dictionary) -> void:
	var half := Grid.SIZE * 0.5
	var top := Vector3(6.5, 0.0, HallStair.middle(stair))
	var foot := Vector3(-half + 0.01, 0.0, HallStair.middle(stair))
	var in_from_west := HallStair.route(stair, "west", top, true)
	var out_to_west := HallStair.route(stair, "west", top, false)
	var in_from_east := HallStair.route(stair, "east", foot, true)
	var out_to_east := HallStair.route(stair, "east", foot, false)
	climbed(in_from_west, 1.0, "The way in from the west")
	climbed(out_to_west, -1.0, "The way out to the west")
	climbed(in_from_east, -1.0, "The way in from the east")
	climbed(out_to_east, 1.0, "The way out to the east")
	check_eq(in_from_west[0].x, -half, "The way in from the west starts at the west side")
	check_eq(out_to_west[out_to_west.size() - 1].x, -half, "The way out to the west ends at the west side")
	check_eq(in_from_east[0].x, half, "The way in from the east starts at the east side")
	check_eq(out_to_east[out_to_east.size() - 1].x, half, "The way out to the east ends at the east side")
	var rest := HallStair.standing(stair)
	check(absf(rest.y - MID - SurfaceRank.offset(SurfaceRank.Layer.APRON)) < NEAR and absf(rest.x + 1.5) < NEAR, "One stands on the middle landing")


func paved_from_side_to_side(stair: Dictionary) -> void:
	var box := HallStair.paving(stair).get_aabb()
	var half := Grid.SIZE * 0.5
	check(box.position.z < -half + 0.1 and box.end.z > half - 0.1, "The paving leaves no strip bare: %s" % box)


func faces_of(passage: Node3D) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for named: String in ["Rock", "Paving"]:
		faces.append_array((passage.get_node(named) as MeshInstance3D).mesh.get_faces())
	return faces


func stopped(faces: PackedVector3Array, from: Vector3, toward: Vector3) -> bool:
	for index: int in range(0, faces.size(), 3):
		if Geometry3D.ray_intersects_triangle(from, toward, faces[index], faces[index + 1], faces[index + 2]) != null:
			return true
	return false


func closed_round(stair: Dictionary, passage: Node3D) -> void:
	var faces := faces_of(passage)
	var across := HallPassage.sides(stair)
	for x: float in [PASSAGE_FOOT + 0.37, 1.13, PASSAGE_JOG - 0.41]:
		for z: float in [across.x + 0.53, HallStair.middle(stair) + 0.17, across.y - 0.47]:
			var from := Vector3(x, HallStair.ramp(stair, x) + 1.63, z)
			for ahead: float in [-1.0, -0.413, -0.071]:
				for up: float in [-1.0, -0.213, 0.031, 0.397, 1.0]:
					for side: float in [-1.0, -0.271, 0.043, 0.319, 1.0]:
						var toward := Vector3(ahead, up, side).normalized()
						check(stopped(faces, from, toward), "The passage is closed from %s toward %s" % [from, toward])


func the_passage(stair: Dictionary) -> void:
	var passage := HallPassage.shell(stair, "", DwarvenHall.stone())
	closed_round(stair, passage)
	var drawn := HallPassage.drawn_flights(stair)
	check_eq(drawn, [stair["flights"][1]], "The passage climbs 86's own upper flight, tread for tread")
	var treads := passage.get_node("Treads") as MeshInstance3D
	var box := treads.transform * treads.mesh.get_aabb()
	check(absf(box.end.y - RISE) < 0.1, "Its treads reach the sill: %.2f" % box.end.y)
	check(box.position.y > MID - 1.0, "No tread of the lower flight is in it: %.2f" % box.position.y)
	check_eq(HallPassage.torch_stations(stair, 2), PackedFloat32Array([4.8]), "Its torches stand where 86's own stand on that stretch")
	var host := Node3D.new()
	root.add_child(host)
	host.add_child(passage)
	var passages: Array[Node] = [passage]
	check_eq((HallPassage.open_cuts(passages)["rects"] as Array).size(), 1, "The passage opens the land while it is drawn")
	host.visible = false
	check(not passage.is_visible_in_tree(), "Nothing of the passage is drawn when its arch is hidden")
	check_eq((HallPassage.open_cuts(passages)["rects"] as Array).size(), 0, "A hidden passage leaves the land whole")
	root.remove_child(host)
	host.free()


func run() -> void:
	var stair := front_stair()
	treads_and_landings(stair)
	stops_both_ways(stair)
	paved_from_side_to_side(stair)
	the_passage(stair)
	end_test()
