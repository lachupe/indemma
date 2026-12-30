# tier: fast
extends "res://tests/test_support.gd"

const ABOVE: String = "5045"
const HOST: String = "3855"
const CHAPEL: String = "17858"
const BESIDE_CHAPEL: String = "17857"
const BELOW: Array[String] = ["17860", "14411", "115506", "116945"]
const WIDER: String = "114531"
const NARROWER: String = "3775"
const WALL_MARGIN: float = 0.5

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func alone(room: String, level: int) -> MapCatalogue:
	var map := MapCatalogue.new()
	put(map, room, Vector3i(1, 0, level))
	return map

func put(map: MapCatalogue, room: String, cell: Vector3i) -> void:
	map.index_room({"room_id": room, "server_id": "", "name": room, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	BakedFixture.room_rows(map, {room: {"sky": BakedRooms.ROOFED}})

func foot_of(rows: Array) -> float:
	var lowest := 0.0
	for row: Variant in rows:
		var piece := TypedRead.dict_of(row)
		lowest = minf(lowest, float(TypedRead.arr(piece, "origin")[1]) - float(TypedRead.arr(piece, "size")[1]) * 0.5)
	return lowest

func roof_over(map: MapCatalogue, room: String, level: int) -> MapRoof:
	var holder := Node3D.new()
	root.add_child(holder)
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.anchor_id = room
	roof.rooms = [room]
	roof.cells = [Vector3i(1, 0, level)]
	roof.covered_cells = [Vector3i(1, 0, level)]
	holder.add_child(roof)
	return roof

func a_tower_room_has_a_building_and_walls_to_the_ground() -> void:
	var map := alone(ABOVE, 2)
	var index := BuildingIndex.new()
	index.resolve(index.planned(map, {}))
	check_eq(index.key_held(ABOVE), ABOVE, "a tower room with no building of its own gets one")
	var roof := roof_over(map, ABOVE, 2)
	var targets := HouseKitCrown.crowns_on(roof, ABOVE)
	check_eq(targets.size(), 1, "one body stands under the room")
	var lowest := foot_of(TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements")) if targets.size() == 1 else 0.0
	check(lowest < -2.0 * Grid.LEVEL_HEIGHT, "its walls go down two storeys into the ground: %s" % lowest)
	check(HouseKitCrown.build(roof, ABOVE), "the body is drawn")
	check(roof.has_node("HouseKitCrown"), "by the house kit's crown")
	check(roof.walls_stand(), "its walls stand when the player is inside")
	roof.take_off(true)
	check(roof.visible, "so the body does not vanish")
	var standing := roof.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible)
	check(not standing.is_empty() and standing.all(func(piece: MeshInstance3D) -> bool: return piece.has_meta(MapRoof.STANDS_WALL)),
		"the walls stay up")
	check(standing.size() < roof.pieces.size(), "and the roof comes off")
	roof.get_parent().free()

func pieces_of(roof: MapRoof, beside: bool) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in roof.pieces:
		if piece != roof.fascia and (roof.label_of(piece) == HouseKitCrown.ANNEX) == beside:
			found.append(piece)
	return found

func span_of(pieces: Array[MeshInstance3D]) -> AABB:
	var span := AABB()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		span = box if span.size == Vector3.ZERO else span.merge(box)
	return span

func a_tower_without_a_foot_stands_beside_its_neighbour() -> void:
	var roof := roof_over(alone(HOST, 0), HOST, 0)
	roof.build({"anchor": HOST, "rooms": [HOST], "cells": [Vector3i(1, 0, 0)], "capped": [false], "ridge_x": true,
		"eaves": [[true, true, true, true]], "house": {}, "roof": {}},
		{"tint": Color.WHITE, "saturation": 1.0, "roof": Color.GRAY, "gable": Color.GRAY})
	var annex := pieces_of(roof, true)
	var own := pieces_of(roof, false)
	check(not annex.is_empty(), "the storey under the gate tower is drawn with the neighbour")
	var lid := span_of(own)
	check(not own.is_empty() and lid.position.x < -Grid.SIZE * 0.4 and lid.end.x > Grid.SIZE * 0.4, "the neighbour keeps a roof over its own room: %s" % lid)
	check(roof.draws_walls() and not roof.walls_room, "a storey beside the room is no wall of the room")
	var stood := span_of(annex)
	roof.seat_on(roof.base - 0.4, roof.base - 0.4)
	check(is_equal_approx(span_of(own).end.y, lid.end.y - 0.4) and span_of(annex).is_equal_approx(stood), "the roof sits down on its room's walls, the storey beside stays")
	roof.take_off(true)
	var standing := roof.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible)
	check(roof.visible and not standing.is_empty() and standing.all(func(piece: MeshInstance3D) -> bool: return piece.has_meta(MapRoof.STANDS_WALL)),
		"and its walls stay when the neighbour's roof comes off")
	check_eq(roof.get_parent().get_child_count(), 1, "with no piece left beside the lid")
	roof.get_parent().free()

func a_tower_room_above_the_ground_brings_its_own_walls_down() -> void:
	var map := alone(CHAPEL, 1)
	put(map, BESIDE_CHAPEL, Vector3i(2, 0, 1))
	var roof := roof_over(map, CHAPEL, 1)
	var targets := HouseKitCrown.crowns_on(roof, CHAPEL)
	check_eq(targets.size(), 1, "the chapel has a body of its own")
	var lowest := foot_of(TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements")) if targets.size() == 1 else 0.0
	check(lowest < -Grid.LEVEL_HEIGHT, "and it reaches the ground from the storey above: %s" % lowest)
	roof.get_parent().free()

func a_lid_beside_a_body_sits_down_alone() -> void:
	var roof := roof_over(alone(HOST, 0), HOST, 0)
	var slab := {"part": "roof", "shape": "box", "size": [4.0, 0.3, 4.0], "origin": [0.0, 4.3, 0.0], "material": "timber", "colour": "#806040"}
	var post := {"part": "roof", "shape": "box", "size": [1.0, 0.3, 1.0], "origin": [0.0, 6.0, 0.0], "material": "timber", "colour": "#806040"}
	var plans: Array[Dictionary] = [
		{"crown": {"rooms": [HOST], "wall_top": 4.15, "placements": [slab]}, "shift": Vector3.ZERO},
		{"crown": {"rooms": [ABOVE], "placements": [post]}, "shift": Vector3(Grid.SIZE, 0.0, 0.0), HouseKitCrown.BESIDE: true, "body_of": ABOVE}]
	check(HouseKitCrown.draw_plans(roof, HOST, plans), "a lid and a body beside it are drawn")
	var body := roof.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.has_meta(HouseKitCrown.BESIDE))
	var lid := roof.pieces.filter(func(piece: MeshInstance3D) -> bool: return not piece.has_meta(HouseKitCrown.BESIDE))
	check(not body.is_empty() and not lid.is_empty(), "in pieces of their own, though of one material")
	roof.seat_on(3.65, 3.65)
	check(lid.all(func(piece: MeshInstance3D) -> bool: return is_equal_approx(piece.position.y, -0.5)), "the lid comes down on the walls")
	check(body.all(func(piece: MeshInstance3D) -> bool: return is_zero_approx(piece.position.y)), "the body keeps its height")
	roof.get_parent().free()

func a_hidden_body_gives_back_its_fade() -> void:
	var roof := roof_over(alone(CHAPEL, 1), CHAPEL, 1)
	check(HouseKitCrown.build(roof, CHAPEL), "a body to fade")
	roof.set_faded(true)
	check(roof.faded, "the body fades")
	var window := MapWindow.new()
	window.roofing.roofs["tower"] = roof
	window.hide_frame()
	check(not roof.visible and not roof.faded and roof.pieces.all(func(piece: MeshInstance3D) -> bool:
		return piece.material_override == piece.get_meta("opaque_material")),
		"a hidden tower body drops its fade")
	window.free()
	roof.get_parent().free()

func a_room_keeps_its_walls_unless_the_body_walls_it() -> void:
	var window := MapWindow.new()
	for room: String in BELOW + ([ABOVE] as Array[String]):
		var roof := roof_over(alone(room, 2), room, 2)
		check(HouseKitCrown.build(roof, room), "a body is drawn at %s" % room)
		window.roofing.roofs[room] = roof
	var crowned := window.roofing.crowned_rooms()
	for room: String in BELOW:
		check(window.roofing.roofs[room].walls_stand(), "the body of %s stands when the player is inside" % room)
		check(not crowned.has(room), "a shaft, posts, rails or rubble are no wall of the room %s" % room)
	check(crowned.has(ABOVE), "a body that walls the room itself stands for them")
	var made: Array[MapRoof] = []
	made.assign(window.roofing.roofs.values())
	window.free()
	for roof: MapRoof in made:
		roof.get_parent().free()

func a_body_on_a_wider_or_narrower_room_keeps_to_its_drawn_rect(room: String, size: Vector2, offset: Vector2) -> void:
	var map := alone(room, 1)
	map.layout.rects.sizes[room] = size
	map.layout.rects.centres[room] = Vector2(1, 0) + offset
	var cluster := {"anchor": room, "rooms": [room], "cells": [Vector3i(1, 0, 1)], "roof": {}}
	var placed := LidPlacement.of_house(map, cluster, map.layout.frame_of(room), Vector3i.ZERO)
	check(placed.basis.is_equal_approx(Basis.IDENTITY), "the body of %s is not stretched again: %s" % [room, placed.basis])
	var roof := roof_over(map, room, 1)
	var targets := HouseKitCrown.crowns_on(roof, room)
	check_eq(targets.size(), 1, "one body at %s" % room)
	var walls := AABB()
	var found := false
	for row: Variant in TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements") if targets.size() == 1 else []:
		var piece := TypedRead.dict_of(row)
		var origin := TypedRead.arr(piece, "origin")
		if TypedRead.text(piece, "layer") != "wall" or float(origin[1]) <= 0.0:
			continue
		var extent := TypedRead.arr(piece, "size")
		var half := Vector3(float(extent[0]), float(extent[1]), float(extent[2])) * 0.5
		var box := placed * AABB(Vector3(float(origin[0]), float(origin[1]), float(origin[2])) - half, half * 2.0)
		walls = walls.merge(box) if found else box
		found = true
	check(found, "%s has walls of its own storey" % room)
	var rect := map.layout.rect_of(room)
	var drawn := Rect2(Vector2(rect.position.x, -rect.end.y) * Grid.SIZE, rect.size * Grid.SIZE)
	var stands := Rect2(walls.position.x, walls.position.z, walls.size.x, walls.size.z)
	check(drawn.grow(WALL_MARGIN).encloses(stands), "the walls of %s stay inside its drawn rect %s: %s" % [room, drawn, stands])
	check(absf(stands.position.x - drawn.position.x) < WALL_MARGIN and absf(stands.end.x - drawn.end.x) < WALL_MARGIN,
		"and reach both its sides %s: %s" % [drawn, stands])
	roof.get_parent().free()

func run() -> void:
	a_body_on_a_wider_or_narrower_room_keeps_to_its_drawn_rect(WIDER, Vector2(1.5, 1.5), Vector2(0.0, -0.25))
	a_body_on_a_wider_or_narrower_room_keeps_to_its_drawn_rect(NARROWER, Vector2(0.625, 1.0), Vector2(0.1875, 0.0))
	a_tower_room_has_a_building_and_walls_to_the_ground()
	a_tower_without_a_foot_stands_beside_its_neighbour()
	a_tower_room_above_the_ground_brings_its_own_walls_down()
	a_lid_beside_a_body_sits_down_alone()
	a_hidden_body_gives_back_its_fade()
	a_room_keeps_its_walls_unless_the_body_walls_it()
	print("tower_bodies_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
