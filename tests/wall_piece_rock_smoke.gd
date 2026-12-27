# tier: fast
extends "res://tests/test_support.gd"

const WALL_Z: float = -6.0
const BULGE: float = 0.8
const BULGE_LOW: float = 0.9
const BULGE_HIGH: float = 2.2
const TOLERANCE: float = 0.05

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_stands_off_the_bulge()
	check_leaves_the_rest_alone()
	check_notes_only_wall_seats()
	end_test(1 if failed else 0)

func rock_hit(_from: Vector3, back: Vector3) -> Variant:
	var wall: float = WALL_Z + (BULGE if back.y > BULGE_LOW and back.y < BULGE_HIGH else 0.0)
	return Vector3(back.x, back.y, wall) if wall > back.z else null

func made_up_room() -> MapRoomView:
	var field := CaveRoomField.new()
	field.columns = 17
	field.rows = 17
	field.west = -8.0
	field.north = -8.0
	field.depths.resize(17 * 17)
	for row: int in range(17):
		for column: int in range(17):
			field.depths.encode_s8(row * 17 + column, roundi((row - 2.0) * CaveRoomField.DEPTH_STEPS))
	field.rock = rock_hit
	var room := MapRoomView.new()
	CaveRoomField.attach(room, field)
	return room

func made_up_piece(room: MapRoomView) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.0, WALL_Z)
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 2.0, 0.5)
	board.mesh = box
	board.position = Vector3(0.0, 1.0, 0.25)
	holder.add_child(board)
	room.add_child(holder)
	return holder

func check_stands_off_the_bulge() -> void:
	var room: MapRoomView = made_up_room()
	var holder: Node3D = made_up_piece(room)
	HungOnRock.note(holder, {"off_wall": 0.0})
	HungOnRock.hang(holder, room, null)
	check(absf(holder.position.z - (WALL_Z + BULGE)) < TOLERANCE,
		"A rule-placed wall piece before a bulge stands off it: %.2f from the plan wall, the rock proud by %.2f" % [holder.position.z - WALL_Z, BULGE])
	check(is_zero_approx(holder.position.y) and is_zero_approx(holder.position.x), "It moves out from the wall and no other way")
	HungOnRock.hang(holder, room, null)
	check(absf(holder.position.z - (WALL_Z + BULGE)) < TOLERANCE, "Seen again, it is not pushed out a second time: %.2f" % holder.position.z)
	room.free()

func check_leaves_the_rest_alone() -> void:
	var room: MapRoomView = made_up_room()
	var unmarked: Node3D = made_up_piece(room)
	HungOnRock.hang(unmarked, room, null)
	check(is_equal_approx(unmarked.position.z, WALL_Z), "A piece not laid against the rock keeps its place")
	var exact: Node3D = made_up_piece(room)
	exact.set_meta("exact", true)
	HungOnRock.note(exact, {"off_wall": 0.0})
	HungOnRock.hang(exact, room, null)
	check(is_equal_approx(exact.position.z, WALL_Z), "An exact hand piece is left to its own measure")
	room.free()

func check_notes_only_wall_seats() -> void:
	for slot: Dictionary in [{}, {"off_wall": 0.0, "fresco": 0.1}, {"off_wall": 0.0, "wall_art": {}}]:
		var holder := Node3D.new()
		HungOnRock.note(holder, slot)
		check(not holder.has_meta(HungOnRock.AGAINST), "A slot %s is not noted as against the rock" % str(slot))
		holder.free()
	var seated := Node3D.new()
	HungOnRock.note(seated, {"off_wall": 0.3})
	check(seated.has_meta(HungOnRock.AGAINST), "A slot taken on the rock is noted")
	seated.free()
