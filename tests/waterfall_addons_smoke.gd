# tier: fast
extends "res://tests/test_support.gd"

# The waterfall add-ons of wire what's read, package 5 (TODO Y.15; the user, 2026-10-04): "yes to falls in the stream's
# channel beside the 27 land rooms". On a made-up map: two fields a step apart, the upper one read as a waterfall's
# top, with a stream (shallows, a step too) beside them to the north: no channel is painted in the fields' own ground,
# so the fall is drawn between the stream's two rooms across the same side (Waterfalls.stream_beside()); the same
# fields with no stream draw none (waterfalls_smoke holds that case and the falls between storeys). And the channel's
# middle (Waterfalls.channel_middle()): the run of wet points nearest the side's middle. A channel painted in a land
# room's own ground (channel_of()) is not made up here: unverified.
#
#   ./run.sh --headless --script tests/waterfall_addons_smoke.gd

const Waterfalls = preload("res://src/runtime/world/waterfalls.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const DROP: float = 4.0

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary, name: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func run() -> void:
	check_middle()
	check_massive_fall()
	check_rework()
	check_opening()
	await check_channel()
	print("Waterfall add-ons smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## The waterfall rework (MAPEDIT.108's proposal, accepted by the user: "spray scaled by height and width, a mist cloud over the pool of
## a big fall", "a foam ring"; "I am more interested in getting rid of squares look and special effects for falling, moving and
## crashing water"): the crash grows with the drop and the width (more puffs, stronger, a wider ring), a big fall alone has its cloud,
## a cascade foams without mist; and its mesh is a foam quad on the water and puffs faced by the shader, all of the crash shader's.
## The bake decides which steps are curtains (water.json `fall`, bake/water_model.py is_fall(), held by tests/test_water_model.py).
func check_rework() -> void:
	var small: float = WaterCrash.strength(3.0, 4.0)
	var big: float = WaterCrash.strength(8.0, 10.0)
	check(small < big and is_equal_approx(big, 1.0) and small >= 0.25, "the crash stronger for a higher, wider fall: %.2f, %.2f" % [small, big])
	check(WaterCrash.puffs(3.0, 4.0) < WaterCrash.puffs(8.0, 10.0) and WaterCrash.puffs(8.0, 10.0) <= WaterCrash.PUFFS_MOST,
		"more puffs for the big fall: %d, %d" % [WaterCrash.puffs(3.0, 4.0), WaterCrash.puffs(8.0, 10.0)])
	check(WaterCrash.puffs(0.8, 6.0) == 0 and WaterCrash.ring_out(0.8) < WaterCrash.ring_out(8.0), "a cascade foams, throws no mist; the ring wider under a big fall")
	check(WaterCrash.clouded(8.0, 10.0) and not WaterCrash.clouded(3.0, 4.0), "the cloud over a big fall's pool only")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces: int = WaterCrash.add(tool, Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 1.0), 10.0, 8.0, 7)
	var arrays: Array = tool.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var foam_y: float = INF
	var foam_out: float = -INF
	var puff_count: int = 0
	for k: int in range(points.size()):
		if kinds[k].x < 0.5:
			foam_y = minf(foam_y, points[k].y)
			foam_out = maxf(foam_out, points[k].z)
		else:
			puff_count += 1
	check(pieces == 1 + WaterCrash.puffs(8.0, 10.0) + 1 and puff_count == (pieces - 1) * 6,
		"a foam quad, its puffs and the cloud: %d pieces" % pieces)
	check(absf(foam_y - 2.0 - WaterCrash.RING_LIFT) < 0.001 and foam_out > 2.0, "the foam lies on the pool, out from the curtain: %.2f out" % foam_out)

## A massive fall and the climb beside it (MAPEDIT.108, the user at 16477 The Dimrill Stair: "way up is some crazy climb up right next to
## the waterwall on the eastern side of it"): a hand's `along` is the same place from both rooms of the side; a fall between two rooms
## of water is the reaches' only where the bake has a step between them; the way up stands at the side's far end from the fall; a
## hand's climb is drawn as handholds in the rock, not a timber ladder; the schema takes `width` and `along`.
func check_massive_fall() -> void:
	var entry: Dictionary = {"along": -0.12}
	check(is_equal_approx(Waterfalls.hand_shift(entry, 1), -0.12 * Grid.SIZE) and is_equal_approx(Waterfalls.hand_shift(entry, 3), 0.12 * Grid.SIZE),
		"along -0.12: west of the middle on a north side (tangent east) and on the south side across it (tangent west)")
	check(Waterfalls.hand_shift({}, 0) == 0.0, "no along, the middle")
	var surface := WorldSurfaceScript.new()
	surface.water_rooms = {"1": 4, "2": 5, "3": 6}
	surface.water_steps = [{"upper": 4, "lower": 5, "drop": 3.0, "kind": "fall", "fall": true}]
	check(Waterfalls.reaches_step(surface, "1", "2") and Waterfalls.reaches_step(surface, "2", "1"), "a step between the reaches: theirs")
	check(not Waterfalls.reaches_step(surface, "2", "3"), "no step (their water does not meet): the fall is this node's")
	var map := MapCatalogue.new()
	add_room(map, "10", Vector3i(0, 0, 0), "SHALLOW", {"up": "11"})
	add_room(map, "11", Vector3i(0, 1, 0), "SHALLOW", {"down": "10"})
	var overlay := MapOverlay.new()
	overlay.data["rooms"] = {"10": {"waterfall": {"side": "north", "partner": "across", "role": "foot", "along": -0.12}}}
	check(RoomLayout.fall_aside(map, overlay, map.layout, "10", "11") == 1.0 and RoomLayout.fall_aside(map, overlay, map.layout, "11", "10") == 1.0,
		"the fall west of the middle: the way at the east end, from either room")
	overlay.data["rooms"] = {"11": {"waterfall": {"side": "south", "partner": "across", "role": "top", "along": 0.3}}}
	check(RoomLayout.fall_aside(map, overlay, map.layout, "10", "11") == -1.0, "a fall east of the middle: the way at the west end")
	overlay.data["rooms"] = {}
	check(RoomLayout.fall_aside(map, overlay, map.layout, "10", "11") == 0.0, "no fall: the way where it was")
	var way: Dictionary = {"piece": "ladder"}
	check(GroundWays.look_of(way, "climb", "", "a|b") == "holds" and GroundWays.look_of({"piece": "ladder"}, "ladder", "", "a|b") == "ladder",
		"a hand's climb is handholds in the rock, its ladder a ladder")
	check(OverlaySchema.valid_value("waterfall", {"side": "north", "width": 10.0, "along": -0.12})
		and not OverlaySchema.valid_value("waterfall", {"side": "north", "along": 0.9})
		and not OverlaySchema.valid_value("waterfall", {"side": "north", "width": -1.0}), "the schema takes a width and an along, in range")

func check_middle() -> void:
	var none: Array[int] = []
	check(is_nan(Waterfalls.channel_middle(none, 1.0)), "No wet point: no channel")
	var one: Array[int] = [3, 4, 5, -6]
	check(is_equal_approx(Waterfalls.channel_middle(one, 2.0), 8.0), "The run 3..5 nearest the middle, its middle 4 steps: %.2f" % Waterfalls.channel_middle(one, 2.0))
	var across: Array[int] = [-1, 0, 1, 2]
	check(is_equal_approx(Waterfalls.channel_middle(across, 1.0), 0.5), "A run across the middle: %.2f" % Waterfalls.channel_middle(across, 1.0))

## 1 a field DROP over 2 east of it, 1 read as the top; 3 and 4 shallows north of them, a stream running along their
## north edges and into the fields' ground there.
func check_channel() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2", "north": "3"})
	add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "4"})
	add_room(map, "3", Vector3i(0, 1, 0), "SHALLOW", {"south": "1", "east": "4"}, "A Stream")
	add_room(map, "4", Vector3i(1, 1, 0), "SHALLOW", {"south": "2", "west": "3"}, "A Stream")
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", {"waterfall": {"side": "east", "partner": "across", "role": "top",
		"basis": "test", "origin": "reading", "evidence": "test"}})
	# Since step 2b the land is the height (a hand `elevation` raises no world room): a made-up land 2 DROP higher at the
	# fields' west cell and the stream's west cell (1 and 3) than at 2 and 4: twice DROP, for the land is read bilinear between
	# the cells' middles and the fall's line, a little either side of the side, sees about half the step.
	LayoutLand.set_land(map.layout, func(x: int, _y: int) -> float: return 3.0 + (2.0 * DROP if x == 0 else 0.0))
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var falls: Node = window.waterfalls
	print("falls %d; skipped %s" % [falls.falls.size(), str(falls.skipped)])
	var found: Array[Dictionary] = falls.falls_of("1")
	check(found.size() == 1, "The fields' fall is drawn in the stream's channel: %s" % str(falls.skipped))
	if found.size() == 1:
		var fall: Dictionary = found[0]
		var lip: Vector3 = fall["lip"]
		print("  lip %s, centre %s, width %.2f" % [lip, window.center("1"), float(fall["width"])])
		# No channel is painted in the fields' own ground here: the stream's own rooms beside them carry it.
		check(fall["top"] == "3" and fall["foot"] == "4" and fall.get("stream", []) == ["3", "4"],
			"3 over 4, the stream beside the fields, across the same side: %s -> %s" % [fall["top"], fall["foot"]])
		check(int(fall["side"]) == 2 and float(fall["drop"]) >= Waterfalls.MIN_DROP, "at the east side, a real drop: %.2f" % float(fall["drop"]))
		# North is -z in the window: the stream is north of the fields.
		check(lip.z < window.center("1").z - Grid.SIZE * 0.5, "in the stream, north of the fields: %.2f against %.2f" % [lip.z, window.center("1").z])
		check(falls.falls_of("3").is_empty() and falls.falls.size() == 1, "one fall, named by the fields' entry")
	window.queue_free()
	await frames(2)

## The opening behind a curtain of the reaches (the Glanduin's, MAPEDIT.25; the user 2026-10-25: a low wide arch read as a
## dark hump through the curtain): a cave mouth standing upright, taller than wide, under the lip, in a rock face behind
## it no wider than the curtain.
func check_opening() -> void:
	var falls := Waterfalls.new()
	var fall: Dictionary = {"out": Vector3.LEFT, "scale": 1.0, "width": 6.4, "drop": 1.6, "reaches": true,
		"profile": PackedVector3Array([Vector3(4.0, 2.18, 0.0), Vector3(0.0, 2.18, 0.0), Vector3(-0.5, 0.58, 0.0), Vector3(-4.0, 0.58, 0.0)]),
		"reach_lip": Vector3(1.5, 0.0, 0.0), "reach_out": Vector3.LEFT}
	var mouth: AABB = falls.opening_mesh(fall).get_aabb()
	var face: AABB = falls.face_mesh(fall).get_aabb()
	print("  opening %s, face %s" % [mouth, face])
	check(mouth.size.y - Waterfalls.SINK > mouth.size.z and mouth.end.y < 2.18,
		"The opening stands upright, taller over the water than wide, under the lip: %.2f high, %.2f wide" % [mouth.size.y - Waterfalls.SINK, mouth.size.z])
	check(face.position.x > mouth.position.x and face.end.y < 2.18 and face.size.z <= 6.4 and face.size.z > mouth.size.z * 2.0,
		"in a rock face behind it, under the lip, no wider than the curtain: %.2f wide" % face.size.z)
	falls.free()
