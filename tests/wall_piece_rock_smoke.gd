# tier: fast
extends "res://tests/test_support.gd"

const WALL_Z: float = -6.0
const BULGE: float = 0.8
const BULGE_LOW: float = 0.9
const BULGE_HIGH: float = 2.2
const TOLERANCE: float = 0.05

const RADIUS: float = 0.4
const LAID: Dictionary = {"footprint": RADIUS}

var failed: bool = false
var bulge_half: float = INF

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_stands_off_the_bulge()
	check_stays_on_the_ground()
	check_takes_its_place_with_it()
	check_keeps_off_the_way_out()
	check_stays_where_it_was_laid()
	check_slides_at_its_planned_depth()
	check_books_its_whole_length()
	check_leaves_the_rest_alone()
	check_carries_what_is_set_on_it()
	check_own_guest_is_no_neighbour()
	check_notes_only_wall_seats()
	check_a_frame_fits_under_the_drawn_rock()
	check_a_flue_goes_up_into_the_drawn_rock()
	check_hung_in_steps_it_takes_the_seat_it_takes_at_once()
	end_test(1 if failed else 0)

func rock_hit(_from: Vector3, back: Vector3) -> Variant:
	var wall: float = WALL_Z + (BULGE if absf(back.x) < bulge_half and back.y > BULGE_LOW and back.y < BULGE_HIGH else 0.0)
	return Vector3(back.x, back.y, wall) if wall > back.z else null

func sloping_roof(from: Vector3, to: Vector3) -> Variant:
	var roof: float = 4.0 - 0.2 * from.x
	return Vector3(from.x, roof, from.z) if from.y < roof and roof < to.y else null

func check_a_frame_fits_under_the_drawn_rock() -> void:
	var room: MapRoomView = made_up_room()
	CaveRoomField.of(room).rock = sloping_roof
	var holder := Node3D.new()
	room.add_child(holder)
	var beam := AABB(Vector3(-2.4, 0.0, -0.5), Vector3(4.8, 3.6, 1.0))
	var roof: float = MapProps.lowest_ceiling(holder, beam, room, null, null)
	check(absf(roof + MapProps.CEILING_INTO - 3.52) < TOLERANCE,
		"A wide frame reaches the lowest rock over its beam, not the rock over its middle: %.2f" % (roof + MapProps.CEILING_INTO))
	room.free()

func check_a_flue_goes_up_into_the_drawn_rock() -> void:
	var look: Dictionary = {"flue": {"at": [1.0, 0.0], "from": 2.0, "wide": 0.1}}
	for under: String in [BakedRooms.ROOFED, BakedRooms.OPEN]:
		var room: MapRoomView = made_up_room()
		room.sky = under
		CaveRoomField.of(room).rock = sloping_roof
		var holder := Node3D.new()
		room.add_child(holder)
		MapProps.raise_flue(holder, room, null, null, look)
		var flue := holder.get_node_or_null("Flue") as Node3D
		check((flue != null) == (under != BakedRooms.OPEN), "A flue stands only under a roof: %s" % under)
		if flue != null:
			var pipe := (flue.get_child(0) as MeshInstance3D)
			var box: AABB = pipe.transform * pipe.get_aabb()
			check(absf(box.position.y - 2.0) < TOLERANCE, "It starts at the forge's own pipe: %.2f" % box.position.y)
			check(box.end.y > 3.8 and box.end.y < 4.0, "and ends inside the rock: %.2f" % box.end.y)
		room.free()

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
	field.floors.resize(17 * 17 * 2)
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
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	check(absf(holder.position.z - (WALL_Z + BULGE)) < TOLERANCE,
		"A rule-placed wall piece before a bulge stands off it: %.2f from the plan wall, the rock proud by %.2f" % [holder.position.z - WALL_Z, BULGE])
	check(is_zero_approx(holder.position.y) and is_zero_approx(holder.position.x), "It moves out from the wall and no other way")
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	check(absf(holder.position.z - (WALL_Z + BULGE)) < TOLERANCE, "Seen again, it is not pushed out a second time: %.2f" % holder.position.z)
	room.free()

func rising_floor(field: CaveRoomField) -> void:
	for row: int in range(17):
		for column: int in range(17):
			field.floors.encode_s16((row * 17 + column) * 2, roundi((16.0 - row) * 0.04 * CaveRoomField.FLOOR_STEPS))

func check_stays_on_the_ground() -> void:
	var room: MapRoomView = made_up_room()
	var field: CaveRoomField = CaveRoomField.of(room)
	rising_floor(field)
	var holder: Node3D = made_up_piece(room)
	var ground: Callable = Placement.under_ground(room, room)
	holder.position.y = ground.call(holder.position)
	var from: Vector3 = holder.position
	HungOnRock.note(holder, {"off_wall": 0.0})
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	check(holder.position.z > from.z + TOLERANCE, "The piece on the slope moves out")
	check(holder.position.y < from.y - 0.01, "The ground it moves to lies lower: %.2f, was %.2f" % [holder.position.y, from.y])
	check(is_equal_approx(holder.position.y, float(ground.call(holder.position))), "It stands on the ground where it now is")
	room.free()

func laid_at(holder: Node3D) -> Dictionary:
	return {"position": holder.position, "yaw": 0.0, "side": -1, "lane_ok": true, "off_wall": 0.0}

func closed_sides() -> Array[Dictionary]:
	return [{"opening": false}, {"opening": false}, {"opening": false}, {"opening": false}]

func hung_among(room: MapRoomView, at: Vector3, spec: Dictionary, sides: Array[Dictionary], neighbours: Array[Vector3]) -> HungSeat:
	var holder: Node3D = made_up_piece(room)
	holder.position = at
	var taken: Array[Vector3] = PropSlots.footprints(spec, laid_at(holder))
	taken.append_array(neighbours)
	HungSeat.keep(holder, {"name": "chest", "pinned": false, "position": at, "yaw": 0.0}, spec, laid_at(holder), sides, taken)
	HungOnRock.note(holder, laid_at(holder))
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	return HungSeat.of(holder)

func check_keeps_off_the_way_out() -> void:
	var room: MapRoomView = made_up_room()
	var sides: Array[Dictionary] = closed_sides()
	sides[Grid.SIDES.find("north")]["opening"] = true
	var before: Array[Vector3] = [Vector3(3.0, WALL_Z + BULGE + 0.5, RADIUS), Vector3(5.0, WALL_Z + BULGE, 1.5)]
	var seat: HungSeat = hung_among(room, Vector3(3.0, 0.0, WALL_Z), LAID, sides, before)
	var at: Vector3 = seat.record["position"]
	check(not at.is_equal_approx(Vector3(3.0, 0.0, WALL_Z)), "A free seat past the way out is found")
	check(absf(at.x) - RADIUS >= PropSlots.OPENING_HALF - TOLERANCE, "The way out of the side stays free: the piece stands %.2f from its middle" % absf(at.x))
	room.free()

func check_hung_in_steps_it_takes_the_seat_it_takes_at_once() -> void:
	var free_seat: Array[Vector3] = [Vector3(0.0, WALL_Z + BULGE + 0.5, RADIUS)]
	var no_seat: Array[Vector3] = [Vector3(0.0, WALL_Z, 30.0)]
	for neighbours: Array[Vector3] in [free_seat, no_seat]:
		var ends: Array[Transform3D] = []
		var booked: Array[Array] = []
		var steps: int = 0
		for until: int in [FrameBudget.AT_ONCE, 0] as Array[int]:
			var room: MapRoomView = made_up_room()
			var holder: Node3D = made_up_piece(room)
			var taken: Array[Vector3] = PropSlots.footprints(LAID, laid_at(holder))
			taken.append_array(neighbours)
			var record: Dictionary = {"name": "chest", "pinned": false, "position": holder.position, "yaw": 0.0}
			HungSeat.keep(holder, record, LAID, laid_at(holder), closed_sides(), taken)
			HungOnRock.note(holder, laid_at(holder))
			steps = 1
			while not HungOnRock.hang(holder, room, null, until):
				steps += 1
			ends.append(holder.transform)
			booked.append([record["position"], taken])
			room.free()
		check(steps > 1, "The seats beside it are tried over more than one step: %d" % steps)
		check(ends[0] == ends[1] and booked[0] == booked[1],
			"Hung in %d steps it stands and is booked where it is at once: %s, %s" % [steps, ends, booked])

func check_stays_where_it_was_laid() -> void:
	var room: MapRoomView = made_up_room()
	var from := Vector3(0.0, 0.0, WALL_Z)
	var seat: HungSeat = hung_among(room, from, LAID, closed_sides(), [Vector3(0.0, WALL_Z, 30.0)] as Array[Vector3])
	check((seat.record["position"] as Vector3).is_equal_approx(from), "With no free seat it stays where it was laid: %s" % seat.record["position"])
	check((room.get_child(room.get_child_count() - 1) as Node3D).position.is_equal_approx(from), "And it is drawn there")
	check(seat.taken.has(Vector3(from.x, from.z, RADIUS)), "It holds the floor it was given")
	room.free()

func check_slides_at_its_planned_depth() -> void:
	var room: MapRoomView = made_up_room()
	bulge_half = 1.0
	var from := Vector3(0.0, 0.0, WALL_Z + 0.5)
	var seat: HungSeat = hung_among(room, from, LAID, closed_sides(), [Vector3(0.0, WALL_Z + BULGE + 0.5, RADIUS * 2.0)] as Array[Vector3])
	var at: Vector3 = seat.record["position"]
	check(absf(at.x) > bulge_half, "It goes past the bulge: %.2f" % at.x)
	check(absf(at.z - from.z) < TOLERANCE, "Beside the bulge it stands as near the wall as it was laid: %.2f, laid %.2f" % [at.z, from.z])
	bulge_half = INF
	room.free()

func check_books_its_whole_length() -> void:
	var room: MapRoomView = made_up_room()
	var spec: Dictionary = {"footprint": 1.2, "place": "wall"}
	var from := Vector3(0.0, 0.0, WALL_Z)
	var seat: HungSeat = hung_among(room, from, spec, closed_sides(), [] as Array[Vector3])
	var at: Vector3 = seat.record["position"]
	var whole: Array[Vector3] = PropSlots.footprints(spec, laid_at(room.get_child(room.get_child_count() - 1) as Node3D))
	check(at.z > from.z + TOLERANCE and whole.size() > 1, "The long piece moves out")
	check(seat.taken == whole, "All of its floor moves with it: %s for %s" % [seat.taken, whole])
	room.free()

func check_takes_its_place_with_it() -> void:
	var room: MapRoomView = made_up_room()
	var holder: Node3D = made_up_piece(room)
	var own := Vector3(0.0, WALL_Z, 0.4)
	var taken: Array[Vector3] = [own]
	var record: Dictionary = {"name": "chest", "pinned": false, "position": holder.position, "yaw": 0.0}
	HungSeat.keep(holder, record, LAID, laid_at(holder), closed_sides(), taken)
	HungOnRock.note(holder, {"off_wall": 0.0})
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	check(record["position"] == holder.position, "Its record follows it")
	check(taken.size() == 1 and absf(taken[0].y - holder.position.z) < TOLERANCE, "Its place on the floor follows it: %s" % [taken])
	room.free()
	room = made_up_room()
	holder = made_up_piece(room)
	var neighbour := Vector3(0.0, WALL_Z + BULGE + 0.5, 0.4)
	taken = [own, neighbour]
	HungSeat.keep(holder, record, LAID, laid_at(holder), closed_sides(), taken)
	HungOnRock.note(holder, {"off_wall": 0.0})
	HungOnRock.hang(holder, room, null, FrameBudget.AT_ONCE)
	var apart: float = Vector2(holder.position.x - neighbour.x, holder.position.z - neighbour.y).length()
	check(apart >= own.z + neighbour.z - TOLERANCE, "It goes along the wall past what stands before it: %.2f apart" % apart)
	room.free()

func check_leaves_the_rest_alone() -> void:
	var room: MapRoomView = made_up_room()
	var unmarked: Node3D = made_up_piece(room)
	HungOnRock.hang(unmarked, room, null, FrameBudget.AT_ONCE)
	check(is_equal_approx(unmarked.position.z, WALL_Z), "A piece not laid against the rock keeps its place")
	var exact: Node3D = made_up_piece(room)
	exact.set_meta("exact", true)
	HungOnRock.note(exact, {"off_wall": 0.0})
	HungOnRock.hang(exact, room, null, FrameBudget.AT_ONCE)
	check(is_equal_approx(exact.position.z, WALL_Z), "An exact hand piece is left to its own measure")
	room.free()

func check_carries_what_is_set_on_it() -> void:
	for bulge: float in [INF, 0.0]:
		var room: MapRoomView = made_up_room()
		bulge_half = bulge
		var host: Node3D = made_up_piece(room)
		var thing := Node3D.new()
		thing.position = host.position + Vector3(0.3, 2.0, 0.25)
		room.add_child(thing)
		var taken: Array[Vector3] = []
		var record: Dictionary = {"name": "lamp", "pinned": false, "position": thing.position, "yaw": 0.0}
		HungSeat.keep(thing, record, LAID, laid_at(thing), closed_sides(), taken)
		HungOnRock.set_on(thing, host)
		HungOnRock.note(host, {"off_wall": 0.0})
		var host_from: Vector3 = host.position
		var thing_from: Vector3 = thing.position
		HungOnRock.hang(host, room, null, FrameBudget.AT_ONCE)
		var by: Vector3 = host.position - host_from
		check(by.is_zero_approx() == is_zero_approx(bulge), "The host moves only off a bulge: %s" % by)
		check(thing.position.is_equal_approx(thing_from + by), "What is set on it moves by the same offset: %s, the host %s" % [thing.position - thing_from, by])
		check((record["position"] as Vector3).is_equal_approx(thing.position), "Its record follows it")
		bulge_half = INF
		room.free()

func check_own_guest_is_no_neighbour() -> void:
	for by_hand: bool in [false, true]:
		for stranger: bool in [false, true]:
			var room: MapRoomView = made_up_room()
			var host: Node3D = made_up_piece(room)
			host.position.x = 3.0
			var guest := Node3D.new()
			guest.position = Vector3(3.0, 2.0, WALL_Z + BULGE + 0.1)
			room.add_child(guest)
			var taken: Array[Vector3] = PropSlots.footprints(LAID, laid_at(host))
			taken.append_array(PropSlots.footprints(LAID, laid_at(guest)))
			HungSeat.keep(host, {"name": "table", "pinned": false, "position": host.position, "yaw": 0.0}, LAID, laid_at(host), closed_sides(), taken)
			var lamp: Dictionary = {"name": "lamp", "pinned": by_hand, "position": guest.position, "yaw": 0.0}
			HungSeat.keep(guest, lamp, LAID, laid_at(guest), closed_sides(), taken)
			if not stranger:
				HungOnRock.set_on(guest, host)
			HungOnRock.note(host, laid_at(host))
			var guest_from: Vector3 = guest.position
			HungOnRock.hang(host, room, null, FrameBudget.AT_ONCE)
			var words: String = "by hand %s, at %s" % [by_hand, host.position]
			if stranger:
				check(absf(host.position.x - 3.0) > TOLERANCE, "A thing of its own in the place sends the piece along the wall: %s" % words)
				check(guest.position.is_equal_approx(guest_from), "and stays where it is: %s" % words)
			else:
				check(absf(host.position.x - 3.0) < TOLERANCE and absf(host.position.z - (WALL_Z + BULGE)) < TOLERANCE,
					"What stands on the piece does not keep it from its place: %s" % words)
				check(absf(guest.position.z - guest_from.z - BULGE) < TOLERANCE and (lamp["position"] as Vector3).is_equal_approx(guest.position),
					"and goes with it, its record too: %s, %s" % [guest.position, lamp["position"]])
				check(taken.size() == 2, "Each keeps one circle: %s" % [taken])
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
