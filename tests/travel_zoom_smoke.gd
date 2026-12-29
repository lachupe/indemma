# tier: fast
extends "res://tests/test_support.gd"

const LocalSpaces = preload("res://tests/local_spaces_maps.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")
const STEP_MS: int = 250
const PLACE_FRAMES: int = 5
const SPEED_MOST: float = 30.0
const ROUTE_MOST: float = 45.0

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Room `n` along a line from the origin, `way` being one room's step.
static func room(n: int, way: Vector3 = Vector3(TravelZoom.ROOM, 0.0, 0.0)) -> Vector3:
	return way * float(n)

static func route_zoom() -> TravelZoom:
	var zoom := TravelZoom.new()
	zoom.high_mode = TravelZoom.HIGH_ROUTE
	return zoom

func run() -> void:
	var zoom := route_zoom()
	var base: float = 21.0
	check(is_equal_approx(TravelZoom.MAX_SIZE, ROUTE_MOST), "a route opens no further than 45: %f" % TravelZoom.MAX_SIZE)
	check(is_equal_approx(zoom.wanted(base, 0), 1.0), "at rest the camera stays where the player put it")
	zoom.stepped(1000, room(1), room(0))
	check(is_equal_approx(zoom.wanted(base, 1100), 1.0), "one step now and then keeps the one room in focus")
	zoom.stepped(3300, room(2), room(1))
	check(is_equal_approx(zoom.wanted(base, 3400), 1.0), "and so do steps further apart than the camera holds after one")

	# Pacing w, e, w, e: the two rooms and half a room around them, with the view between them.
	zoom.reset()
	for step: int in range(4):
		zoom.stepped(10000 + step * 200, room(1 - step % 2), room(step % 2))
	var pacing: float = zoom.wanted(base, 10700) * base
	var two_rooms: float = maxf(3.0 * TravelZoom.ROOM / zoom.across, 2.0 * TravelZoom.ROOM / zoom.deep)
	check(is_equal_approx(pacing, two_rooms), "pacing between two rooms frames them and half a room around: %f, %f" % [pacing, two_rooms])
	check(pacing < TravelZoom.MAX_SIZE, "well short of the furthest out: %f" % pacing)
	var frame: Dictionary = zoom.framing(10700)
	check((frame["look"] as Vector3).distance_to(room(0).lerp(room(1), 0.5)) < 0.01, "and the view settles between them: %s" % frame["look"])
	check(is_equal_approx(zoom.wanted(300.0, 10700), 1.0), "and never nearer than the player's own zoom")
	check(zoom.wanted(base, 10600 + 500) > 1.0, "a short pause holds the view")
	check(TravelZoom.HOLD_MS < 2000 and is_equal_approx(zoom.wanted(base, 10600 + TravelZoom.HOLD_MS + 100), 1.0),
		"a pause of a little over a second brings it back")

	# A straight run east opens up as far as the cap, and the room ahead stays in sight.
	zoom.reset()
	for step: int in range(8):
		zoom.stepped(20000 + step * 200, room(step + 1), room(step))
	var run_size: float = zoom.wanted(base, 21500) * base
	check(is_equal_approx(run_size, TravelZoom.MAX_SIZE), "a run opens up as far as the cap: %f" % run_size)
	check(run_size > pacing, "further than pacing between two rooms")
	frame = zoom.framing(21500)
	var look: Vector3 = frame["look"]
	var half_across: float = run_size * zoom.across * 0.5
	check(look.x + half_across >= room(9).x + TravelZoom.ROOM * 0.5 - 0.01, "the room ahead is in sight: %s" % look)
	check(absf(look.x - room(8).x) <= TravelZoom.ROOM + 0.01, "and the view stays near the character: %s" % look)
	# North, into the screen, where the view is shallower.
	zoom.reset()
	var north := Vector3(0.0, 0.0, -TravelZoom.ROOM)
	for step: int in range(8):
		zoom.stepped(30000 + step * 200, room(step + 1, north), room(step, north))
	frame = zoom.framing(31500)
	look = frame["look"]
	var half_deep: float = float(frame["size"]) * zoom.deep * 0.5
	check(look.z - half_deep <= room(9, north).z - TravelZoom.ROOM * 0.5 + 0.01, "running north, the room ahead is in sight: %s" % look)
	check(look.z + half_deep >= room(8, north).z + TravelZoom.ROOM * 0.5 - 0.01, "and so is the character's own")

	# Out gently, back in quickly.
	zoom.reset()
	for step: int in range(8):
		zoom.stepped(40000 + step * 200, room(step + 1), room(step))
	zoom.advance(0.1, base, 41500)
	var gone_out: float = zoom.scale - 1.0
	check(gone_out > 0.0, "it eases out at once")
	check(gone_out * base <= SPEED_MOST * 0.1 + 0.01, "but no faster than a gentle pace: %f" % (gone_out * base))
	check(is_equal_approx(zoom.weight, 0.0), "and on a straight run the view stays with the character")
	zoom.stepped(41600, room(8) + NORTH, room(8))
	zoom.advance(0.1, base, 41650)
	check(zoom.weight > 0.0, "and round a corner it starts to settle on the ground covered")
	zoom.scale = TravelZoom.MAX_SIZE / base
	zoom.advance(0.1, base, 60000)
	var come_in: float = (TravelZoom.MAX_SIZE / base - zoom.scale) / (TravelZoom.MAX_SIZE / base - 1.0)
	var back_by: float = come_in * (TravelZoom.MAX_SIZE - base)
	check(back_by > 0.0 and back_by <= SPEED_MOST * 0.1 + 0.01, "it comes back in no faster than it goes out: %f" % back_by)
	for frame_step: int in range(60):
		zoom.advance(1.0 / 30.0, base, 60000)
	check(is_equal_approx(zoom.scale, 1.0) and is_equal_approx(zoom.weight, 0.0), "and ends on the character at the player's zoom")

	# A view held near (third person): a run takes it out to its most and no further, a view already that far out not at
	# all, and its middle stays on the character.
	zoom.reset()
	zoom.most_size = 16.0
	for step: int in range(8):
		zoom.stepped(45000 + step * 200, room(step + 1), room(step))
	check(is_equal_approx(zoom.wanted(8.0, 46500) * 8.0, 16.0), "a view held near runs out to its most: %f" % (zoom.wanted(8.0, 46500) * 8.0))
	check(is_equal_approx(zoom.wanted(16.0, 46500), 1.0) and is_equal_approx(zoom.wanted(40.0, 46500), 1.0), "and from there on a run moves it nowhere")
	for frame_step: int in range(60):
		zoom.advance(1.0 / 30.0, 8.0, 46500)
	check(zoom.scale <= 2.0 + 0.001 and is_equal_approx(zoom.weight, 0.0), "eased, it is no further out and still on the character: %f, %f" % [zoom.scale, zoom.weight])
	zoom.most_size = INF
	# Third person's most: twice the player's zoom at the closest, less the further out, never under the zoom itself.
	var nearest: float = CameraController.third_walk_most(OrbitRig.CLOSEST) / OrbitRig.CLOSEST
	var made_zoom: float = CameraController.PRESETS[CameraController.THIRD_PERSON].y
	var as_made: float = CameraController.third_walk_most(made_zoom) / made_zoom
	check(nearest > as_made and as_made > 1.0 and nearest <= 2.0 + 0.001, "third person runs out most from its closest zoom, less from the view as made: %f, %f" % [nearest, as_made])
	check(CameraController.third_walk_most(1000.0) >= 1000.0, "and never nearer than the player's zoom")
	# The Walking camera setting (FEAT.309): off keeps the player's zoom, gentle goes out less than normal, normal as above.
	var zooms: Array[float] = [OrbitRig.CLOSEST, made_zoom, 60.0]
	var ordered: bool = true
	for player_zoom: float in zooms:
		var off: float = CameraController.third_walk_most(player_zoom, &"off")
		var gentle: float = CameraController.third_walk_most(player_zoom, &"gentle")
		var normal: float = CameraController.third_walk_most(player_zoom, &"normal")
		ordered = ordered and is_equal_approx(off, player_zoom) and gentle >= player_zoom and gentle <= normal \
			and is_equal_approx(normal, CameraController.third_walk_most(player_zoom))
	check(ordered and CameraController.third_walk_most(made_zoom, &"gentle") < CameraController.third_walk_most(made_zoom, &"normal"),
		"walking camera off keeps the zoom, gentle goes out less than normal, normal is the default")
	check(CameraController.walk_camera_in("gentle") == &"gentle" and CameraController.walk_camera_in("") == CameraController.WALK_CAMERA_DEFAULT \
		and CameraController.walk_camera_in(42) == CameraController.WALK_CAMERA_DEFAULT, "a settings file's walking camera, normal where it names none")

	# In a miniature walked in place at half size the rooms are half as far apart, and the pace frames
	# them at half the size, the cap too: it used to take the camera out as far as in the world.
	zoom.reset()
	zoom.room_scale = 0.5
	var half_room := Vector3(TravelZoom.ROOM * 0.5, 0.0, 0.0)
	for step: int in range(4):
		zoom.stepped(50000 + step * 200, room(1 - step % 2, half_room), room(step % 2, half_room))
	var small_pacing: float = zoom.wanted(base * 0.5, 50700) * base * 0.5
	check(is_equal_approx(small_pacing, two_rooms * 0.5), "pacing in a half-size miniature frames half as much: %f, %f" % [small_pacing, two_rooms * 0.5])
	zoom.reset()
	for step: int in range(8):
		zoom.stepped(55000 + step * 200, room(step + 1, half_room), room(step, half_room))
	check(is_equal_approx(zoom.wanted(base * 0.5, 56500) * base * 0.5, TravelZoom.MAX_SIZE * 0.5),
		"and a run there opens up only as far as half the cap: %f" % (zoom.wanted(base * 0.5, 56500) * base * 0.5))
	zoom.room_scale = 1.0

	# Unplaced steps are taken as a straight run, as the pace was before it knew where rooms were.
	zoom.reset()
	for step: int in range(5):
		zoom.stepped(70000 + step * 200)
	check(zoom.wanted(base, 71000) > 2.0, "steps with no place still take the camera out")

	bounds_checks(base)
	rock_checks(base)
	even_pace_checks(base)
	uneven_pace_checks(base)
	wheel_checks(base)
	near_wheel_checks()
	calm_checks(base)
	wheel_place_checks(base)
	high_mode_checks(base)
	follow_response_checks()
	smooth_wheel_and_rest_checks()
	pace_follow_checks()
	walk_in_view_checks()
	new_target_checks()
	await place_checks()
	if failed:
		end_test(1)
		return
	print("travel zoom smoke OK")
	end_test(0)

## Steps `zoom` through `rooms` in turn, 200 ms apart from `start_ms`, advancing it a frame of 1/30 s at a time, and
## returns the camera sizes of those frames.
static func paced(zoom: TravelZoom, base: float, rooms: Array[Vector3], start_ms: int) -> PackedFloat32Array:
	var sizes := PackedFloat32Array()
	var now: int = start_ms
	for index: int in range(1, rooms.size()):
		zoom.stepped(now, rooms[index], rooms[index - 1])
		for frame: int in range(6):
			now += 33
			sizes.append(zoom.advance(1.0 / 30.0, base, now))
		now += 2
	return sizes

## The largest change of size from one frame to the next, the first from `from`.
static func largest_step(sizes: PackedFloat32Array, from: float) -> float:
	var jump: float = 0.0
	var last: float = from
	for size: float in sizes:
		jump = maxf(jump, absf(size - last))
		last = size
	return jump

## Steps `zoom` through `rooms` in turn, `gap_ms` apart from `start_ms`.
static func walk_rooms(zoom: TravelZoom, rooms: Array[Vector3], start_ms: int, gap_ms: int = 200) -> void:
	for index: int in range(1, rooms.size()):
		zoom.stepped(start_ms + (index - 1) * gap_ms, rooms[index], rooms[index - 1])

## The size that frames `bounds` whole, with its margin at rooms of `room` units.
static func whole_size(zoom: TravelZoom, room: float) -> float:
	var grown: Rect2 = zoom.bounded(Vector3.RIGHT, Vector3.BACK, room)
	return maxf(grown.size.x / zoom.across, grown.size.y / zoom.deep)

## In a place drawn apart the pace frames no more than the place (TravelZoom.bounds): the world, with none, as it
## always did; a small instance no further out than its rooms and half a room round them, the view kept on them; a
## large one as the world far from its edge; a miniature at its scale within its own rooms; and no jump where the
## bounds come or go on the move.
func bounds_checks(base: float) -> void:
	var zoom := route_zoom()
	var line: Array[Vector3] = []
	for n: int in range(40):
		line.append(room(n))
	# The world: no bounds, a run to the cap exactly as before (every check above ran with none).
	check(not zoom.bounds.has_area(), "the world has no bounds")
	walk_rooms(zoom, line.slice(0, 9), 100000)
	var world_run: Dictionary = zoom.framing(101500)
	check(is_equal_approx(float(world_run["size"]), TravelZoom.MAX_SIZE), "the world's run still opens up to the cap: %f" % world_run["size"])

	# A house of three rooms in a row, rooms 0 to 2: walked to and fro it frames the house and half a room round,
	# the view on the house.
	var house := Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 0.5, TravelZoom.ROOM * 3.0, TravelZoom.ROOM)
	zoom.reset()
	zoom.bounds = house
	var whole: float = whole_size(zoom, TravelZoom.ROOM)
	walk_rooms(zoom, [room(0), room(1), room(2), room(1), room(0)], 110000)
	var walked: Dictionary = zoom.framing(110700)
	check(float(walked["size"]) <= whole + 0.01, "walking in a small house frames no more than the house: %f of %f" % [walked["size"], whole])
	var grown: Rect2 = house.grow(TravelZoom.ROOM * TravelZoom.BOUNDS_MARGIN_ROOMS)
	var look: Vector3 = walked["look"]
	var half_x: float = float(walked["size"]) * zoom.across * 0.5
	# Kept on it: inside it, or, where the view is the wider, on its middle.
	check((look.x - half_x >= grown.position.x - 0.01 and look.x + half_x <= grown.end.x + 0.01)
		or (2.0 * half_x >= grown.size.x and is_equal_approx(look.x, grown.get_center().x)),
		"and the view is kept on it: %s, %f across" % [look, half_x * 2.0])
	# A run into the house's east wall: the room ahead, past the wall, is not framed.
	zoom.reset()
	zoom.bounds = house
	walk_rooms(zoom, line.slice(0, 3), 120000)
	var at_wall: Dictionary = zoom.framing(120400)
	check(float(at_wall["size"]) <= whole + 0.01, "running into the house's east wall frames the house, not past it: %f" % at_wall["size"])
	# A large instance, Moria's size: a run far from its edge is framed as in the world.
	zoom.reset()
	zoom.bounds = Rect2(-TravelZoom.ROOM * 30.0, -TravelZoom.ROOM * 30.0, TravelZoom.ROOM * 60.0, TravelZoom.ROOM * 60.0)
	walk_rooms(zoom, line.slice(0, 9), 130000)
	var far: Dictionary = zoom.framing(131500)
	check(is_equal_approx(float(far["size"]), TravelZoom.MAX_SIZE) and (far["look"] as Vector3).distance_to(world_run["look"]) < 0.01,
		"a run far inside a large instance is framed as in the world: %f, %s" % [far["size"], far["look"]])
	# Along its south edge -- the rooms walked are its southernmost -- the view stays on the character as in the world,
	# and does not swing north, away from the edge (FIX.218): it was held on the place's side of the margin.
	zoom.reset()
	var south_edge: float = TravelZoom.ROOM * 0.5
	zoom.bounds = Rect2(-TravelZoom.ROOM * 30.0, -TravelZoom.ROOM * 30.0, TravelZoom.ROOM * 60.0, TravelZoom.ROOM * 30.0 + south_edge)
	walk_rooms(zoom, line.slice(0, 9), 135000)
	var edge: Dictionary = zoom.framing(136500)
	check(is_equal_approx(float(edge["size"]), TravelZoom.MAX_SIZE) and (edge["look"] as Vector3).distance_to(world_run["look"]) < 0.01,
		"along an instance's edge the view is the world's, on the character: %f, %s, %s" % [edge["size"], edge["look"], world_run["look"]])
	# Into its corner, west along the south edge to the west one: no further behind than MAX_SHIFT_ROOMS, nor across.
	zoom.reset()
	zoom.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 30.0, TravelZoom.ROOM * 60.0, TravelZoom.ROOM * 30.0 + south_edge)
	var westward: Array[Vector3] = []
	for n: int in range(8, -1, -1):
		westward.append(room(n))
	walk_rooms(zoom, westward, 137000)
	var corner: Dictionary = zoom.framing(138500)
	var off_corner: Vector3 = (corner["look"] as Vector3) - room(0)
	check(absf(off_corner.z) < 0.01 and off_corner.x <= TravelZoom.ROOM * TravelZoom.MAX_SHIFT_ROOMS + 0.01,
		"walked into an instance's corner the view stays behind the character by a room at most, not off to the side: %s" % off_corner)
	# A place a little narrower than the view and a little wider: the view drawn onto its middle fades in (pull()), no
	# jump between the two.
	var looks: Array[float] = []
	for width: float in [TravelZoom.ROOM * 2.9, TravelZoom.ROOM * 3.1]:
		zoom.reset()
		zoom.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 20.0, width, TravelZoom.ROOM * 40.0)
		walk_rooms(zoom, [room(0), room(1), room(0), room(1)], 139000)
		looks.append((zoom.framing(139700)["look"] as Vector3).x)
	check(absf(looks[0] - looks[1]) < TravelZoom.ROOM * 0.25,
		"a place about the view's width moves the view's middle by little as it grows: %s" % [looks])

	# A miniature at two thirds, three rooms by two: scaled, and within its own rooms.
	zoom.reset()
	zoom.room_scale = 2.0 / 3.0
	var small: float = TravelZoom.ROOM * zoom.room_scale
	var way := Vector3(small, 0.0, 0.0)
	zoom.bounds = Rect2(-small * 0.5, -small * 1.5, small * 3.0, small * 2.0)
	walk_rooms(zoom, [room(0, way), room(1, way), room(2, way), room(1, way)], 140000)
	var mini: Dictionary = zoom.framing(140500)
	var mini_whole: float = whole_size(zoom, small)
	check(float(mini["size"]) <= minf(mini_whole, TravelZoom.MAX_SIZE * zoom.room_scale) + 0.01,
		"in a miniature the pace stays within its rooms, at its scale: %f of %f" % [mini["size"], mini_whole])
	var mini_off: Vector3 = (mini["look"] as Vector3) - room(1, way)
	check(maxf(absf(mini_off.x), absf(mini_off.z)) <= small * TravelZoom.MAX_SHIFT_ROOMS + 0.01,
		"and the view no further from the character than a room of its size: %s" % mini_off)
	zoom.room_scale = 1.0
	# The caller sets the bounds of the place as it changes; reset() is a matter of the steps only.
	zoom.bounds = Rect2()

	# No jump where bounds come or go on the move: out at the cap in the world, into a small house, out again.
	zoom.reset()
	var out: PackedFloat32Array = paced(zoom, base, line.slice(0, 16), 150000)
	check(absf(out[-1] - TravelZoom.MAX_SIZE) < 0.5, "out at the cap before the house: %f" % out[-1])
	zoom.bounds = Rect2(house.position + Vector2(room(15).x, 0.0), house.size)
	var inward: PackedFloat32Array = paced(zoom, base, [room(15), room(16), room(17), room(16), room(15), room(16)], 153000)
	var in_step: float = largest_step(inward, out[-1])
	check(inward[-1] < out[-1] - 5.0 and in_step < (TravelZoom.MAX_SIZE - base) * (1.0 - exp(-TravelZoom.IN_RATE / 30.0)) + 0.01,
		"bounds met on the move bring the camera in at the pace's own rate: %f, largest step %f" % [inward[-1], in_step])
	zoom.bounds = Rect2()
	var outward: PackedFloat32Array = paced(zoom, base, line.slice(16, 30), 155000)
	var out_step: float = largest_step(outward, inward[-1])
	check(outward[-1] > inward[-1] + 5.0 and out_step <= SPEED_MOST / 30.0 + 0.01,
		"and left on the move, it goes out no faster than 30 a second: %f, largest step %f" % [outward[-1], out_step])

## Under rock (TravelZoom.under_rock) a place drawn apart is capped at ROCK_MAX_SIZE, scaled in a miniature; the flag
## says nothing without bounds (the world); an open-air instance keeps MAX_SIZE; and coming under rock or out of it on
## the move the size eases, with no jump.
func rock_checks(base: float) -> void:
	check(TravelZoom.ROCK_MAX_SIZE < TravelZoom.MAX_SIZE and is_equal_approx(TravelZoom.ROCK_MAX_SIZE, 40.0),
		"the cap under rock is about 40, nearer than the world's: %f" % TravelZoom.ROCK_MAX_SIZE)
	var zoom := route_zoom()
	var line: Array[Vector3] = []
	for n: int in range(40):
		line.append(room(n))
	var large := Rect2(-TravelZoom.ROOM * 30.0, -TravelZoom.ROOM * 30.0, TravelZoom.ROOM * 60.0, TravelZoom.ROOM * 60.0)
	# Moria's size, under rock: a long run opens only to the rock cap.
	zoom.bounds = large
	zoom.under_rock = true
	walk_rooms(zoom, line.slice(0, 9), 200000)
	var rock_run: Dictionary = zoom.framing(201500)
	check(is_equal_approx(float(rock_run["size"]), TravelZoom.ROCK_MAX_SIZE), "a run under rock opens up to the rock cap: %f" % rock_run["size"])
	var look: Vector3 = rock_run["look"]
	check(look.x + float(rock_run["size"]) * zoom.across * 0.5 >= room(9).x + TravelZoom.ROOM * 0.5 - 0.01,
		"and the room ahead is still in sight: %s" % look)
	# The same place in the open air (Bree's patch): as before.
	zoom.reset()
	zoom.under_rock = false
	walk_rooms(zoom, line.slice(0, 9), 205000)
	check(is_equal_approx(float(zoom.framing(206500)["size"]), TravelZoom.MAX_SIZE), "an open-air instance keeps the world's cap")
	# The flag without bounds, the world: unchanged.
	zoom.reset()
	zoom.bounds = Rect2()
	zoom.under_rock = true
	walk_rooms(zoom, line.slice(0, 9), 210000)
	check(is_equal_approx(float(zoom.framing(211500)["size"]), TravelZoom.MAX_SIZE), "the world is never capped as rock")
	# A cave miniature at two thirds, under rock: the rock cap at its scale.
	zoom.reset()
	zoom.room_scale = 2.0 / 3.0
	zoom.bounds = large
	zoom.under_rock = true
	var way := Vector3(TravelZoom.ROOM * zoom.room_scale, 0.0, 0.0)
	var small_line: Array[Vector3] = []
	for n: int in range(14):
		small_line.append(room(n, way))
	walk_rooms(zoom, small_line, 215000)
	var small_run: float = float(zoom.framing(217500)["size"])
	check(is_equal_approx(small_run, TravelZoom.ROCK_MAX_SIZE * zoom.room_scale), "a miniature under rock is capped at its scale: %f" % small_run)
	zoom.room_scale = 1.0
	# On the move: out at the world's cap, under rock (bounds and flag set together, as MapExplorer sets them), out.
	zoom.reset()
	zoom.bounds = Rect2()
	zoom.under_rock = false
	var out: PackedFloat32Array = paced(zoom, base, line.slice(0, 16), 220000)
	check(absf(out[-1] - TravelZoom.MAX_SIZE) < 0.5, "out at the cap before going under rock: %f" % out[-1])
	zoom.bounds = large
	zoom.under_rock = true
	var inward: PackedFloat32Array = paced(zoom, base, line.slice(15, 25), 223000)
	var in_step: float = largest_step(inward, out[-1])
	check(absf(inward[-1] - TravelZoom.ROCK_MAX_SIZE) < 0.5
		and in_step < (TravelZoom.MAX_SIZE - TravelZoom.ROCK_MAX_SIZE) * (1.0 - exp(-TravelZoom.IN_RATE / 30.0)) + 0.01,
		"under rock on the move the camera eases in to the rock cap: %f, largest step %f" % [inward[-1], in_step])
	zoom.bounds = Rect2()
	zoom.under_rock = false
	var outward: PackedFloat32Array = paced(zoom, base, line.slice(24, 39), 226000)
	var out_step: float = largest_step(outward, inward[-1])
	check(absf(outward[-1] - TravelZoom.MAX_SIZE) < 0.5 and out_step <= SPEED_MOST / 30.0 + 0.01,
		"and out of it, eases back out no faster than 30 a second: %f, largest step %f" % [outward[-1], out_step])

const EAST := Vector3(TravelZoom.ROOM, 0.0, 0.0)
const NORTH := Vector3(0.0, 0.0, -TravelZoom.ROOM)
const FRAME_MS: int = 16

static func strides(zoom: TravelZoom, base: float, way: Vector3, gap_ms: int, start_ms: int, first: int, count: int) -> PackedFloat32Array:
	var sizes := PackedFloat32Array()
	for index: int in range(count):
		var at: int = start_ms + index * gap_ms
		zoom.stepped(at, room(first + index + 1, way), room(first + index, way))
		sizes.append_array(waited(zoom, base, at, gap_ms))
	return sizes

static func waited(zoom: TravelZoom, base: float, from_ms: int, for_ms: int) -> PackedFloat32Array:
	var sizes := PackedFloat32Array()
	for now: int in range(from_ms + FRAME_MS, from_ms + for_ms + 1, FRAME_MS):
		sizes.append(zoom.advance(FRAME_MS / 1000.0, base, now))
	return sizes

static func spread(sizes: PackedFloat32Array) -> float:
	var least: float = INF
	var most: float = -INF
	for size: float in sizes:
		least = minf(least, size)
		most = maxf(most, size)
	return most - least

func even_pace_checks(base: float) -> void:
	var made: float = CameraController.PRESETS[CameraController.THIRD_PERSON].y
	for third: bool in [false, true]:
		var own: float = made if third else base
		for way: Vector3 in [EAST, NORTH]:
			for gap_ms: int in [250, 500, 1000, 1500, 2000, 2500]:
				var zoom := route_zoom()
				if third:
					zoom.most_size = CameraController.third_walk_most(own)
				@warning_ignore("integer_division")
				var warm: int = 8000 / gap_ms
				strides(zoom, own, way, gap_ms, 300000, 0, warm)
				var sizes: PackedFloat32Array = strides(zoom, own, way, gap_ms, 300000 + warm * gap_ms, warm, 8)
				check(spread(sizes) < 0.5, "steps every %d ms leave the camera where it is (third person %s, way %s): %f" % [gap_ms, third, way, spread(sizes)])
	for gap_ms: int in [250, 500]:
		var zoom := route_zoom()
		var out: PackedFloat32Array = strides(zoom, base, EAST, gap_ms, 400000, 0, 16)
		var back: PackedFloat32Array = waited(zoom, base, 400000 + 16 * gap_ms, 2500 - gap_ms)
		check(back[-1] - base <= (out[-1] - base) * 0.1, "2.5 s after a fast run's last step the camera is nine tenths of the way back: %f of %f" % [back[-1], out[-1]])

static func paced_by(zoom: TravelZoom, base: float, gaps_ms: Array[int], start_ms: int) -> PackedFloat32Array:
	var sizes := PackedFloat32Array()
	var at: int = start_ms
	for index: int in range(gaps_ms.size()):
		zoom.stepped(at, room(index + 1), room(index))
		sizes.append_array(waited(zoom, base, at, gaps_ms[index]))
		at += gaps_ms[index]
	return sizes

func uneven_pace_checks(base: float) -> void:
	var fast: Array[int] = []
	fast.resize(12)
	fast.fill(400)
	for late: Array in [[1250, 11.0], [1300, 20.0]]:
		var gaps: Array[int] = fast.duplicate()
		gaps.append(int(late[0]))
		gaps.append_array(fast)
		var sizes: PackedFloat32Array = paced_by(route_zoom(), base, gaps, 800000).slice(300)
		check(spread(sizes) < float(late[1]), "one step %d ms late in a run moves the camera little: %f" % [late[0], spread(sizes)])
	var walks: Array[Array] = [[1100, 1320, 1180, 1290, 1150, 1230, 1310, 1120], [1190, 1210], [1000, 1700, 1100, 1650], [300, 1500, 1500, 1500]]
	for limping: Array in walks:
		var gaps: Array[int] = [1000, 1000, 1000, 1000]
		for index: int in range(24):
			gaps.append(int(limping[index % limping.size()]))
		var sizes: PackedFloat32Array = paced_by(route_zoom(), base, gaps, 850000).slice(650)
		check(spread(sizes) < 0.5, "uneven steps %s keep the camera where it is: %f" % [limping, spread(sizes)])
	var slow: Array[int] = [1300, 1900, 2400, 1250, 1700, 2600, 1300]
	check(spread(paced_by(route_zoom(), base, slow, 900000)) < 0.01, "and slow ones never take it out")
	var stopped := route_zoom()
	paced_by(stopped, base, fast, 950000)
	var back: float = waited(stopped, base, 954800, 3000)[-1]
	stopped.stepped(957800, room(13), room(12))
	check(absf(waited(stopped, base, 957800, 1000)[-1] - back) < 0.01, "a single step after a rest does not take it out again")

func near_wheel_checks() -> void:
	for resting: float in [30.0, 46.0, 100.0]:
		var zoom := route_zoom()
		zoom.choose(21.0, INF)
		var sizes: PackedFloat32Array = strides(zoom, resting, EAST, 250, 1000000, 0, 16)
		check(absf(sizes[-1] - 21.0) < 0.05 and largest_step(sizes, resting) < (resting - 21.0) * 0.1, "with the resting zoom at %f a run goes in to the size on the move, eased: %f" % [resting, sizes[-1]])
		check(is_equal_approx(zoom.weight, 0.0), "the camera on the character there")
		check(zoom.turned(18.9, 21.0, resting, 1004000), "a notch in there is the run's")
		sizes = strides(zoom, resting, EAST, 250, 1004000, 16, 8)
		check(absf(sizes[-1] - 18.9) < 0.05 and spread(sizes) < 0.05, "and stays on screen: %f" % sizes[-1])
		sizes = waited(zoom, resting, 1006000, 5000)
		check(is_equal_approx(sizes[-1], resting) and largest_step(sizes, 18.9) <= SPEED_MOST * FRAME_MS / 1000.0 + 0.01, "after the stop it goes back out to the resting zoom, eased: %f" % sizes[-1])

		zoom = route_zoom()
		var own: float = maxf(resting, TravelZoom.MAX_SIZE)
		check(absf(strides(zoom, resting, EAST, 250, 1100000, 0, 16)[-1] - own) < 0.05, "with no size chosen a run goes no nearer than the resting zoom")
		check(zoom.turned(own * 0.9, own, resting, 1104000) and is_equal_approx(zoom.chosen, own * 0.9), "and a notch in from there is the run's: %f" % zoom.chosen)

	var under := route_zoom()
	under.bounds = Rect2(-TravelZoom.ROOM * 80.0, -TravelZoom.ROOM * 80.0, TravelZoom.ROOM * 160.0, TravelZoom.ROOM * 160.0)
	under.under_rock = true
	strides(under, 46.0, EAST, 250, 1200000, 0, 16)
	check(under.turned(41.4, 46.0, 46.0, 1204000), "with the resting zoom past the cap under rock a notch in on a run is the run's")
	check(absf(strides(under, 46.0, EAST, 250, 1204000, 16, 8)[-1] - 41.4) < 0.05, "and stays")
	var house := route_zoom()
	house.choose(60.0, INF)
	house.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 0.5, TravelZoom.ROOM * 3.0, TravelZoom.ROOM)
	walk_rooms(house, [room(0), room(1), room(2), room(1), room(0)], 1300000)
	check(is_equal_approx(house.wanted(100.0, 1300700) * 100.0, 60.0), "a small place takes a chosen size no nearer than the resting zoom or the size itself: %f" % (house.wanted(100.0, 1300700) * 100.0))

func calm_checks(base: float) -> void:
	var zoom := route_zoom()
	var out: float = strides(zoom, base, EAST, 250, 1400000, 0, 16)[-1]
	zoom.locate = func() -> Vector3: return room(16)
	zoom.calm(1404000)
	check(zoom.wanted(base, 1404050) == 1.0, "through a door to a room of another size the pace starts over")
	check(is_equal_approx(waited(zoom, base, 1404000, 16)[-1], maxf(base + (out - base) * exp(-TravelZoom.IN_RATE * 0.016), out - SPEED_MOST * 0.016)), "the camera on its way in from where it was")
	var shown: float = base * zoom.scale
	check(zoom.turned(shown * 0.9, shown, base, 1404016), "a notch just after the door is still the run's")
	var sizes: PackedFloat32Array = waited(zoom, base, 1404016, 224)
	sizes.append_array(strides(zoom, base, EAST, 250, 1404250, 17, 8))
	check(spread(sizes) < 0.05 and absf(sizes[-1] - shown * 0.9) < 0.05, "and stays on screen through the next steps: %f of %f" % [sizes[-1], shown * 0.9])
	zoom.reset()
	check(is_finite(zoom.chosen), "a relocation keeps the size on the move")
	zoom.forget_choice()
	check(absf(strides(zoom, base, EAST, 250, 1500000, 0, 16)[-1] - TravelZoom.MAX_SIZE) < 0.05, "forgotten, a run opens up as made")

func wheel_checks(base: float) -> void:
	var zoom := route_zoom()
	var out: float = strides(zoom, base, EAST, 250, 500000, 0, 16)[-1]
	check(zoom.turned(out * 0.9, out, base, 504000), "on a run the wheel is the pace's")
	var sizes: PackedFloat32Array = strides(zoom, base, EAST, 250, 504000, 16, 16)
	check(absf(sizes[0] - out * 0.9) < 0.05 and spread(sizes) < 0.05, "a notch in on a run stays on screen: %f, %f" % [sizes[0], sizes[-1]])
	var stopped: PackedFloat32Array = waited(zoom, base, 508000, 4000)
	check(is_equal_approx(stopped[-1], base), "after the stop the camera is at the resting zoom: %f" % stopped[-1])
	zoom.reset()
	var again: float = strides(zoom, base, NORTH, 250, 520000, 0, 16)[-1]
	check(absf(again - out * 0.9) < 0.05, "the next run, after a view put back, goes as far as the wheel said: %f" % again)
	check(zoom.turned(again / 0.9, again, base, 524000) and zoom.turned(again / 0.81, again / 0.9, base, 524000), "notches out are the pace's too")
	sizes = strides(zoom, base, NORTH, 250, 524000, 16, 16)
	check(absf(sizes[-1] - again / 0.81) < 0.05 and sizes[-1] > TravelZoom.MAX_SIZE and spread(sizes) < 0.05, "and stay, past the pace's own furthest: %f" % sizes[-1])
	for notch: int in range(30):
		var before: float = base * zoom.scale
		check(zoom.turned(maxf(OrbitRig.CLOSEST, before * 0.9), before, base, 528000), "every notch in on the run is the pace's")
	check(absf(strides(zoom, base, NORTH, 250, 528000, 32, 8)[-1] - OrbitRig.CLOSEST) < 0.01, "which comes in as far as the wheel does, past the resting zoom")

	zoom = route_zoom()
	var early: float = strides(zoom, base, EAST, 250, 540000, 0, 2)[-1]
	check(early < TravelZoom.MAX_SIZE - 5.0 and zoom.turned(early / 0.9, early, base, 540500) and is_inf(zoom.chosen), "a notch out on the way out sets no size short of the pace's: %f" % early)
	check(absf(strides(zoom, base, EAST, 250, 540500, 2, 16)[-1] - TravelZoom.MAX_SIZE) < 0.05, "and the pace still goes its whole way")
	zoom = route_zoom()
	early = strides(zoom, base, EAST, 250, 550000, 0, 3)[-1]
	check(zoom.turned(early * 0.9, early, base, 550750), "a notch in on the way out is the pace's")
	check(absf(strides(zoom, base, EAST, 250, 550750, 3, 16)[-1] - early * 0.9) < 0.05, "and it goes no further out")
	check(zoom.turned(early * 0.81, early * 0.9, base, 554750 + 900), "in the hold after the last step the wheel is still the pace's")
	var kept: float = zoom.chosen
	waited(zoom, base, 555650, 500)
	check(zoom.scale > 1.0 and not zoom.turned(base * 1.1, base * 1.2, base, 556250) and zoom.chosen == kept, "once the camera comes back in past the grace window it is the resting zoom's")
	check(not zoom.turned(base * 0.9, base, base, 570000) and zoom.chosen == kept, "and at rest")

	zoom = route_zoom()
	var grace_out: float = strides(zoom, base, EAST, 250, 580000, 0, 16)[-1]
	var route_grace_start: int = 583750 + TravelZoom.HOLD_MS - 100
	check(zoom.moving(route_grace_start) and zoom.turned(grace_out * 0.9, grace_out, base, route_grace_start),
		"inward notch near end of hold sets route moving height")
	var route_in_grace: int = 583750 + TravelZoom.HOLD_MS + 150
	check(not zoom.moving(route_in_grace) and zoom.turned(grace_out * 0.81, grace_out * 0.9, base, route_in_grace)
		and is_equal_approx(zoom.chosen, grace_out * 0.81),
		"inward notch during route grace window updates chosen even after moving() expires: %f" % zoom.chosen)

	zoom = route_zoom()
	zoom.choose(30.0, INF)
	zoom.most_size = 54.0
	check(absf(strides(zoom, 36.0, EAST, 250, 590000, 0, 16)[-1] - 54.0) < 0.05, "the high view's size on the move is not third person's")

	zoom = route_zoom()
	zoom.choose(12.0, INF)
	strides(zoom, 10.0, NORTH, 250, 600000, 0, 8)
	var near: Dictionary = zoom.framing(602000)
	check(absf((near["look"] as Vector3).z - room(8, NORTH).z) <= float(near["size"]) * zoom.deep * 0.5, "however near the size, the character is in view: %s" % [near])

func wheel_place_checks(base: float) -> void:
	var zoom := route_zoom()
	zoom.choose(60.0, INF)
	zoom.bounds = Rect2(-TravelZoom.ROOM * 80.0, -TravelZoom.ROOM * 80.0, TravelZoom.ROOM * 160.0, TravelZoom.ROOM * 160.0)
	zoom.under_rock = true
	var rock: float = strides(zoom, base, EAST, 250, 700000, 0, 16)[-1]
	check(absf(rock - TravelZoom.ROCK_MAX_SIZE) < 0.05, "a size chosen in the world is held to the cap under rock: %f" % rock)
	check(zoom.turned(rock / 0.9, rock, base, 704000), "a notch out at the cap under rock is the pace's")
	var sizes: PackedFloat32Array = strides(zoom, base, EAST, 250, 704000, 16, 8)
	check(absf(sizes[-1] - rock / 0.9) < 0.05 and spread(sizes) < 0.05, "and stays on screen: %f" % sizes[-1])
	check(zoom.turned(rock * 0.9, rock / 0.9, base, 706000), "and notches back in")
	check(absf(strides(zoom, base, EAST, 250, 706000, 24, 8)[-1] - rock * 0.9) < 0.05, "stay as well")

	zoom = route_zoom()
	zoom.choose(60.0, INF)
	zoom.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 0.5, TravelZoom.ROOM * 3.0, TravelZoom.ROOM)
	walk_rooms(zoom, [room(0), room(1), room(2), room(1), room(0)], 710000)
	check(float(zoom.framing(710700)["size"]) <= whole_size(zoom, TravelZoom.ROOM) + 0.01, "a size chosen in the world shows no more than a small house takes")

	zoom = route_zoom()
	zoom.choose(50.0, INF)
	zoom.room_scale = 0.5
	var small: float = strides(zoom, base * 0.5, EAST * 0.5, 250, 720000, 0, 16)[-1]
	check(absf(small - 25.0) < 0.05, "in a half-size miniature the chosen size is half as large: %f" % small)
	check(zoom.turned(small * 0.9, small, base * 0.5, 724000) and is_equal_approx(zoom.chosen, 45.0), "and a notch there is kept at full size: %f" % zoom.chosen)

func high_mode_checks(base: float) -> void:
	var zoom := TravelZoom.new()
	check(zoom.high_mode == TravelZoom.HIGH_HEIGHTS, "default high_mode is Two heights")
	var flat: PackedFloat32Array = strides(zoom, base, EAST, 250, 1600000, 0, 12)
	check(spread(flat) < 0.01 and is_equal_approx(flat[-1], base) and is_equal_approx(zoom.weight, 0.0) and zoom.framing(1602750).is_empty(),
		"Two heights stays at resting height until wheel is turned while moving: %f" % flat[-1])
	check(zoom.turned(32.0, base, base, 1603000) and is_equal_approx(zoom.chosen, 32.0), "wheel on move sets moving height further than resting")
	var moved: PackedFloat32Array = strides(zoom, base, EAST, 250, 1603000, 12, 8)
	check(absf(moved[-1] - 32.0) < 0.05 and is_equal_approx(zoom.weight, 0.0), "stays at moving height with view on character: %f" % moved[-1])
	var rest: PackedFloat32Array = waited(zoom, base, 1605000, 4000)
	check(absf(rest[-1] - base) < 0.05, "eases back to resting height after stop: %f" % rest[-1])
	check(not zoom.turned(19.0, base, base, 1610000) and is_equal_approx(zoom.chosen, 32.0), "wheel at rest does not change moving height")
	var next_run: PackedFloat32Array = strides(zoom, base, EAST, 250, 1620000, 0, 12)
	check(absf(next_run[-1] - 32.0) < 0.05 and is_equal_approx(zoom.weight, 0.0), "next run eases to remembered moving height: %f" % next_run[-1])
	check(zoom.turned(14.0, 32.0, base, 1623000) and is_equal_approx(zoom.chosen, 14.0), "wheel on move can set moving height nearer than resting")
	var nearer: PackedFloat32Array = strides(zoom, base, EAST, 250, 1623000, 12, 8)
	check(absf(nearer[-1] - 14.0) < 0.05 and is_equal_approx(zoom.weight, 0.0), "nearer moving height holds on move: %f" % nearer[-1])
	var grace_start: int = 1624750 + TravelZoom.HOLD_MS - 100
	check(zoom.moving(grace_start) and zoom.turned(15.0, 14.0, base, grace_start), "wheel turn near end of hold is moving")
	var in_grace: int = 1624750 + TravelZoom.HOLD_MS + 150
	check(not zoom.moving(in_grace) and is_equal_approx(zoom.wanted(base, in_grace) * base, 15.0),
		"wanted() holds moving target during grace window without drifting back: %f" % (zoom.wanted(base, in_grace) * base))
	check(zoom.turned(16.0, 15.0, base, in_grace) and is_equal_approx(zoom.chosen, 16.0),
		"wheel turn within WHEEL_GRACE_MS after stop stays attributed to moving height")
	var past_grace: int = in_grace + TravelZoom.WHEEL_GRACE_MS + 100
	check(not zoom.turned(18.0, 16.0, base, past_grace) and is_equal_approx(zoom.chosen, 16.0),
		"wheel turn past WHEEL_GRACE_MS adjusts resting height and keeps moving height")
	var mid_ease := TravelZoom.new()
	mid_ease.choose(40.0, INF)
	strides(mid_ease, base, EAST, 250, 1630000, 0, 2)
	var mid_at: int = 1630300
	check(mid_ease.turned(34.5, 31.0, base, mid_at) and is_equal_approx(mid_ease.chosen, 40.0)
		and is_equal_approx(mid_ease.scale, 34.5 / base),
		"mid-ease wheel turn in direction of travel hurries ease without overwriting chosen: %f" % mid_ease.chosen)
	check(mid_ease.turned(28.0, 34.5, base, mid_at + 50) and is_equal_approx(mid_ease.chosen, 28.0),
		"mid-ease wheel turn opposite travel sets chosen: %f" % mid_ease.chosen)
	zoom.reset()
	var slow_heights: PackedFloat32Array = strides(zoom, base, EAST, 2000, 1640000, 0, 8)
	check(spread(slow_heights) < 0.05, "slow 2 s walk in Two heights does not pump: %f" % spread(slow_heights))

	var one := TravelZoom.new()
	one.high_mode = TravelZoom.HIGH_ONE
	var one_sizes: PackedFloat32Array = strides(one, base, EAST, 250, 1700000, 0, 12)
	check(spread(one_sizes) < 0.01 and is_equal_approx(one_sizes[-1], base) and is_equal_approx(one.weight, 0.0),
		"One height never changes height on the move: %f" % one_sizes[-1])
	check(not one.turned(25.0, base, base, 1703000) and is_inf(one.chosen), "One height wheel always adjusts resting height")

	var little := TravelZoom.new()
	little.high_mode = TravelZoom.HIGH_LITTLE
	var little_sizes: PackedFloat32Array = strides(little, base, EAST, 250, 1800000, 0, 12)
	check(absf(little_sizes[-1] - base * TravelZoom.LITTLE_FACTOR) < 0.05 and is_equal_approx(little.weight, 0.0) and little.framing(1802750).is_empty(),
		"Out a little eases to 1.25x resting height on the character: %f" % little_sizes[-1])
	check(not little.turned(24.0, little_sizes[-1], base, 1803000) and is_inf(little.chosen), "Out a little wheel adjusts resting height")
	little.reset()
	var slow_little: PackedFloat32Array = strides(little, base, EAST, 2000, 1820000, 0, 8)
	check(spread(slow_little) < 0.05, "slow 2 s walk in Out a little does not pump: %f" % spread(slow_little))
	little.reset()
	little.bounds = Rect2(-TravelZoom.ROOM * 80.0, -TravelZoom.ROOM * 80.0, TravelZoom.ROOM * 160.0, TravelZoom.ROOM * 160.0)
	little.under_rock = true
	var rock_capped: float = strides(little, 36.0, EAST, 250, 1840000, 0, 12)[-1]
	check(absf(rock_capped - TravelZoom.ROCK_MAX_SIZE) < 0.05, "Out a little respects bounds/under_rock cap: %f" % rock_capped)
	little.reset()
	var past_cap: float = strides(little, 46.0, EAST, 250, 1860000, 0, 12)[-1]
	check(is_equal_approx(past_cap, 46.0), "Out a little never shrinks below resting base when base exceeds place cap: %f" % past_cap)

func follow_response_checks() -> void:
	var rig := OrbitRig.new()
	rig.room_scale = 1.0
	rig.camera.size = 12.0
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE_NEAR), "near zoom tightens follow response: %f" % rig.follow_response())
	rig.camera.size = OrbitRig.FOLLOW_NEAR_SIZE
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE_NEAR), "at FOLLOW_NEAR_SIZE response is FOLLOW_RESPONSE_NEAR")
	rig.camera.size = (OrbitRig.FOLLOW_NEAR_SIZE + OrbitRig.FOLLOW_FAR_SIZE) * 0.5
	var mid: float = rig.follow_response()
	check(mid > OrbitRig.FOLLOW_RESPONSE and mid < OrbitRig.FOLLOW_RESPONSE_NEAR, "mid zoom interpolates follow response: %f" % mid)
	rig.camera.size = OrbitRig.FOLLOW_FAR_SIZE
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE), "at FOLLOW_FAR_SIZE response is FOLLOW_RESPONSE")
	rig.camera.size = 50.0
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE), "far zoom stays at FOLLOW_RESPONSE")
	rig.room_scale = 0.5
	rig.camera.size = OrbitRig.FOLLOW_NEAR_SIZE * 0.5
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE_NEAR), "follow response scales with room_scale")
	rig.third = true
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE), "third person keeps FOLLOW_RESPONSE even at near zoom: %f" % rig.follow_response())
	rig.third = false
	rig.follow_tighten = false
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE), "follow_tighten false keeps FOLLOW_RESPONSE: %f" % rig.follow_response())
	rig.follow_tighten = true
	check(is_equal_approx(rig.follow_response(), OrbitRig.FOLLOW_RESPONSE_NEAR), "high view with follow_tighten tightens to FOLLOW_RESPONSE_NEAR")
	rig.free()

func smooth_wheel_and_rest_checks() -> void:
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.snap_zoom(21.0)
	rig.zoom_requested.connect(func(wanted: float, _was: float) -> void: rig.ease_zoom_to(wanted))
	check(rig.at_rest() and not rig.zoom_easing(), "rig starts at rest with no zoom ease")
	rig.wheel(false)
	var first_target: float = 21.0 * 0.9
	check(is_equal_approx(rig.zoom_target(), first_target) and is_equal_approx(rig.camera.size, 21.0),
		"wheel notch sets zoom_target without jumping camera.size immediately: %f, %f" % [rig.zoom_target(), rig.camera.size])
	check(rig.zoom_easing() and not rig.at_rest(), "zoom_easing is true and at_rest is false during wheel ease")
	for _i: int in range(3):
		rig.process_frame_work(1.0 / 60.0)
	check(rig.camera.size < 21.0 and rig.camera.size > first_target + 0.1,
		"wheel zoom eases smoothly over frames: %f" % rig.camera.size)
	rig.wheel(false)
	var second_target: float = first_target * 0.9
	check(is_equal_approx(rig.zoom_target(), second_target),
		"rapid second notch stacks on zoom_target: %f vs %f" % [rig.zoom_target(), second_target])
	for _i: int in range(30):
		rig.process_frame_work(1.0 / 60.0)
	check(is_equal_approx(rig.camera.size, second_target) and not rig.zoom_easing() and rig.at_rest(),
		"wheel ease settles to stacked target and restores at_rest: %f" % rig.camera.size)
	rig.zoom_settled = false
	check(not rig.at_rest(), "at_rest returns false while zoom_settled is false")
	rig.zoom_settled = true
	check(rig.at_rest(), "at_rest returns true once zoom_settled is true")
	root.remove_child(rig)
	rig.free()

	var zoom := TravelZoom.new()
	zoom.choose(35.0, INF)
	walk_rooms(zoom, [room(0), room(1), room(2), room(3)], 1900000, 200)
	zoom.advance(0.05, 21.0, 1900650)
	check(not zoom.at_rest(), "TravelZoom.at_rest is false while easing scale or pace_velocity")
	for i: int in range(120):
		zoom.advance(1.0 / 30.0, 21.0, 1905000 + i * 33)
	check(zoom.at_rest(), "TravelZoom.at_rest returns true once settled")

func pace_follow_checks() -> void:
	var zoom := TravelZoom.new()
	zoom.stepped(2000000, room(1), room(0))
	check(zoom.pace_velocity.length() < 0.01, "single step has zero pace_velocity")
	zoom.stepped(2000250, room(2), room(1))
	check(zoom.pace_velocity.x > 10.0 and absf(zoom.pace_velocity.z) < 0.01,
		"two straight east steps compute east pace_velocity: %s" % zoom.pace_velocity)
	var cap: float = TravelZoom.MAX_PACE_SPEED_ROOMS * TravelZoom.ROOM
	zoom.stepped(2000260, room(3), room(2))
	check(zoom.pace_velocity.length() <= cap + 0.01, "pace_velocity respects MAX_PACE_SPEED_ROOMS cap: %f" % zoom.pace_velocity.length())
	zoom.stepped(2000460, room(2), room(3))
	check(zoom.pace_velocity.length() < 0.01, "reversal drops pace_velocity to zero: %s" % zoom.pace_velocity)
	zoom.stepped(2000660, room(3), room(2))
	zoom.stepped(2000860, room(4), room(3))
	check(zoom.pace_velocity.x > 10.0, "resumed straight run rebuilds pace_velocity")
	zoom.stepped(2001060, room(4) + NORTH, room(4))
	check(zoom.pace_velocity.length() < 0.01, "90-degree zigzag drops pace_velocity to zero: %s" % zoom.pace_velocity)
	zoom.stepped(2001260, room(4) + NORTH * 2.0, room(4) + NORTH)
	check(zoom.pace_velocity.z < -10.0, "straight north run builds north pace_velocity: %s" % zoom.pace_velocity)
	for i: int in range(60):
		zoom.advance(1.0 / 30.0, 21.0, 2005000 + i * 33)
	check(zoom.pace_velocity.length() < 0.01 and zoom.at_rest(), "pace_velocity decays to zero after stopping")

	var rig := OrbitRig.new()
	var target := Node3D.new()
	root.add_child(target)
	root.add_child(rig)
	rig.follow(target, true)
	rig.pace_smooth_enabled = true
	rig.follow_tighten = true
	rig.third = false
	rig.pace_velocity = Vector3(64.0, 0.0, 0.0)
	var max_lead: float = OrbitRig.PACE_LEAD_MAX_ROOMS * Grid.SIZE
	for _i: int in range(40):
		target.global_position += Vector3(64.0 / 60.0, 0.0, 0.0)
		rig.process_frame_work(1.0 / 60.0)
	check(rig.pace_lead().x > 0.5 and rig.pace_lead().length() <= max_lead + 0.01 and not rig.at_rest(),
		"pace-smoothed follow builds capped forward lead and reports not at_rest: %s" % rig.pace_lead())
	rig.pace_velocity = Vector3.ZERO
	for _i: int in range(120):
		rig.process_frame_work(1.0 / 60.0)
	check(rig.pace_lead().length() < 0.01 and rig.at_rest(),
		"lead decays to zero and at_rest returns true after pace stops: %s" % rig.pace_lead())
	rig.pace_smooth_enabled = false
	rig.pace_velocity = Vector3(64.0, 0.0, 0.0)
	for _i: int in range(10):
		rig.process_frame_work(1.0 / 60.0)
	check(rig.pace_lead().length() < 0.001, "pace_smooth_enabled false prevents pace lead")
	rig.pace_smooth_enabled = true
	for _i: int in range(20):
		target.global_position += Vector3(64.0 / 60.0, 0.0, 0.0)
		rig.process_frame_work(1.0 / 60.0)
	rig.follow_enabled = false
	check(rig.pace_lead().length() > 0.1 and not rig.at_rest(), "non-zero pace lead holds at_rest false before frame work")
	rig.process_frame_work(1.0 / 60.0)
	check(rig.pace_lead() == Vector3.ZERO and rig.at_rest(),
		"unfollowing clears pace lead and restores at_rest on next frame")
	root.remove_child(rig)
	root.remove_child(target)
	rig.free()
	target.free()

const WALK_ROOMS: int = 14
const WALK_EVEN: Array[int] = [250]
const WALK_QUICK: Array[int] = [120]
const WALK_QUEUED: Array[int] = [30, 30, 30, 510]
const WALK_AHEAD_MOST: float = 0.4

func walk_in_view_checks() -> void:
	var ways: Dictionary[String, Vector3] = {"east": Vector3.RIGHT, "west": Vector3.LEFT, "north": Vector3.FORWARD, "south": Vector3.BACK}
	var paces: Dictionary[String, Array] = {"even 250": WALK_EVEN, "quick 120": WALK_QUICK, "queued 4 in 600": WALK_QUEUED}
	var views: Array[Dictionary] = []
	for base: float in [8.0, 14.0, 21.0, 36.0, 52.0]:
		views.append({"mode": TravelZoom.HIGH_ONE, "base": base})
	views.append({"mode": TravelZoom.HIGH_HEIGHTS, "base": 21.0, "moving": 8.0})
	views.append({"mode": TravelZoom.HIGH_HEIGHTS, "base": 21.0, "moving": 45.0})
	views.append({"mode": TravelZoom.HIGH_HEIGHTS, "base": 8.0, "moving": 45.0})
	views.append({"mode": TravelZoom.HIGH_LITTLE, "base": 21.0})
	views.append({"mode": TravelZoom.HIGH_ROUTE, "base": 21.0})
	views.append({"mode": TravelZoom.HIGH_ROUTE, "base": 8.0})
	views.append({"mode": TravelZoom.HIGH_ONE, "base": 21.0, "calm": true})
	views.append({"mode": TravelZoom.HIGH_ONE, "base": 8.0, "calm": true})
	for view: Dictionary in views:
		for pace: String in paces:
			for frame_ms: int in [17, 55]:
				for way: String in ways:
					var walked: Dictionary = walked_in_view(view, ways[way], paces[pace], frame_ms)
					var told: String = "%s %s, %s, %d ms frames: ahead at most %.2f, least %.2f, mean %.2f, by second %s, size %.1f to %.1f, fastest %.1f/s" % [
						view, way, pace, frame_ms, walked["most"], walked["least"], walked["mean"], walked["seconds"], view["base"], walked["widest"], walked["fastest"]]
					print("WALK ", told)
					check(float(walked["most"]) <= WALK_AHEAD_MOST, "the figure keeps to the middle of the view: " + told)
					check(float(walked["least"]) >= -WALK_AHEAD_MOST, "nor does the view run on without it: " + told)
					check(float(walked["fastest"]) <= SPEED_MOST + 0.5, "and the view opens and comes back no faster than 30 a second: " + told)
					if view["mode"] == TravelZoom.HIGH_ROUTE:
						check(float(walked["widest"]) <= maxf(ROUTE_MOST, float(view["base"])) + 0.01, "a route opens no further than 45: " + told)
					if view.has("calm"):
						continue
					check(float(walked["mean"]) <= 0.02, "with more of the view ahead of it than behind: " + told)

func new_target_checks() -> void:
	for size: float in [8.0, 21.0]:
		var rig := OrbitRig.new()
		var figure := Node3D.new()
		var other := Node3D.new()
		root.add_child(figure)
		root.add_child(other)
		root.add_child(rig)
		other.position = Vector3(TravelZoom.ROOM, 0.0, 0.0)
		rig.snap_zoom(size)
		rig.follow(figure, true)
		for _frame: int in 30:
			rig.process_frame_work(1.0 / 60.0)
		var before: Vector3 = rig.look_point()
		rig.follow(other)
		var turned: float = rig.look_point().distance_to(before)
		check(turned < 0.01, "at size %.0f a new thing to follow does not move the view by itself: %.2f" % [size, turned])
		rig.process_frame_work(1.0 / 60.0)
		var first: float = rig.look_point().distance_to(before)
		check(first < TravelZoom.ROOM * 0.4, "and the first frame only starts toward it: %.2f" % first)
		for _frame: int in 180:
			rig.process_frame_work(1.0 / 60.0)
		check(rig.look_point().distance_to(other.position + rig.follow_offset()) < 0.05, "and the view ends on it")
		for node: Node in [rig, other, figure]:
			root.remove_child(node)
			node.free()

func walked_in_view(view: Dictionary, way: Vector3, gaps: Array, frame_ms: int) -> Dictionary:
	var zoom := TravelZoom.new()
	zoom.high_mode = view["mode"]
	if view.has("moving"):
		zoom.choose(float(view["moving"]), INF)
	var base: float = view["base"]
	var rig := OrbitRig.new()
	var figure := Node3D.new()
	root.add_child(figure)
	root.add_child(rig)
	rig.camera.h_offset = 0.0
	rig.yaw = 0.13
	rig.pitch = 0.605
	rig.max_zoom = TravelZoom.MAX_SIZE
	rig.pace_smooth_enabled = not bool(view.get("calm", false))
	rig.snap_zoom(base)
	rig.follow(figure, true)
	var screen: Vector2 = root.get_visible_rect().size
	var axis: int = 0 if absf(way.x) > 0.5 else 1
	var toward: float = signf((rig.camera.unproject_position(way) - rig.camera.unproject_position(Vector3.ZERO))[axis])
	var timing := MovementTiming.new()
	var delta: float = float(frame_ms) / 1000.0
	var now: int = 3000000
	var next: int = now
	var rooms: int = 0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var began: int = now
	var seconds: float = 1.0
	var most: float = -INF
	var least: float = INF
	var total: float = 0.0
	var frames: int = 0
	var shares := PackedStringArray()
	var widest: float = base
	var fastest: float = 0.0
	while rooms < WALK_ROOMS or now < next + 1500:
		while rooms < WALK_ROOMS and now >= next:
			from = figure.position
			seconds = timing.observe(next)
			zoom.stepped(next, way * TravelZoom.ROOM * float(rooms + 1), way * TravelZoom.ROOM * float(rooms))
			to = way * TravelZoom.ROOM * float(rooms + 1)
			began = now
			next += int(gaps[rooms % gaps.size()])
			rooms += 1
		zoom.set_view(screen, Rect2(Vector2.ZERO, screen), rig.yaw, rig.pitch)
		var was: float = rig.camera.size
		rig.camera.size = minf(zoom.advance(delta, base, now), rig.max_zoom)
		rig.pace_look = zoom.look
		rig.pace_weight = zoom.weight
		rig.pace_velocity = zoom.pace_velocity
		var there: Vector3 = from.lerp(to, clampf(float(now + frame_ms - began) / 1000.0 / seconds, 0.0, 1.0))
		rig.body_step = there - figure.position
		rig.process_frame_work(delta)
		widest = maxf(widest, rig.camera.size)
		fastest = maxf(fastest, absf(rig.camera.size - was) / delta)
		now += frame_ms
		figure.position = there
		var at: Vector2 = rig.camera.unproject_position(figure.position + rig.follow_offset()) / screen * 2.0 - Vector2.ONE
		var ahead: float = at[axis] * toward
		most = maxf(most, ahead)
		least = minf(least, ahead)
		total += ahead
		frames += 1
		if float(now - 3000000) / 1000.0 >= float(shares.size() + 1):
			shares.append("%.2f" % ahead)
	root.remove_child(rig)
	root.remove_child(figure)
	rig.free()
	figure.free()
	return {"most": most, "least": least, "mean": total / float(maxi(frames, 1)), "seconds": " ".join(shares), "widest": widest, "fastest": fastest}

func place_checks() -> void:
	var folder: String = test_path("travel_zoom_smoke")
	DirAccess.make_dir_recursive_absolute(folder)
	var adit: Array[String] = [LocalSpaces.made_up_map(),
		LocalSpaces.room_xml("9", "", "Street", Vector3i(8, 0, 0), "ROAD", {"west": "8", "north": "72"}),
		LocalSpaces.room_xml("72", "", "Adit", Vector3i(90, 80, 0), "TUNNEL", {"south": "9", "east": "73"}),
		LocalSpaces.room_xml("73", "", "End of the Adit", Vector3i(91, 80, 0), "TUNNEL", {"west": "72"})]
	var map_path: String = SeedMaps.write(folder.path_join("map"), SeedMaps.join(adit))
	var spaces: Dictionary = LocalSpaces.made_up_spaces()
	(spaces["spaces"] as Dictionary).erase("cave:test")
	(spaces["spaces"] as Dictionary)["adit:test"] = {"rooms": ["72", "73"], "front": "9 north", "origin": "hand", "display": "instance"}
	var overlay_path: String = folder.path_join("spaces.json")
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(spaces)) == OK, "the made-up spaces are written")
	var app: Node3D = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	var baked: String = folder.path_join("bake")
	check_eq(BakedFixture.bake(map_path, overlay_path, baked), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked, func() -> void:
		app.startup_watch.begin_load(map_path, overlay_path)
		if await await_until(func() -> bool: return not app.loading, 120.0, "the map load") and app.catalogue != null:
			await places_of(app)
		else:
			check(false, "the explorer loads the made-up map"))
	root.remove_child(app)
	app.queue_free()
	await process_frame

func places_of(app: Node3D) -> void:
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_ROUTE)
	var window: MapWindow = app.window
	var street: Dictionary = await paced_in(app, ["1", "2", "3", "4", "5", "6"])
	check(not (street["bounds"] as Rect2).has_area() and not bool(street["rock"]), "the world bounds nothing and is no rock: %s" % street)
	check(float(street["widest"]) > float(street["rest"]) * 1.5 and float(street["widest"]) <= TravelZoom.MAX_SIZE + 0.05,
		"a run along the street takes the camera out, no further than the cap: %s" % street)
	var cottage: Dictionary = await paced_in(app, ["40", "41", "40", "41", "40"])
	var small: float = TravelZoom.ROOM * window.drawn_scale("40")
	check(window.active_frame == MapLayout.WORLD and small < TravelZoom.ROOM * 0.99, "the cottage is drawn small in the world: %f" % small)
	check((cottage["bounds"] as Rect2).size.is_equal_approx(Vector2.ONE * TravelZoom.ROOM) and not bool(cottage["rock"]),
		"a miniature bounds the pace by its own two rooms, which fill one cell between them, and is no rock: %s" % cottage)
	check(float(cottage["widest"]) <= maxf(float(cottage["whole"]), float(cottage["rest"])) + 0.05, "pacing in it frames no more than it: %s" % cottage)
	var tower: Dictionary = await paced_in(app, ["52"])
	check(window.active_frame == &"tower:test" and (tower["bounds"] as Rect2).size.is_equal_approx(Vector2.ONE * TravelZoom.ROOM) and not bool(tower["rock"]),
		"an instance bounds the pace by the rooms of the storey walked, a tower is no rock: %s" % tower)
	var cave: Dictionary = await paced_in(app, ["70", "71", "70", "71", "70"])
	check(window.active_frame == MapLayout.WORLD and (cave["bounds"] as Rect2).size.is_equal_approx(Vector2(TravelZoom.ROOM * 2.0, TravelZoom.ROOM))
		and bool(cave["rock"]), "a cave the rules found, drawn in place, bounds the pace by its rooms, under rock: %s" % cave)
	check(float(cave["widest"]) <= maxf(minf(float(cave["whole"]), TravelZoom.ROCK_MAX_SIZE), float(cave["rest"])) + 0.05,
		"pacing in it frames no more than it, nor past the rock cap: %s" % cave)
	var adit: Dictionary = await paced_in(app, ["72", "73", "72", "73", "72"])
	check(window.active_frame == &"adit:test" and (adit["bounds"] as Rect2).size.is_equal_approx(Vector2(TravelZoom.ROOM * 2.0, TravelZoom.ROOM))
		and bool(adit["rock"]), "a cave drawn as an instance bounds the pace by its rooms, under rock: %s" % adit)
	var back: Dictionary = await paced_in(app, ["3"])
	check(not (back["bounds"] as Rect2).has_area() and not bool(back["rock"]), "back in the street nothing bounds the pace: %s" % back)

func paced_in(app: Node3D, rooms: Array[String]) -> Dictionary:
	app.navigator.request_room(rooms[0], true)
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "the window round %s is drawn whole" % rooms[0])
	app.camera_controller.focus_room()
	for i: int in range(PLACE_FRAMES):
		await process_frame
	var zoom: TravelZoom = app.travel_zoom
	var rest: float = app.rig.camera.size
	var widest: float = rest
	for id: String in rooms.slice(1):
		app.navigator.request_room(id)
		var until: int = Time.get_ticks_msec() + STEP_MS
		while Time.get_ticks_msec() < until:
			await process_frame
			widest = maxf(widest, app.rig.camera.size)
	var whole: float = whole_size(zoom, TravelZoom.ROOM * app.window.drawn_scale(rooms[0])) if zoom.bounds.has_area() else INF
	return {"bounds": zoom.bounds, "rock": zoom.under_rock, "rest": rest, "widest": widest, "whole": whole}
