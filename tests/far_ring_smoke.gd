# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const PlayPacing = preload("res://src/runtime/core/play_pacing.gd")

const SPAN: int = 10
const NEAR_HOUSE: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 1)]
const FAR_HOUSE: Array[Vector2i] = [Vector2i(6, 0), Vector2i(6, 1)]
const WALLED_HOUSE: Array[Vector2i] = [Vector2i(8, -5), Vector2i(8, -4)]
const PAST_HOUSE: Array[Vector2i] = [Vector2i(9, -9), Vector2i(10, -9)]
const TOWARD_HOUSES: Vector2i = Vector2i(3, -2)
const FAR_DOOR: Vector2i = Vector2i(-6, 0)
const PAST_DOOR: Vector2i = Vector2i(-9, 0)
const FAR_SPACE: StringName = &"inst:far"
const PAST_SPACE: StringName = &"inst:past"
const NEVER_UNDER_A_LID: Array[String] = ["Label3D", "Light3D", "OmniLight3D", "SpotLight3D"]

const HUNGRY: int = 3
const WALK_FRAMES: Dictionary[String, int] = {"near": 46, "normal": 92, "far": 92}
const RELOAD_FRAMES: Dictionary[String, int] = {"near": 80, "normal": 120, "far": 120}
const WALK_TURNS: Dictionary[String, int] = {"near": 16, "normal": 24, "far": 24}
const TURN_FRAMES: int = 8
const FAR_QUEUE: StringName = &"far.rooms"

class FullFrames:
	extends PlayPacing

	func _init() -> void:
		online = true
		reason = "clear"
		limit = 4000

	func update(_now: int, _connected: bool, _enemy: bool, _fight: bool, _known: bool, _traffic: DelayMeter, _maximum: int = 0) -> void:
		pass

	func remaining(_left: int, _target: int, _elapsed: int, _now: int) -> int:
		return 0

var failed: bool = false
var cells: Dictionary[Vector2i, String] = {}

func _initialize() -> void: call_deferred("run")

func set_word(word: String) -> void:
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY], null if word.is_empty() else word)

func at(cell: Vector2i) -> String:
	return cells[cell]

func indoors(cell: Vector2i) -> bool:
	return cell in NEAR_HOUSE or cell in FAR_HOUSE or cell in WALLED_HOUSE or cell in PAST_HOUSE

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var ways: Dictionary = {}
	for direction: String in exits:
		ways[direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT"], "door_flags": [],
			"fields": {}, "attributes": {"dir": direction}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "description": ["Grass under the sky."],
		"sundeath": ["NO_SUNDEATH" if terrain == "INDOORS" else "SUNDEATH"]}, "exits": ways})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var count: int = 0
	for y: int in range(-SPAN, SPAN + 1):
		for x: int in range(-SPAN, SPAN + 1):
			count += 1
			cells[Vector2i(x, y)] = str(count)
	var steps: Dictionary[String, Vector2i] = {"north": Vector2i(0, 1), "south": Vector2i(0, -1), "east": Vector2i(1, 0), "west": Vector2i(-1, 0)}
	var doors: Dictionary[Vector2i, String] = {FAR_DOOR: "900", PAST_DOOR: "910"}
	for cell: Vector2i in cells:
		var exits: Dictionary = {}
		for direction: String in steps:
			var next: Vector2i = cell + steps[direction]
			if cells.has(next):
				exits[direction] = cells[next]
		if doors.has(cell):
			exits["west"] = doors[cell]
		add_room(map, cells[cell], Vector3i(cell.x, cell.y, 0), "INDOORS" if indoors(cell) else "FIELD", exits)
	var positions: Dictionary = {}
	var spaces: Dictionary = {}
	for door: Vector2i in doors:
		var first: String = doors[door]
		var second: String = str(int(first) + 1)
		var far_off: int = 60 + int(first) - 900
		add_room(map, first, Vector3i(far_off, 60, 0), "FIELD", {"east": cells[door], "west": second})
		add_room(map, second, Vector3i(far_off - 1, 60, 0), "FIELD", {"east": first})
		var space: String = str(FAR_SPACE if door == FAR_DOOR else PAST_SPACE)
		positions[first] = {"local": {"space": space, "at": [0, 0, 0], "origin": "hand"}}
		positions[second] = {"local": {"space": space, "at": [-1, 0, 0], "origin": "hand"}}
		spaces[space] = {"rooms": [first, second], "front": "%s west" % cells[door], "origin": "hand", "display": "instance",
			"name": "A town of its own"}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section(spaces), null, positions)
	return map

func ring_of(window: MapWindow, id: String) -> float:
	var layout: MapLayout = window.catalogue.layout
	var apart: Vector2 = (layout.centre_of(id) - layout.centre_of(window.current)).abs()
	return maxf(apart.x, apart.y)

func key_of(window: MapWindow, house: Array[Vector2i]) -> String:
	return window.buildings.key_of(at(house[0]))

func run() -> void:
	var laptop: String = GraphicsSettings.PRESETS["laptop"]["props"]
	set_word(laptop)
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, at(Vector2i.ZERO))
	window.settle_now()
	var far_key: String = key_of(window, FAR_HOUSE)
	var past_key: String = key_of(window, PAST_HOUSE)
	check(not key_of(window, NEAR_HOUSE).is_empty() and not far_key.is_empty() and not past_key.is_empty() and far_key != past_key,
		"the made-up map has its houses")
	var walled_key: String = key_of(window, WALLED_HOUSE)
	check(ring_of(window, at(WALLED_HOUSE[0])) > float(DrawReach.far_cells()) + 0.5, "the third house stands past the far ring's rooms")
	check(window.roofing.roofs.has(walled_key), "a house whose walls stand past the far ring's rooms has its lid")
	check(not window.roofing.roofs.has(past_key), "a house past the walls drawn has none")
	check_walls(window, "on arrival")
	check(window.radius < DrawReach.far_cells(), "the laptop's far ring reaches past its window: %d < %d cells" % [window.radius, DrawReach.far_cells()])
	for word: String in GraphicsSettings.PROP_CHOICES:
		set_word(word)
		window.refresh(window.current)
		window.settle_now()
		check_rules(window, word)
		check_walls(window, word)
	set_word(laptop)
	window.refresh(window.current)
	window.settle_now()
	check_walls(window, "back on the laptop's word")
	check(window.roofing.roofs.has(far_key), "the house in the far ring has its lid with none of its rooms built")
	check(window.local_spaces.space_roots.has(FAR_SPACE) and not window.local_spaces.space_roots.has(PAST_SPACE),
		"a space whose way in stands in the far ring has its model, one past it none")
	var far_lid: MapRoof = window.roofing.roofs.get(far_key)
	var far_lid_id: int = far_lid.get_instance_id() if far_lid != null else 0
	window.refresh(at(TOWARD_HOUSES))
	window.settle_now()
	check(window.views.has(at(FAR_HOUSE[0])) and window.views.has(at(FAR_HOUSE[1])), "a step toward it builds the far house's rooms")
	check(window.roofing.roofs.has(far_key) and window.roofing.roofs[far_key].get_instance_id() == far_lid_id,
		"building its rooms neither adds nor frees its lid: the same lid stands")
	check(window.roofing.roofs.has(past_key), "the house that came into the far ring has its lid now")
	check(not window.local_spaces.space_roots.has(FAR_SPACE), "and the space whose way in left the far ring lets its model go")
	check_rules(window, laptop)
	check_grid(window)
	check_sliced(window)
	await check_streamed(window, laptop, far_key)
	await walk_in_frames(window)
	await check_full_frames(window)
	check_rules(window, laptop)
	check_walls(window, "after a walk")
	check_discovery(window, map, far_key)
	set_word("")
	window.queue_free()
	await process_frame
	print("Far ring smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func walked_whole(window: MapWindow, standing: Dictionary[String, bool]) -> FarWalk:
	var whole := FarWalk.new()
	whole.begin(window, DrawReach.far_cells(), standing)
	whole.step()
	return whole

func check_same(window: MapWindow, whole: FarWalk, what: String) -> void:
	check(window.far_rooms.keys() == whole.far_rooms.keys() and window.far_houses.keys() == whole.far_houses.keys()
		and window.near_houses.keys() == whole.near_houses.keys() and window.walled_rooms.keys() == whole.walled_rooms.keys()
		and window.far_doorways.keys() == whole.doorways.keys(), "sliced: %s" % what)

func walk_slices(window: MapWindow) -> int:
	var slices: int = 0
	while window.far_walk.running and slices < 10000:
		window.follow_far(0)
		slices += 1
	return slices

func check_sliced(window: MapWindow) -> void:
	var back: String = window.current
	for word: String in GraphicsSettings.PROP_CHOICES:
		set_word(word)
		window.refresh(at(Vector2i.ZERO))
		window.settle_now()
		var first: FarWalk = walked_whole(window, window.walled_rooms)
		check(not first.far_rooms.is_empty() and not first.walled_rooms.is_empty() and not first.doorways.is_empty() and not first.keys.is_empty(),
			"sliced: %s: the whole walk finds rooms, walls, doorways and houses" % word)
		window.refresh(at(Vector2i.ZERO))
		window.follow_far(0)
		check(window.far_walk.running, "sliced: %s: a slice with no time left stops before the walk is over" % word)
		var slices: int = 1 + walk_slices(window)
		check(slices > 5, "sliced: %s: the walk took %d slices" % [word, slices])
		check_same(window, first, "%s: the walk in slices finds what the whole walk finds" % word)
		var wanted: Dictionary[String, bool] = window.roofing.keys_wanted()
		var walked: Dictionary[String, bool] = window.far_walk.keys.merged(window.roofing.keys_of(window.views))
		check(wanted.size() == walked.size() and wanted.has_all(walked.keys()),
			"sliced: %s: the houses the walk names are those of its rooms: %s against %s" % [word, walked.keys(), wanted.keys()])
		window.settle_now()
		window.refresh(at(Vector2i.ZERO))
		for slice: int in range(3):
			window.follow_far(0)
		window.refresh(at(TOWARD_HOUSES))
		check(window.far_walk.running and window.far_waiting(), "sliced: %s: a step leaves the walk running" % word)
		walk_slices(window)
		check_same(window, first, "%s: a walk begun before the step ends with the answer for where it began" % word)
		var second: FarWalk = walked_whole(window, window.walled_rooms)
		check(second.far_rooms.keys() != first.far_rooms.keys(), "sliced: %s: the step changes the far ring" % word)
		while window.far_waiting() and slices < 20000:
			window.follow_far(0)
			slices += 1
		check_same(window, second, "%s: and the next one finds what the whole walk finds from the new room" % word)
		window.settle_now()
	set_word(GraphicsSettings.PRESETS["laptop"]["props"])
	window.refresh(back)
	window.settle_now()

func full_frames_until_walked(window: MapWindow, word: String, what: String, limits: Dictionary[String, int] = WALK_FRAMES) -> void:
	var most: int = limits[word]
	var frames: int = 0
	var unserved: int = 0
	var longest: int = 0
	var turns: int = 0
	var ran: int = window.budget.ran.get(FAR_QUEUE, 0)
	while window.far_waiting() and frames < most * 2:
		await process_frame
		for hungry: int in range(HUNGRY):
			window.budget.take(StringName("hungry.%d" % hungry), MapWindow.PRIORITY_FILL)
		frames += 1
		var now: int = window.budget.ran.get(FAR_QUEUE, 0)
		turns += int(now != ran)
		unserved = unserved + 1 if now == ran else 0
		ran = now
		longest = maxi(longest, unserved)
	print("full frames: %s: %s: walked in %d frames and %d turns, %d at most without a turn" % [word, what, frames, turns, longest])
	check(not window.far_waiting() and frames <= most, "full frames: %s: %s: the walk is over in %d frames: %d" % [word, what, most, frames])
	check(longest < TURN_FRAMES, "full frames: %s: %s: it gets a turn every %d frames: %d" % [word, what, TURN_FRAMES, longest])
	check(turns <= WALK_TURNS[word], "full frames: %s: %s: it needs at most %d turns: %d" % [word, what, WALK_TURNS[word], turns])

func check_full_frames(window: MapWindow) -> void:
	var paced: PlayPacing = window.budget.pacing
	var middle: String = at(Vector2i.ZERO)
	for word: String in GraphicsSettings.PROP_CHOICES:
		set_word(word)
		window.refresh(middle)
		window.settle_now()
		window.budget.pacing = FullFrames.new()
		window.refresh(middle)
		await full_frames_until_walked(window, word, "a look round")
		check_same(window, walked_whole(window, window.walled_rooms), word + ": full frames find what the whole walk finds")
		window.refresh(middle)
		window.follow_far(0)
		window.refresh("900")
		check(not window.far_walk.running and window.far_unsure and window.far_rooms.is_empty(), "full frames: %s: entering a space drops the walk under way" % word)
		await full_frames_until_walked(window, word, "a switch in mid-walk")
		check_same(window, walked_whole(window, window.walled_rooms), word + ": after a switch in mid-walk the answer is the new frame's")
		window.refresh(middle)
		await full_frames_until_walked(window, word, "the switch back")
		window.refresh(middle)
		window.follow_far(0)
		window.reload_visuals(true)
		await full_frames_until_walked(window, word, "a reload in mid-walk", RELOAD_FRAMES)
		check_same(window, walked_whole(window, window.walled_rooms), word + ": after a reload in mid-walk the answer is whole")
		var corner: String = at(Vector2i(-SPAN, -SPAN))
		var other: String = at(Vector2i(SPAN, SPAN))
		window.refresh(corner)
		window.settle_now()
		window.refresh(corner)
		window.follow_far(0)
		window.refresh(other)
		await full_frames_until_walked(window, word, "a teleport in mid-walk")
		check_same(window, walked_whole(window, window.walled_rooms), word + ": after a teleport in mid-walk the answer is the new place's")
		window.budget.pacing = paced
		window.settle_now()
	set_word(GraphicsSettings.PRESETS["laptop"]["props"])
	window.refresh(middle)
	window.settle_now()
	check_near_first(window)

func check_near_first(window: MapWindow) -> void:
	window.reload_visuals()
	window.follow_far(0)
	while window.far_unsure and not window.far_rooms.has(at(Vector2i(3, 0))):
		window.follow_far(0)
	check(window.far_unsure and window.far_rooms.has(at(Vector2i.ZERO)) and window.far_rooms.has(at(Vector2i(3, 0))) and not window.far_rooms.has(at(Vector2i(6, 0))),
		"near first: after a reload the rooms beside the body are known before the walk is over")
	check(window.roofing.roofs_dirty.has(key_of(window, NEAR_HOUSE)) or window.roofing.roofs.has(key_of(window, NEAR_HOUSE)),
		"near first: and the lid of the house beside it is asked for")
	window.settle_now()

func check_walls(window: MapWindow, when: String) -> void:
	var layout: MapLayout = window.catalogue.layout
	var sides := SideDraw.new()
	sides.follow_ring(layout.centre_of(window.current) * Grid.SIZE, window.budget)
	var roofless: Array[String] = []
	var walled: int = 0
	for house: Array[Vector2i] in [NEAR_HOUSE, FAR_HOUSE, WALLED_HOUSE, PAST_HOUSE]:
		var stands: bool = false
		for cell: Vector2i in house:
			var rect: Rect2 = layout.rect_of(at(cell))
			for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
				var tile := Vector2i((corner * Grid.SIZE / SidePieces.TILE).floor())
				stands = stands or sides.within_reach(Vector4i(0, 0, tile.x, tile.y))
		if stands:
			walled += 1
			if not window.roofing.roofs.has(key_of(window, house)):
				roofless.append(key_of(window, house))
	sides.free()
	check(walled >= 3 and roofless.is_empty(), "%s: no house stands with its walls drawn and no lid: %s of %d" % [when, roofless, walled])

func check_rules(window: MapWindow, word: String) -> void:
	var horizon: MapHorizon = window.horizon
	check(horizon.multimesh != null and not horizon.indices.is_empty(), "%s: the distant map's level is built" % word)
	var wrong: Array[String] = []
	if horizon.multimesh != null:
		for id: String in horizon.indices:
			if horizon.draws(id) == window.views.has(id):
				wrong.append(id)
	check(wrong.is_empty(), "%s: a room is drawn in detail or by the distant map, never both and never neither: %s" % [word, wrong])
	var far: int = DrawReach.far_cells(word)
	var past: Array[String] = []
	for id: String in window.far_rooms:
		if ring_of(window, id) > float(far) + 0.5:
			past.append(id)
	check(past.is_empty(), "%s: the far ring holds no room past its %d cells: %s" % [word, far, past])
	var stray: Array[String] = []
	var inside: Array[String] = []
	for key: String in window.roofing.roofs:
		var held: bool = false
		for room: Variant in window.buildings.building(key).get("rooms", []):
			held = held or window.views.has(str(room)) or window.far_rooms.has(str(room)) or window.walled_rooms.has(str(room))
		if not held:
			stray.append(key)
		var lid: MapRoof = window.roofing.roofs[key]
		for kind: String in NEVER_UNDER_A_LID:
			if not lid.find_children("*", kind, true, false).is_empty():
				inside.append("%s:%s" % [key, kind])
	check(stray.is_empty(), "%s: every lid stands over a building with a room in the window or the far ring or whose walls are drawn: %s" % [word, stray])
	check(inside.is_empty(), "%s: no word or light stands under a lid: %s" % [word, inside])
	var missing: Array[String] = []
	for id: String in window.far_rooms:
		var key: String = window.buildings.key_of(id)
		if not key.is_empty() and not window.roofing.roofs.has(key):
			missing.append(key)
	check(missing.is_empty(), "%s: every building with a room in the far ring has its one lid: %s" % [word, missing])
	for space: StringName in window.local_spaces.space_roots:
		var door: String = str(window.catalogue.layout.front_way(space).get("room", ""))
		check(door.is_empty() or window.views.has(door) or window.far_rooms.has(door) or ring_of(window, door) <= float(far) + 0.5,
			"%s: no space's model stands past the far ring: %s" % [word, space])

func guides_shown(window: MapWindow) -> int:
	var shown: int = 0
	for id: String in window.views:
		for side: int in range(4):
			shown += int(window.guides.shows(id, side))
	return shown

func step_in_frames(window: MapWindow, cell: String, what: String) -> void:
	window.refresh(cell)
	var wrong: Dictionary[String, String] = {}
	var frames: int = 0
	var limit: int = Time.get_ticks_msec() + 60000
	while not window.settled() and Time.get_ticks_msec() < limit:
		await process_frame
		frames += 1
		for id: String in either_or_none(window):
			wrong[id] = "%d/%s" % [frames, Engine.get_process_frames()]
	check(window.settled(), "streamed: the window settles in frames after %s" % what)
	check(wrong.is_empty(), "streamed: at every frame after %s each room is at the far ring or at its shell, never both, never neither: %s" % [what, wrong])
	await process_frame

func either_or_none(window: MapWindow) -> Array[String]:
	var wrong: Array[String] = []
	var horizon: MapHorizon = window.horizon
	if horizon.multimesh == null:
		return wrong
	for id: String in horizon.indices:
		var rung: int = window.ladder.rung_of(id)
		if horizon.draws(id) == window.views.has(id) or (window.views.has(id) and rung < RoomRung.SHELL):
			wrong.append("%s:%s%s%d" % [id, "d" if horizon.draws(id) else "-", "v" if window.views.has(id) else "-", rung])
	return wrong

func walk_in_frames(window: MapWindow) -> void:
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, -1), Vector2i(2, -1)]:
		await step_in_frames(window, at(cell), "a step to %s" % cell)
	await step_in_frames(window, at(Vector2i.ZERO), "a walk back")

func check_streamed(window: MapWindow, word: String, far_key: String) -> void:
	await step_in_frames(window, at(Vector2i.ZERO), "a step")
	check_rules(window, word)
	var lid: MapRoof = window.roofing.roofs.get(far_key)
	var space: LocalSpaceRoot = window.local_spaces.space_roots.get(FAR_SPACE)
	check(lid != null and space != null, "streamed: the far house's lid and the far space's model stand after a step in frames")
	var lid_id: int = lid.get_instance_id() if lid != null else 0
	var space_id: int = space.get_instance_id() if space != null else 0
	await step_in_frames(window, "900", "entering the space")
	var misses: int = window.cache.misses
	await step_in_frames(window, at(Vector2i.ZERO), "leaving the space")
	check(window.cache.misses == misses, "streamed: leaving the space shows the world's frame again from the cache")
	var lid_now: MapRoof = window.roofing.roofs.get(far_key)
	var space_now: LocalSpaceRoot = window.local_spaces.space_roots.get(FAR_SPACE)
	check(lid_now != null and lid_now.get_instance_id() == lid_id,
		"streamed: the frame shown again from the cache keeps its far lid, the same instance")
	check(space_now != null and space_now.get_instance_id() == space_id,
		"streamed: and its far space's model, the same instance")
	check_rules(window, word)
	window.set_grid_mode("full")
	await step_in_frames(window, at(Vector2i(-3, 0)), "a step away with the grid on")
	await step_in_frames(window, at(Vector2i.ZERO), "the step back")
	var shown: int = guides_shown(window)
	check(shown > 0 and window.guides.count() == shown,
		"streamed: back among rooms at rest the batch holds a guide for each side the owner pass shows: %d of %d" % [window.guides.count(), shown])
	window.set_grid_mode("off")
	window.refresh(at(Vector2i(3, 0)))
	window.settle_now()

func check_grid(window: MapWindow) -> void:
	window.set_grid_mode("full")
	var shown: int = guides_shown(window)
	var batch: Node = window.get_node_or_null(NodePath(str(WindowGuides.NAME)))
	check(batch is MultiMeshInstance3D and shown > 0 and window.guides.count() == shown,
		"with the grid on one batch under the window holds a guide for each side the owner pass shows: %d of %d" % [window.guides.count(), shown])
	var per_room: int = 0
	for view: MapRoomView in window.views.values():
		per_room += view.find_children("*", "MeshInstance3D", false, false).filter(
			func(node: Node) -> bool: return (node as MeshInstance3D).material_override == window.guides.material()).size()
	check(per_room == 0, "and no room holds a guide node of its own: %d" % per_room)
	window.set_grid_mode("off")
	check(window.guides.batch == null and window.guides.count() == 0 and not window.guides.shows(at(Vector2i.ZERO), 0),
		"with the grid off the batch is gone and no side shows a guide")

func check_discovery(window: MapWindow, map: MapCatalogue, far_key: String) -> void:
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for cell: Vector2i in cells:
		if maxi(absi(cell.x - 3), absi(cell.y)) <= 1:
			knowledge.record_visit(map, at(cell), "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	window.reload_visuals()
	window.settle_now()
	var undrawn: Array[String] = []
	for key: String in window.roofing.roofs:
		var drawn: bool = false
		for room: Variant in window.buildings.building(key).get("rooms", []):
			drawn = drawn or map.drawn(str(room)) or BuildingIndex.outside_stands(map, str(room))
		if not drawn:
			undrawn.append(key)
	check(undrawn.is_empty(), "Discovery on: no lid over a building none of whose rooms is drawn or stands seen from a drawn room: %s" % [undrawn])
	check(not map.drawn(at(FAR_HOUSE[0])) and BuildingIndex.outside_stands(map, at(FAR_HOUSE[0])) and window.roofing.roofs.has(far_key),
		"and the house across the street from a drawn room, not entered, stands under its lid")
	check(not map.drawn(at(PAST_HOUSE[0])) and not BuildingIndex.outside_stands(map, at(PAST_HOUSE[0])) and not window.roofing.roofs.has(window.buildings.key_held(at(PAST_HOUSE[0]))),
		"and the house beside no drawn room stands without one")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
