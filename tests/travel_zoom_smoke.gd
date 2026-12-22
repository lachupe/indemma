# tier: map
extends "res://tests/test_support.gd"

# The map camera's pace: one room in focus at rest; moving steadily, the ground the recent steps
# covered plus half a room around it -- two rooms and a little more pacing back and forth, as far as
# the cap on a long run -- and back in, quickly, once the moves stop.
#
# In a place drawn apart -- an instance, a miniature drawn smaller -- it frames no more than the place's rooms
# and half a room round them, the view kept on them (TravelZoom.bounds); the world, which has none, as it always
# did. A place drawn apart under rock (TravelZoom.under_rock: Moria, a cave) is capped nearer, at ROCK_MAX_SIZE; the
# world and an open-air place (Bree's patch) keep MAX_SIZE. With --map, walks in the world, the Prancing Pony, the
# house of 2447, the cave of 116029, Moria, the cave of 112311 and Bree's patch.
#
#   ./run.sh --headless --script tests/travel_zoom_smoke.gd [-- --map=/path/to/arda.xml]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Room `n` along a line from the origin, `way` being one room's step.
static func room(n: int, way: Vector3 = Vector3(TravelZoom.ROOM, 0.0, 0.0)) -> Vector3:
	return way * float(n)

func run() -> void:
	var zoom := TravelZoom.new()
	var base: float = 21.0
	check(is_equal_approx(TravelZoom.MAX_SIZE, 98.0 * 0.7), "the furthest out is seventy per cent of the 98 it was: %f" % TravelZoom.MAX_SIZE)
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
	check(pacing < TravelZoom.MAX_SIZE * 0.7, "well short of the furthest out: %f" % pacing)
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
	check(run_size > pacing * 1.5, "much further than pacing between two rooms")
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
	check(gone_out * base <= TravelZoom.OUT_SPEED * 0.1 + 0.01, "but no faster than a gentle pace: %f" % (gone_out * base))
	check(zoom.weight > 0.0, "and the view starts to settle on the ground covered")
	zoom.scale = TravelZoom.MAX_SIZE / base
	zoom.advance(0.1, base, 60000)
	var come_in: float = (TravelZoom.MAX_SIZE / base - zoom.scale) / (TravelZoom.MAX_SIZE / base - 1.0)
	check(come_in > 1.0 - exp(-2.4 * 0.1) + 0.05, "it comes back in faster than it used to: %f" % come_in)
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
	var mapped: bool = false
	for argument: String in OS.get_cmdline_user_args():
		mapped = mapped or argument.begins_with("--map=")
	if mapped:
		await map_checks()
	else:
		print("travel zoom smoke: no --map given, the real map's places were not checked")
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
	var zoom := TravelZoom.new()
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
	check(inward[-1] < out[-1] - 10.0 and in_step < (TravelZoom.MAX_SIZE - base) * (1.0 - exp(-TravelZoom.IN_RATE / 30.0)) + 0.01,
		"bounds met on the move bring the camera in at the pace's own rate: %f, largest step %f" % [inward[-1], in_step])
	zoom.bounds = Rect2()
	var outward: PackedFloat32Array = paced(zoom, base, line.slice(16, 30), 155000)
	var out_step: float = largest_step(outward, inward[-1])
	check(outward[-1] > inward[-1] + 10.0 and out_step <= TravelZoom.OUT_SPEED / 30.0 + 0.01,
		"and left on the move, it goes out no faster than OUT_SPEED: %f, largest step %f" % [outward[-1], out_step])

## Under rock (TravelZoom.under_rock) a place drawn apart is capped at ROCK_MAX_SIZE, scaled in a miniature; the flag
## says nothing without bounds (the world); an open-air instance keeps MAX_SIZE; and coming under rock or out of it on
## the move the size eases, with no jump.
func rock_checks(base: float) -> void:
	check(TravelZoom.ROCK_MAX_SIZE < TravelZoom.MAX_SIZE and is_equal_approx(TravelZoom.ROCK_MAX_SIZE, 40.0),
		"the cap under rock is about 40, nearer than the world's: %f" % TravelZoom.ROCK_MAX_SIZE)
	var zoom := TravelZoom.new()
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
	check(absf(outward[-1] - TravelZoom.MAX_SIZE) < 0.5 and out_step <= TravelZoom.OUT_SPEED / 30.0 + 0.01,
		"and out of it, eases back out no faster than OUT_SPEED: %f, largest step %f" % [outward[-1], out_step])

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
				var zoom := TravelZoom.new()
				if third:
					zoom.most_size = CameraController.third_walk_most(own)
				@warning_ignore("integer_division")
				var warm: int = 8000 / gap_ms
				strides(zoom, own, way, gap_ms, 300000, 0, warm)
				var sizes: PackedFloat32Array = strides(zoom, own, way, gap_ms, 300000 + warm * gap_ms, warm, 8)
				check(spread(sizes) < 0.5, "steps every %d ms leave the camera where it is (third person %s, way %s): %f" % [gap_ms, third, way, spread(sizes)])
	for gap_ms: int in [250, 500]:
		var zoom := TravelZoom.new()
		var out: PackedFloat32Array = strides(zoom, base, EAST, gap_ms, 400000, 0, 16)
		var back: PackedFloat32Array = waited(zoom, base, 400000 + 16 * gap_ms, 1750 - gap_ms)
		check(back[-1] - base <= (out[-1] - base) * 0.1, "1.75 s after a fast run's last step the camera is nine tenths of the way back: %f of %f" % [back[-1], out[-1]])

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
		var sizes: PackedFloat32Array = paced_by(TravelZoom.new(), base, gaps, 800000).slice(300)
		check(spread(sizes) < float(late[1]), "one step %d ms late in a run moves the camera little: %f" % [late[0], spread(sizes)])
	var walks: Array[Array] = [[1100, 1320, 1180, 1290, 1150, 1230, 1310, 1120], [1190, 1210], [1000, 1700, 1100, 1650], [300, 1500, 1500, 1500]]
	for limping: Array in walks:
		var gaps: Array[int] = [1000, 1000, 1000, 1000]
		for index: int in range(24):
			gaps.append(int(limping[index % limping.size()]))
		var sizes: PackedFloat32Array = paced_by(TravelZoom.new(), base, gaps, 850000).slice(650)
		check(spread(sizes) < 0.5, "uneven steps %s keep the camera where it is: %f" % [limping, spread(sizes)])
	var slow: Array[int] = [1300, 1900, 2400, 1250, 1700, 2600, 1300]
	check(spread(paced_by(TravelZoom.new(), base, slow, 900000)) < 0.01, "and slow ones never take it out")
	var stopped := TravelZoom.new()
	paced_by(stopped, base, fast, 950000)
	var back: float = waited(stopped, base, 954800, 3000)[-1]
	stopped.stepped(957800, room(13), room(12))
	check(absf(waited(stopped, base, 957800, 1000)[-1] - back) < 0.01, "a single step after a rest does not take it out again")

func near_wheel_checks() -> void:
	for resting: float in [30.0, 46.0, 100.0]:
		var zoom := TravelZoom.new()
		zoom.choose(21.0, INF)
		var sizes: PackedFloat32Array = strides(zoom, resting, EAST, 250, 1000000, 0, 16)
		check(absf(sizes[-1] - 21.0) < 0.05 and largest_step(sizes, resting) < (resting - 21.0) * 0.1, "with the resting zoom at %f a run goes in to the size on the move, eased: %f" % [resting, sizes[-1]])
		check(is_equal_approx(zoom.weight, 0.0), "the camera on the character there")
		check(zoom.turned(18.9, 21.0, resting, 1004000), "a notch in there is the run's")
		sizes = strides(zoom, resting, EAST, 250, 1004000, 16, 8)
		check(absf(sizes[-1] - 18.9) < 0.05 and spread(sizes) < 0.05, "and stays on screen: %f" % sizes[-1])
		sizes = waited(zoom, resting, 1006000, 4000)
		check(is_equal_approx(sizes[-1], resting) and largest_step(sizes, 18.9) <= TravelZoom.OUT_SPEED * FRAME_MS / 1000.0 + 0.01, "after the stop it goes back out to the resting zoom, eased: %f" % sizes[-1])

		zoom = TravelZoom.new()
		var own: float = maxf(resting, TravelZoom.MAX_SIZE)
		check(absf(strides(zoom, resting, EAST, 250, 1100000, 0, 16)[-1] - own) < 0.05, "with no size chosen a run goes no nearer than the resting zoom")
		check(zoom.turned(own * 0.9, own, resting, 1104000) and is_equal_approx(zoom.chosen, own * 0.9), "and a notch in from there is the run's: %f" % zoom.chosen)

	var under := TravelZoom.new()
	under.bounds = Rect2(-TravelZoom.ROOM * 80.0, -TravelZoom.ROOM * 80.0, TravelZoom.ROOM * 160.0, TravelZoom.ROOM * 160.0)
	under.under_rock = true
	strides(under, 46.0, EAST, 250, 1200000, 0, 16)
	check(under.turned(41.4, 46.0, 46.0, 1204000), "with the resting zoom past the cap under rock a notch in on a run is the run's")
	check(absf(strides(under, 46.0, EAST, 250, 1204000, 16, 8)[-1] - 41.4) < 0.05, "and stays")
	var house := TravelZoom.new()
	house.choose(60.0, INF)
	house.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 0.5, TravelZoom.ROOM * 3.0, TravelZoom.ROOM)
	walk_rooms(house, [room(0), room(1), room(2), room(1), room(0)], 1300000)
	check(is_equal_approx(house.wanted(100.0, 1300700) * 100.0, 60.0), "a small place takes a chosen size no nearer than the resting zoom or the size itself: %f" % (house.wanted(100.0, 1300700) * 100.0))

func calm_checks(base: float) -> void:
	var zoom := TravelZoom.new()
	var out: float = strides(zoom, base, EAST, 250, 1400000, 0, 16)[-1]
	zoom.locate = func() -> Vector3: return room(16)
	zoom.calm(1404000)
	check(zoom.wanted(base, 1404050) == 1.0, "through a door to a room of another size the pace starts over")
	check(is_equal_approx(waited(zoom, base, 1404000, 16)[-1], base + (out - base) * exp(-TravelZoom.IN_RATE * 0.016)), "the camera on its way in from where it was")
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
	var zoom := TravelZoom.new()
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

	zoom = TravelZoom.new()
	var early: float = strides(zoom, base, EAST, 250, 540000, 0, 2)[-1]
	check(early < TravelZoom.MAX_SIZE - 5.0 and zoom.turned(early / 0.9, early, base, 540500) and is_inf(zoom.chosen), "a notch out on the way out sets no size short of the pace's: %f" % early)
	check(absf(strides(zoom, base, EAST, 250, 540500, 2, 16)[-1] - TravelZoom.MAX_SIZE) < 0.05, "and the pace still goes its whole way")
	zoom = TravelZoom.new()
	early = strides(zoom, base, EAST, 250, 550000, 0, 3)[-1]
	check(zoom.turned(early * 0.9, early, base, 550750), "a notch in on the way out is the pace's")
	check(absf(strides(zoom, base, EAST, 250, 550750, 3, 16)[-1] - early * 0.9) < 0.05, "and it goes no further out")
	check(zoom.turned(early * 0.81, early * 0.9, base, 554750 + 900), "in the hold after the last step the wheel is still the pace's")
	var kept: float = zoom.chosen
	waited(zoom, base, 555650, 500)
	check(zoom.scale > 1.0 and not zoom.turned(base * 1.1, base * 1.2, base, 556150) and zoom.chosen == kept, "once the camera comes back in it is the resting zoom's")
	check(not zoom.turned(base * 0.9, base, base, 570000) and zoom.chosen == kept, "and at rest")

	zoom = TravelZoom.new()
	zoom.choose(30.0, INF)
	zoom.most_size = 54.0
	check(absf(strides(zoom, 36.0, EAST, 250, 590000, 0, 16)[-1] - 54.0) < 0.05, "the high view's size on the move is not third person's")

	zoom = TravelZoom.new()
	zoom.choose(12.0, INF)
	strides(zoom, 10.0, NORTH, 250, 600000, 0, 8)
	var near: Dictionary = zoom.framing(602000)
	check(absf((near["look"] as Vector3).z - room(8, NORTH).z) <= float(near["size"]) * zoom.deep * 0.5, "however near the size, the character is in view: %s" % [near])

func wheel_place_checks(base: float) -> void:
	var zoom := TravelZoom.new()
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

	zoom = TravelZoom.new()
	zoom.choose(60.0, INF)
	zoom.bounds = Rect2(-TravelZoom.ROOM * 0.5, -TravelZoom.ROOM * 0.5, TravelZoom.ROOM * 3.0, TravelZoom.ROOM)
	walk_rooms(zoom, [room(0), room(1), room(2), room(1), room(0)], 710000)
	check(float(zoom.framing(710700)["size"]) <= whole_size(zoom, TravelZoom.ROOM) + 0.01, "a size chosen in the world shows no more than a small house takes")

	zoom = TravelZoom.new()
	zoom.choose(50.0, INF)
	zoom.room_scale = 0.5
	var small: float = strides(zoom, base * 0.5, EAST * 0.5, 250, 720000, 0, 16)[-1]
	check(absf(small - 25.0) < 0.05, "in a half-size miniature the chosen size is half as large: %f" % small)
	check(zoom.turned(small * 0.9, small, base * 0.5, 724000) and is_equal_approx(zoom.chosen, 45.0), "and a notch there is kept at full size: %f" % zoom.chosen)

const MapSource = preload("res://tests/map_source.gd")
## The frames walk() gives the explorer to take a relocation, and then the view put back, before it reads them.
const WALK_FRAMES: int = 5

## On the real map (with --map): the pace's bounds as MapExplorer gives them (TravelZoom.place_extent()) -- none in the
## world, the Prancing Pony's rooms inside Bree, the house of 2447's and the cave of 116029's in their frames -- and a
## walk in each frames no further than they allow, the world's run as far as the cap.
func map_checks() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		check(false, "The map is there")
		return
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var layout: MapLayout = app.catalogue.layout
	var world: Dictionary = await walk(app, "983", 10)
	check(not (world["bounds"] as Rect2).has_area() and not bool(world["rock"]) and absf(float(world["widest"]) - TravelZoom.MAX_SIZE) < 0.01,
		"In the world no bounds, and a run opens up to the cap as before: %s" % world)
	var pony: Dictionary = await walk(app, "117080", 3)
	check(not layout.realised("117080") and layout.frame_of("117080") == layout.frame_of("117089")
		and (pony["bounds"] as Rect2).has_area() and int(pony["steps"]) >= 2
		and float(pony["widest"]) <= minf(float(pony["bounds_size"]), TravelZoom.MAX_SIZE * float(pony["scale"])) + 0.05,
		"In the Pony, in Bree's own frame and scale, the pace stays in its rooms: %s" % pony)
	for start: String in ["17721", "116032"]:
		var place: Dictionary = await walk(app, start, 6)
		check(layout.frame_of(start) != MapLayout.WORLD and (place["bounds"] as Rect2).has_area() and int(place["steps"]) >= 3
			and float(place["widest"]) <= float(place["bounds_size"]) + 0.05,
			"In the instance of %s the pace frames no more than its rooms: %s" % [start, place])
	# Under rock: Moria (38115) and the cave of 112311 (walked from 112310), capped at ROCK_MAX_SIZE.
	for start: String in ["38115", "112310"]:
		var place: Dictionary = await walk(app, start, 10)
		check(layout.frame_of(start) != MapLayout.WORLD and bool(place["rock"]) and int(place["steps"]) >= 3
			and float(place["widest"]) <= TravelZoom.ROCK_MAX_SIZE + 0.05 and float(place["widest"]) > TravelZoom.ROCK_MAX_SIZE - 5.0,
			"Under rock in the instance of %s the pace opens up to the rock cap and no further: %s" % [start, place])
	# Bree's patch (117089's), in the open air: as the world, to the cap.
	var bree: Dictionary = await walk(app, "117064", 10)
	check(layout.frame_of("117064") == layout.frame_of("117089") and (bree["bounds"] as Rect2).has_area() and not bool(bree["rock"])
		and absf(float(bree["widest"]) - TravelZoom.MAX_SIZE) < 0.05,
		"In Bree's patch, under the sky, a run opens up to the world's cap as before: %s" % bree)
	root.remove_child(app)
	app.queue_free()
	await process_frame

## Walks up to `count` steps from `start`, straight on where it can within the frame and space `start` is in, 0.45 s
## apart, and returns the widest the camera went, the bounds the pace had, and the size that frames them whole.
func walk(app: Node3D, start: String, count: int) -> Dictionary:
	var layout: MapLayout = app.catalogue.layout
	app.navigator.request_room(start, true)
	# The window whole, then the view put back: focus_room() resets the pace (TravelZoom.reset()), sets the base and
	# the camera's size at once and cuts the follow to the figure, so nothing is left to ease, and the frames after it
	# are for pace_zoom() to take the place's bounds. Until 2026-10-08 a second's wait stood before it and half a one
	# after, and the window's wait was not looked at.
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window round %s is drawn whole" % start)
	for i: int in range(WALK_FRAMES):
		await process_frame
	app.camera_controller.focus_room()
	for i: int in range(WALK_FRAMES):
		await process_frame
	check(is_equal_approx(app.travel_zoom.scale, 1.0) and app.travel_zoom.steps.is_empty()
		and is_equal_approx(app.rig.camera.size, app.zoom_base * app.camera_controller.view_scale()),
		"Before the walk from %s the pace is at rest and the camera at its base: scale %f, size %f" % [start, app.travel_zoom.scale, app.rig.camera.size])
	var here: String = start
	var way: String = ""
	var visited: Array[String] = [start]
	var widest: float = app.rig.camera.size
	for step: int in range(count):
		var next: String = ""
		var ways: Array[String] = []
		if not way.is_empty():
			ways.append(way)
		ways.append_array(MapLayout.HORIZONTAL)
		for direction: String in ways:
			for target: String in ExitRule.of_room(app.catalogue.rooms, here, direction):
				if not visited.has(target) and app.catalogue.drawn(target) and app.catalogue.mapped(target) \
						and layout.frame_of(target) == layout.frame_of(start) and layout.space_of(target) == layout.space_of(start) \
						and app.walker.step_way(here, target) == direction and not MapPresentation.is_deathtrap(app.catalogue, target):
					next = target
					way = direction
					break
			if not next.is_empty():
				break
		if next.is_empty():
			break
		visited.append(next)
		here = next
		app.navigator.request_room(next)
		var until: int = Time.get_ticks_msec() + 450
		while Time.get_ticks_msec() < until:
			await process_frame
			widest = maxf(widest, app.rig.camera.size)
	var zoom: TravelZoom = app.travel_zoom
	var scale: float = app.window.drawn_scale(start)
	var bounds: Rect2 = zoom.bounds
	var whole: float = whole_size(zoom, TravelZoom.ROOM * scale) if bounds.has_area() else INF
	# The next walk starts from rest by its own focus_room() (above), which it checks: the two seconds waited here for
	# the pace to come back in (until 2026-10-08) changed nothing it read.
	print("  walk from %s: widest %.3f bounds %s whole %.3f steps %d scale %.3f rock %s" % [start, widest, bounds, whole, visited.size() - 1, scale, zoom.under_rock])
	return {"widest": widest, "bounds": bounds, "bounds_size": whole, "steps": visited.size() - 1, "scale": scale, "rock": zoom.under_rock}
