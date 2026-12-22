# tier: fast
extends "res://tests/test_support.gd"

const LocalSpaces = preload("res://tests/local_spaces_maps.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")
const STEP_MS: int = 250
const PLACE_FRAMES: int = 5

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
	# A slower walk counts as steady movement from its second step: the gap used to be two seconds.
	zoom.stepped(3300, room(2), room(1))
	check(zoom.wanted(base, 3400) > 1.0, "two steps a little over two seconds apart already ease the camera out")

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
